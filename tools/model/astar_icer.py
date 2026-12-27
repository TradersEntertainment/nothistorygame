"""Geniş yenin iç astarı kol eksenine doğru içeri alınır: dirsek bükülünce ince dış katın önüne geçip koyu yarık gibi görünüyordu.
Yalnız komşu üçgenlerinin çoğu eksene bakan (iç) köşeler oynar; dış kat, ağırlık ve doku değişmez.

python tools/model/astar_icer.py <model.glb> <m_model> [--yaz]
"""
import sys

import numpy as np

from glb import CT, acc, oku, yaz


def main(yol, pay, yazdir):
    j, b = oku(yol)
    sk = j["skins"][0]
    ad = [j["nodes"][k].get("name", "") for k in sk["joints"]]
    ib = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    bas = {n: np.linalg.inv(ib[i])[:3, 3] for i, n in enumerate(ad)}
    pr = j["meshes"][0]["primitives"][0]
    A = pr["attributes"]
    P = acc(j, b, A["POSITION"]).astype(float)
    T = acc(j, b, pr["indices"]).reshape(-1, 3).astype(int)
    J = acc(j, b, A["JOINTS_0"]).astype(int)
    W = acc(j, b, A["WEIGHTS_0"]).astype(float)
    _, key = np.unique(np.round(P * 2e4).astype(int), axis=0, return_inverse=True)
    key = key.ravel()
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    C = P[T].mean(1)
    yeni = P.copy()
    for y in "LR":
        U, F, H = bas[y + "_Upperarm"], bas[y + "_Forearm"], bas[y + "_Hand"]
        kol = [i for i, a in enumerate(ad) if a.startswith(y + "_") and ("Upperarm" in a or "Forearm" in a)]
        wk = (W * np.isin(J, kol)).sum(1)
        e = (H - U) / np.linalg.norm(H - U)
        s = (P - U) @ e / np.linalg.norm(H - U)
        r = P - U - ((P - U) @ e)[:, None] * e
        cr = C - U - ((C - U) @ e)[:, None] * e
        ic = (n * cr).sum(1) / (np.linalg.norm(cr, axis=1) + 1e-9) < -0.35
        sf = np.linalg.norm(F - U) / np.linalg.norm(H - U)
        tb = (wk[T].min(1) > 0.6) & (s[T].mean(1) > sf - 0.3) & (s[T].mean(1) < sf + 0.3)
        # köşenin payı: komşu üçgenlerinin alan ağırlıklı ne kadarı içe bakıyor (yarıdan azsa dış kattır, oynamaz)
        al = np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1)
        top, icp = np.zeros(key.max() + 1), np.zeros(key.max() + 1)
        for k in range(3):
            np.add.at(top, key[T[:, k]], al)
            np.add.at(icp, key[T[:, k]], al * (ic & tb))
        hp = np.clip((icp / np.maximum(top, 1e-12) - 0.5) / 0.2, 0.0, 1.0)[key]
        v = np.nonzero((hp > 0) & (wk > 0.3))[0]
        if len(v) == 0:
            continue
        rr = np.linalg.norm(r[v], axis=1)
        ol = np.minimum(pay, rr * 0.35) * hp[v]
        yeni[v] = P[v] - r[v] / rr[:, None] * ol[:, None]
        print(y, "astar kosesi", len(v), "yaricap %.3f..%.3f" % (rr.min(), rr.max()))
    if yazdir:
        a = j["accessors"][A["POSITION"]]
        bv = j["bufferViews"][a["bufferView"]]
        off, st = bv.get("byteOffset", 0) + a.get("byteOffset", 0), bv.get("byteStride", 12)
        d = yeni.astype(CT[5126])
        for i in range(len(d)):
            b[off + i * st:off + i * st + 12] = d[i].tobytes()
        a["min"], a["max"] = [float(x) for x in d.min(0)], [float(x) for x in d.max(0)]
        yaz(yol, j, b)
        print("yazildi", yol)


main(sys.argv[1], float(sys.argv[2]), "--yaz" in sys.argv)
