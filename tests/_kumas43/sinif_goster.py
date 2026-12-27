#!/usr/bin/env python3
"""sinif_goster.py <poz klasörü> <çıktı.png> <ad,ad>: dinlenmede sınıflar. Mavi uzuv, yeşil kumaş, kırmızı gizli; ikinci görünüş kumaş kaldırılmış"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import olc
from cekirdek import ciz
from goster import yan_yana, yaz
out = []
for ad in sys.argv[3].split(","):
    m = olc.yukle(sys.argv[1], ad)
    V0, N0, isa, snf, renk = olc.hazirla(m)
    P = np.stack([-V0[:, 2], V0[:, 1], V0[:, 0]], 1)
    b = np.full((len(m.F), 3), -1.0); print(ad, "dolu %.2f" % m.dolu_oran)
    b[m.kumas] = (90, 200, 90); b[m.gizli & m.bolge] = (230, 60, 50); b[m.uzuv & ~m.gizli] = (70, 110, 240); b[m.uzuv & m.gizli] = (200, 60, 220)
    out += [yaz(ciz(m, P, y, boya=b, s=260)[0], ad) for y in (0, 135)]
    t = ~m.kumas
    F, m.F = m.F, m.F[t]
    out.append(yaz(ciz(m, P, 20, boya=b[t], s=260)[0], "kumassiz")); m.F = F
Image.fromarray(yan_yana([o for o in out if o is not None])).save(sys.argv[2])
