"""Clean Forever skin art for Frame Gambit (Assets/Clean/Skin).

    python tools/clean_art.py                  # write the PNGs
    python tools/clean_art.py --preview X.png  # also composite a mock editor

Ported from BindCards' tools/clean_art.py: the shared pieces (window, panel,
well, edit, tile, button, tab, rims, glow, shadow, close) are drawn by the same
code and come out byte-for-byte like BindCards' art. Frame Gambit adds a pill
(switch tracks, slider rails, scroll thumbs), its rim and a round knob.

Every 9-slice image is a power of two with fixed corners of `margin` texels and
stretchable edges and centre. Vertical gradients live only between the top and
bottom margins, so stretching never bends them. Sizes, margins and outsets
must match ART in CleanSkin.lua (tests/CleanSkin.lua checks them). "Neutral"
pieces are grey ramps tinted by vertex colour in game.
"""
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SS = 8  # supersampling
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "Assets", "Clean", "Skin")


def rgb(hex_):
    return tuple(int(hex_[i:i + 2], 16) for i in (0, 2, 4))


# Tokens (docs/CLEAN-SKIN.md)
WINDOW_TOP, WINDOW_BOTTOM = rgb("261910"), rgb("17100A")
WELL_TOP, WELL_BOTTOM = rgb("0F0A06"), rgb("150E09")
BUTTON_TOP, BUTTON_BOTTOM = rgb("6B4A1C"), rgb("3F2A10")
GOLD = rgb("F2CC6B")
GOLD_TOP, GOLD_BOTTOM = rgb("FFF1A8"), rgb("E09A2B")
TOP_LIGHT = (255, 225, 160)

# name -> (size, margin, outset); mirrored by ART in CleanSkin.lua
SPEC = {
    "window": (64, 12, 0), "panel": (64, 8, 0), "well": (64, 8, 0), "edit": (64, 8, 0),
    "tile": (64, 6, 0), "button": (64, 6, 0), "button_down": (64, 6, 0),
    "button_gold": (64, 6, 0), "tab": (64, 6, 0), "tab_selected": (64, 10, 0),
    "rim8": (64, 12, 0), "rim6": (64, 8, 0), "rim5": (64, 6, 0), "rim3": (64, 6, 0),
    "glow": (64, 22, 14), "shadow": (128, 48, 24),
    # Frame Gambit only
    "pill": (64, 10, 0), "pill_rim": (64, 10, 0),
}


def shape(size, inset, radius, dy=0.0):
    """Anti-aliasing source: a rounded rectangle mask at SS resolution."""
    mask = Image.new("L", (size * SS, size * SS), 0)
    a, b = inset * SS, (size - inset) * SS - 1
    ImageDraw.Draw(mask).rounded_rectangle(
        (a, a + dy * SS, b, b + dy * SS), radius=max(0, radius) * SS, fill=255)
    return mask


def ramp(size, margin, top, bottom):
    """Vertical gradient: flat inside the margins, linear between them."""
    image = Image.new("RGB", (size * SS, size * SS))
    draw = ImageDraw.Draw(image)
    first, last = margin * SS, (size - margin) * SS
    for y in range(size * SS):
        t = min(1.0, max(0.0, (y - first) / float(last - first)))
        draw.line((0, y, size * SS, y),
                  fill=tuple(int(round(top[i] + (bottom[i] - top[i]) * t)) for i in range(3)))
    return image


def flat(size, color):
    return Image.new("RGB", (size * SS, size * SS), color)


def scale(mask, factor):
    return mask.point(lambda v: int(v * factor))


def blur(mask, radius):
    return mask.filter(ImageFilter.GaussianBlur(radius * SS))


def paint(base, color, mask):
    """Composite a solid colour through a mask onto an RGB image."""
    base.paste(flat(base.size[0] // SS, color), (0, 0), mask)


def finish(rgb_image, alpha):
    image = rgb_image.convert("RGBA")
    image.putalpha(alpha)
    return image.resize((image.size[0] // SS, image.size[1] // SS), Image.BOX)


def inner_shadow(size, inset, radius, dy, sigma, strength):
    """Soft shadow cast by the rim onto the inside (CSS inset shadow)."""
    inside = shape(size, inset, radius)
    hole = ImageChops.invert(shape(size, inset, radius, dy))
    return scale(ImageChops.multiply(blur(hole, sigma), inside), strength)


def top_light(size, inset, radius):
    """One-pixel crescent that follows the top edge."""
    return ImageChops.subtract(shape(size, inset, radius), shape(size, inset, radius, 1))


def gray(v):
    c = int(round(v * 255))
    return (c, c, c)


def surface(name, radius, top, bottom, edge=True, light=None, shadow=None, glow=None):
    """A filled piece: optional 1 px black outer edge, gradient, light, shadows."""
    size, margin, _ = SPEC[name]
    inset = 1 if edge else 0
    fill = shape(size, inset, radius - inset)
    # Colour under the anti-aliased rim: black edge, or the fill itself (no fringe).
    image = flat(size, (0, 0, 0)) if edge else ramp(size, margin, top, bottom)
    image.paste(ramp(size, margin, top, bottom), (0, 0), fill)
    if glow:      # warm glow from the rim inwards
        color, sigma, strength = glow
        paint(image, color, inner_shadow(size, inset, radius - inset, 0, sigma, strength))
    if shadow:    # dark inner shadow from the top
        dy, sigma, strength = shadow
        paint(image, (0, 0, 0), inner_shadow(size, inset, radius - inset, dy, sigma, strength))
    if light:
        color, strength = light
        paint(image, color, scale(top_light(size, inset + 1, radius - inset - 1), strength))
    return finish(image, shape(size, 0, radius))


def rim(name, radius, inset):
    size = SPEC[name][0]
    ring = ImageChops.subtract(shape(size, inset, radius - inset),
                               shape(size, inset + 1, radius - inset - 1))
    return finish(flat(size, (255, 255, 255)), ring)


def glow():
    size, _, outset = SPEC["glow"]
    body = shape(size, outset, 6)
    halo = blur(body, 5.0)
    ring = blur(ImageChops.subtract(shape(size, outset - 2, 8), shape(size, outset + 1, 5)), 0.6)
    return finish(flat(size, (255, 255, 255)), ImageChops.lighter(halo, scale(ring, 0.9)))


def drop_shadow():
    size, _, outset = SPEC["shadow"]
    return finish(flat(size, (0, 0, 0)), scale(blur(shape(size, outset, 8, 5), 7.0), 0.75))


def close():
    size = 32
    mask = Image.new("L", (size * SS, size * SS), 0)
    draw = ImageDraw.Draw(mask)
    a, b, w = 9.5 * SS, 22.5 * SS, int(2.6 * SS)
    for line in ((a, a, b, b), (b, a, a, b)):
        draw.line(line, fill=255, width=w)
        for x, y in (line[:2], line[2:]):
            draw.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    return finish(flat(size, (255, 255, 255)), mask)


def knob():
    """Round switch / slider knob: neutral dome, dark edge, light on top."""
    size = 32

    def disc(inset, dy=0.0):
        mask = Image.new("L", (size * SS, size * SS), 0)
        a, b = inset * SS, (size - inset) * SS - 1
        ImageDraw.Draw(mask).ellipse((a, a + dy * SS, b, b + dy * SS), fill=255)
        return mask

    image = flat(size, (0, 0, 0))
    image.paste(ramp(size, 4, gray(1.0), gray(0.70)), (0, 0), disc(3))
    light = ImageChops.subtract(disc(4), disc(4, 1.2))
    paint(image, (255, 255, 255), scale(light, 0.55))
    return finish(image, disc(2))


def build():
    art = {
        # Window: token gradient, black outer edge, warm light under the rim.
        "window": surface("window", 8, WINDOW_TOP, WINDOW_BOTTOM, light=(TOP_LIGHT, 0.10)),
        # Neutral panel/card: tinted in game with the colour the addon asks for.
        "panel": surface("panel", 6, gray(0.88), gray(0.80), light=((255, 255, 255), 1.0)),
        "well": surface("well", 5, WELL_TOP, WELL_BOTTOM, edge=False, shadow=(1.5, 2.2, 0.80)),
        "edit": surface("edit", 5, WELL_TOP, WELL_BOTTOM, edge=False, shadow=(1.5, 2.0, 0.70)),
        "tile": surface("tile", 3, WELL_TOP, WELL_BOTTOM, shadow=(1.0, 1.6, 0.70)),
        # Neutral raised control: 0.88 -> 0.52 is the token button gradient
        # around its middle colour (CleanSkin scales the tint by 1 / 0.70).
        "button": surface("button", 5, gray(0.88), gray(0.52), edge=False,
                          light=((255, 255, 255), 0.45)),
        "button_down": surface("button_down", 5, gray(0.50), gray(0.60), edge=False,
                               shadow=(1.5, 1.6, 0.55)),
        "button_gold": surface("button_gold", 5, GOLD_TOP, GOLD_BOTTOM, edge=False,
                               light=((255, 252, 232), 0.85)),
        "tab": surface("tab", 5, gray(0.92), gray(0.80), edge=False, light=((255, 255, 255), 0.5)),
        "tab_selected": surface("tab_selected", 5, BUTTON_TOP, BUTTON_BOTTOM, edge=False,
                                glow=(GOLD, 3.0, 0.30), light=(TOP_LIGHT, 0.25)),
        "rim8": rim("rim8", 8, 1), "rim6": rim("rim6", 6, 1),
        "rim5": rim("rim5", 5, 0), "rim3": rim("rim3", 3, 1),
        "glow": glow(), "shadow": drop_shadow(), "close": close(),
        # Sunken neutral pill (lighter at the bottom), tinted in game.
        "pill": surface("pill", 10, gray(0.62), gray(0.84), edge=False, shadow=(1.2, 1.6, 0.60)),
        "pill_rim": rim("pill_rim", 10, 0),
        "knob": knob(),
    }
    os.makedirs(OUT, exist_ok=True)
    for name, image in art.items():
        image.save(os.path.join(OUT, name + ".png"), optimize=True)
    return art


# Preview ---------------------------------------------------------------------
# Composites the pieces the way CleanSkin.lua does (same slices and tints), in
# the layout of the Frame Gambit editor.
def tinted(image, color):
    r, g, b = [min(1.0, c) for c in color[:3]]
    a = color[3] if len(color) > 3 else 1.0
    bands = image.split()
    return Image.merge("RGBA", (bands[0].point(lambda v: int(v * r)), bands[1].point(lambda v: int(v * g)),
                                bands[2].point(lambda v: int(v * b)), bands[3].point(lambda v: int(v * a))))


def nine(canvas, art, name, x, y, w, h, color=(1, 1, 1, 1), hollow=False):
    size, margin, outset = SPEC[name]
    image = tinted(art[name], color)
    x, y, w, h = x - outset, y - outset, w + 2 * outset, h + 2 * outset
    m = int(min(margin, w // 2, h // 2))
    xs = ((0, m, 0, margin), (m, w - 2 * m, margin, size - margin), (w - m, m, size - margin, size))
    ys = ((0, m, 0, margin), (m, h - 2 * m, margin, size - margin), (h - m, m, size - margin, size))
    for row, (dy, dh, v0, v1) in enumerate(ys):
        for col, (dx, dw, u0, u1) in enumerate(xs):
            if dw <= 0 or dh <= 0 or (hollow and row == 1 and col == 1):
                continue
            piece = image.crop((u0, v0, u1, v1)).resize((dw, dh), Image.BILINEAR)
            canvas.alpha_composite(piece, (x + dx, y + dy))


def hexc(hex_, alpha=1.0):
    return tuple(c / 255.0 for c in rgb(hex_)) + (alpha,)


def lift(color, k, shade=1.0):
    """CleanSkin.lua's Lift: brighten a tint so the ramp's middle shows it."""
    top = max(color[0], color[1], color[2], 0.001)
    k = min(k, 1 / top) * shade
    return (color[0] * k, color[1] * k, color[2] * k, color[3])


def preview(art, path):
    scale_up = 2
    W, H = 900, 520
    canvas = Image.new("RGBA", (W, H), rgb("0B0806") + (255,))
    draw = ImageDraw.Draw(canvas)

    def font(size, bold=False):
        names = ("georgiab.ttf", "segoeuib.ttf", "arialbd.ttf") if bold else ("georgia.ttf", "segoeui.ttf", "arial.ttf")
        for name in names:
            try:
                return ImageFont.truetype(name, size)
            except OSError:
                pass
        return ImageFont.load_default()

    def text(x, y, value, color, size=12, anchor="la", bold=False):
        draw.text((x, y), value, fill=rgb(color), font=font(size, bold), anchor=anchor)

    GOLD_C, LINE, STRONG = hexc("F2CC6B"), hexc("4A3620"), hexc("7A5C2E")
    HOVER_RIM = (0.780, 0.620, 0.300, 1)
    RAISED, HOVER, PANEL = hexc("2A1D11"), hexc("4F3614"), hexc("1C130C")
    HEADER, WELL = hexc("231710"), hexc("150E09")

    def plate(x, y, w, h, fill, rim_color, glow_alpha=0.0, name="button"):
        if glow_alpha:
            nine(canvas, art, "glow", x, y, w, h, GOLD_C[:3] + (glow_alpha,), hollow=True)
        nine(canvas, art, name, x, y, w, h, fill)
        nine(canvas, art, "rim5", x, y, w, h, rim_color, hollow=True)

    def button(x, y, w, h, label, state="normal", kind=None, ink=None):
        if kind == "primary":
            shade = {"hover": 1.0, "pressed": 0.80, "disabled": 0.55}.get(state, 1.0)
            plate(x, y, w, h, (shade, shade, shade, 1), GOLD_C, 0.35 if state == "hover" else 0, "tab_selected")
            text(x + w // 2, y + h // 2, label, ink or "FFE7A6", 12, "mm")
            return
        if state == "selected":
            plate(x, y, w, h, lift(HOVER, 1 / 0.70), GOLD_C, 0.80)
        elif state == "pressed":
            plate(x, y, w, h, lift(HOVER, 1 / 0.70), GOLD_C, 0, "button_down")
        elif state == "hover":
            plate(x, y, w, h, lift(HOVER, 1 / 0.70), HOVER_RIM)
        elif state == "disabled":
            plate(x, y, w, h, lift(RAISED, 1 / 0.70, 0.6), STRONG[:3] + (0.5,))
        else:
            plate(x, y, w, h, lift(RAISED, 1 / 0.70), STRONG)
        default = {"disabled": "8F7D60", "selected": "FFE7A6", "hover": "FFF3D6"}.get(state, "F0E2C4")
        text(x + w // 2, y + h // 2, label, ink or default, 12, "mm")

    def arrow(cx, cy, color="F2CC6B"):
        for i, span in enumerate((10, 6, 2)):
            draw.line((cx - span // 2, cy - 3 + i * 3, cx + span // 2 - 1, cy - 3 + i * 3), fill=rgb(color))

    def switch(x, y, on):
        w, h = 42, 20
        nine(canvas, art, "pill", x, y, w, h, lift(hexc("4A3415") if on else WELL, 1 / 0.72))
        nine(canvas, art, "pill_rim", x, y, w, h, GOLD_C if on else STRONG, hollow=True)
        k = tinted(art["knob"], GOLD_C if on else hexc("B8A584")).resize((16, 16), Image.LANCZOS)
        canvas.alpha_composite(k, (x + (w - 18 if on else 2), y + 2))

    def edit(x, y, w, h, value, focused=False, hint=False):
        if focused:
            nine(canvas, art, "glow", x, y, w, h, GOLD_C[:3] + (0.50,), hollow=True)
        nine(canvas, art, "edit", x, y, w, h)
        nine(canvas, art, "rim5", x, y, w, h, GOLD_C if focused else STRONG, hollow=True)
        text(x + 28, y + h // 2, value, "8F7D60" if hint else "F0E2C4", 12, "lm")
        draw.ellipse((x + 10, y + h // 2 - 5, x + 18, y + h // 2 + 3), outline=rgb("B8A584"), width=1)
        draw.line((x + 17, y + h // 2 + 2, x + 20, y + h // 2 + 5), fill=rgb("B8A584"), width=1)

    def card(x, y, w, h, fill=PANEL, rim_name="rim6", rim_color=LINE, name="panel"):
        nine(canvas, art, name, x, y, w, h, lift(fill, 1 / 0.84) if name == "panel" else (1, 1, 1, 1))
        nine(canvas, art, rim_name, x, y, w, h, rim_color, hollow=True)

    # Window with drop shadow ------------------------------------------------
    wx, wy, ww, wh = 24, 20, 852, 480
    nine(canvas, art, "shadow", wx, wy, ww, wh)
    nine(canvas, art, "window", wx, wy, ww, wh)
    nine(canvas, art, "rim8", wx, wy, ww, wh, STRONG, hollow=True)

    # Title bar card: icon, title, toolbar ------------------------------------
    hx, hy, hw, hh = wx + 12, wy + 12, ww - 24, 74
    card(hx, hy, hw, hh, HEADER)
    icon = Image.new("RGB", (42, 42))
    a, b = rgb("8C5A2B"), rgb("2B170B")
    icon.putdata([tuple(int(a[k] + (b[k] - a[k]) * (px + py) / 82.0) for k in range(3))
                  for py in range(42) for px in range(42)])
    canvas.paste(icon, (hx + 13, hy + 14))
    nine(canvas, art, "rim3", hx + 13, hy + 14, 42, 42, STRONG, hollow=True)
    text(hx + 66, hy + 16, "Frame Gambit", "F2CC6B", 17, bold=True)
    text(hx + 66, hy + 40, "v1.3.24", "B8A584", 11)
    ry = hy + 25
    button(hx + 330, ry, 150, 24, "Profile: Default")
    arrow(hx + 330 + 140, ry + 12)
    button(hx + 486, ry, 144, 24, "Edit Cinematic", ink="E6853D")
    button(hx + 646, ry, 76, 24, "Preview", "hover")
    draw.line((hx + 730, ry + 3, hx + 730, ry + 21), fill=rgb("4A3620"))
    button(hx + 738, ry, 80, 24, "Appearance", "selected")
    # Close (26 px, top-right corner): only its cross until hovered.
    cross = tinted(art["close"], hexc("D9C7A3")).resize((14, 14), Image.LANCZOS)
    canvas.alpha_composite(cross, (wx + ww - 4 - 26 + 6, wy + 4 + 6))

    top = hy + hh + 12
    bottom = wy + wh - 12
    # Frames list -----------------------------------------------------------
    tx, tw = wx + 12, 230
    card(tx, top, tw, bottom - top)
    text(tx + 12, top + 12, "Frames", "F2CC6B", 13, bold=True)
    button(tx + 12, top + 36, 99, 24, "Pick on screen")
    button(tx + 119, top + 36, 99, 24, "Discover UI")
    edit(tx + 12, top + 68, 206, 24, "Filter frames", hint=True)
    rows = (("Player", "primary"), ("Target", "normal"), ("Minimap", "normal"),
            ("Party Frames", "normal"), ("Chat", "hover"), ("Action Bar 1", "muted"),
            ("Objective Tracker", "muted"))
    for i, (label, state) in enumerate(rows):
        y = top + 102 + i * 27
        managed = state != "muted"
        if state == "primary":
            plate(tx + 12, y, 196, 24, (1, 1, 1, 1), GOLD_C, 0, "tab_selected")
            ink = "FFE7A6"
        elif state == "hover":
            plate(tx + 12, y, 196, 24, lift(HOVER, 1 / 0.70), HOVER_RIM)
            ink = "F2CC6B"
        else:
            plate(tx + 12, y, 196, 24, lift(RAISED, 1 / 0.70), STRONG)
            ink = "F2CC6B" if managed else "B8A584"
        draw.rectangle((tx + 19, y + 10, tx + 23, y + 14), fill=rgb("F2CC6B" if managed else "8F7D60"))
        text(tx + 34, y + 12, label, ink, 12, "lm")
    # Scrollbar: well pill rail with a muted gold thumb.
    nine(canvas, art, "pill", tx + tw - 16, top + 102, 8, 180, lift(WELL, 1 / 0.72))
    nine(canvas, art, "pill_rim", tx + tw - 16, top + 102, 8, 180, LINE, hollow=True)
    nine(canvas, art, "pill", tx + tw - 15, top + 104, 6, 60, lift(hexc("B08A45"), 1 / 0.72))

    # Rules (center) ----------------------------------------------------------
    px, pw = wx + ww - 12 - 230, 230
    cx, cw = tx + tw + 10, px - 10 - (tx + tw + 10)
    card(cx, top, cw, bottom - top)
    text(cx + 14, top + 12, "Player", "F2CC6B", 15, bold=True)
    text(cx + 14, top + 34, "Active now: In combat -> 100%", "F2CC6B", 11)
    button(cx + cw - 98, top + 10, 84, 24, "Copy rules")
    button(cx + cw - 188, top + 10, 84, 24, "Paste rules", "disabled")
    reactions = (("In combat", "100%", "active"), ("Has target", "80%", "on"),
                 ("Mouseover", "100%", "on"), ("Resting", "30%", "off"))
    for i, (label, value, state) in enumerate(reactions):
        y = top + 60 + i * 47
        x, w, h = cx + 12, cw - 24, 39
        if state == "active":
            nine(canvas, art, "glow", x, y, w, h, GOLD_C[:3] + (0.55,), hollow=True)
            nine(canvas, art, "panel", x, y, w, h, lift(RAISED, 1 / 0.84))
            nine(canvas, art, "rim6", x, y, w, h, GOLD_C, hollow=True)
        else:
            nine(canvas, art, "panel", x, y, w, h, lift(hexc("1C130C"), 1 / 0.84))
            nine(canvas, art, "rim6", x, y, w, h, STRONG if state == "on" else LINE, hollow=True)
        alpha_ink = state != "off"
        text(x + 10, y + 19, "::", "B8A584", 12, "lm")
        switch(x + 26, y + 10, state != "off")
        text(x + 80, y + 19, label, ("FFE7A6" if state == "active" else "F0E2C4") if alpha_ink else "8F7D60", 13, "lm")
        button(x + w - 62, y + 8, 54, 24, value, "normal" if alpha_ink else "disabled")
        button(x + w - 92, y + 9, 22, 22, "", "normal")
        draw.line((x + w - 86, y + 20, x + w - 76, y + 20), fill=rgb("F2CC6B"))
        draw.line((x + w - 81, y + 15, x + w - 81, y + 25), fill=rgb("F2CC6B"))
    y = top + 60 + 4 * 47
    button(cx + 12, y, cw - 24, 30, "+ Add reaction", kind="primary")
    y += 38
    nine(canvas, art, "well", cx + 12, y, cw - 24, 39)
    nine(canvas, art, "rim6", cx + 12, y, cw - 24, 39, LINE, hollow=True)
    text(cx + 41, y + 19, "Otherwise", "B8A584", 13, "lm")
    button(cx + cw - 74, y + 8, 54, 24, "0%")

    # Side cards (presence) ----------------------------------------------------
    card(px, top, pw, bottom - top)
    text(px + 14, top + 13, "Transition & relationships", "F2CC6B", 13, bold=True)
    for i, (title, on, state) in enumerate((("Linked child", True, "hover"), ("Visibility child", False, "normal"))):
        y = top + 44 + i * 77
        nine(canvas, art, "panel", px + 12, y, 206, 70, lift(hexc("3A2815") if state == "hover" else RAISED, 1 / 0.84))
        nine(canvas, art, "rim5", px + 12, y, 206, 70, HOVER_RIM if state == "hover" else STRONG, hollow=True)
        nine(canvas, art, "rim3", px + 20, y + 18, 34, 34, LINE, hollow=True)
        draw.ellipse((px + 29, y + 27, px + 45, y + 43), outline=rgb("E0B96A"), width=2)
        text(px + 64, y + 13, title, "F2CC6B", 13, bold=True)
        text(px + 64, y + 46, "On" if on else "Off", "F2CC6B" if on else "B8A584", 11, "lm")
        switch(px + 90, y + 37, on)
        arrow(px + 202, y + 35)
    # Slider (fade timing) and the reset buttons.
    y = top + 210
    text(px + 14, y, "Fade in 0.25s", "B8A584", 11)
    nine(canvas, art, "pill", px + 98, y + 2, 110, 9, lift(WELL, 1 / 0.72))
    nine(canvas, art, "pill_rim", px + 98, y + 2, 110, 9, STRONG, hollow=True)
    k = tinted(art["knob"], GOLD_C).resize((14, 14), Image.LANCZOS)
    canvas.alpha_composite(k, (px + 128, y))
    button(px + pw - 120, bottom - 66, 108, 24, "Remove from list")
    button(px + pw - 110, bottom - 36, 98, 24, "Reset frame", "pressed")

    def save(image, target):
        os.makedirs(os.path.dirname(os.path.abspath(target)), exist_ok=True)
        image = image.convert("RGB")
        image.save(target)
        root, ext = os.path.splitext(target)
        image.resize((W * scale_up, H * scale_up), Image.BICUBIC).save(root + "@2x" + ext)

    # The editor alone, then with the Appearance popover open.
    save(canvas, path)

    # Appearance popover (floating) -------------------------------------------
    # Anchored TOP to the Appearance button's bottom, clamped to the screen.
    ax, ay, aw = min(hx + 738 + 40 - 126, W - 252 - 8), hy + 25 + 24 + 6, 252
    rows = 8
    ah = 12 + rows * 28 - 6 + 12
    nine(canvas, art, "shadow", ax, ay, aw, ah)
    nine(canvas, art, "window", ax, ay, aw, ah)
    nine(canvas, art, "rim8", ax, ay, aw, ah, STRONG, hollow=True)
    grid = (("Ellesmere", "Mimezu", "Luminous"), ("Charcoal", "Chalk", "Tungsten"),
            ("Editorial", "Super NES", "Famicom"), ("GameCube", "Genesis", "PS1"),
            ("PS2", "Xbox", "Xbox 360"))
    widths = ((70, 10), (68, 86), (78, 160))
    for r, names in enumerate(grid):
        for c, name in enumerate(names):
            w, x = widths[c]
            button(ax + x, ay + 12 + r * 28, w, 22, name)
    button(ax + 10, ay + 12 + 5 * 28, 100, 22, "Violet Mist")
    button(ax + 116, ay + 12 + 5 * 28, 120, 22, "Violet Bloom")
    button(ax + 10, ay + 12 + 6 * 28, 228, 22, "Blizzard Legacy")
    button(ax + 10, ay + 12 + 7 * 28, 228, 22, "Clean Forever", "selected")

    root, ext = os.path.splitext(path)
    save(canvas, root + "-appearance" + ext)


if __name__ == "__main__":
    pieces = build()
    print("wrote %d images to %s" % (len(pieces), os.path.normpath(OUT)))
    if "--preview" in sys.argv:
        target = sys.argv[sys.argv.index("--preview") + 1]
        preview(pieces, target)
        print("preview " + target)
