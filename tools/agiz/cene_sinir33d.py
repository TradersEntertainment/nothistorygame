#!/usr/bin/env python3
"""G33d-2: A pozunda alt dudak çeneyle birlikte iner (g_deri_yuz.gd POZ agiz_ac DudakAlt −0,08 ipd). YUZTEST'in çene
inişi (bütün köşelerin en büyük inişi) bazı modellerde artık alt dudaktan ölçülüyor ve %1,6 sınırını aşıyordu
(%1,61–1,79). Bu modellerde tam açık çene açısı (olcu.json jaw_aci) en büyük iniş HEDEF (%1,57) olacak kadar küçültülür
(ikiye bölme; tools/yuz/cene_ayar.py olc()). Sonra tools/agiz/cene_a.py (aynı modeller) ve tools/yuz/veri.py.
  python3 tools/agiz/cene_sinir33d.py ad ..."""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
from ortak import yukle
import cene_ayar as CA

HEDEF = 0.0157

o = json.load(open(CA.OLCU))
for ad in sys.argv[1:]:
    r = o[ad]; m = yukle(ad)
    boy = float(m["P"][:, 1].max())
    t0 = float(r.get("jaw_aci", 0.3))
    c0 = CA.olc(m, r, t0)[0] / boy
    if c0 <= HEDEF:
        print("CENESINIR model=%s aci=%.4f cene=%.2f%% degismedi" % (ad, t0, 100 * c0)); continue
    lo, hi = 0.0, t0
    for _ in range(30):
        mid = 0.5 * (lo + hi)
        if CA.olc(m, r, mid)[0] / boy < HEDEF:
            lo = mid
        else:
            hi = mid
    r["jaw_aci"] = round(lo, 4)
    c1 = CA.olc(m, r, lo)[0] / boy
    r["acik_cene_yuzde"] = round(100 * c1, 3)
    print("CENESINIR model=%s aci=%.4f->%.4f cene=%.2f%%->%.2f%%" % (ad, t0, lo, 100 * c0, 100 * c1))
json.dump(o, open(CA.OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
