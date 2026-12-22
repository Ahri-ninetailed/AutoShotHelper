-- Statistics: how many shots came late after running between shots and
-- without running, and how much time that cost. It adds up the same numbers
-- the bar shows in red, so the player can see whether running pays off.
--
-- Two counts are kept. One since the player logged in (a new login starts it
-- over, /reload keeps it), shown on request. One for the last few fights in
-- which the player shot, which can come to the chat by itself.

local _, ns = ...
local L = ns.L

local function blank()
    return {
        shots = 0,
        ran = 0, ranLate = 0, ranLost = 0, ranLostShots = 0,
        stoodLate = 0, stoodLost = 0,
    }
end

local function sinceLogin()
    local stats = blank()
    stats.since = time()
    return stats
end

local function lastFights()
    local stats = blank()
    stats.fights = 0
    return stats
end

-- The saved table, repaired if a value in it is missing or of a wrong type.
local function saved(key, make)
    local stats = ns.db[key]
    if type(stats) ~= "table" then
        stats = make()
        ns.db[key] = stats
    end
    for field, value in pairs(make()) do
        if type(stats[field]) ~= type(value) then stats[field] = value end
    end
    return stats
end

local function total() return saved("stats", sinceLogin) end
local function period() return saved("statsPeriod", lastFights) end

local function add(stats, ran, late, duration)
    stats.shots = stats.shots + 1
    if ran then stats.ran = stats.ran + 1 end
    if not late then return end
    if ran then
        stats.ranLate = stats.ranLate + 1
        stats.ranLost = stats.ranLost + late
        if duration and duration > 0 then stats.ranLostShots = stats.ranLostShots + late / duration end
    else
        stats.stoodLate = stats.stoodLate + 1
        stats.stoodLost = stats.stoodLost + late
    end
end

-- Called by Core.lua for each shot that ended a known swing. ran: the player
-- moved since the previous shot. late: the red number (nil if the shot was on
-- time or too late to blame on standing). duration: the time between shots.
function ns.CountShot(ran, late, duration)
    if not ns.db then return end
    add(total(), ran, late, duration)
    add(period(), ran, late, duration)
end

local function number(value, digits)
    local text = ("%." .. digits .. "f"):format(value)
    return (text:gsub("%.", L.DECIMAL))
end

local function median(list)
    local sorted = {}
    for i, value in ipairs(list) do sorted[i] = value end
    table.sort(sorted)
    local n = #sorted
    if n % 2 == 1 then return sorted[(n + 1) / 2] end
    return (sorted[n / 2] + sorted[n / 2 + 1]) / 2
end

local function report(stats, header)
    ns.Say(header)
    local share = 0
    if stats.ran > 0 then share = math.floor(stats.ranLostShots / stats.ran * 100 + 0.5) end
    print("   " .. L.STATS_RAN:format(L.SHOTS(stats.ran), stats.ranLate, number(stats.ranLost, 1),
        number(stats.ranLostShots, 1), share))
    print("   " .. L.STATS_STOOD:format(L.SHOTS(stats.shots - stats.ran), stats.stoodLate, number(stats.stoodLost, 1)))
    -- Reactions are noted only while "Fit to my reaction" is on: off, the
    -- saved ones would be old.
    local reactions = ns.db.reactions
    if ns.StopMomentOn() and ns.db.learnLead and type(reactions) == "table" and #reactions >= 5 then
        print("   " .. L.STATS_REACT:format(number(median(reactions) / 1000, 2), ns.db.leadMs))
    end
end

-- Prints the statistics since login to the chat window.
function ns.ShowStats()
    if not ns.db then return end
    local stats = total()
    local since = date("%H:%M", stats.since)
    if stats.shots == 0 then
        ns.Say(L.STATS_NONE:format(since))
        return
    end
    report(stats, L.STATS_SINCE:format(since, L.SHOTS(stats.shots)))
end

-- statsPeriod.fightStart: the shots counted when the current fight began, nil
-- out of combat. It is saved with the count, so a /reload in the middle of a
-- fight keeps it.

-- Called when the report is turned on or its interval changes.
function ns.ResetStatsPeriod()
    if not ns.db then return end
    local fighting = period().fightStart ~= nil
    ns.db.statsPeriod = lastFights()
    if fighting then ns.db.statsPeriod.fightStart = 0 end
end

-- Only fights in which the player shot count.
local function fightEnded()
    local stats = period()
    local start = stats.fightStart
    stats.fightStart = nil
    if type(start) ~= "number" or stats.shots <= start then return end
    stats.fights = stats.fights + 1
    if stats.fights >= ns.db.statsEvery then
        if ns.db.statsReport then report(stats, L.STATS_PERIOD:format(stats.fights, L.SHOTS(stats.shots))) end
        ns.db.statsPeriod = lastFights()
    end
end

local handlers = {}

function handlers.PLAYER_REGEN_DISABLED()
    if not ns.db then return end
    local stats = period()
    stats.fightStart = stats.shots
end

function handlers.PLAYER_REGEN_ENABLED()
    if ns.db then fightEnded() end
end

-- A new login starts the count since login over; /reload keeps it.
function handlers.PLAYER_ENTERING_WORLD(isInitialLogin)
    if not ns.db then return end
    if isInitialLogin == true then ns.db.stats = sinceLogin() end
    -- The fight ended during a /reload or while the player was away.
    if period().fightStart ~= nil and not InCombatLockdown() then fightEnded() end
end

local events = CreateFrame("Frame")
for event in pairs(handlers) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)
