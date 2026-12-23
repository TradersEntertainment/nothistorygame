#!/usr/bin/env python3
"""azalt.py (F2): süs atlaslı ağların üçgenini azaltır (kenar toplama); UV ve boya aradeğerlenir, normal ince ağdan alınır: kıvrım gölgesi aynı kalır.
  CIKTI=… python3 azalt.py huzur_sus .45 huzur_ipek .28 …      ince hâli CIKTI/ham/<ad>.i3d"""
import os, sys, shutil, numpy as np, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.environ["P15"]+"/arac")
import i3d
from scipy.spatial import cKDTree
CIKTI = os.environ["CIKTI"]
def azalt(a, oran):
    P, I = a["P"].astype(float), a["I"][:, [0, 2, 1]]; N = a["N"].astype(float); N /= np.linalg.norm(N, axis=1)[:, None]+1e-12
    w, ters = np.unique(np.round(P*2e4).astype(np.int64), axis=0, return_inverse=True); ters = ters.reshape(-1); Q = np.zeros((len(w), 3)); Q[ters] = P; F = ters[I]; iyi = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F, K = F[iyi], I[iyi]
    # aynı üç köşeli yüz (bezin iki yanı) Blender'da ikizdir: ikinciyi ayrı köşelere taşı
    s = np.sort(F, 1); _, ilk = np.unique(s, axis=0, return_index=True); ik = np.ones(len(F), bool); ik[ilk] = False
    if ik.any(): u, t = np.unique(F[ik], return_inverse=True); F[ik] = len(Q)+t.reshape(-1, 3); Q = np.r_[Q, Q[u]]
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new("m"); me.from_pydata(Q.tolist(), [], F.tolist()); L = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", L); assert (L.reshape(-1, 3) == F).all(); k = K.reshape(-1)
    for ad, v in (("u1", a["UV"]), ("u2", a["UV2"])):
        if v is not None: l = me.uv_layers.new(name=ad); l.data.foreach_set("uv", v[k].astype(np.float32).ravel())
    c = me.color_attributes.new("c", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", (a["C"][k]/255.).astype(np.float32).ravel()); ob = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(ob); m = ob.modifiers.new("d", "DECIMATE"); m.ratio = oran; m.use_collapse_triangulate = True
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); n = len(e.loops); al = lambda d, ad, g: (lambda b: (d.foreach_get(ad, b), b.reshape(-1, g))[1])(np.zeros(len(d)*g, np.float32)); V = al(e.vertices, "co", 3); li = np.zeros(n, np.int32); e.loops.foreach_get("vertex_index", li); assert n == 3*len(e.polygons)
    p = V[li].astype(float); uv = al(e.uv_layers["u1"].data, "uv", 2); u2 = al(e.uv_layers["u2"].data, "uv", 2) if a["UV2"] is not None else None; col = al(e.color_attributes["c"].data, "color", 4)
    T = p.reshape(-1, 3, 3); fn = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); al_ = np.linalg.norm(fn, axis=1); fn = np.repeat(fn/(al_[:, None]+1e-15), 3, 0); d, j = cKDTree(P).query(p, k=12); q = (N[j]*fn[:, None]).sum(-1); pu = q-d/(d[:, :1]+.004)*.15; b = pu.argmax(1); nn = N[j[np.arange(n), b]]; kotu = q[np.arange(n), b] < .2; nn[kotu] = fn[kotu]
    X = np.c_[np.round(p*2e4), np.round(nn*60), np.round(uv*8192)]; _, i, t = np.unique(X, axis=0, return_index=True, return_inverse=True); D = t.reshape(-1, 3); D = D[(al_ > 1e-12) & (D[:, 0] != D[:, 1]) & (D[:, 1] != D[:, 2]) & (D[:, 0] != D[:, 2])]
    return {"P": p[i], "N": nn[i], "UV": uv[i], "UV2": None if u2 is None else u2[i], "C": np.rint(np.clip(col[i], 0, 1)*255).astype(np.uint8), "O": np.zeros(len(i)), "I": D[:, [0, 2, 1]]}
if __name__ == "__main__":
    os.makedirs(CIKTI+"/ham", exist_ok=True)
    for ad, o in zip(sys.argv[1::2], sys.argv[2::2]):
        y, h = f"{CIKTI}/{ad}.i3d", f"{CIKTI}/ham/{ad}.i3d"
        if not os.path.exists(h) or os.path.getmtime(y) > os.path.getmtime(h)+1 and i3d.oku(y)["b"].get("azaltildi") is None: shutil.copy2(y, h)
        a = i3d.oku(h); b = i3d.yaz(y, azalt(a, float(o)), ad=ad); os.utime(y, (os.path.getmtime(h),)*2); print(ad, len(a["I"]), "→", b["ucgen"], os.path.getsize(y)//1024, "KB", flush=True)
