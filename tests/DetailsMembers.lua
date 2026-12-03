-- Details windows: base and row frames fade together, a rebuilt window
-- gives its old frames back, a missing frame stops the hover list, and an
-- unchanged window keeps the same member list between refreshes.
-- Run: lua5.1 tests/DetailsMembers.lua <addon folder>
local root = arg and arg[1] or "."
unpack = unpack or table.unpack
local now = 1
GetTime = function() return now end
InCombatLockdown = function() return false end
CreateFrame = function()
    return { RegisterEvent = function() end, SetScript = function() end }
end
hooksecurefunc = function(object, name, hook)
    local original = assert(object[name])
    object[name] = function(self, ...) original(self, ...); hook(self, ...) end
end
local function frame(name, alpha)
    local f = { name = name, alpha = alpha or 1, shown = true }
    function f:GetAlpha() return self.alpha end
    function f:SetAlpha(a) self.alpha = a end
    function f:IsShown() return self.shown end
    function f:GetRect() return 0, 0, 10, 10 end
    return f
end
UIParent = frame("UIParent")
function UIParent:GetEffectiveScale() return 1 end

local base, rows, rows2 = frame("base", 0.9), frame("rows", 0.8), frame("rows2", 0.7)
base.titleBar = frame("title")
base.UPFrame = { name = "up" } -- no GetRect: not part of the hover area
local instance = { baseframe = base, rowframe = rows }
Details = { GetInstance = function(_, index) if index == 1 then return instance end end }

local target = { id = "details_window_1" }
local ns = { GetUsableFrameRect = function(_, f) return f:GetRect() end, TargetByID = {}, RegisterTarget = function(self, definition)
    self.TargetByID[definition.id] = definition
    return true
end }
assert(loadfile(root .. "/DetailsAdapter.lua"))("FrameGambit", ns)
target = assert(ns.TargetByID.details_window_1, "window 1 registered")

local proxy = assert(target.resolve(), "window resolves")
local members = proxy:GetFrameGambitCinematicFrames()
assert(#members == 2 and members[1] == base and members[2] == rows, "base and rows fade together")
assert(target.acquire(proxy), "acquired")
proxy:SetAlpha(0.25)
assert(base.alpha == 0.25 and rows.alpha == 0.25, "one opacity for both")
assert(proxy:GetAlpha() == 0.25, "reads the applied opacity")

-- Same frames on the next tick: same list.
now = now + 0.05
assert(target.resolve() == proxy)
assert(proxy:GetFrameGambitCinematicFrames() == members, "unchanged window keeps its member list")

-- The hover area: base, rows, title bar (the top frame has no GetRect).
local left, bottom, width, height = proxy:GetRect()
assert(left == 0 and width == 10, "hover area from the members")

-- Details rebuilds its rows: the old row frame gets its own opacity back.
instance.rowframe = rows2
now = now + 0.05
local rebuilt = proxy:GetFrameGambitCinematicFrames()
assert(rebuilt ~= members and #rebuilt == 2 and rebuilt[2] == rows2, "new row frame joins")
assert(#members == 2 and members[2] == rows, "the old list is left as it was")
assert(rows.alpha == 0.8, "old row frame restored to its own opacity")
assert(rows2.alpha == 0.25, "new row frame takes the window's opacity")

-- No row frame: the base alone.
instance.rowframe = nil
now = now + 0.05
local alone = proxy:GetFrameGambitCinematicFrames()
assert(#alone == 1 and alone[1] == base, "base alone")

-- No base: the window is gone (rows are never used without the base).
instance.baseframe, instance.rowframe = nil, rows
now = now + 0.05
assert(target.resolve() == nil, "no base: window unavailable")

-- Release gives the base its opacity back.
instance.baseframe, instance.rowframe = base, rows2
now = now + 0.05
assert(target.resolve() == proxy)
target.release(proxy)
assert(base.alpha == 0.9, "base restored on release")

-- A refresh with the same frames makes no new tables.
now = now + 0.05
target.resolve()
collectgarbage("collect")
collectgarbage("stop")
local before = collectgarbage("count")
for _ = 1, 200 do now = now + 0.05; target.resolve(); proxy:IsShown(); proxy:GetRect() end
local grown = collectgarbage("count") - before
collectgarbage("restart")
assert(grown < 4, "steady refreshes make no tables (" .. grown .. " KB)")

print("Frame Gambit Details window members passed")
