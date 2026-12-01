#!/usr/bin/env python3
"""GLB eşya profili: uzun eksen boyunca dilim dilim öbür iki eksenin genişliği (kabza/siper/namlu bulmak için)."""
import json, struct, sys
import numpy as np

def oku(yol):
    b = open(yol, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    bin0 = 20 + jl
    bl = struct.unpack("<I", b[bin0:bin0 + 4])[0]
    bin_ = b[bin0 + 8:bin0 + 8 + bl]
    return j, bin_

def mat(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=float).reshape(4, 4).T
    M = np.eye(4)
    if "scale" in n:
        M = np.diag(list(n["scale"]) + [1.0]) @ M
    if "rotation" in n:
        x, y, z, w = n["rotation"]
        R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
        R4 = np.eye(4); R4[:3, :3] = R
        M = R4 @ M
    if "translation" in n:
        T = np.eye(4); T[:3, 3] = n["translation"]
        M = T @ M
    return M

def noktalar(yol):
    j, b = oku(yol)
    out = []
    def gez(i, P):
        n = j["nodes"][i]
        M = P @ mat(n)
        if "mesh" in n:
            for pr in j["meshes"][n["mesh"]]["primitives"]:
                a = j["accessors"][pr["attributes"]["POSITION"]]
                bv = j["bufferViews"][a["bufferView"]]
                off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
                st = bv.get("byteStride", 12)
                arr = np.frombuffer(b, dtype=np.float32, count=a["count"] * (st // 4), offset=off).reshape(-1, st // 4)[:, :3]
                h = np.c_[arr, np.ones(len(arr))] @ M.T
                out.append(h[:, :3])
        for c in n.get("children", []):
            gez(c, M)
    for s in j["scenes"][j.get("scene", 0)]["nodes"]:
        gez(s, np.eye(4))
    return np.vstack(out)

if __name__ == "__main__":
    p = noktalar(sys.argv[1])
    mn, mx = p.min(0), p.max(0)
    ext = mx - mn
    ax = int(np.argmax(ext))
    o = [i for i in range(3) if i != ax]
    ad = "xyz"
    print(f"aabb min {np.round(mn,3)} max {np.round(mx,3)} uzun={ad[ax]} {ext[ax]:.3f}")
    N = int(sys.argv[2]) if len(sys.argv) > 2 else 40
    kenar = np.linspace(mn[ax], mx[ax], N + 1)
    for k in range(N):
        m = (p[:, ax] >= kenar[k]) & (p[:, ax] <= kenar[k + 1])
        if m.sum() == 0:
            print(f"{kenar[k]:+.3f} bos"); continue
        q = p[m]
        g = [q[:, i].max() - q[:, i].min() for i in o]
        c = [(q[:, i].max() + q[:, i].min()) / 2 for i in o]
        print(f"{kenar[k]:+.3f} n={m.sum():5d} {ad[o[0]]}={g[0]:.3f}@{c[0]:+.3f} {ad[o[1]]}={g[1]:.3f}@{c[1]:+.3f}")
