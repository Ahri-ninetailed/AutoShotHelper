-- Learning the stand-still time from the player's own shots.
--
-- Each time the hunter runs between two shots and then stands, we note how long
-- before the expected shot they stopped and whether the shot still came on time.
-- A miss costs about half a second, so "on time" and "late" are easy to tell
-- apart. After each fight the stand-still time moves (at most MAX_STEP_MS) to
-- the value that best agrees with the last MAX_SAMPLES stops, but only when
-- several stops speak for it: one odd stop must not move it.
--
-- The time between the moment to stop (the thin line, the stop signal) and the
-- zone is fitted the same way to the player's reaction: how soon after that
-- moment they stop. It moves so that most stops come before the zone.

local _, ns = ...
local L = ns.L

local RANGED = Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.Ranged or 2
local AUTO_SHOT = 75
local MAX_SAMPLES = 40
local MIN_SAMPLES = 8
local MAX_STEP_MS = 50
local STEP_MS = 10
local ON_TIME = 0.2                    -- shots jitter by about 0.1 s
local LATE_MIN, LATE_MAX = 0.3, 1.5    -- a miss costs about 0.5 s; more means something else
local LEAD_MIN, LEAD_MAX = 0.1, 1.5    -- usable stop times before the expected shot
-- Being late is worse than standing a little longer than needed.
local LATE_COST, EARLY_COST = 2, 1
-- How much better the new time must fit than the current one: two late stops
-- (2 + 2) or three on-time ones (1 + 1 + 1), never a single stop.
local MIN_GAIN = 3
-- The time is set this much above the shortest stop that was on time (or the
-- longest that was late): the network delay jitters from shot to shot.
local MARGIN_MS = 20
-- Learning never makes the zone longer than this (ms). The game needs about
-- 550-600; more could only come from shots held up by something else, such as
-- a lag spike, and the player would stand for nothing. By hand the slider
-- still goes up to ns.STAND_MAX.
ns.STAND_LEARN_MAX = 800

-- Only stops that came this long after the moment to stop, while running when
-- it came, are reactions to it. Sooner, the player saw it coming: the
-- quickest people react to a sound in 0.12-0.15 s in a laboratory, and this
-- time also holds the sound's and the game's own delays. Later, they kept
-- running on purpose.
local REACT_MIN, REACT_MAX = 0.15, 0.8
local REACT_SAMPLES, REACT_MIN_SAMPLES = 20, 10
-- The moment to stop comes early enough for this share of the reactions.
local REACT_SHARE = 0.8
-- Learning keeps leadMs within these. A player who mostly stops by the zone
-- rather than by the line or the sound could move it to either end: at the top
-- an earlier moment would only make them stand longer, and at the bottom it
-- must still leave time to stop by the sound alone.
ns.LEAD_LEARN_MIN, ns.LEAD_LEARN_MAX = 200, 500
-- A smaller difference is noise.
local LEAD_DEADBAND_MS = 20

local events = CreateFrame("Frame")
local handlers = {}
-- The time between two shots: duration, deadline, latency, moved, stoppedAt,
-- leftLate, spoiled; signalAt and reaction for the moment to stop, forcedStop.
local cycle
-- autoRepeat is nil until the game says (see Core.lua).
local moving, autoRepeat = false, nil

local function readable(value, wanted)
    if issecretvalue and issecretvalue(value) then return false end
    if canaccessvalue and not canaccessvalue(value) then return false end
    return type(value) == wanted
end

local function latencySeconds()
    if not ns.db.addLatency then return 0 end
    local _, _, _, world = GetNetStats()
    return readable(world, "number") and math.min(world, 400) / 1000 or 0
end

local function record(leadMs, late)
    local samples = ns.db.samples
    samples[#samples + 1] = { ms = math.floor(leadMs + 0.5), late = late }
    while #samples > MAX_SAMPLES do table.remove(samples, 1) end
end

-- A stun or a spell with a cast time stops the player too: not a reaction.
local function noteReaction(c)
    if not (ns.db.learnLead and autoRepeat and c.reaction and not c.forcedStop) then return end
    if c.reaction < REACT_MIN or c.reaction > REACT_MAX then return end
    local reactions = ns.db.reactions
    reactions[#reactions + 1] = math.floor(c.reaction * 1000 + 0.5)
    while #reactions > REACT_SAMPLES do table.remove(reactions, 1) end
end

-- What the last cycle tells, now that its shot has come. nextDuration is the
-- attack speed the game reports with that shot.
local function judge(now, nextDuration)
    local c = cycle
    if not (ns.db.learn and c and autoRepeat and c.moved and c.stoppedAt and not c.spoiled) then return end
    -- Running at the shot: only if the player set off after the bar's end.
    -- The server had fired by then; its news just came later.
    if moving and not c.leftLate then return end
    if not readable(nextDuration, "number") or math.abs(nextDuration - c.duration) > c.duration * ns.SPEED_CHANGE then
        return
    end
    local lead = c.deadline - c.stoppedAt
    if lead < LEAD_MIN or lead > LEAD_MAX then return end
    local late = now - c.deadline
    local leadMs = (lead - c.latency) * 1000
    if late <= ON_TIME then
        record(leadMs, false)
    elseif late >= LATE_MIN and late <= LATE_MAX then
        record(leadMs, true)
    end
end

-- How badly a stand-still time disagrees with the samples: a stop at least
-- that long before the shot should be on time, a later stop should be late.
local function misfit(samples, ms)
    local cost = 0
    for _, sample in ipairs(samples) do
        if sample.late and sample.ms >= ms then
            cost = cost + LATE_COST
        elseif not sample.late and math.ceil(sample.ms / STEP_MS) * STEP_MS < ms then
            cost = cost + EARLY_COST
        end
    end
    return cost
end

-- The stand-still time that best explains the samples, and how badly it fits.
-- Among equally good values the one nearest to the current setting wins.
function ns.BestStandMs(samples, current)
    local best, bestCost
    for ms = ns.STAND_MIN, ns.STAND_MAX, STEP_MS do
        local cost = misfit(samples, ms)
        if not bestCost or cost < bestCost
            or (cost == bestCost and math.abs(ms - current) < math.abs(best - current)) then
            best, bestCost = ms, cost
        end
    end
    return best, bestCost
end

-- Where learning may move a time: toward what the stops ask for, but never out
-- of low..high by itself. A time set by hand outside them stays there, unless
-- the stops ask to bring it back toward them.
function ns.LearnedTime(current, wanted, low, high)
    if wanted > current then return math.min(wanted, math.max(current, high)) end
    return math.max(wanted, math.min(current, low))
end

local function adjust()
    local db = ns.db
    if not db.learn or #db.samples < MIN_SAMPLES then return end
    local current = db.standMs
    local best, bestCost = ns.BestStandMs(db.samples, current)
    if misfit(db.samples, current) - bestCost < MIN_GAIN then return end
    local wanted = ns.LearnedTime(current, best + MARGIN_MS, ns.STAND_MIN, ns.STAND_LEARN_MAX)
    -- The margin never makes a time longer when the stops ask for a shorter one.
    if best < current then wanted = math.min(wanted, current) end
    local target = math.max(current - MAX_STEP_MS, math.min(current + MAX_STEP_MS, wanted))
    if target == current then return end
    db.standMs = target
    ns.Refresh()
    if db.learnMessages then ns.Say(L.LEARNED:format(current, target, #db.samples)) end
end

-- The leadMs that leaves time for REACT_SHARE of the reactions.
function ns.WantedLeadMs(reactions)
    local sorted = {}
    for i, ms in ipairs(reactions) do sorted[i] = ms end
    table.sort(sorted)
    return math.ceil(sorted[math.ceil(#sorted * REACT_SHARE)] / STEP_MS) * STEP_MS
end

local function adjustLead()
    local db = ns.db
    if not db.learnLead or #db.reactions < REACT_MIN_SAMPLES then return end
    local current = db.leadMs
    local wanted = ns.LearnedTime(current, ns.WantedLeadMs(db.reactions), ns.LEAD_LEARN_MIN, ns.LEAD_LEARN_MAX)
    if math.abs(wanted - current) < LEAD_DEADBAND_MS then return end
    local target = math.max(current - MAX_STEP_MS, math.min(current + MAX_STEP_MS, wanted))
    db.leadMs = target
    ns.Refresh()
    if db.learnMessages then ns.Say(L.LEARNED_LEAD:format(current, target, #db.reactions)) end
end

-- Called by Core.lua at the moment to stop, if the player could see the line
-- or hear the signal.
function ns.StopMomentShown()
    if cycle and moving then cycle.signalAt = GetTime() end
end

function handlers.PLAYER_SWING(duration, swingType)
    if not readable(swingType, "number") or swingType ~= RANGED then return end
    if autoRepeat == nil then autoRepeat = true end
    local now = GetTime()
    if cycle then noteReaction(cycle) end
    judge(now, duration)
    if readable(duration, "number") and duration > 0 then
        cycle = { duration = duration, deadline = now + duration, latency = latencySeconds(), moved = moving }
    else
        cycle = nil
    end
end

function handlers.PLAYER_STARTED_MOVING()
    moving = true
    if not cycle then return end
    cycle.moved = true
    if cycle.stoppedAt and GetTime() >= cycle.deadline then
        -- Set off after the bar's end: the stop before it still decides
        -- whether the shot was late. A new stop will replace it.
        cycle.leftLate = true
    else
        cycle.stoppedAt = nil
    end
end

function handlers.PLAYER_STOPPED_MOVING()
    moving = false
    if not cycle then return end
    local now = GetTime()
    cycle.stoppedAt = now
    -- The first stop after the stop signal is the reaction to it.
    if cycle.signalAt and not cycle.reaction then cycle.reaction = now - cycle.signalAt end
end

-- The first shot after switching Auto Shot on comes after its own wind-up.
function handlers.START_AUTOREPEAT_SPELL()
    autoRepeat = true
    cycle = nil
end

function handlers.STOP_AUTOREPEAT_SPELL()
    autoRepeat = false
    cycle = nil
end

-- Facing, range or any other error, a spell with a cast time, or a stun can
-- delay the shot for reasons other than moving: such a cycle teaches nothing.
-- Instant spells such as Arcane Shot or Serpent Sting do not: in the probe
-- logs of 2026-12-21, of the stops at least 0.7 s before the shot, 1 of 23
-- with such a spell came late and 0 of 30 without. Spoiling them threw away
-- two stops in three.
local function spoil()
    if cycle then cycle.spoiled = true end
end
-- A stun or a spell with a cast time also stops the player: no reaction then.
local function forceStop()
    if cycle then cycle.spoiled, cycle.forcedStop = true, true end
end
-- Multi-Shot is said to have a short hidden cast that holds Auto Shot up. It
-- has not been checked in this client, so it still spoils the cycle. Its
-- ranks share the name, in any language.
local MULTI_SHOT = 2643
local function isMultiShot(spellID)
    if not (C_Spell and C_Spell.GetSpellName) then return false end
    local name, multiShot = C_Spell.GetSpellName(spellID), C_Spell.GetSpellName(MULTI_SHOT)
    return readable(name, "string") and readable(multiShot, "string") and name == multiShot
end
-- A spell ID the client hides counts as Multi-Shot: it must not be compared.
local function spoilByCast(_, _, spellID)
    if not readable(spellID, "number") or isMultiShot(spellID) then spoil() end
end
local function forceStopByCast(_, _, spellID)
    if not readable(spellID, "number") or spellID ~= AUTO_SHOT then forceStop() end
end
handlers.UI_ERROR_MESSAGE = spoil
handlers.UNIT_SPELLCAST_START = forceStopByCast
handlers.UNIT_SPELLCAST_CHANNEL_START = forceStopByCast
handlers.UNIT_SPELLCAST_SUCCEEDED = spoilByCast
handlers.LOSS_OF_CONTROL_ADDED = forceStop
handlers.PLAYER_CONTROL_LOST = forceStop

function handlers.WEAPON_SLOT_CHANGED() cycle = nil end
function handlers.PLAYER_REGEN_ENABLED()
    adjust()
    adjustLead()
end

function ns.StartLearning()
    if type(ns.db.samples) ~= "table" then ns.db.samples = {} end
    if type(ns.db.reactions) ~= "table" then ns.db.reactions = {} end
    -- Saved by an earlier version, which took stops from 0.1 s on.
    local kept = {}
    for _, ms in ipairs(ns.db.reactions) do
        if type(ms) == "number" and ms >= REACT_MIN * 1000 and ms <= REACT_MAX * 1000 then kept[#kept + 1] = ms end
    end
    ns.db.reactions = kept
    local speed = GetUnitSpeed("player")
    moving = readable(speed, "number") and speed > 0
    -- pcall: an event this client does not know must not stop the others.
    for event in pairs(handlers) do
        if event:find("^UNIT_") then
            pcall(events.RegisterUnitEvent, events, event, "player")
        else
            pcall(events.RegisterEvent, events, event)
        end
    end
    events:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)
end

-- Called when the player sets the time by hand: old stops no longer count.
function ns.ForgetSamples()
    if ns.db then ns.db.samples = {} end
end

-- The same for leadMs.
function ns.ForgetReactions()
    if ns.db then ns.db.reactions = {} end
end
