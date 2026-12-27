#!/usr/bin/env python3
"""G33f: G31 ağzına dönmüş (G33c şablonu tutmayan, nirengisi yanlış) modellerde YUZTASMA kökü: G31 cebi (perde 253/254)
ve diş bandı (252) dinlenmede bile derinin ÖNÜNDE (roma_lejyoner: kapalı ağızda önden 58 piksel). Burada ağız içi
köşeleri (yalnız alfa 252–254) kesik kenarına uzaklığa göre kademeli GERİ itilir (kenardaki 254 kopyası az, derin çok);
model başına YUZTASMA'yı (tasma_vz tanımı) en çok azaltan kademe seçilir. Deri, ağırlık, UV, renk DEĞİŞMEZ.
  python3 tools/agiz/perde_geri33f.py [--kuru] [--is=N] ad ...   Satır: PERDEGERI model=<ad> taban=<px> kademe=<k> son=<px>"""
import os, sys, json, shutil, tempfile
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from ortak import yukle, KADRO
from glb import ekle, yaz
from yuz import sikistir
import sakal33f_toplu as ST

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
PAY = int(os.environ.get("PERDE_PAY", "2"))
KADEME = [0.0, 0.08, 0.16, 0.25, 0.35, 0.5]      # ipd (derin uçta; kenar kopyası × 0,3)


def yaz_geri(ad, geri, cikti):
    m = yukle(ad)
    o = json.load(open(OLCU))[ad]
    ipd = float(o["ipd"])
    P = m["P"].copy(); C = m["C"]
    a = np.round(C[:, 3] * 255).astype(int)
    g = m["g31b"]
    ic = np.nonzero((a >= 252) & (a <= 254))[0]
    k = np.where(a[ic] == 254, 0.3, 1.0)
    P[ic, 0] -= geri * ipd * k
    j, b = m["j"], m["b"]
    at = m["pr"]["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    j.setdefault("extras", {})["g33f_perde_geri"] = geri
    j2, b2 = sikistir(j, b)
    yaz(os.path.join(cikti, ad + ".glb"), j2, b2)


def bir(arg):
    ad, kuru = arg
    tmp = tempfile.mkdtemp()
    sonuc = []
    for i, gr in enumerate(KADEME):
        d = os.path.join(tmp, str(i)); os.makedirs(d)
        yaz_geri(ad, gr, d)
        sonuc.append(ST.tasma(ad, os.path.join(d, ad + ".glb")))
        if sonuc[-1] == 0:
            break
    # en az taşmanın 2 piksel içindeki EN AZ geri itme (ağız içi gereğinden derine gitmesin)
    i = next(k for k, t in enumerate(sonuc) if t <= min(sonuc) + PAY)
    if not kuru and i > 0:
        shutil.copy(os.path.join(tmp, str(i), ad + ".glb"), os.path.join(KADRO, ad + ".glb"))
    shutil.rmtree(tmp)
    return "PERDEGERI model=%s taban=%d kademe=%d geri=%.2f son=%d hepsi=%s" % (ad, sonuc[0], i, KADEME[i], sonuc[i], sonuc)


if __name__ == "__main__":
    kuru = "--kuru" in sys.argv
    isci = next((int(a[5:]) for a in sys.argv[1:] if a.startswith("--is=")), 1)
    adlar = [a for a in sys.argv[1:] if not a.startswith("--")]
    with Pool(isci) as pl:
        for s in pl.imap_unordered(bir, [(a, kuru) for a in adlar]):
            print(s, flush=True)
