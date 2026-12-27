"""Kapalı hacim denetimi: içeriden her yöne ışın. Oyundaki gibi arkadan bakılan üçgen YOK sayılır; hiçbir şeye çarpmadan çıkan ışın = gök sızıntısı.
kullanım: BETIK=sizinti.py salon.sh [ışın/nokta]  → sızan ışınların duvarı kestiği yerler, 0,25 m'lik kümelerle"""
import sys, collections, numpy as np, i3d
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
from salon import CIKTI, XW, XE, ZI, YN
def yukle():
    T = []
    for ad in ("salon_ic", "salon_sus", "salon_taht", "salon_gun"): a = i3d.oku(f"{CIKTI}/{ad}.i3d"); T.append(a["P"].astype(np.float64)[a["I"]])
    return np.concatenate(T)
def isin(sah, T, NR, o, d, en=10):
    """önden vurana kadar sürer; dönüş: hiç çarpmayan"""
    ac = np.arange(len(o)); o = o.copy(); kac = np.zeros(len(o), bool)
    for _ in range(en):
        R = sah.run(o[ac].astype(np.float32), d[ac].astype(np.float32), output=1); p, t = np.asarray(R["primID"]), np.asarray(R["tfar"]); v = p >= 0; kac[ac[~v]] = True; ac, p, t = ac[v], p[v], t[v]
        ark = (NR[p]*d[ac]).sum(1) >= 0; ac, t = ac[ark], t[ark]; o[ac] += d[ac]*(t[:, None]+1e-4)
        if not len(ac): break
    return kac
if __name__ == "__main__":
    T = yukle(); n = int(sys.argv[1]) if len(sys.argv) > 1 else 400000; NR = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); yer = (abs(T[..., 1].mean(1)) < .02) & (abs(NR[:, 1]) > .9*np.linalg.norm(NR, axis=1)); NR *= np.sign(NR[yer, 1].sum())
    sah = rtcore_scene.EmbreeScene(); TriangleMesh(sah, T.astype(np.float32)); r = np.random.default_rng(7); K = collections.Counter(); top = 0
    for g in [(x, y, z) for x in (-2.2, 3.0, 8.6) for z in (-6.3, 0., 6.3) for y in (1.62,)]+[(0., 4.6, 0.), (6., 4.6, 0.)]:
        d = r.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; o = np.tile(np.array(g, float), (n, 1)); k = isin(sah, T, NR, o, d)
        with np.errstate(divide="ignore"): t = np.min(np.where(d > 0, (np.array([XE, YN, ZI])-g)/d, (np.array([-6.3, -.02, -ZI])-g)/d), axis=1)
        q = (o+d*t[:, None])[k]; kapi = (q[:, 0] > XE-.01) & (abs(q[:, 2]) < 1.32) & (q[:, 1] < 3.72); q = q[~kapi]; top += len(q); [K.update([tuple(np.round(a/.25)*.25)]) for a in q]
    print(f"SIZINTI isin={n*11} sizan={top} oran={top/(n*11):.2e}"); [print("  ", *a, c) for a, c in K.most_common(24)]
