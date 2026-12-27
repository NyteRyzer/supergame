"""Reads the CC0 Quaternius base characters and turns them into the game's own rig space.

Rig space: faces -Z, right hand is +X, T-pose, every joint has an identity rest rotation, 28 bones
(fingers are merged into two grip joints and a thumb).
"""
import os
import numpy as np
from pygltflib import GLTF2
from scipy.spatial import cKDTree
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, '..', 'assets', 'kit', 'base')
FLIP = np.array([-1, 1, -1], np.float32)

BONES = ['pelvis', 'spine_01', 'spine_02', 'spine_03', 'neck_01', 'Head']
PARENT = {'pelvis': None, 'spine_01': 'pelvis', 'spine_02': 'spine_01', 'spine_03': 'spine_02', 'neck_01': 'spine_03', 'Head': 'neck_01'}
for s in 'rl':
    chain = [('clavicle', 'spine_03'), ('upperarm', 'clavicle'), ('lowerarm', 'upperarm'), ('hand', 'lowerarm'), ('grip1', 'hand'), ('grip2', 'grip1'), ('thumb', 'hand'),
             ('thigh', 'pelvis'), ('calf', 'thigh'), ('foot', 'calf'), ('ball', 'foot')]
    for b, p in chain:
        BONES.append(f'{b}_{s}')
        PARENT[f'{b}_{s}'] = p if p in ('spine_03', 'pelvis') else f'{p}_{s}'


def target(name):
    """Which of our bones a kit bone belongs to."""
    if name in PARENT:
        return name
    if name == 'root':
        return 'pelvis'
    for s in 'rl':
        if name.endswith('_' + s):
            if name.startswith('thumb'):
                return 'thumb_' + s
            if name.startswith('ball'):
                return 'ball_' + s
            return ('grip1_' if '_01_' in name else 'grip2_') + s
    raise KeyError(name)


class Gltf:
    def __init__(s, file):
        s.g = GLTF2().load(os.path.join(BASE, file))
        s._b = {}

    def acc(s, i):
        a = s.g.accessors[i]
        bv = s.g.bufferViews[a.bufferView]
        if bv.buffer not in s._b:
            u = s.g.buffers[bv.buffer].uri
            s._b[bv.buffer] = s.g.binary_blob() if u is None else s.g.get_data_from_buffer_uri(u)
        dt = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[a.componentType]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a.type]
        return np.frombuffer(s._b[bv.buffer], dt, a.count * k, (bv.byteOffset or 0) + (a.byteOffset or 0)).reshape(-1, k)

    def skin(s):
        sk = s.g.skins[0]
        names = [s.g.nodes[j].name for j in sk.joints]
        ibm = s.acc(sk.inverseBindMatrices).reshape(-1, 4, 4).transpose(0, 2, 1)
        return names, np.linalg.inv(ibm)

    def mesh(s, match):
        for m in s.g.meshes:
            for p in m.primitives:
                if match in s.g.materials[p.material].name:
                    out = dict(v=s.acc(p.attributes.POSITION).astype(np.float32) * FLIP, n=s.acc(p.attributes.NORMAL).astype(np.float32) * FLIP,
                               t=s.acc(p.indices).reshape(-1, 3).astype(np.int32))
                    if p.attributes.JOINTS_0 is not None:
                        out['j'] = s.acc(p.attributes.JOINTS_0).astype(int)
                        w = s.acc(p.attributes.WEIGHTS_0)
                        out['w'] = w / w.sum(1, keepdims=True)
                    return out
        raise KeyError(match)


class BaseBody:
    H = .006

    def __init__(s, sex):
        s.sex = sex
        g = Gltf('Superhero_%s_FullBody.gltf' % sex)
        names, rest = g.skin()
        pos = {n: M[:3, 3] * FLIP for n, M in zip(names, rest)}
        s.J = {}
        for b in BONES:
            if b.startswith('grip'):
                k, sd = ('01', b[-1]) if b[4] == '1' else ('02', b[-1])
                s.J[b] = np.mean([pos[f'{f}_{k}_{sd}'] for f in ('index', 'middle', 'ring', 'pinky')], 0)
            else:
                s.J[b] = pos[b.replace('thumb_', 'thumb_01_')]
        m = g.mesh('Superhero')
        eyes = g.mesh('Eyes')
        s.mesh = m
        T = np.array([BONES.index(target(n)) for n in names])
        W = np.zeros((len(m['v']), len(BONES)), np.float32)
        for k in range(4):
            np.add.at(W, (np.arange(len(W)), T[m['j'][:, k]]), m['w'][:, k])
        s.W = W
        s.vt = cKDTree(m['v'])
        s._field(m, eyes)

    def weights(s, P, k=5):
        d, i = s.vt.query(P, k=k, workers=1)
        w = 1 / np.maximum(d, 1e-4) ** 2
        w /= w.sum(1, keepdims=True)
        return (s.W[i] * w[..., None]).sum(1)

    def _field(s, m, eyes):
        cache = os.path.join(HERE, '__pycache__', f'field_{s.sex}.npz')
        h = s.H
        s.lo = np.array([-.98, -.05, -.22], np.float32)
        n = np.ceil((np.array([.98, 1.88, .24]) - s.lo) / h).astype(int)
        if os.path.exists(cache):
            s.F = np.load(cache)['f']
            return
        pts, nrm = [], []
        rng = np.random.default_rng(1)
        for q in (m, eyes):
            v, nn, t = q['v'], q['n'], q['t']
            a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
            area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
            cnt = np.maximum(1, (area / (.003 ** 2) * 1.5)).astype(int)
            idx = np.repeat(np.arange(len(t)), cnt)
            r = rng.random((len(idx), 2))
            r = np.where((r.sum(1) > 1)[:, None], 1 - r, r)
            bc = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)
            pts += [v, (v[t[idx]] * bc[..., None]).sum(1)]
            nrm += [nn, (nn[t[idx]] * bc[..., None]).sum(1)]
        pts, nrm = np.concatenate(pts), np.concatenate(nrm)
        # exact distance near the skin, a cheap grid distance everywhere else
        occ = np.zeros(n, bool)
        occ[tuple(np.clip(np.round((pts - s.lo) / h).astype(int), 0, n - 1).T)] = True
        solid = ndimage.binary_fill_holes(ndimage.binary_dilation(occ))
        band = ndimage.binary_dilation(occ, iterations=2)
        far = ndimage.distance_transform_edt(~occ).astype(np.float32) * h
        F = np.where(solid, -far, far).astype(np.float32)
        ij = np.argwhere(band)
        G = (ij * h + s.lo).astype(np.float32)
        d, i = cKDTree(pts).query(G, k=4, workers=4)
        side = ((G[:, None] - pts[i]) * nrm[i]).sum(2).sum(1) > 0
        F[tuple(ij.T)] = np.where(side, d[:, 0], -d[:, 0])
        s.F = ndimage.gaussian_filter(F, .55)
        os.makedirs(os.path.dirname(cache), exist_ok=True)
        np.savez_compressed(cache, f=s.F)

    def __call__(s, P):
        q = (P - s.lo) / s.H
        hi = np.array(s.F.shape) - 1.001
        c = np.clip(q, 0, hi)
        return ndimage.map_coordinates(s.F, c.T, order=1) + np.linalg.norm(q - c, axis=1) * s.H


# ---------------------------------------------------------------------- animation clips
def quat_from_mat(M):
    from scipy.spatial.transform import Rotation as R
    return R.from_matrix(M)


def clips(out):
    """Convert the kit's animation library into model-aligned local rotations for our rig."""
    import json
    from scipy.spatial.transform import Rotation as R, Slerp
    g = Gltf('UAL2_Standard.glb')
    names, rest = g.skin()
    ix = {n: i for i, n in enumerate(names)}
    nodes = g.g.nodes
    node_of = {nodes[j].name: j for j in g.g.skins[0].joints}
    parent = {}
    for i, nd in enumerate(nodes):
        for c in nd.children or []:
            parent[nodes[c].name] = nd.name
    src = {b: b for b in BONES}
    for s in 'rl':
        src[f'grip1_{s}'], src[f'grip2_{s}'], src[f'thumb_{s}'] = f'middle_01_{s}', f'middle_02_{s}', f'thumb_02_{s}'
    FPS = 30
    meta, blob = {}, bytearray()
    G0 = {n: R.from_matrix(rest[ix[n]][:3, :3] / np.linalg.norm(rest[ix[n]][:3, :3], axis=0)) for n in names}
    for an in g.g.animations:
        dur = max(g.g.accessors[s.input].max[0] for s in an.samplers)
        T = np.arange(0, dur + 1e-4, 1 / FPS)
        loc = {n: R.from_quat(np.repeat([nodes[node_of[n]].rotation or [0, 0, 0, 1]], len(T), 0)) for n in names}
        pel = np.repeat([nodes[node_of['pelvis']].translation], len(T), 0)
        for ch in an.channels:
            nm = nodes[ch.target.node].name
            if nm not in ix:
                continue
            sm = an.samplers[ch.sampler]
            t, v = g.acc(sm.input)[:, 0], g.acc(sm.output)
            if ch.target.path == 'rotation':
                if len(t) == 1:
                    loc[nm] = R.from_quat(np.repeat(v, len(T), 0))
                else:
                    loc[nm] = Slerp(t, R.from_quat(v))(np.clip(T, t[0], t[-1]))
            elif ch.target.path == 'translation' and nm == 'pelvis':
                pel = np.stack([np.interp(T, t, v[:, k]) for k in range(3)], 1)
        glob = {}
        for n in names:   # joints are listed parents first
            glob[n] = loc[n] if n == 'root' else glob[parent[n]] * loc[n]
        delta = {n: glob[n] * G0[n].inv() for n in names}
        data = []
        for b in BONES:
            E = delta[src[b]] if PARENT[b] is None else delta[src[PARENT[b]]].inv() * delta[src[b]]
            q = E.as_quat()
            q[:, 0] *= -1
            q[:, 2] *= -1          # turn to face -Z
            q *= np.sign(q[:, 3:4] + 1e-9)
            data.append(q)
        rootrot = loc['root'].as_matrix()
        off = (np.einsum('nij,nj->ni', rootrot, pel) - rest[ix['pelvis']][:3, 3]) * FLIP
        arr = np.concatenate([np.stack(data, 1).reshape(len(T), -1), off], 1)
        meta[an.name] = dict(off=len(blob), frames=len(T))
        blob += np.round(arr * 16383).clip(-32767, 32767).astype('<i2').tobytes()
    open(os.path.join(out, 'clips.bin'), 'wb').write(blob)
    json.dump(dict(fps=FPS, bones=BONES, stride=len(BONES) * 4 + 3, scale=16383, clips=meta), open(os.path.join(out, 'clips.json'), 'w'))
    print('clips', len(meta), len(blob) // 1024, 'KB')
