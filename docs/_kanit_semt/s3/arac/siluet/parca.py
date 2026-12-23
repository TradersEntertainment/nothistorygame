# P12/P14 .glb uzak kademesi (k2) → üçgen listesi (köşe, normal, renk): atlas rengi üçgen başına ortalanır, doku kalmaz
import json, struct, os, numpy as np
from PIL import Image
KOK = os.environ.get('KOY', '/tmp/claude-0/s/883452612122/scratchpad/koy') + '/%s/devir/ist3d/%s/cikti/'
_atlas = {}
def atlas(p, h):
    if (p, h) not in _atlas:
        a = Image.open((KOK % (p, p)) + f'{p}_{h}_renk.webp').convert('RGB'); a = a.resize((a.width // 2, a.height // 2), Image.BOX)
        x = np.asarray(a, np.float32) / 255; _atlas[(p, h)] = np.where(x <= .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4)
    return _atlas[(p, h)]
B = np.array([(a / 5, b / 5) for a in range(6) for b in range(6 - a)])          # 21 örnek
B = np.c_[1 - B.sum(1), B] * .94 + .02
def oku(ad, k=2, ek=()):
    p = 'p12' if os.path.exists((KOK % ('p12', 'p12')) + ad + '.glb') else 'p14'
    b = open((KOK % (p, p)) + ad + '.glb', 'rb').read(); jl = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + jl]); veri = b[28 + jl:]
    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]; T = {5126: '<f4', 5121: 'u1', 5123: '<u2', 5125: '<u4'}[a['componentType']]
        n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; o = bv.get('byteOffset', 0) + a.get('byteOffset', 0); st = bv.get('byteStride', 0); sz = np.dtype(T).itemsize * n
        if st and st != sz: x = np.stack([np.frombuffer(veri, T, n, o + q * st) for q in range(a['count'])])
        else: x = np.frombuffer(veri, T, n * a['count'], o).reshape(a['count'], n)
        return x.astype(np.float32) / (255 if a.get('normalized') else 1)
    V, N, C, H = [], [], [], []
    for m in j['meshes']:
        if m['name'] != f'{ad}_k{k}' and m['name'] not in ek: continue
        for pr in m['primitives']:
            at = pr['attributes']; ix = acc(pr['indices']).astype(int).reshape(-1, 3); mad = j['materials'][pr['material']]['name']; h = mad[-1]
            v, n, u, c = (acc(at[q]) for q in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0'))
            h2 = {'e': 'd', 'v': 'h'}.get(h, h); A = atlas(mad[:3], h2); uv = np.einsum('sk,tkc->tsc', B, u[ix]) % 1.0
            r = A[(uv[..., 1] * A.shape[0]).astype(int) % A.shape[0], (uv[..., 0] * A.shape[1]).astype(int) % A.shape[1]].mean(1)
            ort = c[ix][..., 0].mean(1) if h in 'abcd' else np.full(len(ix), .5)
            V.append(v[ix]); N.append(n[ix]); C.append(r * (.55 + .9 * np.clip(ort, 0, 1))[:, None] if h in 'abcd' else r); H += [h] * len(ix)
    return np.concatenate(V), np.concatenate(N), np.concatenate(C), np.array(H)
if __name__ == '__main__':
    for ad in 'ayasofya ayairini havariyun pantokrator khora pammakaristos studios tekfur blakherna polyeuktos altin_kapi galata_kulesi konstantin_sutunu theodosius_sutunu marcianus_sutunu iustinianos_sutunu dikili_tas kilise_hac kilise_tek kilise_yikik zafer_taki bukoleon buyuk_saray san_domenico'.split():
        v, n, c, h = oku(ad); lo, hi = v.reshape(-1, 3).min(0), v.reshape(-1, 3).max(0)
        print(ad, len(v), np.round(lo, 1), np.round(hi, 1), 'renk', np.round((c.mean(0)) ** (1 / 2.2), 2), {x: int((h == x).sum()) for x in set(h)})
