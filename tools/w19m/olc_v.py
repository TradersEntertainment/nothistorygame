#!/usr/bin/env python3
"""W19-M adım 16 ölçüsü (stüdyo v): elden ele eşya devri.
Kullanım: python3 -B olc_v.py <st/ad> <fps>
  el_arasi : VER bas .. son arasında verenin ve alanın elleri arasındaki en kısa uzaklık (m; ölçüt < 0,2)
  esya_el  : VER bas - 0,5 sn .. son + 1 sn boyunca eşyanın ağ kutusuna iki kişinin en yakın elinin uzaklığı (stu.gd "ib"),
             en büyüğü (m; ölçüt ≤ 0,11)
  don_kare : aynı pencerede eşyanın kare başı dönüşü, en büyüğü (derece; ölçüt < 15)
  yer_kare : aynı pencerede eşyanın kare başı yer değiştirmesi, en büyüğü (cm)
  el_kare  : aynı pencerede iki kişinin model ellerinin (gL, gR) kare başı yer değiştirmesi, en büyüğü (cm; el sıçraması)
  el_don   : aynı pencerede iki kişinin el kemiklerinin kare başı dönüşü (stu.gd dqL/dqR), en büyüğü (derece)
Kişiler sıra ile çift (0 verir, 1 alır).
"""
import csv, re, sys
import numpy as np

d = sys.argv[1]
fps = float(sys.argv[2]) if len(sys.argv) > 2 else 15.0
rs = list(csv.DictReader(open(d + "/kol.csv")))
log = open(d + "/log.txt").read()
bas = [int(x) for x in re.findall(r"VER bas (\d+)", log)]
son = [int(x) for x in re.findall(r"VER son (\d+)", log)]
# Kişi sırası: her karede satırlar kişi sırasıyla yazılır (aynı model iki kez olabilir)
by = {}
sira = {}
for r in rs:
    k = int(r["k"])
    i = sira.get(k, 0)
    sira[k] = i + 1
    by.setdefault(i, []).append(r)
modeller = [by[i][0]["model"] for i in sorted(by)]
print("%-15s %-15s %8s %8s %8s %8s %8s %8s" % ("veren", "alan", "el_arasi", "esya_el", "don_kare", "yer_kare", "el_kare", "el_don"))
for p in range(0, len(modeller) - 1, 2):
    A, B = by[p], by[p + 1]
    if len(bas) <= p // 2:
        break
    b0 = bas[p // 2]
    s0 = son[p // 2] if len(son) > p // 2 else b0 + int(3 * fps)
    ka = {int(r["k"]): r for r in A}
    kb = {int(r["k"]): r for r in B}
    def v3(r, y):
        return np.array([float(r[y + c]) for c in "xyz"])
    ea = 1e9
    for k in range(b0, s0 + 1):
        if k in ka and k in kb:
            for ya in ["gL", "gR"]:
                for yb in ["gL", "gR"]:
                    ea = min(ea, np.linalg.norm(v3(ka[k], ya) - v3(kb[k], yb)))
    ee = 0.0
    dmax = 0.0
    ymax = 0.0
    qo = None
    po = None
    for k in range(b0 - int(0.5 * fps), s0 + int(1.0 * fps)):
        if k not in ka or k not in kb or ka[k]["ix"] == "":
            qo = None
            continue
        it = v3(ka[k], "i")
        el = min(float(r["ib"]) for r in (ka[k], kb[k]) if r.get("ib", "") != "")
        ee = max(ee, el)
        q = np.array([float(ka[k][c]) for c in ["iqx", "iqy", "iqz", "iqw"]])
        if qo is not None:
            dot = min(1.0, abs(float(np.dot(q, qo))))
            dmax = max(dmax, np.degrees(2 * np.arccos(dot)))
            ymax = max(ymax, np.linalg.norm(it - po) * 100)
        qo = q
        po = it
    emax = 0.0
    qmax = 0.0
    for k in range(b0 - int(0.5 * fps), s0 + int(1.0 * fps)):
        for kk in (ka, kb):
            if k in kk and k - 1 in kk:
                for y in ("gL", "gR"):
                    emax = max(emax, np.linalg.norm(v3(kk[k], y) - v3(kk[k - 1], y)) * 100)
                for y in ("dqL", "dqR"):
                    if kk[k].get(y, "") not in ("", None):
                        qmax = max(qmax, float(kk[k][y]))
    print("%-15s %-15s %8.3f %8.3f %8.1f %8.1f %8.1f %8.1f" % (modeller[p], modeller[p + 1], ea, ee, dmax, ymax, emax, qmax))
