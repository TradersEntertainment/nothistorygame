# odun.py — ateşin yakıtı (P6): P5'in `esya_kiris` parçalarından çatılmış, ortası kömürleşmiş dört beş odun. Ateş taşın üstünde kendiliğinden yanıyor gibiydi (ara 8 kör turu).
import numpy as np
from i3d import birlestir

ATES = [(-3.6, -16.0), (3.7, -31.0), (3.6, -11.0), (-3.7, -27.0)]                      # scripts/level/fallen_city.gd'deki ateşlerin bölgede kalanları
# taban yarıçapı, açı (°), boy, kalınlık çarpanı, eğim (°)
ODUN = [(.46, 15, 1.05, .62, 27), (.50, 98, .95, .55, 31), (.44, 170, 1.15, .66, 24), (.52, 238, .90, .52, 33), (.30, 310, 1.20, .70, 8)]


def yigin(ag, k):
    L = []
    for i, (r, aci, boy, kal, eg) in enumerate(ODUN):
        a = ag("esya_kiris_" + "ab"[i % 2], k)
        P = a["P"].astype(float) * [kal, kal, boy / 2.4]
        P[:, 1] -= P[:, 1].min(); N = a["N"].astype(float) / [kal, kal, boy / 2.4]
        t, e = np.radians(aci), np.radians(eg)
        P[:, 2] += boy / 2                                                             # uç başlangıçta: dışarıdan ortaya uzanır
        D = np.array([[1, 0, 0], [0, np.cos(e), np.sin(e)], [0, -np.sin(e), np.cos(e)]])      # ucu kalkar
        Y = np.array([[np.cos(t), 0, np.sin(t)], [0, 1, 0], [-np.sin(t), 0, np.cos(t)]])
        P = P @ D.T; N = N @ D.T
        P[:, 2] -= r + .12
        P = P @ Y.T; N = N @ Y.T; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        P[:, 1] += -P[:, 1].min() + .012 + (.10 if i == 4 else 0)
        C, O = a["C"].copy(), a["O"].astype(int)
        ic = np.clip(1 - (np.hypot(P[:, 0], P[:, 2]) - .16) / .34, 0, 1)
        u = np.arange(len(P)); f = a["I"]; tic = ic[f].mean(1) > .25                   # iç uç kömür (katman 16), dış uç isli tahta
        kom = np.zeros(len(P), bool); kom[f[tic].ravel()] = True
        O = np.where(kom, (O & ~0xFFF) | 16, (O & ~0xFE0) | (18 << 5))                 # dış uç: isli koyu ahşap (palet 18)
        C[:, 2] = np.clip(np.maximum(C[:, 2] * .5, 110 + 130 * ic), 0, 235)
        L.append({"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": a["UV"], "UV2": None, "C": C, "O": O.astype("<f4"), "I": a["I"]})
    return birlestir(L)


def kur(PARCA, _ag, ag):
    """PARCA'ya `p6_odun` parçasını, dizime ateş başına odun + köz + kurum kaydını ekler"""
    for k in ("k0", "k1"):
        _ag["p6_odun", k] = yigin(ag, k)
    PARCA["p6_odun"] = {"ad": "p6_odun", "paket": "p6", "dizin": "", "malzeme": "kit", "kademe": {k: {"dosya": "p6_odun_" + k, "ucgen": len(_ag["p6_odun", k]["I"])} for k in ("k0", "k1")}}
    E = []
    for i, (x, z) in enumerate(ATES):
        E += [{"ad": "p6_odun", "yer": [x, .02, z], "donus_y": 70. * i, "olcek": [1, 1, 1], "ton": .5},
              {"ad": "esya_komur_" + "ab"[i % 2], "yer": [x, .015, z], "donus_y": 40. + 95 * i, "olcek": [1.0, 1.0, 1.0], "ton": .5},
              {"ad": "esya_is_" + "abc"[i % 3], "yer": [x, .006 + .001 * i, z], "donus_y": 130. * i, "olcek": [1.15, 1, 1.15], "ton": .5}]
    return E
