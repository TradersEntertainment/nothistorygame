#!/usr/bin/env python3
"""G33f: YUZTASMA (vizem, tasma_vz.py ile aynı tanım ve pozlar) tek denetle() çağrısıyla (model başına ≈ 9 sn).
  python3 tools/agiz/tasma_hizli.py [--is=N] [ad ...]   Satır: TASMAH model=<ad> piksel=<n>; son: TASMAH_TOPLAM"""
import os, sys, json
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import tasma_denetim as TD
import sakal33f_toplu as ST


def bir(ad):
    return ad, ST.tasma(ad, None)


if __name__ == "__main__":
    isci = next((int(a[5:]) for a in sys.argv[1:] if a.startswith("--is=")), 3)
    adlar = [a for a in sys.argv[1:] if not a.startswith("--")]
    olc = json.load(open(TD.OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz"))
    top = 0
    with Pool(isci) as pl:
        for ad, t in pl.imap(bir, adlar):
            top += t
            print("TASMAH model=%s piksel=%d" % (ad, t), flush=True)
    print("TASMAH_TOPLAM %s model=%d piksel=%d" % ("PASS" if top <= 57 else "FAIL", len(adlar), top))
