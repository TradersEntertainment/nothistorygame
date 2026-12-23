import sys, os, json, glob, math, random
sys.path.insert(0, "/home/user/nothistorygame/docs/_kanit_semt/s2/arac")
import numpy as np
from shapely.geometry import Polygon, Point, LineString, MultiPoint
from shapely.ops import unary_union
import arsa
from arsa import *
import harita
S = os.path.dirname(os.path.abspath(__file__))
R = random.Random(int(sys.argv[1]) if len(sys.argv) > 1 else 5)
L0 = sorted((int(q[0].split("_")[-1]), q[1], q[3]) for q in J["eser"] if q[0].startswith("galata_suru_") and q[0].split("_")[-1].isdigit())
ic = Polygon([(a, b) for _, a, b in L0]).buffer(-7.5)
print("ic alan", ic.area)
E = []
for f in glob.glob(S + "/iz/ozel_galata*/*.json"):
    for q in json.load(open(f)):
        if len(q[1]) > 2 and not q[0].startswith(("ot_", "cali", "galata_doseme", "yol_")): E.append(q[1])
c = ic.centroid; r = 170
A = arsa.Arsa("dolgu", [(c.x, c.y, r)], 5, E)
A.icinde = lambda x, z: ic.contains(Point(x, z)) and al(SU_U, x, z) > 6
def occ_al(x, z):
    i, j = int((x - x0) / G), int((z - z0) / G); return occ[j, i]
eskibos = arsa.Arsa.bos
def bos(s, p, pay=.35):
    if not eskibos(s, p, pay): return False
    a, b, c2, d = p.bounds
    for x in np.arange(a + .5, c2, 1.0):
        for z in np.arange(b + .5, d, 1.0):
            if p.contains(Point(x, z)) and occ_al(x, z) not in (0, 5): return False
    return True
A.bos = bos.__get__(A)
print("occ degerleri", {int(v): int((occ == v).sum()) for v in np.unique(occ)})
ek = lambda a: json.load(open(f"{S}/ek_{a}.json"))
arsa.ROL["sira"] = (["ev_44_sira", "ev_56_sira"], [[-2.45, -5.2, 2.45, 5.0]])
arsa.ROL["kucuk"] = (["ev_9_sira"], [[-1.95, -4.3, 1.95, 4.2]])
L = []
for st in J["sokak"]:
    P = [tuple(p) for p in st["pts"]]
    if not any(ic.contains(Point(p)) for p in P): continue
    ls = LineString(P); en = st.get("w", st.get("en", 4.0))
    for yan in (1, -1):
        u = 1.0; m = 0
        while u < ls.length - 1:
            a = ls.interpolate(max(0, u - 1.5)); b = ls.interpolate(min(ls.length, u + 1.5)); o = ls.interpolate(u)
            t = math.atan2(b.y - a.y, b.x - a.x); n = (-math.sin(t) * yan, math.cos(t) * yan); y = math.atan2(-n[0], -n[1])
            ok = None
            for rol in (["ceneviz", "sira", "kucuk"] if m % 4 != 3 else ["sira", "ceneviz", "kucuk"]):
                iz = arsa.ROL[rol][1]; on = max(q[3] for q in iz); w = max(q[2] for q in iz) - min(q[0] for q in iz)
                for cek in (en / 2 + .9, en / 2 + 1.6, en / 2 + 2.6):
                    ok = A.dene(rol, o.x + n[0] * (on + cek), o.y + n[1] * (on + cek), y, 3.4)
                    if ok: break
                if ok: break
            if ok:
                m += 1; u += w + .25
            else: u += .7
print("ev", A.sayac)
# bahçeler: kalan boşlukta en büyük dikdörtgenler
BA = []
K = [p for p in A.kon]
for boy in ((14, 10), (11, 8), (9, 6.5), (7, 5)):
    for den in range(6000):
        a, b, c2, d = ic.bounds; x, z = R.uniform(a, c2), R.uniform(b, d)
        if not ic.contains(Point(x, z)) or occ_al(x, z) != 0: continue
        gx, gz = egim(x, z, 4.0); y = math.atan2(gx, gz) if math.hypot(gx, gz) > .03 else R.choice([.3, 1.9])
        p = don(kose((-boy[0] / 2, -boy[1] / 2, boy[0] / 2, boy[1] / 2)), x, z, y)
        if any(q.distance(p) < 1.3 for q in A.kon) or not A.bos(p, 1.0): continue
        A.kon.append(p); BA.append([round(x, 1), round(z, 1), round(math.degrees(y) % 360, 0), boy[0], boy[1], p])
print("bahce", len(BA))
KO = []
for tip, boy in (("tarh", (6.4, 6.4)), ("agac", (5.0, 5.0)), ("ot", (3.4, 3.4))):
    for den in range(5000):
        a, b, c2, d = ic.bounds; x, z = R.uniform(a, c2), R.uniform(b, d)
        if not ic.contains(Point(x, z)) or occ_al(x, z) not in (0, 5): continue
        gx, gz = egim(x, z, 4.0); g = math.hypot(gx, gz); y = math.atan2(gx, gz) if g > .03 else .3
        if tip == "tarh" and (g > .14 or occ_al(x, z) != 5 or sum(q[0] == "tarh" for q in KO) >= 14): continue
        p = don(kose((-boy[0] / 2, -boy[1] / 2, boy[0] / 2, boy[1] / 2)), x, z, y)
        if any(q.distance(p) < (.5 if tip == "ot" else 1.2) for q in A.kon) or not A.bos(p, .8): continue
        A.kon.append(p); KO.append([tip, round(x, 1), round(z, 1), round(math.degrees(y) % 360, 0), p])
print("koru", len(KO), {k: sum(q[0] == k for q in KO) for k in ("tarh", "agac", "ot")})
kay = [{"iz": list(p.exterior.coords)} for q in A.L for p in q["iz"]] + [{"iz": list(q[5].exterior.coords), "renk": (30, 160, 60, 150)} for q in BA] + [{"iz": e, "renk": (200, 40, 160, 110)} for e in E] + [{'iz': list(q[4].exterior.coords), 'renk': (90, 220, 90, 120)} for q in KO]
a, b, c2, d = ic.bounds
harita.ciz((a + c2) / 2 / .35, -(b + d) / 2 / .35, max(c2 - a, d - b) / 2 + 6, S + "/dolgu.png", kay, 4.5, [])
json.dump({"ev": [[q["parca"], round(q["x"], 1), round(q["z"], 1), round(math.degrees(q["yaw"]) % 360, 1)] for q in A.L], "bahce": [q[:5] for q in BA], "koru": [q[:4] for q in KO]}, open(S + "/dolgu.json", "w"))
