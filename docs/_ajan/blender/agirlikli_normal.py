# agirlikli_normal.py <girdi.glb> <çıktı.glb> : pahlı düz yüzlerde "yastık" gölgelemeyi giderir.
# Köşe normali = yumuşak kümedeki yüz normallerinin alan × açı ağırlıklı toplamı (Blender "Weighted Normal"). Sert kenarlar (aynı yerde ayrı normal) korunur.
# YALNIZ kendi üstüne pişen modeller için (pisir2.py). Ayrıntılı modelden pişen (sur, top) modelde telafi dokunun içindedir: UYGULAMA.
import sys, struct, json, numpy as np
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
def isle(gir, cik):
    b = bytearray(open(gir, 'rb').read()); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); o0 = 28 + n; yapilan = set(); ozet = []
    def bak(i, c):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(CT[a['componentType']]); st = v.get('byteStride', 0) or c*t.itemsize
        return np.ndarray((a['count'], c), t, b, o0 + v.get('byteOffset', 0) + a.get('byteOffset', 0), (st, t.itemsize))
    for m in j['meshes']:
        for q in m['primitives']:
            A = q['attributes']
            if 'NORMAL' not in A or A['NORMAL'] in yapilan or q.get('mode', 4) != 4: continue
            yapilan.add(A['NORMAL']); assert 'TANGENT' not in A
            P = bak(A['POSITION'], 3).astype(np.float64); N = bak(A['NORMAL'], 3); I = bak(q['indices'], 1)[:, 0].astype(np.int64).reshape(-1, 3)
            an = np.concatenate([np.round(P*2e4), np.round(N.astype(np.float64)*500)], 1).astype(np.int64); _, k = np.unique(an, axis=0, return_inverse=True); k = k.reshape(-1)
            V = P[I]; f = np.cross(V[:, 1]-V[:, 0], V[:, 2]-V[:, 0]); al = np.linalg.norm(f, axis=1); fn = f / np.maximum(al, 1e-20)[:, None]; T = np.zeros((k.max()+1, 3))
            for c in range(3):
                x = V[:, (c+1) % 3]-V[:, c]; y = V[:, (c+2) % 3]-V[:, c]; ac = np.arccos(np.clip((x*y).sum(1)/np.maximum(np.linalg.norm(x, axis=1)*np.linalg.norm(y, axis=1), 1e-20), -1, 1))
                np.add.at(T, k[I[:, c]], fn*(al*ac)[:, None])
            u = np.linalg.norm(T, axis=1); Y = (T/np.maximum(u, 1e-20)[:, None])[k]; iyi = (u[k] > 1e-16) & ((Y*N).sum(1) > 0.0)
            ozet.append((m.get('name'), int((~iyi).sum()), len(P))); N[iyi] = Y[iyi].astype(np.float32)
    open(cik, 'wb').write(b); return ozet
if __name__ == '__main__': print(sys.argv[1].split('/')[-2:], isle(sys.argv[1], sys.argv[2]))
