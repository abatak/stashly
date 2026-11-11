"""Draws the Stashly launcher icon sources used by flutter_launcher_icons.

A chest of three drawers on a deep teal tile. The middle drawer is pulled
out in warm amber with a small sparkle: the one place you were looking for.

Run from the project root:  python3 tool/generate_app_icon.py
Then:                        dart run flutter_launcher_icons
"""

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 1024
SS = 4  # supersampling factor for smooth edges
OUT = Path(__file__).resolve().parent.parent / "assets" / "icon"

# Brand teal (AppColors.light.primary is 0E7483) and a warm accent.
BG_TOP = (24, 170, 186)
BG_BOTTOM = (6, 62, 74)
DRAWER = (240, 249, 250)
DRAWER_LIP = (176, 214, 220)
HANDLE = (14, 116, 131)
ACCENT = (255, 196, 92)
ACCENT_LIP = (214, 132, 30)
ACCENT_HANDLE = (110, 58, 6)


def canvas(color=(0, 0, 0, 0)):
    return Image.new("RGBA", (SIZE * SS, SIZE * SS), color)


def finish(img):
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def gradient_tile():
    """Diagonal teal gradient with a soft light from the top left."""
    w = SIZE * SS
    small = Image.new("RGB", (256, 256))
    px = small.load()
    for y in range(256):
        for x in range(256):
            t = min(1.0, max(0.0, (x * 0.35 + y * 0.65) / 255))
            px[x, y] = tuple(
                round(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM)
            )
    tile = small.resize((w, w), Image.BICUBIC).convert("RGBA")
    glow = canvas()
    ImageDraw.Draw(glow).ellipse(
        (-0.25 * w, -0.35 * w, 0.75 * w, 0.55 * w), fill=(255, 255, 255, 46)
    )
    glow = glow.filter(ImageFilter.GaussianBlur(w * 0.12))
    return Image.alpha_composite(tile, glow)


def sparkle(draw, cx, cy, r, fill):
    """Four-pointed star with concave sides."""
    pts = []
    for i in range(16):
        a = math.pi / 2 + i * math.pi / 8
        rad = r if i % 4 == 0 else (r * 0.2 if i % 2 == 0 else r * 0.3)
        if i % 4 == 2:
            rad = r * 0.16
        pts.append((cx + rad * math.cos(a), cy - rad * math.sin(a)))
    draw.polygon(pts, fill=fill)


def drawers(scale, mono=False):
    """The motif on a transparent layer, scaled around the centre."""
    s = SS * scale
    c = SIZE * SS / 2

    def box(x0, y0, x1, y1):
        return (c + x0 * s, c + y0 * s, c + x1 * s, c + y1 * s)

    w, h, gap, lip, r = 560, 158, 34, 22, 46
    total = 3 * h + 2 * gap + lip
    top = -total / 2
    pull = 92  # how far the middle drawer slides out
    left = -w / 2 - pull / 2
    rows = [
        (i, left + (pull if i == 1 else 0), top + i * (h + gap)) for i in range(3)
    ]

    # Frosted cabinet, like the app's glass cards. The open drawer sticks
    # out past its right edge.
    frame = canvas()
    if not mono:
        fd = ImageDraw.Draw(frame)
        body = box(left - 42, top - 42, left + w + 42, top + total + 42)
        fd.rounded_rectangle(body, radius=(r + 30) * s, fill=(255, 255, 255, 38))
        fd.rounded_rectangle(
            body,
            radius=(r + 30) * s,
            outline=(255, 255, 255, 96),
            width=round(6 * s),
        )

    # Soft drop shadows, deeper under the open drawer.
    shadow = canvas()
    if not mono:
        sd = ImageDraw.Draw(shadow)
        for i, x0, y0 in rows:
            sd.rounded_rectangle(
                box(x0 + 6, y0 + 30, x0 + w + 6, y0 + h + lip + 30),
                radius=r * s,
                fill=(0, 30, 38, 130 if i == 1 else 70),
            )
        shadow = shadow.filter(ImageFilter.GaussianBlur(24 * s))

    layer = canvas()
    d = ImageDraw.Draw(layer)
    for i, x0, y0 in rows:
        accent = i == 1
        face = ACCENT if accent else DRAWER
        under = ACCENT_LIP if accent else DRAWER_LIP
        knob = ACCENT_HANDLE if accent else HANDLE
        if mono:
            face = under = (255, 255, 255, 255)
            knob = (0, 0, 0, 0)
        d.rounded_rectangle(
            box(x0, y0 + lip, x0 + w, y0 + h + lip), radius=r * s, fill=under
        )
        d.rounded_rectangle(box(x0, y0, x0 + w, y0 + h), radius=r * s, fill=face)
        hx, hy = x0 + w / 2, y0 + h / 2
        d.rounded_rectangle(
            box(hx - 78, hy - 17, hx + 78, hy + 17), radius=17 * s, fill=knob
        )

    # The "found it" sparkle above the open drawer's right corner.
    _, x0, y0 = rows[1]
    star = (255, 255, 255, 255) if mono else (255, 236, 190, 255)
    sparkle(d, c + (x0 + w + 4) * s, c + (y0 - 52) * s, 74 * s, star)
    sparkle(d, c + (x0 + w + 78) * s, c + (y0 + 2) * s, 34 * s, star)

    return Image.alpha_composite(Image.alpha_composite(frame, shadow), layer)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tile = gradient_tile()

    # iOS and legacy Android: full-bleed square, no transparency.
    full = Image.alpha_composite(tile, drawers(scale=1.0))
    finish(full).convert("RGB").save(OUT / "stashly_icon.png")

    # Android adaptive: the launcher crops to a shape and may zoom, so the
    # foreground keeps the motif inside the central safe circle.
    finish(tile).convert("RGB").save(OUT / "stashly_background.png")
    finish(drawers(scale=0.66)).save(OUT / "stashly_foreground.png")

    # iOS 18 dark mode draws its own dark tile behind a transparent icon,
    # and tinted mode colours a grayscale one on black.
    motif = drawers(scale=1.0)
    finish(motif).save(OUT / "stashly_ios_dark.png")
    black = Image.new("RGBA", motif.size, (0, 0, 0, 255))
    tinted = Image.alpha_composite(black, motif).convert("L")
    finish(tinted.convert("RGBA")).convert("RGB").save(OUT / "stashly_ios_tinted.png")

    # Android 13+ themed icons tint this single-colour mask.
    finish(drawers(scale=0.66, mono=True)).save(OUT / "stashly_monochrome.png")


if __name__ == "__main__":
    main()
