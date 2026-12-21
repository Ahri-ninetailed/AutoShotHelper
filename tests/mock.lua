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
  function m.SetWidth(s, w) assert(type(w) == "number"); s.width = w end
  function m.GetWidth(s) return s.width or 0 end
  function m.SetHeight(s, h) s.height = h end
  function m.SetPoint(s, ...) s.points[#s.points + 1] = { ... } end
  function m.SetAllPoints(s, o) s.all = o end
  function m.ClearAllPoints(s) s.points = {} end
  function m.SetColorTexture(s, ...) s.color = { ... } end
  function m.SetFrameLevel(s, l) s.level = l end
  function m.GetFrameLevel(s) return s.level or 5 end
  function m.IsForbidden() return false end
  function m.CreateTexture(s, _, layer, _, sub) local t = region("Texture"); t.parent, t.layer, t.sub = s, layer, sub; s.textures = s.textures or {}; s.textures[#s.textures + 1] = t; return t end
  function m.SetFont(s, f, size, fl) assert(type(fl) == "string"); s.font = { f, size, fl } end
  function m.GetFont(s) return unpack(s.font) end
  function m.GetEffectiveScale(s) return T.scale or 1 end
  function m.CreateFontString(s, _, layer) local t = region("FontString"); t.parent, t.layer = s, layer; s.fontStrings = s.fontStrings or {}; s.fontStrings[#s.fontStrings + 1] = t; return t end
  function m.SetText(s, text) assert(s.font, "Font not set"); s.text = text end
  function m.SetFormattedText(s, f, ...) assert(s.font, "Font not set"); s.text = f:format(...) end
  function m.GetText(s) return s.text end
  function m.SetTextColor(s, ...) s.textColor = { ... } end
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
function GetNetStats() return 0, 0, 40, T.latency end
function GetBuildInfo() return "1.60.1", "71542", "", 16001 end
function InCombatLockdown() return T.combat end
date = os.date
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
C_CVar = { GetCVarBool = function() return T.cvar end, SetCVar = function(n, v) assert(n == "showSwingTimer"); T.cvar = v == "1" end }
C_SwingTimer = { IsTargetWithinSwingRange = function(t) if t == 2 then return T.inRange end return T.dist < 5.5 end }
C_Sound = { PlaySound = function(kit, ch, nodup, cb, prio, vol) assert(type(kit) == "number"); T.sounds[#T.sounds + 1] = { kit = kit, ch = ch, vol = vol, at = T.now } return true, 1 end }
C_Spell = { GetSpellName = function(id) return "Spell" .. id end }
C_Timer = { After = function(d, f) T.timers[#T.timers + 1] = { at = T.now + d, f = f } end }
SlashCmdList = {}
T.callbacks = {}
EventRegistry = { RegisterCallback = function(_, e, f, owner) assert(owner); T.callbacks[e] = f end }
SwingTimerRangedFrame = region("Frame")
T.bar = region("StatusBar"); T.bar.width = 200
T.label = region("FontString"); T.label.font = { "Fonts\\FRIZQT__.TTF", 10, "" }
function SwingTimerRangedFrame:GetStatusBar() return T.bar end
function SwingTimerRangedFrame:GetTimeLabel() return T.label end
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
  function s:SetValue(v) assert(type(v) == vtype); if get() ~= v then set(v) end; if s.cb then s.cb(s, v) end end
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
    return { GetID = function() return 77 end }, { AddInitializer = function(_, i) T.rows[#T.rows + 1] = i end } end,
  RegisterAddOnSetting = function(_, variable, key, tbl, vtype, name, default)
    return setting(variable, vtype, name, default, function() return tbl[key] end, function(v) tbl[key] = v end) end,
  RegisterProxySetting = function(_, variable, vtype, name, default, get, set) return setting(variable, vtype, name, default, get, set) end,
  CreateCheckbox = function(_, s, tip) assert(s.vtype == "boolean" and type(tip) == "string"); T.rows[#T.rows + 1] = { "check", s.name }; return newInit(s) end,
  CreateSliderOptions = function(lo, hi, rate) local steps = (hi - lo) / rate; assert(steps == math.floor(steps)); return { lo = lo, hi = hi, SetLabelFormatter = function(o, k, f) assert(k); o.f = f end } end,
  CreateSlider = function(_, s, o, tip) assert(s.vtype == "number" and type(tip) == "string"); assert(s.default >= o.lo and s.default <= o.hi); T.rows[#T.rows + 1] = { "slider", s.name, o.f(s:GetValue()) }; return newInit(s) end,
  CreateControlTextContainer = function() local d = {}; return { Add = function(_, v, l) assert(v and type(l) == "string"); d[#d + 1] = { value = v, label = l } end, GetData = function() return d end } end,
  CreateDropdown = function(_, s, o, tip) assert(type(tip) == "string"); local found; for _, x in ipairs(o()) do if x.value == s:GetValue() then found = x.label end end; assert(found, "value not in list"); T.rows[#T.rows + 1] = { "list", s.name, found, #o() }; return newInit(s) end,
  RegisterAddOnCategory = function() T.registered = true end,
  OpenToCategory = function(id) T.opened = id end,
}
MinimalSliderWithSteppersMixin = { Label = { Right = 1 } }
function CreateSettingsListSectionHeaderInitializer(n) assert(type(n) == "string"); return { "header", n } end

function fire(event, ...) for _, f in ipairs(T.frames) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end end end
function step(sec)
  local till = T.now + sec
  while T.now < till - 1e-9 do
    T.now = math.min(till, T.now + 0.01)
    for _, f in ipairs(T.frames) do if f.scripts.OnUpdate and f.shown then f.scripts.OnUpdate(f, 0.01) end end
    for i = #T.timers, 1, -1 do local t = T.timers[i]; if t.at <= T.now then table.remove(T.timers, i); t.f() end end
  end
end

function GetPhysicalScreenSize() return 1920, T.screenH or 1080 end
