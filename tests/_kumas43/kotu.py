#!/usr/bin/env python3
"""kotu.py <poz> <düzeltme klasörü|-> <çıktı.png> <ad,ad> <hareket,hareket> [--s 330]: her model × hareketin en kötü karesi (dokulu + kırmızı), bel altı"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import olc
from cekirdek import doku_oku
from goster import cift_kare, yan_yana, yaz, KOK
from once_sonra import uygula
a = sys.argv[1:]
s = 330.0
if "--s" in a:
    i = a.index("--s"); s = float(a[i + 1]); del a[i:i + 2]
st = []
for ad in a[3].split(","):
    m = olc.yukle(a[0], ad); dk = doku_oku(KOK, ad)
    if a[1] != "-":
        J, W, at, V = uygula(m, a[1])
    else:
        J, W, at, V = m.J, m.W, None, m.V
    sr = []
    for h in a[4].split(","):
        k = [i for i, x in enumerate(m.kare) if x[0] == h]
        o = olc.olc(m, k, J, W, V=V, atik=at)
        q, y = np.unravel_index(o["T"].argmax(), o["T"].shape)
        im, r, n = cift_kare(m, dk, k[q], float(olc.YON[y]), s, J, W, atik=at, V=V)
        u = int(im.shape[0] * (0.3 if h in ("dur", "konus", "yuru", "yuru_hizli", "kos") else 0.1))
        sr += [yaz(im[u:], "%s %s%d y%d" % (ad, *m.kare[k[q]], olc.YON[y])), yaz(r[u:], "%.2f%%" % (o["T"][q, y] / o["S"] * 100))]
    st.append(yan_yana(sr))
w = max(i.shape[1] for i in st)
Image.fromarray(np.concatenate([np.pad(i, ((0, 6), (0, w - i.shape[1]), (0, 0)), constant_values=120) for i in st], 0)).save(a[2])
