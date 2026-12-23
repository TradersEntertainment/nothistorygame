#!/usr/bin/env python3
"""kotu.py <poz> <düzeltme klasörü|-> <çıktı.png> <ad,ad> <hareket,hareket> [--s 330] [--geri 1] [--olcu T|G|Y]: her model × hareketin en kötü karesi (dokulu + kırmızı), bel altı"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import olc
from cekirdek import doku_oku
from goster import cift_kare, yan_yana, yaz, KOK
from once_sonra import uygula
import kumas43
a = sys.argv[1:]
s = 330.0
if "--s" in a:
    i = a.index("--s"); s = float(a[i + 1]); del a[i:i + 2]
ge = 0.0
ol = "T"
if "--olcu" in a:
    i = a.index("--olcu"); ol = a[i + 1]; del a[i:i + 2]
if "--geri" in a:
    i = a.index("--geri"); ge = float(a[i + 1]); del a[i:i + 2]
st = []
for ad in a[3].split(","):
    m = olc.yukle(a[0], ad); dk = doku_oku(KOK, ad)
    if a[1] != "-":
        J, W, at, V = uygula(m, a[1])
    else:
        J, W, at, V = m.J, m.W, None, m.V
    G = kumas43.bacak_payi(m) if ge else None
    sr = []
    for h in a[4].split(","):
        k = [i for i, x in enumerate(m.kare) if x[0] == h]
        o = olc.olc(m, k, J, W, V=V, atik=at, geri=G)
        q, y = np.unravel_index(o[ol].argmax(), o[ol].shape)
        im, r, n = cift_kare(m, dk, k[q], float(olc.YON[y]), s, J, W, atik=at, V=V, geri=G)
        u = int(im.shape[0] * (0.3 if h in ("dur", "konus", "yuru", "yuru_hizli", "kos") else 0.1))
        sr += [yaz(im[u:], "%s %s%d y%d" % (ad, *m.kare[k[q]], olc.YON[y])), yaz(r[u:], "%.2f%%" % (o[ol][q, y] / o["S"] * 100))]
    st.append(yan_yana(sr))
w = max(i.shape[1] for i in st)
Image.fromarray(np.concatenate([np.pad(i, ((0, 6), (0, w - i.shape[1]), (0, 0)), constant_values=120) for i in st], 0)).save(a[2])
