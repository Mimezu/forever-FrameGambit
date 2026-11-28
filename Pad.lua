local _, ns = ...

-- The pad in Frame Gambit's own windows (MimezuPad, the suite's one contract:
-- docs/PAD.md). Navigation only: every press does what the mouse already does
-- on that control. The frames Frame Gambit fades are never in the ring.
local Pad = {}
ns.Pad = Pad

---------------------------------------------------------------------------
-- Pure logic (tests/Pad.lua)
---------------------------------------------------------------------------
-- The next index from index, wrapping (index nil: the first that way)
function Pad.Step(index, count, dir)
    if count < 1 then return nil end
    if not index then return dir < 0 and count or 1 end
    return (index - 1 + dir) % count + 1
end

-- One pad stop on a slider: about twenty across its range, on its own step
function Pad.SliderStep(min, max, step)
    step = (step and step > 0) and step or (max - min) / 20
    return step * math.max(1, math.floor((max - min) / step / 20 + 0.5))
end

function Pad.Nudge(value, min, max, step, dir)
    local stop = Pad.SliderStep(min, max, step)
    local snapped = min + math.floor((value - min) / stop + 0.5) * stop
    return math.max(min, math.min(max, snapped + dir * stop))
end

-- The top of the shown frames: the highest frame level
function Pad.Top(frames)
    local top, level
    for _, f in ipairs(frames) do
        if f and f:IsShown() then
            local l = f:GetFrameLevel() or 0
            if not level or l > level then top, level = f, l end
        end
    end
    return top
end

---------------------------------------------------------------------------
-- Hooks on the editor's own frames
---------------------------------------------------------------------------
local function Shown(f) return f and f:IsShown() and f:IsEnabled() end

-- A slider is one value row while enabled: left / right move it one stop
-- (OnValueChanged applies it, as a drag does). Disabled: out of the ring.
local nudges = setmetatable({}, { __mode = "k" })
local function Nudger(slider)
    nudges[slider] = nudges[slider] or function(dir)
        local min, max = slider:GetMinMaxValues()
        slider:SetValue(Pad.Nudge(slider:GetValue(), min, max, slider:GetValueStep(), dir))
    end
    return nudges[slider]
end
local function MarkSliders(root)
    for _, child in ipairs({ root:GetChildren() }) do
        if child:IsObjectType("Slider") then
            child.padNudge = child:IsEnabled() and Nudger(child) or nil
        else
            MarkSliders(child)
        end
    end
end

-- The gambit rows: R3 their On/Off; the drag handle stays the mouse's
local function MarkRows(content)
    for _, row in ipairs({ content:GetChildren() }) do
        local enabled, handle = rawget(row, "enabled"), rawget(row, "handle")
        if type(enabled) == "table" and type(handle) == "table" then
            handle.padSkip = true
            row.padSwitch = Shown(enabled) and function() enabled:Click() end or nil
        end
    end
end

-- The editor's popups: each with a blocker, plus the two header menus
local POPUPS = {
    "ProfilePicker", "ProfileTransfer", "ProfileDeleteConfirm", "ReactionPalette",
    "PercentagePicker", "ChatTextPicker", "FormPicker", "SpecPicker", "ConnectionPicker",
    "OpacityPicker", "LayoutSizePicker", "LayoutPositionPicker", "DurationPicker", "TimingPicker",
}
local function Popups()
    local panel = ns.Options
    local out = { panel.settingsPicker, panel.appearancePicker }
    for _, key in ipairs(POPUPS) do
        local f = ns[key]
        if f then
            out[#out + 1] = f
            if f.blocker then f.blocker.padSkip = true end
        end
    end
    return out
end

local function TopPopup()
    local top = Pad.Top(Popups())
    if top then MarkSliders(top) end
    return top
end

-- L1 / R1: the rail's previous / next target, as a click on its row; the
-- focus then on the new target's first gambit row
local stepped
local function StepTarget(dir)
    local panel = ns.Options
    local rows, index = {}, nil
    for _, row in ipairs(panel.targetContent._targetRows or {}) do
        if row:IsShown() then
            rows[#rows + 1] = row
            if row._targetID == panel.selected then index = #rows end
        end
    end
    local to = Pad.Step(index, #rows, dir)
    if to then stepped = true; rows[to]:Click() end
end

local function FirstGambit()
    if not stepped then return nil end
    stepped = nil
    MarkRows(ns.Options.reactionContent)
    local pts = {}
    for _, c in ipairs(MimezuPad.Collect(ns.Options.reactionContent, {})) do
        local x, y = MimezuPad.Center(c)
        if x then pts[#pts + 1] = { x, y, c } end
    end
    local first = MimezuPad.First(pts)
    return first and first[3] or nil
end

-- L2 / R2 in the palette: its categories, as a click on the category
local function StepCategory(dir)
    local palette = ns.ReactionPalette
    local order, index = ns.CONDITION_CATEGORY_ORDER, nil
    for i, category in ipairs(order) do if category.id == palette.categoryID then index = i end end
    local to = Pad.Step(index, #order, dir)
    local tab = to and palette.tabs[order[to].id]
    if tab then tab:Click() end
end

local function KeyCapture() return ns.CinematicKeyCapture and ns.CinematicKeyCapture:IsShown() end

---------------------------------------------------------------------------
-- The windows
---------------------------------------------------------------------------
local function AttachEditor()
    local panel = ns.Options
    for _, child in ipairs({ panel:GetChildren() }) do
        -- (the resize grip: the small Button in the bottom right corner)
        if child:IsObjectType("Button") and child:GetNumPoints() == 1 and child:GetPoint(1) == "BOTTOMRIGHT"
            and child:GetWidth() <= 24 then child.padSkip = true end
    end
    MimezuPad.Attach(panel, {
        tabs = StepTarget,
        first = FirstGambit,
        controls = function()
            MarkSliders(panel)
            MarkRows(panel.reactionContent)
            local out = MimezuPad.Collect(panel, {})
            -- (the tutorial's coach card teaches this window: its buttons join it)
            local card = ns.TutorialCard
            if card and card:IsShown() then MimezuPad.Collect(card, out) end
            return out
        end,
        popup = TopPopup,
        groups = function(dir, popup) if popup == ns.ReactionPalette then StepCategory(dir) end end,
        hasGroups = function(popup) return popup ~= nil and popup == ns.ReactionPalette end,
        busy = KeyCapture,
        -- (the empty band under the gambit list: no control there at any width)
        footer = { panel.center, "BOTTOMLEFT", 16, 14 },
    })
    -- Preview: the bar is the window; A or B return to the editor, L1 / R1
    -- still step the targets
    local bar = ns.PeekBar
    MimezuPad.Attach(bar, {
        -- (no gambit rows to land on here: the editor's first stays its own)
        tabs = function(dir) StepTarget(dir); stepped = nil end,
        controls = function() return { bar } end,
        close = function() ns:ExitEditorPeek() end,
    })
end

local function AttachPicker()
    local picker = ns.Picker
    local function Browsing() return picker.phase == "browse" and #(picker.candidates or {}) > 0 end
    MimezuPad.Attach(picker, {
        -- (the dock only: the picker itself is the screen-wide click catcher)
        controls = function()
            picker.dock.padX = Browsing() and function() ns:SelectPickerCandidate() end or nil
            return MimezuPad.Collect(picker.dock, {})
        end,
        -- (Previous is CyclePicker(1), Next CyclePicker(-1); the dock's buttons
        -- stay the same, so the focus stays where it is: false)
        groups = function(dir) ns:CyclePicker(-dir); return false end,
        hasGroups = Browsing,
        -- (B on "Use this frame?": choose again; else it cancels)
        back = function()
            if picker.phase ~= "confirm" then return false end
            ns:ChooseAgain()
            return true
        end,
        words = { PAD3 = "Choose", PADTRIGGERS = "Frames" },
        -- (inside the dock, between the help line and the buttons)
        footer = { picker.dock, "BOTTOMLEFT", 12, 38 },
    })
end

local function AttachHelp()
    local help = ns.HelpCenter
    MimezuPad.Attach(help, {
        groups = function(dir)
            local to = Pad.Step(help.topic, #help.topicButtons, dir)
            if to then help.topicButtons[to]:Click() end
        end,
        hasGroups = function() return true end,
        -- (after a step, and on open: the focus on the shown topic)
        first = function() return help.topicButtons[help.topic] end,
        words = { PADTRIGGERS = "Topics" },
        footer = { help, "BOTTOMLEFT", 220, 44 },
    })
end

-- Each window is attached when it is made, before its first show (Help is
-- made inside OpenHelp: attached right after it)
local function After(method, made, attach)
    local original = ns[method]
    ns[method] = function(self, ...)
        local had = made()
        local a, b, c = original(self, ...)
        if not had and made() and type(MimezuPad) == "table" then attach() end
        return a, b, c
    end
end
After("CreateOptions", function() return ns.Options end, AttachEditor)
After("CreatePicker", function() return ns.Picker end, AttachPicker)
After("OpenHelp", function() return ns.HelpCenter end, AttachHelp)
