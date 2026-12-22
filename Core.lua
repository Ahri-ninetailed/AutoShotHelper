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
    -- The zone turns red while the player runs inside it.
    zoneRed = true,
    -- The thin line a little before the zone: time to stop. The zone, the line
    -- and the stop signal are turned on and off each on its own.
    stopLine = true,
    -- Measured in game (2026-12-21): with the world latency taken out, stops
    -- 0.52 s or less before the shot were late and 0.54 s or more were on time.
    -- 600 leaves a margin; learning finds the player's own value from there.
    standMs = 600,
    learn = true,
    -- Fit leadMs to how soon the player stops after the line or the sound.
    learnLead = true,
    addLatency = true,
    range = true,
    lateText = true,
    timerSize = 10,
    sound = true,
    soundKit = 1212,
    volume = 100,
    -- How long before the zone the line stands and the stop signal plays.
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
-- duration, deadline, stand, signalAt, warned, ended; moved: the player moved
-- since the shot that started it.
local swing = {}
local lastDeadline -- when the shot that has not come yet was due
-- autoRepeat is nil until the game says: after /reload in a fight Auto Shot
-- may already be on, and START_AUTOREPEAT_SPELL does not come again.
local moving, autoRepeat, editMode = false, nil, false
-- When the player last stopped moving: the preview's pretend shot waits for it.
local stoppedAt = 0
-- True on the very first run, when there were no saved settings yet.
local firstRun = false
local attachFailed

-- Our marks on Blizzard's ranged bar (newMarks), and the bar's time label.
local real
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

-- The moment to stop is shown by the thin line, by the stop signal or by both.
function ns.StopMomentOn()
    return db.sound or db.stopLine
end

-- The moment to stop in cycle s, in seconds before the shot: the line stands
-- there and the stop signal plays then. nil when both are off or the cycle is
-- too short to leave room for it. On a fast bow (or with a long leadMs) it
-- comes MIN_SIGNAL_GAP after the shot instead, as long as that is still before
-- the zone.
local function signalSeconds(s)
    if not ns.StopMomentOn() then return nil end
    local at = math.min(s.stand + db.leadMs / 1000, s.duration - MIN_SIGNAL_GAP)
    if at < s.stand then return nil end
    return at
end

---------------------------------------------------------------------------
-- Marks on a bar
---------------------------------------------------------------------------

-- The same marks go on Blizzard's ranged bar and on the preview's copy of it
-- (/ash test). m is one set of marks (newMarks); s is the cycle it shows:
-- duration, deadline, stand, signalAt, ended.

-- A size in the bar's units, rounded to whole screen pixels and never thinner
-- than minPixels. A 1-unit line on a bar made small in Edit Mode is under one
-- pixel, and the game does not draw it at all.
local function snapped(m, units, minPixels)
    local scale = m.bar:GetEffectiveScale()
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

local function sizeLines(m)
    m.zoneLine:SetWidth(snapped(m, 2, 2))
    m.signalLine:SetWidth(snapped(m, 1, 2))
    local height = m.bar:GetHeight()
    m.stripForHeight = height
    local units = STRIP_UNITS
    if readable(height, "number") and height > 0 then
        units = math.min(STRIP_UNITS, height * STRIP_UNITS / STANDARD_HEIGHT)
    end
    m.rangeStrip:SetHeight(snapped(m, units, 2))
end

-- True while the player runs inside the zone of cycle s: the shot is being
-- held up. Not once Auto Shot is off: then no shot is coming.
local function runningInZone(s)
    if not (db.zoneRed and moving and s.deadline) then return false end
    if s == swing and autoRepeat == false then return false end
    return s.deadline - GetTime() <= s.stand
end

-- The zone is orange, or red while the player runs inside it.
local function paint(m, red)
    if m.red == red then return end
    m.red = red
    if red then
        m.zone:SetColorTexture(1, 0.12, 0.08, 0.6)
        m.zoneLine:SetColorTexture(1, 0.35, 0.3, 1)
    else
        m.zone:SetColorTexture(1, 0.55, 0.1, 0.45)
        m.zoneLine:SetColorTexture(1, 0.75, 0.25, 1)
    end
end

local function hideMarks(m)
    if not m then return end
    m.zone:Hide()
    m.zoneLine:Hide()
    m.signalLine:Hide()
    m.drawnWidth = nil
end

local function drawMarks(m, s)
    if not m then return end
    local width = m.bar:GetWidth()
    if not s.deadline or editMode or not (db.zone or db.stopLine) or not readable(width, "number") or width <= 0 then
        hideMarks(m)
        return
    end
    m.drawnWidth = width
    sizeLines(m)
    m.zone:SetWidth(math.max(1, width * math.min(1, s.stand / s.duration)))
    paint(m, runningInZone(s))
    m.zone:SetShown(db.zone)
    m.zoneLine:SetShown(db.zone)

    local signalAt = s.signalAt
    if db.stopLine and signalAt and not s.ended then
        local x = width * (1 - signalAt / s.duration)
        m.signalLine:ClearAllPoints()
        m.signalLine:SetPoint("TOP", m.bar, "TOPLEFT", x, 0)
        m.signalLine:SetPoint("BOTTOM", m.bar, "BOTTOMLEFT", x, 0)
        m.signalLine:Show()
    else
        m.signalLine:Hide()
    end
end

-- Each frame of a cycle: the zone's colour, and a bar that was resized or has
-- just got its size.
local function followMarks(m, s)
    if not m or not (db.zone or db.stopLine) or editMode then return end
    if m.bar:GetWidth() ~= m.drawnWidth then drawMarks(m, s) end
    paint(m, runningInZone(s))
end

---------------------------------------------------------------------------
-- How late the shot was
---------------------------------------------------------------------------

-- On-time shots come within about 0.1 s of the bar's end. Much later than
-- LATE_MAX means Auto Shot was held up by something else (range, a lost
-- target), and a number would only confuse.
local LATE_MIN, LATE_MAX, LATE_SHOWN = 0.15, 1.5, 1.5

local function hideLate(m)
    if not m then return end
    m.lateToken = m.lateToken + 1
    m.lateText:Hide()
end

local function showLate(m, late)
    if not m or editMode or not db.lateText then return end
    m.lateText:SetFont(timeFont and timeFont[1] or STANDARD_TEXT_FONT, db.timerSize + 2, "OUTLINE")
    m.lateText:SetFormattedText("+%.2f", late)
    m.lateText:Show()
    m.lateToken = m.lateToken + 1
    local token = m.lateToken
    C_Timer.After(LATE_SHOWN, function()
        if token == m.lateToken then m.lateText:Hide() end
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

local function updateRange(m)
    local show = not editMode and db.range and outOfReach()
    if show and m.bar:GetHeight() ~= m.stripForHeight then
        sizeLines(m) -- the bar got its height or was made lower or taller
    end
    m.rangeStrip:SetShown(show)
end

---------------------------------------------------------------------------
-- One set of marks
---------------------------------------------------------------------------

-- bar: the status bar to draw on; holder: the frame around it.
local function newMarks(bar, holder)
    local m = { bar = bar, lateToken = 0 }
    -- ARTWORK above the bar's fill, below its OVERLAY pip and labels.
    m.zone = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    m.zone:SetPoint("TOPRIGHT")
    m.zone:SetPoint("BOTTOMRIGHT")
    m.zoneLine = bar:CreateTexture(nil, "ARTWORK", nil, 3)
    m.zoneLine:SetPoint("TOPLEFT", m.zone)
    m.zoneLine:SetPoint("BOTTOMLEFT", m.zone)
    m.signalLine = bar:CreateTexture(nil, "ARTWORK", nil, 3)
    m.signalLine:SetColorTexture(1, 1, 0.6, 0.9)
    paint(m, false)

    -- Blizzard dims the status bar when the target is out of range, so the
    -- strip sits on a frame of its own. It is a child of the bar's frame:
    -- hidden with it, and its OnUpdate runs only while the bar is shown.
    m.rangeFrame = CreateFrame("Frame", nil, holder)
    m.rangeFrame:SetAllPoints(bar)
    m.rangeFrame:SetFrameLevel(bar:GetFrameLevel() + 1)
    m.rangeStrip = m.rangeFrame:CreateTexture(nil, "OVERLAY")
    m.rangeStrip:SetPoint("BOTTOMLEFT")
    m.rangeStrip:SetPoint("BOTTOMRIGHT")
    m.rangeStrip:SetColorTexture(1, 0.2, 0.15)
    m.rangeStrip:Hide()
    m.lateText = m.rangeFrame:CreateFontString(nil, "OVERLAY")
    m.lateText:SetPoint("BOTTOMRIGHT", m.rangeFrame, "TOPRIGHT", 0, 2)
    m.lateText:SetTextColor(1, 0.3, 0.2)
    m.lateText:Hide()
    local elapsed = 0
    m.rangeFrame:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < RANGE_INTERVAL then return end
        elapsed = 0
        updateRange(m)
    end)
    return m
end

---------------------------------------------------------------------------
-- Blizzard's bar
---------------------------------------------------------------------------

local function stopSwing()
    swing.deadline = nil
    driver:SetScript("OnUpdate", nil)
    hideMarks(real)
end

-- "Only when I run": any movement since the last shot counts, so a player who
-- stopped a little early still hears the stop signal.
local function stopSignalWanted(s)
    return db.sound and (s.moved or not db.movingOnly)
end

-- False too while the game hides the bar itself.
local function lineSeen(m)
    if not m then return false end
    local seen = m.signalLine:IsVisible()
    return readable(seen, "boolean") and seen
end

local function updateSwing()
    local remaining = swing.deadline - GetTime()
    if not swing.warned and swing.signalAt and remaining <= swing.signalAt then
        swing.warned = true
        if autoRepeat then
            local heard = stopSignalWanted(swing)
            if heard then ns.Play(db.soundKit) end
            -- Only a moment the player could notice says how fast they react.
            if (heard and db.volume > 0) or lineSeen(real) then ns.StopMomentShown() end
        end
    end
    if remaining <= 0 then
        if autoRepeat == false or remaining <= -HOLD_MAX then
            stopSwing() -- no shot is coming, or something else holds it up
            return
        elseif not swing.ended then
            -- Blizzard empties its bar now; the zone stays until the shot comes.
            swing.ended = true
            if real then real.signalLine:Hide() end
        end
    end
    followMarks(real, swing)
end

local function startSwing(duration)
    swing.duration = duration
    swing.deadline = GetTime() + duration
    swing.stand = standSeconds()
    swing.signalAt = signalSeconds(swing)
    swing.warned = false
    swing.ended = false
    swing.moved = moving
    drawMarks(real, swing)
    driver:SetScript("OnUpdate", updateSwing)
end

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
    if real or attachFailed or not SwingTimerRangedFrame then return end
    local frame = SwingTimerRangedFrame
    local marks
    local ok, err = pcall(function()
        if frame:IsForbidden() then error("the bar is forbidden") end
        marks = newMarks(frame:GetStatusBar(), frame)
        local label = frame:GetTimeLabel()
        local font, size, flags = label:GetFont()
        if font and size then
            timeLabel, timeFont, timeFlags = label, { font, size }, flags or ""
        end
    end)
    if not ok then
        -- Not again: a second try would make a second set of marks.
        attachFailed = true
        if marks then marks.rangeFrame:SetScript("OnUpdate", nil) end
        ns.Say(L.BAR_MISSING .. " (" .. tostring(err) .. ")")
        return
    end
    real = marks
    sizeLines(real)
    hideMarks(real)
    applyTimerSize()
end

---------------------------------------------------------------------------
-- Preview: /ash test
---------------------------------------------------------------------------

-- A copy of Blizzard's ranged bar with the same marks, for a while out of
-- combat. Blizzard's own bar is shown by the game alone: showing it from addon
-- code would also move the frames stacked with it at the bottom of the screen.
-- The cycles run at the bow's speed and the signals play as set. The shots
-- are pretend: one comes once the bar has ended and the player has stood
-- still for the whole zone, so stopping inside the zone makes it late, as in a
-- fight. Nothing of it reaches learning or the statistics.
local PREVIEW_SECONDS = 30
local PREVIEW_SPEED = 2 -- without a ranged weapon
local PREVIEW_WIDTH, PREVIEW_HEIGHT = 426, 30 -- Blizzard's bar at its default size
local preview
local demo = {}

local function makePreview()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    -- The same art as Blizzard_SwingTimer.xml.
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetAtlas("ui-swingtimerbar-background")
    local border = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    border:SetAllPoints()
    border:SetAtlas("ui-swingtimerbar-frame")
    local bar = CreateFrame("StatusBar", nil, frame)
    bar:SetPoint("TOPLEFT", 5, -4)
    bar:SetPoint("BOTTOMRIGHT", -5, 4)
    bar:SetStatusBarTexture("ui-swingtimerbar-filling-ranged")
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    local pip = bar:CreateTexture(nil, "OVERLAY")
    pip:SetAtlas("ui-swingtimerbar-pip", true)
    pip:SetPoint("RIGHT", bar:GetStatusBarTexture(), "RIGHT")
    local shadow = bar:CreateTexture(nil, "OVERLAY")
    shadow:SetAtlas("ui-swingtimerbar-textshadow-left")
    shadow:SetWidth(171)
    shadow:SetPoint("TOPLEFT")
    shadow:SetPoint("BOTTOMLEFT")
    local title = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    title:SetPoint("LEFT", 10, 0)
    title:SetText(type(SWING_TIMER_RANGED) == "string" and SWING_TIMER_RANGED or "Ranged")
    local time = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    time:SetPoint("RIGHT", -10, 0)
    local font, _, flags = time:GetFont()
    return {
        frame = frame, bar = bar, pip = pip, shadow = shadow, title = title, time = time,
        font = font, flags = flags or "", marks = newMarks(bar, frame),
    }
end

-- Where Blizzard's bar is, at its size, scale and opacity, with its title and
-- time shown or not as in Edit Mode. A bar shown only in combat may not have
-- been placed yet: then a little below the middle of the screen. A bar on the
-- screen (visibility Always) would show its own "0.0" through the copy: then
-- just above it, or below it at the top of the screen. Its numbers are read,
-- never anchored to: our frame stays apart from Blizzard's.
local PREVIEW_GAP = 4
local function placePreview()
    local p = preview.frame
    p:ClearAllPoints()
    p:SetScale(1)
    p:SetAlpha(1)
    p:SetSize(PREVIEW_WIDTH, PREVIEW_HEIGHT)
    local placed = false
    local frame = SwingTimerRangedFrame
    if frame then
        pcall(function()
            if frame:IsForbidden() then return end
            local width, height = frame:GetWidth(), frame:GetHeight()
            local scale, base = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
            if readable(width, "number") and width > 0 and readable(height, "number") and height > 0
                and readable(scale, "number") and scale > 0 and readable(base, "number") and base > 0 then
                p:SetScale(scale / base)
                p:SetSize(width, height)
                -- At the same scale, the bar's centre is in our units too.
                local x, y = frame:GetCenter()
                if readable(x, "number") and readable(y, "number") then
                    local shown = frame:IsVisible()
                    if readable(shown, "boolean") and shown then
                        local top = UIParent:GetHeight()
                        top = readable(top, "number") and top > 0 and top * base / scale
                        local above = y + height / 2 + PREVIEW_GAP
                        if top and above + height > top then
                            p:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y - height / 2 - PREVIEW_GAP)
                        else
                            p:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x, above)
                        end
                    else
                        p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
                    end
                    placed = true
                end
            end
            -- The game makes the bar invisible while the action bar is
            -- replaced (a vehicle); 0.5 is the lowest opacity Edit Mode sets.
            local alpha = frame:GetAlpha()
            if readable(alpha, "number") then p:SetAlpha(math.max(alpha, 0.5)) end
            local titleShown = frame:GetTypeLabel():IsShown()
            if readable(titleShown, "boolean") then
                preview.title:SetShown(titleShown)
                preview.shadow:SetShown(titleShown)
            end
            local timeShown = frame:GetTimeLabel():IsShown()
            if readable(timeShown, "boolean") then preview.time:SetShown(timeShown) end
        end)
    end
    if not placed then p:SetPoint("CENTER", UIParent, "CENTER", 0, -150) end
end

local function previewTimeSize()
    if preview.font then preview.time:SetFont(preview.font, db.timerSize, preview.flags) end
end

local function startDemo()
    local _, _, speed = UnitAttackSpeed("player")
    demo.duration = readable(speed, "number") and speed > 0 and speed or PREVIEW_SPEED
    demo.deadline = GetTime() + demo.duration
    demo.stand = standSeconds()
    demo.signalAt = signalSeconds(demo)
    demo.warned = false
    demo.ended = false
    demo.moved = moving
    preview.bar:SetValue(0)
    preview.pip:Show()
    preview.time:SetFormattedText("%.1f", demo.duration)
    drawMarks(preview.marks, demo)
end

local function stopPreview()
    if not (preview and preview.frame:IsShown()) then return end
    preview.frame:SetScript("OnUpdate", nil)
    demo.deadline = nil
    hideMarks(preview.marks)
    hideLate(preview.marks)
    preview.frame:Hide()
    ns.Say(L.TEST_END)
end

local function updateDemo()
    local now = GetTime()
    if now >= demo.stopAt then
        stopPreview()
        return
    end
    local remaining = demo.deadline - now
    if not demo.warned and demo.signalAt and remaining <= demo.signalAt then
        demo.warned = true
        if stopSignalWanted(demo) then ns.Play(db.soundKit) end
    end
    if remaining > 0 then
        preview.bar:SetValue(1 - remaining / demo.duration)
        preview.time:SetFormattedText("%.1f", remaining)
    else
        if not demo.ended then
            -- As Blizzard's bar: it empties, the zone stays until the shot.
            demo.ended = true
            preview.bar:SetValue(0)
            preview.pip:Hide()
            preview.time:SetText("0.0")
            preview.marks.signalLine:Hide()
        end
        if not moving and now - stoppedAt >= demo.stand then
            -- The pretend shot: the bar has ended and the player has stood
            -- still for the whole zone.
            local late = math.max(0, stoppedAt + demo.stand - demo.deadline)
            if late >= LATE_MIN and late <= LATE_MAX then showLate(preview.marks, late) end
            if db.shotSound and (demo.moved or not db.shotMovingOnly) then ns.Play(db.shotKit) end
            startDemo()
            return
        end
    end
    if remaining <= -HOLD_MAX then
        hideMarks(preview.marks) -- as on Blizzard's bar: the zone goes after 1.5 s
    else
        followMarks(preview.marks, demo)
    end
end

function ns.TogglePreview()
    if preview and preview.frame:IsShown() then
        stopPreview()
        return
    end
    if InCombatLockdown() or editMode then
        ns.Say(L.TEST_UNAVAILABLE)
        return
    end
    if not preview then
        local ok, made = pcall(makePreview)
        if not ok then
            ns.Say(L.TEST_FAILED .. tostring(made))
            return
        end
        preview = made
    end
    placePreview()
    previewTimeSize()
    sizeLines(preview.marks)
    hideLate(preview.marks)
    preview.frame:Show()
    demo.stopAt = GetTime() + PREVIEW_SECONDS
    startDemo()
    preview.frame:SetScript("OnUpdate", updateDemo)
    ns.Say(L.TEST_START)
    -- The copy shows the marks anyway; in a fight there would be no bar for them.
    if not ns.SwingBarsEnabled() then ns.Say(L.TEST_BARS_OFF) end
end

-- New settings in the middle of cycle s.
local function refreshCycle(m, s)
    s.stand = standSeconds()
    s.signalAt = signalSeconds(s)
    -- The moment to stop is now in the past: a late signal would only mislead,
    -- and the stop after it would count as a reaction.
    if s.signalAt and s.deadline - GetTime() < s.signalAt then s.warned = true end
    drawMarks(m, s)
end

-- Called by the options window after any change.
function ns.Refresh()
    if swing.deadline then refreshCycle(real, swing) end
    if demo.deadline then
        refreshCycle(preview.marks, demo)
        previewTimeSize()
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
    stopPreview() -- a real shot: the preview would only be in the way
    -- A ranged swing means Auto Shot is on (after /reload we did not know).
    if autoRepeat == nil then autoRepeat = true end
    local ran = swing.moved == true
    if db.shotSound and (ran or not db.shotMovingOnly) then ns.Play(db.shotKit) end
    if lastDeadline and autoRepeat and sameSpeed(duration) then
        local late = GetTime() - lastDeadline
        local shown = late >= LATE_MIN and late <= LATE_MAX
        if shown then showLate(real, late) end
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
    demo.moved = true
end
function handlers.PLAYER_STOPPED_MOVING()
    moving = false
    stoppedAt = GetTime()
end
-- The first shot after switching Auto Shot on comes after its own wind-up.
function handlers.START_AUTOREPEAT_SPELL()
    autoRepeat = true
    lastDeadline = nil
    swing.moved = moving
end
function handlers.STOP_AUTOREPEAT_SPELL() autoRepeat = false end
-- The preview is for out of combat.
function handlers.PLAYER_REGEN_DISABLED() stopPreview() end

-- Line thickness is in screen pixels, so it changes with the UI scale.
function handlers.UI_SCALE_CHANGED()
    if real then sizeLines(real) end
    if preview then sizeLines(preview.marks) end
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
    local marks = db.zone or db.stopLine or db.range or db.lateText
    if ns.SwingBarsEnabled() then
        db.barOffSaid = nil
        if not real and not attachFailed then ns.Say(L.BAR_MISSING) end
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
    -- Until 1.2.0 turning the zone off hid the line too: whoever wanted no
    -- marks then does not get a new one now.
    if db.stopLine == nil and db.zone == false then db.stopLine = false end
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
        stopPreview()
        hideMarks(real)
        hideLate(real)
    end, events)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        editMode = false
        if real then sizeLines(real) end -- the bar may have been resized
        drawMarks(real, swing)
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
    local command = type(message) == "string" and message:lower():match("^%s*(%S*)%s*$") or ""
    if not db then
        ns.Say(L.HUNTER_ONLY)
    elseif command == "stats" then
        ns.OpenStats()
    elseif command == "test" then
        ns.TogglePreview()
    else
        ns.OpenOptions()
    end
end
