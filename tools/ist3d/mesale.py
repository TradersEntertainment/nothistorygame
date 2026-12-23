# mesale.py — kapı ayaklarındaki iki duvar meşalesi (P6). Gece karelerinde kapı düz mavi kalıyordu, sıcak bir odak yoktu (ara 8 kör turu).
# Demir arkalık ve halka, isli sap, yanık bez sargı. Alevi ist3d_ates.gd koyar (MESALE); gündüz sönük durur.
import numpy as np
from i3d import birlestir

YER = [(2.80, 2.42, -3.995), (-2.86, 2.42, -3.995), (-4.492, 1.80, -24.45)]            # arkalığın dibi, duvar yüzü; üçüncüsü sağ öndeki evin duvarı (1_ana gece: karenin sağ üçte biri kapkaraydı)
DON = (0., 0., -90.)                                                                   # üçüncüsü ayrı düğüm (mesale_ev): akşam çıkarılır, gündüz yok (sönük hâli "havada sopa" okunuyordu, ara 12b)
EGIM = np.radians(33)                                                                  # sap duvardan bu kadar açılır
Y = np.array([0, np.cos(EGIM), -np.sin(EGIM)])
UC = .60                                                                              # sap boyu; alev Y·UC'da


def _hal(P, kapali, r_uv, kat, pal, kir):
    """halka halka süpürme: P (n halka, m köşe, 3); normaller alan ağırlıklı. kapali: iki uç kapanır"""
    n, m = P.shape[:2]
    V = np.concatenate([P, P[:, :1]], 1); q = V.reshape(-1, 3); k = lambda i, j: i * (m + 1) + j
    F = [t for i in range(n - 1) for j in range(m) for t in ((k(i, j), k(i + 1, j), k(i, j + 1)), (k(i, j + 1), k(i + 1, j), k(i + 1, j + 1)))]
    boy = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P.mean(1), axis=0), axis=1))]
    U = np.stack([np.tile(np.linspace(0, 1, m + 1) * r_uv, n), np.repeat(boy, m + 1)], -1)
    if kapali:
        for i, yon in ((0, 1), (n - 1, -1)):
            b = len(q); q = np.concatenate([q, P[i], P[i].mean(0)[None]]); U = np.concatenate([U, P[i][:, [0, 1]], P[i].mean(0)[None, [0, 1]]])
            F += [(b + j, b + (j + 1) % m, b + m)[::yon] for j in range(m)]
    F = np.array(F); y = np.cross(q[F[:, 1]] - q[F[:, 0]], q[F[:, 2]] - q[F[:, 0]])
    N = np.zeros_like(q)
    for i in range(3):
        np.add.at(N, F[:, i], y)
    w = np.arange(n) * (m + 1); t = N[w] + N[w + m]; N[w] = t; N[w + m] = t                # dikiş
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    if np.einsum("ij,ij->", N[:n * (m + 1)], q[:n * (m + 1)] - np.repeat(P.mean(1), m + 1, 0)) < 0:
        N = -N
    else:
        F = F[:, ::-1]                                                                 # motor: saat yönü ön yüz
    C = np.tile(np.array([112, 112, kir, 128], np.uint8), (len(q), 1))
    return {"P": q.astype("<f4"), "N": N.astype("<f4"), "UV": U.astype("<f4"), "UV2": None, "C": C, "O": np.full(len(q), kat | (pal << 5), "<f4"), "I": F.astype(np.uint32)}


def _cubuk(yol, ry, m, *k, **s):
    """yol (n,3) boyunca, yarıçapı ry (n) ya da (n,2) olan süpürme"""
    yol = np.asarray(yol, float); ry = np.asarray(ry, float); ry = ry if ry.ndim == 2 else np.repeat(np.broadcast_to(ry, len(yol))[:, None], 2, 1)
    t = np.gradient(yol, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    a = np.linspace(0, 2 * np.pi, m, endpoint=False) + np.pi / m; L = []
    for i in range(len(yol)):
        e = np.array([1., 0, 0]) if abs(t[i][0]) < .9 else np.array([0, 1., 0])
        u = np.cross(t[i], np.cross(e, t[i])); u /= np.linalg.norm(u); v = np.cross(t[i], u)
        L.append(yol[i] + np.outer(np.cos(a) * ry[i, 0], u) + np.outer(np.sin(a) * ry[i, 1], v))
    return _hal(np.array(L), True, *k, **s)


def ag(kademe, no):
    z = np.random.default_rng(40 + no); m = 10 if kademe == "k0" else 6; n = 9 if kademe == "k0" else 4
    s = np.linspace(-.17, UC - .10, n); D0 = np.array([0, .17, -.125])                   # sap halkanın içinden geçer; alt ucu duvara değmez
    ek = np.c_[z.normal(0, .0022, n), np.zeros(n), z.normal(0, .0022, n)]
    L = [_cubuk(D0 + s[:, None] * Y + ek, .0185 + .009 * (s + .17) / .67 + z.normal(0, .0009, n), m, .16, 14, 18, 150)]
    b = np.linspace(0, 1, 9 if kademe == "k0" else 4)                                    # bez sargı: boğum boğum, tepesi kömür
    r = .030 + .026 * np.sin(np.pi * np.clip(b * .86 + .12, 0, 1)) ** .7 + (.0045 * np.sin(b * 26) if kademe == "k0" else 0)
    L.append(_cubuk(D0 + (UC - .17 + b * .19)[:, None] * Y, r, m, .3, 16, 0, 200))
    a = np.linspace(0, 2 * np.pi, 13 if kademe == "k0" else 7); hm = D0 + Y * .06                       # halka
    u = np.array([1., 0, 0]); v = np.cross(Y, u)
    L.append(_cubuk(hm + .036 * (np.outer(np.cos(a), u) + np.outer(np.sin(a), v)), .0075, 6 if kademe == "k0" else 4, .05, 21, 0, 120))
    L.append(_cubuk([[0, hm[1] - .012, .01], [0, hm[1] - .014, -.03], [0, hm[1] - .010, hm[2] + .034]], [[.009, .012]] * 3, 6, .06, 21, 0, 120))      # kol
    L.append(_cubuk([[0, .10, -.004], [0, .115, -.011], [0, .30, -.011], [0, .315, -.004]], [[.016, .006], [.026, .012], [.026, .012], [.016, .006]], 8, .1, 21, 0, 130))      # arkalık
    for y_ in (.14, .275):
        L.append(_cubuk([[0, y_, -.016], [0, y_, -.026], [0, y_, -.030]], [.010, .009, .004], 6, .04, 21, 0, 90))      # çivi başı
    return birlestir(L)


def kur(PARCA, _ag):
    for k in ("k0", "k1"):
        for i in range(len(YER)):
            _ag["p6_mesale_%d" % i, k] = ag(k, i)
    E = []
    for i, y in enumerate(YER):
        a = "p6_mesale_%d" % i
        PARCA[a] = {"ad": a, "paket": "p6", "dizin": "", "malzeme": "kit", "kademe": {k: {"dosya": a + "_" + k, "ucgen": len(_ag[a, k]["I"])} for k in ("k0", "k1")}}
        E.append({"ad": a, "yer": list(y), "donus_y": DON[i], "olcek": [1, 1, 1], "ton": .5})
    return E


def is_(a):
    """alevin üstünde duvarın isi: C.b'ye eklenir (P: dünya)"""
    P = a["P"]; t = np.zeros(len(P))
    for x, y, z in YER[:2]:
        u = np.clip((P[:, 1] - (y + .75)) / 1.5, 0, 1); en = .10 + .22 * u                  # dipte dar, yukarı açılır
        t = np.maximum(t, np.exp(-((P[:, 0] - x) / en) ** 2) * (P[:, 1] > y + .55) * np.clip((P[:, 1] - y - .55) / .3, 0, 1) * (1 - u) ** .8 * (P[:, 2] < -3.6) * (P[:, 2] > -4.6))
    a["C"][:, 2] = np.clip(a["C"][:, 2] + 150 * t, 0, 255).astype(np.uint8)
