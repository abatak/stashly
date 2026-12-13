"""Draws the Stashly launch screen images used by flutter_native_splash.

The native launch screen shows only the launcher icon as a large rounded
tile, on a soft shadow in light mode and a faint teal glow in dark mode,
centred on the app's plain background colour. The app then shows the very
same image in the same place (SplashOverlay) and animates the wordmark and
the translated tagline in below it, so the hand-off is invisible.

Android 12+ masks the middle icon to a circle, so it gets the tile without
a shadow, at the same size.

Images are drawn at 4x (xxxhdpi); flutter_native_splash scales them down.

Run from the project root:  python3 tool/generate_splash.py
Then:                        flutter pub run flutter_native_splash:create
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ICON = ROOT / "assets" / "icon" / "stashly_icon.png"
OUT = ROOT / "assets" / "splash"

SS = 2  # supersampling for smooth edges
CORNER = 0.225  # iOS-like corner radius, as a share of the tile

# Must match SplashOverlay: a 240 dp square image holding a 168 dp tile.
CANVAS = 960
TILE = 672

# Shadow under the tile in light mode, glow around it in dark mode.
SHADOWS = {
    "light": ((8, 60, 66), 70),
    "dark": ((94, 211, 219), 80),
}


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


def logo(shadow):
    """The tile centred on a square canvas, over a blurred shadow or glow."""
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    x = y = (CANVAS - TILE) // 2
    color, alpha = shadow
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    inset = TILE * 0.06
    ImageDraw.Draw(layer).rounded_rectangle(
        (x + inset, y + TILE * 0.07, x + TILE - inset, y + TILE * 1.03),
        radius=round(TILE * CORNER),
        fill=color + (alpha,),
    )
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(TILE * 0.075)))
    canvas.alpha_composite(rounded_tile(TILE), (x, y))
    return canvas


def android12_icon():
    """Android 12+ shows a 288 dp image masked to a 192 dp circle; the
    168 dp tile keeps its corners inside that circle."""
    size = 1152
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    offset = (size - TILE) // 2
    canvas.alpha_composite(rounded_tile(TILE), (offset, offset))
    return canvas


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.png"):
        old.unlink()
    android12_icon().save(OUT / "splash_android12.png")
    logo(SHADOWS["light"]).save(OUT / "splash_logo.png")
    logo(SHADOWS["dark"]).save(OUT / "splash_logo_dark.png")
    print("Wrote splash images to", OUT)


if __name__ == "__main__":
    main()
