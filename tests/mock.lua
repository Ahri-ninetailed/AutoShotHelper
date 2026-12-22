-- Minimal imitation of the game API for both addons.
T = { now = 100, sounds = {}, prints = {}, target = nil, speed = 0, class = "HUNTER", locale = "enUS",
      cvar = true, latency = 50, frames = {}, timers = {}, inRange = nil, dist = 0, distKnown = true, combat = false }
local function region(kind)
  local r = { kind = kind, shown = true, scripts = {}, points = {}, events = {} }
  local m = {}
  function m.SetScript(s, n, f) s.scripts[n] = f end
  function m.GetScript(s, n) return s.scripts[n] end
  function m.RegisterEvent(s, e) s.events[e] = true end
  function m.RegisterUnitEvent(s, e) s.events[e] = true end
  function m.UnregisterEvent(s, e) s.events[e] = nil end
  function m.Show(s) s.shown = true end
  function m.Hide(s) s.shown = false end
  function m.SetShown(s, v) assert(type(v) == "boolean"); s.shown = v end
  function m.IsShown(s) return s.shown end
  function m.IsVisible(s) return visible(s) end
  function m.SetWidth(s, w) assert(type(w) == "number"); s.width = w end
  function m.GetWidth(s) return s.width or 0 end
  function m.SetHeight(s, h) s.height = h end
  function m.GetHeight(s) return s.height or 0 end
  -- As in the game: a second anchor for the same point replaces the first.
  function m.SetPoint(s, ...) for i, p in ipairs(s.points) do if p[1] == (...) then s.points[i] = { ... } return end end s.points[#s.points + 1] = { ... } end
  function m.SetAllPoints(s, o) s.all = o end
  function m.ClearAllPoints(s) s.points = {} end
  function m.SetColorTexture(s, ...) s.color = { ... } end
  function m.SetFrameLevel(s, l) s.level = l end
  function m.GetFrameLevel(s) return s.level or 5 end
  function m.IsForbidden() return false end
  function m.CreateTexture(s, _, layer, _, sub) local t = region("Texture"); t.parent, t.layer, t.sub = s, layer, sub; s.textures = s.textures or {}; s.textures[#s.textures + 1] = t; return t end
  function m.SetFont(s, f, size, fl) assert(type(fl) == "string"); s.font = { f, size, fl } end
  function m.GetFont(s) return unpack(s.font) end
  function m.SetFontObject(s, name) assert(name == "GameFontNormal" or name == "GameFontNormalSmall"); s.fontObject = name; s.textColor = nil end -- the game resets the colour too
  function m.GetEffectiveScale(s) return T.scale or 1 end
  function m.CreateFontString(s, _, layer, template) local t = region("FontString"); t.parent, t.layer = s, layer; s.fontStrings = s.fontStrings or {}; s.fontStrings[#s.fontStrings + 1] = t
    if template then t.font = { "Fonts\\FRIZQT__.TTF", 10, "" } end; return t end
  function m.SetText(s, text) assert(s.font, "Font not set"); s.text = text end
  function m.SetFormattedText(s, f, ...) assert(s.font, "Font not set"); s.text = f:format(...) end
  function m.GetText(s) return s.text end
  function m.SetTextColor(s, ...) s.textColor = { ... } end
  function m.SetSize(s, w, h) assert(type(w) == "number" and type(h) == "number"); s.width, s.height = w, h end
  function m.SetScale(s, v) assert(type(v) == "number" and v > 0); s.scale = v end
  function m.SetAlpha(s, v) assert(type(v) == "number"); s.alpha = v end
  function m.GetAlpha(s) return s.alpha or 1 end
  function m.SetFrameStrata(s, v) s.strata = v end
  function m.GetCenter(s) if s.center then return s.center[1], s.center[2] end end
  function m.SetAtlas(s, a) assert(type(a) == "string"); s.atlas = a end
  function m.SetStatusBarTexture(s, a) assert(type(a) == "string"); s.barTexture = region("Texture"); s.barTexture.atlas = a end
  function m.GetStatusBarTexture(s) return s.barTexture end
  function m.SetMinMaxValues(s, lo, hi) s.min, s.max = lo, hi end
  function m.SetValue(s, v) assert(type(v) == "number"); s.value = v end
  function m.GetValue(s) return s.value end
  return setmetatable(r, { __index = m })
end
function CreateFrame(kind, name, parent) local f = region(kind); f.parent = parent; T.frames[#T.frames + 1] = f; return f end
Enum = { PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 } }
function GetTime() return T.now end
function GetLocale() return T.locale end
function print(...) T.prints[#T.prints + 1] = table.concat({ ... }, " ") end
function UnitClass() return T.class, T.class end
function UnitLevel() return 12 end
function UnitExists(u) return T.target ~= nil end
function UnitDistanceSquared() return T.dist * T.dist, T.distKnown end
function GetUnitSpeed() return T.speed end
function UnitAttackSpeed() return 2.6, nil, T.rangedSpeed end
function GetNetStats() return 0, 0, 40, T.latency end
function GetBuildInfo() return "1.60.1", "71542", "", 16001 end
function InCombatLockdown() return T.combat end
date = os.date
function time() return T.clock or 1798000000 end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
C_CVar = { GetCVarBool = function() return T.cvar end, SetCVar = function(n, v) assert(n == "showSwingTimer"); T.cvar = v == "1" end }
C_SwingTimer = { IsTargetWithinSwingRange = function(t) if t == 2 then return T.inRange end return T.dist < 5.5 end }
C_Sound = { PlaySound = function(kit, ch, nodup, cb, prio, vol) assert(type(kit) == "number"); T.sounds[#T.sounds + 1] = { kit = kit, ch = ch, vol = vol, at = T.now } return true, 1 end }
C_Spell = { GetSpellName = function(id) return "Spell" .. id end,
  IsSpellInRange = function(id, unit) assert(id == 75 and unit == "target"); return T.spellInRange end }
function UnitCanAttack() return T.hostile ~= false end
function UnitIsDeadOrGhost() return T.dead == true end
C_Timer = { After = function(d, f) T.timers[#T.timers + 1] = { at = T.now + d, f = f } end }
SlashCmdList = {}
T.callbacks = {}
EventRegistry = { RegisterCallback = function(_, e, f, owner) assert(owner); T.callbacks[e] = f end }
UIParent = region("Frame")
SWING_TIMER_RANGED = "Ranged"
SwingTimerRangedFrame = region("Frame")
T.bar = region("StatusBar"); T.bar.width = 200; T.bar.parent = SwingTimerRangedFrame
T.label = region("FontString"); T.label.font = { "Fonts\\FRIZQT__.TTF", 10, "" }
function SwingTimerRangedFrame:GetStatusBar() return T.bar end
function SwingTimerRangedFrame:GetTimeLabel() return T.label end
T.typeLabel = region("FontString")
function SwingTimerRangedFrame:GetTypeLabel() return T.typeLabel end
-- Settings: follows Blizzard_Settings.lua / Blizzard_Setting.lua
T.rows, T.settings = {}, {}
local function setting(variable, vtype, name, default, get, set)
  assert(type(variable) == "string" and type(name) == "string", "bad name for " .. tostring(variable))
  assert(type(default) == vtype, "default type of " .. variable)
  assert(not T.settings[variable], "duplicate " .. variable)
  local s = { name = name, vtype = vtype, default = default, variable = variable }
  function s:GetName() return name end
  function s:GetVariableType() return vtype end
  function s:GetValue() return get() end
  function s:SetValueChangedCallback(cb) s.cb = cb end
  -- Blizzard calls the callbacks even when the value is the same (Blizzard_Setting.lua ApplyValue).
  function s:SetValue(v)
    assert(type(v) == vtype); if get() ~= v then set(v) end; if s.cb then s.cb(s, v) end
    for h in pairs(s.listeners or {}) do h.fn(h.owner, s, v) end
  end
  function s:GetVariable() return variable end
  T.settings[variable] = s
  return s
end
T.inits = {}
function newInit(setting)
  local init = { setting = setting }
  function init.SetParentInitializer(self, parent, predicate)
    assert(parent and parent ~= self and type(predicate) == "function"); self.parent, self.predicate = parent, predicate
  end
  T.inits[setting.variable] = init
  return init
end
Settings = {
  RegisterVerticalLayoutCategory = function(n)
    return { GetID = function() return 77 end }, { AddInitializer = function(_, i)
      T.rows[#T.rows + 1] = i.template and { i.template, i.data and i.data.name or i.cbSetting.name } or i end } end,
  RegisterAddOnSetting = function(_, variable, key, tbl, vtype, name, default)
    return setting(variable, vtype, name, default, function() return tbl[key] end, function(v) tbl[key] = v end) end,
  RegisterProxySetting = function(_, variable, vtype, name, default, get, set) return setting(variable, vtype, name, default, get, set) end,
  CreateCheckbox = function(_, s, tip) assert(s.vtype == "boolean" and type(tip) == "string"); T.rows[#T.rows + 1] = { "check", s.name }; return newInit(s) end,
  CreateSliderOptions = function(lo, hi, rate) local steps = (hi - lo) / rate; assert(steps == math.floor(steps))
    return { lo = lo, hi = hi, minValue = lo, maxValue = hi, steps = steps,
      SetLabelFormatter = function(o, k, f) assert(k); o.f = f; o.formatters = { [k] = f } end } end,
  CreateSlider = function(_, s, o, tip) assert(s.vtype == "number" and type(tip) == "string"); assert(s.default >= o.lo and s.default <= o.hi); T.rows[#T.rows + 1] = { "slider", s.name, o.f(s:GetValue()) }; return newInit(s) end,
  CreateControlTextContainer = function() local d = {}; return { Add = function(_, v, l) assert(v and type(l) == "string"); d[#d + 1] = { value = v, label = l } end, GetData = function() return d end } end,
  CreateDropdown = function(_, s, o, tip) assert(type(tip) == "string"); local found; for _, x in ipairs(o()) do if x.value == s:GetValue() then found = x.label end end; assert(found, "value not in list"); T.rows[#T.rows + 1] = { "list", s.name, found, #o() }; return newInit(s) end,
  RegisterAddOnCategory = function() T.registered = true end,
  OpenToCategory = function(id) T.opened = id end,
  CreateSettingInitializerData = function(s, options, tooltip)
    return { setting = s, name = s:GetName(), options = options or {}, tooltip = tooltip } end,
  CreateSettingInitializer = function(template, data)
    assert(type(template) == "string" and data.setting)
    local init = { template = template, data = data }
    function init:GetName() return data.name end
    function init:GetTooltip() return data.tooltip end
    T.inits[data.setting.variable] = init
    return init
  end,
  CreateCallbackHandleContainer = function()
    local c = { list = {} }
    function c:SetOnValueChangedCallback(variable, fn, owner)
      local s = assert(T.settings[variable], variable); s.listeners = s.listeners or {}
      local h = { fn = fn, owner = owner }; s.listeners[h] = true; c.list[#c.list + 1] = { s, h }
    end
    function c:Unregister() for _, p in ipairs(c.list) do p[1].listeners[p[2]] = nil end; c.list = {} end
    return c
  end,
  InitTooltip = function(name, tip) T.tooltip = { name, tip } end,
}
-- Blizzard's checkbox-with-a-list row (Blizzard_SettingControls.lua).
function CreateSettingsCheckboxDropdownInitializer(cb, cbLabel, cbTip, dd, ddOptions, ddLabel, ddTip)
  assert(cb.vtype == "boolean" and type(cbLabel) == "string" and type(cbTip) == "string")
  assert(type(ddLabel) == "string" and type(ddTip) == "string")
  local found; for _, x in ipairs(ddOptions()) do if x.value == dd:GetValue() then found = x.label end end
  assert(found, "value not in list")
  local init = { template = "SettingsCheckboxDropdownControlTemplate", cbSetting = cb, dropdownSetting = dd, found = found }
  T.inits[cb.variable] = init; T.inits[dd.variable] = init
  return init
end
function Mixin(o, ...) for _, m in ipairs({ ... }) do for k, v in pairs(m) do o[k] = v end end return o end
DefaultTooltipMixin = { OnLoad = function() end, SetTooltipFunc = function(self, f) self.tooltipFunc = f end }
NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
GRAY_FONT_COLOR = { r = 0.5, g = 0.5, b = 0.5 }
SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 856, IG_MAINMENU_OPTION_CHECKBOX_OFF = 857 }
function PlaySound(kit) T.uiSounds = (T.uiSounds or 0) + 1 end
-- Our own rows as the game would build them from Options.xml.
function newRow(template)
  local row = region("Frame"); row.font = { "x", 10, "" }
  row.Text = region("FontString"); row.Text.font = { "x", 10, "" }
  row.Tooltip = region("Frame")
  function row:DesaturateHierarchy(v) row.desaturated = v end
  if template == "AutoShotHelperChildCheckboxTemplate" then
    Mixin(row, AutoShotHelperChildCheckboxMixin)
    local box = region("CheckButton"); row.Checkbox = box
    function box:SetChecked(v) box.checked = v end
    function box:GetChecked() return box.checked end
    function box:SetEnabled(v) box.enabled = v end
    function box:IsEnabled() return box.enabled end
    function box:Click() box.checked = not box.checked; box.scripts.OnClick(box) end
  else
    Mixin(row, AutoShotHelperChildSliderMixin)
    local sw = { callbacks = {}, Slider = { value = 0 } }; row.SliderWithSteppers = sw
    function sw.Slider:GetValue() return sw.Slider.value end
    function sw:RegisterCallback(event, fn, owner) assert(event == "OnValueChanged" and owner); sw.callbacks[owner] = fn end
    function sw:Init(value, lo, hi, steps, formatters)
      assert(type(value) == "number" and hi > lo and steps == math.floor(steps) and formatters[1])
      sw.Slider.value, sw.lo, sw.hi, sw.label, sw.live = value, lo, hi, formatters[1](value), true
    end
    function sw:SetValue(v) sw.Slider.value = v; if sw.live then for o, f in pairs(sw.callbacks) do f(o, v) end end end
    function sw:SetEnabled(v) sw.enabled = v end
    function sw:Release() sw.live = false end
    function sw:Drag(v) assert(sw.enabled); sw:SetValue(v) end
  end
  return row
end
MinimalSliderWithSteppersMixin = { Label = { Right = 1 }, Event = { OnValueChanged = "OnValueChanged" } }
-- Blizzard's button row (Blizzard_SettingControls.lua): our function runs only on click.
T.buttons = {}
function CreateSettingsButtonInitializer(name, text, click, tip, tags)
  -- tags: false. Search tags added from addon code taint the settings search.
  assert(type(name) == "string" and type(text) == "string" and type(click) == "function" and type(tip) == "string" and tags == false)
  T.buttons[name] = click
  return { template = "SettingButtonControlTemplate", data = { name = name } }
end
function CreateSettingsListSectionHeaderInitializer(n) assert(type(n) == "string"); return { "header", n } end

-- A frame runs OnUpdate only while it and all its parents are shown.
function visible(f) while f do if not f.shown then return false end f = f.parent end return true end
function fire(event, ...) for _, f in ipairs(T.frames) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end end end
function step(sec)
  local till = T.now + sec
  while T.now < till - 1e-9 do
    T.now = math.min(till, T.now + 0.01)
    for _, f in ipairs(T.frames) do if f.scripts.OnUpdate and visible(f) then f.scripts.OnUpdate(f, 0.01) end end
    for i = #T.timers, 1, -1 do local t = T.timers[i]; if t.at <= T.now then table.remove(T.timers, i); t.f() end end
  end
end

function GetPhysicalScreenSize() return 1920, T.screenH or 1080 end
