"""A 25-second Google Play trailer from a screen recording of the app.

A hook ("Where did I put my passport?"), six scenes of the real app in a
phone frame with an animated caption above it, and an end card. Scenes
slide into each other. 1080 x 1920, 30 fps, H.264, silent.

1. Record the walkthrough on the iPhone simulator:
     xcrun simctl io DEVICE_ID recordVideo --codec=h264 build/store_video/raw.mov &
     flutter drive --driver=test_driver/integration_test.dart \\
       --target=integration_test/store_video_test.dart -d DEVICE_ID
   and stop the recording (Ctrl-C) when the test has finished.
2. Check the scene times in SCENES against the recording (seconds into
   raw30.mp4, the 30 fps copy this script makes; avoid frames with the test's tap crosshair) and run from the
   project root:
     python3 tool/generate_store_trailer.py
Output: store/google_play/trailer.mp4
"""

import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_phone_screenshots as g  # noqa: E402

ROOT = g.ROOT
WORK = ROOT / "build" / "store_video"
RAW = WORK / "raw.mov"
# Simulator recordings have a variable frame rate, which makes seeking
# imprecise; scenes are cut from a constant 30 fps copy instead.
RAW30 = WORK / "raw30.mp4"
OUT = ROOT / "store" / "google_play" / "trailer.mp4"

FPS = 30
FADE = 0.3

# (badge, heading lines, accent, start, end, speed, new) — times in raw.mov.
SCENES = [
    ("Search · tags · voice", ["Find it", "in seconds"], g.TEAL, 43.8, 50.0, 1.6, False),
    ("No account needed", ["Your whole home,", "mapped"], g.TEAL, 31.0, 34.0, 1.0, False),
    ("Print & scan", ["QR labels", "for every box"], g.GREEN, 59.6, 65.0, 1.4, False),
    ("Lent · missing · reminders", ["Lent it out?", "Get it back"], g.CORAL,
     80.3, 84.0, 1.0, False),
    ("Stash in seconds", ["Name it,", "place it"], g.VIOLET, 88.0, 91.6, 1.2, False),
    ("Moving mode", ["Moving house?", "Track every box"], g.AMBER, 98.0, 103.5, 1.5, True),
]
HOOK_SECONDS = 2.6
OUTRO_SECONDS = 3.5

# The phone on the canvas: screen size and top-left of the screen.
SCREEN_W = 600
SCREEN_H = round(SCREEN_W * 2622 / 1206)
SCREEN_X = (g.W - SCREEN_W) // 2
SCREEN_Y = 560
BEZEL = 14
RADIUS = 62
BODY = (20, 28, 31)


def scene_layers(i, badge, lines, accent, new):
    """Background with the phone body, the caption on its own layer (it
    animates in), and the overlay rounding the screen corners."""
    c = g.backdrop(accent, bottom=g.mix(g.NIGHT, accent, 0.16))
    g.glow(c, 540, 1250, 620, accent, 60)
    g.logo(c)
    body = (SCREEN_X - BEZEL, SCREEN_Y - BEZEL,
            SCREEN_X + SCREEN_W + BEZEL, SCREEN_Y + SCREEN_H + BEZEL)
    halo = Image.new("RGBA", c.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).rounded_rectangle(body, radius=RADIUS + BEZEL,
                                           fill=accent + (90,))
    c.alpha_composite(halo.filter(g.ImageFilter.GaussianBlur(60)))
    ImageDraw.Draw(c).rounded_rectangle(body, radius=RADIUS + BEZEL, fill=BODY)
    c.convert("RGB").save(WORK / f"bg_{i}.png")

    cap = Image.new("RGBA", c.size, (0, 0, 0, 0))
    g.headline(cap, 176, badge, lines, "", accent, new=new)
    cap.save(WORK / f"cap_{i}.png")

    over = Image.new("RGBA", c.size, (0, 0, 0, 0))
    screen = (SCREEN_X, SCREEN_Y, SCREEN_X + SCREEN_W - 1, SCREEN_Y + SCREEN_H - 1)
    ImageDraw.Draw(over).rectangle(screen, fill=BODY + (255,))
    hole = Image.new("L", c.size, 0)
    ImageDraw.Draw(hole).rounded_rectangle(screen, radius=RADIUS, fill=255)
    over.putalpha(ImageChops.subtract(over.getchannel("A"), hole))
    ImageDraw.Draw(over).rounded_rectangle(body, radius=RADIUS + BEZEL,
                                           outline=accent + (160,), width=3)
    over.save(WORK / f"over_{i}.png")


def hook_cards():
    """'Where did I put' first, then 'my passport?' pops in."""
    base = g.backdrop(g.TEAL, top=(6, 12, 14), bottom=(8, 34, 38))
    g.glow(base, 540, 960, 700, g.TEAL, 55)
    d = ImageDraw.Draw(base)
    d.text((g.W / 2, 700), "Where did", font=g.font("ExtraBold", 120), fill=g.PAPER,
           anchor="mt")
    d.text((g.W / 2, 840), "I put", font=g.font("ExtraBold", 120), fill=g.PAPER,
           anchor="mt")
    base.convert("RGB").save(WORK / "hook.png")
    top = Image.new("RGBA", base.size, (0, 0, 0, 0))
    td = ImageDraw.Draw(top)
    td.text((g.W / 2, 990), "my passport?", font=g.font("ExtraBold", 120), fill=g.TEAL,
            anchor="mt")
    top.save(WORK / "hook_top.png")


def outro_card():
    c = g.backdrop(g.TEAL, bottom=(6, 40, 44))
    g.glow(c, 540, 900, 660, g.TEAL, 75)
    size = 250
    icon = Image.open(g.ICON).convert("RGBA").resize((size * 2,) * 2, Image.LANCZOS)
    icon = g.rounded(icon, round(size * 2 * 0.225)).resize((size, size), Image.LANCZOS)
    c.alpha_composite(icon, ((g.W - size) // 2, 520))
    d = ImageDraw.Draw(c)
    d.text((g.W / 2, 820), "Stashly", font=g.font("ExtraBold", 124), fill=g.PAPER,
           anchor="mt")
    d.text((g.W / 2, 980), "Remember where", font=g.font("Bold", 56), fill=g.SOFT,
           anchor="mt")
    d.text((g.W / 2, 1050), "everything is", font=g.font("ExtraBold", 56), fill=g.TEAL,
           anchor="mt")
    # "Free on Google Play" button.
    f = g.font("ExtraBold", 44)
    label = "Free on Google Play"
    w = d.textlength(label, font=f) + 120
    x, y = (g.W - w) / 2, 1220
    d.rounded_rectangle((x, y, x + w, y + 110), radius=55, fill=g.TEAL)
    d.text((g.W / 2, y + 55), label, font=f, fill=(5, 41, 44), anchor="mm")
    d.text((g.W / 2, 1390), "No account · No ads · Works offline",
           font=g.font("SemiBold", 36), fill=g.SOFT, anchor="mt")
    c.convert("RGB").save(WORK / "outro.png")


def ffmpeg(*args):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *args], check=True)


ENCODE = ["-c:v", "libx264", "-preset", "slow", "-crf", "18", "-r", str(FPS),
          "-pix_fmt", "yuv420p"]

# A layer that fades in and drops 40 px into place over 0.4 s from [at].
def pop_in(at):
    return (f"fade=in:st={at}:d=0.4:alpha=1",
            f"y='if(lt(t,{at}),-40,if(lt(t,{at + 0.4}),-40+100*(t-{at}),0))'")


def zoom(frames, amount):
    return (f"scale=2160:3840,zoompan=z='1+{amount}*on/{frames}':x='iw/2-(iw/zoom/2)':"
            f"y='ih/2-(ih/zoom/2)':d={frames}:s=1080x1920:fps={FPS},setsar=1")


def hook_clip(out):
    frames = round(HOOK_SECONDS * FPS)
    fade, y = pop_in(0.7)
    ffmpeg("-i", str(WORK / "hook.png"), "-loop", "1", "-t", str(HOOK_SECONDS),
           "-i", str(WORK / "hook_top.png"), "-filter_complex",
           f"[0:v]{zoom(frames, 0.05)}[b];[1:v]format=rgba,{fade}[t];"
           f"[b][t]overlay=x=0:{y}:shortest=1", *ENCODE, str(out))


def outro_clip(out):
    frames = round(OUTRO_SECONDS * FPS)
    ffmpeg("-i", str(WORK / "outro.png"), "-vf", zoom(frames, 0.05), *ENCODE, str(out))


def scene_clip(i, start, end, speed, out):
    fade, y = pop_in(0.15)
    ffmpeg("-loop", "1", "-i", str(WORK / f"bg_{i}.png"),
           "-ss", f"{start}", "-to", f"{end}", "-i", str(RAW30),
           "-loop", "1", "-i", str(WORK / f"over_{i}.png"),
           "-loop", "1", "-i", str(WORK / f"cap_{i}.png"),
           "-filter_complex",
           f"[1:v]setpts=(PTS-STARTPTS)/{speed},fps={FPS},"
           f"scale={SCREEN_W}:{SCREEN_H}[app];"
           f"[0:v][app]overlay={SCREEN_X}:{SCREEN_Y}:shortest=1[a];"
           f"[a][2:v]overlay=0:0:shortest=1[b];"
           f"[3:v]format=rgba,{fade}[cap];"
           f"[b][cap]overlay=x=0:{y}:shortest=1,setsar=1",
           *ENCODE, str(out))


def duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                          "-of", "default=nw=1:nk=1", str(path)],
                         capture_output=True, text=True, check=True)
    return float(out.stdout)


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    if not RAW30.exists() or RAW30.stat().st_mtime < RAW.stat().st_mtime:
        ffmpeg("-i", str(RAW), "-vf", f"fps={FPS}", "-c:v", "libx264", "-preset", "fast",
               "-crf", "14", "-g", "15", str(RAW30))
    hook_cards()
    outro_card()
    clips = [WORK / "c0.mp4"]
    hook_clip(clips[0])
    for i, (badge, lines, accent, start, end, speed, new) in enumerate(SCENES, 1):
        scene_layers(i, badge, lines, accent, new)
        clips.append(WORK / f"c{i}.mp4")
        scene_clip(i, start, end, speed, clips[-1])
    clips.append(WORK / f"c{len(clips)}.mp4")
    outro_clip(clips[-1])

    inputs = []
    for clip in clips:
        inputs += ["-i", str(clip)]
    filters, last, offset = [], "0:v", 0.0
    for i in range(1, len(clips)):
        offset += duration(clips[i - 1]) - FADE
        # Scenes slide in from the right; the hook and end card fade.
        kind = "fade" if i in (1, len(clips) - 1) else "smoothleft"
        filters.append(f"[{last}][{i}:v]xfade=transition={kind}:duration={FADE}:"
                       f"offset={offset:.3f}[x{i}]")
        last = f"x{i}"
    ffmpeg(*inputs, "-filter_complex", ";".join(filters), "-map", f"[{last}]",
           *ENCODE, "-movflags", "+faststart", str(OUT))
    print(f"{OUT}  {duration(OUT):.1f} s")


if __name__ == "__main__":
    main()
