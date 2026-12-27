#!/usr/bin/env python3
"""W19-M ayak sıçraması ölçüsü (onarım 1; çürütücü mv1 engeli: tepki bitişinde iki ayak tek karede öne fırlıyordu).
Kullanım: python3 -B olc_ayak2.py <st/ad> <fps> [esik_cm=5]
Kişi yerinde durur; ayak kemiğinin kişi uzayındaki yatay kare başı yer değiştirmesi (cm/kare). Her tepki penceresinde
(EMOTE bas .. son + 1,5 sn): sicra_max (en büyük kare başı), sicra_n (eşikten büyük kare sayısı), kilit bırakıldığı
karenin ±2 karesindeki en büyük; ayrıca w2 >= 0,99 (katman 2) karelerinde ayak yolu toplamı (cm, model başına).
"""
import csv, re, sys
import numpy as np

d = sys.argv[1]
fps = float(sys.argv[2]) if len(sys.argv) > 2 else 30.0
esik = float(sys.argv[3]) if len(sys.argv) > 3 else 5.0
rs = list(csv.DictReader(open(d + "/kol.csv")))
log = open(d + "/log.txt").read()
by = {}
for r in rs:
    by.setdefault(r["model"], {})[int(r["k"])] = r
bas = re.findall(r"EMOTE bas (\d+) (\S+) (\S+) (\d+)", log)
son = {(m, int(n)): int(k) for k, m, t, n in re.findall(r"EMOTE son (\d+) (\S+) (\S+) (\d+)", log)}


def adim(R, ks):
    """ks ardışık karelerde iki ayağın kare başı yatay yer değiştirmesinin büyüğü (cm), ks[1:] için"""
    out = []
    for i in range(1, len(ks)):
        a, b = R[ks[i - 1]], R[ks[i]]
        m = 0.0
        for y in ("fL", "fR"):
            m = max(m, np.hypot(float(b[y + "x"]) - float(a[y + "x"]), float(b[y + "z"]) - float(a[y + "z"])) * 100)
        out.append(m)
    return np.array(out)


print("%-15s %-11s %8s %6s %9s" % ("model", "tepki", "sicra_max", "n>%g" % esik, "birakma"))
ozet = {}
pen_say = 0
pen_kotu = 0
for k0, m, t, n in bas:
    k0 = int(k0)
    k1 = son.get((m, int(n)), k0 + int(3 * fps)) + int(1.5 * fps)
    R = by.get(m, {})
    ks = [k for k in range(k0, k1) if k in R and R[k].get("fLx", "") not in ("", None)]
    if len(ks) < 3:
        continue
    a = adim(R, ks)
    # kilidin bırakıldığı kare (lock > 0'dan 0'a)
    bir = -1.0
    for i in range(1, len(ks)):
        if int(R[ks[i - 1]]["lock"]) > 0 and int(R[ks[i]]["lock"]) == 0:
            bir = max(bir, a[max(i - 3, 0):i + 2].max())
    n_ = int((a > esik).sum())
    pen_say += 1
    pen_kotu += 1 if n_ > 0 else 0
    print("%-15s %-11s %8.2f %6d %9.2f" % (m, t, a.max(), n_, bir))
    o = ozet.setdefault(m, [0.0, 0])
    o[0] = max(o[0], a.max())
    o[1] += n_
yol = {}
for m, R in by.items():
    ks = sorted(k for k in R if R[k].get("fLx", "") not in ("", None))
    top = 0.0
    for i in range(1, len(ks)):
        if ks[i] != ks[i - 1] + 1:
            continue
        if float(R[ks[i]]["w2"]) >= 0.99 and float(R[ks[i - 1]]["w2"]) >= 0.99:
            a, b = R[ks[i - 1]], R[ks[i]]
            for y in ("fL", "fR"):
                top += np.hypot(float(b[y + "x"]) - float(a[y + "x"]), float(b[y + "z"]) - float(a[y + "z"])) * 100
    yol[m] = round(top, 1)
print("ozet sicra_max/n:", {m: (round(v[0], 1), v[1]) for m, v in ozet.items()}, "pencere(esik ustu)/toplam: %d/%d" % (pen_kotu, pen_say))
print("katman2 ayak yolu (cm):", yol)
