#!/usr/bin/env python3
"""son_olcu.py <eski döküm> <yeni döküm> <çözüm klasörü> <çıktı klasörü> [--ad a,b] [--parca k/n]
DÜZELTİLMİŞ OYUNUN ÖLÇÜSÜ. eski döküm: GDERI_KUMAS0=1 ile, yeni döküm: düzeltme açıkken poz_dok.gd. Sınıflar (kumaş / bacak / gizli) eski ağın
dinlenme duruşundan alınır; köşe, ağırlık, bacak işareti (alfa 240-254) ve POZLAR yeni dökümden, yani oyunun gerçekten çizdiğinden okunur.
Yeni ağın köşesi, ağırlığı ve üçgen sayısı çözümle birebir karşılaştırılır; tutmazsa HATA. Model başına <ad>.json: {once, sonra}."""
import os
import sys
import json
import time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import olc
from cekirdek import Model

PAY = {240: (0.10, 0), 241: (0.025, 0), 242: (0.12, 0), 243: (0, 0.10), 244: (0.02, 0), 245: (0.35, 0), 246: (0.34, 0), **{247 + i: (0.10, 0, 0.1 * i) for i in range(8)}}         # scripts/level/isik.gd KOSE


def yogun(m, J, W):
    Y = np.zeros((len(J), m.nb))
    for k in range(4):
        np.add.at(Y, (np.arange(len(J)), J[:, k]), W[:, k])
    return Y


def yeni_ag(a, b, coz):
    """yeni dökümün eski köşe sırasındaki hâli: J, W, V, geri, atik ve doğrulama hataları"""
    V = a.V.copy(); J = a.J.copy(); W = a.W.copy(); al = np.zeros(len(a.V), int)
    for pa, pb in zip(a.parca, b.parca):
        i, j, n = pa["v0"], pb["v0"], pa["n"]
        V[i:i + n] = b.V[j:j + n]; J[i:i + n] = b.J[j:j + n]; W[i:i + n] = b.W[j:j + n]
        al[i:i + n] = np.round(b.C[j:j + n, 3] * 255)
    geri = np.zeros((len(V), 3)); geri[:, 2] = 9
    for k, p in PAY.items():
        geri[al == k] = tuple(p) + (9.0,) * (3 - len(p))
    f = os.path.join(coz, a.ad + ".npz")
    atik = np.zeros(len(a.F), bool); h = []
    if os.path.exists(f):
        d = np.load(f); atik = d["atik"]
        kul = np.zeros(len(V), bool); kul[a.F[a.bolge & ~atik]] = True
        if np.abs(V - d["V"])[kul].max() > 2e-4:
            h.append("köşe %.5f" % np.abs(V - d["V"])[kul].max())
        if np.abs(yogun(a, J, W) - yogun(a, d["J"], d["W"].astype(float)))[kul].sum(1).max() > 0.05:
            h.append("ağırlık")
    if len(b.F) != len(a.F) - atik.sum():
        h.append("üçgen %d != %d" % (len(b.F), len(a.F) - atik.sum()))
    return J, W, V, geri, atik, h


def olc_yeni(e, y, coz, ad, **k):
    a = olc.yukle(e, ad); olc.hazirla(a)
    r0 = olc.ozet(a, olc.olc(a, **k))
    b = Model(y, ad)
    # kemikler ada göre eşlenir: ek kemiklerin (etek baldırı, pelerin) sırası oyunda başka olabilir; hiç kurulmamışsa taşıdığı köşe de yoktur
    yok = [q for q in b.kemik if q not in a.kemik]; assert not yok, (ad, yok)
    es = np.array([a.kemik.index(q) for q in b.kemik]); b.J = es[b.J]
    MW = a.MW[:1].repeat(len(b.kare), 0) * 0; M = np.zeros((len(b.kare),) + a.M.shape[1:]); MW[:, es] = b.MW; M[:, es] = b.M
    J, W, V, geri, atik, h = yeni_ag(a, b, coz)
    if sorted(set(a.kemik) - set(b.kemik)) and yogun(a, J, W)[:, [i for i, q in enumerate(a.kemik) if q not in b.kemik]].max() > 0.01:
        h.append("kemik eksik")
    a.MW, a.M, a.kok, a.kare = MW, M, b.kok, b.kare
    olc.siluet(a)
    return a, r0, olc.ozet(a, olc.olc(a, None, J, W, V=V, atik=atik, geri=geri, **k)), h


if __name__ == "__main__":
    a = sys.argv[1:]
    e, y, coz, ck = a[:4]
    ops = {a[i][2:]: a[i + 1] for i in range(4, len(a) - 1) if a[i].startswith("--")}
    os.makedirs(ck, exist_ok=True)
    adlar = ops["ad"].split(",") if "ad" in ops else sorted(f[:-5] for f in os.listdir(e) if f.endswith(".json"))
    if "parca" in ops:
        k, n = map(int, ops["parca"].split("/")); adlar = adlar[k::n]
    for ad in adlar:
        t = time.time()
        _, r0, r1, h = olc_yeni(e, y, coz, ad)
        json.dump(dict(once=r0, sonra=r1, hata=h), open(os.path.join(ck, ad + ".json"), "w"))
        f = lambda r, q: max(x[q] for x in r.values())
        print("%-18s oran %%%.2f>%.2f göz %.2f>%.2f yama %.2f>%.2f kesik %.0f>%.0f cm  %.0fsn %s" % (ad, *[f(r, q) for q in ("oran", "goz", "yama", "kesik") for r in (r0, r1)], time.time() - t, "HATA " + ", ".join(h) if h else ""), flush=True)
