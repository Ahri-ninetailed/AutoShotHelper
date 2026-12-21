-- Options window: Esc > Options > AddOns > Auto Shot Helper, or /ash.
-- Only Blizzard's ready-made rows are used: custom rows built on its templates
-- would taint the whole settings list.

local _, ns = ...
local L = ns.L

local PREVIEW_DELAY = 0.2
local categoryID

-- Plays a sound once the value has stopped changing: dragging the volume
-- slider changes it many times a second.
local previewToken = 0
local function preview(kit)
    previewToken = previewToken + 1
    local token = previewToken
    C_Timer.After(PREVIEW_DELAY, function()
        if token == previewToken then ns.Play(kit) end
    end)
end

local function soundOptions()
    local container = Settings.CreateControlTextContainer()
    for _, sound in ipairs(ns.SOUNDS) do
        container:Add(sound.kit, L.SOUNDS[sound.key])
    end
    return container:GetData()
end

local function build()
    local category, layout = Settings.RegisterVerticalLayoutCategory("Auto Shot Helper")

    local function section(title)
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
    end

    local function register(key, label, onChange)
        local default = ns.DEFAULTS[key]
        local setting = Settings.RegisterAddOnSetting(category, "AutoShotHelper_" .. key, key, ns.db,
            type(default), label, default)
        setting:SetValueChangedCallback(function(_, value)
            ns.Refresh()
            if onChange then onChange(value) end
        end)
        return setting
    end

    local function checkbox(key, label, tooltip, onChange)
        return Settings.CreateCheckbox(category, register(key, label, onChange), tooltip)
    end

    local function slider(key, label, tooltip, low, high, step, format, onChange)
        local options = Settings.CreateSliderOptions(low, high, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
            return format:format(math.floor(value + 0.5))
        end)
        return Settings.CreateSlider(category, register(key, label, onChange), options, tooltip)
    end

    local function soundList(key, label, tooltip)
        return Settings.CreateDropdown(category, register(key, label, preview), soundOptions, tooltip)
    end

    -- Indented under a checkbox and greyed out while it is off.
    local function under(parent, key, child)
        child:SetParentInitializer(parent, function() return ns.db[key] end)
    end

    section(L.SECTION_BAR)
    local bars = Settings.RegisterProxySetting(category, "AutoShotHelper_blizzardBars", "boolean", L.BLIZZARD_BAR, true,
        ns.SwingBarsEnabled, function(value) C_CVar.SetCVar("showSwingTimer", value and "1" or "0") end)
    Settings.CreateCheckbox(category, bars, L.BLIZZARD_BAR_TIP)
    checkbox("zone", L.ZONE, L.ZONE_TIP)
    slider("standMs", L.STAND, L.STAND_TIP, ns.STAND_MIN, ns.STAND_MAX, 10, L.MS, ns.ForgetSamples)
    -- Stops are kept with the delay taken out only while it is added.
    checkbox("addLatency", L.LATENCY, L.LATENCY_TIP, ns.ForgetSamples)
    checkbox("learn", L.LEARN, L.LEARN_TIP)
    checkbox("range", L.RANGE, L.RANGE_TIP)
    checkbox("lateText", L.LATE, L.LATE_TIP)
    slider("timerSize", L.TIMER_SIZE, L.TIMER_SIZE_TIP, 8, 24, 1, "%d")

    -- One section for both signals: the volume is shared by them.
    section(L.SECTION_SOUND)
    slider("volume", L.VOLUME, L.VOLUME_TIP, 0, 100, 5, L.PERCENT, function()
        preview(ns.db.sound and ns.db.soundKit or ns.db.shotKit)
    end)
    local stop = checkbox("sound", L.SOUND, L.SOUND_TIP)
    under(stop, "sound", soundList("soundKit", L.SOUND_PICK, L.SOUND_PICK_TIP))
    under(stop, "sound", slider("leadMs", L.LEAD, L.LEAD_TIP, 0, 1000, 50, L.MS))
    under(stop, "sound", checkbox("movingOnly", L.MOVING_ONLY, L.MOVING_ONLY_TIP))
    local shot = checkbox("shotSound", L.SHOT, L.SHOT_TIP)
    under(shot, "shotSound", soundList("shotKit", L.SOUND_PICK, L.SOUND_PICK_TIP))

    section(L.SECTION_MINIMAP)
    local button = Settings.RegisterProxySetting(category, "AutoShotHelper_minimapButton", "boolean", L.MINIMAP_BUTTON,
        true, ns.MinimapButtonShown, ns.SetMinimapButtonShown)
    Settings.CreateCheckbox(category, button, L.MINIMAP_BUTTON_TIP)
    if ns.CompartmentAvailable() then
        local menu = Settings.RegisterProxySetting(category, "AutoShotHelper_addonMenu", "boolean", L.COMPARTMENT,
            true, ns.InCompartment, ns.SetInCompartment)
        Settings.CreateCheckbox(category, menu, L.COMPARTMENT_TIP)
    end

    Settings.RegisterAddOnCategory(category)
    categoryID = category:GetID()
end

function ns.SetupOptions()
    local ok, err = pcall(build)
    if not ok then ns.Say(L.OPTIONS_FAILED .. tostring(err)) end
end

function ns.OpenOptions()
    if not categoryID then
        ns.Say(L.OPTIONS_UNAVAILABLE)
    elseif InCombatLockdown() then
        ns.Say(L.OPTIONS_COMBAT)
    else
        Settings.OpenToCategory(categoryID)
    end
end
