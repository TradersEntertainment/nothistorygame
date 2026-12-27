#!/usr/bin/env python3
"""G33f: YUZTASMA (vizem) hâlâ > 2 olan birkaç modelde küçük ızgara araması (yan diş köşe bağı, rulo içe, yay genişliği,
yan geri kaçış); en az taşan (eşitse sakal33f_toplu sırasına en yakın: cep 0,12) seçilir ve kadroya yazılır.
  python3 tools/agiz/tasma_ara33f.py --kaynak=K [--is=N] ad ...   Satır: TASMAARA model=<ad> once=<px> son=<px> ayar=..."""
import os, sys, itertools, shutil, tempfile
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import sakal33f as SK
import sakal33f_toplu as ST
from ortak import KADRO
IZGARA = [x + (0.0,) for x in itertools.product([0.12], [0.0], [0.5, 0.8], [1.0, 1.05], [0.5, 0.9], [0.08, 0.16, 0.24])]
# 2. tur (diş yayı geri): lutfi / biz_muhafiz
IZGARA += [(0.12, 0.0, kc, 1.0, ko, 0.16, dg) for dg in (0.04, 0.08, 0.12) for kc in (0.5, 1.0) for ko in (0.5, 0.9)]


ONLY2 = "--tur2" in sys.argv
if "--kisa" in sys.argv:
    # G33f köşe artışından sonra (köşe çarpanı yükselen modeller): kısa ızgara
    IZGARA = [(0.12, 0.0, 0.5, 1.05, 0.9, 0.08, 0.0), (0.12, 0.0, 0.5, 1.0, 0.9, 0.16, 0.0), (0.12, 0.0, 0.5, 1.0, 0.9, 0.24, 0.0),
              (0.12, 0.0, 0.5, 1.0, 0.9, 0.16, 0.04), (0.12, 0.0, 0.8, 1.0, 0.9, 0.24, 0.04), (0.12, 0.0, 0.5, 1.0, 0.9, 0.24, 0.08)]


def bir(arg):
    ad, kaynak = arg
    once = ST.tasma(ad, None)
    tmp = tempfile.mkdtemp()
    en = (once, None)
    for i, (cg, uz, kc, gn, ko, ri, dg) in enumerate(IZGARA):
        if ONLY2 and dg == 0.0:
            continue
        SK.CEP_GERI, SK.DIS_UZA, SK.DIS_KAC, SK.DIS_GEN, SK.DIS_KOSE, SK.RULO_IC, SK.DIS_GERI = cg, uz, kc, gn, ko, ri, dg
        d = os.path.join(tmp, str(i)); os.makedirs(d)
        SK.isle(ad, zorla=True, cikti=d, kaynak=kaynak)
        t = ST.tasma(ad, os.path.join(d, ad + ".glb"))
        if t < en[0]:
            en = (t, i)
        if t == 0:
            break
    if en[1] is not None:
        shutil.copy(os.path.join(tmp, str(en[1]), ad + ".glb"), os.path.join(KADRO, ad + ".glb"))
    shutil.rmtree(tmp)
    return "TASMAARA model=%s once=%d son=%d ayar=%s" % (ad, once, en[0], IZGARA[en[1]] if en[1] is not None else "-")


if __name__ == "__main__":
    kaynak = next(a[9:] for a in sys.argv if a.startswith("--kaynak="))
    isci = next((int(a[5:]) for a in sys.argv if a.startswith("--is=")), 3)
    adlar = [a for a in sys.argv[1:] if not a.startswith("--")]
    with Pool(isci) as pl:
        for s in pl.imap_unordered(bir, [(a, kaynak) for a in adlar]):
            print(s, flush=True)
