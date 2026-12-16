#!/usr/bin/env python3
"""W19-M G34 dokunuşu (_hip_sabitle'de tepki klibi boşta sayılır) için ayak kayması ölçüsü (stüdyo kol.csv fL/fR, kişi uzayı).
Kullanım: python3 -B olc_ayak.py <st/ad> <fps>
Her tepki (EMOTE bas .. son + 1 sn) penceresinde, yerde duran ayağın (y pencerenin en altının 2 cm üstünden aşağıda)
kare başı yatay yer değiştirmesi: kayma_max (cm/kare), kayma_top (cm, pencere toplamı). Kişi yerinde durur: ayak kayması
kişi uzayındaki yatay yol.
"""
import csv, re, sys
import numpy as np

d = sys.argv[1]
fps = float(sys.argv[2]) if len(sys.argv) > 2 else 15.0
rs = list(csv.DictReader(open(d + "/kol.csv")))
log = open(d + "/log.txt").read()
by = {}
for r in rs:
    by.setdefault(r["model"], {})[int(r["k"])] = r
bas = re.findall(r"EMOTE bas (\d+) (\S+) (\S+) (\d+)", log)
son = {(m, int(n)): int(k) for k, m, t, n in re.findall(r"EMOTE son (\d+) (\S+) (\S+) (\d+)", log)}
print("%-15s %-11s %9s %9s" % ("model", "tepki", "kayma_max", "kayma_top"))
ozet = {}
for k0, m, t, n in bas:
    k0 = int(k0)
    k1 = son.get((m, int(n)), k0 + int(3 * fps)) + int(1.0 * fps)
    R = by.get(m, {})
    ks = [k for k in range(k0, k1) if k in R and R[k].get("fLx", "") not in ("", None)]
    if len(ks) < 3:
        continue
    mx = 0.0
    top = 0.0
    for y in ("fL", "fR"):
        P = np.array([[float(R[k][y + c]) for c in "xyz"] for k in ks])
        taban = P[:, 1].min()
        yer = P[:, 1] < taban + 0.02
        for i in range(1, len(ks)):
            if yer[i] and yer[i - 1]:
                dv = np.hypot(P[i, 0] - P[i - 1, 0], P[i, 2] - P[i - 1, 2]) * 100
                mx = max(mx, dv)
                top += dv
    print("%-15s %-11s %9.2f %9.2f" % (m, t, mx, top))
    o = ozet.setdefault(t, [0.0, 0.0])
    o[0] = max(o[0], mx)
    o[1] = max(o[1], top)
print("ozet:", " ".join("%s %.2f/%.2f" % (t, v[0], v[1]) for t, v in ozet.items()))
