# havada.py [ad…] : k0'da (ve k1'de) hiçbir yere değmeyen parça var mı? Birbirine 6 cm'den yakın parçalar bir sayılır; yere ya da ana kütleye bağlanmayan kümeleri yazar
import sys, os, json, struct, glob, numpy as np; import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
C = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "cikti")
def oku(f):
    b = open(f, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20+n]); B = b[20+n+8:]; TIP = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8, 5122: np.int16, 5120: np.int8}; BO = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    def al(i):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; t = TIP[a["componentType"]]; k = BO[a["type"]]; o = v.get("byteOffset", 0)+a.get("byteOffset", 0); s = v.get("byteStride", 0); e = k*np.dtype(t).itemsize
        if s and s != e: return np.stack([np.frombuffer(B, t, k, o+s*q) for q in range(a["count"])])
        return np.frombuffer(B, t, a["count"]*k, o).reshape(-1, k)
    for nd in J["nodes"]:
        if "mesh" not in nd: continue
        V, F, o = [], [], 0
        for p in J["meshes"][nd["mesh"]]["primitives"]: v = al(p["attributes"]["POSITION"]); f = al(p["indices"]).reshape(-1, 3).astype(int); V.append(v); F.append(f+o); o += len(v)
        yield nd["name"], np.concatenate(V).astype(float), np.concatenate(F)
def bak(V, F, r=0.06):
    _, g = np.unique(np.round(V*500).astype(np.int64), axis=0, return_inverse=True); g = g.reshape(-1); at = np.arange(g.max()+1)
    def kok(i):
        while at[i] != i: at[i] = at[at[i]]; i = at[i]
        return i
    for a, b, c in g[F]: ra, rb, rc = kok(a), kok(b), kok(c); at[rb] = ra; at[kok(rc)] = ra
    K = np.array([kok(i) for i in g[F[:, 0]]]); T = BVHTree.FromPolygons(V.tolist(), F.tolist(), epsilon=0.0); boy = {k: (K == k).sum() for k in np.unique(K)}; ana = max(boy, key=boy.get)
    for i, j in T.overlap(T):      # birbirinin içinden geçen üçgenler (kasnak damın içine girer)
        a, b = kok(K[i]), kok(K[j])
        if a != b: at[a] = b
    for k in sorted(boy, key=boy.get):
        if boy[k] > 400: continue
        ix = np.unique(F[K == k]); ix = ix[:: max(1, len(ix)//24)]; Q = np.concatenate([V[ix], V[F[K == k]].mean(1)[:: max(1, boy[k]//16)]])
        for p in Q:
            for _, _, i, _ in T.find_nearest_range(Vector(p), r):
                a, b = kok(K[i]), kok(k)
                if a != b: at[a] = b
    R = np.array([kok(k) for k in K]); s = []
    yer = {k for k in np.unique(R) if V[F[R == k]][..., 1].min() < 0.12}; ana = max(np.unique(R), key=lambda k: (R == k).sum())
    for k in np.unique(R):
        if k == ana or k in yer: continue
        P = V[F[R == k]].reshape(-1, 3); s.append(((R == k).sum(), P.min(0).round(2).tolist(), P.max(0).round(2).tolist()))
    return s
if __name__ == "__main__":
    for ad in sys.argv[1:] or [os.path.basename(f)[:-4] for f in sorted(glob.glob(C+"/*.glb"))]:
        for n, V, F in oku(f"{C}/{ad}.glb"):
            if n.endswith("k2"): continue
            s = bak(V, F); print(n, "TEMİZ" if not s else f"{len(s)} KÜME HAVADA", *[f"\n   {a} üçgen {b} … {c}" for a, b, c in s[:8]], flush=True)
