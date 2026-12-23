"""Dik kâğıt (ön yüz +Z, boyu Y) elde tutulunca sarkar: alt yarısı düz kalır (tutulan kenar), üstü geriye yatar, üst köşeler kıvrılır.
Köşe normalleri biçim alanının türevinden. Doku ve üçgenler değişmez; bir kez uygulanır (extras.buk imi).

python tools/model/kagit_buk.py <model.glb> [--yaz] [--us 0.026] [--yan 0.012] [--burk 0.006]
"""
import argparse

import numpy as np

from glb import acc, ekle, oku, yaz

a = argparse.ArgumentParser()
a.add_argument("model")
a.add_argument("--yaz", action="store_true")
a.add_argument("--us", type=float, default=0.026)
a.add_argument("--yan", type=float, default=0.012)
a.add_argument("--burk", type=float, default=0.006)
o = a.parse_args()

j, b = oku(o.model)
if j.get("extras", {}).get("buk"):
    raise SystemExit("zaten bükülmüş")
for me in j["meshes"]:
    for pr in me["primitives"]:
        A = pr["attributes"]
        P = acc(j, b, A["POSITION"]).astype(float)
        N = acc(j, b, A["NORMAL"]).astype(float)
        w, h = np.ptp(P[:, 0]) / 2, P[:, 1].max()

        def dz(x, y):
            s = np.clip((y + 0.1 * h) / (1.1 * h), 0, 1) ** 2
            return -s * (o.us + o.yan * (x / w) ** 2) + s * o.burk * x / w

        e = 1e-4
        gx = (dz(P[:, 0] + e, P[:, 1]) - dz(P[:, 0] - e, P[:, 1])) / (2 * e)
        gy = (dz(P[:, 0], P[:, 1] + e) - dz(P[:, 0], P[:, 1] - e)) / (2 * e)
        Q = P.copy()
        Q[:, 2] += dz(P[:, 0], P[:, 1])
        M = N.copy()                       # z' = z + f(x, y): normal (nx - gx nz, ny - gy nz, nz)
        M[:, 0] -= gx * N[:, 2]
        M[:, 1] -= gy * N[:, 2]
        M /= np.linalg.norm(M, axis=1, keepdims=True) + 1e-12
        print(o.model, "kose", len(P), "kutu", np.round(np.ptp(P, 0), 4), "->", np.round(np.ptp(Q, 0), 4), "oznitelik", list(A))
        A["POSITION"] = ekle(j, b, Q.astype(np.float32), "VEC3", 5126, 34962)
        ac = j["accessors"][A["POSITION"]]
        ac["min"], ac["max"] = [float(x) for x in Q.min(0)], [float(x) for x in Q.max(0)]
        A["NORMAL"] = ekle(j, b, M.astype(np.float32), "VEC3", 5126, 34962)
if o.yaz:
    j.setdefault("extras", {})["buk"] = 1
    yaz(o.model, j, b)
