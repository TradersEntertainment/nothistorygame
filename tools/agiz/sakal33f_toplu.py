#!/usr/bin/env python3
"""G33f: sakal33f.py bütün G33c kadrosuna, model başına KADEME ile: en güçlü ayar (cep derin sırası geri, diş ucu aşağı,
yan geri kaçış az, yay geniş) vizem pozlarında YUZTASMA'yı (tasma_vz tanımı) tabandan TASMA_PAY pikselden fazla
artırmayan. Kaynak: --kaynak klasörü (yoksa kadro); çıktı kadroya (ya da --cikti).
  python3 tools/agiz/sakal33f_toplu.py [--is=N] [--kaynak=K] [--cikti=C] [ad ...]
Satır: SAKALTOPLU model=<ad> taban=<px> kademe=<i> son=<px>"""
import os, sys, json, shutil, tempfile
import numpy as np
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import sakal33f as SK
import tasma_vz as TV
import tasma_denetim as TD
from ortak import KADRO

# (CEP_GERI, DIS_UZA, DIS_KAC, DIS_GEN)
# (F pozunda alt dudak artık geri gitmez: g_deri_yuz.gd/sayfa.py agiz_f DudakAlt x 0; diş ucu aşağıyken F'de dişler
# alt dudağın önüne çıkıp YUZTASMA veriyordu)
# 5. öğe: yan dişlerin köşe kemiği bağı (DIS_KOSE): O/U'da köşe içe gelince yay da daralır (macar_elci 433 → 48)
KADEME = [(0.14, 0.015, 0.35, 1.10, 0.5), (0.12, 0.0, 0.5, 1.05, 0.5), (0.12, 0.0, 0.5, 1.05, 0.0),
          (0.08, 0.0, 0.7, 1.0, 0.9), (0.0, 0.0, 1.0, 1.0, 0.0)]
TASMA_PAY = 2


def tasma(ad, yol):
    olc = json.load(open(TD.OLCU))[ad]
    s = TD.denetle(ad, olc, yol=yol, secim=[(pz, a) for pz in TV.VZ for a in (0, 45, -45, 90, -90)])
    return (s[0] + s[1]) if s else 0


def bir(arg):
    ad, kaynak, cikti = arg
    src = os.path.join(kaynak or KADRO, ad + ".glb")
    taban = tasma(ad, src)
    tmp = tempfile.mkdtemp()
    # kademeler sırayla; seçilen: tabanın TASMA_PAY içindeki ilk (en güçlü) kademe, yoksa en az taşan
    sonuc = []
    for i, (cg, uz, kc, gn, ko) in enumerate(KADEME):
        SK.CEP_GERI, SK.DIS_UZA, SK.DIS_KAC, SK.DIS_GEN, SK.DIS_KOSE = cg, uz, kc, gn, ko
        r = SK.isle(ad, zorla=True, cikti=os.path.join(tmp, str(i)) if os.makedirs(os.path.join(tmp, str(i))) is None else None,
                    kaynak=kaynak or KADRO)
        if "yazildi" not in r:
            shutil.rmtree(tmp)
            return "SAKALTOPLU model=%s %s" % (ad, r)
        sonuc.append(tasma(ad, os.path.join(tmp, str(i), ad + ".glb")))
        if sonuc[-1] <= taban + TASMA_PAY:
            break      # ilk uyan (en güçlü) kademe (süre: her ölçü ≈ 9 sn)
    esik = min(min(sonuc), taban) + TASMA_PAY
    i = next(k for k, t in enumerate(sonuc) if t <= esik) if min(sonuc) <= esik else int(np.argmin(sonuc))
    sec = (i, sonuc[i])
    shutil.copy(os.path.join(tmp, str(i), ad + ".glb"), os.path.join(cikti or KADRO, ad + ".glb"))
    shutil.rmtree(tmp)
    return "SAKALTOPLU model=%s taban=%d kademe=%d son=%d hepsi=%s" % (ad, taban, sec[0], sec[1], ",".join(map(str, sonuc)))


if __name__ == "__main__":
    isci = 3; kaynak = None; cikti = None; adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--is="): isci = int(a[5:])
        elif a.startswith("--kaynak="): kaynak = a[9:]
        elif a.startswith("--cikti="): cikti = a[8:]
        else: adlar.append(a)
    olc = json.load(open(TD.OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz") and r.get("g33c"))
    with Pool(isci) as pl:
        for s in pl.imap_unordered(bir, [(a, kaynak, cikti) for a in adlar]):
            print(s, flush=True)
