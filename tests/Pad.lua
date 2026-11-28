-- Pad.lua: the pure steps and how the editor's windows are attached.
-- Run from the addon folder: lua5.1 tests/Pad.lua .
local root = arg and arg[1] or "."

local function frame(o)
    o = o or {}
    o.shown = o.shown ~= false
    o.children = o.children or {}
    function o:IsShown() return self.shown end
    function o:IsEnabled() return self.enabled ~= false end
    function o:GetFrameLevel() return self.level or 1 end
    function o:GetChildren() return unpack(self.children) end
    function o:IsObjectType(t) return self.kind == t end
    function o:Click() self.clicks = (self.clicks or 0) + 1; if self.onClick then self.onClick() end end
    return o
end

local attached = {}
MimezuPad = {
    Attach = function(window, opts) attached[window] = opts; return {} end,
    Collect = function(root, out) for _, c in ipairs(root.children) do out[#out + 1] = c end; return out end,
    Center = function(c) return c.x, c.y end,
    First = function(pts) return pts[1] end,
}

local ns = {}
local made = {}
ns.CreateOptions = function(self)
    if self.Options then return end
    made.options = (made.options or 0) + 1
    local rows = { frame({ _targetID = "a" }), frame({ _targetID = "b" }), frame({ _targetID = "c", shown = false }), frame({ _targetID = "d" }) }
    self.Options = frame({
        selected = "a",
        targetContent = { _targetRows = rows },
        reactionContent = frame(),
        center = frame(),
        header = { GetLeft = function() return 100 end, GetTop = function() return 500 end },
        subtitle = { GetLeft = function() return 170 end, GetTop = function() return 466 end, SetAlpha = function(s, a) s.alpha = a end },
    })
    for _, row in ipairs(rows) do row.onClick = function() self.Options.selected = row._targetID end end
    self.PeekBar = frame()
end
ns.CreatePicker = function(self) self.Picker = self.Picker or frame({ dock = frame() }) end
ns.OpenHelp = function(self) self.HelpCenter = self.HelpCenter or frame({ topicButtons = {} }) end
ns.CONDITION_CATEGORY_ORDER = { { id = "system" }, { id = "character" }, { id = "party" } }
assert(loadfile(root .. "/Pad.lua"))("FrameGambit", ns)
local Pad = ns.Pad

-- Steps wrap; from nothing they start at the end that way
assert(Pad.Step(1, 3, 1) == 2 and Pad.Step(3, 3, 1) == 1 and Pad.Step(1, 3, -1) == 3)
assert(Pad.Step(nil, 3, 1) == 1 and Pad.Step(nil, 3, -1) == 3 and Pad.Step(1, 0, 1) == nil)

-- About twenty stops across a slider, on its own step
local function near(a, b) return math.abs(a - b) < 1e-9 end
assert(near(Pad.SliderStep(0, 1, 0.01), 0.05), "opacity: 5 %")
assert(near(Pad.SliderStep(40, 100, 1), 3), "FOV: 3")
assert(near(Pad.SliderStep(0, 0.25, 0.01), 0.01), "letterbox: its own step")
assert(near(Pad.SliderStep(0.5, 30, 0.25), 1.5), "duration: 1.5 s")
assert(near(Pad.Nudge(0.5, 0, 1, 0.01, 1), 0.55) and near(Pad.Nudge(0.52, 0, 1, 0.01, -1), 0.45))
assert(Pad.Nudge(1, 0, 1, 0.01, 1) == 1 and Pad.Nudge(0, 0, 1, 0.01, -1) == 0, "clamped")

-- The top popup: the highest shown
local low, high, hidden = frame({ level = 590 }), frame({ level = 600 }), frame({ level = 700, shown = false })
assert(Pad.Top({ low, hidden, high }) == high and Pad.Top({ hidden }) == nil)

-- Each window is attached once, when it is made
ns:CreateOptions(); ns:CreateOptions()
local panel = ns.Options
local editor = assert(attached[panel], "the editor is attached")
assert(attached[ns.PeekBar], "the Preview bar is attached")
ns:CreatePicker(); ns:CreatePicker()
assert(attached[ns.Picker] and attached[ns.Picker].words.PAD3 == "Choose")
ns:OpenHelp()
assert(attached[ns.HelpCenter])
local n = 0
for _ in pairs(attached) do n = n + 1 end
assert(n == 4, "four windows: " .. n)

-- L1 / R1 click the next shown target in the rail, wrapping
editor.tabs(1); assert(panel.selected == "b")
editor.tabs(1); assert(panel.selected == "d", "the filtered-out row is skipped")
editor.tabs(1); assert(panel.selected == "a")
editor.tabs(-1); assert(panel.selected == "d")

-- After a step the focus starts on the first gambit row, once; a fresh
-- row's drag handle is skipped before the first is chosen
local first = frame({ x = 1, y = 2 })
local freshHandle = frame()
local freshRow = frame({ enabled = frame(), handle = freshHandle })
panel.reactionContent.children = { freshRow, first }
assert(editor.first() == first and editor.first() == nil)
assert(freshHandle.padSkip, "marked before the pick")

-- The Preview bar's L1 / R1 step the targets but leave no first for later
local barOpts = attached[ns.PeekBar]
barOpts.tabs(1)
assert(editor.first() == nil, "no stale step after Preview")

-- The legend sits in the band under the gambit list; the subtitle is left alone
assert(editor.footer[1] == panel.center and editor.footer[2] == "BOTTOMLEFT" and editor.footer[4] < 44)
assert(editor.onActive == nil, "the subtitle carries state: never hidden")
assert(attached[ns.Picker].footer[1] == ns.Picker.dock and attached[ns.Picker].footer[4] > 0, "inside the dock")

-- Gambit rows: R3 clicks On/Off while it shows; the drag handle is skipped
local enabled, handle = frame(), frame()
local row = frame({ enabled = enabled, handle = handle })
panel.reactionContent.children = { row }
panel.settingsPicker, panel.appearancePicker = frame({ shown = false }), frame({ shown = false })
editor.controls()
assert(handle.padSkip and type(row.padSwitch) == "function")
row.padSwitch(); assert(enabled.clicks == 1)
enabled.shown = false; editor.controls(); assert(row.padSwitch == nil)

-- Popups: the top one, its blocker skipped and its sliders made value rows
local value = 0.5
local slider = frame({ kind = "Slider" })
function slider:GetMinMaxValues() return 0, 1 end
function slider:GetValueStep() return 0.01 end
function slider:GetValue() return value end
function slider:SetValue(v) value = v end
local blocker = frame()
ns.OpacityPicker = frame({ level = 600, blocker = blocker, children = { slider } })
ns.ProfilePicker = frame({ level = 590 })
assert(editor.popup() == ns.OpacityPicker and blocker.padSkip)
slider.padNudge(1); assert(near(value, 0.55))
slider.enabled = false; editor.popup(); assert(slider.padNudge == nil, "a disabled slider is out of the ring")
slider.enabled = true; editor.popup(); assert(type(slider.padNudge) == "function")
ns.OpacityPicker.shown = false
assert(editor.popup() == ns.ProfilePicker)

-- L2 / R2: the palette's categories only
local tabs = {}
for _, c in ipairs(ns.CONDITION_CATEGORY_ORDER) do tabs[c.id] = frame() end
ns.ReactionPalette = frame({ categoryID = "system", tabs = tabs })
assert(editor.hasGroups(ns.ReactionPalette) and not editor.hasGroups(nil) and not editor.hasGroups(ns.ProfilePicker))
editor.groups(-1, ns.ReactionPalette); assert(tabs.party.clicks == 1)

-- A key capture listening: every press passes on
assert(not editor.busy())
ns.CinematicKeyCapture = frame()
assert(editor.busy())

-- The picker: L2 / R2 are Previous / Next, X chooses while browsing, B on
-- the confirm step chooses again
local picker, cycled, chosen, again = ns.Picker, nil, 0, 0
function ns:CyclePicker(d) cycled = d end
function ns:SelectPickerCandidate() chosen = chosen + 1 end
function ns:ChooseAgain() again = again + 1 end
local p = attached[picker]
picker.phase, picker.candidates = "browse", { {} }
assert(p.hasGroups()); assert(p.groups(1) == false and cycled == -1, "R2 is Next; the focus stays")
p.controls(); picker.dock.padX(); assert(chosen == 1)
assert(p.back() == false)
picker.phase = "confirm"
assert(not p.hasGroups()); p.controls(); assert(picker.dock.padX == nil)
assert(p.back() == true and again == 1)

-- Help: L2 / R2 step the topics
local help = ns.HelpCenter
help.topicButtons, help.topic = { frame(), frame() }, 2
attached[help].groups(1); assert(help.topicButtons[1].clicks == 1)
help.topic = 1; assert(attached[help].first() == help.topicButtons[1], "the focus on the shown topic")

print("PASS: Pad.lua (steps, sliders, popups, the editor, picker and help attached)")
