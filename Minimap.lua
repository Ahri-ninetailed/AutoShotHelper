-- Minimap button (LibDataBroker + LibDBIcon, so button collectors such as
-- Leatrix Plus pick it up) and the entry in the game's addon menu at the minimap.

local _, ns = ...
local L = ns.L

local NAME = "AutoShotHelper"
local AUTO_SHOT = 75
local FALLBACK_ICON = "Interface\\Icons\\INV_Weapon_Bow_07"

local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
local DBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
local registered = false

function ns.MinimapButtonShown()
    return not (ns.db and ns.db.minimap.hide)
end

function ns.SetMinimapButtonShown(show)
    ns.db.minimap.hide = not show
    if not registered then return end
    if show then DBIcon:Show(NAME) else DBIcon:Hide(NAME) end
end

function ns.CompartmentAvailable()
    return DBIcon ~= nil and DBIcon:IsButtonCompartmentAvailable() and true or false
end

function ns.InCompartment()
    return ns.db and ns.db.minimap.showInCompartment == true
end

function ns.SetInCompartment(value)
    if not registered then
        ns.db.minimap.showInCompartment = value or nil
    elseif value then
        DBIcon:AddButtonToCompartment(NAME)
    else
        DBIcon:RemoveButtonFromCompartment(NAME)
    end
end

function ns.SetupMinimap()
    if registered or not (LDB and DBIcon) then return end
    local icon = C_Spell.GetSpellTexture(AUTO_SHOT) or FALLBACK_ICON
    local broker = LDB:NewDataObject(NAME, {
        type = "launcher",
        label = "Auto Shot Helper",
        icon = icon,
        OnClick = function(_, button)
            if button == "RightButton" then ns.OpenStats() else ns.OpenOptions() end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("Auto Shot Helper")
            tooltip:AddLine(L.MINIMAP_HINT, 0.2, 1, 0.2, true)
            tooltip:AddLine(L.MINIMAP_HINT_STATS, 0.2, 1, 0.2, true)
        end,
    })
    if not broker then return end
    DBIcon:Register(NAME, broker, ns.db.minimap)
    registered = true
end
