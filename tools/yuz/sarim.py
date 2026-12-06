#!/usr/bin/env python3
"""G31b: ek üçgenlerin (perde, diş, kapak) sarımı ve normalleri (GLB yerinde; yuz.py yaz_glb aynı kuralı uygular, bu adım
daha önce yazılmış GLB'ler içindir). Kural: görünür hâllerinde (kapak kapalı: goz_kirp; cep açık: agiz_ac) bakana (+X) ARKA
yüz, köşe normali İÇE (x < 0). Neden: malzeme cull kapalı → Godot arka yüzde normali çevirir, ışık dışa doğru (doğru
aydınlanma); oyunun kontur geçişi (CULL_FRONT, normal boyunca şişirme ~0,3–0,5 ipd) bu arka yüzleri İÇE şişirir → derinin
arkasında kalır. Dinlenmede (kapak/cep derinin arkasında) üçgenler ön yüz → konturda hiç çizilmez. Ön yüz + dış normal
olsaydı dinlenmede arka yüze dönen gizli kapak/cep konturla derinin önüne siyah leke olarak taşardı.
Kullanım: sarim.py [ad...]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, KADRO
from glb import yaz, CT
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")

if __name__ == "__main__":
    olc = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in olc.items() if r.get("yuz"))
    for ad in adlar:
        r = olc[ad]
        m = yukle(ad)
        ex = m["g31b"]
        P_ac = uygula(m, poz_karisim(ad, r, {"agiz_ac": 1.0}))
        P_kp = uygula(m, poz_karisim(ad, r, {"goz_kirp": 1.0}))
        I = m["I"].copy()
        say = 0
        for alan, PP in (("perde_tri", P_ac), ("dis_tri", P_ac), ("kapak_tri", P_kp)):
            a, b = ex[alan]
            if b <= a:
                continue
            T = I[a:b]
            nr = np.cross(PP[T[:, 1]] - PP[T[:, 0]], PP[T[:, 2]] - PP[T[:, 0]])
            ters = nr[:, 0] > 0
            T[ters] = T[ters][:, [0, 2, 1]]
            I[a:b] = T
            say += int(ters.sum())
        j, bb = m["j"], m["b"]
        # normaller: etiketli (alfa < 255) köşelerde x < 0
        a_ = np.round(m["C"][:, 3] * 255)
        et = (a_ >= 250) & (a_ <= 254)        # G31c: 0–200 kontur maskesi (deri), 250–254 ek sınıf etiketi
        N = m["N"].copy()
        cev = et & (N[:, 0] > 0)
        N[cev] = -N[cev]
        nacc = j["accessors"][m["pr"]["attributes"]["NORMAL"]]
        nbv = j["bufferViews"][nacc["bufferView"]]
        assert nacc["componentType"] == 5126 and "byteStride" not in nbv
        no = nbv.get("byteOffset", 0) + nacc.get("byteOffset", 0)
        nv = N.astype(np.float32).tobytes()
        bb[no:no + len(nv)] = nv
        acc = j["accessors"][m["pr"]["indices"]]
        bv = j["bufferViews"][acc["bufferView"]]
        o = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        veri = I.reshape(-1).astype(CT[acc["componentType"]]).tobytes()
        assert len(veri) == acc["count"] * np.dtype(CT[acc["componentType"]]).itemsize
        bb[o:o + len(veri)] = veri
        yaz(os.path.join(KADRO, ad + ".glb"), j, bb)
        print("SARIM %s cevrilen=%d normal=%d" % (ad, say, int(cev.sum())))
