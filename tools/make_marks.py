"""Flat printed marks: the Tamarack Ravens crest, the banner, the Highrise tower emblem and the app icon."""
import math
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures')
S = 4
INK, CREAM, GOLD, NAVY, RUST = '#26202f', '#fff3dc', '#f2b632', '#2a2f5a', '#c8502f'


def raven(d, cx, cy, k, body=INK, line=CREAM):
    """Raven in profile, wings up, drawn from a handful of angular polygons."""
    P = lambda pts: [(cx + x * k, cy + y * k) for x, y in pts]
    d.polygon(P([(-10, 30), (-26, 64), (-12, 56), (-8, 74), (2, 56), (12, 66), (12, 34)]), fill=body)                 # tail
    d.polygon(P([(-16, -8), (-34, -26), (-30, -20), (-62, -44), (-52, -28), (-86, -44), (-68, -20), (-92, -22), (-66, 0), (-84, 6), (-50, 18), (-62, 28), (-20, 30)]), fill=body)
    d.polygon(P([(16, -4), (34, -24), (30, -16), (64, -44), (52, -24), (88, -40), (68, -16), (92, -14), (64, 4), (82, 12), (48, 20), (58, 32), (18, 30)]), fill=body)
    d.polygon(P([(-20, 0), (-8, -26), (10, -26), (22, 4), (16, 36), (0, 48), (-16, 36)]), fill=body)                  # body
    d.polygon(P([(-12, -22), (-14, -44), (-2, -58), (14, -56), (24, -46), (48, -36), (22, -34), (12, -20)]), fill=body)  # head, beak right
    d.polygon(P([(22, -47), (50, -36), (21, -36)]), fill=GOLD)
    d.ellipse([cx + 8 * k, cy - 48 * k, cx + 14 * k, cy - 42 * k], fill=GOLD)
    for s in (-1, 1):
        for i in range(3):
            d.line(P([(s * (24 + i * 13), 2 - i * 5), (s * (46 + i * 12), -12 - i * 7)]), fill=line, width=max(int(1.6 * k), 1))
    for i in range(3):
        d.line(P([(-8, 4 + i * 9), (0, 10 + i * 9), (8, 4 + i * 9)]), fill=line, width=max(int(1.8 * k), 1))


def crest():
    n = 512 * S; im = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    c = n / 2
    for r, col in ((.49, INK), (.47, GOLD), (.41, INK), (.395, RUST)):
        d.ellipse([c - n * r, c - n * r, c + n * r, c + n * r], fill=col)
    for i in range(14):
        a = i * math.tau / 14
        d.polygon([(c, c), (c + math.cos(a) * n * .392, c + math.sin(a) * n * .392), (c + math.cos(a + .22) * n * .392, c + math.sin(a + .22) * n * .392)], fill='#d8653a')
    raven(d, c, c, n / 262)
    im.resize((512, 512), Image.LANCZOS).save(os.path.join(D, 'raven_crest.png'))


def banner(font):
    w, h = 256 * S, 640 * S; im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(0, 0), (w, 0), (w, h * .97), (w / 2, h * .86), (0, h * .97)], fill=INK)
    m = 9 * S
    d.polygon([(m, m), (w - m, m), (w - m, h * .97 - m * 1.6), (w / 2, h * .86 - m), (m, h * .97 - m * 1.6)], fill=RUST)
    d.rectangle([m, h * .52, w - m, h * .545], fill=GOLD)
    raven(d, w / 2, h * .29, w / 205)
    f = ImageFont.truetype(font, int(58 * S))
    for t, y in (('GO', .60), ('RAVENS', .70)):
        b = d.textbbox((0, 0), t, font=f)
        d.text(((w - b[2]) / 2, h * y - b[1] * .5), t, font=f, fill=CREAM)
    im.resize((256, 640), Image.LANCZOS).save(os.path.join(D, 'raven_banner.png'))


def tower(d, cx, cy, k, col):
    """The stepped tower on the hero's chest."""
    for w, y0, y1 in ((66, 34, 60), (46, 2, 30), (26, -30, -2), (8, -62, -34)):
        d.polygon([(cx - w * k, cy + y1 * k), (cx + w * k, cy + y1 * k), (cx + (w - 7) * k, cy + y0 * k), (cx - (w - 7) * k, cy + y0 * k)], fill=col)


def icon():
    n = 256 * S; im = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im); c = n / 2
    d.rounded_rectangle([0, 0, n - 1, n - 1], n * .2, fill=INK)
    d.rounded_rectangle([n * .035, n * .035, n * .965, n * .965], n * .17, fill=GOLD)
    for i in range(16):
        a = i * math.tau / 16
        d.polygon([(c, c * 1.05), (c + math.cos(a) * n * .66, c * 1.05 + math.sin(a) * n * .66), (c + math.cos(a + .19) * n * .66, c * 1.05 + math.sin(a + .19) * n * .66)], fill='#f7cb5c')
    mask = Image.new('L', (n, n), 0); ImageDraw.Draw(mask).rounded_rectangle([n * .035, n * .035, n * .965, n * .965], n * .17, fill=255)
    base = Image.new('RGBA', (n, n), (0, 0, 0, 0)); bd = ImageDraw.Draw(base); bd.rounded_rectangle([0, 0, n - 1, n - 1], n * .2, fill=INK)
    base.paste(im, (0, 0), mask); d = ImageDraw.Draw(base)
    tower(d, c + n * .018, c + n * .018, n / 170, INK); tower(d, c, c, n / 170, '#0f5c63')
    base.resize((256, 256), Image.LANCZOS).save(os.path.join(D, '..', '..', 'icon.png'))
    e = Image.new('RGBA', (n, n), (0, 0, 0, 0)); tower(ImageDraw.Draw(e), c, c, n / 140, '#ffffff'); e.resize((128, 128), Image.LANCZOS).save(os.path.join(D, 'emblem.png'))


if __name__ == '__main__':
    import sys
    os.makedirs(D, exist_ok=True)
    crest(); banner(sys.argv[1]); icon()
