#!/usr/bin/env python3
"""G33: YUZTASMA'nın yalnız vizem pozları (tools/yuz/tasma_denetim.py POZLAR'daki vz_* ve G33'te değişen agiz_o/agiz_e)
için poz başına dökümü. Ölçüt: bu pozlarda taşma 0 (önceden var olan agiz_ac/gulumse/uzgun... taşmaları ayrı raporlanır).
  python3 tools/agiz/tasma_vz.py [--is=N] [ad...]    (ad yoksa bütün yüzlü kadro)
Satır: TASMAVZ model=<ad> <poz>=<piksel> ... ; son satır TASMAVZ_TOPLAM PASS|FAIL piksel=<N> ve poz başına toplam."""
import json, os, sys
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import tasma_denetim as TD  # noqa: E402

VZ = [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]


def bir(ad):
    olc = json.load(open(TD.OLCU))[ad]
    sonuc = {}
    for pz in VZ:
        s = TD.denetle(ad, olc, secim=[(pz, a) for a in TD.ACILAR])
        sonuc[pz] = 0 if s is None else s[0] + s[1]
    return ad, sonuc


def main():
    isci = 2
    adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--is="):
            isci = int(a[5:])
        else:
            adlar.append(a)
    olc = json.load(open(TD.OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz"))
    top = {p: 0 for p in VZ}
    with Pool(isci) as pl:
        for ad, s in pl.imap(bir, adlar):
            for p, v in s.items():
                top[p] += v
            kotu = " ".join("%s=%d" % (p, v) for p, v in s.items() if v)
            print("TASMAVZ model=%s %s" % (ad, kotu or "0"), flush=True)
    t = sum(top.values())
    print("TASMAVZ_TOPLAM %s model=%d piksel=%d %s" % ("PASS" if t == 0 else "FAIL", len(adlar), t,
          " ".join("%s=%d" % kv for kv in top.items())))


if __name__ == "__main__":
    main()
