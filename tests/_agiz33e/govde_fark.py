#!/usr/bin/env python3
"""G33d gövde bit denetimi (ağız içi ayarı için): önceki GLB (G33c) ile yeni GLB karşılaştırılır. Ağız içi köşeleri
(COLOR_0 alfası 252 diş, 253 cep/dil, 254 rulo) DIŞINDAKİ her köşenin konumu, normali, UV'si, eklemi ve ağırlığı birebir
aynı; üçgenler (indeks) aynı; köşe rengi yalnız ağız içinde ve dudak halkası köşelerinde (DudakUst/DudakAlt > 0,2) değişir.
  python3 tests/_agiz33d/govde_fark.py <önce_dizin> <sonra_dizin> ad... → GOVDE model=<ad> ... TAMAM|HATA"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "yuz"))
import numpy as np
from ortak import yukle, agirlik

od, sd = sys.argv[1], sys.argv[2]
top = hata = 0
for ad in sys.argv[3:]:
    s = yukle(ad, os.path.join(od, ad + ".glb")); o = yukle(ad, os.path.join(sd, ad + ".glb"))
    a = np.round(s["C"][:, 3] * 255).astype(int)
    ic = (a == 252) | (a == 253) | (a == 254)
    sec = ~ic
    f = ~(np.all(s["P"][sec] == o["P"][sec], 1) & np.all(s["UV"][sec] == o["UV"][sec], 1)
          & np.all(s["J"][sec] == o["J"][sec], 1) & np.all(s["W"][sec] == o["W"][sec], 1)
          & np.all(s["N"][sec] == o["N"][sec], 1))
    dud = np.maximum(agirlik(s, "DudakUst"), agirlik(s, "DudakAlt")) > 0.2
    renk = ~np.all(np.abs(s["C"] - o["C"]) < 1e-6, 1) & ~ic & ~dud
    ucg = int((s["I"] != o["I"]).any(1).sum()) if s["I"].shape == o["I"].shape else -1
    ok = f.sum() == 0 and renk.sum() == 0 and ucg == 0 and len(s["P"]) == len(o["P"])
    top += 1; hata += not ok
    print("GOVDE model=%s kose=%d ic=%d fark=%d renk_fark=%d ucgen_fark=%d %s" % (ad, len(s["P"]), int(ic.sum()), int(f.sum()),
          int(renk.sum()), ucg, "TAMAM" if ok else "HATA"), flush=True)
print("GOVDE_TOPLAM %d/%d TAMAM" % (top - hata, top))
