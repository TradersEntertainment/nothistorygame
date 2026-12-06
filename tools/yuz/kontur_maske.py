#!/usr/bin/env python3
"""G31c (madde 4): yazılmış yüzlü GLB'lerde kontur maskesini (COLOR_0 alfası, 0–200 = oran, 255 = tam) yuz.py
kontur_maske kuralıyla yeniden yazar (maske sınırları değişince aracı yeniden koşmadan; etiketli ek köşeler 250–254 aynı).
Nirengi olcu.json'dan (goz3, kas3, agiz3, ipd); Head ağırlığı = yazılmış dosyada Head + yüz kemikleri toplamı.
Kullanım: kontur_maske.py [ad...]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, KADRO
from glb import yaz
from yuz import kontur_maske

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")

if __name__ == "__main__":
    olc = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in olc.items() if r.get("yuz"))
    for ad in adlar:
        r = olc[ad]
        m = yukle(ad)
        adl = m["adlar"]
        hw = sum((m["W"] * (m["J"] == adl.index(k))).sum(1) for k in ("Head", "Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L"))
        G = [np.array(x) for x in r["goz3"]]; K = [np.array(x) for x in r["kas3"]]; A = [np.array(x) for x in r["agiz3"]]
        Y = dict(ipd=r["ipd"], zc=0.5 * (G[0][2] + G[1][2]), G=G, K=K, A=A)
        km = kontur_maske(m["P"], hw, Y)
        a_ = np.round(m["C"][:, 3] * 255)
        etiket = (a_ >= 250) & (a_ <= 254)
        C = m["C"].copy()
        tam = (km > 0.995) & ~etiket
        C[~etiket & ~tam, 3] = np.round(np.clip(km[~etiket & ~tam], 0, 1) * 200) / 255.0
        C[tam, 3] = 1.0
        j, bb = m["j"], m["b"]
        acc = j["accessors"][m["pr"]["attributes"]["COLOR_0"]]
        bv = j["bufferViews"][acc["bufferView"]]
        assert acc["componentType"] == 5121 and ("byteStride" not in bv or bv["byteStride"] == 4)
        o = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        veri = np.round(np.clip(C, 0, 1) * 255).astype(np.uint8).tobytes()
        bb[o:o + len(veri)] = veri
        yaz(os.path.join(KADRO, ad + ".glb"), j, bb)
        m2 = yukle(ad)
        assert np.abs(m2["C"] - np.round(np.clip(C, 0, 1) * 255) / 255.0).max() < 1e-6, "öz denetim"
        print("KONTURMASKE %s maskeli=%d etiket=%d" % (ad, int((~etiket & ~tam).sum()), int(etiket.sum())))
