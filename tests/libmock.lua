-- Stand-in for LibStub + LibDataBroker + LibDBIcon with the same calls and the
-- same db fields the real LibDBIcon uses (hide, showInCompartment).
T.dbicon = { objects = {}, compartment = {}, shown = {} }
local libs = {}
LibStub = setmetatable({}, { __call = function(_, name, silent)
  local lib = libs[name]
  if not lib and not silent then error("no library " .. name) end
  return lib
end })
libs["LibDataBroker-1.1"] = {
  NewDataObject = function(_, name, obj)
    assert(type(name) == "string" and type(obj) == "table")
    assert(not T.dbicon.objects[name], "duplicate data object")
    T.dbicon.broker = obj
    return obj
  end,
}
local I = T.dbicon
libs["LibDBIcon-1.0"] = {
  Register = function(self, name, obj, db)
    assert(type(db) == "table", "db must be a table")
    I.objects[name] = { obj = obj, db = db }
    I.shown[name] = not db.hide
    if db.showInCompartment then self:AddButtonToCompartment(name) end
  end,
  Show = function(_, name) I.objects[name].db.hide = nil; I.shown[name] = true end,
  Hide = function(_, name) I.objects[name].db.hide = true; I.shown[name] = false end,
  IsButtonCompartmentAvailable = function() return T.compartmentAvailable ~= false end,
  IsButtonInCompartment = function(_, name) return I.objects[name].db.showInCompartment == true end,
  AddButtonToCompartment = function(_, name) I.objects[name].db.showInCompartment = true; I.compartment[name] = true end,
  RemoveButtonFromCompartment = function(_, name) I.objects[name].db.showInCompartment = nil; I.compartment[name] = nil end,
}
C_Spell.GetSpellTexture = function(id) assert(id == 75); return 132369 end
