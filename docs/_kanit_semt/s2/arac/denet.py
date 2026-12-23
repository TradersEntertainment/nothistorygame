#!/usr/bin/env python3
"""Semt haritası ve yer denetimi. Konumlar v2 metresi (x doğu, z güney).
   IZGARA=… DOK=<S2_DOK klasörü> python3 denet.py x z yarıçap çıktı.png     → 1200 px harita (10 m ızgara, kot çizgileri 1 m) + o alandaki parçaların denetimi
   IZGARA=… DOK=… python3 denet.py <semt adı>                              → yalnız denetim (IC = eski katıya girme, YOL = sokağın üstünde katı, SU, BIRBIRI)
Harita: bej boş arsa · gri yol · mavi su · turuncu ev · mor eser · koyu çizgi eski katı kutu · mavi/yeşil parça (S2'nin dizdikleri; koyu mavi katı)."""
import json, math, os, sys, glob
import numpy as np
from PIL import ImageDraw
from shapely.geometry import Polygon
from shapely.strtree import STRtree
os.environ.setdefault("PARCA", "/home/user/tradersentertainment/parca")
import harita
from arsa import C, J, H, SU, YOL_U, SU_U, al, don, kose
DOK = os.environ.get("DOK", "")


def dok(ad=None):
    o = []
    for f in sorted(glob.glob(DOK + "/*.json")):
        s = os.path.basename(f)[:-5]
        if ad is None or s == ad: o += [(s, *q) for q in json.load(open(f))]
    return o


def denetle(L):
    if not L: return
    xs = [p[0] for q in L for p in q[2]]; zs = [p[1] for q in L for p in q[2]]
    if not xs: return
    a, b, c, d = min(xs) - 5, max(xs) + 5, min(zs) - 5, max(zs) + 5
    K, N = [], []
    for ad, kl in C.items():
        for k in kl:
            p = Polygon(k["p"])
            if not p.is_valid or p.area > 900 or p.area < .05: continue
            x, z = p.centroid.x, p.centroid.y
            if not (a < x < b and c < z < d) or k["y"][1] < al(H, x, z) + .25 or k["y"][0] > al(H, x, z) + 4: continue
            K.append(p); N.append(k.get("ad", ad) if isinstance(k, dict) else ad)
    for q in J["ev"]:
        if a < q[0] < b and c < q[1] < d: K.append(don(kose((-q[4] / 2, -q[5] / 2, q[4] / 2, q[5] / 2)), q[0], q[1], q[2])); N.append("ev")
    T = STRtree(K) if K else None; say = {}
    P = [(s, ad, Polygon(p).buffer(0) if len(p) > 2 else None, y, kati) for s, ad, p, y, kati in L]
    def yaz(tur, ad, p, ek=""):
        say[tur] = say.get(tur, 0) + 1
        if say[tur] <= 12: print(f"  {tur:8s} {ad:22s} x={p.centroid.x:.1f} z={p.centroid.y:.1f} {ek}")
    for s, ad, p, y, kati in P:
        if p is None or p.is_empty: continue
        if T is not None:
            t = max(((K[i].intersection(p).area, N[i]) for i in T.query(p)), default=(0, ""))
            if t[0] > max(.25, .06 * p.area): yaz("IC", ad, p, f"{t[1]} ile {t[0]:.1f} m²")
            elif t[0] > .03 and p.area > 6 and not ad.startswith(("ot_", "cali")): yaz("GOVDE", ad, p, f"{t[1]} (ağaç gövdesi ya da direk içinde)")
        if kati and al(YOL_U, p.centroid.x, p.centroid.y) < 1.0: yaz("YOL", ad, p)
        if kati and al(SU_U, p.centroid.x, p.centroid.y) < .5: yaz("SU", ad, p)
    kt = [q for q in P if q[4] and q[2] is not None and not q[2].is_empty]; tt = STRtree([q[2] for q in kt]) if kt else None
    for i, q in enumerate(kt):
        for j in tt.query(q[2]):
            if j > i and q[2].intersection(kt[j][2]).area > .12 * min(q[2].area, kt[j][2].area): yaz("BIRBIRI", q[1], q[2], kt[j][1])
    print("S2DENET parca=%d kati=%d %s" % (len(P), len(kt), " ".join(f"{k}={v}" for k, v in sorted(say.items())) or "TEMIZ"))


if __name__ == "__main__":
    if len(sys.argv) == 2: denetle(dok(sys.argv[1])); sys.exit()
    x, z, r = map(float, sys.argv[1:4]); o = 600 / r
    L = [q for q in dok() if q[2] and math.hypot(q[2][0][0] - x, q[2][0][1] - z) < r * 1.5]
    KU = [k for kl in C.values() for k in kl if math.hypot(k["p"][0][0] - x, k["p"][0][1] - z) < r * 1.5]
    im = harita.ciz(x / .35, -z / .35, r, sys.argv[4], [{"iz": q[2], "renk": (30, 70, 200, 150) if q[4] else (40, 150, 70, 130)} for q in L if len(q[2]) > 2], o, KU)
    d = ImageDraw.Draw(im, "RGBA")
    for g in range(int((x - r) // 10) * 10, int(x + r) + 10, 10):
        u = (g - x + r) * o; d.line([(u, 0), (u, 1200)], fill=(0, 0, 0, 60 if g % 50 else 140)); d.text((u + 2, 2), str(g), fill=(180, 0, 0))
    for g in range(int((z - r) // 10) * 10, int(z + r) + 10, 10):
        u = (g - z + r) * o; d.line([(0, u), (1200, u)], fill=(0, 0, 0, 60 if g % 50 else 140)); d.text((2, u + 2), str(g), fill=(180, 0, 0))
        if g % 20 == 0:
            for gx in range(int((x - r) // 20) * 20, int(x + r) + 20, 20): d.text(((gx - x + r) * o + 3, u + 12), "%.1f" % al(H, gx, g), fill=(0, 90, 0))
    im.save(sys.argv[4]); denetle(L)
