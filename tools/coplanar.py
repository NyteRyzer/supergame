"""Finds surfaces that lie in the same plane and overlap (they flicker). Reads what tests/dev/planes.gd wrote."""
import sys
from collections import defaultdict
from multiprocessing import Pool
import numpy as np

NEAR = float(sys.argv[3]) if len(sys.argv) > 3 else 0.012      # planes closer than this fight
raw = np.memmap(sys.argv[1], np.uint8, "r"); at = 0; P, C = [], []
while at < len(raw):
    nv, ni = np.frombuffer(raw[at:at + 8], np.uint32); at += 8
    v = np.frombuffer(raw[at:at + nv * 12], np.float32).reshape(-1, 3); at += nv * 12
    c = np.frombuffer(raw[at:at + nv * 16], np.float32).reshape(-1, 4); at += nv * 16
    i = np.frombuffer(raw[at:at + ni * 4], np.int32).reshape(-1, 3); at += ni * 4
    P.append(v[i]); C.append(c[i[:, 0]])
P = np.concatenate(P).astype(np.float64); C = np.concatenate(C)
n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); area = np.linalg.norm(n, axis=1) / 2; ok = area > .02; P, C, n, area = P[ok], C[ok], n[ok], area[ok]; n /= np.linalg.norm(n, axis=1)[:, None]
print(len(P), "faces")


def side(q):
    """All the fights among faces looking one way."""
    ax, sg = q; bad = []      # faces upright or level; the rest rarely share a plane
    m = n[:, ax] * sg > .9999; q = P[m]; col = C[m]; d = q[:, 0, ax]; uv = [k for k in range(3) if k != ax]
    lo = q[:, :, uv].min(1); hi = q[:, :, uv].max(1); tri = q[:, :, uv]
    cells = defaultdict(list); S = 6.0
    a = np.floor(lo / S).astype(int); b = np.floor((hi - 1e-6) / S).astype(int); dk = np.floor(d / .05).astype(int)
    big = (b - a).max(1) > 12
    for i in np.nonzero(~big)[0]:
        for x in range(a[i, 0], b[i, 0] + 1):
            for y in range(a[i, 1], b[i, 1] + 1): cells[(dk[i], x, y)].append(i)
    seen = set()
    for (k, x, y), v in cells.items():
        w = np.array(v + cells.get((k + 1, x, y), []) if (k + 1, x, y) in cells else v)
        if len(w) < 2: continue
        I, J = np.triu_indices(len(w), 1); I, J = w[I], w[J]
        t = (np.abs(d[I] - d[J]) < NEAR) & (np.abs(col[I] - col[J]).max(1) > .02)
        I, J = I[t], J[t]
        if not len(I): continue
        o = np.minimum(hi[I], hi[J]) - np.maximum(lo[I], lo[J]); t = (o > .06).all(1) & (o.prod(1) > .05)
        for i, j in zip(I[t], J[t]):
            if (min(i, j), max(i, j)) in seen: continue
            seen.add((min(i, j), max(i, j)))
            # a point well inside both triangles?
            g = np.stack(np.meshgrid(np.linspace(0, 1, 9)[1:-1], np.linspace(0, 1, 9)[1:-1]), -1).reshape(-1, 2) * (np.minimum(hi[i], hi[j]) - np.maximum(lo[i], lo[j])) + np.maximum(lo[i], lo[j]); inside = np.ones(len(g), bool)
            for T in (tri[i], tri[j]):
                s = np.stack([(T[(e + 1) % 3, 0] - T[e, 0]) * (g[:, 1] - T[e, 1]) - (T[(e + 1) % 3, 1] - T[e, 1]) * (g[:, 0] - T[e, 0]) for e in range(3)], 1)
                inside &= (s > 1e-6).all(1) | (s < -1e-6).all(1)
            if inside.any():
                p = np.zeros(3); p[uv] = g[inside][0]; p[ax] = d[i]
                bad.append((float(np.prod(np.minimum(hi[i], hi[j]) - np.maximum(lo[i], lo[j]))) * inside.mean(), "xyz"[ax] + "+-"[sg < 0], p, abs(d[i] - d[j]), col[i], col[j]))
    return bad


with Pool(4) as pool: bad = sum(pool.map(side, [(a, g) for a in range(3) for g in (1, -1)], 1), [])
bad.sort(key=lambda b: -b[0]); print(len(bad), "overlaps,", round(sum(b[0] for b in bad)), "square metres")
hx = lambda c: "%02x%02x%02x/%.2f" % (*(int(min(max(v, 0), 1) * 255) for v in c[:3]), c[3])
kinds = defaultdict(list)
for b in bad: kinds[(b[1], *sorted((hx(b[4]), hx(b[5]))))].append(b)
for k, v in sorted(kinds.items(), key=lambda q: -sum(b[0] for b in q[1]))[:int(sys.argv[2]) if len(sys.argv) > 2 else 45]:
    print("%4d %7.1f m2  %s  %s %s  gap %.3f  at %s" % (len(v), sum(b[0] for b in v), *k, v[0][3], np.round(v[0][2], 1).tolist()))
