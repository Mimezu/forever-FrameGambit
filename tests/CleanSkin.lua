-- lua5.1 Interface/AddOns/FrameGambit/tests/CleanSkin.lua Interface/AddOns/FrameGambit
-- Clean Forever: theme registered, picker row, every role paints, slices are
-- pinned to the frame's edges, restore under another theme. Structural checks
-- with mock frames; the look itself is checked in game.
local root = arg[1] or "Interface/AddOns/FrameGambit"

local function Read(path)
    local file = assert(io.open(root .. "/" .. path, "rb"), path)
    local data = file:read("*a"); file:close()
    return data
end

-- Theme is a saved, valid choice ------------------------------------------------
do
    CreateFrame = function() return { RegisterEvent=function() end, RegisterUnitEvent=function() end,
        SetScript=function() end, GetScript=function() end } end
    SlashCmdList = {}
    local core = {}
    assert(loadfile(root .. "/Core.lua"))("FrameGambit", core)
    FrameGambitDB = { version=14, appearanceTheme="clean", profiles={ Default={ targets={} } } }
    core:MigrateDatabase()
    assert(FrameGambitDB.appearanceTheme == "clean", "Clean Forever survives the saved-settings check")
    local applied
    core.ApplyAppearanceTheme = function(_, id) applied = id end
    assert(core:SetAppearanceTheme("clean") and applied == "clean" and core:GetAppearanceTheme() == "clean")
    CreateFrame = nil
end

-- Options: palette and picker row ----------------------------------------------
local options = Read("Options.lua")
assert(options:find('clean = ConsoleTheme("Clean Forever"', 1, true), "Clean Forever palette registered")
do
    local first = assert(options:find("local appearanceOptions = {", 1, true))
    local last = assert(options:find("\n    }", first, true))
    local rows = assert((loadstring or load)("return " .. options:sub(first + #"local appearanceOptions = ", last + 6)))()
    local pad = tonumber(options:match("local APPEARANCE_PAD, APPEARANCE_ROW, APPEARANCE_CHOICE = (%d+)"))
    local step = tonumber(options:match("local APPEARANCE_PAD, APPEARANCE_ROW, APPEARANCE_CHOICE = %d+, (%d+)"))
    local choice = tonumber(options:match("local APPEARANCE_PAD, APPEARANCE_ROW, APPEARANCE_CHOICE = %d+, %d+, (%d+)"))
    local width = tonumber(options:match("local APPEARANCE_WIDTH = (%d+)"))
    assert(pad and step and choice and width)
    local count, last_row, legacy, clean = 0, 0
    for _, row in ipairs(rows) do last_row = math.max(last_row, row[5]); if row[1] == "legacy" then legacy = row end; if row[1] == "clean" then clean = row end end
    count = last_row + 1
    local height = pad * 2 + (count - 1) * step + choice
    assert(clean and clean[2] == "Clean Forever", "picker lists Clean Forever")
    assert(clean[5] == legacy[5] + 1 and clean[3] == legacy[3] and clean[4] == legacy[4],
        "Clean Forever is a full-width row under Blizzard Legacy")
    assert(clean[5] == last_row, "Clean Forever is the last row")
    for _, row in ipairs(rows) do
        local top = pad + row[5] * step
        assert(top + choice <= height - pad, row[2] .. " is cut off by the popover")
        assert(row[4] >= 8 and row[4] + row[3] <= width - 8, row[2] .. " leaves the popover sideways")
        for _, other in ipairs(rows) do
            if other ~= row and other[5] == row[5] then
                assert(row[4] + row[3] <= other[4] or other[4] + other[3] <= row[4], row[2] .. " overlaps " .. other[2])
            end
        end
    end
    assert(options:find("appearancePicker:SetSize(APPEARANCE_WIDTH, APPEARANCE_HEIGHT)", 1, true),
        "popover height follows its rows")
end
do
    local toc = Read("FrameGambit.toc")
    local legacy, clean, opts = toc:find("LegacySkin.lua", 1, true), toc:find("CleanSkin.lua", 1, true), toc:find("Options.lua", 1, true)
    assert(legacy and clean and opts and legacy < clean and clean < opts, "CleanSkin.lua loads after LegacySkin and before Options")
end

-- Mock frames -------------------------------------------------------------------
local current = "clean"
local ns = { ICON_TEXTURE = "icon" }
function ns:GetAppearanceTheme() return current end
function ns:IsCinematicActive() return false end
function ns:IsCinematicEditorTheme() return false end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function hooksecurefunc(object, name, fn)
    local original = object[name]
    object[name] = function(...) local result = { original(...) }; fn(...); return unpack(result) end
end
local M = {}
M.__index = M
local count = 0
local function Object(parent, name, kind)
    count = count + 1
    return setmetatable({ parent=parent, name=name, kind=kind or "Frame", points={}, hooks={}, shown=true, alpha=1,
        width=120, height=24, level=parent and parent.level + 1 or 500, enabled=true }, M)
end
function M:IsObjectType(kind) return self.kind == kind end
function M:SetSize(w,h) self.width,self.height=w,h; self.sized=true; self:Fire("OnSizeChanged",w,h) end
function M:GetSize() return self.width,self.height end
function M:SetWidth(w) self:SetSize(w,self.height) end
function M:SetHeight(h) self:SetSize(self.width,h) end
function M:GetWidth() return self.width end
function M:GetHeight() return self.height end
function M:SetPoint(...) self.points[#self.points+1]={...} end
function M:ClearAllPoints() self.points={} end
function M:SetAllPoints(other) self.all=other or self.parent end
function M:SetFrameLevel(v) self.level=v end
function M:GetFrameLevel() return self.level end
function M:GetParent() return self.parent end
function M:GetName() return self.name end
function M:EnableMouse(v) self.mouse=v end
function M:IsEnabled() return self.enabled end
function M:CreateTexture(_,layer,_,sub) local t=Object(self,nil,"Texture"); t.layer,t.sub=layer,sub; self.textures=(self.textures or 0)+1; return t end
function M:CreateFontString() return Object(self,nil,"FontString") end
function M:SetTexture(v) self.texture=v end
function M:SetColorTexture(...) self.color={...} end
function M:SetTexCoord(...) self.coords={...} end
function M:SetVertexColor(...) self.tint={...} end
function M:SetTextColor(...) self.ink={...} end
function M:SetShown(v) self.shown=not not v end
function M:Show() self.shown=true end
function M:Hide() self.shown=false end
function M:IsShown() return self.shown end
function M:SetAlpha(v) self.alpha=v end
function M:GetAlpha() return self.alpha end
function M:GetFontString() return self.label end
function M:GetThumbTexture() return self.thumb end
function M:SetThumbTexture(v) self.thumb=v end
function M:SetBackdropColor(r,g,b,a) self.backdrop={r,g,b,a} end
function M:GetBackdropColor() if self.backdrop then return unpack(self.backdrop) end end
function M:SetBackdropBorderColor(r,g,b,a) self.backdropBorder={r,g,b,a} end
function M:GetBackdropBorderColor() if self.backdropBorder then return unpack(self.backdropBorder) end end
function M:SetAtlas(v) self.atlas=v end
function M:SetRotation(v) self.rotation=v end
function M:SetDesaturated(v) self.desaturated=v end
function M:SetHorizTile(v) self.horizTile=v end
function M:CreateMaskTexture() return Object(self,nil,"MaskTexture") end
function M:AddMaskTexture(v) self.mask=v end
function M:SetText(v) self.text=v end
function M:SetDrawLayer(layer,sub) self.layer,self.sub=layer,sub end
function M:LockHighlight() end
function M:UnlockHighlight() end
function M:SetButtonState(v) self.buttonState=v end
function M:IsMouseMotionFocus() return self.mouseOn or false end
function M:HookScript(event,fn) self.hooks[event]=self.hooks[event] or {}; table.insert(self.hooks[event],fn) end
function M:Fire(event,...) for _,fn in ipairs(self.hooks[event] or {}) do fn(self,...) end end
function CreateFrame(kind,name,parent,template) local o=Object(parent,name,kind); o.template=template; return o end
UIParent = Object(nil, "UIParent")
C_Texture = { GetAtlasInfo = function() return { file=1, width=32, height=32, leftTexCoord=0, rightTexCoord=1, topTexCoord=0, bottomTexCoord=1 } end }
NineSliceUtil = { ApplyLayoutByName = function() end }

assert(loadfile(root .. "/LegacySkin.lua"))("FrameGambit", ns)
assert(loadfile(root .. "/CleanSkin.lua"))("FrameGambit", ns)
local clean, legacy = ns.CleanSkin, ns.LegacySkin
assert(clean and clean.ART)

-- Same dispatch as Options.lua's LegacyVisual: the skin that is on paints last.
local function Visual(kind, frame, state, opts)
    if current ~= "clean" then clean:Apply(kind, frame, state, opts) end
    legacy:Apply(kind, frame, state, opts, current == "legacy")
    if current == "clean" then clean:Apply(kind, frame, state, opts) end
end
local function Switch(theme)
    current = theme
    clean:SetActive(theme == "clean")
end
Switch("clean")

-- Art files exist and match ART ---------------------------------------------------
local function PngSize(name)
    local data = Read("Assets/Clean/Skin/" .. name .. ".png")
    assert(data:sub(1, 8) == "\137PNG\r\n\26\n", name .. ".png is a PNG")
    local function U32(at) local a,b,c,d = data:byte(at, at + 3); return ((a * 256 + b) * 256 + c) * 256 + d end
    return U32(17), U32(21)
end
for name, spec in pairs(clean.ART) do
    local w, h = PngSize(name)
    assert(w == spec.size and h == spec.size, name .. ".png must be " .. spec.size .. " px square")
    if spec.margin then assert(spec.margin * 2 < spec.size, name .. " margin") end
end
local generator = Read("tools/clean_art.py")
for name, spec in pairs(clean.ART) do
    if spec.margin then
        local size, margin = generator:match('"' .. name .. '": %((%d+), (%d+),')
        assert(tonumber(size) == spec.size and tonumber(margin) == spec.margin, name .. " matches SPEC in clean_art.py")
    end
end

-- Helpers -------------------------------------------------------------------------
local function Shown(part) return part and part.visible == true end
local function CheckAnchored(frame, part, label)
    assert(part and #part.pieces > 0, label .. " has pieces")
    for _, piece in ipairs(part.pieces) do
        assert(not piece.sized, label .. ": slices are pinned by anchors, never sized")
        assert(#piece.points == 2, label .. ": two anchors per slice")
        local a, b = piece.points[1], piece.points[2]
        assert(a[1] == "TOPLEFT" and b[1] == "BOTTOMRIGHT" and a[2] == frame and b[2] == frame,
            label .. ": slices anchor to the frame's edges")
        local valid = { TOPLEFT=1, TOP=1, TOPRIGHT=1, LEFT=1, CENTER=1, RIGHT=1, BOTTOMLEFT=1, BOTTOM=1, BOTTOMRIGHT=1 }
        assert(valid[a[3]] and valid[b[3]], label .. ": anchor points " .. tostring(a[3]) .. "/" .. tostring(b[3]))
    end
end
local function Item(frame) return clean.objects[frame] end

-- Shell (main window) ---------------------------------------------------------------
local main = CreateFrame("Frame", "FrameGambitOptions", UIParent)
main:SetSize(1180, 680)
ns.Options = main
local shellState = { art=Object(main), overlay=Object(main), topBar=Object(main), atlasBorder=Object(main),
    border={ Object(main), Object(main) } }
Visual("shell", main, shellState, {})
local shell = Item(main)
assert(shell.role == "window" and Shown(shell.visuals.fill) and Shown(shell.visuals.rim) and Shown(shell.visuals.shadow))
assert(not shellState.art.shown and not shellState.overlay.shown and not shellState.topBar.shown
    and not shellState.atlasBorder.shown and not shellState.border[1].shown, "facade shell art hidden")
CheckAnchored(main, shell.visuals.fill, "window fill")
CheckAnchored(main, shell.visuals.shadow, "window shadow")
assert(#shell.visuals.rim.pieces == 8, "rims are hollow")
-- Shadow reaches past the window; the fill ends on its edge.
assert(shell.visuals.shadow.pieces[1].points[1][4] == -24 and shell.visuals.fill.pieces[1].points[1][4] == 0)
-- Resizing keeps the anchors, never sizes a slice.
main:SetSize(931, 563)
CheckAnchored(main, shell.visuals.fill, "resized window")
local edge = shell.visuals.fill.pieces[2].points
assert(edge[1][3] == "TOPLEFT" and edge[2][3] == "TOPRIGHT", "top edge runs between the corner anchors")

-- Panels: title bar, cards, wells, floating popovers ------------------------------------
local header = CreateFrame("Frame", nil, main); header:SetSize(1156, 74); header._legacyHeader = true
main.header = header
local headerState = { bg=Object(header), border={ Object(header) } }
Visual("panel", header, headerState, {})
assert(Item(header).role == "header" and not headerState.bg.shown and not headerState.border[1].shown)
local cinematic = CreateFrame("Frame", nil, header); cinematic:SetSize(1140, 64); cinematic._legacyHeader = true
Visual("panel", cinematic, { bg=Object(cinematic) }, { inset=true })
assert(Item(cinematic).role == "well")
local targets = CreateFrame("Frame", nil, main); targets:SetSize(230, 560)
Visual("panel", targets, { bg=Object(targets), border={ Object(targets) } }, { inset=true })
assert(Item(targets).role == "card" and not Item(targets).floating)
CheckAnchored(targets, Item(targets).visuals.fill, "card")
local picker = CreateFrame("Frame", nil, main); picker:SetSize(252, 242); picker._cleanFloating = true
Visual("panel", picker, { bg=Object(picker) }, { inset=true })
assert(Item(picker).role == "window" and Shown(Item(picker).visuals.shadow), "popovers float with a shadow")
local dialog = CreateFrame("Frame", nil, main); dialog:SetSize(400, 300); dialog.blocker = Object(main)
Visual("panel", dialog, { bg=Object(dialog) }, { inset=true })
assert(Item(dialog).role == "window")
local rail = CreateFrame("Frame", nil, dialog); rail:SetSize(144, 200)
Visual("panel", rail, { bg=Object(rail) }, { inset=true })
assert(Item(rail).role == "well", "panels inside a popover are wells")
local help = CreateFrame("Frame", "FrameGambitHelpCenter", UIParent); help:SetSize(800, 560)
Visual("panel", help, { bg=Object(help) }, {})
assert(Item(help).role == "window", "free windows float")
local grip = CreateFrame("Frame", nil, main); grip:SetSize(8, 8)
local gripState = { bg=Object(grip) }
Visual("panel", grip, gripState, {})
assert(gripState.bg.shown and not Item(grip).on, "tiny grips keep their own art")

-- Buttons: rest, hover, press, disabled, primary, selected, tall cards, cinematic -------------
local function NewButton(w, h)
    local button = CreateFrame("Button", nil, targets); button:SetSize(w or 92, h or 24)
    button.label = Object(button, nil, "FontString")
    local state = { bg=Object(button), hover=Object(button), border={ Object(button) } }
    Visual("button", button, state)
    return button, state, Item(button)
end
local b, bs, bi = NewButton()
assert(bi.role == "button" and bi.visuals.fill.name == "button" and Shown(bi.visuals.rim))
assert(not bs.bg.shown and not bs.hover.shown and not bs.border[1].shown, "flat facade button hidden")
CheckAnchored(b, bi.visuals.fill, "button")
assert(bi.visuals.rim.tint[1] == clean.LINE_STRONG[1], "rest rim")
b.mouseOn = true; b:Fire("OnEnter")
assert(bi.visuals.rim.tint[1] > clean.LINE_STRONG[1] and bi.visuals.rim.tint[1] < clean.GOLD[1], "hover rim")
b:Fire("OnMouseDown")
assert(bi.visuals.fill.name == "button_down" and bi.visuals.rim.tint[1] == clean.GOLD[1], "pressed")
b:Fire("OnMouseUp"); b.mouseOn = false; b:Fire("OnLeave")
assert(bi.visuals.fill.name == "button")
local before = count
for _ = 1, 25 do Visual("button", b, bs); b:Fire("OnEnter"); b:Fire("OnLeave") end
assert(count == before, "repainting must not allocate textures")
b.enabled = false; b:Fire("OnDisable")
assert(b.label.ink[1] < 0.6 and bi.visuals.rim.tint[4] == 0.5 and not (bi.visuals.glow and bi.visuals.glow.visible))
b.enabled = true; b:Fire("OnEnable")

local primary, _, pi = NewButton(206, 30)
primary._primary = true; clean:Paint(primary)
assert(pi.visuals.fill.name == "tab_selected", "primary is the bronze selected-tab art")
assert(pi.visuals.fill.tint[1] <= 1 and pi.visuals.rim.tint[1] == clean.GOLD[1], "bronze with a gold rim")
assert(pi.visuals.fill.name ~= "button_gold", "never the bright gold fill")
assert(primary.label.ink[1] > 0.9 and primary.label.ink[3] < 0.8, "gold ink")
local choice, _, ci = NewButton(228, 22)
choice._selected = true; clean:Paint(choice)
assert(ci.visuals.rim.tint[1] == clean.GOLD[1] and Shown(ci.visuals.glow), "selected: gold rim and glow")
CheckAnchored(choice, ci.visuals.glow, "glow")
assert(ci.visuals.glow.pieces[1].points[1][4] == -14, "glow reaches past the button")
local card, _, cdi = NewButton(206, 70)
assert(cdi.visuals.fill.name == "panel", "tall side cards use the card gradient")
local cine, _, cni = NewButton(144, 24)
cine._cinematicAccent = true; clean:Paint(cine)
assert(cine.label.ink[1] == 0.90, "Cinematic keeps its amber ink")

-- Edit box: focus ring ---------------------------------------------------------------------
local edit = CreateFrame("EditBox", nil, targets); edit:SetSize(206, 24)
local es = { bg=Object(edit), border={ Object(edit) } }
Visual("edit", edit, es)
local ei = Item(edit)
assert(ei.role == "edit" and ei.visuals.fill.name == "edit" and not es.bg.shown)
edit:Fire("OnEditFocusGained")
assert(ei.visuals.rim.tint[1] == clean.GOLD[1] and Shown(ei.visuals.glow), "focus ring")
edit:Fire("OnEditFocusLost")
assert(not Shown(ei.visuals.glow))

-- Close: only its cross until hovered; the facade X is hidden, not faded ----------------
local close = CreateFrame("Button", nil, main); close:SetSize(26, 26)
local xs = { x=Object(close) }
Visual("close", close, xs)
local cl = Item(close)
assert(not xs.x.shown, "the old close glyph is hidden outright")
assert(cl.visuals.cross.shown and cl.visuals.cross.texture:find("close.png"), "smooth cross")
assert(not Shown(cl.visuals.fill) and not Shown(cl.visuals.rim), "no plate at rest")
close.mouseOn = true; close:Fire("OnEnter")
assert(Shown(cl.visuals.fill) and cl.visuals.cross.tint[1] == clean.GOLD[1], "hover plate and gold cross")
close.mouseOn = false; close:Fire("OnLeave")
-- Another skin's restore must not bring the old X back beside ours.
Visual("close", close, xs)
assert(not xs.x.shown and cl.visuals.cross.shown)

-- Rules: live card, enabled, disabled, Otherwise -----------------------------------------
local row = CreateFrame("Frame", nil, targets); row:SetSize(500, 39)
row:SetBackdropColor(0.08, 0.06, 0.04, 1); row:SetBackdropBorderColor(1, 0.8, 0.4, 1)
clean:Row(row, true, true)
local ri = Item(row)
assert(ri.role == "row" and Shown(ri.visuals.glow) and ri.visuals.rim.tint[1] == clean.GOLD[1], "live rule")
assert(row.backdrop[4] == 0 and row.backdropBorder[4] == 0, "flat backdrop hidden")
CheckAnchored(row, ri.visuals.fill, "row")
row:SetBackdropColor(0.2, 0.2, 0.2, 1)
assert(row.backdrop[4] == 0 and ri.color[1] == 0.2, "handlers' colours are kept, the flat backdrop stays hidden")
clean:Row(row, false, true)
assert(not Shown(ri.visuals.glow) and ri.visuals.rim.tint[1] == clean.LINE_STRONG[1], "enabled rule")
clean:Row(row, false, false)
assert(ri.visuals.rim.tint[1] == clean.LINE[1], "disabled rule")
row:SetSize(500, 70)
CheckAnchored(row, ri.visuals.fill, "row with its layout line open")
local rest = CreateFrame("Frame", nil, targets); rest:SetSize(500, 39)
clean:Row(rest, false)
assert(Item(rest).visuals.fill.name == "well", "Otherwise is a well")

-- Switches, sliders, scroll bars -----------------------------------------------------------
local toggle = CreateFrame("Frame", nil, card); toggle:SetSize(42, 20)
toggle.thumb = toggle:CreateTexture(nil, "OVERLAY")
clean:Switch(toggle, true)
local ti = Item(toggle)
assert(ti.visuals.fill.name == "pill" and ti.visuals.knob.shown and toggle.thumb.alpha == 0)
assert(ti.visuals.knob.points[1][1] == "RIGHT" and ti.visuals.rim.tint[1] == clean.GOLD[1], "on: knob right, gold rim")
clean:Switch(toggle, false)
assert(ti.visuals.knob.points[1][1] == "LEFT", "off: knob left")
local slider = CreateFrame("Slider", nil, targets); slider:SetSize(160, 9)
local thumb = slider:CreateTexture(nil, "OVERLAY"); slider:SetThumbTexture(thumb)
slider:SetBackdropColor(0.1, 0.1, 0.1, 1)
legacy:Slider(slider)  -- Legacy is off: leaves it alone
clean:Slider(slider)
local si = Item(slider)
assert(slider.thumb == si.knob and not thumb.shown and slider.backdrop[4] == 0, "knob replaces the thumb")
local track, scrollThumb = CreateFrame("Button", nil, targets), CreateFrame("Button", nil, targets)
track:SetSize(8, 400); scrollThumb:SetSize(6, 28)
clean:ScrollBar(track, scrollThumb)
assert(Item(track).on and Item(scrollThumb).visuals.fill.name == "pill", "thin scroll parts still paint")

-- Restore under another theme ----------------------------------------------------------------
Switch("legacy")
for frame, item in pairs(clean.objects) do
    assert(not item.on, "nothing stays on")
    for key, visual in pairs(item.visuals) do
        if visual.pieces then assert(not visual.visible, "visual " .. key .. " hidden") else assert(not visual.shown, key) end
    end
end
assert(shellState.art.shown and shellState.topBar.shown and shellState.border[1].shown, "shell art back")
assert(bs.bg.shown and bs.border[1].shown and es.bg.shown and headerState.bg.shown, "facade back")
assert(xs.x.shown, "facade close glyph back for other skins")
assert(row.backdrop[1] == 0.2 and row.backdrop[4] == 1 and row.backdropBorder[4] == 1, "flat backdrop colours back")
assert(slider.thumb == thumb and thumb.shown and not si.knob.shown, "original thumb back")
assert(toggle.thumb.alpha == 1, "square thumb back")
-- Repaints under Legacy: Clean stays out; Legacy's own art shows.
Visual("button", b, bs); Visual("close", close, xs); Visual("shell", main, shellState, {})
assert(not bi.visuals.fill.visible and bs.legacy and bs.legacy.visuals.art.visible)
assert(not shellState.art.shown, "Legacy hides the facade shell under its own art")
clean:Row(row, true, true); clean:Switch(toggle, true); clean:Slider(slider)
assert(not ri.on and not ti.visuals.knob.shown and slider.thumb == thumb)
legacy:Slider(slider)
assert(slider.thumb.atlas == "Minimal_SliderBar_Button", "Legacy's thumb under Legacy")
-- Handlers recolouring under another skin are not swallowed.
row:SetBackdropColor(0.3, 0.3, 0.3, 1); assert(row.backdrop[1] == 0.3)

-- Back to Clean: Legacy restores first, Clean paints last.
Switch("clean")
Visual("button", b, bs); Visual("close", close, xs); Visual("shell", main, shellState, {})
assert(bi.visuals.fill.visible and not bs.legacy.visuals.art.visible and not bs.bg.shown)
assert(not xs.x.shown and cl.visuals.cross.shown, "one cross only after Legacy -> Clean")
assert(not shellState.art.shown and not shellState.legacy.visuals.background.shown)
legacy:RefreshDetails(false)
clean:Refresh()
assert(ri.on and row.backdrop[4] == 0 and ri.color[1] == 0.3, "rows take the current colour back over")
assert(slider.thumb == si.knob and si.originalThumb == thumb, "Clean's knob; the real original is remembered")
legacy:RefreshDetails(false)  -- Options refreshes Legacy again after the editor theme
assert(slider.thumb == si.knob and si.knob.shown, "Legacy's restore leaves Clean's knob alone")
-- Clean -> other skin -> repaint by the facade leaves no Clean piece behind.
Switch("eui")
Visual("button", b, bs); Visual("panel", targets, {}, {})
assert(not bi.visuals.fill.visible and bs.bg.shown and not bs.legacy.visuals.art.visible)

print("Clean Forever skin: theme, picker row, roles, anchored slices, states and restore passed")
