-- Visibility parents: a child with no matching rule takes its parent's
-- opacity, loops stop at the parent's own Otherwise, and a target with no
-- parent is evaluated without making any table (it runs every tick).
-- Run: lua5.1 tests/EvaluateParents.lua <addon folder>
local root = arg and arg[1] or "."
unpack = unpack or table.unpack
GetTime = function() return 1 end
InCombatLockdown = function() return false end
SlashCmdList = {}
C_Timer = { After = function() end }
CreateFrame = function()
    return { RegisterEvent = function() end, RegisterUnitEvent = function() end,
        GetScript = function() end, SetScript = function() end }
end

local ns = {}
assert(loadfile(root .. "/Core.lua"))("FrameGambit", ns)
assert(loadfile(root .. "/PercentageOpacity.lua"))("FrameGambit", ns)
ns.Wake = function() end
ns.RefreshOptions = function() end

local function Target(atRest) return { enabled = true, atRest = atRest, reactions = {} } end
FrameGambitDB = { profile = "Default", profiles = { Default = {
    targets = { lonely = Target(0.3), parent = Target(0.8), child = Target(0.1), a = Target(0.4), b = Target(0.6), self = Target(0.7) },
    groups = {}, links = {},
    visibilityLinks = { parent = { child = true }, a = { b = true }, b = { a = true }, self = { self = true } },
    nextReactionID = 1, nextGroupID = 1 } } }
local targets = FrameGambitDB.profiles.Default.targets

local function Eval(id, scale) return ns:Evaluate(id, targets[id], nil, 1, scale) end

-- No parent: own Otherwise.
assert(Eval("lonely") == 0.3, "a target with no parent keeps its own Otherwise")
-- A child with nothing matching inherits its parent's result and names it.
local alpha, _, _, inheritedFrom = Eval("child")
assert(alpha == 0.8 and inheritedFrom == "parent", "a child takes its parent's opacity")
-- The output scale reaches the inherited value too.
assert(math.abs(Eval("child", 0.5) - 0.4) < 1e-9, "the scale applies to the inherited opacity")
-- A loop of two stops at the parent's own Otherwise, from either side.
alpha, _, _, inheritedFrom = Eval("a")
assert(alpha == 0.6 and inheritedFrom == "b", "a loop stops after one step (a)")
alpha, _, _, inheritedFrom = Eval("b")
assert(alpha == 0.4 and inheritedFrom == "a", "a loop stops after one step (b)")
-- A self link is ignored.
assert(Eval("self") == 0.7, "a target that is its own parent keeps its Otherwise")
-- A disabled parent is skipped.
targets.parent.enabled = false
assert(Eval("child") == 0.1, "a disabled parent is not followed")
targets.parent.enabled = true

-- No garbage for a target without a parent (warm caches first).
for _ = 1, 10 do Eval("lonely") end
collectgarbage("collect")
collectgarbage("stop")
local before = collectgarbage("count")
for _ = 1, 1000 do Eval("lonely") end
local grown = collectgarbage("count") - before
collectgarbage("restart")
assert(grown < 1, "evaluating a target without a parent makes no tables (" .. grown .. " KB)")

print("Frame Gambit visibility parent evaluation passed")
