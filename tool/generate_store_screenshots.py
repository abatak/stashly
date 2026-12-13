"""Designs the Google Play tablet screenshots for Stashly.

(Phone screenshots: tool/generate_phone_screenshots.py.)

Six 9:16 images drawn as one dark panorama in the app's colours: a
glowing teal horizon runs through all of them, devices are tilted, and
cards lifted out of the app float over them, some crossing into the next
image. Headings alternate between top and bottom.

- Phone: 1080 x 1920, from build/store_screens/
- Tablet: drawn at 2160 x 3840 and saved as 1440 x 2560 (10-inch) and
  1080 x 1920 (7-inch), from build/store_screens_tablet/

App screens come from the screenshot test, on an iPhone and an iPad:
  flutter drive --driver=test_driver/integration_test.dart \\
    --target=integration_test/store_screenshots_test.dart -d DEVICE_ID
  (for the iPad add STORE_SCREENS_DIR=build/store_screens_tablet in front)
Then run from the project root:  python3 tool/generate_store_screenshots.py
Output: store/google_play/screenshots/ and store/google_play/tablet_*/.
"""

import random
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
ICON = ROOT / "assets" / "icon" / "stashly_icon.png"
STORE = ROOT / "store" / "google_play"

# Layout units: one image is 1080 x 1920; K scales them to real pixels.
W, H = 1080, 1920
COUNT = 6

# AppColors.dark, plus the amber of the icon.
NIGHT = (8, 15, 17)
NIGHT_2 = (13, 20, 22)
DEEP_TEAL = (6, 44, 49)
TEAL = (94, 211, 219)
PAPER = (240, 246, 247)
SOFT = (151, 168, 173)
AMBER = (246, 194, 107)


@dataclass
class Device:
    screens: Path
    # Pieces of the captures lifted out as cards, in capture pixels.
    crops: dict
    tablet: bool


PHONE = Device(
    screens=ROOT / "build" / "store_screens",
    crops={
        "stats": ("home", (48, 1088, 1158, 1405)),
        "headlamp": ("place", (44, 796, 1158, 1170)),
        "status": ("item", (48, 696, 1158, 1160)),
        "reminder": ("item", (48, 1680, 1158, 2126)),
        "searchbar": ("search", (56, 386, 1146, 554)),
        "chips": ("search", (56, 562, 1206, 722)),
        "qr": ("label", (150, 1606, 1052, 2040)),
    },
    tablet=False,
)

TABLET = Device(
    screens=ROOT / "build" / "store_screens_tablet",
    # Narrower than the full tablet width, so the cards' text stays large.
    crops={
        "stats": ("home", (30, 660, 840, 870)),
        "headlamp": ("place", (30, 462, 760, 712)),
        "status": ("item", (30, 648, 640, 958)),
        "reminder": ("item", (30, 1298, 760, 1570)),
        "searchbar": ("search", (30, 196, 1100, 312)),
        "chips": ("search", (30, 326, 840, 422)),
        "qr": ("label", (534, 1776, 1134, 2064)),
    },
    tablet=True,
)

K = 1  # pixels per layout unit, set by render()
DEV = PHONE


def k(value):
    return round(value * K)


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"PlusJakartaSans-{weight}.ttf"), k(size))


def screen(name):
    return Image.open(DEV.screens / f"{name}.png").convert("RGB")


def rounded(img, radius):
    img = img.convert("RGBA")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, img.width - 1, img.height - 1), radius=radius, fill=255
    )
    img.putalpha(ImageChops.multiply(img.getchannel("A"), mask))
    return img


def device(name, screen_w):
    """A phone or tablet at 2x: dark body, thin teal rim light, the app."""
    ss = 2 * K
    shot = screen(name)
    sw = screen_w * ss
    sh = round(sw * shot.height / shot.width)
    bezel = (22 if DEV.tablet else 14) * ss
    radius = (52 if DEV.tablet else 76) * ss
    body = Image.new("RGBA", (sw + 2 * bezel, sh + 2 * bezel), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle((0, 0, body.width - 1, body.height - 1), radius=radius,
                        fill=(20, 28, 31, 255))
    d.rounded_rectangle((1, 1, body.width - 2, body.height - 2), radius=radius,
                        outline=(120, 200, 206, 120), width=3 * ss)
    face = rounded(shot.resize((sw, sh), Image.LANCZOS), radius - bezel)
    body.alpha_composite(face, (bezel, bezel))
    if DEV.tablet:
        # Front camera in the bezel.
        r = 5 * ss
        cx, cy = body.width // 2, bezel // 2
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(6, 10, 12, 255))
    else:
        iw, ih = 136 * ss, 38 * ss
        ix, iy = (body.width - iw) // 2, bezel + 20 * ss
        d.rounded_rectangle((ix, iy, ix + iw, iy + ih), radius=ih // 2,
                            fill=(0, 0, 0, 255))
    return body


def card(key, width):
    """A piece of the app lifted out as a floating card, at 2x."""
    name, box = DEV.crops[key]
    piece = screen(name).crop(box)
    ss = 2 * K
    w = width * ss
    h = round(w * piece.height / piece.width)
    piece = piece.resize((w, h), Image.LANCZOS)
    out = rounded(piece, 34 * ss)
    edge = Image.new("RGBA", out.size, (0, 0, 0, 0))
    ImageDraw.Draw(edge).rounded_rectangle(
        (1, 1, w - 2, h - 2), radius=34 * ss, outline=TEAL + (110,), width=2 * ss
    )
    out.alpha_composite(edge)
    return out


def place(canvas, img2x, cx, cy, angle, glow=False):
    """Rotates a 2x image, halves it and centres it on (cx, cy) in units."""
    rotated = img2x.rotate(angle, resample=Image.BICUBIC, expand=True)
    img = rotated.resize((rotated.width // 2, rotated.height // 2), Image.LANCZOS)
    x, y = k(cx) - img.width // 2, k(cy) - img.height // 2
    alpha = img.getchannel("A")
    pad = k(120)
    if glow:
        halo = Image.new("RGBA", img.size, TEAL + (0,))
        halo.putalpha(alpha.point(lambda a: a * 0.55))
        big = Image.new("RGBA", (img.width + 2 * pad, img.height + 2 * pad), (0, 0, 0, 0))
        big.alpha_composite(halo, (pad, pad))
        canvas.alpha_composite(big.filter(ImageFilter.GaussianBlur(k(70))),
                               (x - pad, y - pad))
    dark = Image.new("RGBA", (img.width + 2 * pad, img.height + 2 * pad), (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sh.putalpha(alpha.point(lambda a: a * 0.75))
    dark.alpha_composite(sh, (pad, pad + k(40)))
    canvas.alpha_composite(dark.filter(ImageFilter.GaussianBlur(k(45))),
                           (x - pad, y - pad))
    canvas.alpha_composite(img, (x, y))


def background():
    pw, ph = k(W * COUNT), k(H)
    bg = Image.new("RGB", (pw, ph))
    d = ImageDraw.Draw(bg)
    for y in range(ph):
        t = y / (ph - 1)
        d.line((0, y, pw, y), fill=tuple(
            round(a + (b - a) * t) for a, b in zip(NIGHT, NIGHT_2)))
    canvas = bg.convert("RGBA")

    rng = random.Random(7)
    stars = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stars)
    for _ in range(420):
        x, y = rng.uniform(0, pw), rng.uniform(0, ph * 0.75)
        r = rng.choice((1, 1, 1, 1.5, 2)) * K
        sd.ellipse((x - r, y - r, x + r, y + r),
                   fill=(220, 240, 242, rng.randint(40, 130)))
    canvas.alpha_composite(stars)

    # The horizon: one huge glowing planet edge across all six images.
    cx, cy, rx, ry = k(W * COUNT / 2), k(3550), k(4300), k(2050)
    box = (cx - rx, cy - ry, cx + rx, cy + ry)
    planet = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ImageDraw.Draw(planet).ellipse(box, fill=DEEP_TEAL + (255,))
    rim = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ImageDraw.Draw(rim).ellipse(box, outline=TEAL + (255,), width=k(6))
    haze = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ImageDraw.Draw(haze).ellipse(box, outline=TEAL + (150,), width=k(90))
    canvas.alpha_composite(haze.filter(ImageFilter.GaussianBlur(k(90))))
    canvas.alpha_composite(planet)
    canvas.alpha_composite(rim.filter(ImageFilter.GaussianBlur(k(4))))
    canvas.alpha_composite(rim.filter(ImageFilter.GaussianBlur(k(1))))
    return canvas


def glow_spot(canvas, x, y, r, alpha=60):
    rr = k(r)
    layer = Image.new("RGBA", (2 * rr, 2 * rr), (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse((rr * 0.25, rr * 0.25, rr * 1.75, rr * 1.75),
                                  fill=TEAL + (alpha,))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(rr * 0.35)),
                           (k(x) - rr, k(y) - rr))


def logo(canvas, cx, y):
    size = k(56)
    icon = Image.open(ICON).convert("RGBA").resize((size * 2, size * 2), Image.LANCZOS)
    icon = rounded(icon, round(size * 2 * 0.225)).resize((size, size), Image.LANCZOS)
    f = font("ExtraBold", 40)
    d = ImageDraw.Draw(canvas)
    tw = d.textlength("Stashly", font=f)
    x = round(k(cx) - (size + k(16) + tw) / 2)
    canvas.alpha_composite(icon, (x, k(y)))
    d.text((x + size + k(16), k(y) + size / 2), "Stashly", font=f, fill=PAPER,
           anchor="lm")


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


def text_block(canvas, cx, top, badge, heading, sub):
    d = ImageDraw.Draw(canvas)
    bf = font("Bold", 24)
    label = badge.upper()
    bw = d.textlength(label, font=bf) + k(70)
    bx, by = k(cx) - bw / 2, k(top)
    pill = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(pill).rounded_rectangle(
        (bx, by, bx + bw, by + k(52)), radius=k(26),
        fill=TEAL + (30,), outline=TEAL + (170,), width=k(2))
    canvas.alpha_composite(pill)
    d.ellipse((bx + k(24), by + k(21), bx + k(34), by + k(31)), fill=AMBER)
    d.text((bx + k(46), by + k(27)), label, font=bf, fill=TEAL, anchor="lm")

    hf = font("ExtraBold", 84)
    y = top + 92
    for line in heading.split("\n"):
        d.text((k(cx), k(y)), line, font=hf, fill=PAPER, anchor="mt")
        y += 100
    sf = font("SemiBold", 38)
    y += 20
    for line in wrap(d, sub, sf, k(860)):
        d.text((k(cx), k(y)), line, font=sf, fill=SOFT, anchor="mt")
        y += 52


def text_height(heading, sub):
    d = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    lines = len(wrap(d, sub, font("SemiBold", 38), k(860)))
    return 92 + len(heading.split("\n")) * 100 + 20 + lines * 52


PANELS = [
    ("No account needed", "Remember where\neverything is",
     "Map your home room by room and never search again.", "top"),
    ("Rooms · shelves · boxes", "See inside\nevery box",
     "Know what's in it without opening it.", "bottom"),
    ("Lent · missing · reminders", "Lent it out?\nGet it back",
     "Status, reminders and history for every item.", "top"),
    ("Text · tags · voice", "Find it\nin seconds",
     "Search by name, tag or simply ask out loud.", "bottom"),
    ("Print & scan", "QR labels\nfor every box",
     "Stick it on, scan it, see what's inside.", "top"),
    ("7 languages · light & dark", "Made to feel\nat home",
     "A calm design in light or dark, private and ad-free.", "bottom"),
]


def scenes_phone(canvas):
    place(canvas, device("home", 600), 520, 1330, 9, glow=True)
    place(canvas, card("stats", 700), 1 * W - 10, 1180, -5)
    place(canvas, device("place", 580), 1 * W + 600, 840, -8, glow=True)
    place(canvas, card("headlamp", 640), 1 * W + 400, 1080, 4)
    place(canvas, device("item", 580), 2 * W + 600, 1340, -4, glow=True)
    place(canvas, card("status", 600), 2 * W + 290, 1050, 5)
    place(canvas, card("reminder", 640), 2 * W + 800, 1560, -4)
    place(canvas, device("search", 580), 3 * W + 500, 860, 7, glow=True)
    place(canvas, card("searchbar", 820), 3 * W + 560, 470, -3)
    place(canvas, card("chips", 720), 4 * W - 40, 880, 6)
    place(canvas, device("label", 580), 4 * W + 640, 1360, 6, glow=True)
    place(canvas, card("qr", 760), 4 * W + 450, 1330, -6)
    place(canvas, device("home_light", 470), 5 * W + 370, 730, -10)
    place(canvas, device("home", 490), 5 * W + 720, 790, 8, glow=True)


def scenes_tablet(canvas):
    # Tablets are wider, so they sit a little lower and tilt less.
    place(canvas, device("home", 760), 560, 1290, 7, glow=True)
    place(canvas, card("stats", 760), 1 * W - 20, 1500, -5)
    place(canvas, device("place", 740), 1 * W + 560, 830, -6, glow=True)
    place(canvas, card("headlamp", 640), 1 * W + 420, 1150, 4)
    place(canvas, device("item", 740), 2 * W + 560, 1300, -4, glow=True)
    place(canvas, card("status", 520), 2 * W + 280, 1000, 5)
    place(canvas, card("reminder", 620), 2 * W + 720, 1560, -4)
    place(canvas, device("search", 740), 3 * W + 520, 860, 6, glow=True)
    place(canvas, card("searchbar", 860), 3 * W + 540, 440, -3)
    place(canvas, card("chips", 600), 4 * W - 30, 1180, 6)
    place(canvas, device("label", 740), 4 * W + 600, 1320, 5, glow=True)
    place(canvas, card("qr", 700), 4 * W + 470, 1380, -6)
    place(canvas, device("home_light", 600), 5 * W + 380, 720, -9)
    place(canvas, device("home", 620), 5 * W + 700, 790, 7, glow=True)


def render(dev, scale):
    global K, DEV
    K, DEV = scale, dev
    canvas = background()
    for i, (x, y, r) in enumerate([(540, 1250, 520), (540, 820, 520), (540, 1250, 520),
                                   (540, 820, 520), (560, 1250, 520), (540, 860, 560)]):
        glow_spot(canvas, i * W + x, y, r)
    (scenes_tablet if dev.tablet else scenes_phone)(canvas)
    for i, (badge, heading, sub, where) in enumerate(PANELS):
        cx = i * W + W / 2
        logo(canvas, cx, 92)
        if where == "top":
            text_block(canvas, cx, 196, badge, heading, sub)
        else:
            top = H - 120 - text_height(heading, sub)
            band = Image.new("RGBA", (k(W), k(H)), (0, 0, 0, 0))
            ImageDraw.Draw(band).rectangle((0, k(top - 140), k(W), k(H)),
                                           fill=NIGHT + (150,))
            canvas.alpha_composite(band.filter(ImageFilter.GaussianBlur(k(90))),
                                   (k(i * W), 0))
            text_block(canvas, cx, top, badge, heading, sub)
    return canvas.convert("RGB")


NAMES = ["home", "boxes", "lent", "search", "labels", "theme"]


def save_set(panorama, folder, size):
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.png"):
        old.unlink()
    pw = panorama.width // COUNT
    for i, name in enumerate(NAMES):
        image = panorama.crop((i * pw, 0, (i + 1) * pw, panorama.height))
        if image.size != size:
            image = image.resize(size, Image.LANCZOS)
        image.save(folder / f"{i + 1:02d}_{name}.png", optimize=True)


def main():
    # Phone screenshots are designed one by one in generate_phone_screenshots.py.
    if TABLET.screens.exists():
        tablet = render(TABLET, 2)
        save_set(tablet, STORE / "tablet_10_inch", (1440, 2560))
        save_set(tablet, STORE / "tablet_7_inch", (1080, 1920))
        tablet.resize((tablet.width // 8, tablet.height // 8), Image.LANCZOS).save(
            ROOT / "build" / "store_panorama_tablet_preview.png")
        print("Tablet: 6 x 1440x2560 (10-inch), 6 x 1080x1920 (7-inch)")


if __name__ == "__main__":
    main()
