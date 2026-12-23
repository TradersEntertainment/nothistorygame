#!/usr/bin/env python3
"""goster.py <poz klasörü> <çıktı.png> <ad:kare:yön> ... [--s 300] : dokulu kare + yanında delinen pikseller kırmızı (denetim)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
import olc
from cekirdek import ciz, deri, bakis, doku_oku

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")


def cift_kare(m, dk, k, yon, s=300.0, J=None, W=None, atik=None, egim=10.0, V=None, geri=None):
    J = m.J if J is None else J; W = m.W if W is None else W
    P = deri(m.V if V is None else V, J, W, m.MW[k])
    V0, N0, isa, snf, renk = olc.hazirla(m)
    eski = m.F
    sec = np.ones(len(m.F), bool) if atik is None else ~atik
    m.F = eski[sec]
    ze = olc.zemin(m.kare[k][0])
    g = np.zeros(len(P)) if geri is None else olc.geri_kare(geri, P[:, 1] - m.kok[k][1, 3], olc.normal_kare(m, J, W, k) if geri.ndim == 2 else None, bakis(yon, egim))
    im, (x0, y0, w, h) = ciz(m, P, yon, egim=egim, doku=dk, s=s, geri=g, zemin=ze)
    X = P @ bakis(yon, egim).T; X[:, 2] += g
    M = olc._maske(X, P[:, 1] - g * np.sin(np.radians(egim)) if ze else np.ones(len(P)), m.F, V0, N0[sec], snf[sec], renk[sec], isa[sec], x0, y0, s, w, h).reshape(h, w)[::-1]
    m.F = eski
    r = im.copy()
    r[M == 2] = (255, 0, 0)
    r[M == 1] = (r[M == 1] * 0.55 + 90).astype(np.uint8)
    return im, r, int((M == 2).sum())


def yan_yana(ims, zemin=200):
    h = max(i.shape[0] for i in ims)
    return np.concatenate([np.pad(i, ((h - i.shape[0], 0), (0, 6), (0, 0)), constant_values=zemin) for i in ims], 1)


def yaz(im, s):
    p = Image.fromarray(im); ImageDraw.Draw(p).text((4, 2), s, fill=(0, 0, 0)); return np.asarray(p)


if __name__ == "__main__":
    a = sys.argv[1:]
    s = 300.0
    if "--s" in a:
        i = a.index("--s"); s = float(a[i + 1]); del a[i:i + 2]
    mo = {}
    out = []
    for x in a[2:]:
        ad, k, y = x.split(":")
        if ad not in mo:
            mo[ad] = (olc.yukle(a[0], ad), doku_oku(KOK, ad))
        m, dk = mo[ad]
        im, r, n = cift_kare(m, dk, int(k), float(y), s)
        out += [yaz(im, "%s %s%d" % (ad, *m.kare[int(k)])), yaz(r, "%d px" % n)]
    Image.fromarray(yan_yana(out)).save(a[1])
