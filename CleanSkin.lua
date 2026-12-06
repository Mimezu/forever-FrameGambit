local _, ns = ...

-- Clean Forever: the smooth, warm look of BindCards' Clean Forever theme.
-- Art: Assets\Clean\Skin (tools\clean_art.py). Tokens: docs\CLEAN-SKIN.md.
-- Decorations only: no changes to geometry, strata, scripts or click targets.
-- Every piece is a texture of the surface itself (no child frames). On only
-- while the appearance is "clean"; leaving it gives every surface back to the
-- bundled facade (and to the next skin) as it was.
local Clean = { objects = setmetatable({}, { __mode = "k" }) }
ns.CleanSkin = Clean

local DIR = "Interface\\AddOns\\FrameGambit\\Assets\\Clean\\Skin\\"
-- size / margin / outset in texels: must match SPEC in tools\clean_art.py.
local ART = {
    window = { size = 64, margin = 12 }, panel = { size = 64, margin = 8 },
    well = { size = 64, margin = 8 }, edit = { size = 64, margin = 8 },
    tile = { size = 64, margin = 6 }, button = { size = 64, margin = 6 },
    button_down = { size = 64, margin = 6 }, button_gold = { size = 64, margin = 6 },
    tab = { size = 64, margin = 6 }, tab_selected = { size = 64, margin = 10 },
    rim8 = { size = 64, margin = 12 }, rim6 = { size = 64, margin = 8 },
    rim5 = { size = 64, margin = 6 }, rim3 = { size = 64, margin = 6 },
    glow = { size = 64, margin = 22, outset = 14 },
    shadow = { size = 128, margin = 48, outset = 24 },
    pill = { size = 64, margin = 10 }, pill_rim = { size = 64, margin = 10 },
    close = { size = 32 }, knob = { size = 32 },
}
Clean.ART, Clean.DIR = ART, DIR

local function RGB(hex)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255, 1 }
end
local GOLD = RGB("F2CC6B")
local GOLD_INK = RGB("FFE7A6")
local LINE = RGB("4A3620")
local LINE_STRONG = RGB("7A5C2E")
local HOVER_RIM = { 0.780, 0.620, 0.300, 1 }  -- between line strong and gold
local CROSS = RGB("D9C7A3")
local PANEL = RGB("1C130C")
local HEADER = RGB("231710")
local RAISED = RGB("2A1D11")
local HOVER = RGB("4F3614")
local CARD_HOVER = RGB("3A2815")        -- tall cards light up less than buttons
local BRONZE = RGB("4A3415")
local WELL = RGB("150E09")
local MUTED = RGB("B8A584")
local FAINT = RGB("8F7D60")
local THUMB = RGB("B08A45")
local CINEMATIC = { 0.90, 0.52, 0.24, 1 }
Clean.GOLD, Clean.LINE, Clean.LINE_STRONG = GOLD, LINE, LINE_STRONG

function Clean:Enabled() return self.active == true and not self.suspended end
local function Enabled() return Clean:Enabled() end

-- Nine-slice ----------------------------------------------------------------
-- Fixed corners, stretched edges and centre, cut with SetTexCoord. "hollow"
-- pieces (rims, glows) have no centre. Glow and shadow reach past the frame.
local function Slice(frame, name, layer, sub, hollow)
    local art = { pieces = {}, name = name }
    function art:Update()
        local w, h = frame:GetSize()
        if type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then return end
        -- Paints call this on every hover and press: size check first.
        if self.w == w and self.h == h and self.drawn == self.name then return end
        self.w, self.h, self.drawn = w, h, self.name
        local spec = ART[self.name]
        local o = spec.outset or 0
        local W, H = w + 2 * o, h + 2 * o
        local m = math.min(spec.margin, W / 2, H / 2)
        local u = spec.margin / spec.size
        local file = DIR .. self.name .. ".png"
        -- Each piece is pinned to the frame's edges (never placed by size):
        -- neighbours share one anchor and round to the same physical pixel,
        -- so no seam opens between them at odd UI scales.
        local e = m - o
        local xs = { { "LEFT", -o, "LEFT", e, 0, u }, { "LEFT", e, "RIGHT", -e, u, 1 - u },
            { "RIGHT", -e, "RIGHT", o, 1 - u, 1 } }
        local ys = { { "TOP", o, "TOP", -e, 0, u }, { "TOP", -e, "BOTTOM", e, u, 1 - u },
            { "BOTTOM", e, "BOTTOM", -o, 1 - u, 1 } }
        local index = 0
        for row = 1, 3 do
            for col = 1, 3 do
                if not (hollow and row == 2 and col == 2) then
                    index = index + 1
                    local t = self.pieces[index]
                    if not t then
                        t = frame:CreateTexture(nil, layer, nil, sub)
                        self.pieces[index] = t
                        if self.tint then t:SetVertexColor(unpack(self.tint)) end
                    end
                    local x, y = xs[col], ys[row]
                    t:SetTexture(file)
                    t:SetTexCoord(x[5], x[6], y[5], y[6])
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", frame, y[1] .. x[1], x[2], y[2])
                    t:SetPoint("BOTTOMRIGHT", frame, y[3] .. x[3], x[4], y[4])
                    t:SetShown(self.visible == true)
                end
            end
        end
    end
    function art:SetArt(newName) self.name = newName end
    function art:SetShown(show)
        self.visible = show and true or false
        if show then self:Update() end
        for _, t in ipairs(self.pieces) do t:SetShown(self.visible) end
    end
    function art:Tint(r, g, b, a)
        a = a or 1
        local tint = self.tint
        if tint and tint[1] == r and tint[2] == g and tint[3] == b and tint[4] == a then return end
        self.tint = { r, g, b, a }
        for _, t in ipairs(self.pieces) do t:SetVertexColor(r, g, b, a) end
    end
    return art
end
Clean.Slice = Slice

-- Neutral ramps are darker than white: lift the tint so the middle of the
-- piece shows the colour asked for, without clipping bright ones.
local function Lift(color, k, shade)
    local top = math.max(color[1], color[2], color[3], 0.001)
    k = math.min(k, 1 / top) * (shade or 1)
    return color[1] * k, color[2] * k, color[3] * k, color[4] or 1
end

local function Part(item, frame, key, name, layer, sub, hollow)
    local v = item.visuals
    local part = v[key]
    if not part then
        part = Slice(frame, name, layer, sub, hollow)
        v[key] = part
    end
    part:SetArt(name)
    return part
end

local function Glow(item, frame, alpha, color)
    if alpha and alpha > 0 then
        local glow = Part(item, frame, "glow", "glow", "BACKGROUND", -7, true)
        local c = color or GOLD
        glow:Tint(c[1], c[2], c[3], alpha)
        glow:SetShown(true)
    elseif item.visuals.glow then
        item.visuals.glow:SetShown(false)
    end
end

-- True while the mouse is on the frame itself (not on a window above it).
local function MouseOn(frame)
    if frame.IsMouseMotionFocus then return frame:IsMouseMotionFocus() end
    return frame.IsMouseOver and frame:IsMouseOver() or false
end

-- Registry ------------------------------------------------------------------
local BUNDLED_KEYS = { "bg", "hover", "art", "overlay", "topBar", "bottomBar", "atlasBorder", "x" }

local function Item(frame)
    local item = Clean.objects[frame]
    if item then return item, false end
    item = { visuals = {}, original = {} }
    Clean.objects[frame] = item
    if frame.HookScript then
        frame:HookScript("OnSizeChanged", function() if Enabled() then Clean:Paint(frame) end end)
        frame:HookScript("OnShow", function() if Enabled() then Clean:Paint(frame) end end)
        if frame.IsObjectType and frame:IsObjectType("Button") then
            local function Repaint() if Enabled() then Clean:Paint(frame) end end
            frame:HookScript("OnEnter", function() item.hovered = true; Repaint() end)
            frame:HookScript("OnLeave", function() item.hovered = false; Repaint() end)
            frame:HookScript("OnMouseDown", function() item.pressed = true; Repaint() end)
            frame:HookScript("OnMouseUp", function() item.pressed = false; Repaint() end)
            frame:HookScript("OnHide", function() item.pressed = false; item.hovered = false end)
            frame:HookScript("OnEnable", Repaint)
            frame:HookScript("OnDisable", Repaint)
        elseif frame.IsObjectType and frame:IsObjectType("EditBox") then
            frame:HookScript("OnEditFocusGained", function() item.focused = true; if Enabled() then Clean:Paint(frame) end end)
            frame:HookScript("OnEditFocusLost", function() item.focused = false; if Enabled() then Clean:Paint(frame) end end)
        end
    end
    return item, true
end

-- Raw surfaces (rows, switches, sliders, scroll bars) keep a flat Backdrop
-- that their own handlers recolour. Remember the colour and keep the flat
-- backdrop invisible while Clean is on; give it back when Clean goes away.
local function TakeBackdrop(frame, item)
    if not frame.SetBackdropColor or item.backdropHooked then return end
    item.backdropHooked = true
    if hooksecurefunc then
        hooksecurefunc(frame, "SetBackdropColor", function(_, r, g, b, a)
            if item.painting or not Enabled() or not item.on then return end
            item.color = { r, g, b, a or 1 }
            item.painting = true; frame:SetBackdropColor(0, 0, 0, 0); item.painting = nil
        end)
        hooksecurefunc(frame, "SetBackdropBorderColor", function(_, r, g, b, a)
            if item.painting or not Enabled() or not item.on then return end
            item.border = { r, g, b, a or 1 }
            item.painting = true; frame:SetBackdropBorderColor(0, 0, 0, 0); item.painting = nil
        end)
    end
end

local function HideBackdrop(frame, item)
    if not frame.SetBackdropColor or item.hiddenBackdrop then return end
    if frame.GetBackdropColor then
        local r, g, b, a = frame:GetBackdropColor()
        if r then item.color = { r, g, b, a or 1 } end
    end
    if frame.GetBackdropBorderColor then
        local r, g, b, a = frame:GetBackdropBorderColor()
        if r then item.border = { r, g, b, a or 1 } end
    end
    item.painting = true
    frame:SetBackdropColor(0, 0, 0, 0); frame:SetBackdropBorderColor(0, 0, 0, 0)
    item.painting = nil
    item.hiddenBackdrop = true
end

local function Fade(item, region)
    if not region or not region.SetAlpha then return end
    if item.original[region] == nil then item.original[region] = region.GetAlpha and region:GetAlpha() or 1 end
    region:SetAlpha(0)
end

local function Restore(frame, item)
    for _, visual in pairs(item.visuals) do visual:SetShown(false) end
    if item.hiddenBundled and item.state then
        local state = item.state
        for _, key in ipairs(BUNDLED_KEYS) do
            if state[key] and state[key].Show then state[key]:Show() end
        end
        for _, t in ipairs(state.border or {}) do t:Show() end
        item.hiddenBundled = nil
    end
    for region, alpha in pairs(item.original) do region:SetAlpha(alpha) end
    wipe(item.original)
    if item.hiddenBackdrop then
        item.painting = true
        if item.color then frame:SetBackdropColor(unpack(item.color)) end
        if item.border then frame:SetBackdropBorderColor(unpack(item.border)) end
        item.painting = nil
        item.hiddenBackdrop = nil
    end
    if item.knob then
        if frame.GetThumbTexture and frame:GetThumbTexture() == item.knob then
            frame:SetThumbTexture(item.originalThumb)
            if item.originalThumb then item.originalThumb:Show() end
        end
        item.knob:Hide()
    end
    item.on = nil
end

local function HideBundled(item)
    local state = item.state
    if not state then return end
    for _, key in ipairs(BUNDLED_KEYS) do
        if state[key] and state[key].Hide then state[key]:Hide() end
    end
    for _, t in ipairs(state.border or {}) do t:Hide() end
    item.hiddenBundled = true
end

-- Roles ---------------------------------------------------------------------
local function IsFloating(frame)
    if not frame then return false end
    if frame._cleanFloating or frame.blocker then return true end
    return UIParent ~= nil and frame.GetParent and frame:GetParent() == UIParent or false
end

local function Role(frame, item)
    local kind = item.kind
    if kind == "shell" then return "window", true end
    if kind == "close" or kind == "edit" or kind == "row" or kind == "switch"
        or kind == "slider" or kind == "thumb" or kind == "track" then return kind end
    if kind == "button" then return "button" end
    -- Panels.
    if IsFloating(frame) then return "window", true end
    local options = ns.Options
    if options and frame == options.header then return "header" end
    if frame._legacyHeader then return "well" end
    local parent = frame.GetParent and frame:GetParent()
    if parent and parent ~= options and (IsFloating(parent) or (Clean.objects[parent] and Clean.objects[parent].floating)) then
        return "well"
    end
    return "card"
end

local function Label(frame)
    return frame.Text or (frame.GetFontString and frame:GetFontString())
end

-- Paint ---------------------------------------------------------------------
function Clean:Paint(frame)
    local item = self.objects[frame]
    if not item or item.painting then return end
    if not Enabled() then
        if item.on then Restore(frame, item) end
        return
    end
    local role, floating = Role(frame, item)
    local w, h = frame:GetSize()
    -- Tiny grips keep their original art (rows, sliders and scroll parts are thin by design).
    local raw = role == "row" or role == "switch" or role == "slider" or role == "thumb" or role == "track"
    if type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 or (not raw and (w < 12 or h < 12)) then
        if item.on then Restore(frame, item) end
        return
    end
    item.painting = true
    item.on, item.floating = true, floating
    if item.role ~= role then
        for _, visual in pairs(item.visuals) do visual:SetShown(false) end
        item.cache = item.cache or {}; item.cache[role] = item.cache[role] or {}
        item.visuals = item.cache[role]; item.role = role
    end
    HideBundled(item)
    item.painting = nil
    HideBackdrop(frame, item)
    item.painting = true

    local button = frame.IsObjectType and frame:IsObjectType("Button")
    local disabled = button and frame.IsEnabled and not frame:IsEnabled() or false
    local hovered = not disabled and button and (item.hovered or MouseOn(frame)) or false
    local pressed = item.pressed and not disabled or false
    local fill, rim, rimColor, glowAlpha = nil, nil, LINE, 0

    if role == "window" then
        fill = Part(item, frame, "fill", "window", "BACKGROUND", -3); fill:Tint(1, 1, 1, 1)
        rim = Part(item, frame, "rim", "rim8", "BORDER", 1, true)
        rimColor = LINE_STRONG
    elseif role == "header" then
        fill = Part(item, frame, "fill", "panel", "BACKGROUND", -3); fill:Tint(Lift(HEADER, 1 / 0.84))
        rim = Part(item, frame, "rim", "rim6", "BORDER", 1, true)
    elseif role == "well" then
        fill = Part(item, frame, "fill", "well", "BACKGROUND", -3); fill:Tint(1, 1, 1, 1)
        rim = Part(item, frame, "rim", "rim6", "BORDER", 1, true)
        if frame._legacyHeader and ns.IsCinematicEditorTheme and ns:IsCinematicEditorTheme() then
            rimColor = { CINEMATIC[1] * 0.7, CINEMATIC[2] * 0.7, CINEMATIC[3] * 0.7, 1 }
        end
    elseif role == "card" then
        fill = Part(item, frame, "fill", "panel", "BACKGROUND", -3); fill:Tint(Lift(PANEL, 1 / 0.84))
        rim = Part(item, frame, "rim", "rim6", "BORDER", 1, true)
    elseif role == "edit" then
        fill = Part(item, frame, "fill", "edit", "BACKGROUND", -3); fill:Tint(1, 1, 1, 1)
        rim = Part(item, frame, "rim", "rim5", "BORDER", 1, true)
        rimColor = item.focused and GOLD or LINE_STRONG
        glowAlpha = item.focused and 0.5 or 0
    elseif role == "row" then
        -- Rules: the live one is the picked card (gold rim and glow); other
        -- enabled rules carry a stronger rim than disabled ones.
        local active, on = item.rowActive, item.rowEnabled
        fill = Part(item, frame, "fill", on == nil and "well" or "panel", "BACKGROUND", -3)
        if on == nil then fill:Tint(1, 1, 1, 1) else fill:Tint(Lift(active and RAISED or PANEL, 1 / 0.84)) end
        rim = Part(item, frame, "rim", "rim6", "BORDER", 1, true)
        rimColor = active and GOLD or on and LINE_STRONG or LINE
        if active and ns.IsCinematicEditorTheme and ns:IsCinematicEditorTheme() then rimColor = CINEMATIC end
        glowAlpha = active and 0.55 or 0
    elseif role == "switch" then
        local on = item.switchOn
        fill = Part(item, frame, "fill", "pill", "BACKGROUND", -3)
        fill:Tint(Lift(on and BRONZE or WELL, 1 / 0.72))
        rim = Part(item, frame, "rim", "pill_rim", "BORDER", 1, true)
        rimColor = on and GOLD or LINE_STRONG
        local knob = item.visuals.knob
        if not knob then
            knob = frame:CreateTexture(nil, "OVERLAY", nil, 2)
            knob:SetTexture(DIR .. "knob.png")
            item.visuals.knob = knob
        end
        local size = math.max(8, h - 4)
        knob:SetSize(size, size)
        knob:ClearAllPoints()
        knob:SetPoint(on and "RIGHT" or "LEFT", frame, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
        local c = on and GOLD or MUTED
        knob:SetVertexColor(c[1], c[2], c[3], 1)
        knob:Show()
        Fade(item, frame.thumb)
    elseif role == "slider" then
        fill = Part(item, frame, "fill", "pill", "BACKGROUND", -3); fill:Tint(Lift(WELL, 1 / 0.72))
        rim = Part(item, frame, "rim", "pill_rim", "BORDER", 1, true)
        rimColor = LINE_STRONG
        if not item.knob then
            local legacy = ns.LegacySkin and ns.LegacySkin.sliders and ns.LegacySkin.sliders[frame]
            item.originalThumb = legacy and legacy.original or frame:GetThumbTexture()
            item.knob = frame:CreateTexture(nil, "OVERLAY", nil, 2)
            item.knob:SetTexture(DIR .. "knob.png")
            item.knob:SetSize(14, 14)
        end
        local c = item.cinematic and CINEMATIC or GOLD
        item.knob:SetVertexColor(c[1], c[2], c[3], 1)
        if frame:GetThumbTexture() ~= item.knob then
            local current = frame:GetThumbTexture()
            if current and current ~= item.knob then current:Hide() end
            frame:SetThumbTexture(item.knob)
        end
        item.knob:Show()
    elseif role == "track" then
        fill = Part(item, frame, "fill", "pill", "BACKGROUND", -3); fill:Tint(Lift(WELL, 1 / 0.72))
        rim = Part(item, frame, "rim", "pill_rim", "BORDER", 1, true)
    elseif role == "thumb" then
        fill = Part(item, frame, "fill", "pill", "BACKGROUND", -3)
        fill:Tint(Lift(hovered and GOLD or THUMB, 1 / 0.72))
    elseif role == "button" or role == "close" then
        local cinematic = frame._cinematicAccent or (frame._selected and ns.IsCinematicEditorTheme and ns:IsCinematicEditorTheme())
        local tall = h >= 40
        if frame._primary and role == "button" then
            -- Bronze with a gold rim and gold ink, like a picked tab: never
            -- a bright gold fill (it reads as a mobile game).
            fill = Part(item, frame, "fill", "tab_selected", "BACKGROUND", -3)
            local shade = disabled and 0.55 or pressed and 0.80 or hovered and 1.12 or 1
            shade = math.min(1, shade)
            fill:Tint(shade, shade, shade, 1)
            rimColor = GOLD
            glowAlpha = hovered and 0.35 or 0
        elseif frame._selected and role == "button" then
            fill = Part(item, frame, "fill", tall and "panel" or "button", "BACKGROUND", -3)
            fill:Tint(Lift(cinematic and { 0.30, 0.15, 0.06, 1 } or HOVER, tall and 1 / 0.84 or 1 / 0.70))
            rimColor = cinematic and CINEMATIC or GOLD
            glowAlpha = 0.80
        else
            local name = tall and "panel" or pressed and "button_down" or "button"
            fill = Part(item, frame, "fill", name, "BACKGROUND", -3)
            local base = role == "close" and RAISED or (hovered or pressed) and (tall and CARD_HOVER or HOVER) or RAISED
            fill:Tint(Lift(base, tall and 1 / 0.84 or 1 / 0.70, disabled and 0.6 or 1))
            if pressed then rimColor = GOLD
            elseif hovered then rimColor = HOVER_RIM
            else rimColor = LINE_STRONG end
        end
        rim = Part(item, frame, "rim", "rim5", "BORDER", 1, true)
        if disabled then glowAlpha = 0 end
        local label = role == "button" and Label(frame)
        if label and label.SetTextColor then
            if disabled then label:SetTextColor(FAINT[1], FAINT[2], FAINT[3], 1)
            elseif frame._cinematicAccent then label:SetTextColor(CINEMATIC[1], CINEMATIC[2], CINEMATIC[3], 1)
            elseif frame._primary or frame._selected then label:SetTextColor(GOLD_INK[1], GOLD_INK[2], GOLD_INK[3], 1) end
        end
    end

    if rim then
        rim:Tint(rimColor[1], rimColor[2], rimColor[3], (rimColor[4] or 1) * (disabled and 0.5 or 1))
    end
    -- The close button is only its cross until the mouse is over it.
    local plate = role ~= "close" or hovered or pressed
    if fill then fill:SetShown(plate) end
    if rim then rim:SetShown(plate) end
    if role == "close" then glowAlpha = 0 end
    Glow(item, frame, glowAlpha, rimColor == CINEMATIC and CINEMATIC or GOLD)
    if floating then
        local shadow = Part(item, frame, "shadow", "shadow", "BACKGROUND", -8)
        shadow:Tint(1, 1, 1, 1)
        shadow:SetShown(true)
    elseif item.visuals.shadow then
        item.visuals.shadow:SetShown(false)
    end

    if role == "close" then
        local cross = item.visuals.cross
        if not cross then
            cross = frame:CreateTexture(nil, "OVERLAY", nil, 7)
            cross:SetTexture(DIR .. "close.png")
            cross:SetPoint("CENTER")
            item.visuals.cross = cross
        end
        local size = math.max(10, math.min(14, math.min(w, h) - 8))
        cross:SetSize(size, size)
        local c = (hovered or pressed) and GOLD or CROSS
        local shade = pressed and 0.8 or 1
        cross:SetVertexColor(c[1] * shade, c[2] * shade, c[3] * shade, 1)
        cross:SetAlpha(1); cross:Show()
        -- The bundled X (state.x) is hidden outright by HideBundled: a glyph
        -- that is only faded came back beside ours on other skins' restores.
    end
    item.painting = nil
end

-- Entry points ----------------------------------------------------------------
-- Bundled facade objects (shell, panel, button, edit, close): Options calls
-- this after the facade has painted its flat regions.
function Clean:Apply(kind, frame, state, opts)
    if not frame or not frame.CreateTexture then return end
    if not Enabled() and not self.objects[frame] then return end
    local item = Item(frame)
    item.kind, item.state, item.opts = kind, state, opts
    self:Paint(frame)
end

-- Rules list cards. enabled == nil is the Otherwise card.
function Clean:Row(frame, active, enabled)
    if not frame or not frame.CreateTexture then return end
    if not Enabled() and not self.objects[frame] then return end
    local item = Item(frame)
    item.kind, item.rowActive, item.rowEnabled = "row", active and true or false, enabled
    TakeBackdrop(frame, item)
    self:Paint(frame)
end

function Clean:Switch(toggle, on)
    if not toggle or not toggle.CreateTexture or toggle.check then return end
    if not Enabled() and not self.objects[toggle] then return end
    local item = Item(toggle)
    item.kind, item.switchOn = "switch", on and true or false
    TakeBackdrop(toggle, item)
    self:Paint(toggle)
end

function Clean:Slider(slider, cinematic)
    if not slider or not slider.CreateTexture then return end
    local item = self.objects[slider]
    if not item then
        item = Item(slider)
        item.kind = "slider"
        TakeBackdrop(slider, item)
    end
    if cinematic ~= nil then item.cinematic = cinematic end
    self:Paint(slider)
end

function Clean:ScrollBar(track, thumb)
    for frame, kind in pairs({ [track] = "track", [thumb] = "thumb" }) do
        if frame and frame.CreateTexture then
            local item = Item(frame)
            item.kind = kind
            TakeBackdrop(frame, item)
            self:Paint(frame)
        end
    end
end

function Clean:Refresh()
    for frame in pairs(self.objects) do self:Paint(frame) end
end

-- Leaving Clean: give every surface back first, so the next skin and the
-- facade repaint from their own state, not from ours.
function Clean:SetActive(on)
    on = on and true or false
    if self.active and not on then
        self.suspended = true
        self:Refresh()
        self.suspended = nil
    end
    self.active = on
end
