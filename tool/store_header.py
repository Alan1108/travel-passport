#!/usr/bin/env python3
"""App Store "Header" asset (5244x2950) for EN and ES.

Reuses the screenshot look from store_screenshots.py. Key content stays in
the centre band so it survives Apple's crops across orientations.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from store_screenshots import ANTON, CORAL, CREAM, OUT, RAW, background, rounded_mask  # noqa: E402

SIZE = (5244, 2950)
COPY = {
    "en": ("en", "YOUR TRIPS, {STAMPED}|IN A PASSPORT"),
    "es": ("es", "TUS VIAJES, {SELLADOS}|EN UN PASAPORTE"),
}
SHOTS = ["03-visas", "01-cover", "04-globe"]


def phone(img, raw, cx, cy, sh):
    shot = Image.open(raw).convert("RGB")
    sw = round(shot.width * sh / shot.height)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    x, y = cx - sw // 2, cy - sh // 2
    radius = round(sw * 0.075)
    mask = rounded_mask((sw, sh), radius)
    shadow = Image.new("L", img.size, 0)
    shadow.paste(mask, (x, y + 50))
    shadow = shadow.filter(ImageFilter.GaussianBlur(90)).point(lambda v: int(v * 0.7))
    img = Image.composite(Image.new("RGB", img.size, (0, 0, 0)), img, shadow)
    rim = Image.new("L", img.size, 0)
    rim.paste(rounded_mask((sw + 8, sh + 8), radius + 4).point(lambda v: int(v * 0.35)), (x - 4, y - 4))
    img = Image.composite(Image.new("RGB", img.size, (0x8D, 0x94, 0xC9)), img, rim)
    img.paste(shot, (x, y), mask)
    return img


def text_block(img, headline, left, cy):
    d = ImageDraw.Draw(img)
    title = ImageFont.truetype(str(ANTON), 300)
    head = ImageFont.truetype(str(ANTON), 190)
    lines = [("NOT AT HOME", title, [(w, False) for w in ["NOT", "AT", "HOME"]])]
    for ln in headline.split("|"):
        words = []
        for w in ln.split():
            acc = w.startswith("{") or w.endswith("}") or (words and words[-1][1] and not words[-1][0].endswith("}"))
            words.append((w, acc))
        clean = [(w.strip("{}"), a) for w, a in words]
        lines.append((ln, head, clean))
    gaps = [380, 230, 230]
    total = gaps[0] + 230 + 160
    y = cy - total // 2 - 150
    for i, (_, font, words) in enumerate(lines):
        x = left
        sp = font.getlength(" ")
        t = font.getbbox("H")[1]
        for w, acc in words:
            fill = CORAL if (acc and i > 0) else CREAM
            d.text((x, y - t), w, font=font, fill=fill)
            x += font.getlength(w) + sp
        if i == 0:
            # coral rule under the title
            d.rectangle((left, y + 330, left + 420, y + 350), fill=CORAL)
            y += gaps[0] + 120
        else:
            y += gaps[i]
    return img


def build(lang):
    raw_dir, headline = COPY[lang]
    img = background(SIZE)
    cy = SIZE[1] // 2
    sh = 2050
    centres = [3400, 4150, 3775]  # back-left, back-right, front-centre
    order = [SHOTS[0], SHOTS[2], SHOTS[1]]
    heights = [round(sh * 0.86), round(sh * 0.86), sh]
    for (c, s, h) in zip(centres, order, heights):
        img = phone(img, RAW / raw_dir / f"{s}.png", c, cy + (60 if h < sh else 0), h)
    img = text_block(img, headline, 900, cy)
    return img


def main():
    for lang in COPY:
        out = OUT / f"appstore-header-{lang}.png"
        build(lang).save(out, optimize=True)
        print(out.name, SIZE)


if __name__ == "__main__":
    main()
