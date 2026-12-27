#!/usr/bin/env python3
"""G33d ağız içi ayarı (araçtan çıkmış G33c GLB'lerinde; yalnız ağız içi köşeleri: COLOR_0 alfası 252 diş, 253 cep/dil,
254 rulo — gövde/el/giysi ve deri köşeleri BİT BİT aynı kalır, govde_denetim.py).

Oyun içi şeritlerde (G33c sonu) bulunan kökler:
  1. Diş yayı dar ve yanlara çok geri kaçıyor: üst diş yayı ağız yarı genişliğinin ≈ 0,50–0,58'ine yayılıyor, yanlarda
     0,30 ipd geri ve %65 koyu: oyunda "ortada tek parça" (tests/_agiz33d/simetri.py: dis_genislik 0,31–0,47, açıklığın
     ortadaki %60'ında diş görünen sütun 0,51–0,80). Hafif yandan bakan yakın kamerada (14°) yayın bir yanı cebin yan
     duvarının arkasına düşüyor: "diş tek yanda".
  2. Cebin derin sırası yanlarda daralıyor (CEP_DAR 0,8): yan duvar içe eğik, yandaki dişlerin önünü kapatıyor.
  3. Ağız içi çok koyu: derin cep doğrusal 0,03 (sRGB ≈ 0,19 × doku): toon ışıkta ve oyun kamerası uzaklığında açıklık
     "siyah nokta".
Ayar (kademe, en güçlüsünden; YUZTASMA (yeni tanım, bütün açılar) KOSE_PAY'dan fazla artmayan ilk kademe):
  - üst diş yayı yarı genişliği hedef DIS_HEDEF × ağız yarı genişliği, alt yay ALT_HEDEF; yanlara geri kaçış DIS_KACIS
    oranına iner (köşelere doğru yine geri kaçar ve koyulaşır); her diş köşesi dinlenmede önden ışınla derinin en az
    PAY ipd gerisinde.
  - cebin derin sırası (253, çenesi < 1) yana CEP_YAN kadar açılır.
  - renk: derin cep × IC_DERIN, rulo × IC_RULO, dil × IC_DIL (en çok 1; köşe rengi doku çarpanı); boyalı dudak
    halkası (DudakUst/DudakAlt ağırlıklı, araçta boyanmış) yeşil/mavi × DUDAK_GB (dudak tenden ayrılsın).
Bir kez (extras.g33d_ayar). Kullanım: agiz33d_ayar.py [--is=N] [--kuru] ad...   (--kuru: yalnız kademe ölçüsü)"""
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

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
# (diş hedef yarı genişlik / ağız yarı genişliği (üst, alt), geri kaçış oranı, cep yan açılma, kademe adı)
KADEME = [(0.70, 0.62, 0.45, 1.25), (0.66, 0.60, 0.55, 1.18), (0.62, 0.58, 0.65, 1.10), (0.58, 0.55, 0.80, 1.05),
          (0.0, 0.0, 1.0, 1.0)]
PAY = 0.012
IC_DERIN = 2.2
IC_RULO = 1.25
IC_DIL = 1.35
TASMA_PAY = 6
DUDAK_R = 0.97
DUDAK_GB = 0.84


def agirlik_(m, ad):
    if ad not in m["adlar"]:
        return np.zeros(len(m["P"]))
    return (m["W"] * (m["J"] == m["adlar"].index(ad))).sum(1)


def uygula(ad, ayar, giris, cikis):
    dh, ah, kac, cy = ayar
    m = yukle(ad, giris)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    g = ex.get("g31b", {})
    ipd = json.load(open(OLCU))[ad]["ipd"]
    P = m["P"].copy(); I = m["I"]; C = m["C"].copy()
    a = np.round(C[:, 3] * 255).astype(int)
    jw = (m["W"] * (m["J"] == m["adlar"].index("Jaw"))).sum(1)
    ust_k = np.array(g["dudak_ust"])
    zk = P[ust_k, 2]
    zm = 0.5 * (zk.max() + zk.min())
    W = 0.5 * (zk.max() - zk.min())
    ek0 = min(v[0] for k, v in g.items() if k.endswith("_tri") and v[1] > v[0])
    degis = np.zeros(len(P), bool)
    if dh > 0:
        for sec, hedef in (((a == 252) & (jw < 1e-6), dh), ((a == 252) & (jw > 1e-6), ah)):
            ix = np.nonzero(sec)[0]
            if len(ix) < 3:
                continue
            zc = 0.5 * (P[ix, 2].max() + P[ix, 2].min())
            R = max(0.5 * (P[ix, 2].max() - P[ix, 2].min()), 1e-9)
            s = (P[ix, 2] - zc) / R
            # sıra başına (aynı yükseklik kümesi) geri kaçış eğimi: x = x0 + e·s²
            x_y = np.round(P[ix, 1] / (0.004 * ipd))
            x_new = P[ix, 0].copy()
            for yy in np.unique(x_y):
                k = x_y == yy
                if k.sum() < 3:
                    continue
                A_ = np.c_[np.ones(k.sum()), s[k] ** 2]
                c0, e = np.linalg.lstsq(A_, P[ix[k], 0], rcond=None)[0]
                if e < 0:
                    x_new[k] = P[ix[k], 0] - (1 - kac) * e * s[k] ** 2
            P[ix, 0] = x_new
            yeni_R = max(R, hedef * W)
            P[ix, 2] = zm + s * yeni_R
            degis[ix] = True
        # cebin derin sırası (çenesi yarım: üst/alt karışımı; dil tam çeneli) yana açılır
        dx = np.nonzero((a == 253) & (jw < 0.95))[0]
        if len(dx):
            P[dx, 2] = zm + (P[dx, 2] - zm) * cy
            P[dx, 2] = np.clip(P[dx, 2], zm - 0.92 * W, zm + 0.92 * W)
            degis[dx] = True
        # dinlenmede derinin gerisinde
        sd = np.nonzero(degis)[0]
        X, T, _ = A3.isin(P, I, np.arange(ek0), P[sd, 1], P[sd, 2])
        for k, i in enumerate(sd):
            if T[k] >= 0 and P[i, 0] > X[k] - PAY * ipd:
                P[i, 0] = X[k] - PAY * ipd
    # renk (ayar ne olursa olsun)
    derin = (a == 253) & (jw < 0.95)
    dil = (a == 253) & (jw >= 0.95)
    C[derin, :3] = np.clip(C[derin, :3] * IC_DERIN, 0, 1)
    C[dil, :3] = np.clip(C[dil, :3] * IC_DIL, 0, 1)
    C[a == 254, :3] = np.clip(C[a == 254, :3] * IC_RULO, 0, 1)
    # dudak boyası (araçta boyanmış dudak halkası köşeleri: renk çarpanı < 0,9; bıyık/ak kıl boyanmaz → 1) biraz daha
    # kırmızı-koyu: oyun kamerası uzaklığında dudak tenden ayrılsın
    wd = np.maximum(agirlik_(m, "DudakUst"), agirlik_(m, "DudakAlt"))
    dud = (wd > 0.2) & (a != 252) & (a != 253) & (a != 254) & (C[:, 1] < 0.9)
    C[dud, 0] = np.clip(C[dud, 0] * DUDAK_R, 0, 1)
    C[dud, 1:3] = np.clip(C[dud, 1:3] * DUDAK_GB, 0, 1)
    at = m["pr"]["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    at["COLOR_0"] = ekle(j, b, np.round(np.clip(C, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962)
    j["accessors"][at["COLOR_0"]]["normalized"] = True
    ex["g33d_ayar"] = list(ayar)
    j2, b2 = sikistir(j, b)
    yaz(cikis, j2, b2)


def tasma(ad, yol):
    o = json.load(open(OLCU))[ad]
    t = 0
    for pz in [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]:
        s = TD.denetle(ad, o, yol=yol, secim=[(pz, a_) for a_ in TD.ACILAR])
        t += s[0] + s[1]
    return t


KURU = [False]


def bir(ad):
    yol = os.path.join(KADRO, ad + ".glb")
    m = yukle(ad, yol)
    if not m["g31b"].get("g33c") or m["j"].get("extras", {}).get("g33d_ayar"):
        return ad, None, None, None
    t0 = tasma(ad, yol)
    cik = os.environ.get("G33D_CIKTI", "")       # verilirse sonuç bu dizine yazılır (KADRO değişmez)
    gec = os.path.join(cik or KADRO, "." + ad + ".g33d.glb")
    sec = None; ts = t0
    for ayar in KADEME:
        uygula(ad, ayar, yol, gec)
        t = tasma(ad, gec)
        if t <= t0 + TASMA_PAY or ayar[0] == 0:
            sec = ayar; ts = t
            break
    if sec is not None and not KURU[0]:
        os.replace(gec, os.path.join(cik, ad + ".glb") if cik else yol)
    elif os.path.exists(gec):
        os.remove(gec)
    return ad, sec, t0, ts


if __name__ == "__main__":
    isci = 1; adlar = []
    for a_ in sys.argv[1:]:
        if a_.startswith("--is="):
            isci = int(a_[5:])
        elif a_ == "--kuru":
            KURU[0] = True
        else:
            adlar.append(a_)
    with Pool(isci) as pl:
        for ad, sec, t0, ts in pl.imap(bir, adlar):
            print("G33DAYAR model=%s ayar=%s tasma_once=%s tasma_sonra=%s" % (ad, sec, t0, ts), flush=True)
