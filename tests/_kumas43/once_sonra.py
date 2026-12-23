#!/usr/bin/env python3
"""once_sonra.py <poz klasörü> <düzeltme klasörü> <çıktı.png> <ad:kare:yön> ... [--s 300] [--sira 6]: üstte önce, altta sonra (kırmızı: delinen)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import olc
from cekirdek import doku_oku
from goster import cift_kare, yan_yana, yaz, KOK


def uygula(m, dz):
    """düzeltmeyi yükle: (J, W, F)"""
    d = np.load(os.path.join(dz, m.ad + ".npz"))
    return d["J"], d["W"].astype(float), d["atik"], d["V"]


def satir(m, dk, k, y, s, dz):
    J, W, atik, V = uygula(m, dz)
    a = cift_kare(m, dk, k, y, s)
    b = cift_kare(m, dk, k, y, s, J, W, atik=atik, V=V)
    return a, b


if __name__ == "__main__":
    a = sys.argv[1:]
    def al(n, v):
        if n in a:
            i = a.index(n); r = a[i + 1]; del a[i:i + 2]; return type(v)(r)
        return v
    s = al("--s", 300.0); sira = al("--sira", 6)
    mo = {}
    kol = []
    for x in a[3:]:
        ad, k, y = x.split(":")
        if ad not in mo:
            m = olc.yukle(a[0], ad); mo[ad] = (m, doku_oku(KOK, ad))
        m, dk = mo[ad]
        o, n = satir(m, dk, int(k), float(y), s, a[1])
        ust = yan_yana([yaz(o[0], "%s %s%d y%s" % (ad, *m.kare[int(k)], y)), yaz(o[1], "%d" % o[2])])
        alt = yan_yana([n[0], yaz(n[1], "%d" % n[2])])
        w = max(ust.shape[1], alt.shape[1])
        f = lambda i: np.pad(i, ((0, 4), (0, w - i.shape[1]), (0, 0)), constant_values=200)
        kol.append(np.concatenate([f(ust), f(alt)], 0))
    st = []
    for i in range(0, len(kol), sira):
        st.append(yan_yana(kol[i:i + sira]))
    w = max(i.shape[1] for i in st)
    Image.fromarray(np.concatenate([np.pad(i, ((0, 8), (0, w - i.shape[1]), (0, 0)), constant_values=120) for i in st], 0)).save(a[2])
