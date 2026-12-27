"""Small signed-distance-field modelling kit used to generate all 3D art in the game.

A Shape is a list of primitives, each tagged with the bone that moves it. Shapes are blended
smoothly, cut and inset with ordinary min/max, meshed with marching cubes, decimated, and given
smooth skin weights straight from the primitive distances.
"""
import numpy as np
from skimage import measure
import fast_simplification

V = lambda *a: np.array(a, np.float32)


def rcone(a, b, r1, r2=None):
    a, b = V(*a), V(*b)
    r2 = r1 if r2 is None else r2
    ba = b - a
    L = max(float(ba @ ba), 1e-9)

    def f(P):
        pa = P - a
        t = np.clip(pa @ ba / L, 0, 1)
        return np.linalg.norm(pa - t[:, None] * ba, axis=1) - (r1 + (r2 - r1) * t)
    return f


def rot(ax=0, ay=0, az=0):
    ax, ay, az = np.radians([ax, ay, az])
    cx, sx, cy, sy, cz, sz = np.cos(ax), np.sin(ax), np.cos(ay), np.sin(ay), np.cos(az), np.sin(az)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Y @ X @ Z).astype(np.float32)


def ell(c, r, R=None):
    c, r = V(*c), V(*r)

    def f(P):
        p = P - c
        if R is not None:
            p = p @ R
        k0 = np.linalg.norm(p / r, axis=1)
        k1 = np.linalg.norm(p / (r * r), axis=1)
        return np.where(k0 < 1e-4, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-6))
    return f


def box(c, h, rad=0.0, R=None):
    c, h = V(*c), V(*h)

    def f(P):
        p = P - c
        if R is not None:
            p = p @ R
        q = np.abs(p) - (h - rad)
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - rad
    return f


def cyl(c, axis, r, h, rad=0.0):
    c = V(*c)
    i = 'xyz'.index(axis)
    o = [k for k in range(3) if k != i]

    def f(P):
        p = P - c
        d = np.stack([np.linalg.norm(p[:, o], axis=1) - (r - rad), np.abs(p[:, i]) - (h - rad)], 1)
        return np.minimum(d.max(1), 0) + np.linalg.norm(np.maximum(d, 0), axis=1) - rad
    return f


def torus(c, axis, R, r):
    c = V(*c)
    i = 'xyz'.index(axis)
    o = [k for k in range(3) if k != i]

    def f(P):
        p = P - c
        q = np.linalg.norm(p[:, o], axis=1) - R
        return np.hypot(q, p[:, i]) - r
    return f


def plane(n, d):
    """Negative side is where dot(P, n) < d."""
    n = V(*n) / np.linalg.norm(n)
    return lambda P: P @ n - d


def poly2d(pts, axes=(0, 1)):
    """2D polygon distance, extruded infinitely along the remaining axis."""
    v = np.array(pts, np.float32)
    ax = list(axes)

    def f(P):
        p = P[:, ax]
        d = np.full(len(p), 1e9, np.float32)
        s = np.ones(len(p), np.float32)
        n = len(v)
        for i in range(n):
            a, b = v[i], v[i - 1]
            e, w = b - a, p - a
            t = np.clip(w @ e / max(float(e @ e), 1e-9), 0, 1)
            q = w - t[:, None] * e
            d = np.minimum(d, (q * q).sum(1))
            c1, c2 = p[:, 1] >= a[1], p[:, 1] < b[1]
            c3 = e[0] * w[:, 1] > e[1] * w[:, 0]
            flip = (c1 & c2 & c3) | (~c1 & ~c2 & ~c3)
            s = np.where(flip, -s, s)
        return s * np.sqrt(d)
    return f


def union(*fs):
    return lambda P: np.min([f(P) for f in fs], 0)


def inter(*fs):
    return lambda P: np.max([f(P) for f in fs], 0)


def sub(a, *bs):
    return lambda P: np.max([a(P)] + [-b(P) for b in bs], 0)


def off(f, r):
    return lambda P: f(P) - r


def mirror(f):
    """Symmetric across x = 0, from a function modelled on +x."""
    def g(P):
        Q = P.copy()
        Q[:, 0] = np.abs(Q[:, 0])
        return f(Q)
    return g


class Shape:
    """Smoothly blended, bone-tagged primitives."""

    def __init__(self, prims=(), k=0.014):
        self.prims, self.k = list(prims), k

    def add(self, bone, *fns):
        self.prims += [(bone, f) for f in fns]
        return self

    def only(self, *bones):
        return Shape([p for p in self.prims if p[0] in bones], self.k)

    def without(self, *bones):
        return Shape([p for p in self.prims if p[0] not in bones], self.k)

    def __call__(self, P):
        D = np.stack([f(P) for _, f in self.prims], 1)
        m = D.min(1)
        return m - self.k * np.log(np.exp(-(D - m[:, None]) / self.k).sum(1))

    def weights(self, P, bones, soft=0.02):
        D = np.stack([f(P) for _, f in self.prims], 1)
        W = np.exp(-(D - D.min(1, keepdims=True)) / soft)
        out = np.zeros((len(P), len(bones)), np.float32)
        for j, (b, _) in enumerate(self.prims):
            out[:, bones.index(b)] += W[:, j]
        return out / out.sum(1, keepdims=True)


def mesh(f, lo, hi, h, tris, block=8, agg=4):
    """Mesh the zero set of f inside a box. Empty blocks are skipped for speed."""
    lo, hi = np.array(lo, np.float32), np.array(hi, np.float32)
    n = np.ceil((hi - lo) / h / block).astype(int) * block
    grid = np.full(n, 1.0, np.float32)
    nb = n // block
    bi = np.stack(np.meshgrid(*[np.arange(k) for k in nb], indexing='ij'), -1).reshape(-1, 3)
    ctr = lo + (bi * block + (block - 1) / 2) * h
    d = f(ctr.astype(np.float32))
    rad = block * h * 0.9 * 1.7
    near = np.abs(d) < rad
    for b in bi[(~near) & (d < 0)]:
        x, y, z = b * block
        grid[x:x + block, y:y + block, z:z + block] = -1.0
    act = bi[near]
    loc = np.stack(np.meshgrid(*[np.arange(block)] * 3, indexing='ij'), -1).reshape(-1, 3)
    for s in range(0, len(act), 256):
        A = act[s:s + 256]
        idx = (A[:, None] * block + loc[None]).reshape(-1, 3)
        grid[idx[:, 0], idx[:, 1], idx[:, 2]] = f((lo + idx * h).astype(np.float32))
    if grid.min() >= 0:
        raise ValueError('empty shape')
    grid = np.pad(grid, 1, constant_values=1.0)
    v, t, _, _ = measure.marching_cubes(grid, 0.0, spacing=(h, h, h))
    v = (v - h + lo).astype(np.float32)
    if len(t) > tris:
        v, t = fast_simplification.simplify(v, t.astype(np.int32), target_count=int(tris), agg=agg)
    v = np.asarray(v, np.float32)
    e = h * 0.6
    g = np.stack([f(v + V(*(e * np.eye(3)[i]))) - f(v - V(*(e * np.eye(3)[i]))) for i in range(3)], 1)
    nrm = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    t = np.asarray(t, np.int32)
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if (fn * nrm[t].mean(1)).sum() < 0:
        t = t[:, ::-1]
    return v, nrm.astype(np.float32), t


# ---------------------------------------------------------------- glTF output
def write_glb(path, parts, joints=None):
    """parts: list of dicts(name, v, n, t, uv, uv2, w?, color?). joints: [(name, parent, pos)]."""
    import json
    import struct
    buf, views, accs = bytearray(), [], []

    def acc(arr, comp, typ, target=None, mm=False):
        while len(buf) % 4:
            buf.append(0)
        views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': arr.nbytes, **({'target': target} if target else {})})
        buf.extend(arr.tobytes())
        a = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(arr), 'type': typ}
        if mm:
            a['min'], a['max'] = arr.min(0).tolist(), arr.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    nodes, meshes, mats, skins = [], [], [], []
    root = []
    if joints:
        names = [j[0] for j in joints]
        pos = {j[0]: np.array(j[2], np.float32) for j in joints}
        for nm, par, p in joints:
            t = pos[nm] - (pos[par] if par else 0)
            nodes.append({'name': nm, 'translation': [float(x) for x in t]})
        for i, (nm, par, _) in enumerate(joints):
            if par:
                nodes[names.index(par)].setdefault('children', []).append(i)
            else:
                root.append(i)
        ibm = np.tile(np.eye(4, dtype=np.float32), (len(joints), 1, 1))
        for i, nm in enumerate(names):
            ibm[i, 3, :3] = -pos[nm]
        skins = [{'joints': list(range(len(joints))), 'inverseBindMatrices': acc(ibm.reshape(-1, 16), 5126, 'MAT4')}]
    matidx = {}
    for p in parts:
        at = {'POSITION': acc(p['v'], 5126, 'VEC3', 34962, True), 'NORMAL': acc(p['n'], 5126, 'VEC3', 34962)}
        if p.get('uv') is not None:
            at['TEXCOORD_0'] = acc(p['uv'].astype(np.float32), 5126, 'VEC2', 34962)
        if p.get('uv2') is not None:
            at['TEXCOORD_1'] = acc(p['uv2'].astype(np.float32), 5126, 'VEC2', 34962)
        if p.get('color') is not None:
            at['COLOR_0'] = acc(np.round(np.clip(p['color'], 0, 1) * 255).astype(np.uint8), 5121, 'VEC4', 34962)
            accs[at['COLOR_0']]['normalized'] = True
        if p.get('w') is not None:
            top = np.argsort(-p['w'], 1)[:, :4]
            w = np.take_along_axis(p['w'], top, 1)
            w[w < 0.02] = 0
            w = (w / w.sum(1, keepdims=True)).astype(np.float32)
            top = np.where(w > 0, top, 0)
            at['JOINTS_0'] = acc(top.astype(np.uint8), 5121, 'VEC4', 34962)
            at['WEIGHTS_0'] = acc(w, 5126, 'VEC4', 34962)
        m = p.get('mat', 'default')
        if m not in matidx:
            matidx[m] = len(mats)
            mats.append({'name': m})
        prim = {'attributes': at, 'indices': acc(p['t'].astype(np.uint32).reshape(-1), 5125, 'SCALAR', 34963), 'material': matidx[m]}
        meshes.append({'name': p['name'], 'primitives': [prim]})
        nodes.append({'name': p['name'], 'mesh': len(meshes) - 1, **({'skin': 0} if joints else {})})
        root.append(len(nodes) - 1)
    g = {'asset': {'version': '2.0', 'generator': 'highrise-artgen'}, 'scene': 0, 'scenes': [{'nodes': root}], 'nodes': nodes,
         'meshes': meshes, 'materials': mats, 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': len(buf)}]}
    if skins:
        g['skins'] = skins
    js = json.dumps(g, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    buf.extend(b'\0' * (-len(buf) % 4))
    with open(path, 'wb') as fh:
        fh.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)))
        fh.write(struct.pack('<II', len(js), 0x4E4F534A) + js)
        fh.write(struct.pack('<II', len(buf), 0x004E4942) + bytes(buf))
