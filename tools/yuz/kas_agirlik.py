#!/usr/bin/env python3
"""G31c (madde 6): yazılmış yüzlü GLB'lerde kaş kemiği (Kas_R/L) ağırlıklarını yuz.py kas_pay kuralıyla yeniden kurar
(G31c'nin bütün kadro koşusundan SONRA düzelen kural: seyrek ağda kaş noktasına en yakın köşe uzak kalıyordu, kaş
oynamıyordu). yuz.py aynı işlevi kullanır; bu adım yeniden koşmadan aynı sonucu verir (yerinde yazar, öz denetimli).
Kural: köşenin yüz toplamı hw = Head + Jaw + Agiz + Kas; Kas = kas_pay × hw (Jaw/Agiz payı değişmez, sığmazsa Kas
küçülür), Head = kalan. Etiketli ek köşeler (ağız içi, diş, kapak/kirpik — alfa 250–254) değişmez; yalnız kapak kök
sırası (Kapak ağırlığı 0, deri ağırlığını kopyalar) deriyle aynı kuralı alır.
Kullanım: kas_agirlik.py [ad...]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, KADRO
from glb import yaz, CT
from yuz import kas_pay

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")


def isle(ad, r):
    m = yukle(ad)
    adl = m["adlar"]
    bi = {k: adl.index(k) for k in ("Head", "Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L")}
    J = m["J"].copy(); W = m["W"].copy()
    def w_of(b):
        return (W * (J == b)).sum(1)
    hw = sum(w_of(bi[k]) for k in ("Head", "Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L"))
    kap = w_of(bi["Kapak_R"]) + w_of(bi["Kapak_L"])
    a_ = np.round(m["C"][:, 3] * 255)
    etiket = (a_ >= 250) & (a_ <= 254)
    oynar = ~(etiket & ((kap > 0) | (a_ >= 252)))       # perde/diş hep sabit; kapak/kirpik yalnız kök sırası (Kapak 0)
    gecerli = (hw >= 0.6) & ~etiket
    ipd = r["ipd"]
    K = np.array(r["kas3"]); G = np.array(r["goz3"])
    pR = kas_pay(m["P"], K[0], G[0], ipd, gecerli)
    pL = kas_pay(m["P"], K[1], G[1], ipd, gecerli)
    diger = w_of(bi["Jaw"]) + w_of(bi["Agiz_R"]) + w_of(bi["Agiz_L"])
    degis = 0; kayip = 0
    for i in np.nonzero(oynar & (hw > 1e-4))[0]:
        top = pR[i] + pL[i]
        yer = max(hw[i] - diger[i], 0.0)
        kR = pR[i] * hw[i]; kL = pL[i] * hw[i]
        if kR + kL > yer:
            f = yer / max(kR + kL, 1e-9); kR *= f; kL *= f
        d = {}
        for jj, ww in zip(J[i], W[i]):
            if ww > 0 and jj not in (bi["Kas_R"], bi["Kas_L"], bi["Head"]):
                d[int(jj)] = d.get(int(jj), 0.0) + float(ww)
        if kR > 1e-4:
            d[bi["Kas_R"]] = kR
        if kL > 1e-4:
            d[bi["Kas_L"]] = kL
        h = hw[i] - diger[i] - kR - kL
        if h > 1e-5:
            d[bi["Head"]] = h
        sr = sorted(d.items(), key=lambda t: -t[1])
        if len(sr) > 4:
            kayip = max(kayip, sum(v for _, v in sr[4:]))
        sr = sr[:4]
        tw = sum(v for _, v in sr)
        nJ = [a for a, _ in sr] + [0] * (4 - len(sr)); nW = [v / tw for _, v in sr] + [0.0] * (4 - len(sr))
        if np.abs(np.array(nW) - W[i]).max() > 1e-5 or list(nJ) != list(J[i]):
            degis += 1
        J[i] = nJ; W[i] = nW
    j, bb = m["j"], m["b"]
    for at, arr in (("JOINTS_0", J), ("WEIGHTS_0", W)):
        acc = j["accessors"][m["pr"]["attributes"][at]]
        bv = j["bufferViews"][acc["bufferView"]]
        assert "byteStride" not in bv or bv["byteStride"] == np.dtype(CT[acc["componentType"]]).itemsize * 4
        o = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        veri = arr.astype(CT[acc["componentType"]]).tobytes()
        assert len(veri) == acc["count"] * 4 * np.dtype(CT[acc["componentType"]]).itemsize
        bb[o:o + len(veri)] = veri
    yaz(os.path.join(KADRO, ad + ".glb"), j, bb)
    m2 = yukle(ad)
    assert np.allclose(m2["W"], W, atol=1e-6) and (m2["J"] == J).all(), "öz denetim"
    kas = (W * ((J == bi["Kas_R"]) | (J == bi["Kas_L"]))).sum(1)
    return degis, float(kas.max()), kayip


if __name__ == "__main__":
    olc = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in olc.items() if r.get("yuz"))
    for ad in adlar:
        d, km, kay = isle(ad, olc[ad])
        print("KASAGIRLIK %s degisen=%d kas_en=%.2f dort_kayip=%.3f" % (ad, d, km, kay))
