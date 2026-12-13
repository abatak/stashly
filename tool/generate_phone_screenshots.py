"""Designs the eight Google Play phone screenshots for Stashly.

Each image stands on its own: one feature, its own accent colour and its
own composition, all in the app's dark style.

  1 Home          teal     upright phone with lifted home cards
  2 Moving mode   amber    move progress and box tiles (new in 1.1)
  3 Search        violet   a big search bar above the results
  4 Boxes         green    the room > shelf > box path and its contents
  5 QR labels     light    a cardboard box wearing its label
  6 Lent out      coral    a reminder notification and the item status
  7 Widget        teal     a home screen with the Stashly widget (new)
  8 Theme         paper    light and dark side by side, 7 languages

App screens come from the screenshot test on an iPhone simulator:
  flutter drive --driver=test_driver/integration_test.dart \\
    --target=integration_test/store_screenshots_test.dart -d DEVICE_ID
Then from the project root:  python3 tool/generate_phone_screenshots.py
Output: store/google_play/screenshots/ (8 x 1080x1920).
"""

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
ICON = ROOT / "assets" / "icon" / "stashly_icon.png"
SCREENS = ROOT / "build" / "store_screens"
OUT = ROOT / "store" / "google_play" / "screenshots"

W, H = 1080, 1920

# AppColors (dark and light) plus the amber of the icon.
NIGHT = (11, 17, 19)
SURFACE = (23, 33, 37)
RAISED = (33, 46, 51)
PAPER = (240, 246, 247)
SOFT = (151, 168, 173)
TEAL = (94, 211, 219)
AMBER = (242, 184, 91)
VIOLET = (180, 167, 255)
GREEN = (114, 212, 155)
CORAL = (255, 142, 126)
LIGHT_BG = (243, 246, 246)
INK = (14, 26, 28)
INK_SOFT = (85, 103, 108)
DEEP = (8, 118, 128)

# Pieces of the captures (1206 x 2622) lifted out as cards.
CROPS = {
    "home_stats": ("home", (54, 1092, 1152, 1406)),
    "move_head": ("move", (40, 366, 1166, 668)),
    "move_done": ("move", (44, 712, 1162, 910)),
    "move_open": ("move", (44, 1576, 1162, 1774)),
    "searchbar": ("search", (56, 386, 1146, 554)),
    "chips": ("search", (56, 562, 1206, 722)),
    "headlamp": ("place", (44, 796, 1162, 1170)),
    "status": ("item", (48, 700, 1158, 1160)),
    "reminder": ("item", (48, 1684, 1158, 2130)),
    "qr": ("label", (150, 1604, 1056, 2042)),
}


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"PlusJakartaSans-{weight}.ttf"), round(size))


def screen(name):
    return Image.open(SCREENS / f"{name}.png").convert("RGB")


def rounded(img, radius):
    img = img.convert("RGBA")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, img.width - 1, img.height - 1), radius=radius, fill=255)
    img.putalpha(ImageChops.multiply(img.getchannel("A"), mask))
    return img


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


# ---------------------------------------------------------------- pieces


def phone(shot, width, rim=TEAL):
    """A phone at 2x around [shot]: dark body, thin coloured rim, island."""
    if isinstance(shot, str):
        shot = screen(shot)
    sw = width * 2
    sh = round(sw * shot.height / shot.width)
    bezel, radius = 28, 150
    body = Image.new("RGBA", (sw + 2 * bezel, sh + 2 * bezel), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle((0, 0, body.width - 1, body.height - 1), radius=radius,
                        fill=(20, 28, 31, 255))
    d.rounded_rectangle((1, 1, body.width - 2, body.height - 2), radius=radius,
                        outline=rim + (130,), width=6)
    face = rounded(shot.resize((sw, sh), Image.LANCZOS), radius - bezel)
    body.alpha_composite(face, (bezel, bezel))
    iw, ih = 272, 76
    ix, iy = (body.width - iw) // 2, bezel + 40
    d.rounded_rectangle((ix, iy, ix + iw, iy + ih), radius=ih // 2, fill=(0, 0, 0, 255))
    return body


def card(key, width, edge=TEAL):
    """A piece of the app lifted out as a floating card, at 2x."""
    name, box = CROPS[key]
    piece = screen(name).crop(box)
    w = width * 2
    h = round(w * piece.height / piece.width)
    out = rounded(piece.resize((w, h), Image.LANCZOS), 64)
    ImageDraw.Draw(out).rounded_rectangle(
        (1, 1, w - 2, h - 2), radius=64, outline=edge + (140,), width=4)
    return out


def place(canvas, img2x, cx, cy, angle=0, glow=None, shadow=0.75):
    """Rotates a 2x image, halves it and centres it on (cx, cy)."""
    rotated = img2x.rotate(angle, resample=Image.BICUBIC, expand=True)
    img = rotated.resize((rotated.width // 2, rotated.height // 2), Image.LANCZOS)
    x, y = round(cx - img.width / 2), round(cy - img.height / 2)
    alpha = img.getchannel("A")
    pad = 140
    if glow:
        halo = Image.new("RGBA", img.size, glow + (0,))
        halo.putalpha(alpha.point(lambda a: a * 0.5))
        big = Image.new("RGBA", (img.width + 2 * pad, img.height + 2 * pad), (0, 0, 0, 0))
        big.alpha_composite(halo, (pad, pad))
        canvas.alpha_composite(big.filter(ImageFilter.GaussianBlur(70)), (x - pad, y - pad))
    dark = Image.new("RGBA", (img.width + 2 * pad, img.height + 2 * pad), (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sh.putalpha(alpha.point(lambda a: a * shadow))
    dark.alpha_composite(sh, (pad, pad + 40))
    canvas.alpha_composite(dark.filter(ImageFilter.GaussianBlur(45)), (x - pad, y - pad))
    canvas.alpha_composite(img, (x, y))


def glow(canvas, x, y, r, colour, alpha=70):
    layer = Image.new("RGBA", (2 * r, 2 * r), (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse((r * 0.3, r * 0.3, r * 1.7, r * 1.7),
                                  fill=colour + (alpha,))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(r * 0.35)),
                           (round(x - r), round(y - r)))


def backdrop(accent, top=NIGHT, bottom=None, light=False):
    """A vertical gradient tinted with the accent, plus a few soft lights."""
    bottom = bottom or mix(top, accent, 0.10)
    bg = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(bg)
    for y in range(H):
        d.line((0, y, W, y), fill=mix(top, bottom, y / (H - 1)))
    canvas = bg.convert("RGBA")
    if not light:
        # Fine dot grid, faintly in the accent colour.
        dots = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        dd = ImageDraw.Draw(dots)
        for gy in range(30, H, 54):
            for gx in range(30, W, 54):
                dd.ellipse((gx - 1.6, gy - 1.6, gx + 1.6, gy + 1.6), fill=accent + (26,))
        canvas.alpha_composite(dots)
    return canvas


def logo(canvas, y=78, dark_text=False):
    size = 52
    icon = Image.open(ICON).convert("RGBA").resize((size * 2, size * 2), Image.LANCZOS)
    icon = rounded(icon, round(size * 2 * 0.225)).resize((size, size), Image.LANCZOS)
    f = font("ExtraBold", 36)
    d = ImageDraw.Draw(canvas)
    tw = d.textlength("Stashly", font=f)
    x = round(W / 2 - (size + 14 + tw) / 2)
    canvas.alpha_composite(icon, (x, y))
    d.text((x + size + 14, y + size / 2), "Stashly", font=f,
           fill=INK if dark_text else PAPER, anchor="lm")


def wrap(draw, text, fnt, max_width):
    lines, line = [], ""
    for word in text.split():
        candidate = f"{line} {word}".strip()
        if draw.textlength(candidate, font=fnt) <= max_width:
            line = candidate
        else:
            lines.append(line)
            line = word
    lines.append(line)
    return lines


def badge(canvas, cx, y, text, accent, new=False, light=False):
    d = ImageDraw.Draw(canvas)
    bf = font("Bold", 24)
    label = text.upper()
    lw = d.textlength(label, font=bf)
    tag_w = d.textlength("NEW", font=bf) + 32 if new else 0
    bw = lw + 64 + (tag_w + 12 if new else 0)
    bx = cx - bw / 2
    pill = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(pill)
    pd.rounded_rectangle((bx, y, bx + bw, y + 52), radius=26,
                         fill=accent + (40 if not light else 34,),
                         outline=accent + (190,), width=2)
    canvas.alpha_composite(pill)
    x = bx + 26
    if new:
        d.rounded_rectangle((x - 12, y + 9, x - 12 + tag_w, y + 43), radius=17, fill=accent)
        d.text((x - 12 + tag_w / 2, y + 27), "NEW", font=bf,
               fill=(10, 16, 18) if not light else (255, 255, 255), anchor="mm")
        x += tag_w + 2
    else:
        d.ellipse((x, y + 21, x + 10, y + 31), fill=accent)
        x += 22
    d.text((x, y + 27), label, font=bf, fill=accent, anchor="lm")


def headline(canvas, top, tag, lines, sub, accent, new=False, light=False):
    """Badge, two-line heading (second line in the accent) and a subline.
    Returns the y below the block."""
    d = ImageDraw.Draw(canvas)
    badge(canvas, W / 2, top, tag, accent, new=new, light=light)
    hf = font("ExtraBold", 86)
    y = top + 96
    for i, line in enumerate(lines):
        colour = (INK if light else PAPER) if i == 0 else accent
        d.text((W / 2, y), line, font=hf, fill=colour, anchor="mt")
        y += 102
    sf = font("SemiBold", 36)
    y += 18
    for line in wrap(d, sub, sf, 880):
        d.text((W / 2, y), line, font=sf, fill=INK_SOFT if light else SOFT, anchor="mt")
        y += 50
    return y


def pill(canvas, x, y, text, accent, icon=None, size=34):
    """A chip like the app's: dark fill, accent outline. Returns its width."""
    d = ImageDraw.Draw(canvas)
    f = font("Bold", size)
    tw = d.textlength(text, font=f)
    h = size * 2.1
    w = tw + size * 1.4 + (h * 0.7 if icon else 0)
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle((x, y, x + w, y + h), radius=h / 2,
                                            fill=SURFACE + (245,),
                                            outline=accent + (200,), width=3)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((x, y + 16, x + w, y + h + 16),
                                             radius=h / 2, fill=(0, 0, 0, 150))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))
    canvas.alpha_composite(layer)
    tx = x + size * 0.7
    if icon:
        cy = y + h / 2
        r = h * 0.22
        d.ellipse((tx, cy - r, tx + 2 * r, cy + r), fill=accent)
        tx += h * 0.7
    d.text((tx, y + h / 2), text, font=f, fill=PAPER, anchor="lm")
    return w


# ---------------------------------------------------------------- scenes


def s1_home():
    c = backdrop(TEAL, bottom=(6, 40, 44))
    glow(c, 540, 1350, 620, TEAL, 60)
    logo(c)
    headline(c, 176, "No account needed", ["Remember where", "everything is"],
             "Map your home room by room and never search again.", TEAL)
    place(c, phone("home", 600), 540, 1440, 0, glow=TEAL)
    place(c, card("home_stats", 660), 640, 1380, 4)
    return c


def s2_moving():
    c = backdrop(AMBER, top=(16, 14, 10), bottom=(46, 32, 12))
    glow(c, 760, 1300, 560, AMBER, 55)
    logo(c)
    headline(c, 176, "Moving mode", ["Moving house?", "Number every box"],
             "Print all the labels at once and tick boxes off as you unpack.",
             AMBER, new=True)
    place(c, phone("move", 560, rim=AMBER), 740, 1490, -6, glow=AMBER)
    place(c, card("move_head", 620, edge=AMBER), 380, 960, 3)
    place(c, card("move_done", 560, edge=GREEN), 330, 1290, -3)
    place(c, card("move_open", 560, edge=AMBER), 360, 1560, 2)
    return c


def s3_search():
    c = backdrop(VIOLET, top=(14, 13, 22), bottom=(34, 28, 58))
    glow(c, 540, 820, 520, VIOLET, 55)
    logo(c)
    headline(c, 176, "Text · tags · voice", ["Find it", "in seconds"],
             "Search by name or tag, or simply ask out loud.", VIOLET)
    place(c, phone("search", 600, rim=VIOLET), 560, 1540, 4, glow=VIOLET)
    place(c, card("searchbar", 960, edge=VIOLET), 540, 760, -2, glow=VIOLET)
    place(c, card("chips", 640, edge=VIOLET), 760, 930, 3)
    return c


def s4_boxes():
    c = backdrop(GREEN, top=(9, 18, 15), bottom=(14, 46, 32))
    glow(c, 700, 1400, 560, GREEN, 50)
    logo(c)
    headline(c, 176, "Rooms · shelves · boxes", ["See inside", "every box"],
             "Know what's in it without opening it.", GREEN)
    # The path down to the box, as stepping chips.
    d = ImageDraw.Draw(c)
    step = 120
    steps = [("Garage", 90, 580), ("Metal shelf", 270, 580 + step),
             ("Camping box", 450, 580 + 2 * step)]
    for i, (text, x, y) in enumerate(steps):
        pill(c, x, y, text, GREEN, icon=True)
        if i < len(steps) - 1:
            # A small elbow arrow down to the next step.
            ax, ey = x + 48, y + step + 36
            d.line((ax, y + 80, ax, ey, ax + 108, ey), fill=GREEN + (220,), width=5)
            d.polygon([(ax + 108, ey - 12), (ax + 128, ey), (ax + 108, ey + 12)],
                      fill=GREEN)
    place(c, phone("place", 560, rim=GREEN), 720, 1660, -5, glow=GREEN)
    place(c, card("headlamp", 600, edge=GREEN), 360, 1300, 4)
    return c


def cardboard(c, box):
    """A taped cardboard box seen slightly from above."""
    x0, y0, x1, y1 = box
    depth = 120
    front = (196, 148, 96)
    top = (220, 176, 124)
    side = (160, 116, 70)
    layer = Image.new("RGBA", c.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.polygon([(x0, y0), (x0 + depth, y0 - depth * 0.6), (x1 + depth, y0 - depth * 0.6),
               (x1, y0)], fill=top)
    d.polygon([(x1, y0), (x1 + depth, y0 - depth * 0.6), (x1 + depth, y1 - depth * 0.6),
               (x1, y1)], fill=side)
    d.rectangle((x0, y0, x1, y1), fill=front)
    # Tape across the lid and down the front.
    mid = (x0 + x1) / 2
    d.polygon([(mid - 44, y0), (mid - 44 + depth, y0 - depth * 0.6),
               (mid + 44 + depth, y0 - depth * 0.6), (mid + 44, y0)], fill=(232, 205, 160))
    d.rectangle((mid - 44, y0, mid + 44, y0 + 150), fill=(226, 196, 148))
    # Flap seam and a little shading.
    d.line((x0, y0 + 2, x1, y0 + 2), fill=(150, 108, 64), width=4)
    shade = Image.new("RGBA", c.size, (0, 0, 0, 0))
    ImageDraw.Draw(shade).rectangle((x0, y1 - 160, x1, y1), fill=(90, 60, 30, 60))
    layer.alpha_composite(shade.filter(ImageFilter.GaussianBlur(40)))
    mask = Image.new("L", c.size, 0)
    ImageDraw.Draw(mask).polygon(
        [(x0, y0 - 1), (x0 + depth, y0 - depth * 0.6), (x1 + depth, y0 - depth * 0.6),
         (x1 + depth, y1 - depth * 0.6), (x1, y1), (x0, y1)], fill=255)
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    shadow = Image.new("RGBA", c.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse((x0 - 60, y1 - 40, x1 + depth + 80, y1 + 70),
                                   fill=(20, 40, 44, 110))
    c.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(30)))
    c.alpha_composite(layer)


def scan_corners(c, box, colour, length=70, width=10):
    x0, y0, x1, y1 = box
    d = ImageDraw.Draw(c)
    for cx, cy, sx, sy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1)):
        d.line((cx, cy + sy * length, cx, cy, cx + sx * length, cy), fill=colour,
               width=width, joint="curve")


def s5_labels():
    c = backdrop(DEEP, top=LIGHT_BG, bottom=(214, 232, 233), light=True)
    glow(c, 540, 1300, 600, (120, 210, 215), 70)
    logo(c, dark_text=True)
    headline(c, 176, "Print & scan", ["QR labels", "for every box"],
             "Stick one on, scan it, and see what's inside.", DEEP, light=True)
    cardboard(c, (90, 880, 820, 1600))
    qr = card("qr", 600, edge=(255, 255, 255))
    place(c, qr, 440, 1200, -2, shadow=0.35)
    scan_corners(c, (100, 1010, 780, 1390), DEEP)
    place(c, phone("place", 330), 920, 1700, 10)
    return c


def notification(width, accent):
    """A phone notification for the drill reminder, at 2x."""
    s = 2
    w, h = width * s, 220 * s
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=48 * s, fill=(36, 48, 53, 250),
                        outline=accent + (150,), width=2 * s)
    icon = Image.open(ICON).convert("RGBA").resize((76 * s, 76 * s), Image.LANCZOS)
    img.alpha_composite(rounded(icon, 18 * s), (34 * s, 34 * s))
    tx = 132 * s
    d.text((tx, 38 * s), "STASHLY · REMINDER", font=font("Bold", 22 * s), fill=SOFT)
    d.text((w - 34 * s, 38 * s), "now", font=font("SemiBold", 22 * s), fill=SOFT, anchor="ra")
    d.text((tx, 76 * s), "Get the drill back from Marko", font=font("Bold", 32 * s), fill=PAPER)
    d.text((tx, 124 * s), "Cordless drill · lent to Marko", font=font("SemiBold", 26 * s),
           fill=SOFT)
    d.rounded_rectangle((tx, 166 * s, tx + 6 * s, 196 * s), radius=3 * s, fill=accent)
    d.text((tx + 20 * s, 181 * s), "Due back today", font=font("Bold", 24 * s),
           fill=accent, anchor="lm")
    return img


def s6_lent():
    c = backdrop(CORAL, top=(20, 13, 13), bottom=(58, 28, 26))
    glow(c, 560, 1350, 560, CORAL, 50)
    logo(c)
    headline(c, 176, "Lent · missing · reminders", ["Lent it out?", "Get it back"],
             "See who has it and get a reminder when it's due.", CORAL)
    place(c, phone("item", 580, rim=CORAL), 600, 1560, 4, glow=CORAL)
    place(c, notification(960, CORAL), 540, 760, -2, glow=CORAL)
    place(c, card("status", 560, edge=CORAL), 320, 1120, -4)
    place(c, card("reminder", 600, edge=CORAL), 760, 1420, 3)
    return c


def widget(width):
    """The Android home-screen widget, drawn from stashly_widget.xml, at
    [width] pixels (1 dp = width / 360)."""
    dp = width / 360
    h = round(14 * dp * 2 + 40 * dp + 12 * dp + 44 * dp)
    img = Image.new("RGBA", (round(width), h), (0, 0, 0, 0))
    grad = Image.new("RGBA", img.size)
    gd = ImageDraw.Draw(grad)
    for y in range(h):
        gd.line((0, y, img.width, y), fill=mix((14, 138, 148), (7, 95, 104), y / h) + (255,))
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.width - 1, h - 1), radius=24 * dp,
                                           fill=255)
    img.paste(grad, (0, 0), mask)
    d = ImageDraw.Draw(img)
    p = 14 * dp
    icon = Image.open(ICON).convert("RGBA").resize((round(26 * dp),) * 2, Image.LANCZOS)
    img.alpha_composite(rounded(icon, round(6 * dp)), (round(p), round(p + 7 * dp)))
    d.text((p + 34 * dp, p + 20 * dp), "Stashly", font=font("Bold", 16 * dp),
           fill=(255, 255, 255), anchor="lm")
    bf = font("Bold", 14 * dp)
    bw = 12 * dp + 18 * dp + 4 * dp + d.textlength("Stash", font=bf) + 14 * dp
    bx = img.width - p - bw
    d.rounded_rectangle((bx, p, bx + bw, p + 40 * dp), radius=20 * dp, fill=(255, 255, 255))
    px, py = bx + 12 * dp + 9 * dp, p + 20 * dp
    for dx, dy in ((7, 0), (0, 7)):
        d.line((px - dx * dp, py - dy * dp, px + dx * dp, py + dy * dp), fill=DEEP,
               width=round(2.2 * dp))
    d.text((bx + 34 * dp, py), "Stash", font=bf, fill=DEEP, anchor="lm")
    sy = p + 40 * dp + 12 * dp
    bar = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(bar).rounded_rectangle((p, sy, img.width - p, sy + 44 * dp),
                                          radius=22 * dp, fill=(255, 255, 255, 56))
    img.alpha_composite(bar)
    cx, cy, r = p + 14 * dp + 8 * dp, sy + 22 * dp, 6 * dp
    d.ellipse((cx - r, cy - r - 1 * dp, cx + r, cy + r - 1 * dp), outline=(255, 255, 255),
              width=round(2 * dp))
    d.line((cx + 4.5 * dp, cy + 3.5 * dp, cx + 9 * dp, cy + 8 * dp), fill=(255, 255, 255),
           width=round(2.2 * dp))
    d.text((p + 42 * dp, cy), "Find keys, cables, passport…", font=font("SemiBold", 14 * dp),
           fill=(255, 255, 255, 217), anchor="lm")
    return img


def home_screen():
    """A phone home screen (capture size) with the widget on it."""
    sw, sh = 1206, 2622
    img = Image.new("RGBA", (sw, sh))
    d = ImageDraw.Draw(img)
    for y in range(sh):
        d.line((0, y, sw, y), fill=mix((18, 52, 60), (10, 16, 30), y / sh) + (255,))
    blobs = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blobs)
    bd.ellipse((-300, 1300, 700, 2300), fill=(40, 150, 160, 120))
    bd.ellipse((600, 300, 1500, 1200), fill=(90, 80, 170, 90))
    img.alpha_composite(blobs.filter(ImageFilter.GaussianBlur(160)))
    d = ImageDraw.Draw(img)
    d.text((80, 66), "9:41", font=font("Bold", 46), fill=(255, 255, 255))
    d.text((sw / 2, 330), "9:41", font=font("ExtraBold", 230), fill=(255, 255, 255),
           anchor="mt")
    d.text((sw / 2, 600), "Sunday, 22 November", font=font("SemiBold", 54),
           fill=(255, 255, 255, 220), anchor="mt")
    wid = widget(sw - 120)
    img.alpha_composite(wid, (60, 820))
    # Generic app icons, no real brands.
    colours = [(242, 184, 91), (114, 212, 155), (180, 167, 255), (255, 142, 126),
               (94, 211, 219), (120, 160, 230), (230, 120, 170), (200, 200, 210)]
    size, gap = 190, (sw - 4 * 190) / 5
    for i, col in enumerate(colours):
        x = gap + (i % 4) * (size + gap)
        y = 1420 + (i // 4) * 300
        d.rounded_rectangle((x, y, x + size, y + size), radius=56, fill=col + (230,))
        d.rounded_rectangle((x + 40, y + size + 30, x + size - 40, y + size + 50),
                            radius=10, fill=(255, 255, 255, 90))
    dock = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    ImageDraw.Draw(dock).rounded_rectangle((50, 2260, sw - 50, 2520), radius=90,
                                           fill=(255, 255, 255, 40))
    img.alpha_composite(dock)
    for i in range(4):
        x = gap + i * (size + gap)
        d.ellipse((x + 10, 2295, x + size - 10, 2295 + size - 20),
                  fill=(255, 255, 255, 150))
    return img.convert("RGB")


def s7_widget():
    c = backdrop(TEAL, top=(8, 18, 24), bottom=(10, 50, 60))
    glow(c, 540, 1180, 600, TEAL, 60)
    logo(c)
    headline(c, 176, "Home-screen widget", ["Search or stash", "in one tap"],
             "Add the Stashly widget and skip opening the app.", TEAL, new=True)
    place(c, phone(home_screen(), 600), 540, 1560, 0, glow=TEAL)
    big = widget(940 * 2)
    place(c, big, 540, 1035, -3, glow=TEAL)
    return c


def s8_theme():
    c = backdrop(PAPER, top=(13, 20, 22), bottom=(30, 42, 46))
    # Left half lit like the light theme.
    light = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(light).polygon([(0, 980), (W, 760), (0, 2400)], fill=(232, 240, 241, 255))
    c.alpha_composite(light)
    glow(c, 760, 1300, 520, TEAL, 50)
    logo(c)
    below = headline(c, 176, "Private · no ads · offline", ["Light or dark,", "made for you"],
                     "Everything stays on your phone, in 7 languages.", TEAL)
    place(c, phone("home_light", 500, rim=(160, 190, 195)), 330, 1440, -7)
    place(c, phone("home", 520), 760, 1500, 6, glow=TEAL)
    codes = ("EN", "DE", "FR", "HR", "JA", "RU", "ZH")
    probe = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    widths = [probe.textlength(code, font=font("Bold", 28)) + 28 * 1.4 for code in codes]
    x = (W - sum(widths) - 14 * (len(codes) - 1)) / 2
    for code in codes:
        x += pill(c, x, below + 24, code, TEAL, size=28) + 14
    return c


SCENES = [
    ("01_home", s1_home),
    ("02_moving", s2_moving),
    ("03_search", s3_search),
    ("04_boxes", s4_boxes),
    ("05_labels", s5_labels),
    ("06_lent", s6_lent),
    ("07_widget", s7_widget),
    ("08_theme", s8_theme),
]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.png"):
        old.unlink()
    for name, scene in SCENES:
        scene().convert("RGB").save(OUT / f"{name}.png", optimize=True)
        print(name)


if __name__ == "__main__":
    main()
