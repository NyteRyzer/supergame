"""Draws the comic face atlas: 5 expressions across, 4 styles down. Transparent, laid over skin."""
import os
import numpy as np
from PIL import Image, ImageDraw

N, SS = 320, 3
EXPR = ['neutral', 'happy', 'angry', 'scared', 'closed']
STYLE = ['masc', 'fem', 'mask', 'thug']
INK = (24, 18, 34, 255)


def bez(p, n=24):
    p = [np.array(q, float) for q in p]
    t = np.linspace(0, 1, n)[:, None]
    if len(p) == 3:
        return (1 - t) ** 2 * p[0] + 2 * (1 - t) * t * p[1] + t ** 2 * p[2]
    return (1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t ** 2 * p[2] + t ** 3 * p[3]


def cell(style, ex):
    M = N * SS
    im = Image.new('RGBA', (M, M), (60, 30, 40, 0))
    d = ImageDraw.Draw(im)
    T = lambda pts: [((x / .22 + .5) * M, (1 - (y - 1.515) / .22) * M) for x, y in pts]
    k = M / .22

    def poly(pts, c):
        d.polygon(T(pts), fill=c)

    def stroke(pts, w0, w1=None, c=INK):
        """Brush stroke that swells in the middle, like an inked line."""
        w1 = w0 * .3 if w1 is None else w1
        q = T(pts)
        for i, (x, y) in enumerate(q):
            s = i / (len(q) - 1)
            r = (w1 + (w0 - w1) * np.sin(np.pi * s) ** .7) * k / 2
            d.ellipse([x - r, y - r, x + r, y + r], fill=c)

    fem, thug, mask = style == 'fem', style == 'thug', style == 'mask'
    for s in (1, -1):
        cx, cy = .034 * s, 1.6555
        w, h = (.0165, .0125 if fem else .0102)
        if ex == 'scared':
            h *= 1.35
        if ex == 'angry':
            h *= .78
        if ex == 'happy':
            h *= .92
        inn, outr = cx - w * s, cx + w * s
        up = bez([(inn, cy - .002), (cx - .006 * s, cy + h * 1.55), (cx + .012 * s, cy + h * 1.5), (outr, cy + .0035)], 40)
        lo = bez([(outr, cy + .0035), (cx + .006 * s, cy - h * 1.0), (cx - .008 * s, cy - h * .95), (inn, cy - .002)], 40)
        if ex == 'angry':
            up[:, 1] = np.minimum(up[:, 1], cy + .001 + (up[:, 0] - inn) * s * .28)
        if ex == 'closed':
            stroke(bez([(inn, cy + .001), (cx, cy - .0085), (outr, cy + .002)], 60), .0034)
        elif mask:
            poly(np.concatenate([up, lo]), (244, 250, 252, 255))
            stroke(up, .0030)
            stroke(lo, .0016)
        else:
            poly(np.concatenate([up, lo]), (250, 248, 242, 255))
            r = .0076 if fem else .0066
            if ex == 'scared':
                r *= .72
            # iris clipped to the eye shape
            lay = Image.new('RGBA', im.size, (0, 0, 0, 0))
            ld = ImageDraw.Draw(lay)
            ic = T([(cx - .001 * s, cy + .0015)])[0]
            for rr, col in ((r, INK), (r * .78, (92, 58, 40, 255)), (r * .46, INK)):
                ld.ellipse([ic[0] - rr * k, ic[1] - rr * k, ic[0] + rr * k, ic[1] + rr * k], fill=col)
            g = T([(cx + .0018, cy + .0045)])[0]
            ld.ellipse([g[0] - .0019 * k, g[1] - .0019 * k, g[0] + .0019 * k, g[1] + .0019 * k], fill=(255, 255, 255, 255))
            mk = Image.new('L', im.size, 0)
            ImageDraw.Draw(mk).polygon(T(np.concatenate([up, lo])), fill=255)
            im.paste(lay, (0, 0), Image.composite(lay.split()[3], Image.new('L', im.size, 0), mk))
            d = ImageDraw.Draw(im)
            stroke(up, .0046 if fem else .0040, .0018)
            stroke(lo[8:-8], .0012)
            if fem:
                for a, b in ((.0, .0075), (.004, .0055)):
                    stroke([(outr - a * s, cy + .004 + a * .9), (outr + (.006 - a) * s, cy + .004 + b)], .0022, .001)
        if not mask:
            # brows
            by = 1.6765 if not fem else 1.6785
            tilt = {'neutral': .001, 'happy': .001, 'angry': .0085, 'scared': -.0075, 'closed': 0}[ex]
            lift = {'neutral': 0, 'happy': .0035, 'angry': -.0045, 'scared': .0075, 'closed': 0}[ex]
            th = .0058 if not fem else .0036
            if thug:
                th = .0085
            a = (cx - .0175 * s, by + lift - tilt)
            m = (cx + .002 * s, by + lift + .0065)
            e = (cx + .022 * s, by + lift + tilt * .9 - .001)
            stroke(bez([a, m, e], 60), th, th * .35, (40, 26, 28, 255))
    # nose shadow
    stroke(bez([(.012, 1.622), (.014, 1.6135), (.003, 1.6085)], 30), .0024)
    # mouth
    my = 1.5752
    lip = (150, 52, 58, 255) if fem else (120, 58, 54, 255)
    if ex in ('neutral', 'closed'):
        stroke(bez([(-.017, my + .001), (0, my - .0025), (.019, my + .002)], 60), .0030)
        if fem:
            poly(np.concatenate([bez([(-.012, my), (-.004, my + .006), (0, my + .0032)]), bez([(0, my + .0032), (.004, my + .006), (.013, my)]), bez([(.013, my), (0, my - .0075), (-.012, my)])]), lip)
            stroke(bez([(-.015, my + .0005), (0, my - .0015), (.016, my + .001)], 60), .0024)
        else:
            stroke(bez([(-.007, my - .0095), (0, my - .0112), (.007, my - .0095)], 30), .0019)
    elif ex == 'happy':
        up = bez([(-.024, my + .005), (0, my - .001), (.025, my + .006)], 40)
        lo = bez([(.025, my + .006), (.002, my - .024), (-.024, my + .005)], 40)
        poly(np.concatenate([up, lo]), (96, 24, 36, 255))
        t = bez([(.022, my + .004), (0, my - .008), (-.021, my + .003)], 40)
        poly(np.concatenate([up, t]), (255, 253, 246, 255))
        stroke(up, .0030)
        stroke(lo, .0026)
    elif ex == 'angry':
        pts = [(-.021, my - .003), (-.018, my + .0055), (.019, my + .006), (.022, my - .0025), (.017, my - .0085), (-.017, my - .009)]
        poly(pts, (255, 253, 246, 255))
        stroke([p for a, b in zip(pts, pts[1:] + pts[:1]) for p in bez([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 12)], .0026, .0024)
        stroke(bez([(-.019, my - .0015), (0, my - .003), (.020, my - .001)], 40), .0016)
        for x in (-.010, 0, .010):
            stroke([(x, my + .005), (x, my - .008)], .0010, .0009)
    else:
        q = np.linspace(0, 2 * np.pi, 50)
        o = np.stack([np.cos(q) * .0105, my - .003 + np.sin(q) * .0125], 1)
        poly(o, (96, 24, 36, 255))
        stroke(o, .0028, .0026)
    if thug:
        rng = np.random.default_rng(4)
        for _ in range(150):
            a = rng.uniform(-1, 1)
            x, y = a * .046, 1.536 + abs(a) ** 2 * .036 + rng.uniform(-.004, .020)
            if abs(x) < .026 and my - .013 < y < my + .008:
                continue
            stroke([(x, y), (x + .0008, y - .0022)], .0011, .0009, (60, 42, 48, 200))
    if fem or ex == 'happy':
        for s in (1, -1):
            for i in range(3):
                x = (.046 + i * .0045) * s
                stroke([(x, 1.622), (x - .003 * s, 1.6155)], .0012, .0009, (170, 70, 70, 170))
    return im.resize((N, N), Image.LANCZOS)


atlas = Image.new('RGBA', (N * 5, N * 4), (0, 0, 0, 0))
for j, st in enumerate(STYLE):
    for i, e in enumerate(EXPR):
        atlas.paste(cell(st, e), (i * N, j * N))
p = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures', 'faces.png')
atlas.save(p, optimize=True)
print(p, os.path.getsize(p))
