"""Modelden kopuk bir adayı (gövdeye bağı olmayan parça) siler: üçgenleri dizinden çıkar, köşe sırası ve öbür her şey aynı kalır.

python tools/model/ada_sil.py <model.glb> [x y z] [--yaz]
Noktasız: kopuk adaları listeler (üçgen, kutu; ağ uzayı). Noktayla: kutusu o noktayı içeren en küçük adayı siler.
biz_muhafiz: miğferin arkasında kopuk sorguç şeridi (uzakta tel halka görünüyordu): -0.03 0.93 -0.002
"""
import json
import struct
import sys

import numpy as np

import glb


def adalar(P, F):
    _, i = np.unique(np.round(P * 2e4).astype(np.int64), axis=0, return_inverse=True)
    i = i.reshape(-1)
    k = np.arange(i.max() + 1)
    f = i[F]
    while True:      # her köşe komşularının en küçük sırasını alır
        m = k[f].min(1)
        y = k.copy()
        for s in range(3):
            np.minimum.at(y, f[:, s], m)
        if (y == k).all():
            return k[f[:, 0]]
        k = y


def main(a):
    yol, nokta = a[0], [float(x) for x in a[1:] if x != "--yaz"]
    j, b = glb.oku(yol)
    en = None
    for m in j["meshes"]:
        for p in m["primitives"]:
            P, F = glb.acc(j, b, p["attributes"]["POSITION"]), glb.acc(j, b, p["indices"]).reshape(-1, 3)
            ad = adalar(P, F)
            for k in np.unique(ad):
                q = P[F[ad == k]].reshape(-1, 3)
                lo, hi, n = q.min(0), q.max(0), int((ad == k).sum())
                if not nokta:
                    print("%6d üçgen  %s  %s" % (n, lo.round(3), hi.round(3)))
                elif (lo <= nokta).all() and (hi >= nokta).all() and (en is None or n < en[0]):
                    en = (n, p, F, ad != k)
    if en is None:
        return
    n, p, F, kal = en
    ac = j["accessors"][p["indices"]]
    bv = j["bufferViews"][ac["bufferView"]]
    veri = F[kal].astype(glb.CT[ac["componentType"]]).tobytes()
    o, eski = bv.get("byteOffset", 0), bv["byteLength"]
    assert ac.get("byteOffset", 0) == 0 and eski >= F.size * np.dtype(glb.CT[ac["componentType"]]).itemsize
    yer = veri + bytes(-len(veri) % 4)
    fark = eski + (-eski % 4) - len(yer)
    b = bytes(b[:o]) + yer + bytes(b[o + eski + (-eski % 4):])
    ac["count"], bv["byteLength"] = int(kal.sum()) * 3, len(veri)
    for v in j["bufferViews"]:
        if v.get("byteOffset", 0) > o:
            v["byteOffset"] -= fark
    j["buffers"][0]["byteLength"] = len(b)
    print("silinen %d üçgen, kalan %d, %d bayt kısaldı" % (n, kal.sum(), fark))
    if "--yaz" in a:
        s = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
        s += b" " * (-len(s) % 4)
        b += bytes(-len(b) % 4)
        open(yol, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(s) + len(b)) + struct.pack("<I4s", len(s), b"JSON") + s
                              + struct.pack("<I4s", len(b), b"BIN\0") + b)


main(sys.argv[1:])
