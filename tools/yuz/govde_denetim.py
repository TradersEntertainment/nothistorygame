#!/usr/bin/env python3
"""G33c: araç çıktısında gövde/el/giysi BİT BİT aynı mı. Yüzsüz kaynak (yuzsuz.py) ile yüzlü çıktı karşılaştırılır: kaynağın
köşeleri çıktının ilk N köşesidir (araç köşe silmez, yalnız sona ekler). Yüz kemiği (son 9 eklem) ağırlığı OLMAYAN ve Head
ağırlığı 0 olan her köşenin konumu, normali, UV'si, eklem ve ağırlığı birebir aynı olmalı; o köşelere dokunan üçgenler
(yüz bölgesi dışı) aynı kalmalı.
  python3 tools/yuz/govde_denetim.py <yüzsüz_dizin> <çıktı_dizin> ad...   → GOVDE model=<ad> kose=<n> fark=<n> ucgen_fark=<n>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle


def bir(kd, cd, ad):
    s = yukle(ad, os.path.join(kd, ad + ".glb")); o = yukle(ad, os.path.join(cd, ad + ".glb"))
    n = len(s["P"])
    nj = len(s["adlar"])
    hi = s["adlar"].index("Head")
    wh = (s["W"] * (s["J"] == hi)).sum(1)
    yz = ((o["W"][:n] > 0) & (o["J"][:n] >= nj)).any(1)
    # G33d: kaynak zaten yüzlüyse (önceki turun çıktısı) yüz kemiği ağırlıklı köşeler (ör. Jaw'lı alt dişler) yüz bölgesidir
    yk = [i for i, a in enumerate(s["adlar"]) if a in ("Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L", "DudakUst", "DudakAlt")]
    if yk:
        yz |= ((s["W"] > 0) & np.isin(s["J"], yk)).any(1) | ((o["W"][:n] > 0) & np.isin(o["J"][:n], yk)).any(1)
    sec = (wh <= 0) & ~yz
    fark = ~(np.all(s["P"][sec] == o["P"][:n][sec], 1) & np.all(s["N"][sec] == o["N"][:n][sec], 1)
             & np.all(s["UV"][sec] == o["UV"][:n][sec], 1) & np.all(s["J"][sec] == o["J"][:n][sec], 1)
             & np.all(s["W"][sec] == o["W"][:n][sec], 1))
    # gövde üçgenleri: bütün köşeleri seçili olan kaynak üçgenleri çıktıda aynen var mı
    st = s["I"][sec[s["I"]].all(1)]
    oset = set(map(tuple, np.sort(o["I"], 1).tolist()))
    uf = sum(1 for t in np.sort(st, 1).tolist() if tuple(t) not in oset)
    return int(sec.sum()), int(fark.sum()), uf


if __name__ == "__main__":
    kd, cd = sys.argv[1], sys.argv[2]
    for ad in sys.argv[3:]:
        k, f, u = bir(kd, cd, ad)
        print("GOVDE model=%s kose=%d fark=%d ucgen_fark=%d %s" % (ad, k, f, u, "TAMAM" if f == 0 and u == 0 else "HATA"), flush=True)
