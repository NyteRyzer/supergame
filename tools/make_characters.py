"""Builds every character part around the CC0 Quaternius base bodies.

The base meshes become distance fields; original clothes, hero suits, masks and hair are cut
against those fields, meshed, and skinned with the kit's own weights.

    python3 tools/make_characters.py            # all bodies
    python3 tools/make_characters.py hm tee     # one part, for quick iteration
"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy import ndimage

import kit
from kit import BONES, PARENT, BaseBody, Gltf, FLIP
from sdf import *

OUT = os.path.join(kit.HERE, '..', 'assets', 'characters')
#            base      limb/torso growth, belly
BODIES = {'hm': ('Male', 0.0, 0), 'hf': ('Female', 0.0, 0), 'cm': ('Male', -.014, 0), 'cf': ('Female', -.005, 0), 'big': ('Male', .020, 1)}
MAP = {  # design heights -> body heights
    'Male': ([0, .075, .495, .915, .95, 1.07, 1.20, 1.33, 1.415, 1.475, 1.535, 1.62], [0, .075, .542, .93, .965, 1.10, 1.235, 1.385, 1.455, 1.518, 1.572, 1.66]),
    'Female': ([0, .075, .495, .915, .95, 1.07, 1.20, 1.33, 1.415, 1.475, 1.535, 1.62], [0, .070, .535, .905, .94, 1.085, 1.20, 1.325, 1.405, 1.472, 1.528, 1.62])}
_cache = {}


class Body:
    def __init__(s, name):
        sex, s.grow, s.belly = BODIES[name]
        if sex not in _cache:
            _cache[sex] = BaseBody(sex)
            _cache[sex].S = ndimage.gaussian_filter(_cache[sex].F, 2.6)
        s.b, s.sex, s.name = _cache[sex], sex, name
        s.J, s.fem = s.b.J, sex == 'Female'
        s.eye = 1.656 if s.fem else 1.699
        s.xs, s.xe, s.xw = (s.J[k][0] for k in ('upperarm_r', 'lowerarm_r', 'hand_r'))
        s.rn = .050 if s.fem else .064
        s.n0, s.n1 = V(0, s.Y(1.44), .046), V(0, s.Y(1.555), .022)

    def Y(s, y):
        return np.interp(y, *MAP[s.sex]).astype(np.float32) if isinstance(y, np.ndarray) else float(np.interp(y, *MAP[s.sex]))

    def _amount(s, P):
        x, y = np.abs(P[:, 0]), P[:, 1]
        k = np.clip((s.Y(1.50) - y) / .08, 0, 1) * np.clip((s.xw - .02 - x) / .08, 0, 1) * np.clip((y - .10) / .15, 0, 1)
        return s.grow * k

    def _eval(s, F, P):
        q = (P - s.b.lo) / s.b.H
        c = np.clip(q, 0, np.array(F.shape) - 1.001)
        d = ndimage.map_coordinates(F, c.T, order=1) + np.linalg.norm(q - c, axis=1) * s.b.H - s._amount(P)
        if s.belly:
            e = ell((0, 1.14, -.045), (.185, .19, .150))(P)
            m = np.minimum(d, e)
            d = m - .02 * np.log(np.exp(-(d - m) / .02) + np.exp(-(e - m) / .02))
        return d

    def __call__(s, P):
        return s._eval(s.b.F, P)

    def soft(s, P):
        """The body with muscle detail blurred away: what cloth hangs on."""
        return s._eval(s.b.S, P) - .004


def build_parts(b):
    Y, J = b.Y, b.J
    T, C = b, b.soft                       # tight, cloth
    X = b.xw + .03
    out = {}
    HB = lambda lo=1.42, hi=2.05, r=.24: ((-r, lo, -.24), (r, hi, .30))
    full = ((-X, -.02, -.30), (X, Y(1.60), .30))
    top = ((-X, Y(.80), -.32), (X, Y(1.62), .30))
    mid = ((-.40, Y(.62), -.32), (.40, Y(1.62), .30))
    low = ((-.32, -.02, -.30), (.32, Y(1.12), .28))

    def put(name, f, bounds, h=.009, tris=1500, bone=None, uv=False):
        out[name] = (f, bounds, h, tris, bone, uv)

    above = lambda y: plane((0, -1, 0), -Y(y))
    below = lambda y: plane((0, 1, 0), Y(y))
    AX = lambda t: b.xs + (b.xe - b.xs) * t if t <= 1 else b.xe + (b.xw - b.xe) * (t - 1)
    arm_to = lambda t: (lambda P: np.abs(P[:, 0]) - AX(t))
    arm_from = lambda t: (lambda P: AX(t) - np.abs(P[:, 0]))
    neckhole = lambda e=0.0: rcone(b.n0 - (b.n1 - b.n0), b.n1 + (b.n1 - b.n0), b.rn + e)
    nohole = lambda e=0.0: (lambda P: np.maximum(np.where(P[:, 1] > Y(1.40), -neckhole(e)(P), -1.0), P[:, 1] - Y(1.492) - .10 * P[:, 2]))
    scoop = ell((0, Y(1.50), -.035), (b.rn + .012, .055, .075))
    noscoop = lambda P: -scoop(P)
    front, back = plane((0, 0, 1), .02), plane((0, 0, -1), -.02)
    torso = lambda t=.0: arm_to(t)

    # ---------------------------------------------------------------- skin
    put('head', inter(T, above(1.455)), HB(Y(1.44), 1.86, .16), .0062, 2200, uv=True)
    put('arms', inter(T, arm_from(-.42), above(1.20), arm_to(2.1)), top, .009, 1000)
    put('legs', inter(T, below(1.0), above(.05)), low, .010, 1200)
    put('midriff', inter(T, below(1.44), above(.95), arm_to(.1)), mid, .010, 900)

    # ---------------------------------------------------------------- everyday clothes
    put('tee', inter(off(C, .010), arm_to(.62), above(.90), nohole(.004), noscoop), top, .009, 1500)
    hole = poly2d([(b.xs * .80, Y(1.60)), (b.xs * .74, Y(1.40)), (b.xs * .98, Y(1.28)), (.6, Y(1.26)), (.6, Y(1.60))])
    put('tank', inter(off(C, .008), arm_to(.3), above(.90), nohole(.018), noscoop, lambda P: -mirror(hole)(P)), mid, .008, 1200)
    put('shirt', inter(off(C, .011), arm_to(1.94), above(.89), nohole(.002)), top, .009, 1900)
    ring = lambda y0, y1, r0, r1: inter(sub(rcone(b.n0 * (1 - y0) + b.n1 * y0, b.n0 * (1 - y1) + b.n1 * y1, r0, r1), neckhole(.004)), below(1.545))
    vcut = lambda w: (lambda P: -np.maximum(poly2d([(0, Y(1.43)), (w, Y(1.60)), (-w, Y(1.60))])(P), P[:, 2] - .01))
    put('collar', inter(ring(.12, .55, b.rn + .022, b.rn + .013), vcut(.045)), HB(Y(1.38), Y(1.60), .14), .005, 600, 'spine_03')
    tie = poly2d([(-.014, Y(1.487)), (.014, Y(1.487)), (.011, Y(1.455)), (.028, Y(1.10)), (0, Y(1.055)), (-.028, Y(1.10)), (-.011, Y(1.455))])
    put('tie', inter(off(C, .020), tie, front), mid, .006, 320)
    cuffs = lambda e: inter(off(C, e), arm_to(1.97), arm_from(1.80))
    hood = union(ell((0, Y(1.462), .150), (.118, .066, .060)), inter(torus((0, Y(1.468), .045), 'y', b.rn + .038, .026), plane((0, 0, -1), .06)))
    put('hoodie', union(inter(off(C, .026), arm_to(1.93), above(.875), nohole(.012)), sub(hood, neckhole(.012))), top, .010, 2200)
    pocket = poly2d([(-.105, Y(.925)), (.105, Y(.925)), (.084, Y(1.05)), (-.084, Y(1.05))])
    put('hoodie_trim', union(inter(off(C, .031), above(.866), below(.905), arm_to(.1)), cuffs(.031), inter(off(C, .032), front, pocket)), top, .008, 1000)
    lapel = poly2d([(0, Y(1.02)), (.058, Y(1.52)), (-.058, Y(1.52))])
    openf = poly2d([(-.048, .5), (.048, .5), (.048, Y(1.62)), (-.048, Y(1.62))])
    wedge = lambda f: (lambda P: -np.maximum(f(P), P[:, 2] - .0))
    put('blazer', inter(off(C, .023), arm_to(1.90), above(.845), nohole(.012), wedge(lapel)), top, .009, 2200)
    lp = poly2d([(.010, Y(1.04)), (.068, Y(1.495)), (.112, Y(1.465)), (.086, Y(1.33)), (.100, Y(1.312))])
    put('lapels', inter(off(C, .031), front, mirror(lp)), mid, .006, 700)
    put('jacket', inter(off(C, .030), arm_to(1.93), above(.905), nohole(.012), wedge(openf)), top, .009, 2200)
    put('jacket_trim', union(inter(off(C, .035), above(.898), below(.940), wedge(openf), arm_to(.1)), cuffs(.035), inter(ring(.05, .45, b.rn + .036, b.rn + .028), wedge(openf))), top, .008, 1000)
    tube = mirror(rcone((J['calf_r'][0] + .002, Y(.60), J['calf_r'][2] - .004), (J['foot_r'][0] + .002, .07, J['foot_r'][2] - .020), .083 if not b.fem else .074, .080 if not b.fem else .066))
    cloth = Shape([('pelvis', off(C, .010)), ('pelvis', tube)], .016)
    put('jeans', inter(cloth, below(.965), above(.070)), low, .010, 1700)
    put('shorts', inter(Shape([('pelvis', off(C, .018)), ('pelvis', mirror(rcone((.105, Y(.88), .03), (.118, Y(.50), .03), .105, .108)))], .02), below(.965), above(.52)), low, .010, 1000)
    hx = .150 if b.fem else .165
    skirt = Shape([('pelvis', ell((0, Y(.93), .012), (hx * 1.12, .10, .120))), ('pelvis', rcone((0, Y(.86), .02), (0, Y(.62), .02), .150, .205))], .04)
    put('skirt', inter(skirt, below(.965), above(.545)), low, .010, 900)
    foot = lambda e: inter(off(C, e), plane((0, 1, 0), .150))
    toe = mirror(ell((J['ball_r'][0], .040, J['ball_r'][2] - .030), (.050, .044, .068)))
    shoes = Shape([('foot_r', foot(.011)), ('foot_r', inter(toe, plane((0, -1, 0), 0)))], .012)
    fb = ((-.24, -.03, -.24), (.24, .20, .24))
    put('shoes', inter(shoes, plane((0, 1, 0), .118), plane((0, -1, 0), -.012)), fb, .007, 1000)
    put('soles', inter(off(shoes, .006), plane((0, 1, 0), .026), plane((0, -1, 0), .010)), fb, .0062, 700)

    # ---------------------------------------------------------------- hero suits
    S = lambda e, *cuts: inter(off(T, e), *cuts)
    put('suit', S(.003, arm_to(1.98), above(.045), below(1.522)), full, .0078, 7000)
    w = b.xs
    tower = poly2d([(0, Y(.90)), (.050, Y(.90)), (.050, Y(1.08)), (.080, Y(1.08)), (.080, Y(1.19)), (.116, Y(1.19)), (.116, Y(1.29)), (w * .78, Y(1.29)), (w * .78, Y(1.375)), (w * 1.5, Y(1.375)), (w * 1.5, Y(1.62)), (0, Y(1.62))])
    capsleeve = arm_to(.30)
    put('p_tower', S(.0110, mirror(tower), capsleeve, below(1.512)), mid, .0060, 3200)
    side = lambda P: np.abs(P[:, 2] - .030) - .028
    put('p_side', S(.0110, side, mirror(plane((-1, 0, 0), -(J['thigh_r'][0] + .014))), above(.05), below(1.27), arm_to(.05)), low[:1] + ((.34, Y(1.32), .16),), .0072, 1600)
    yoke = poly2d([(0, Y(1.345)), (.055, Y(1.345)), (.055, Y(1.372)), (.125, Y(1.372)), (.125, Y(1.402)), (.7, Y(1.402)), (.7, Y(1.7)), (0, Y(1.7))])
    armpit = lambda P: np.where(np.abs(P[:, 0]) > w * .92, -1, mirror(yoke)(P))
    put('p_yoke', S(.0110, armpit, arm_to(.42), below(1.505), lambda P: np.minimum(mirror(yoke)(P), .06)), top, .0064, 2200)
    ch = []
    for i in range(3):
        y0 = 1.30 - i * .085
        ch.append(poly2d([(0, Y(y0 - .055)), (0, Y(y0 - .022)), (.05, Y(y0 - .022)), (.05, Y(y0 + .008)), (.10, Y(y0 + .008)), (.10, Y(y0 + .038)), (.34, Y(y0 + .038)), (.34, Y(y0 + .008)), (.145, Y(y0 + .008)), (.145, Y(y0 - .025)), (.095, Y(y0 - .025)), (.095, Y(y0 - .055))]))
    put('p_chevron', S(.0110, mirror(union(*ch)), front, arm_to(.0)), mid, .0060, 1700)
    win = []
    for r in range(6):
        for c in range(3):
            if (r, c) in ((0, 2), (4, 0), (2, 1)):
                continue
            x0, y0 = .013 + c * .042, 1.02 + r * .055
            win.append(poly2d([(x0, Y(y0)), (x0 + .027, Y(y0)), (x0 + .027, Y(y0 + .034)), (x0, Y(y0 + .034))]))
    put('p_windows', S(.0110, mirror(union(*win)), front), mid, .0050, 1700)
    # slash: one diagonal band, shoulder to hip
    put('p_slash', S(.0110, poly2d([(-.30, Y(1.60)), (-.06, Y(1.60)), (.24, Y(.95)), (.24, Y(.80)), (.07, Y(.80))]), arm_to(.30), above(.90), below(1.512)), mid, .0062, 1900)
    ey = Y(1.318) if not b.fem else Y(1.372)
    es = 1.2 if not b.fem else .86
    e = lambda pts: poly2d([(px * es, ey + py * es) for px, py in pts])
    emb = e([(-.052, -.045), (.052, -.045), (.052, -.022), (.036, -.022), (.036, .004), (.020, .004), (.020, .034), (.006, .034), (.006, .060), (-.006, .060), (-.006, .034), (-.020, .034), (-.020, .004), (-.036, .004), (-.036, -.022), (-.052, -.022)])
    slit = e([(-.005, -.040), (.005, -.040), (.005, .024), (-.005, .024)])
    put('emblem', S(.0165, emb, lambda P: -slit(P), front), ((-.10, ey - .09, -.26), (.10, ey + .11, .04)), .0040, 1000)
    belt = lambda P: np.abs(P[:, 1] - Y(.975) - .10 * np.abs(P[:, 0]) * (P[:, 2] < 0)) - .020
    put('belt', S(.0165, belt), ((-.32, Y(.86), -.26), (.32, Y(1.09), .24)), .0062, 1000)
    by = Y(.968)
    put('buckle', S(.0245, poly2d([(-.032, by - .022), (.032, by - .022), (.032, by), (.019, by), (.019, by + .022), (-.019, by + .022), (-.019, by), (-.032, by)]), front), ((-.08, by - .06, -.28), (.08, by + .06, .02)), .0045, 240)
    cuff = lambda P: np.where(np.abs(P[:, 2] - .068) < .020, arm_from(1.22)(P), arm_from(1.42)(P))
    put('gauntlets', S(.0125, cuff, arm_to(2.02)), ((-X, Y(1.30), -.06), (X, Y(1.53), .18)), .0062, 1300)
    boot = lambda P: P[:, 1] - np.where((np.abs(P[:, 0]) > J['calf_r'][0] - .022) & (np.abs(P[:, 0]) < J['calf_r'][0] + .022) & (P[:, 2] < .03), Y(.47), Y(.385))
    put('boots', union(S(.0135, boot, plane((0, -1, 0), -.08)), inter(off(shoes, .001), plane((0, -1, 0), -.006), plane((0, 1, 0), .13))), ((-.26, -.02, -.24), (.26, Y(.52), .24)), .0070, 2600)
    put('high_collar', inter(ring(.05, .95, b.rn + .024, b.rn + .024), vcut(.050)), HB(Y(1.38), Y(1.62), .15), .0052, 700, 'spine_03')
    cx, cy_ = w * .66, Y(1.462)
    def clasp(P):
        return np.maximum(off(T, .024)(P), np.abs(np.abs(P[:, 0]) - cx) + np.abs(P[:, 1] - cy_) - .026)
    put('clasps', inter(clasp, front), ((-.24, Y(1.38), -.16), (.24, Y(1.50), .05)), .0048, 300)

    # ---------------------------------------------------------------- masks: laid out around the eyes
    k = .94
    M = lambda pts: poly2d([(x * k, b.eye + (y - 1.6555) * k) for x, y in pts])
    eyes = M([(.015, 1.650), (.031, 1.642), (.053, 1.654), (.056, 1.665), (.036, 1.6715), (.018, 1.664)])
    noeyes = lambda P: -np.maximum(mirror(eyes)(P), P[:, 2])
    dom = M([(0, 1.670), (0, 1.640), (.012, 1.628), (.040, 1.621), (.066, 1.632), (.100, 1.672), (.112, 1.712), (.088, 1.696), (.060, 1.692), (.030, 1.694), (.010, 1.684)])
    Hh = inter(T, above(1.46))
    hb = HB(b.eye - .20, b.eye + .20, .16)
    put('m_domino', inter(off(Hh, .0065), mirror(dom), noeyes, plane((0, 0, 1), .035)), hb, .0042, 1300)
    cowl = M([(0, 1.95), (0, 1.620), (.016, 1.614), (.040, 1.606), (.064, 1.575), (.078, 1.530), (.20, 1.50), (.20, 1.95)])
    put('m_cowl', inter(off(Hh, .010), mirror(cowl), noeyes, lambda P: b.eye - .125 - P[:, 1]), hb, .0055, 2000)
    fin = inter(poly2d([(.02, b.eye + .042), (.17, b.eye + .135), (.105, b.eye + .046), (.150, b.eye + .042), (.06, b.eye + .006)], (2, 1)), lambda P: np.abs(np.abs(P[:, 0]) - .096) - .005)
    put('m_fins', fin, HB(b.eye - .06, b.eye + .20, .16), .0045, 420)
    visor = M([(0, 1.692), (.10, 1.692), (.14, 1.676), (.14, 1.652), (.09, 1.638), (.03, 1.630), (0, 1.636)])
    put('m_visor', inter(off(Hh, .015), mirror(visor), plane((0, 0, 1), .050)), hb, .0048, 800)
    lower = M([(0, 1.636), (.02, 1.634), (.10, 1.648), (.16, 1.648), (.16, 1.50), (.04, 1.44), (0, 1.40)])
    put('m_bandana', inter(off(Hh, .010), mirror(lower), lambda P: b.eye - .165 - P[:, 1]), hb, .0055, 1100)
    slot = M([(-.066, 1.676), (.066, 1.676), (.062, 1.632), (-.062, 1.632)])
    put('m_balaclava', inter(off(Hh, .010), lambda P: -np.maximum(slot(P), P[:, 2]), lambda P: b.eye - .165 - P[:, 1]), hb, .0058, 1900)
    zf = -.098 if not b.fem else -.094
    rim = lambda s: sub(cyl((.034 * k * s, b.eye - .001, zf), 'z', .0245, .004, .002), cyl((.034 * k * s, b.eye - .001, zf), 'z', .0195, .03))
    arm = lambda s: rcone((.057 * s, b.eye + .004, zf + .004), (.090 * s, b.eye + .002, .02), .003)
    put('glasses', union(rim(1), rim(-1), rcone((-.011, b.eye + .004, zf - .001), (.011, b.eye + .004, zf - .001), .003), arm(1), arm(-1)), HB(b.eye - .04, b.eye + .04, .13), .0034, 800)
    cup = lambda s: cyl((.035 * s, b.eye, zf + .012), 'z', .031, .024, .006)
    strap = inter(off(Hh, .012), lambda P: np.abs(P[:, 1] - b.eye - .012) - .014, plane((0, 0, -1), .055))
    put('m_goggles', union(cup(1), cup(-1), strap), hb, .0046, 1300)
    put('m_lenses', union(*[cyl((.035 * s, b.eye, zf - .013), 'z', .023, .0035) for s in (1, -1)]), HB(b.eye - .05, b.eye + .05, .10), .0042, 300)

    # ---------------------------------------------------------------- hair and hats, designed on a standard skull
    ks, cy, cz = (1.07, 1.667, .011) if b.fem else (1.09, 1.7085, .006)
    Hm = lambda f: (lambda P: f((P - V(0, cy, cz)) / ks + V(0, 1.688, .014)) * ks)
    cr = lambda e_: ell((0, 1.688, .014), (.083 + e_, .093 + e_, .100 + e_))
    line = poly2d([(-.128, 1.88), (.150, 1.88), (.150, 1.600), (.075, 1.588), (.014, 1.660), (-.018, 1.675), (-.040, 1.732), (-.105, 1.748)], (2, 1))
    line_low = poly2d([(-.14, 1.90), (.16, 1.90), (.16, 1.50), (.055, 1.50), (.012, 1.630), (-.018, 1.668), (-.045, 1.732), (-.108, 1.750)], (2, 1))
    hh = ((-.24, cy - .34, -.24), (.24, cy + .24, .30))

    def hair(name, f, tris=1100, h=.0062):
        put('h_' + name, Hm(f), hh, h, tris, 'Head')
    sm = lambda *fs: Shape([('Head', f) for f in fs], .006)
    tuft = rcone
    hair('short', sm(inter(cr(.014), line), *[tuft((x, 1.776 - abs(x) * .25, -.056), (x + .022, 1.804 - abs(x) * .3, -.104), .022, .004) for x in (-.050, -.025, 0, .025, .045)]))
    hair('swoop', sm(inter(cr(.015), line), tuft((-.050, 1.772, -.055), (.028, 1.826, -.100), .034, .020), tuft((-.010, 1.794, -.050), (.072, 1.800, -.082), .034, .008), tuft((.0, 1.80, .02), (.05, 1.815, .07), .03, .006)))
    hair('afro', sm(ell((0, 1.742, .034), (.142, .124, .132)), *[ell((np.cos(a) * .105, 1.750 + np.sin(a) * .098, .02 + .05 * np.sin(3 * a)), (.050, .050, .055)) for a in np.linspace(-.1, 3.24, 9)]), 1300, .0075)
    hair('curls', sm(inter(cr(.012), line), *[ell((np.sin(a * 2.4) * .062 * np.sqrt(i / 22) * 1.35, 1.790 - .050 * (i / 22) ** 1.4, .006 + np.cos(a * 2.4) * .082 * np.sqrt(i / 22)), (.027, .025, .027)) for i, a in enumerate(range(23))]), 1700)
    hair('bob', sm(inter(cr(.019), line_low), ell((.084, 1.615, .022), (.028, .074, .054)), ell((-.084, 1.615, .022), (.028, .074, .054)), ell((0, 1.620, .082), (.082, .080, .040)), tuft((-.045, 1.776, -.060), (.060, 1.748, -.094), .022, .010)), 1300)
    hair('ponytail', sm(inter(cr(.013), line), ell((0, 1.752, .112), (.030, .030, .026)), rcone((0, 1.752, .128), (0, 1.66, .190), .030, .036), rcone((0, 1.66, .190), (0, 1.50, .176), .036, .010), tuft((.03, 1.780, -.056), (-.058, 1.748, -.084), .018, .008)), 1300, .0066)
    hair('locs', sm(inter(cr(.012), line), *[rcone((np.sin(a) * .088, 1.735, .014 + np.cos(a) * .096), (np.sin(a) * .112, 1.515 + .05 * abs(np.sin(a * 3)), .02 + np.cos(a) * .112), .017, .013) for a in np.linspace(-1.6, 1.6, 11)], *[rcone((x, 1.795, -.02), (x * 1.5, 1.752, -.100), .015, .011) for x in (-.05, -.025, .03, .052)]), 2200)
    hair('mohawk', sm(inter(cr(.006), line), *[rcone((0, 1.760, z), (0, 1.850 - abs(z) * .35, z + .028), .024, .008) for z in (-.070, -.035, 0, .035, .07, .10)]), 1100)
    hair('beanie', sm(inter(cr(.022), plane((0, -1, .20), -1.706)), torus((0, 1.722, .012), 'y', .092, .017), ell((0, 1.80, .02), (.05, .03, .055))), 1100)
    hair('cap', sm(inter(cr(.018), plane((0, -1, 0), -1.716)), inter(ell((0, 1.722, -.115), (.074, .012, .085)), plane((0, 0, 1), -.04))), 1000)

    # ---------------------------------------------------------------- carried things
    zb, zf2 = .145, -.125 - .01 * (not b.fem) - .13 * b.belly
    y0 = Y(1.25)
    put('backpack', union(box((0, y0, zb + .06), (.125, .165, .062), .05), box((0, y0 - .08, zb + .13), (.090, .075, .022), .018)), ((-.2, y0 - .25, .02), (.2, y0 + .25, .36)), .008, 900, 'spine_03')
    put('straps', inter(off(C, .036), lambda P: np.abs(np.abs(P[:, 0]) - w * .60) - .017, above(1.12)), mid, .007, 800)
    y1 = Y(1.13)
    put('camera', union(box((0, y1, zf2 - .030), (.052, .034, .022), .008), cyl((0, y1, zf2 - .062), 'z', .026, .022, .004), box((.030, y1 + .036, zf2 - .03), (.012, .008, .012), .003)), ((-.12, y1 - .1, zf2 - .13), (.12, y1 + .1, zf2 + .02)), .0045, 600, 'spine_03')
    strap2 = lambda P: np.abs(np.abs(P[:, 0]) - .045 - (P[:, 1] - y1) * .12) - .006
    put('camstrap', inter(off(C, .030), strap2, front, lambda P: y1 - P[:, 1], below(1.47)), mid, .0055, 400)
    return out


def kit_mesh(file, match, tris, b, src):
    """A kit hairstyle, thickened into one solid inked shape and moved onto this body's head."""
    from scipy.spatial import cKDTree
    m = Gltf(file).mesh(match)
    ref = {'Male': (1.09, 1.7085, .006), 'Female': (1.07, 1.667, .011)}
    k0, y0, z0 = ref[src]
    k1, y1, z1 = ref[b.sex]
    v = ((m['v'] - V(0, y0, z0)) / k0 * k1 + V(0, y1, z1)).astype(np.float32)
    t = m['t']
    rng = np.random.default_rng(2)
    p = [v]
    for _ in range(14):
        r = rng.random((len(t), 2))
        r = np.where((r.sum(1) > 1)[:, None], 1 - r, r)
        p.append(v[t[:, 0]] * (1 - r.sum(1))[:, None] + v[t[:, 1]] * r[:, :1] + v[t[:, 2]] * r[:, 1:])
    tree = cKDTree(np.concatenate(p))
    e = .0085 if 'Beard' not in file else .006
    f = lambda P: tree.query(P, k=1)[0].astype(np.float32) - e
    return mesh(f, v.min(0) - .02, v.max(0) + .02, .0062, tris, agg=4)


def smooth_normals(v, t):
    from scipy.spatial import cKDTree
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, t[:, k], fn)
    _, rep = cKDTree(v).query(v)
    key = np.round(v * 20000).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True)
    acc = np.zeros((inv.max() + 1, 3), np.float32)
    np.add.at(acc, inv.ravel(), n)
    n = acc[inv.ravel()]
    return (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)).astype(np.float32)


KIT_HAIR = {'h_parted': ('Hair_SimpleParted.gltf', 'Hair', 900, 'Male'), 'h_buzz': ('Hair_Buzzed.gltf', 'Hair', 500, 'Male'),
            'h_long': ('Hair_Long.gltf', 'Hair', 1500, 'Female'), 'h_buns': ('Hair_Buns.gltf', 'Hair', 1700, 'Female'), 'h_beard': ('Hair_Beard.gltf', 'Hair', 700, 'Male')}


def job(a):
    bn, pn = a
    b = Body(bn)
    Z = lambda n: np.zeros((n, 2), np.float32)
    if pn in KIT_HAIR:
        f, m, tr, src = KIT_HAIR[pn]
        v, n, t = kit_mesh(f, m, tr, b, src)
        W = np.eye(len(BONES), dtype=np.float32)[[BONES.index('Head')] * len(v)]
        return dict(name=pn, v=v, n=n, t=t, w=W, uv=Z(len(v)), uv2=Z(len(v)))
    if pn == 'hands':
        import fast_simplification as fs
        m = b.b.mesh
        x = np.abs(m['v'][:, 0])
        t = m['t'][(x[m['t']] > b.xw - .035).all(1)]
        used, inv = np.unique(t, return_inverse=True)
        v, t = m['v'][used], inv.reshape(-1, 3).astype(np.int32)
        v, t = fs.simplify(v.astype(np.float32), t, target_count=1300, agg=4)
        v, t = np.asarray(v, np.float32), np.asarray(t, np.int32)
        return dict(name=pn, v=v, n=smooth_normals(v, t), t=t, w=b.b.weights(v, 3), uv=Z(len(v)), uv2=Z(len(v)))
    f, (lo, hi), h, tris, bone, uv = build_parts(b)[pn]
    v, n, t = mesh(f, lo, hi, h, tris, agg=2 if pn in ('suit', 'head') or pn.startswith('p_') else 5)
    W = np.eye(len(BONES), dtype=np.float32)[[BONES.index(bone)] * len(v)] if bone else b.b.weights(v, 6)
    if pn.startswith('m_') or pn == 'glasses':
        W = np.eye(len(BONES), dtype=np.float32)[[BONES.index('Head')] * len(v)]
    if pn == 'skirt':
        k = np.clip((b.Y(.93) - v[:, 1]) / .25, 0, 1) * .75
        s_ = np.clip(v[:, 0] / .10 * .5 + .5, 0, 1)
        W[:] = 0
        W[:, BONES.index('pelvis')], W[:, BONES.index('thigh_r')], W[:, BONES.index('thigh_l')] = 1 - k, k * s_, k * (1 - s_)
    a, c = Z(len(v)), Z(len(v))
    if uv:
        a = np.stack([v[:, 0] / .94 / .22 + .5, 1 - ((v[:, 1] - b.eye) / .94 + 1.6555 - 1.515) / .22], 1)
        c = np.stack([np.clip(.5 - (v[:, 2] + .02) * 14, 0.02, 1), np.zeros(len(v))], 1)
    return dict(name=pn, v=v, n=n, t=t, w=W, uv=a, uv2=c)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    kit.clips(OUT)
    want = [a for a in sys.argv[1:] if a in BODIES] or list(BODIES)
    rp = os.path.join(OUT, 'rigs.json')
    rigs = json.load(open(rp)) if os.path.exists(rp) else {}
    rigs['_bones'], rigs['_parent'] = BONES, {k: v or '' for k, v in PARENT.items()}
    for bn in want:
        Body(bn)
        rigs[bn] = {k: v.tolist() for k, v in Body(bn).J.items()}
        rigs[bn + '_eye'] = Body(bn).eye
    with ProcessPoolExecutor(4) as ex:
        for bn in want:
            b = Body(bn)
            names = [*build_parts(b), 'hands', *KIT_HAIR]
            res = list(ex.map(job, [(bn, n) for n in names]))
            write_glb(os.path.join(OUT, bn + '.glb'), res, [(j, PARENT[j], b.J[j].tolist()) for j in BONES])
            print(bn, len(res), 'parts', sum(len(r['t']) for r in res), 'tris', {r['name']: len(r['t']) for r in res if len(r['t']) < 60})
    json.dump(rigs, open(rp, 'w'))
