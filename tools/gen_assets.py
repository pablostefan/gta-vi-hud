#!/usr/bin/env python3
"""Gera os assets do Costa Neon: digitos da hora em degrade, digitos do dinheiro e fonte de labels.

Uso: python3 tools/gen_assets.py   (a partir da raiz do projeto)
"""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "tools", "fonts")
OUT_D = os.path.join(ROOT, "resources", "drawables")
OUT_F = os.path.join(ROOT, "resources", "fonts")
os.makedirs(OUT_D, exist_ok=True)
os.makedirs(OUT_F, exist_ok=True)

ANTON = os.path.join(FONTS, "Anton-Regular.ttf")
BARLOW = os.path.join(FONTS, "BarlowCondensed-Bold.ttf")
BARLOW_I = os.path.join(FONTS, "BarlowCondensed-BoldItalic.ttf")

INK = (26, 7, 48, 255)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(h, stops):
    img = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        for i in range(len(stops) - 1):
            t0, c0 = stops[i]
            t1, c1 = stops[i + 1]
            if t0 <= t <= t1:
                img.putpixel((0, y), lerp(c0, c1, (t - t0) / (t1 - t0)))
                break
    return img


def glyph(ch, font, stops, stroke, shadow, pad, ink=INK):
    l, t, r, b = font.getbbox(ch)
    w, h = r - l + pad * 2 + shadow[0], b - t + pad * 2 + shadow[1]
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).text((pad - l, pad - t), ch, font=font, fill=255)
    outline = Image.new("L", (w, h), 0)
    ImageDraw.Draw(outline).text((pad - l, pad - t), ch, font=font, fill=255, stroke_width=stroke, stroke_fill=255)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # sombra
    sh = Image.new("RGBA", (w, h), ink)
    sh_mask = Image.new("L", (w, h), 0)
    sh_mask.paste(outline, shadow)
    img.paste(sh, (0, 0), sh_mask)
    # contorno
    img.paste(Image.new("RGBA", (w, h), ink), (0, 0), outline)
    # preenchimento em degrade
    grad = gradient(h, stops).resize((w, h)).convert("RGBA")
    img.paste(grad, (0, 0), mask)
    return img


def digits(prefix, size, chars, stops, stroke, shadow, ink=INK):
    font = ImageFont.truetype(ANTON, size)
    names = []
    for ch in chars:
        name = {":": "colon", "$": "dollar", ".": "dot"}.get(ch, ch)
        g = glyph(ch, font, stops, stroke, shadow, pad=stroke + 1, ink=ink)
        fn = f"{prefix}_{name}.png"
        g.save(os.path.join(OUT_D, fn))
        names.append((f"{prefix.title().replace('_', '')}{name.title()}", fn))
    return names


SUNSET = [(0.0, (255, 226, 122)), (0.45, (255, 122, 107)), (1.0, (255, 61, 154))]
CASH = [(0.0, (190, 255, 200)), (1.0, (125, 255, 154))]
GOLD = [(0.0, (255, 240, 160)), (1.0, (255, 190, 40))]

entries = []
entries += digits("time", 104, "0123456789:", SUNSET, 5, (5, 6))
entries += digits("cash", 30, "0123456789$.", CASH, 3, (0, 0))
# Sexta-feira 13 (Halloween): hora em laranja de abobora
PUMPKIN = [(0.0, (255, 210, 120)), (0.5, (255, 150, 46)), (1.0, (230, 90, 0))]
entries += digits("hal", 104, "0123456789:", PUMPKIN, 5, (5, 6))
entries += digits("halc", 30, "0123456789$.", PUMPKIN, 3, (0, 0))

# Datas especiais: mesmo estilo do original, so muda a cor
def hx(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


FEST = {
    # prefixo: (degrade da hora, tinta escura, degrade dos passos)
    "xn": (["#ffe27a", "#ff5a4a", "#d0142e"], "#1a0508", ["#ffffff", "#ffd6d6"]),   # Natal
    "xr": (["#fffbe6", "#ffd23f", "#e09a10"], "#1e1400", ["#fffbe6", "#ffe28c"]),   # Reveillon
    "xm": (["#e8f6ff", "#4cc3ff", "#2a6cff"], "#06123a", ["#ffffff", "#bee4ff"]),   # Aniversario masc.
    "xf": (["#fff0f8", "#ff7ac0", "#ff3d9a"], "#2a0620", ["#ffffff", "#ffc8e4"]),   # Aniversario fem.
}
for k, (tg, ink, cg) in FEST.items():
    ink4 = hx(ink) + (255,)
    entries += digits(k, 104, "0123456789:", [(0.0, hx(tg[0])), (0.45, hx(tg[1])), (1.0, hx(tg[2]))], 5, (5, 6), ink4)
    entries += digits(k + "c", 30, "0123456789$.", [(0.0, hx(cg[0])), (1.0, hx(cg[1]))], 3, (0, 0), ink4)


def banner(text, fn, size, stops):
    font = ImageFont.truetype(ANTON, size)
    g = glyph(text, font, stops, 5, (3, 4), pad=6)
    g.save(os.path.join(OUT_D, fn))


banner("MISSÃO CUMPRIDA", "goal_banner.png", 40, GOLD)
entries.append(("GoalBanner", "goal_banner.png"))

with open(os.path.join(OUT_D, "costa_drawables.xml"), "w") as f:
    f.write("<drawables>\n")
    f.write('    <bitmap id="CostaBg" filename="costa_bg.png"/>\n')
    for rid, fn in entries:
        f.write(f'    <bitmap id="{rid}" filename="{fn}"/>\n')
    f.write("</drawables>\n")


def bmfont(name, ttf, size, chars):
    """Fonte bitmap AngelCode com antialias (AMOLED)."""
    font = ImageFont.truetype(ttf, size)
    ascent, descent = font.getmetrics()
    glyphs = []
    for ch in dict.fromkeys(chars):
        l, t, r, b = font.getbbox(ch)
        w, h = max(r - l, 0), max(b - t, 0)
        img = None
        if w and h:
            img = Image.new("L", (w, h), 0)
            ImageDraw.Draw(img).text((-l, -t), ch, font=font, fill=255)
        glyphs.append((ch, l, t, w, h, round(font.getlength(ch)), img))
    atlas_w, pad, x, y, row = 256, 1, 0, 0, 0
    pos = []
    for g in glyphs:
        if x + g[3] + pad > atlas_w:
            x, y, row = 0, y + row + pad, 0
        pos.append((x, y))
        x += g[3] + pad
        row = max(row, g[4])
    atlas_h = 1
    while atlas_h < y + row + pad:
        atlas_h *= 2
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    for g, (px, py) in zip(glyphs, pos):
        if g[6] is not None:
            atlas.paste(Image.new("RGBA", g[6].size, (255, 255, 255, 255)), (px, py), g[6])
    atlas.save(os.path.join(OUT_F, f"{name}.png"))
    lines = [
        f'info face="{name}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
        f"common lineHeight={ascent + descent} base={ascent} scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(glyphs)}",
    ]
    for g, (px, py) in zip(glyphs, pos):
        ch, l, t, w, h, adv, _ = g
        lines.append(f"char id={ord(ch)} x={px} y={py} width={w} height={h} xoffset={l} yoffset={t} xadvance={adv} page=0 chnl=15")
    with open(os.path.join(OUT_F, f"{name}.fnt"), "w") as f:
        f.write("\n".join(lines) + "\n")


LABEL_CHARS = "".join(chr(c) for c in range(32, 127)) + "°ÁÃÇÉÍÓÚáãçéíóú♥·"
bmfont("barlow_label", BARLOW, 16, LABEL_CHARS)
bmfont("barlow_tape", BARLOW_I, 21, LABEL_CHARS)
bmfont("barlow_hr", BARLOW, 24, LABEL_CHARS)
bmfont("barlow_small", BARLOW, 11, LABEL_CHARS)

with open(os.path.join(OUT_F, "fonts.xml"), "w") as f:
    f.write("<fonts>\n")
    f.write('    <font id="Label" filename="barlow_label.fnt" antialias="true"/>\n')
    f.write('    <font id="Tape" filename="barlow_tape.fnt" antialias="true"/>\n')
    f.write('    <font id="Hr" filename="barlow_hr.fnt" antialias="true"/>\n')
    f.write('    <font id="Small" filename="barlow_small.fnt" antialias="true"/>\n')
    f.write("</fonts>\n")

print("ok", len(entries), "bitmaps")
