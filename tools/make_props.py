"""Vehicles, trees and street furniture, modelled as distance fields with flat palette colours.
Output: assets/props/props.glb, one mesh per prop. COLOR.a is the paint kind:
1 plain, .5 window glass (lights at night), .2 lamp or neon, .35 tintable body paint."""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sdf import *

OUT = os.path.join(os.path.dirname(__file__), '../assets/props')
parts = []


def hexc(c, a=1.0):
    return [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [a]


def flat(v, n, t, crease=.80):
    """Split vertices where the face normal departs from the field normal, so edges stay crisp."""
    p = v[t]
    fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9)
    vn = n[t]
    d = (vn * fn[:, None]).sum(2)
    vn = np.where(d[..., None] > crease, vn, fn[:, None])
    k = np.round(np.concatenate([p.reshape(-1, 3), vn.reshape(-1, 3) * .3], 1), 3)
    _, ix, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    return p.reshape(-1, 3)[ix], vn.reshape(-1, 3)[ix].astype(np.float32), inv.reshape(-1, 3).astype(np.int32)


jobs = []


def prop(*a):
    jobs.append(a)


def make(i):
    name, layers, lo, hi, h, crease = (*jobs[i], .80)[:6]
    V_, N_, C_, T_ = [], [], [], []
    base = 0
    for col, f, tris in layers:
        v, n, t = mesh(f, lo, hi, h, tris, agg=5)
        v, n, t = flat(v, n, t, crease)
        V_.append(v); N_.append(n); T_.append(t + base); C_.append(np.tile(np.array(col, np.float32), (len(v), 1)))
        base += len(v)
    v = np.concatenate(V_)
    print(f'{name:14s} {sum(len(t) for t in T_):6d} tris  {np.round(v.min(0), 2)} {np.round(v.max(0), 2)}', flush=True)
    return {'name': name, 'v': v, 'n': np.concatenate(N_), 't': np.concatenate(T_), 'color': np.concatenate(C_)}


PAINT = hexc('ffffff', .35)
GLASS = hexc('8fd3e0')
DARK = hexc('2b2636')
CHROME = hexc('e9e4d6')
HEAD = hexc('fff3c0', .2)
TAIL = hexc('e8392f', .2)


class Panels:
    """Hand-built panel geometry for vehicles: clean flat faces make clean ink lines."""

    def __init__(self):
        self.P, self.C = [], []

    def tri(self, a, b, c, col, out):
        a, b, c = (np.array(q, float) for q in (a, b, c))
        n = np.cross(b - a, c - a)
        if np.dot(n, (a + b + c) / 3 - np.array(out, float)) < 0:
            b, c = c, b
        self.P.append((a, b, c)); self.C.append(col)

    def poly(self, pts, col, out):
        c = np.mean(pts, 0)
        for i in range(len(pts)):
            self.tri(pts[i - 1], pts[i], c, col, out)

    def loft(self, prof, col, skip=()):
        """prof: closed side profile of (z, y, half width)."""
        o = (0, np.mean([q[1] for q in prof]), np.mean([q[0] for q in prof]))
        for s_ in (-1, 1):
            self.poly([(s_ * w, y, z) for z, y, w in prof], col, o)
        for i in range(len(prof)):
            (z0, y0, w0), (z1, y1, w1) = prof[i - 1], prof[i]
            self.poly([(-w0, y0, z0), (w0, y0, z0), (w1, y1, z1), (-w1, y1, z1)], col, o)
        return o

    def pane(self, pts, col, inset=.86, lift=.012, o=(0, 1, 0)):
        pts = np.array(pts, float); c = pts.mean(0)
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0]); n /= np.linalg.norm(n)
        if np.dot(n, c - np.array(o, float)) < 0:
            n = -n
        self.poly([tuple(c + (q - c) * inset + n * lift) for q in pts], col, tuple(c - n))

    def box(self, c, h, col):
        x, y, z = c; a, b, d = h
        k = [(x + i * a, y + j * b, z + l * d) for i in (-1, 1) for j in (-1, 1) for l in (-1, 1)]
        for f in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
            self.poly([k[i] for i in f], col, c)

    def wheel(self, x, z, r=.36, w=.24, n=12):
        sg = np.sign(x); a = np.linspace(0, 2 * np.pi, n, endpoint=False)
        ring = lambda R, X: [(X, r + np.cos(t) * R, z + np.sin(t) * R) for t in a]
        o = (x - sg * w / 2, r, z)
        out, inn = ring(r, x), ring(r, x - sg * w)
        for i in range(n):
            self.poly([out[i - 1], out[i], inn[i], inn[i - 1]], DARK, o)
        self.poly(out, DARK, o)
        self.poly(ring(r * .58, x + sg * .015), CHROME, o)
        # arch shadow painted on the panel
        arch = [(x - sg * .02, max(r + np.cos(t) * (r + .09), .24), z + np.sin(t) * (r + .09)) for t in np.linspace(-1.75, 1.75, 13)]
        self.poly(arch, DARK, (0, r, z))

    def done(self, name):
        P = np.array(self.P, np.float32); C = np.array(self.C, np.float32)
        fn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); L = np.linalg.norm(fn, axis=1); ok = L > 1e-7
        P, C, fn = P[ok], C[ok], fn[ok] / L[ok][:, None]
        k = np.round(np.concatenate([P.reshape(-1, 3), np.repeat(fn, 3, 0) * .2, np.repeat(C, 3, 0)], 1), 3)
        _, ix, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
        print(f'{name:14s} {len(P):6d} tris')
        built.append({'name': name, 'v': P.reshape(-1, 3)[ix], 'n': np.repeat(fn, 3, 0)[ix].astype(np.float32), 't': inv.reshape(-1, 3), 'color': np.repeat(C, 3, 0)[ix]})


built = []
SEAM = hexc('2b2636')


def car(name, low, cab, wz, paint=PAINT, W=.92, Wc=.80, Wt=.62, pillars=(.12,), front=1, back=None, extra=None, r=.36, roof=None):
    """low: lower body side profile (z, y). cab: cabin (z, y); first and last points sit on the body. Front is -Z."""
    g = Panels()
    zf, zb = min(q[0] for q in low), max(q[0] for q in low)
    wid = lambda z: W - .10 * max(0, (abs(z) - .72 * zb) / (.28 * zb))
    o = g.loft([(z, y, wid(z) - (.05 if y < .4 else 0) - (.03 if y > .85 else 0)) for z, y in low], paint)
    y0, y1 = cab[0][1], max(q[1] for q in cab)
    cw = lambda y: Wc + (Wt - Wc) * (y - y0) / (y1 - y0)
    prof = [(z, y, cw(y)) for z, y in cab]
    co = g.loft(prof, roof or paint)
    for i in range(1, len(prof)):
        (z0, a, w0), (z1, b, w1) = prof[i - 1], prof[i]
        if abs(b - a) > .18:                       # windscreen and rear window
            g.pane([(-w0, a, z0), (w0, a, z0), (w1, b, z1), (-w1, b, z1)], GLASS, .86, o=co)
    # side windows between pillars, following the roof line
    top = lambda z: np.interp(z, [q[0] for q in cab], [q[1] for q in cab])
    cuts = [cab[0][0] + .30, *pillars, cab[-1][0] - .25]
    for s_ in (-1, 1):
        for a, b in zip(cuts, cuts[1:]):
            a, b = a + .05, b - .05
            pts = []
            for z, up in ((a, 0), (b, 0), (b, 1), (a, 1)):
                y = y0 + .07 if not up else max(min(top(z), y1) - .11, y0 + .08)
                pts.append((s_ * cw(y), y, z))
            mid = [q for q in cab if a < q[0] < b]
            if mid:
                pts = pts[:3] + [(s_ * cw(q[1] - .11), q[1] - .11, q[0]) for q in reversed(mid)] + pts[3:]
            g.pane(pts, GLASS, .97, .012, (0, 1, (a + b) / 2))
        for z in pillars:                          # door seams and handles
            g.box((s_ * (wid(z) - .012), (y0 + .34) / 2 + .1, z), (.018, (y0 - .50) / 2, .012), SEAM)
            g.box((s_ * (wid(z) + .004), y0 - .15, z + .17), (.015, .02, .08), CHROME)
    for z in wz:
        for s_ in (-1, 1):
            g.wheel(s_ * (W + .01), z, r)
    yl = .64
    for s_ in (-1, 1):
        g.box((s_ * (W - .30), yl, zf + .02), (.17, .085, .07), HEAD)
        g.box((s_ * (W - .28), yl + .10, zb - .02), (.17, .06, .06), TAIL)
        g.box((s_ * (W + .03), y0 + .08, cab[0][0] + .42), (.07, .06, .05), paint)
    g.box((0, .42, zf + .01), (W - .10, .08, .09), CHROME); g.box((0, .42, zb - .01), (W - .10, .08, .09), CHROME)
    g.box((0, yl, zf + .035), (.34, .07, .05), DARK)
    if extra:
        extra(g)
    g.done(name)


sedan_low = [(-2.22, .28), (-2.30, .60), (-2.15, .78), (-1.0, .92), (1.35, .96), (2.12, .90), (2.28, .62), (2.20, .28)]
sedan_cab = [(-1.12, .90), (-.40, 1.42), (.72, 1.44), (1.52, .95)]
car('sedan', sedan_low, sedan_cab, (-1.42, 1.38))


def taxi(g):
    g.box((0, 1.52, .15), (.32, .10, .11), hexc('fff3c0', .2))
    for s_ in (-1, 1):
        for i in range(12):
            g.box((s_ * .925, .74 + (i % 2) * .08, -.95 + i * .17), (.012, .04, .085), DARK)


def police(g):
    g.box((-.24, 1.51, .15), (.22, .08, .13), hexc('e8392f', .2)); g.box((.24, 1.51, .15), (.22, .08, .13), hexc('2f7fe0', .2))
    for s_ in (-1, 1):
        g.box((s_ * .918, .68, .12), (.014, .17, .92), hexc('22345c'))


car('taxi', sedan_low, sedan_cab, (-1.42, 1.38), paint=hexc('ffbe1a'), extra=taxi)
car('police', sedan_low, sedan_cab, (-1.42, 1.38), paint=hexc('f2eee2'), extra=police, roof=hexc('f2eee2'))
car('coupe', [(-2.3, .26), (-2.38, .52), (-2.05, .70), (-.8, .86), (1.3, .94), (2.2, .96), (2.32, .62), (2.2, .26)], [(-.80, .85), (.05, 1.28), (.80, 1.28), (1.95, .95)], (-1.5, 1.42), pillars=(.70,), W=.95)
van_low = [(-2.55, .30), (-2.62, .78), (-2.42, 1.0), (-1.95, 1.12), (2.60, 1.14), (2.62, .30)]
van_cab = [(-2.0, 1.10), (-1.45, 2.05), (2.50, 2.12), (2.60, 1.13)]
car('van', van_low, van_cab, (-1.70, 1.62), W=1.0, Wc=.94, Wt=.84, pillars=(-.55,), extra=lambda g: [g.box((s_ * .90, 1.60, 1.0), (.045, .34, 1.45), PAINT) for s_ in (-1, 1)])


def amb(g):
    g.box((0, 2.18, -1.0), (.62, .08, .14), hexc('e8392f', .2))
    for s_ in (-1, 1):
        g.box((s_ * .91, 1.60, 1.0), (.045, .36, 1.45), hexc('f7f2e6'))
        g.box((s_ * .965, 1.62, 1.0), (.012, .08, .26), hexc('e0452f')); g.box((s_ * .965, 1.62, 1.0), (.012, .26, .08), hexc('e0452f'))
        g.box((s_ * 1.0, .92, .0), (.014, .09, 2.35), hexc('e0452f'))


car('ambulance', van_low, van_cab, (-1.70, 1.62), W=1.0, Wc=.94, Wt=.84, pillars=(-.55,), paint=hexc('f7f2e6'), extra=amb)


def bus():
    g = Panels(); W = 1.24; teal = hexc('2f8f8a'); cream = hexc('f7e7c4')
    prof = [(-5.40, .36, W - .04), (-5.50, 1.30, W), (-5.30, 2.80, W - .04), (-5.05, 2.98, W - .14), (5.30, 2.98, W - .14), (5.45, 2.80, W - .04), (5.45, .36, W - .04)]
    o = g.loft(prof, teal)
    g.pane([(-1.1, 1.36, -5.50), (1.1, 1.36, -5.50), (1.06, 2.50, -5.34), (-1.06, 2.50, -5.34)], GLASS, .97, .02, (0, 1.6, 0))
    g.box((0, 2.68, -5.33), (.78, .12, .04), hexc('ffc23a', .2))
    g.box((0, 1.95, 5.45), (.86, .38, .015), GLASS)
    for s_ in (-1, 1):
        for i in range(8):
            z = -4.35 + i * 1.22
            if s_ > 0 and i in (0, 4):             # doors on the kerb side
                g.box((s_ * W, 1.48, z), (.02, 1.02, .50), GLASS); g.box((s_ * (W + .012), 1.48, z), (.016, 1.02, .02), DARK)
            else:
                g.box((s_ * W, 2.08, z), (.02, .42, .53), GLASS)
        g.box((s_ * W, 1.42, .2) if s_ < 0 else (s_ * W, 1.42, 3.1), (.014, .08, 5.1) if s_ < 0 else (.014, .08, 2.2), cream)
        if s_ > 0:
            g.box((W, 1.42, -1.7), (.014, .08, 1.7), cream)
        g.box((s_ * .92, .78, -5.47), (.17, .10, .06), HEAD); g.box((s_ * .98, 1.0, 5.45), (.10, .16, .04), TAIL)
        for z in (-3.4, 3.3):
            g.wheel(s_ * (W + .01), z, .48, .3)
    g.box((0, .46, -5.46), (W - .1, .10, .07), DARK); g.box((0, .46, 5.46), (W - .1, .10, .06), DARK)
    g.done('bus')


bus()


# ------------------------------------------------------------------ plants
def blob(seed, c, r, n, sq=.8, br=.55):
    g = np.random.default_rng(seed)
    d = g.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    cs = [np.array(c) + d[i] * np.array([r, r * sq, r]) * g.uniform(.45, .8) for i in range(n)]
    sh = Shape([(0, ell(cs[i], (r * br * g.uniform(.8, 1.15),) * 3)) for i in range(n)] + [(0, ell(c, (r * .75, r * .75 * sq, r * .75)))], k=.05)
    return sh


def tree(name, seed, leaf, top, trunkh, r, sq, n=9):
    g = np.random.default_rng(seed)
    trunk = Shape([(0, rcone((0, -.2, 0), (.08, trunkh, .05), .2, .12)), (0, rcone((.05, trunkh * .7, 0), (r * .5, trunkh + r * .4, .2), .1, .05)), (0, rcone((.05, trunkh * .75, 0), (-r * .5, trunkh + r * .4, -.2), .1, .05))], k=.04)
    crown = blob(seed, (0, trunkh + r * sq * .8, 0), r, n, sq)
    hi = lambda P: crown(P - V(-.25 * r, .22 * r, .1)) + r * .12
    prop(name, [(hexc('6b4634'), trunk, 160), (hexc(leaf), crown, 520), (hexc(top), inter(off(crown, .03), hi), 260)], (-r * 1.8, -.2, -r * 1.8), (r * 1.8, trunkh + r * 2.6, r * 1.8), .13, .3)


tree('tree_a', 3, '2f8f5b', '56b56a', 2.6, 1.9, .85)
tree('tree_b', 5, '2a7d62', '4aa877', 3.2, 1.6, 1.25, 10)
tree('maple_a', 7, 'd9552b', 'f2863a', 2.6, 2.1, .85)
tree('maple_b', 11, 'e0922a', 'f7bf4a', 3.0, 1.9, 1.0)
tree('maple_c', 13, 'b03a34', 'd9603f', 2.4, 1.8, .9)


def pine(name, H, R, tiers, c1, c2):
    fs = [lambda P, y=1.2 + i * (H - 1.8) / tiers, r=R * (1 - i / (tiers + .6)), hh=(H - 1.8) / tiers * 1.75:
          np.maximum((np.hypot(P[:, 0], P[:, 2]) - r * (1 - (P[:, 1] - y) / hh) * (1 + .10 * np.sin(np.arctan2(P[:, 2], P[:, 0]) * 7 + y))) * .75, y - P[:, 1] + .10 * np.hypot(P[:, 0], P[:, 2])) for i in range(tiers)]
    f = union(*fs)
    prop(name, [(hexc('5a3a2e'), cyl((0, .7, 0), 'y', .17, .9), 40), (hexc(c1), f, 560), (hexc(c2), inter(off(f, .035), plane((1, -.35, .4), -.05)), 300)], (-R - .4, -.2, -R - .4), (R + .4, H + .6, R + .4), .12, .3)


pine('pine_a', 8.5, 1.9, 4, '1f5d50', '3a8a6a')
pine('pine_b', 6.0, 1.5, 3, '26695a', '459a78')
prop('bush', [(hexc('2f8f5b'), blob(21, (0, .45, 0), .62, 7, .7), 300)], (-1.3, -.1, -1.3), (1.3, 1.4, 1.3), .08, .3)
prop('rock', [(hexc('8d8794'), Shape([(0, box((0, .25, 0), (.8, .5, .6), .12, rot(8, 20, 6))), (0, box((.5, .15, .4), (.45, .35, .4), .1, rot(-10, 50, 12)))], k=.05), 160)], (-1.6, -.4, -1.6), (1.6, 1.3, 1.6), .08)

# ------------------------------------------------------------------ street furniture
INK = '3b3550'
prop('lamp', [(hexc(INK), union(cyl((0, 2.7, 0), 'y', .065, 2.7, .02), cyl((0, .25, 0), 'y', .15, .28, .04), rcone((0, 5.3, 0), (0, 5.75, -.9), .05), rcone((0, 5.75, -.9), (0, 5.72, -1.5), .05), cyl((0, 5.72, -1.62), 'y', .30, .05, .03)), 420),
               (hexc('fff0b0', .2), ell((0, 5.62, -1.62), (.22, .12, .22)), 60)], (-.5, -.05, -2.1), (.5, 6.1, .4), .045)
# traffic lights: three lamps a side, looking up and down the street. Paint kind .12 is a lamp that works.
def heads(f): return union(*[f(z) for z in (-4.1, -2.2)])
def lamps(y): return heads(lambda z: union(*[cyl((s * .185, y, z), 'x', .115, .018) for s in (-1, 1)]))
prop('signal', [(hexc(INK), union(cyl((0, 2.6, 0), 'y', .08, 2.6, .02), cyl((0, .22, 0), 'y', .16, .24, .04), rcone((0, 5.1, 0), (0, 5.42, -4.4), .06, .05), heads(lambda z: box((0, 4.72, z), (.05, .62, .29), .03))), 420),
                (hexc('f2b632'), heads(lambda z: union(box((0, 4.72, z), (.17, .52, .19), .03), *[box((s * .27, 4.72 + k * .33 + .13, z), (.10, .018, .14)) for s in (-1, 1) for k in (-1, 0, 1)])), 420),
                (hexc('ff3b2f', .12), lamps(5.05), 90), (hexc('ffc02a', .12), lamps(4.72), 90), (hexc('2fe08a', .12), lamps(4.39), 90)], (-.5, -.05, -4.8), (.5, 5.7, .4), .042)
prop('hydrant', [(hexc('e0452f'), union(cyl((0, .32, 0), 'y', .13, .32, .03), ell((0, .64, 0), (.14, .13, .14)), cyl((0, .45, 0), 'x', .07, .22, .02), cyl((0, .45, -.1), 'z', .08, .12, .02), cyl((0, .04, 0), 'y', .19, .05, .01)), 420)], (-.4, -.05, -.4), (.4, .9, .4), .022)
prop('mailbox', [(hexc('2f5fae'), union(box((0, .72, 0), (.27, .38, .24), .04), cyl((0, 1.06, 0), 'x', .24, .27, .03)), 180), (hexc(INK), union(*[box((x, .17, z), (.03, .2, .03)) for x in (-.2, .2) for z in (-.17, .17)], box((0, 1.1, -.2), (.18, .03, .08))), 90)], (-.5, -.05, -.5), (.5, 1.5, .5), .028)
prop('bench', [(hexc('b5713f'), union(*[box((0, .46, -.2 + i * .13), (.85, .025, .05), .01) for i in range(4)], *[box((0, .62 + i * .14, .27 + i * .03), (.85, .05, .02), .01) for i in range(3)]), 220), (hexc(INK), union(*[box((x, .24, 0), (.03, .24, .22), .01) for x in (-.65, .65)], *[box((x, .66, .30), (.03, .26, .03), .01) for x in (-.65, .65)]), 120)], (-1, -.05, -.4), (1, 1.1, .5), .026)
prop('trash', [(hexc('3f8f7a'), cyl((0, .45, 0), 'y', .27, .45, .04), 90), (hexc(INK), cyl((0, .93, 0), 'y', .3, .06, .03), 70)], (-.4, -.05, -.4), (.4, 1.1, .4), .03)
prop('newsbox', [(hexc('e0452f'), union(box((0, .78, 0), (.25, .34, .2), .03), box((0, .2, 0), (.06, .3, .06))), 90), (hexc('f7f2e6'), box((0, .84, -.2), (.18, .18, .02)), 14), (hexc('ffc23a'), box((0, 1.17, 0), (.25, .06, .2), .01), 30)], (-.4, -.1, -.4), (.4, 1.4, .4), .026)
prop('cone', [(hexc('f2703a'), union(rcone((0, .04, 0), (0, .62, 0), .17, .035), box((0, .03, 0), (.22, .03, .22), .01)), 130), (hexc('f7f2e6'), inter(off(rcone((0, .04, 0), (0, .62, 0), .17, .035), .008), box((0, .36, 0), (.3, .06, .3))), 60)], (-.3, -.05, -.3), (.3, .75, .3), .02)


def tank():
    legs = union(*[rcone((x * 1.15, 0, z * 1.15), (x * .95, 2.6, z * .95), .09) for x in (-1, 1) for z in (-1, 1)], box((0, 1.3, 1.02), (1, .06, .05)), box((0, 1.3, -1.02), (1, .06, .05)), box((1.02, 1.3, 0), (.05, .06, 1)), box((-1.02, 1.3, 0), (.05, .06, 1)), cyl((0, 2.65, 0), 'y', 1.65, .08))
    barrel = cyl((0, 4.1, 0), 'y', 1.5, 1.45)
    hoops = union(*[cyl((0, y, 0), 'y', 1.545, .05) for y in (3.0, 3.8, 4.6, 5.3)])
    roof = lambda P: np.maximum((np.hypot(P[:, 0], P[:, 2]) - 1.7 * (1 - (P[:, 1] - 5.5) / 1.2)) * .6, 5.5 - P[:, 1])
    prop('tank', [(hexc('a8683f'), barrel, 200), (hexc(INK), union(legs, hoops), 700), (hexc('5b5470'), roof, 120)], (-1.9, -.1, -1.9), (1.9, 6.9, 1.9), .07)


tank()


# ------------------------------------------------------------------ the raven
def raven():
    body = Shape([(0, rcone((0, 1.02, .05), (0, .70, .42), .30, .20)), (0, rcone((0, 1.05, 0), (0, 1.42, -.20), .24, .17)), (0, ell((0, 1.50, -.28), (.19, .19, .23))), (0, rcone((0, .62, .5), (0, .40, 1.0), .13, .05)), (0, ell((0, .92, -.1), (.27, .32, .24)))], k=.05)
    wing = mirror(Shape([(0, ell((.27, .95, .12), (.09, .30, .26), rot(28, 0, 8))), (0, rcone((.27, .82, .25), (.12, .50, .85), .10, .03))], k=.04))
    beak = Shape([(0, rcone((0, 1.50, -.45), (0, 1.42, -.80), .085, .02)), (0, rcone((0, 1.54, -.40), (0, 1.47, -.72), .07, .03))], k=.02)
    legs = mirror(union(rcone((.11, .62, .1), (.12, .08, .02), .035, .028), *[rcone((.12, .05, .02), (.12 + dx, .03, dz), .03, .015) for dx, dz in ((-.07, -.2), (.03, -.23), (.11, -.18), (0, .17))]))
    eye = mirror(ell((.15, 1.55, -.38), (.045, .045, .045)))
    tuft = union(*[rcone((x, 1.62, -.22), (x * 1.6, 1.80 - abs(x), .06), .05, .008) for x in (-.07, 0, .07)])
    prop('raven', [(hexc('2a2740'), union(body, tuft), 900), (hexc('3d4a78'), wing, 420), (hexc('f0a63a'), beak, 160), (hexc('4a4460'), legs, 260), (hexc('ffd35c', .2), eye, 60)], (-.6, -.05, -.95), (.6, 1.9, 1.15), .032, .5)


raven()


def star():
    p = []
    for i in range(10):
        r = 1.0 if i % 2 == 0 else .42
        a = np.pi / 2 + i * np.pi / 5
        p.append((np.cos(a) * r, np.sin(a) * r))
    f = poly2d(p, (0, 1))
    prop('star', [(hexc('ffce3a', .2), inter(f, box((0, 0, 0), (2, 2, .16))), 60), (hexc('c8402f'), inter(off(f, .13), box((0, 0, 0), (2, 2, .10))), 60)], (-1.4, -1.4, -.4), (1.4, 1.4, .4), .035)


star()
prop('siren', [(hexc('e8392f', .2), union(cyl((0, .12, 0), 'y', .14, .12, .04)), 80)], (-.3, -.05, -.3), (.3, .4, .3), .03)
prop('cashbag', [(hexc('c9b48a'), Shape([(0, ell((0, .26, 0), (.25, .27, .21))), (0, cyl((0, .53, 0), 'y', .07, .05)), (0, ell((0, .62, 0), (.13, .06, .12)))], k=.04), 320), (hexc('3f7a4a'), union(box((0, .26, -.2), (.03, .13, .05)), box((0, .33, -.2), (.08, .025, .05)), box((0, .19, -.2), (.08, .025, .05))), 60)], (-.4, -.05, -.4), (.4, .8, .4), .025, .5)
prop('paper', [(hexc('f4ecd8'), box((0, .012, 0), (.17, .012, .23), .003), 20), (hexc('3b3550'), union(box((0, .025, -.15), (.13, .003, .035)), box((-.06, .025, .02), (.06, .003, .1))), 24)], (-.25, -.03, -.3), (.25, .06, .3), .008)
prop('camera', [(hexc('2a2533'), box((0, 0, 0), (.075, .05, .03), .01), 60), (hexc('8d8794'), cyl((0, 0, -.05), 'z', .035, .03, .005), 60)], (-.12, -.1, -.12), (.12, .1, .08), .009)

# rowing boat and mill wheel for the lake town
hull = lambda P: np.maximum(np.hypot(P[:, 0] / .75, (P[:, 1] - .62) / .62) * .7 - .7 * (1 - (np.abs(P[:, 2]) / 2.1) ** 2.4).clip(0, 1), P[:, 1] - .55)
prop('boat', [(hexc('b03a34'), sub(hull, lambda P: hull(P) + .07 if False else np.maximum(hull(P * V(1.12, 1.0, 1.05)) + .02, .14 - P[:, 1])), 420), (hexc('e9d3a6'), union(box((0, .42, -.6), (.6, .03, .13)), box((0, .42, .7), (.58, .03, .13))), 60)], (-1, -.1, -2.3), (1, .7, 2.3), .06, .4)
wheel = union(torus((0, 0, -.45), 'z', 2.6, .11), torus((0, 0, .45), 'z', 2.6, .11), cyl((0, 0, 0), 'z', .22, .75),
              *[inter(box((0, 0, z), (2.6, .07, .07), 0, rot(0, 0, a)), box((0, 0, 0), (3, 3, 3))) for a in range(0, 180, 30) for z in (-.45, .45)])
paddles = union(*[box((np.cos(np.radians(a)) * 2.55, np.sin(np.radians(a)) * 2.55, 0), (.34, .04, .45), 0, rot(0, 0, a)) for a in range(0, 360, 20)])
prop('millwheel', [(hexc('6b4634'), wheel, 1300), (hexc('a8683f'), paddles, 420)], (-3.1, -3.1, -.9), (3.1, 3.1, .9), .07)

import multiprocessing
with multiprocessing.get_context('fork').Pool(4) as pool:
    parts = built + pool.map(make, range(len(jobs)), 1)
os.makedirs(OUT, exist_ok=True)
write_glb(os.path.join(OUT, 'props.glb'), parts)
print(len(parts), 'props', sum(len(p['t']) for p in parts), 'tris', os.path.getsize(os.path.join(OUT, 'props.glb')) // 1024, 'KB')
