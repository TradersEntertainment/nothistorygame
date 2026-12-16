#!/usr/bin/env python3
"""G33c (Faz C, oyun içi şerit: "tek tük diş"): üst diş yayı (COLOR_0 alfası 252, çenesiz) öne alınır, kesici uçları
aşağı uzar ve yay genişler: açık ağızda üst dişler üst dudağın altından sıra olarak görünür (araç çıktısında yalnız ortada
küçük bir parça). Her köşe dinlenmede önden ışınla derinin en az 0,012 ipd gerisinde kalır. Model başına KADEME seçilir:
en güçlü ayar, vizem pozlarında önden ve 3/4'ten (0°, ±45°) YUZTASMA'yı (dinlenme dahil) artırmayan (tasma_denetim).
Bir kez (extras.g33c_dis_ayar). Kullanım: dis_ayar.py [--is=N] ad..."""
import os, sys, json
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from ortak import yukle, KADRO
from glb import ekle, yaz
from yuz import sikistir
import agiz3 as A3
import tasma_denetim as TD

# (öne ipd, uç aşağı ipd, genişlik çarpanı); üst (gölge) sıra öne gelmez (üst rulonun önüne çıkmasın)
KADEME = [(0.040, 0.020, 1.15), (0.030, 0.020, 1.10), (0.020, 0.015, 1.05), (0.010, 0.010, 1.0),
          # öne almadan yalnız genişlik / uç (yukarıdakiler taşırırsa)
          (0.0, 0.015, 1.10), (0.0, 0.010, 1.05)]
# genişlik ≤ 1,15: 1,45'te yay ucu köşenin 0,15 W çevresine giriyordu (köşe ölçüsü: köşede diş ucu görünmez)
PAY = 0.012
OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")


def uygula(ad, ayar, giris, cikis):
    on_, uc_, dar_ = ayar
    m = yukle(ad, giris)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    g = ex.get("g31b", {})
    ipd = json.load(open(OLCU))[ad]["ipd"]
    P = m["P"].copy(); I = m["I"]
    a = np.round(m["C"][:, 3] * 255).astype(int)
    jw = (m["W"] * (m["J"] == m["adlar"].index("Jaw"))).sum(1)
    ust = np.nonzero((a == 252) & (jw < 1e-6))[0]
    ek0 = min(v[0] for k, v in g.items() if k.endswith("_tri") and v[1] > v[0])
    zm = float(np.mean(P[ust, 2]))
    zs = np.round(P[ust, 2] / (1e-4 * ipd)).astype(int)
    for z in np.unique(zs):
        s = ust[zs == z]
        s = s[np.argsort(-P[s, 1])]
        for r, i in enumerate(s):
            P[i, 0] += (0.0, 1.0, 1.0)[min(r, 2)] * on_ * ipd
            P[i, 1] -= (0.0, 0.5, 1.0)[min(r, 2)] * uc_ * ipd
            P[i, 2] = zm + (P[i, 2] - zm) * dar_
    X, T, _ = A3.isin(P, I, np.arange(ek0), P[ust, 1], P[ust, 2])
    for k, i in enumerate(ust):
        if T[k] >= 0 and P[i, 0] > X[k] - PAY * ipd:
            P[i, 0] = X[k] - PAY * ipd
    at = m["pr"]["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    ex["g33c_dis_ayar"] = list(ayar)
    j2, b2 = sikistir(j, b)
    yaz(cikis, j2, b2)


def tasma(ad, yol):
    o = json.load(open(OLCU))[ad]
    t = 0
    for pz in [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]:
        s = TD.denetle(ad, o, yol=yol, secim=[(pz, a) for a in (0, 45, -45)])
        t += s[0] + s[1]
    return t


def bir(ad):
    yol = os.path.join(KADRO, ad + ".glb")
    m = yukle(ad, yol)
    if not m["g31b"].get("g33c") or m["j"].get("extras", {}).get("g33c_dis_ayar"):
        return ad, None, None, None
    t0 = tasma(ad, yol)
    gec = os.path.join(KADRO, "." + ad + ".dis.glb")
    sec = None; ts = t0
    for ayar in KADEME:
        uygula(ad, ayar, yol, gec)
        t = tasma(ad, gec)
        if t <= t0:
            sec = ayar; ts = t
            break
    if sec is not None:
        os.replace(gec, yol)
    elif os.path.exists(gec):
        os.remove(gec)
    return ad, sec, t0, ts


if __name__ == "__main__":
    isci = 1; adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--is="):
            isci = int(a[5:])
        else:
            adlar.append(a)
    with Pool(isci) as pl:
        for ad, sec, t0, ts in pl.imap(bir, adlar):
            print("DISAYAR model=%s ayar=%s tasma_once=%s tasma_sonra=%s" % (ad, sec, t0, ts), flush=True)
