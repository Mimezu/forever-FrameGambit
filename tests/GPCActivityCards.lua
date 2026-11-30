-- GamepadCompanion's activity cards: kept in Cinematic by default, and known
-- targets (no layout), so a rule in either profile can take over.
local root = arg[1] or "Interface/AddOns/FrameGambit"
CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
SlashCmdList = {}
C_Timer = { After = function() end }
InCombatLockdown = function() return false end
local ns = {}
assert(loadfile(root .. "/Core.lua"))("FrameGambit", ns)
assert(loadfile(root .. "/Targets.lua"))("FrameGambit", ns)
FrameGambitDB = { profile = "Default", profiles = { Default = { targets = {} } } }
ns.IsFrameGambitFrame = function() return false end

local cards = {
    gpc_fishing_float = "GamepadCompanionLure",
    gpc_catch_card = "GamepadCompanionCatchCard",
    gpc_flight_timer = "GamepadCompanionPassageFlight",
    gpc_meal_timer = "GamepadCompanionPassageMeal",
    gpc_meal_card = "GamepadCompanionMealCard",
    gpc_ore_card = "GamepadCompanionOreCard",
}
for id, name in pairs(cards) do
    local target = ns.TargetByID[id]
    assert(target, id .. " is a known target")
    assert(target.names[1] == name, id .. " resolves " .. name)
    assert(target.layout == false, id .. " keeps its place with the companion")
    local frame = { GetName = function() return name end }
    assert(ns:IsCinematicBlackoutExempt(frame), name .. " stays in Cinematic")
end
local other = { GetName = function() return "GamepadCompanionOptionsX" end }
assert(not ns:IsCinematicBlackoutExempt(other), "other companion frames still go dark")
print("PASS: GamepadCompanion activity cards known and kept in Cinematic")
