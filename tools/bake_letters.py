"""Bakes every sign typeface and the trade icons into one distance-field texture.

Run: python tools/bake_letters.py   (needs pillow, numpy, scipy, fonttools, brotli, uharfbuzz)
Reads tools/fonts/*.woff2, writes assets/signs/letters.png and assets/signs/letters.json.
"""
import io, json, os
import numpy as np
import uharfbuzz as hb
import sign_icons
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt as edt
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "assets", "signs")
EM, ICON, PAD, UP, W, H = 44, 64, 7, 6, 2048, 3072
CAPS = "bangers bungee bungee-inline bungee-shade luckiest-guy creepster limelight monoton fascinate black-ops-one faster-one metal-mania rye sancreek ewert vast-shadow holtwood-one-sc press-start-2p audiowide righteous trade-winds permanent-marker staatliches alfa-slab-one ultra abril-fatface chango titan-one rammetto-one slackey spicy-rice racing-sans-one stardos-stencil".split()
MIXED = "lobster pacifico yellowtail kaushan-script leckerli-one lily-script-one shrikhand oleo-script knewave chewy modak pirata-one mystery-quest special-elite".split()
BASE = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789&'.,!?-:/$%+#"
LOW = "abcdefghijklmnopqrstuvwxyz"
SS = EM * UP


def field(mask):
    """Signed distance in final pixels, inside positive, packed into a byte."""
    d = (edt(mask) - edt(~mask)) / UP
    h, w = mask.shape; h, w = h // UP * UP, w // UP * UP
    d = d[:h, :w].reshape(h // UP, UP, w // UP, UP).mean(axis=(1, 3))
    return np.clip(128 + d / PAD * 127, 0, 255).astype(np.uint8)


def face(nm):
    """All the shapes of one typeface: metrics in capital heights, and the fields to pack."""
    cells = []
    data = open(os.path.join(HERE, "fonts", nm + ".woff2"), "rb").read()
    t = TTFont(io.BytesIO(data)); t.flavor = None; b = io.BytesIO(); t.save(b); raw = b.getvalue()
    f = ImageFont.truetype(io.BytesIO(raw), SS); cmap = t.getBestCmap(); chars = [c for c in BASE + (LOW if nm in MIXED else "") if ord(c) in cmap]
    cap = -f.getbbox("H", anchor="ls")[1] / SS; face = hb.Face(raw); hf = hb.Font(face); upm = face.upem
    def adv(s):
        q = hb.Buffer(); q.add_str(s); q.guess_segment_properties(); hb.shape(hf, q, {"kern": True, "liga": False, "clig": False, "calt": False}); return sum(g.x_advance for g in q.glyph_positions) / upm
    one = {c: adv(c) for c in chars}; g = {}
    for c in chars:
        x0, y0, x1, y1 = f.getbbox(c, anchor="ls"); w, h = x1 - x0, y1 - y0
        if w <= 0 or h <= 0: continue
        cw, ch = (w // UP + 2 * PAD + 2) * UP, (h // UP + 2 * PAD + 2) * UP; im = Image.new("L", (cw, ch), 0); ox, oy = PAD * UP - x0, PAD * UP - y0
        ImageDraw.Draw(im).text((ox, oy), c, fill=255, font=f, anchor="ls"); a = field(np.array(im) > 127)
        g[c] = [None, -ox / SS / cap, oy / SS / cap, a.shape[1] / EM / cap, a.shape[0] / EM / cap, one[c] / cap]; cells.append((a, c))
    kern = {}
    for p in chars:
        for q in chars:
            k = (adv(p + q) - one[p] - one[q]) / cap
            if abs(k) > .012: kern[p + q] = round(k, 3)
    return cells, {"caps": nm in CAPS, "px": round(EM * cap, 2), "space": round(adv(" ") / cap if 32 in cmap else .35, 4), "g": g, "k": kern}


def icon(q):
    nm, mask = q; ys, xs = np.where(mask); y0, x0 = ys.min() // UP * UP, xs.min() // UP * UP; a = field(np.pad(mask[y0:ys.max() + 1, x0:xs.max() + 1], ((PAD * UP, PAD * UP + UP), (PAD * UP, PAD * UP + UP))))
    return a, nm, [None, x0 / UP / ICON - PAD / ICON, 1 - y0 / UP / ICON + PAD / ICON, a.shape[1] / ICON, a.shape[0] / ICON, 1.0]


def main():
    cells, fonts = [], {}
    with Pool(4) as pool:
        for nm, (c, f) in zip(CAPS + MIXED, pool.map(face, CAPS + MIXED, 1)): fonts[nm] = f; cells += [(a, f["g"], k) for a, k in c]
        g = {}
        for a, nm, q in pool.map(icon, sign_icons.masks(ICON * UP).items(), 8): g[nm] = q; cells.append((a, g, nm))
    fonts["icons"] = {"caps": False, "px": ICON, "space": .3, "g": g, "k": {}}
    cells.sort(key=lambda q: (-q[0].shape[0], -q[0].shape[1])); atlas = np.zeros((H, W), np.uint8); x = y = row = 0
    for a, g, c in cells:
        h, w = a.shape
        if x + w > W: x, y, row = 0, y + row, 0
        assert y + h <= H, "atlas is full"
        atlas[y:y + h, x:x + w] = a; g[c][0] = [x, y, w, h]; row = max(row, h); x += w
    for f in fonts.values():
        f["g"] = {c: q[0] + [round(v, 4) for v in q[1:]] for c, q in f["g"].items()}
    os.makedirs(OUT, exist_ok=True); Image.fromarray(atlas).save(os.path.join(OUT, "letters.png"), optimize=True)
    json.dump({"w": W, "h": H, "pad": PAD, "fonts": fonts}, open(os.path.join(OUT, "letters.json"), "w"), separators=(",", ":"))
    print(len(cells), "glyphs, used", y + row, "of", H, "rows")


if __name__ == "__main__":
    main()
