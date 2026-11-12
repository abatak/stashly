"""Draws the Stashly launch screen images used by flutter_native_splash.

iOS and Android up to 11 show one centred picture: the launcher icon as a
large rounded tile on a soft shadow (a teal glow in dark mode), the
"Stashly" wordmark and the tagline, on the app's plain background colour,
so the first Flutter frame takes over without a visible jump. Android 12+ only allows an icon in the middle, masked to a circle,
so there the tile is drawn alone and the words go in the bottom branding
slot.

The tagline is baked into images, so it is English only: a launch screen
is shown before the app can pick a language.

Images are drawn at 4x (xxxhdpi); flutter_native_splash scales them down.

Run from the project root:  python3 tool/generate_splash.py
Then:                        flutter pub run flutter_native_splash:create
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ICON = ROOT / "assets" / "icon" / "stashly_icon.png"
FONTS = ROOT / "assets" / "fonts"
OUT = ROOT / "assets" / "splash"

SS = 2  # supersampling for smooth edges
CORNER = 0.225  # iOS-like corner radius, as a share of the tile

TAGLINE = ("Stash it anywhere.", "Find it in seconds.")

# AppColors, light and dark.
THEMES = {
    "light": {
        "text": (14, 26, 28),
        "secondary": (85, 103, 108),
        "accent": (8, 118, 128),
        "shadow": ((8, 60, 66), 70),
    },
    "dark": {
        "text": (234, 241, 242),
        "secondary": (151, 168, 173),
        "accent": (94, 211, 219),
        "shadow": ((94, 211, 219), 80),
    },
}


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"PlusJakartaSans-{weight}.ttf"), size)


def rounded_tile(size):
    """The launcher icon cut to a rounded square."""
    big = size * SS
    icon = Image.open(ICON).convert("RGBA").resize((big, big), Image.LANCZOS)
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, big - 1, big - 1), radius=round(big * CORNER), fill=255
    )
    icon.putalpha(mask)
    return icon.resize((size, size), Image.LANCZOS)


def tile_with_shadow(canvas, x, y, size, shadow):
    """Pastes the tile at (x, y) over a blurred shadow or glow."""
    color, alpha = shadow
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    inset = size * 0.06
    ImageDraw.Draw(layer).rounded_rectangle(
        (x + inset, y + size * 0.07, x + size - inset, y + size * 1.03),
        radius=round(size * CORNER),
        fill=color + (alpha,),
    )
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(size * 0.075)))
    canvas.alpha_composite(rounded_tile(size), (x, y))


def centred_text(draw, width, y, text, face, fill):
    """Draws one line centred horizontally; returns the line's bottom."""
    left, top, right, bottom = draw.textbbox((0, 0), text, font=face)
    draw.text(((width - (right - left)) / 2 - left, y - top), text, font=face,
              fill=fill)
    return y + (bottom - top)


def text_block(theme, width, title_size, line_size, gap, line_gap):
    """Wordmark over the two tagline lines, the second in the accent."""
    title = font("ExtraBold", title_size * SS)
    line = font("SemiBold", line_size * SS)
    height = (title_size + gap + 2 * line_size + line_gap) * 2 * SS
    big = Image.new("RGBA", (width * SS, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(big)
    y = centred_text(draw, width * SS, 0, "Stashly", title, theme["text"])
    y = centred_text(draw, width * SS, y + gap * SS, TAGLINE[0], line,
                     theme["secondary"])
    y = centred_text(draw, width * SS, y + line_gap * SS, TAGLINE[1], line,
                     theme["accent"])
    big = big.crop((0, 0, width * SS, y + 4 * SS))
    return big.resize((width, big.height // SS), Image.LANCZOS)


def centre_picture(theme):
    """Tile, wordmark and tagline in one image (iOS, Android up to 11)."""
    width = 1200  # 300 dp
    tile = 672  # 168 dp
    words = text_block(theme, width, title_size=168, line_size=68, gap=36,
                       line_gap=22)
    top = 96  # room for the shadow above the tile
    gap = 136
    height = top + tile + gap + words.height + 48
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    tile_with_shadow(canvas, (width - tile) // 2, top, tile, theme["shadow"])
    canvas.alpha_composite(words, (0, top + tile + gap))
    return canvas


def android12_icon():
    """Android 12+ shows a 288 dp image masked to a 192 dp circle; the tile
    is as large as fits with its corners inside that circle."""
    size = 1152
    tile = 720  # 180 dp
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    offset = (size - tile) // 2
    canvas.alpha_composite(rounded_tile(tile), (offset, offset))
    return canvas


def android12_branding(theme):
    """Wordmark and tagline within Android's 200 x 80 dp branding area."""
    words = text_block(theme, 800, title_size=112, line_size=46, gap=16,
                       line_gap=10)
    canvas = Image.new("RGBA", (800, 320), (0, 0, 0, 0))
    canvas.alpha_composite(words, (0, (320 - words.height) // 2))
    return canvas


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.png"):
        old.unlink()
    android12_icon().save(OUT / "splash_android12.png")
    for name, theme in THEMES.items():
        suffix = "" if name == "light" else "_dark"
        centre_picture(theme).save(OUT / f"splash_logo{suffix}.png")
        android12_branding(theme).save(OUT / f"splash_branding{suffix}.png")
    print("Wrote splash images to", OUT)


if __name__ == "__main__":
    main()
