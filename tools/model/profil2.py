#!/usr/bin/env python3
"""GLB eşya profili (yüzey örneklemeli): uzun eksen boyunca dilimlerde öbür iki eksenin genişliği."""
import json, struct, sys
import numpy as np
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from profil import oku, mat

def yuzey(yol, ornek=200000):
    j, b = oku(yol)
    tris = []
    def acc(i):
        a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        ct = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a["componentType"]]
        nc = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        st = bv.get("byteStride", np.dtype(ct).itemsize * nc)
        raw = np.frombuffer(b, dtype=np.uint8, count=st * (a["count"] - 1) + np.dtype(ct).itemsize * nc, offset=off)
        out = np.lib.stride_tricks.as_strided(raw.view(np.uint8), shape=(a["count"], np.dtype(ct).itemsize * nc), strides=(st, 1)).copy().view(ct).reshape(a["count"], nc)
        return out
    def gez(i, P):
        n = j["nodes"][i]; M = P @ mat(n)
        if "mesh" in n:
            for pr in j["meshes"][n["mesh"]]["primitives"]:
                v = acc(pr["attributes"]["POSITION"]).astype(float)
                v = (np.c_[v, np.ones(len(v))] @ M.T)[:, :3]
                ix = acc(pr["indices"]).reshape(-1).astype(np.int64) if "indices" in pr else np.arange(len(v))
                tris.append(v[ix.reshape(-1, 3)])
        for c in n.get("children", []):
            gez(c, M)
    for s in j["scenes"][j.get("scene", 0)]["nodes"]:
        gez(s, np.eye(4))
    T = np.vstack(tris)
    A = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2
    rng = np.random.default_rng(1)
    sec = rng.choice(len(T), size=ornek, p=A / A.sum())
    r1 = np.sqrt(rng.random(ornek)); r2 = rng.random(ornek)
    t = T[sec]
    return (1 - r1)[:, None] * t[:, 0] + (r1 * (1 - r2))[:, None] * t[:, 1] + (r1 * r2)[:, None] * t[:, 2]

if __name__ == "__main__":
    p = yuzey(sys.argv[1])
    N = int(sys.argv[2]) if len(sys.argv) > 2 else 40
    mn, mx = p.min(0), p.max(0); ext = mx - mn
    ax = int(sys.argv[3]) if len(sys.argv) > 3 else int(np.argmax(ext))
    o = [i for i in range(3) if i != ax]; ad = "xyz"
    print(f"aabb min {np.round(mn,3)} max {np.round(mx,3)} eksen={ad[ax]} {ext[ax]:.3f}")
    kenar = np.linspace(mn[ax], mx[ax], N + 1)
    for k in range(N):
        m = (p[:, ax] >= kenar[k]) & (p[:, ax] <= kenar[k + 1])
        if m.sum() < 5:
            print(f"{kenar[k]:+.3f} bos"); continue
        q = p[m]
        g = [np.percentile(q[:, i], 98) - np.percentile(q[:, i], 2) for i in o]
        c = [(np.percentile(q[:, i], 98) + np.percentile(q[:, i], 2)) / 2 for i in o]
        print(f"{kenar[k]:+.3f} n={m.sum():6d} {ad[o[0]]}={g[0]:.3f}@{c[0]:+.3f} {ad[o[1]]}={g[1]:.3f}@{c[1]:+.3f}")
