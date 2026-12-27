"""Koltuk altındaki gövde yan paneli: kol inince ortaya çıkan, dokuda karanlık pişmiş (kürk/kol gölgesi, iç giysi rengi) üçgenlerin
doku koordinatları aynı kaftanın eteğindeki temiz kumaşa bağlanır. Doku görseli yeniden kodlanmaz, köşe yeri/ağırlık değişmez.

python tools/model/koltuk_onar.py <model.glb> [--yaz]
"""
import colorsys
import io
import sys

import numpy as np
from PIL import Image

from glb import acc, ekle, oku, yaz

Y_ALT, Y_UST = 0.585, 0.765      # panelin model yüksekliği
Z_IC, Z_DIS = 0.040, 0.150       # orta çizgiden uzaklığı
X_ON = -0.050                    # panelin önü (model ileri = +x)
KOL_AZ = 0.35                    # bundan çok kol ağırlığı olan üçgen yendir, dokunulmaz
KAY_Y = (0.30, 0.52)             # kaynak: etek yan paneli


def ortulu(P, T, o, d, en=0.12):
    """o noktasından d yönünde en kadar uzaklıkta yüzey var mı (Möller-Trumbore)."""
    a, e1, e2 = P[T[:, 0]], P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]
    h = np.cross(d, e2)
    det = (e1 * h).sum(1)
    det[np.abs(det) < 1e-14] = 1e-14
    q = o - a
    u = (q * h).sum(1) / det
    r = np.cross(q, e1)
    v = (r @ d) / det
    t = (e2 * r).sum(1) / det
    return bool(((u >= 0) & (v >= 0) & (u + v <= 1) & (t > 1e-4) & (t < en)).any())


def main(yol, yazdir):
    j, b = oku(yol)
    sk = j["skins"][0]
    ad = [j["nodes"][k].get("name", "") for k in sk["joints"]]
    pr = j["meshes"][0]["primitives"][0]
    A = pr["attributes"]
    P = acc(j, b, A["POSITION"]).astype(float)
    T = acc(j, b, pr["indices"]).reshape(-1, 3).astype(int)
    UV = acc(j, b, A["TEXCOORD_0"]).astype(float)
    J = acc(j, b, A["JOINTS_0"]).astype(int)
    W = acc(j, b, A["WEIGHTS_0"]).astype(float)
    m = j["materials"][pr.get("material", 0)]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    bv = j["bufferViews"][j["images"][j["textures"][m]["source"]]["bufferView"]]
    o = bv.get("byteOffset", 0)
    im = np.asarray(Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]]))).convert("RGB")).astype(float)
    H, G = im.shape[:2]

    # üçgen başına ortalama renk (7 örnek)
    br = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4], [2, 2, 1], [2, 1, 2], [1, 2, 2]], float)
    br /= br.sum(1, keepdims=True)
    uv = np.einsum("kc,tcd->tkd", br, UV[T])
    renk = im[np.clip((uv[..., 1] % 1 * H).astype(int), 0, H - 1), np.clip((uv[..., 0] % 1 * G).astype(int), 0, G - 1)].mean(1)
    hsv = np.array([colorsys.rgb_to_hsv(*(c / 255)) for c in renk])
    kumas = ((hsv[:, 0] < 0.13) | (hsv[:, 0] > 0.95)) & (hsv[:, 1] > 0.6) & (hsv[:, 2] > 0.58)

    kol = [i for i, a in enumerate(ad) if "Upperarm" in a or "Forearm" in a]
    wk = (W * np.isin(J, kol)).sum(1)[T].mean(1)
    C = P[T].mean(1)
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    alan = np.linalg.norm(n, axis=1)
    n /= alan[:, None] + 1e-12

    yeni = {}
    for s in (-1.0, 1.0):
        dis = n[:, 0] * 0.6 + n[:, 2] * s * 0.8
        hed = (C[:, 1] > Y_ALT) & (C[:, 1] < Y_UST) & (C[:, 2] * s > Z_IC) & (C[:, 2] * s < Z_DIS) & (C[:, 0] > X_ON) \
            & (wk < KOL_AZ) & (dis > -0.1) & ~kumas
        # kürk en dıştaki katmandır: önden ya da yandan bakınca önünde başka yüzey olmayan koyu üçgen kürktür, korunur
        ht = np.array([t for t in np.nonzero(hed)[0] if hsv[t, 2] > 0.36 and not (0.25 < hsv[t, 0] < 0.55) and hsv[t, 1] > 0.6
                       or ortulu(P, T, C[t] + n[t] * 2e-4, np.array([0.8, 0.0, s * 0.6]))], int)
        # kaynak: aynı yandaki etekte tek uv adasında kalan en geniş temiz bölge
        kt = np.nonzero((C[:, 1] > KAY_Y[0]) & (C[:, 1] < KAY_Y[1]) & (dis > 0.6) & kumas & (hsv[:, 0] < 0.075) & (C[:, 2] * s > 0.05))[0]
        kom = {}
        for t in kt:
            for v in T[t]:
                kom.setdefault(int(v), []).append(int(t))
        gor, ada = set(), []
        for t in kt:
            if int(t) in gor:
                continue
            y, g = [int(t)], []
            while y:
                q = y.pop()
                if q in gor:
                    continue
                gor.add(q)
                g.append(q)
                for v in T[q]:
                    y += kom[int(v)]
            ada.append(g)
        ada.sort(key=lambda g: -alan[g].sum())
        for g in ada[:4]:
            print("   aday", len(g), "alan %.5f" % (alan[g].sum() / 2), "ton %.3f" % hsv[g, 0].mean(), np.round(np.ptp(P[np.unique(T[g])], 0), 3))
        g = np.array(ada[0])
        v = np.unique(T[g])
        # yüzeye yatık eksen: x-z düzleminde panel boyunca (u), yükseklik (y)
        def duz(p):
            return np.c_[p[:, 0] * 0.8 - p[:, 2] * s * 0.6, p[:, 1]]
        q = duz(P[v])
        M, *_ = np.linalg.lstsq(np.c_[q, np.ones(len(q))], UV[v], rcond=None)
        art = np.abs(np.c_[q, np.ones(len(q))] @ M - UV[v]).max()
        hv = np.unique(T[ht])
        hq = duz(P[hv])
        kay = q.mean(0) - (hq.min(0) + hq.max(0)) / 2
        print("yan %+d hedef %d ucgen kutu %s | kaynak %d ucgen kutu %s uv artigi %.4f" % (
            s, len(ht), np.round(hq.max(0) - hq.min(0), 3), len(g), np.round(q.max(0) - q.min(0), 3), art))
        for t in ht:
            for k in range(3):
                p = duz(P[T[t, k]][None]) + kay
                yeni[(int(t), k)] = (np.c_[p, [[1.0]]] @ M)[0]
    if not yazdir:
        return
    # yeni uv için köşe çoğalt
    T2 = T.copy()
    ek, uvn, var = [], [], {}
    for (t, k), u in yeni.items():
        a = (int(T[t, k]), round(float(u[0]), 6), round(float(u[1]), 6))
        if a not in var:
            var[a] = len(P) + len(ek)
            ek.append(a[0])
            uvn.append(u)
        T2[t, k] = var[a]
    for isim, i in list(A.items()):
        d = acc(j, b, i)
        e = d[ek].copy()
        if isim == "TEXCOORD_0":
            e = np.array(uvn, d.dtype)
        a = j["accessors"][i]
        norm = a.get("normalized")
        A[isim] = ekle(j, b, np.concatenate([d, e]), a["type"], a["componentType"], 34962)
        if norm:
            j["accessors"][-1]["normalized"] = True
    pr["indices"] = ekle(j, b, T2.reshape(-1, 1), "SCALAR", 5125, 34963)
    yaz(yol, j, b)
    print("yazildi", yol, "kose", len(P), "->", len(P) + len(ek))


main(sys.argv[1], "--yaz" in sys.argv)
