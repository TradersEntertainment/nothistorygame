"""pisir.py (F2): iç mekân ışığı köşelere pişer. COLOR.r = kandil ve mum (sıcak), COLOR.g = pencere ve kapıdan gelen gün; bizans_ic_kit.gd malzeme("ic") bu iki payı iki renge çevirir.
OmniLight'lar yalnız kişileri aydınlatır (kit katmanı 11 onların dışında): hem gölgeli hem ucuz."""
import os, math, numpy as np
import i3d, kit15
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
def _kes(sc, o, d, uz): s = sc.run(o.astype(np.float32), d.astype(np.float32), output=1); return (s["primID"] >= 0) & (s["tfar"] < uz)
def isikla(P, N, D, lamba, pencere, ortam=.05, ortam_g=.03, uz=2.2, engel=None, n_l=6, isin=96, tohum=5, sekme=.22):
    """lamba: [(x, y, z, I[, yarıçap])] · pencere: [(o, u, v, n, E)] (dikdörtgenin köşesi, iki kenarı, içeri normal, güç) → (r, g) doğrusal, kırpılmamış"""
    Q, T = P, D
    if engel is not None: T = np.concatenate([D, engel[1]+len(P)]); Q = np.concatenate([P, engel[0]])
    sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, Q[T].astype(np.float32)); rr = np.random.default_rng(tohum); o = P+N*.012; ao = kit15.isik(P, N, D, (), None, isin, uzak=uz, golge=engel); ao = np.clip(ao[0]+ao[1], 0, 1.15); R = np.zeros(len(P)); G = np.zeros(len(P)); Rh = np.zeros(len(P))
    for L in lamba:
        c = np.array(L[:3], float); I = L[3]; yr = L[4] if len(L) > 4 else .06; d0 = np.linalg.norm(c-P, axis=1); a = np.flatnonzero(d0 < 9.); Rh[a] += I/(d0[a]**2+1.2)
        for _ in range(n_l): p = c+rr.normal(0, yr*.6, 3); d = p-o[a]; u = np.linalg.norm(d, axis=1); d = d/u[:, None]; cs = (N[a]*d).sum(1); b = cs > .001; k = np.zeros(len(a)); e = ~_kes(sc, o[a][b], d[b], np.maximum(u[b]-.10-yr, .01)); k[b] = e*cs[b]*I/(u[b]**2+.03); R[a] += k/n_l
    for q in pencere:
        q0, u_, v_, nn, E = (np.asarray(x, float) for x in q); A = np.linalg.norm(np.cross(u_, v_))
        for i in range(3):
            for j in range(3): p = q0+u_*(i+rr.random())/3+v_*(j+rr.random())/3; d = p-o; u = np.linalg.norm(d, axis=1); d = d/u[:, None]; cs = (N*d).sum(1); cw = -(d@nn); b = np.flatnonzero((cs > .001) & (cw > .001) & (u < 14)); e = ~_kes(sc, o[b], d[b], u[b]-.05); G[b] += e*cs[b]*cw[b]*E*A/(u[b]**2+.2)/9
    return R*(.55+.45*ao)+ao*(ortam+sekme*Rh*.35), G*(.55+.45*ao)+ao*ortam_g
def yaz(ad, ag, lamba, pencere, CIKTI, kr=1., kg=1., **k):
    P, N, UV, U2, K, D = ag.bir(); r, g = isikla(P, N, D, lamba, pencere, **k); O = np.rint(K[:, 0])+32*np.rint(K[:, 1])+4096*np.rint(K[:, 4]*63)+262144*np.rint(K[:, 5]*63); print("  r %5/50/95", np.percentile(r*kr, [5, 50, 95, 99]).round(3), "g", np.percentile(g*kg, [5, 50, 95, 99]).round(3))
    a = {"P": P, "N": N, "UV": UV, "UV2": None, "C": np.rint(np.clip(np.stack([r*kr, g*kg, K[:, 3], K[:, 2]], 1), 0, 1)*255).astype(np.uint8), "O": O, "I": D[:, [0, 2, 1]]}; b = i3d.yaz(f"{CIKTI}/{ad}.i3d", a, ad=ad); print(ad, b["ucgen"], b["alt"], b["ust"], os.path.getsize(f"{CIKTI}/{ad}.i3d")//1024, "KB", flush=True); return a
def yaz_sus(ad, ag, lamba, pencere, CIKTI, **k):
    """süs atlaslı ağ (bizans.gdshader): COLOR düzeni aynı"""
    P, N, UV, U2, K, D = ag.bir(); r, g = isikla(P, N, D, lamba, pencere, **k); a = {"P": P, "N": N, "UV": UV, "UV2": None, "C": np.rint(np.clip(np.stack([r, g, K[:, 3], K[:, 2]], 1), 0, 1)*255).astype(np.uint8), "O": np.zeros(len(P)), "I": D[:, [0, 2, 1]]}; b = i3d.yaz(f"{CIKTI}/{ad}.i3d", a, ad=ad); print(ad, b["ucgen"], b["alt"], b["ust"], os.path.getsize(f"{CIKTI}/{ad}.i3d")//1024, "KB", flush=True)
