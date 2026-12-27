"""Turns the Quaternius CC0 kit models into the game's flat comic palette: textures are sampled per
face into vertex colours, wear masks dropped, buildings decimated. Usage: bake_kit.py <city kit> <sci-fi kit>
Writes assets/props/kit.glb (static) and assets/enemies/*.glb (animated, textures shrunk)."""
import json
import os
import shutil
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sdf import write_glb
import fast_simplification

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
CITY, SCI = sys.argv[1], sys.argv[2]
GLT = os.path.join(CITY, 'Exports', 'glTF (Godot)')
_tex = {}


def tex(path):
    if path not in _tex:
        _tex[path] = np.asarray(Image.open(path).convert('RGB').resize((256, 256), Image.BOX), np.float32) / 255
    return _tex[path]


def comic(c, steps=6, sat=1.35):
    """Push toward a printed look: more saturation, a few value steps."""
    l = c.mean(-1, keepdims=True)
    c = np.clip(l + (c - l) * sat, 0, 1)
    v = c.max(-1, keepdims=True)
    q = np.clip(np.round(v * steps) / steps, .12, 1)
    return np.clip(c / np.maximum(v, 1e-3) * q, 0, 1)


def load(path):
    d = os.path.dirname(path)
    j = json.load(open(path))
    bufs = [open(os.path.join(d, b['uri']), 'rb').read() for b in j['buffers']]
    CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
        dt = CT[a['componentType']]; nc = NC[a['type']]
        off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        st = bv.get('byteStride', 0)
        if st and st != dt().itemsize * nc:
            raw = np.frombuffer(bufs[bv['buffer']], np.uint8, st * a['count'], off).reshape(a['count'], st)[:, :dt().itemsize * nc]
            return np.frombuffer(raw.tobytes(), dt).reshape(-1, nc)
        return np.frombuffer(bufs[bv['buffer']], dt, a['count'] * nc, off).reshape(-1, nc)
    out = []
    for nd in j['nodes']:
        if 'mesh' not in nd:
            continue
        T = np.array(nd.get('translation', [0, 0, 0]), np.float32); Sc = np.array(nd.get('scale', [1, 1, 1]), np.float32)
        x, y, z, w = nd.get('rotation', [0, 0, 0, 1])
        R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]], np.float32)
        for p in j['meshes'][nd['mesh']]['primitives']:
            m = j['materials'][p['material']]; pbr = m.get('pbrMetallicRoughness', {})
            v = acc(p['attributes']['POSITION']).astype(np.float32) * Sc @ R.T + T
            t = acc(p['indices']).reshape(-1, 3).astype(np.int64)
            uv = acc(p['attributes']['TEXCOORD_0']).astype(np.float32) if 'TEXCOORD_0' in p['attributes'] else np.zeros((len(v), 2), np.float32)
            im = None
            if 'baseColorTexture' in pbr:
                im = os.path.join(d, j['images'][j['textures'][pbr['baseColorTexture']['index']]['source']]['uri'])
            out.append((m['name'], v, t, uv, im, pbr.get('baseColorFactor', [1, 1, 1, 1])))
    return out


FLAT = {'MI_RedBrick': 'c2603f', 'MI_RedBrick_Pale': 'd99a6c', 'MI_Glass': '8fd3e0', 'MI_Asphalt': '5b5470', 'MI_InteriorFloor': 'b98a5a',
        'MI_FakeInterior_1': '8fd3e0', 'MI_FakeInterior_2': '8fd3e0', 'MI_FakeInterior_3': '8fd3e0', 'MI_FakeInterior_4': '8fd3e0', 'MI_Concrete': 'cfc6b8', 'MI_Trim': 'ecdcb8', 'MI_Trim_Dark': '46415c', 'MI_Trim_Green': '3f8f7a', 'MI_Trim_MetalConcrete': 'd8cbb4', 'MI_InteriorWall': 'e6d3ae'}
hexv = lambda c: np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
parts = []


def bake(path, name, target=None, skip=(), recolor=None, scale=1.0, yaw=0):
    V_, C_ = [], []
    prims = [p for p in load(path) if p[0] not in skip]
    total = sum(len(p[2]) for p in prims)
    for nm, v, t, uv, im, fac in prims:
        if target and total > target:
            # weld by position first: the kit splits every face
            k = np.round(v, 3)
            u, inv = np.unique(k, axis=0, return_inverse=True)
            keep = np.zeros(len(u), int); keep[inv] = np.arange(len(v))
            tt = inv.reshape(-1)[t]
            good = (tt[:, 0] != tt[:, 1]) & (tt[:, 1] != tt[:, 2]) & (tt[:, 0] != tt[:, 2])
            tt, src = tt[good], t[good]
            want = max(int(len(tt) * target / total), 12)
            nv, nt = fast_simplification.simplify(u.astype(np.float32), tt.astype(np.int32), target_count=want, agg=9) if len(tt) > want else (u.astype(np.float32), tt)
            cu = uv[src].mean(1); cp = u[tt].mean(1)
            from scipy.spatial import cKDTree
            fuv = cu[cKDTree(cp).query(nv[nt].mean(1))[1]]
            P = nv[nt]
        else:
            P = v[t]; fuv = uv[t].mean(1)
        if nm in FLAT:
            c = np.tile(hexv(FLAT[nm]), (len(P), 1))
        elif im:
            T = tex(im); h = T.shape[0]
            c = comic(T[(fuv[:, 1] % 1 * h).astype(int) % h, (fuv[:, 0] % 1 * h).astype(int) % h] * np.array(fac[:3], np.float32))
        else:
            c = np.tile(np.array(fac[:3], np.float32), (len(P), 1))
        if recolor:
            c = recolor(c, nm)
        a = .5 if ('Glass' in nm or 'FakeInterior' in nm) else (.75 if 'Brick' in nm else 1.0)
        V_.append(P); C_.append(np.concatenate([c, np.full((len(c), 1), a, np.float32)], 1))
    P = np.concatenate(V_) * scale; C = np.concatenate(C_)
    if yaw:
        a = np.radians(yaw); R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]], np.float32)
        P = P @ R.T
    fn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); ar = np.linalg.norm(fn, axis=1)
    ok = ar > 1e-9
    P, C, fn = P[ok], C[ok], fn[ok] / ar[ok][:, None]
    k = np.round(np.concatenate([P.reshape(-1, 3), np.repeat(fn, 3, 0) * .2, np.repeat(C, 3, 0)], 1), 3)
    _, ix, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    v = P.reshape(-1, 3)[ix].astype(np.float32); t = inv.reshape(-1, 3)
    # Quaternius models face +Z; ours face -Z
    parts.append({'name': name, 'v': v, 'n': np.repeat(fn, 3, 0)[ix].astype(np.float32), 't': t, 'color': np.repeat(C, 3, 0)[ix]})
    print(f'{name:12s} {total:6d} -> {len(t):6d} tris {len(v):6d} v  {np.round(v.min(0), 2)} {np.round(v.max(0), 2)}', flush=True)


for f, n, t in (('Building_Medium_2_001', 'kit_medium', None), ('Building_Small_1', 'kit_small', None)):   # decimating these opens holes
    bake(os.path.join(GLT, f + '.gltf'), n, t, skip=('MI_InteriorWall', 'MI_InteriorFloor', 'MI_Glass'))
for f, n in (('Prop_ACUnit', 'ac'), ('Prop_Bollard', 'bollard'), ('Prop_Planter_Single', 'planter')):
    bake(os.path.join(GLT, f + '.gltf'), n, 500)
warm = lambda c, nm: np.clip(c * np.array([1.12, 1.0, .88], np.float32) + .06, 0, 1)
for f, n, t in (('Prop_Desk_Medium', 'desk', 500), ('Prop_Desk_L', 'desk_l', 700), ('Prop_Chair', 'chair', 600), ('Prop_Locker', 'locker', 430), ('Prop_Shelves_WideTall', 'shelves', 1200),
                ('Prop_Shelves_WideShort', 'shelves_low', 900), ('Prop_Mug', 'mug', 300), ('Prop_Crate', 'crate', 700), ('Prop_Crate_Large', 'crate_l', 800), ('Prop_Barrel1', 'barrel', 500), ('Prop_SatelliteDish', 'dish', 900),
                ('Gun_Pistol', 'pistol', 600), ('Prop_HealthPack', 'medkit', 600)):
    bake(os.path.join(SCI, 'glTF', f + '.gltf'), n, t, recolor=warm)
os.makedirs(os.path.join(ROOT, 'assets/props'), exist_ok=True)
out = os.path.join(ROOT, 'assets/props/kit.glb')
write_glb(out, parts)
print(sum(len(p['t']) for p in parts), 'tris', os.path.getsize(out) // 1024, 'KB')

# ---- animated machines: keep skins and clips, drop everything but a small base-colour map
E = os.path.join(ROOT, 'assets/enemies'); os.makedirs(E, exist_ok=True)
for f, tx in (('EyeDrone', 'T_Enemies_BaseColor_png.png'), ('QuadShell', 'T_Enemies_BaseColor_png.png'), ('Trilobite', 'T_Enemies_Large_BaseColor.png')):
    j = json.load(open(os.path.join(SCI, 'glTF', f'Enemy_{f}.gltf')))
    for m in j['materials']:
        m.pop('normalTexture', None); m.get('pbrMetallicRoughness', {}).pop('metallicRoughnessTexture', None); m.get('pbrMetallicRoughness', {}).pop('baseColorTexture', None)
    j.pop('images', None); j.pop('textures', None); j.pop('samplers', None)
    b = j['buffers'][0]['uri']; shutil.copy(os.path.join(SCI, 'glTF', b), os.path.join(E, b))
    json.dump(j, open(os.path.join(E, f'{f}.gltf'), 'w'), separators=(',', ':'))
for tx, n in (('T_Enemies_BaseColor_png.png', 'machines.png'), ('T_Enemies_Large_BaseColor.png', 'machine_large.png')):
    im = np.asarray(Image.open(os.path.join(SCI, 'glTF', tx)).convert('RGB').resize((512, 512), Image.LANCZOS), np.float32) / 255
    Image.fromarray((comic(im, 7, 1.5) * 255).astype(np.uint8)).save(os.path.join(E, n))
print(os.listdir(E))
