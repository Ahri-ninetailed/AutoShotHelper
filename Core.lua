-- Auto Shot Helper: shows a hunter when to stand still so that Auto Shot is not late.
--
-- Timing comes only from the PLAYER_SWING event. Blizzard's ranged swing bar is
-- just the canvas: we add our own textures to it, never read its private fields,
-- never hook its functions and never write into its tables.

local ADDON_NAME, ns = ...
local L = ns.L

local PREFIX = "|cffffa040Auto Shot Helper|r: "
local SWING_TYPES = Enum and Enum.PlayerSwingType or {}
local RANGED = SWING_TYPES.Ranged or 2
local AUTO_SHOT = 75
local RANGE_INTERVAL = 0.05
local MAX_LATENCY_MS = 400
-- The stop signal must come clearly after the shot that begins the cycle: on
-- a fast bow it would otherwise sound together with that shot.
local MIN_SIGNAL_GAP = 0.25
-- A shot that has not come by the end of the bar is waited for this long
-- with the zone still shown: stand until it comes.
local HOLD_MAX = 1.5
-- A cycle whose attack speed differs from the next one by more than this
-- changed speed half-way (a haste effect began or ended).
ns.SPEED_CHANGE = 0.02

-- Game sounds by SOUNDKIT id; the names are in Locale.lua.
ns.SOUNDS = {
    { key = "coins", kit = 120 },
    { key = "raidWarning", kit = 8959 },
    { key = "chain", kit = 1212 },
    { key = "countdownEnd", kit = 25478 },
    { key = "timerTick", kit = 158565 },
    { key = "alarm1", kit = 18871 },
    { key = "alarm2", kit = 12867 },
    { key = "bossEmote", kit = 12197 },
    { key = "bossWhisper", kit = 37666 },
    { key = "roleCheck", kit = 17317 },
    { key = "friendOnline", kit = 18019 },
    { key = "click", kit = 856 },
    { key = "waypoint", kit = 170269 },
    { key = "lossOfControl", kit = 34468 },
    { key = "trapReady", kit = 28814 },
    { key = "bobber", kit = 3407 },
    { key = "pvpUpdate", kit = 4574 },
    { key = "gmWarning", kit = 15273 },
}

local function isListedSound(kit)
    for _, sound in ipairs(ns.SOUNDS) do
        if sound.kit == kit then return true end
    end
    return false
end

-- Range of the stand-still time, for the slider and for learning.
ns.STAND_MIN, ns.STAND_MAX = 500, 1000
-- How often the statistics may come by themselves, in fights.
ns.STATS_EVERY_MIN, ns.STATS_EVERY_MAX = 5, 50

ns.DEFAULTS = {
    zone = true,
    -- Measured in game (2026-12-21): with the world latency taken out, stops
    -- 0.52 s or less before the shot were late and 0.54 s or more were on time.
    -- 600 leaves a margin; learning finds the player's own value from there.
    standMs = 600,
    learn = true,
    -- Fit "How early" to how soon the player stops after the stop signal.
    learnLead = true,
    addLatency = true,
    range = true,
    lateText = true,
    timerSize = 10,
    sound = true,
    soundKit = 1212,
    volume = 100,
    -- Starts a little early: a late stop costs about 0.5 s, an early one about
    -- 0.1 s. "Fit to my reaction" moves it from there (in game it settled
    -- between 310 and 450).
    leadMs = 350,
    -- Standing and shooting, a sound every two seconds would only tire.
    movingOnly = true,
    shotSound = false,
    shotKit = 1212,
    shotMovingOnly = false,
    -- Chat: the learning reports, and the statistics every few fights.
    learnMessages = true,
    statsReport = false,
    statsEvery = 20,
}

local db
local events = CreateFrame("Frame")
local driver = CreateFrame("Frame")
local handlers = {}
-- duration, deadline, stand, signalAt, warned, ended, drawnWidth; moved: the
-- player moved since the shot that started it.
local swing = {}
local lastDeadline -- when the shot that has not come yet was due
local lateToken = 0
-- autoRepeat is nil until the game says: after /reload in a fight Auto Shot
-- may already be on, and START_AUTOREPEAT_SPELL does not come again.
local moving, autoRepeat, editMode = false, nil, false
-- True on the very first run, when there were no saved settings yet.
local firstRun = false
local attachFailed

-- Blizzard's ranged bar and what we put on it.
local canvas, zone, zoneLine, signalLine, rangeFrame, rangeStrip, lateText
local timeLabel, timeFont, timeFlags, timeSizeChanged

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

function ns.Say(text) print(PREFIX .. text) end

-- Stats.lua came with 1.0.1. After an update without a full game restart the
-- game has not loaded it yet: say so instead of failing.
function ns.OpenStats()
    if ns.ShowStats then ns.ShowStats() else ns.Say(L.RESTART_FOR_STATS) end
end

-- Values the client hides from addons must not be compared or calculated with.
local function isHidden(value)
    if issecretvalue and issecretvalue(value) then return true end
    if canaccessvalue and not canaccessvalue(value) then return true end
    return false
end

local function readable(value, wanted)
    return not isHidden(value) and type(value) == wanted
end

function ns.SwingBarsEnabled()
    return C_CVar.GetCVarBool("showSwingTimer") == true
end

-- Sound, channel, no duplicates, finish callback, priority, volume (0 to 1).
local function playOnce(kit, volume)
    pcall(C_Sound.PlaySound, kit, "Master", false, false, nil, volume)
end

-- The game never plays a sound louder than its Master volume. Playing a second
-- copy at the same moment was tried and did not sound any louder in game.
function ns.Play(kit)
    local volume = db.volume / 100
    if volume > 0 then playOnce(kit, volume) end
end

local function standSeconds()
    local ms = db.standMs
    if db.addLatency then
        local _, _, _, world = GetNetStats()
        if readable(world, "number") then ms = ms + math.min(world, MAX_LATENCY_MS) end
    end
    return ms / 1000
end

-- When the stop signal plays, in seconds before the shot; nil when it is off
-- or the cycle is too short to leave room for it. On a fast bow (or with a
-- long "How early") it comes MIN_SIGNAL_GAP after the shot instead, as long as
-- that is still before the zone.
local function signalSeconds()
    if not db.sound then return nil end
    local at = math.min(swing.stand + db.leadMs / 1000, swing.duration - MIN_SIGNAL_GAP)
    if at < swing.stand then return nil end
    return at
end

---------------------------------------------------------------------------
-- Marks on the bar
---------------------------------------------------------------------------

-- A size in the bar's units, rounded to whole screen pixels and never thinner
-- than minPixels. A 1-unit line on a bar made small in Edit Mode is under one
-- pixel, and the game does not draw it at all.
local function snapped(units, minPixels)
    local scale = canvas:GetEffectiveScale()
    local _, screenHeight = GetPhysicalScreenSize()
    if not (readable(scale, "number") and scale > 0 and readable(screenHeight, "number") and screenHeight > 0) then
        return units
    end
    local unitsPerPixel = 768 / screenHeight / scale
    local pixels = math.max(minPixels, math.floor(units / unitsPerPixel + 0.5))
    return pixels * unitsPerPixel
end

-- The range strip takes the same share of the bar's height at any Edit Mode
-- height: 3 units on the standard bar (22 units inside its frame), two pixels
-- on the lowest one (7 units), where 3 units covered half the bar.
local STRIP_UNITS, STANDARD_HEIGHT = 3, 22
local stripForHeight

local function sizeLines()
    zoneLine:SetWidth(snapped(2, 2))
    signalLine:SetWidth(snapped(1, 2))
    local height = canvas:GetHeight()
    stripForHeight = height
    local units = STRIP_UNITS
    if readable(height, "number") and height > 0 then
        units = math.min(STRIP_UNITS, height * STRIP_UNITS / STANDARD_HEIGHT)
    end
    rangeStrip:SetHeight(snapped(units, 2))
end

local function hideMarks()
    if not canvas then return end
    zone:Hide()
    zoneLine:Hide()
    signalLine:Hide()
    swing.drawnWidth = nil
end

local function drawMarks()
    if not canvas then return end
    local width = canvas:GetWidth()
    if not swing.deadline or editMode or not db.zone or not readable(width, "number") or width <= 0 then
        hideMarks()
        return
    end
    swing.drawnWidth = width
    sizeLines()
    zone:SetWidth(math.max(1, width * math.min(1, swing.stand / swing.duration)))
    zone:Show()
    zoneLine:Show()

    local signalAt = swing.signalAt
    if signalAt and db.leadMs > 0 and not swing.ended then
        local x = width * (1 - signalAt / swing.duration)
        signalLine:ClearAllPoints()
        signalLine:SetPoint("TOP", canvas, "TOPLEFT", x, 0)
        signalLine:SetPoint("BOTTOM", canvas, "BOTTOMLEFT", x, 0)
        signalLine:Show()
    else
        signalLine:Hide()
    end
end

local function stopSwing()
    swing.deadline = nil
    driver:SetScript("OnUpdate", nil)
    hideMarks()
end

local function updateSwing()
    local remaining = swing.deadline - GetTime()
    if not swing.warned and swing.signalAt and remaining <= swing.signalAt then
        swing.warned = true
        -- "Only when I run": any movement since the last shot counts, so a
        -- player who stopped a little early still hears it.
        if autoRepeat and (swing.moved or not db.movingOnly) then
            ns.Play(db.soundKit)
            if ns.StopSignalPlayed then ns.StopSignalPlayed() end
        end
    end
    if remaining > 0 then
        if canvas and db.zone and not editMode and canvas:GetWidth() ~= swing.drawnWidth then
            drawMarks() -- the bar was resized or has just got its size
        end
    elseif autoRepeat == false or remaining <= -HOLD_MAX then
        stopSwing() -- no shot is coming, or something else holds it up
    elseif not swing.ended then
        -- Blizzard empties its bar now; the zone stays until the shot comes.
        swing.ended = true
        if canvas then signalLine:Hide() end
    end
end

local function startSwing(duration)
    swing.duration = duration
    swing.deadline = GetTime() + duration
    swing.stand = standSeconds()
    swing.signalAt = signalSeconds()
    swing.warned = false
    swing.ended = false
    swing.moved = moving
    drawMarks()
    driver:SetScript("OnUpdate", updateSwing)
end

---------------------------------------------------------------------------
-- How late the shot was
---------------------------------------------------------------------------

-- On-time shots come within about 0.1 s of the bar's end. Much later than
-- LATE_MAX means Auto Shot was held up by something else (range, a lost
-- target), and a number would only confuse.
local LATE_MIN, LATE_MAX, LATE_SHOWN = 0.15, 1.5, 1.5

local function hideLate()
    lateToken = lateToken + 1
    if lateText then lateText:Hide() end
end

local function showLate(late)
    if not lateText or editMode or not db.lateText then return end
    lateText:SetFont(timeFont and timeFont[1] or STANDARD_TEXT_FONT, db.timerSize + 2, "OUTLINE")
    lateText:SetFormattedText("+%.2f", late)
    lateText:Show()
    lateToken = lateToken + 1
    local token = lateToken
    C_Timer.After(LATE_SHOWN, function()
        if token == lateToken then lateText:Hide() end
    end)
end

---------------------------------------------------------------------------
-- Range strip
---------------------------------------------------------------------------

-- True while Auto Shot cannot reach the current target: too close (under about
-- 9.4 yards) or too far (over about 36.3). This is the game's own answer; nil
-- (no target, a dead or friendly one) shows nothing.
local function outOfReach()
    if not UnitExists("target") then return false end
    local inRange = C_SwingTimer.IsTargetWithinSwingRange(RANGED)
    if readable(inRange, "nil") and C_Spell and C_Spell.IsSpellInRange then
        -- Some targets have no distance the swing timer can use: it answers
        -- nil, and Blizzard's bar does not dim either. Auto Shot's own range
        -- still answers for them (seen in game on 2026-12-21). Only for a live
        -- enemy: nil also means a dead or friendly target.
        local enemy, dead = UnitCanAttack("player", "target"), UnitIsDeadOrGhost("target")
        if readable(enemy, "boolean") and enemy and not (readable(dead, "boolean") and dead) then
            inRange = C_Spell.IsSpellInRange(AUTO_SHOT, "target")
        end
    end
    return readable(inRange, "boolean") and not inRange
end

local function updateRange()
    local show = not editMode and db.range and outOfReach()
    if show and canvas:GetHeight() ~= stripForHeight then
        sizeLines() -- the bar got its height or was made lower or taller
    end
    rangeStrip:SetShown(show)
end

---------------------------------------------------------------------------
-- Blizzard's bar
---------------------------------------------------------------------------

local function applyTimerSize()
    if not timeLabel then return end
    if db.timerSize ~= ns.DEFAULTS.timerSize then
        timeLabel:SetFont(timeFont[1], db.timerSize, timeFlags)
        timeSizeChanged = true
    elseif timeSizeChanged then
        timeLabel:SetFont(timeFont[1], timeFont[2], timeFlags)
        timeSizeChanged = false
    end
end

local function attach()
    if canvas or attachFailed or not SwingTimerRangedFrame then return end
    local frame = SwingTimerRangedFrame
    local ok, err = pcall(function()
        if frame:IsForbidden() then error("the bar is forbidden") end
        local bar = frame:GetStatusBar()

        -- ARTWORK above the bar's fill, below its OVERLAY pip and labels.
        zone = bar:CreateTexture(nil, "ARTWORK", nil, 2)
        zone:SetPoint("TOPRIGHT")
        zone:SetPoint("BOTTOMRIGHT")
        zone:SetColorTexture(1, 0.55, 0.1, 0.45)
        zoneLine = bar:CreateTexture(nil, "ARTWORK", nil, 3)
        zoneLine:SetPoint("TOPLEFT", zone)
        zoneLine:SetPoint("BOTTOMLEFT", zone)
        zoneLine:SetColorTexture(1, 0.75, 0.25, 1)
        signalLine = bar:CreateTexture(nil, "ARTWORK", nil, 3)
        signalLine:SetColorTexture(1, 1, 0.6, 0.9)

        -- Blizzard dims the status bar when the target is out of range, so the
        -- strip sits on a frame of its own. It is a child of the bar's frame:
        -- hidden with it, and its OnUpdate runs only while the bar is shown.
        rangeFrame = CreateFrame("Frame", nil, frame)
        rangeFrame:SetAllPoints(bar)
        rangeFrame:SetFrameLevel(bar:GetFrameLevel() + 1)
        rangeStrip = rangeFrame:CreateTexture(nil, "OVERLAY")
        rangeStrip:SetPoint("BOTTOMLEFT")
        rangeStrip:SetPoint("BOTTOMRIGHT")
        rangeStrip:SetColorTexture(1, 0.2, 0.15)
        rangeStrip:Hide()
        lateText = rangeFrame:CreateFontString(nil, "OVERLAY")
        lateText:SetPoint("BOTTOMRIGHT", rangeFrame, "TOPRIGHT", 0, 2)
        lateText:SetTextColor(1, 0.3, 0.2)
        lateText:Hide()
        local elapsed = 0
        rangeFrame:SetScript("OnUpdate", function(_, delta)
            elapsed = elapsed + delta
            if elapsed < RANGE_INTERVAL then return end
            elapsed = 0
            updateRange()
        end)

        local label = frame:GetTimeLabel()
        local font, size, flags = label:GetFont()
        if font and size then
            timeLabel, timeFont, timeFlags = label, { font, size }, flags or ""
        end
        canvas = bar
    end)
    if not ok then
        -- Not again: a second try would make a second set of marks.
        attachFailed = true
        if rangeFrame then rangeFrame:SetScript("OnUpdate", nil) end
        ns.Say(L.BAR_MISSING .. " (" .. tostring(err) .. ")")
        return
    end
    sizeLines()
    hideMarks()
    applyTimerSize()
end

-- Called by the options window after any change.
function ns.Refresh()
    if swing.deadline then
        swing.stand = standSeconds()
        swing.signalAt = signalSeconds()
        drawMarks()
    end
    applyTimerSize()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

-- True when the attack speed stayed the same: a haste effect that ends
-- half-way makes the shot come later through no fault of the player.
local function sameSpeed(duration)
    return swing.duration and readable(duration, "number")
        and math.abs(duration - swing.duration) <= swing.duration * ns.SPEED_CHANGE
end

function handlers.PLAYER_SWING(duration, swingType)
    if not readable(swingType, "number") or swingType ~= RANGED then return end
    -- A ranged swing means Auto Shot is on (after /reload we did not know).
    if autoRepeat == nil then autoRepeat = true end
    local ran = swing.moved == true
    if db.shotSound and (ran or not db.shotMovingOnly) then ns.Play(db.shotKit) end
    if lastDeadline and autoRepeat and sameSpeed(duration) then
        local late = GetTime() - lastDeadline
        local shown = late >= LATE_MIN and late <= LATE_MAX
        if shown then showLate(late) end
        if ns.CountShot then ns.CountShot(ran, shown and late or nil, swing.duration) end
    end
    lastDeadline = nil
    if readable(duration, "number") and duration > 0 then
        startSwing(duration)
        lastDeadline = swing.deadline
    else
        stopSwing()
    end
end

-- Blizzard restarts its bar here without PLAYER_SWING, for a time we do not know.
function handlers.WEAPON_SLOT_CHANGED()
    lastDeadline = nil
    stopSwing()
end

function handlers.PLAYER_STARTED_MOVING()
    moving = true
    swing.moved = true
end
function handlers.PLAYER_STOPPED_MOVING() moving = false end
-- The first shot after switching Auto Shot on comes after its own wind-up.
function handlers.START_AUTOREPEAT_SPELL()
    autoRepeat = true
    lastDeadline = nil
    swing.moved = moving
end
function handlers.STOP_AUTOREPEAT_SPELL() autoRepeat = false end

-- Line thickness is in screen pixels, so it changes with the UI scale.
function handlers.UI_SCALE_CHANGED()
    if canvas then sizeLines() end
end
handlers.DISPLAY_SIZE_CHANGED = handlers.UI_SCALE_CHANGED

function handlers.PLAYER_LOGIN()
    -- Once ever: how to use it and where the options are.
    if firstRun then ns.Say(L.WELCOME) end
    attach()
    local speed = GetUnitSpeed("player")
    moving = readable(speed, "number") and speed > 0
    ns.SetupMinimap()
    -- Said once, not at every login: the bars may be off on purpose, for the
    -- sounds alone. Said again if they are turned on and off again.
    local marks = db.zone or db.range or db.lateText
    if ns.SwingBarsEnabled() then
        db.barOffSaid = nil
        if not canvas and not attachFailed then ns.Say(L.BAR_MISSING) end
    elseif marks and not db.barOffSaid then
        db.barOffSaid = true
        ns.Say(L.BAR_OFF)
    end
end

local function start()
    firstRun = AutoShotHelperDB == nil
    AutoShotHelperDB = AutoShotHelperDB or {}
    db = AutoShotHelperDB
    ns.db = db
    for key, value in pairs(ns.DEFAULTS) do
        if type(db[key]) ~= type(value) then db[key] = value end
    end
    db.version = 1
    -- A sound no longer in the list falls back to the default.
    if not isListedSound(db.soundKit) then db.soundKit = ns.DEFAULTS.soundKit end
    if not isListedSound(db.shotKit) then db.shotKit = ns.DEFAULTS.shotKit end
    db.volume = math.max(0, math.min(db.volume, 100))
    db.standMs = math.max(ns.STAND_MIN, math.min(db.standMs, ns.STAND_MAX))
    db.statsEvery = math.max(ns.STATS_EVERY_MIN, math.min(db.statsEvery, ns.STATS_EVERY_MAX))
    -- Minimap button and the game's addon menu (LibDBIcon keeps its state here).
    if type(db.minimap) ~= "table" then db.minimap = { showInCompartment = true } end
    attach()
    ns.SetupOptions()
    ns.StartLearning()
    -- pcall: an event this client does not know must not stop the others.
    for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        editMode = true
        hideMarks()
        hideLate()
    end, events)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        editMode = false
        if canvas then sizeLines() end -- the bar may have been resized
        drawMarks()
    end, events)
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, ...)
    if event ~= "ADDON_LOADED" then
        handlers[event](...)
        return
    end
    local name = ...
    if name == ADDON_NAME then
        local _, class = UnitClass("player")
        if class == "HUNTER" then
            start()
        else
            events:UnregisterEvent("ADDON_LOADED")
        end
    elseif name == "Blizzard_SwingTimer" and db then
        attach()
    end
end)

SLASH_AUTOSHOTHELPER1 = "/ash"
SLASH_AUTOSHOTHELPER2 = "/autoshothelper"
SlashCmdList.AUTOSHOTHELPER = function(message)
    if not db then
        ns.Say(L.HUNTER_ONLY)
    elseif type(message) == "string" and message:lower():match("^%s*stats%s*$") then
        ns.OpenStats()
    else
        ns.OpenOptions()
    end
end
