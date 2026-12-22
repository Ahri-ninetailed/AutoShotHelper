-- Options window: Esc > Options > AddOns > Auto Shot Helper, or /ash.
--
-- Most rows are Blizzard's ready-made ones. The two signals are Blizzard's
-- "checkbox with a list" row: the list greys out by itself while the checkbox
-- is off. The rows that grey out with another setting are our own (Options.xml):
-- the zone's red colour under the zone, "Only when I run" under each signal,
-- "How often" under the statistics after fights, and in the "When to stop"
-- section "How early to warn" with "Fit to my reaction", which serve both the
-- thin line and the stop signal and grey out when neither is on. So are the
-- rows there that are only indented. They are not Blizzard's rows tied to a
-- checkbox:
--   * Blizzard ties a row to a checkbox with initializer:SetParentInitializer,
--     and the settings search reads that link outside its protected call
--     (Blizzard_SettingsPanel.lua, OnSearchTextChanged): after a search the
--     whole settings window, key bindings included, would run as this addon;
--   * a row built on Blizzard's row template or mixin keeps copies of
--     Blizzard's methods in our table, and the list reads the row outside its
--     protection too.
-- So our rows inherit no Blizzard row and take no Blizzard row mixin. Their
-- mixins hold only Init and Release, which the list calls inside
-- securecallfunction; everything else is set up there or runs on a click.
-- The same scheme as in ChatPlayerInfo and LFGForever.
--
-- There is no checkbox for the game's own swing bars: changing the game's
-- setting from addon code could taint the frames it shows.

local _, ns = ...
local L = ns.L

local PREVIEW_DELAY = 0.2
local CHILD_INDENT = 15 -- Blizzard's indent for rows under a checkbox
local LABEL_INSET = 37  -- where the labels of all rows begin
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

---------------------------------------------------------------------------
-- Our rows that depend on other settings
---------------------------------------------------------------------------

-- Their data, besides Blizzard's: follows, the settings the row depends on;
-- usable(), whether it can be used now; indented, for a row that belongs to the
-- one above it.

-- Done once per frame, inside the protected Init: the list reuses frames.
local function firstInit(row)
    if row.cbrHandles then return false end
    row.cbrHandles = Settings.CreateCallbackHandleContainer()
    Mixin(row.Tooltip, DefaultTooltipMixin)
    row.Tooltip:OnLoad()
    return true
end

-- The label and its tooltip, as Blizzard's rows have them: a row that belongs
-- to another is indented and in a smaller font.
local function setLabel(row, initializer)
    local indented = row.data.indented
    row.Text:SetFontObject(indented and "GameFontNormalSmall" or "GameFontNormal")
    row.Text:SetText(initializer:GetName())
    row.Text:SetPoint("LEFT", row, "LEFT", (indented and CHILD_INDENT or 0) + LABEL_INSET, 0)
    row.Text:SetPoint("RIGHT", row, "CENTER", -85, 0)
    local function initTooltip()
        Settings.InitTooltip(initializer:GetName(), initializer:GetTooltip())
    end
    row.Tooltip:SetTooltipFunc(initTooltip)
    return initTooltip
end

local function colorText(row, enabled)
    local color = enabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR
    row.Text:SetTextColor(color.r, color.g, color.b)
end

-- Follow the setting itself (Defaults) and those the row depends on. A setting
-- callback is called as (owner, setting, value).
local function follow(row, update)
    row.cbrHandles:SetOnValueChangedCallback(row.data.setting:GetVariable(), update, row)
    for _, setting in ipairs(row.data.follows) do
        row.cbrHandles:SetOnValueChangedCallback(setting:GetVariable(), update, row)
    end
end

-- Global: Options.xml names the mixins, and XML looks them up in _G.
AutoShotHelperChildCheckboxMixin = {}
local ChildCheckbox = AutoShotHelperChildCheckboxMixin

local function updateCheckbox(row)
    if not row.data then return end
    local enabled = row.data.usable()
    row.Checkbox:SetChecked(row.data.setting:GetValue() == true)
    row.Checkbox:SetEnabled(enabled)
    colorText(row, enabled)
    row:DesaturateHierarchy(enabled and 0 or 1)
end

function ChildCheckbox:Init(initializer)
    if firstInit(self) then
        Mixin(self.Checkbox, DefaultTooltipMixin)
        self.Checkbox:OnLoad()
        -- A click on the label toggles the checkbox, as on Blizzard's rows.
        self.Tooltip:SetScript("OnMouseUp", function()
            if self.Checkbox:IsEnabled() then self.Checkbox:Click() end
        end)
        self.Checkbox:SetScript("OnClick", function(box)
            if not self.data then return end
            local value = box:GetChecked() and true or false
            self.data.setting:SetValue(value)
            PlaySound(value and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        end)
    end
    self.data = initializer.data
    self.Checkbox:SetTooltipFunc(setLabel(self, initializer))
    follow(self, updateCheckbox)
    updateCheckbox(self)
end

function ChildCheckbox:Release()
    self.cbrHandles:Unregister()
    self.data = nil
end

AutoShotHelperChildSliderMixin = {}
local ChildSlider = AutoShotHelperChildSliderMixin

local function updateSlider(row)
    if not row.data then return end
    local enabled = row.data.usable()
    local value = row.data.setting:GetValue()
    -- Only a real change: setting the same value back must not loop.
    if math.abs(row.SliderWithSteppers.Slider:GetValue() - value) > 0.001 then
        row.SliderWithSteppers:SetValue(value)
    end
    row.SliderWithSteppers:SetEnabled(enabled)
    colorText(row, enabled)
end

function ChildSlider:Init(initializer)
    if firstInit(self) then
        self.SliderWithSteppers:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged,
            function(_, value)
                if self.data and value ~= self.data.setting:GetValue() then
                    self.data.setting:SetValue(value)
                end
            end, self)
    end
    self.data = initializer.data
    local options = self.data.options
    self.SliderWithSteppers:Init(self.data.setting:GetValue(), options.minValue, options.maxValue,
        options.steps, options.formatters)
    setLabel(self, initializer)
    follow(self, updateSlider)
    updateSlider(self)
end

function ChildSlider:Release()
    self.SliderWithSteppers:Release()
    self.cbrHandles:Unregister()
    self.data = nil
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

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
        local setting = register(key, label, onChange)
        Settings.CreateCheckbox(category, setting, tooltip)
        return setting
    end

    local function sliderOptions(low, high, step, format)
        local options = Settings.CreateSliderOptions(low, high, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
            return format:format(math.floor(value + 0.5))
        end)
        return options
    end

    local function slider(key, label, tooltip, low, high, step, format, onChange)
        Settings.CreateSlider(category, register(key, label, onChange), sliderOptions(low, high, step, format), tooltip)
    end

    -- A checkbox with its sound list in one row; the list previews the sound.
    local function signal(enabled, kitKey, label, tooltip)
        local kit = register(kitKey, L.SOUND_PICK, preview)
        layout:AddInitializer(CreateSettingsCheckboxDropdownInitializer(enabled, label, tooltip,
            kit, soundOptions, L.SOUND_PICK, L.SOUND_PICK_TIP))
    end

    -- One of our rows: usable while usable() says so, which can change only with
    -- the settings in follows.
    local function ownRow(template, setting, tooltip, options, indented, follows, usable)
        local data = Settings.CreateSettingInitializerData(setting, options, tooltip)
        data.indented, data.follows, data.usable = indented, follows, usable
        layout:AddInitializer(Settings.CreateSettingInitializer(template, data))
    end
    local CHECKBOX, SLIDER = "AutoShotHelperChildCheckboxTemplate", "AutoShotHelperChildSliderTemplate"

    -- Under a checkbox, usable only while it is ticked.
    local function child(template, parent, setting, tooltip, options)
        ownRow(template, setting, tooltip, options, true, { parent },
            function() return parent:GetValue() == true end)
    end

    -- What the player sees. Each mark has its own checkbox.
    section(L.SECTION_BAR)
    local zone = checkbox("zone", L.ZONE, L.ZONE_TIP)
    child(CHECKBOX, zone, register("zoneRed", L.ZONE_RED), L.ZONE_RED_TIP)
    local line = checkbox("stopLine", L.LINE, L.LINE_TIP)
    checkbox("range", L.RANGE, L.RANGE_TIP)
    checkbox("lateText", L.LATE, L.LATE_TIP)
    slider("timerSize", L.TIMER_SIZE, L.TIMER_SIZE_TIP, 8, 24, 1, "%d")

    -- When: these times serve the marks and the sounds alike, so they are not
    -- under any one of them.
    section(L.SECTION_TIMING)
    local function always() return true end
    slider("standMs", L.STAND, L.STAND_TIP, ns.STAND_MIN, ns.STAND_MAX, 10, L.MS, ns.ForgetSamples)
    ownRow(CHECKBOX, register("learn", L.LEARN), L.LEARN_TIP, nil, true, {}, always)
    -- Stops are kept with the delay taken out only while it is added.
    ownRow(CHECKBOX, register("addLatency", L.LATENCY, ns.ForgetSamples), L.LATENCY_TIP, nil, true, {}, always)
    local stop = register("sound", L.SOUND)
    local warners = { line, stop }
    local function warned() return line:GetValue() == true or stop:GetValue() == true end
    -- Steps of 10 ms: learning sets values such as 410, and a coarser slider
    -- would round them on show and count that as a change by hand.
    ownRow(SLIDER, register("leadMs", L.LEAD, ns.ForgetReactions), L.LEAD_TIP, sliderOptions(0, 1000, 10, L.MS),
        false, warners, warned)
    ownRow(CHECKBOX, register("learnLead", L.LEARN_LEAD), L.LEARN_LEAD_TIP, nil, true, warners, warned)

    -- What the player hears. One volume for both signals.
    section(L.SECTION_SOUND)
    slider("volume", L.VOLUME, L.VOLUME_TIP, 0, 100, 5, L.PERCENT, function()
        preview(ns.db.sound and ns.db.soundKit or ns.db.shotKit)
    end)
    signal(stop, "soundKit", L.SOUND, L.SOUND_TIP)
    child(CHECKBOX, stop, register("movingOnly", L.MOVING_ONLY), L.MOVING_ONLY_TIP)
    local shot = register("shotSound", L.SHOT)
    signal(shot, "shotKit", L.SHOT, L.SHOT_TIP)
    child(CHECKBOX, shot, register("shotMovingOnly", L.MOVING_ONLY), L.SHOT_MOVING_ONLY_TIP)

    -- Blizzard's own button row: it runs our function only when clicked.
    if CreateSettingsButtonInitializer then
        section(L.SECTION_STATS)
        -- No search tags (false): Blizzard would add them from this addon's
        -- code, and the settings search reads them outside its protected call
        -- for any text typed, so the whole window would run as this addon.
        layout:AddInitializer(CreateSettingsButtonInitializer(L.STATS, L.STATS_BUTTON,
            function() ns.OpenStats() end, L.STATS_TIP, false))
    else
        section(L.SECTION_STATS)
    end
    -- Turning the report on, or changing how often, starts its count over.
    local report = checkbox("statsReport", L.STATS_REPORT, L.STATS_REPORT_TIP, ns.ResetStatsPeriod)
    child(SLIDER, report, register("statsEvery", L.STATS_EVERY, ns.ResetStatsPeriod),
        L.STATS_EVERY_TIP, sliderOptions(ns.STATS_EVERY_MIN, ns.STATS_EVERY_MAX, 5, L.EVERY_FIGHTS))
    checkbox("learnMessages", L.LEARN_MESSAGES, L.LEARN_MESSAGES_TIP)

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
