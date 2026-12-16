# W19K2 (W18CV poz_yer.py; gi 6 artık Rig "l" eli): jest pozuna göre jest yapan elin bileği (omza göre; dışa +, yukarı, ileri; m), yay oturmuşken (gi aynı >=0,35 sn). Hedef (plan adım 5): dışa <= -0,08, ileri <= 0,27.
import sys, re
import numpy as np
K = []
for l in open(sys.argv[1], encoding="utf-8"):
    if l.startswith("JO ") and l.count("_b=") == 2:
        K.append(dict(re.findall(r"(\w+)=(\S+)", l)))
def v3(s): return np.array([float(x) for x in s.split(",")])
EL = {0: "r", 1: "iki", 2: "l", 3: "r", 4: "iki", 5: "r", 6: "l", 7: "l", 8: "r", 9: "iki", 10: "l"}
res = {}
for p in sorted(set(k["p"] for k in K)):
    P = [k for k in K if k["p"] == p]
    t = np.array([float(k["t"]) for k in P]); gi = np.array([int(k["gi"]) for k in P])
    bas = -1e9
    for i in range(len(P)):
        if i == 0 or gi[i] != gi[i - 1]:
            bas = t[i]
        g = gi[i]
        if g < 0 or t[i] - bas < 0.35:
            continue
        for y in (["r", "l"] if EL[g] == "iki" else [EL[g]]):
            o = v3(P[i][y + "_o"]); b = v3(P[i][y + "_b"])
            rel = b - o
            rel[0] *= np.sign(o[0])
            res.setdefault((P[0]["m"], g, y), []).append(rel)
for k in sorted(res):
    a = np.array(res[k])
    print("%-10s gi=%d %s n=%3d  dışa p50 %+.3f maks %+.3f | yukarı p50 %+.3f | ileri p50 %+.3f maks %+.3f" % (
        k[0], k[1], k[2], len(a), np.median(a[:, 0]), a[:, 0].max(), np.median(a[:, 1]), np.median(a[:, 2]), a[:, 2].max()))
