#!/usr/bin/env python3
"""Composes docs/images from the UI-test screenshots (Demo/DemoUITests/ScreenshotTests).

Usage: scripts/compose-images.py <screenshot-dir> [output-dir]
Each frame keeps the status bar and field row (top) and the sheet (bottom); the empty band
between them is cut. Frames sit side by side on pure white (light) or pure black (dark).
"""
import sys
from pathlib import Path
from PIL import Image

src = Path(sys.argv[1])
out = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).resolve().parent.parent / "docs" / "images"
out.mkdir(parents=True, exist_ok=True)

TOP, SHEET_TOP, GAP, MARGIN, SCALE = 520, 1200, 48, 72, 0.62


def frame(name: str, sheet: bool = True) -> Image.Image:
    im = Image.open(src / f"{name}.png").convert("RGB")
    w, h = im.size
    if sheet:
        top, bottom = im.crop((0, 0, w, TOP)), im.crop((0, SHEET_TOP, w, h))
        f = Image.new("RGB", (w, TOP + (h - SHEET_TOP)))
        f.paste(top, (0, 0))
        f.paste(bottom, (0, TOP))
    else:
        # Closed field only: keep the top band and pad down to a full frame with the page colour.
        top = im.crop((0, 0, w, TOP + 80))
        f = Image.new("RGB", (w, TOP + (h - SHEET_TOP)), top.getpixel((5, 5)))
        f.paste(top, (0, 0))
    return f.resize((int(f.width * SCALE), int(f.height * SCALE)), Image.LANCZOS)


def compose(frames, bg, path):
    h = max(f.height for f in frames)
    w = sum(f.width for f in frames) + GAP * (len(frames) - 1) + 2 * MARGIN
    canvas = Image.new("RGB", (w, h + 2 * MARGIN), bg)
    x = MARGIN
    for f in frames:
        canvas.paste(f, (x, MARGIN))
        x += f.width + GAP
    canvas.save(path)
    print("wrote", path, canvas.size)


for mode, bg in (("light", (255, 255, 255)), ("dark", (0, 0, 0))):
    compose([frame(f"{mode}-year"), frame(f"{mode}-month"), frame(f"{mode}-day")], bg, out / f"steps-{mode}.png")

compose([frame("light-done", sheet=False), frame("light-year"), frame("light-day")],
        (255, 255, 255), out / "hero.png")
