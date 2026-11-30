-- Floating Map's card: a known target (no layout: its place and size are its own) and kept in
-- Cinematic by default, so a rule in either profile can take over.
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

local target = ns.TargetByID.floating_map
assert(target, "Floating Map is a known target")
assert(target.names[1] == "FloatingMapFade", "it resolves FloatingMapFade (the card reads its alpha)")
assert(target.layout == false, "its place and size stay its own")
assert(#target.capability <= 48 and #target.capabilityNote <= 240, "guidance fits the editor")
assert(ns:IsCinematicBlackoutExempt({ GetName = function() return "FloatingMapCard" end }), "kept in Cinematic")
assert(not ns:IsCinematicBlackoutExempt({ GetName = function() return "FloatingMapCardX" end }), "only the card")
print("PASS: Floating Map's card known and kept in Cinematic")
