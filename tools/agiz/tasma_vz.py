#!/usr/bin/env python3
"""G33: YUZTASMA'nın yalnız vizem pozları (tools/yuz/tasma_denetim.py POZLAR'daki vz_* ve G33'te değişen agiz_o/agiz_e)
için poz başına dökümü. Ölçüt: bu pozlarda taşma ≤ 57 (hedef 0; G33d: profil yeni tanımla, tasma_denetim.py) (önceden var olan agiz_ac/gulumse/uzgun... taşmaları ayrı raporlanır).
  python3 tools/agiz/tasma_vz.py [--is=N] [ad...]    (ad yoksa bütün yüzlü kadro)
Satır: TASMAVZ model=<ad> <poz>=<piksel> ... ; son satır TASMAVZ_TOPLAM PASS|FAIL piksel=<N> ve poz başına toplam."""
import json, os, sys
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import tasma_denetim as TD  # noqa: E402

VZ = [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]


def bir(ad):
    """→ (ad, {poz: piksel (yeni tanım)}, {"on", "profil", "profil_eski", "kapali", "eski"}) (G33d: önden/3–4 = 0°, ±45°;
    profil = ±90°; kapalı = vz_KAPALI; eski = G33c tanımıyla toplam)"""
    olc = json.load(open(TD.OLCU))[ad]
    sonuc = {}
    kol = dict(on=0, profil=0, profil_eski=0, kapali=0, eski=0)
    for pz in VZ:
        top = 0
        for grup, acilar in (("on", [0, 45, -45]), ("profil", [90, -90])):
            s = TD.denetle(ad, olc, secim=[(pz, a) for a in acilar])
            if s is None:
                continue
            v = s[0] + s[1]
            ve = s[0] + TD.ESKI_B[0]
            top += v
            kol["eski"] += ve
            if pz == "vz_KAPALI":
                kol["kapali"] += v
            elif grup == "on":
                kol["on"] += v
            else:
                kol["profil"] += v
                kol["profil_eski"] += ve
        sonuc[pz] = top
    return ad, sonuc, kol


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
    ktop = dict(on=0, profil=0, profil_eski=0, kapali=0, eski=0)
    with Pool(isci) as pl:
        for ad, s, kol in pl.imap(bir, adlar):
            for p, v in s.items():
                top[p] += v
            for k in ktop:
                ktop[k] += kol[k]
            kotu = " ".join("%s=%d" % (p, v) for p, v in s.items() if v)
            print("TASMAVZ model=%s on=%d profil=%d kapali=%d | eski: profil=%d toplam=%d | %s" % (
                ad, kol["on"], kol["profil"], kol["kapali"], kol["profil_eski"], kol["eski"], kotu or "0"), flush=True)
    t = sum(top.values())
    print("TASMAVZ_TOPLAM %s model=%d piksel=%d (on=%d profil=%d kapali=%d; eski tanım: profil=%d toplam=%d) %s" % (
        "PASS" if t <= 57 else "FAIL", len(adlar), t, ktop["on"], ktop["profil"], ktop["kapali"], ktop["profil_eski"],
        ktop["eski"], " ".join("%s=%d" % kv for kv in top.items())))


if __name__ == "__main__":
    main()
