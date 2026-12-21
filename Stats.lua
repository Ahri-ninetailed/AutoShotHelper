-- Statistics since the player logged in: how many shots came late after
-- running between shots and without running, and how much time that cost.
-- It adds up the same numbers the bar shows in red, so the player can see
-- whether running between shots pays off. It starts over at each login;
-- /reload keeps it.

local _, ns = ...
local L = ns.L

local function fresh()
    return {
        since = time(),
        shots = 0,
        ran = 0, ranLate = 0, ranLost = 0, ranLostShots = 0,
        stoodLate = 0, stoodLost = 0,
    }
end

local function current()
    local stats = ns.db.stats
    if type(stats) ~= "table" then
        stats = fresh()
        ns.db.stats = stats
    end
    for key, value in pairs(fresh()) do
        if type(stats[key]) ~= type(value) then stats[key] = value end
    end
    return stats
end

-- Called by Core.lua for each shot that ended a known swing. ran: the player
-- moved since the previous shot. late: the red number (nil if the shot was on
-- time or too late to blame on standing). duration: the time between shots.
function ns.CountShot(ran, late, duration)
    if not ns.db then return end
    local stats = current()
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

-- Prints the statistics to the chat window.
function ns.ShowStats()
    if not ns.db then return end
    local stats = current()
    local since = date("%H:%M", stats.since)
    if stats.shots == 0 then
        ns.Say(L.STATS_NONE:format(since))
        return
    end
    ns.Say(L.STATS_SINCE:format(since, stats.shots))
    local share = 0
    if stats.ran > 0 then share = math.floor(stats.ranLostShots / stats.ran * 100 + 0.5) end
    print("   " .. L.STATS_RAN:format(stats.ran, stats.ranLate, number(stats.ranLost, 1),
        number(stats.ranLostShots, 1), share))
    print("   " .. L.STATS_STOOD:format(stats.shots - stats.ran, stats.stoodLate, number(stats.stoodLost, 1)))
    local reactions = ns.db.reactions
    if ns.db.sound and type(reactions) == "table" and #reactions >= 5 then
        print("   " .. L.STATS_REACT:format(number(median(reactions) / 1000, 2), ns.db.leadMs))
    end
end

-- A new login starts the statistics over; /reload keeps them.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, _, isInitialLogin)
    if isInitialLogin == true and ns.db then ns.db.stats = fresh() end
end)
