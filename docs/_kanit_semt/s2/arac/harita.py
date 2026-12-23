#!/usr/bin/env python3
"""Izgaradan semt haritası (arsa dizimini denetlemek için): su, yol, ev, eser, boş arsa, çarpışma kutuları, yer kayıtları.
   IZGARA=<klasör> python3 harita.py e n yarıçap_m(v2) çıktı.png [yer.json]"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
D = os.environ["IZGARA"]
J = json.load(open(D + "/izgara.json")); nx, nz = J["nx"], J["nz"]
occ = np.fromfile(D + "/occ.bin", np.uint8).reshape(nz, nx); h = np.fromfile(D + "/h.bin", "<f4").reshape(nz, nx); su = np.fromfile(D + "/su.bin", np.uint8).reshape(nz, nx)
RENK = np.array([[214, 200, 170], [150, 150, 150], [190, 110, 80], [120, 90, 130], [235, 225, 200], [150, 175, 110], [200, 190, 120]], np.uint8)


def ciz(e, n, r, yol, kayit=(), olcek=6, kutu=None):
    cx, cz = e * .35, -n * .35
    w = int(2 * r * olcek); xs = cx - r + (np.arange(w) + .5) / olcek; zs = cz - r + (np.arange(w) + .5) / olcek
    i = np.clip(((xs - J["x0"]) / 2).astype(int), 0, nx - 1); j = np.clip(((zs - J["z0"]) / 2).astype(int), 0, nz - 1)
    im = RENK[occ[np.ix_(j, i)]].copy(); s = su[np.ix_(j, i)] == 1; im[s] = [90, 130, 170]
    hh = h[np.ix_(j, i)]; k = np.zeros_like(s); k[1:, :] |= np.floor(hh[1:]) != np.floor(hh[:-1]); k[:, 1:] |= np.floor(hh[:, 1:]) != np.floor(hh[:, :-1]); k &= ~s; im[k] = (im[k] * .82).astype(np.uint8)
    im = Image.fromarray(im); d = ImageDraw.Draw(im, "RGBA"); P = lambda x, z: ((x - cx + r) * olcek, (z - cz + r) * olcek)
    if kutu:
        for q in kutu:
            if q["y"][1] - q["y"][0] > .5: d.polygon([P(*p) for p in q["p"]], outline=(60, 40, 40, 160))
    for q in J["ev"]:
        x, z, y, _, sx, sz = q[:6]
        if abs(x - cx) < r and abs(z - cz) < r: c, s = np.cos(y), np.sin(y); d.polygon([P(x + a * c + b * s, z - a * s + b * c) for a, b in ((-sx / 2, -sz / 2), (sx / 2, -sz / 2), (sx / 2, sz / 2), (-sx / 2, sz / 2))], fill=(190, 90, 60, 200), outline=(90, 40, 30))
    for q in J["eser"]:
        if abs(q[1] - cx) < r and abs(q[3] - cz) < r:
            a = P(q[1], q[3])
            if "suru" not in q[0]: d.ellipse([a[0] - q[5] * olcek, a[1] - q[5] * olcek, a[0] + q[5] * olcek, a[1] + q[5] * olcek], outline=(120, 0, 160, 220))
            d.text(a, q[0], fill=(80, 0, 110))
    for q in kayit:
        d.polygon([P(*p) for p in q["iz"]], fill=q.get("renk", (40, 90, 200, 150)), outline=(10, 20, 80))
        if "ad" in q: d.text(P(*q["iz"][0]), q["ad"], fill=(0, 0, 0))
    im.save(yol); return im


if __name__ == "__main__":
    e, n, r = map(float, sys.argv[1:4])
    ciz(e, n, r, sys.argv[4], json.load(open(sys.argv[5])) if len(sys.argv) > 5 else ())
