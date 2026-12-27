#!/usr/bin/env python3
"""G33f: sakal33f_toplu.py'nin seçtiği kademeyle hâlâ YUZTASMA (vizem) > 2 olan modelde rulo köşelerde dudak çokgeninin
dışına taşıyor (asker_yeniceri_mavi 192 → 3): aynı kademe + RULO_IC ∈ {0,04, 0,08, 0,12}; en az taşan (eşitse en küçük).
  python3 tools/agiz/rulo_ince33f.py <toplu.log> --kaynak=K --cikti=C [--is=N]"""
import os, sys, re, shutil, tempfile
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import sakal33f as SK
import sakal33f_toplu as ST
RULO = [0.04, 0.08, 0.12]


def bir(arg):
    ad, kd, son, kaynak, cikti = arg
    cg, uz, kc, gn, ko = ST.KADEME[kd]
    tmp = tempfile.mkdtemp()
    sonuc = [son]
    for i, r in enumerate(RULO):
        SK.CEP_GERI, SK.DIS_UZA, SK.DIS_KAC, SK.DIS_GEN, SK.DIS_KOSE, SK.RULO_IC = cg, uz, kc, gn, ko, r
        d = os.path.join(tmp, str(i)); os.makedirs(d)
        SK.isle(ad, zorla=True, cikti=d, kaynak=kaynak)
        sonuc.append(ST.tasma(ad, os.path.join(d, ad + ".glb")))
        if sonuc[-1] <= 2:
            break
    i = min(range(len(sonuc)), key=lambda k: (sonuc[k], k))
    if i > 0:
        shutil.copy(os.path.join(tmp, str(i - 1), ad + ".glb"), os.path.join(cikti, ad + ".glb"))
    shutil.rmtree(tmp)
    return "RULOINCE model=%s kademe=%d rulo_ic=%.2f once=%d son=%d hepsi=%s" % (ad, kd, ([0.0] + RULO)[i], son, sonuc[i], sonuc)


if __name__ == "__main__":
    kaynak = next(a[9:] for a in sys.argv if a.startswith("--kaynak="))
    cikti = next(a[8:] for a in sys.argv if a.startswith("--cikti="))
    isci = next((int(a[5:]) for a in sys.argv if a.startswith("--is=")), 3)
    isler = []
    for s in open(sys.argv[1]):
        m = re.search(r"model=(\S+) taban=(\d+) kademe=(\d+) son=(\d+)", s)
        if m and int(m.group(4)) > 2:
            isler.append((m.group(1), int(m.group(3)), int(m.group(4)), kaynak, cikti))
    with Pool(isci) as pl:
        for s in pl.imap_unordered(bir, isler):
            print(s, flush=True)
