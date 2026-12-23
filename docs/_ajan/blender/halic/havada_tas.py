#!/usr/bin/env python3
"""kule_tepe2.glb KuleTepeD: yıkık dişin üstünde hiçbir şeye değmeyen iki taş kırığı havada duruyordu (en yakın taşa 4–5 cm). Ağın bağlı
parçaları bulunur; başka parçanın kutusuna 3 cm'den uzak duran küçük parçanın üçgenleri sıfırlanır (dosya boyu değişmez).
Kullanım: python3 havada_tas.py <glb> [<ad>]"""
import sys, json, struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
f = sys.argv[1]; b = bytearray(open(f, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o0 = 28 + n
def yer(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]; c = {"SCALAR": 1, "VEC3": 3}[a["type"]]
    return o0 + v.get("byteOffset", 0) + a.get("byteOffset", 0), t, a["count"], c, v.get("byteStride", 0)
for x in j["nodes"]:
    if "mesh" not in x or (len(sys.argv) > 2 and x["name"] != sys.argv[2]): continue
    for p in j["meshes"][x["mesh"]]["primitives"]:
        o, t, k, c, st = yer(p["attributes"]["POSITION"]); st = st or 12
        V = np.stack([np.frombuffer(b, t, 3, o + i * st) for i in range(k)]).astype(float)
        oi, ti, ki, _, _ = yer(p["indices"]); I = np.frombuffer(bytes(b), ti, ki, oi).copy().reshape(-1, 3)
        _, q = np.unique(np.round(V, 3), axis=0, return_inverse=True); q = q.ravel(); T = q[I.astype(int)]; m = q.max() + 1
        r = np.r_[T[:, 0], T[:, 1]]; s = np.r_[T[:, 1], T[:, 2]]; say, L = connected_components(coo_matrix((np.ones(len(r)), (r, s)), shape=(m, m)), directed=False); lv = L[q]
        K = [(V[lv == i].min(0), V[lv == i].max(0)) for i in range(say)]
        for i in range(say):
            a, e = K[i]
            if (e - a).max() > 0.40: continue
            d = min(np.linalg.norm(np.maximum(0, np.maximum(K[h][0] - e, a - K[h][1]))) for h in range(say) if h != i)
            if d > 0.03: I[lv[I[:, 0].astype(int)] == i] = 0; print(x["name"], "silinen kırık", a.round(2), e.round(2), "uzaklık %.3f" % d)
        b[oi:oi + ki * np.dtype(ti).itemsize] = I.astype(ti).tobytes()
open(f, "wb").write(bytes(b))
