#!/usr/bin/env python3
"""W19-M adım 12 ölçüsü (stüdyo e2): tepki klibi boyunca omuz kayması ve klipten çıkış hızı.
Kullanım: python3 -B olc_e2.py <st/ad> <fps>
  klip   : kol.csv anim sütununda BOSTA dışı (idle/standing_relax/look_around/walk/run değil) ardışık kareler
  omuz_z : klip boyunca iki omzun ortasının kişi uzayında öne (z) en büyük kayması, klip öncesi kareye göre (m)
  omuz_xz: aynı, yatay düzlemde (m)
  boyun_z/boyun_xz: boyun kemiğiyle aynı ölçü (gövdenin kayması; omuz kemiği kol kavuşturunca öne çıkar)
  cikis  : klip bitişinden sonraki 1,2 sn'de iki elin en büyük hızı (m/s), tek kare en büyük yer değiştirme (cm)
"""
import csv, sys
import numpy as np

d = sys.argv[1]
fps = float(sys.argv[2]) if len(sys.argv) > 2 else 15.0
BOS = {"", "idle", "standing_relax", "look_around", "walk", "run"}
rs = list(csv.DictReader(open(d + "/kol.csv")))
by = {}
for r in rs:
    by.setdefault(r["model"], []).append(r)
print("%-15s %-20s %5s %6s %6s %7s %7s %6s %6s" % ("model", "klip", "sn", "omuz_z", "omuz_xz", "boyun_z", "boyun_xz", "cikis", "kare"))
for m, L in by.items():
    k = np.array([int(r["k"]) for r in L])
    P = {y: np.array([[float(r[y + c]) for c in "xyz"] for r in L]) for y in ["hL", "hR", "sL", "sR"]}
    P["n"] = np.array([[float(r.get("n" + c) or "nan") for c in "xyz"] for r in L])
    om = (P["sL"] + P["sR"]) / 2
    an = [r["anim"] for r in L]
    i = 0
    while i < len(an):
        if an[i] in BOS:
            i += 1
            continue
        j = i
        while j < len(an) and an[j] == an[i]:
            j += 1
        ref = om[max(i - 1, 0)]
        dz = np.abs(om[i:j, 2] - ref[2]).max()
        dxz = np.hypot(om[i:j, 0] - ref[0], om[i:j, 2] - ref[2]).max()
        nr = P["n"][max(i - 1, 0)]
        nz = np.abs(P["n"][i:j, 2] - nr[2]).max()
        nxz = np.hypot(P["n"][i:j, 0] - nr[0], P["n"][i:j, 2] - nr[2]).max()
        e1 = min(len(an), j + int(1.2 * fps))
        v = max(np.linalg.norm(np.diff(P[y][j - 1:e1], axis=0), axis=1).max() for y in ["hL", "hR"]) if e1 > j else 0.0
        print("%-15s %-20s %5.2f %6.3f %6.3f %7.3f %7.3f %6.2f %6.1f" % (m, an[i], (j - i) / fps, dz, dxz, nz, nxz, v * fps, v * 100))
        i = j
