#!/usr/bin/env python3
"""G31c (madde 6): ifade ölçüsü (yazılmış GLB'nin gerçek derisi, oyundaki genlikle: ipd × genlik). Ağız köşesi (dudak yolunun
uç köşeleri) kayması ve kaş iç ucu (kaş nirengisinden göz ortasına doğru 0,2 ipd, deri köşesi) kayması, ipd biriminde.
Ağırlık: oyundaki duygu ağırlığı (DUYGU); IFADE_TAM=1 ile pozun kendisi (1,0). Ölçüt: gülümse köşe ≥ 0,06 ipd (yukarı + yana), üzgün köşe ≥ 0,06 ipd (aşağı), kaş iç ucu üzgün/kızgın ≥ 0,05 ipd
(üzgün yukarı-içe, kızgın = kas_cat aşağı-içe).
Kullanım: ifade_olc.py [ad...]  → IFADEOLC satırları, son satır IFADETEST PASS|FAIL"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, agirlik
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")


def olc(ad, r):
    m = yukle(ad)
    ex = m["g31b"]
    o = dict(r)
    o["ipd"] = r["ipd"] * (1.0 if r.get("dogrulandi") else 0.7)    # oyundaki genlik (g_deri_yuz.gd kur)
    ipd = r["ipd"]
    kose = [ex["dudak_ust"][0], ex["dudak_ust"][-1]]
    zc = 0.5 * (m["P"][kose[0], 2] + m["P"][kose[1], 2])
    # kaş iç ucu: kaş kemiği konumundan (bağ matrisi) ortaya doğru 0,2 ipd'deki en yakın Kas ağırlıklı köşe
    ic = []
    for kn in ("Kas_R", "Kas_L"):
        bi = m["adlar"].index(kn)
        o_ = m["bag"][bi][:3, 3]
        hedef = o_ + np.array([0, 0, -np.sign(o_[2] - zc) * 0.2 * ipd])
        w = (m["W"] * (m["J"] == bi)).sum(1)
        aday = np.nonzero(w > 0.3)[0]
        ic.append(int(aday[np.argmin(np.linalg.norm(m["P"][aday] - hedef, axis=1))]) if len(aday) else -1)
    sonuc = {}
    # oyundaki duygu ağırlığıyla (g_deri_yuz.gd DUYGU: happy gülümse 0,75, sad üzgün 0,75, angry kas_cat 0,85, skeptic alay 0,7)
    tam = os.environ.get("IFADE_TAM") == "1"       # 1: pozun kendisi (ağırlık 1,0)
    for ifd, a in (("gulumse", 0.75), ("uzgun", 0.75), ("kas_cat", 0.85), ("alay", 0.7)):
        a = 1.0 if tam else a
        P2 = uygula(m, poz_karisim(ad, o, {ifd: a}))
        dk = [(P2[k] - m["P"][k]) / ipd for k in kose]
        di = [(P2[k] - m["P"][k]) / ipd if k >= 0 else np.zeros(3) for k in ic]
        sonuc[ifd] = dict(kose_y=[round(float(d[1]), 3) for d in dk], kose=[round(float(np.linalg.norm(d)), 3) for d in dk],
                          kas_ic_y=[round(float(d[1]), 3) for d in di], kas_ic=[round(float(np.linalg.norm(d)), 3) for d in di])
    return sonuc


if __name__ == "__main__":
    olcu = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in olcu.items() if r.get("yuz"))
    hata = 0
    for ad in adlar:
        r = olcu[ad]
        s = olc(ad, r)
        g, u, k = s["gulumse"], s["uzgun"], s["kas_cat"]
        sorun = []
        if min(g["kose_y"]) < 0.04 or min(g["kose"]) < 0.06:
            sorun.append("gulumse")
        if max(u["kose_y"]) > -0.06:
            sorun.append("uzgun_kose")
        if min(u["kas_ic"]) < 0.05:
            sorun.append("uzgun_kas")
        if min(k["kas_ic"]) < 0.05:
            sorun.append("kizgin_kas")
        print("IFADEOLC model=%s gulumse_kose=%s/%s uzgun_kose_y=%s uzgun_kas_ic=%s kizgin_kas_ic=%s%s" % (
            ad, g["kose"], g["kose_y"], u["kose_y"], u["kas_ic"], k["kas_ic"], "" if not sorun else " HATA=" + ",".join(sorun)))
        hata += bool(sorun)
    print("IFADETEST %s hata=%d model=%d" % ("PASS" if hata == 0 else "FAIL", hata, len(adlar)))
