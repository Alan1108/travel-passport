#!/usr/bin/env python3
"""Build the App Store / Play Store screenshots and Play graphics.

Reads the raw captures in design/store/raw/{en,es,android-en}/ and writes
design/store/final/. Rerun after replacing any raw capture:

    python3 -m venv .venv-store && .venv-store/bin/pip install pillow
    .venv-store/bin/python tool/store_screenshots.py
"""
from __future__ import annotations

import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "design/store/raw"
OUT = ROOT / "design/store/final"
ANTON = ROOT / "assets/google_fonts/Anton-Regular.ttf"

# Night flight palette (lib/theme/tokens.dart).
NIGHT = (0x0B, 0x10, 0x30)
NIGHT_DEEP = (0x07, 0x0A, 0x1C)
NIGHT_GLOW = (0x2A, 0x3A, 0x8C)
CREAM = (0xF3, 0xEB, 0xD8)
CORAL = (0xEE, 0x6B, 0x64)

# Headlines: {word} is drawn in coral; | forces the line break.
SHOTS = [
    ("01-cover", "YOUR TRIPS, {STAMPED} IN A PASSPORT", "TUS VIAJES, {SELLADOS} EN UN PASAPORTE"),
    ("03-visas", "INK {EVERY COUNTRY}|YOU VISIT", "SELLA {CADA PAÍS} QUE VISITAS"),
    ("04-globe", "WATCH YOUR WORLD {LIGHT UP}", "MIRA TU MUNDO {ILUMINARSE}"),
    ("05-add-stamp", "PHOTOS, NOTES, STARS AND TAGS", "FOTOS, NOTAS, ESTRELLAS Y ETIQUETAS"),
    ("02-holder", "A PASSPORT WITH {YOUR FACE} ON IT", "UN PASAPORTE CON {TU CARA}"),
    ("06-year", "EVERY YEAR, {SEALED}", "CADA AÑO, {SELLADO}"),
    ("07-share", "SHARE YOUR WORLD {IN ONE TAP}", "COMPARTE TU MUNDO {EN UN TOQUE}"),
    ("09-countries", "NO ACCOUNT. {WORKS OFFLINE.}", "SIN CUENTA.|{FUNCIONA SIN CONEXIÓN.}"),
]

# (output dir, raw dir, canvas size, language index, raw px to cut from the top)
TARGETS = [
    ("ios-en", "en", (1320, 2868), 0, 0),
    ("ios-es", "es", (1320, 2868), 1, 0),
    ("android-en", "android-en", (1080, 1920), 0, 0),
    # No Android es raws: reuse the iOS es ones, minus the iPhone status bar
    # (clock, Dynamic Island, battery), which Play listings should not show.
    ("android-es", "es", (1080, 1920), 1, 170),
]


def background(size: tuple[int, int]) -> Image.Image:
    """Navy with a soft glow behind the phone and a faint blueprint grid."""
    w, h = size
    bg = Image.new("RGB", size, NIGHT)
    # Vertical gradient night -> night deep.
    grad = Image.linear_gradient("L").resize(size)
    bg = Image.composite(Image.new("RGB", size, NIGHT_DEEP), bg, grad)
    # Radial glow, centred a little below the headline.
    glow = Image.new("L", size, 0)
    d = ImageDraw.Draw(glow)
    r = int(w * 0.75)
    cx, cy = w // 2, int(h * 0.45)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=150)
    glow = glow.filter(ImageFilter.GaussianBlur(w * 0.25))
    bg = Image.composite(Image.new("RGB", size, NIGHT_GLOW), bg, glow)
    # Grid.
    grid = Image.new("L", size, 0)
    gd = ImageDraw.Draw(grid)
    step = round(w / 22)
    for x in range(step // 2, w, step):
        gd.line((x, 0, x, h), fill=14)
    for y in range(step // 2, h, step):
        gd.line((0, y, w, y), fill=14)
    bg = Image.composite(Image.new("RGB", size, (255, 255, 255)), bg, grid)
    return bg


def tokens(text: str) -> list[tuple[str, bool]]:
    """Split a headline into (word, accent) pairs."""
    out: list[tuple[str, bool]] = []
    for part in re.split(r"(\{[^}]*\})", text):
        if not part:
            continue
        accent = part.startswith("{")
        for word in part.strip("{}").split():
            out.append((word, accent))
    return out


def wrap(words, font, max_w):
    space = font.getlength(" ")
    lines, line, lw = [], [], 0.0
    for word, acc in words:
        ww = font.getlength(word)
        add = ww if not line else lw + space + ww
        if line and add > max_w:
            lines.append(line)
            line, lw = [(word, acc)], ww
        else:
            line.append((word, acc))
            lw = add
    if line:
        lines.append(line)
    return lines


def fit_headline(text, max_w, start_size):
    """Largest Anton size (<= start_size) that fits in 2 lines, balanced."""
    if "|" in text:
        parts = [tokens(t) for t in text.split("|")]
        size = start_size
        while size > 40:
            font = ImageFont.truetype(str(ANTON), size)
            space = font.getlength(" ")
            if all(sum(font.getlength(w) for w, _ in p) + space * (len(p) - 1) <= max_w
                   for p in parts):
                return font, parts
            size -= 4
        raise RuntimeError(f"headline does not fit: {text}")
    words = tokens(text)
    size = start_size
    while size > 40:
        font = ImageFont.truetype(str(ANTON), size)
        lines = wrap(words, font, max_w)
        if len(lines) <= 2:
            # Balance: if 2 lines, try to even them out by moving words down.
            if len(lines) == 2:
                lines = balance(words, font, max_w)
            return font, lines
        size -= 4
    raise RuntimeError(f"headline does not fit: {text}")


def balance(words, font, max_w):
    space = font.getlength(" ")

    def width(ws):
        return sum(font.getlength(w) for w, _ in ws) + space * (len(ws) - 1)

    best = None
    for i in range(1, len(words)):
        a, b = words[:i], words[i:]
        if width(a) > max_w or width(b) > max_w:
            continue
        score = abs(width(a) - width(b))
        if best is None or score < best[0]:
            best = (score, [a, b])
    return best[1]


def draw_headline(img, text, top, max_w, start_size):
    w = img.width
    font, lines = fit_headline(text, max_w, start_size)
    d = ImageDraw.Draw(img)
    space = font.getlength(" ")
    line_h = round(font.size * 1.08)
    asc = font.getbbox("ÁÑ")[1]  # top of the accented capitals
    y = top - asc
    for line in lines:
        lw = sum(font.getlength(wd) for wd, _ in line) + space * (len(line) - 1)
        x = (w - lw) / 2
        for wd, acc in line:
            d.text((x, y), wd, font=font, fill=CORAL if acc else CREAM)
            x += font.getlength(wd) + space
        y += line_h
    # Bottom of the last line's caps.
    return top + line_h * (len(lines) - 1) + (font.getbbox("H")[3] - asc)


def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius, fill=255)
    return m


def compose(raw_path: Path, headline: str, size: tuple[int, int], cut_top: int = 0) -> Image.Image:
    w, h = size
    s = w / 1320  # scale factor relative to the iOS canvas
    img = background(size)
    tall = h / w > 2  # iPhone 6.9" canvas; otherwise Play 9:16
    margin = round(110 * s)
    head_top = round(130 * s) if tall else round(84 * s)
    head_size = round(150 * s) if tall else round(116 * s)
    head_bottom = draw_headline(img, headline, head_top, w - 2 * margin, head_size)

    shot = Image.open(raw_path).convert("RGB")
    if cut_top:
        shot = shot.crop((0, cut_top, shot.width, shot.height))
    # Show the whole screen, never cropped. Up to 78% of the canvas width; on
    # the 9:16 Play canvas the height limits it instead (~62-66% width).
    top = head_bottom + round((70 if tall else 64) * s)
    avail = h - top - round(80 * s)
    sw = min(round(w * 0.78), avail * shot.width // shot.height)
    sh = round(shot.height * sw / shot.width)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    top += (avail - sh) // 2  # centre in the space left (1-line headlines)
    x = (w - sw) // 2
    radius = round(60 * s * sw / (w * 0.78))  # same look at any width
    mask = rounded_mask((sw, sh), radius)

    # Soft shadow.
    shadow = Image.new("L", size, 0)
    off = round(24 * s)
    shadow.paste(mask, (x, top + off))
    shadow = shadow.filter(ImageFilter.GaussianBlur(round(40 * s)))
    shadow = shadow.point(lambda v: int(v * 0.7))
    img = Image.composite(Image.new("RGB", size, (0, 0, 0)), img, shadow)

    # Thin light rim so the navy capture separates from the navy background.
    rim = rounded_mask((sw + 4, sh + 4), radius + 2)
    rim_layer = Image.new("RGB", size, (0x8D, 0x94, 0xC9))
    rim_mask = Image.new("L", size, 0)
    rim_mask.paste(rim.point(lambda v: int(v * 0.35)), (x - 2, top - 2))
    img = Image.composite(rim_layer, img, rim_mask)

    img.paste(shot, (x, top), mask)
    return img


def _inpaint_grid(img, box, period=40, phase=33):
    """Fill box with the banner's background: per-row blend between the
    pixels just outside it, then redraw the faint 40 px blueprint grid."""
    px = img.load()
    x0, y0, x1, y1 = box

    def clear(x):  # step off grid lines
        return x - 1 if x % period == phase else x

    # Lift of a grid line over the plain background, measured in a clear spot.
    gl, bgp = px[233, 530], px[236, 530]
    lift = tuple(a - b for a, b in zip(gl, bgp))
    lx, rx = clear(x0 - 1), clear(x1 + 1)
    if rx % period == phase:
        rx += 2
    for y in range(y0, y1):
        a, b = px[lx, y], px[rx, y]
        if y % period == phase:  # row is a grid line: use the plain colour
            a = tuple(c - l for c, l in zip(a, lift))
            b = tuple(c - l for c, l in zip(b, lift))
        for x in range(x0, x1):
            t = (x - lx) / (rx - lx)
            c = [round(a[i] + (b[i] - a[i]) * t) for i in range(3)]
            if x % period == phase or y % period == phase:
                c = [c[i] + lift[i] for i in range(3)]
            px[x, y] = tuple(c)


def feature_graphic():
    """1024x500 from design/banner.png: store name as the title, without the
    dev chips, barcode and repo URL. The passport art keeps its Travel
    Passport cover, like the app."""
    b = Image.open(ROOT / "design/banner.png").convert("RGB")
    _inpaint_grid(b, (62, 84, 324, 128))    # FLUTTER / iOS · ANDROID chips
    _inpaint_grid(b, (62, 540, 520, 594))   # barcode + github URL
    _inpaint_grid(b, (64, 134, 474, 338))   # TRAVEL PASSPORT title
    # Same Anton title: 104 px gives the banner's 89 px caps; caps start at
    # x 73 and y 143 / 237.
    font = ImageFont.truetype(str(ANTON), 104)
    d = ImageDraw.Draw(b)
    for text, cap_top in (("NOT AT", 143), ("HOME", 237)):
        l, t, _, _ = font.getbbox(text)
        d.text((73 - l, cap_top - t), text, font=font, fill=CREAM)
    b = b.resize((1024, 512), Image.LANCZOS)
    return b.crop((0, 6, 1024, 506))


def main():
    for out_dir, raw_dir, size, lang, cut_top in TARGETS:
        dst = OUT / out_dir
        dst.mkdir(parents=True, exist_ok=True)
        for i, row in enumerate(SHOTS, start=1):
            raw = RAW / raw_dir / f"{row[0]}.png"
            img = compose(raw, row[1 + lang], size, cut_top)
            assert img.mode == "RGB" and img.size == size
            img.save(dst / f"{i:02d}.png", optimize=True)
            print(dst.relative_to(ROOT) / f"{i:02d}.png")
    fg = feature_graphic()
    fg.save(OUT / "play-feature-graphic.png", optimize=True)
    icon = Image.open(ROOT / "assets/icon/app_icon.png").convert("RGB")
    icon.resize((512, 512), Image.LANCZOS).save(OUT / "play-icon-512.png", optimize=True)
    print("play-feature-graphic.png, play-icon-512.png")


if __name__ == "__main__":
    main()
