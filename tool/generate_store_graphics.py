"""Draws the Google Play store graphics for Stashly.

- play_icon_512.png: the launcher icon at 512 x 512. Play adds its own
  rounded mask and shadow, so the square stays full-bleed.
- feature_graphic_1024x500.png: the banner at the top of the store page.

Run from the project root:  python3 tool/generate_store_graphics.py
Output goes to store/google_play/.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ICON = ROOT / "assets" / "icon" / "stashly_icon.png"
FONTS = ROOT / "assets" / "fonts"
OUT = ROOT / "store" / "google_play"

SS = 2  # supersampling for smooth edges

# AppColors.dark: background, surface and the luminous teal accent.
BG_TOP = (11, 23, 26)
BG_BOTTOM = (8, 46, 52)
TEAL = (94, 211, 219)
TEXT = (234, 241, 242)
TEXT_SOFT = (151, 168, 173)


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"PlusJakartaSans-{weight}.ttf"), size)


def play_icon():
    icon = Image.open(ICON).convert("RGB")
    return icon.resize((512, 512), Image.LANCZOS)


def rounded_icon(size):
    big = size * SS
    icon = Image.open(ICON).convert("RGBA").resize((big, big), Image.LANCZOS)
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, big - 1, big - 1), radius=round(big * 0.225), fill=255
    )
    icon.putalpha(mask)
    return icon.resize((size, size), Image.LANCZOS)


def feature_graphic():
    w, h = 1024, 500
    W, H = w * SS, h * SS

    # Vertical gradient, deep green-black into dark teal.
    canvas = Image.new("RGB", (W, H))
    draw = ImageDraw.Draw(canvas)
    for y in range(H):
        t = y / (H - 1)
        color = tuple(round(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM))
        draw.line((0, y, W, y), fill=color)
    canvas = canvas.convert("RGBA")

    # Soft teal glow behind the icon.
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gx, gy, gr = 300 * SS, 250 * SS, 230 * SS
    ImageDraw.Draw(glow).ellipse(
        (gx - gr, gy - gr, gx + gr, gy + gr), fill=TEAL + (70,)
    )
    canvas.alpha_composite(glow.filter(ImageFilter.GaussianBlur(110 * SS)))

    # The icon tile with a shadow.
    tile = 220 * SS
    tx, ty = 190 * SS, (H - tile) // 2
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (tx + 12 * SS, ty + 24 * SS, tx + tile - 12 * SS, ty + tile + 10 * SS),
        radius=round(tile * 0.225),
        fill=(0, 0, 0, 150),
    )
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(22 * SS)))
    canvas.alpha_composite(rounded_icon(tile), (tx, ty))

    # Wordmark, accent rule and tagline.
    draw = ImageDraw.Draw(canvas)
    x = 470 * SS
    title = font("ExtraBold", 92 * SS)
    tagline = font("Bold", 30 * SS)
    draw.text((x, 150 * SS), "Stashly", font=title, fill=TEXT)
    draw.rounded_rectangle(
        (x + 4 * SS, 272 * SS, x + 60 * SS, 279 * SS), radius=4 * SS, fill=TEAL
    )
    draw.text((x, 300 * SS), "Stash it anywhere.", font=tagline, fill=TEXT_SOFT)
    draw.text((x, 342 * SS), "Find it in seconds.", font=tagline, fill=TEAL)

    return canvas.convert("RGB").resize((w, h), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    play_icon().save(OUT / "play_icon_512.png", optimize=True)
    feature_graphic().save(OUT / "feature_graphic_1024x500.png", optimize=True)
    print("Wrote store graphics to", OUT)


if __name__ == "__main__":
    main()
