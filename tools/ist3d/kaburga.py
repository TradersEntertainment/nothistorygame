# kaburga.py — kapı ağzında ön kemerle tonozun birleştiği yer (P6; ara 12a kör turu, 8_tonoz: "dikiş testere dişi gibi bitiyor", "kanatla söve arasında açıklık, ince taş levha").
#  Kanadın dayandığı diş 7 cm'lik tırtıklı bir levhaydı. Yerine ön kemerin yontulmuş taşlarından yapılmış, iç kenarı tek yay üstünde duran 14 cm'lik bir halka geçer; altı iki basamaklı
#  üzengiye, üzengi tam boy söve taşlarına, kanadın mili ahşap dikmeye oturur. 27 cm'lik ve iç kenarı oynak hâli "basamaklı, öne fırlıyor, altı desteksiz" okundu (ara 12b). Çarpışma değişmez.
import numpy as np
from ev_ince import bag, parca
from i3d import birlestir

CY0, CY1 = 2.2, 2.135                                                                  # ön kemerin ve dayanma dişinin merkez kotu
R0, R1 = 2.295, 2.79                                                                   # kaburganın iç ve dış yarıçapı
Z0, Z1 = -3.605, -3.466                                                                # ön ve arka yüz


def _kutu(x0, x1, y0, y1, z0, z1, kat, pal, C, pah=.012):
    P, N, U, I = [], [], [], []; m = np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]); h = np.array([x1 - x0, y1 - y0, z1 - z0]) / 2
    for e in range(3):
        for s in (-1, 1):
            a, b = (e + 1) % 3, (e + 2) % 3; q = np.tile(m, (4, 1)); q[:, e] += s * h[e]
            for i, (u, v) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
                q[i, a] += u * (h[a] - pah); q[i, b] += v * (h[b] - pah)
            n = np.zeros(3); n[e] = s; c = np.cross(q[1] - q[0], q[2] - q[0]); q = q if c @ n < 0 else q[::-1]; k = 4 * len(P)
            P.append(q); N.append(np.tile(n, (4, 1))); U.append(np.stack([q[:, 0] + q[:, 2], q[:, 1]], 1)); I += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    P, N, U = map(np.concatenate, (P, N, U)); n = len(P)
    return {"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": U.astype("<f4"), "UV2": None, "C": np.tile(np.array(C, np.uint8), (n, 1)), "O": np.full(n, kat | (pal << 5), "<f4"), "I": np.array(I, "<i4")}


def _prizma(K, z0, z1, kat, pal, C):
    """(x, y) dışbükey kesitinden z boyunca taş: üzengi. K saat yönü ya da tersi olabilir, normal merkezden dışarı"""
    K = np.array(K, float); m = K.mean(0); P, N, U, I = [], [], [], []; n = len(K)

    def yuz(q, nn):
        k = sum(len(x) for x in P); c = np.cross(q[1] - q[0], q[2] - q[0]); q = q if c @ nn < 0 else q[::-1]; e = np.abs(nn).argmax(); P.append(q); N.append(np.tile(nn, (len(q), 1)))
        U.append(np.stack([q[:, 2] if e == 0 else q[:, 0], q[:, 2] if e == 1 else q[:, 1]], 1)); I.extend((k, k + i, k + i + 1) for i in range(1, len(q) - 1))
    for i in range(n):
        a, b = K[i], K[(i + 1) % n]; t = b - a; nn = np.array([t[1], -t[0], 0.]) / np.linalg.norm(t); nn *= np.sign(nn[:2] @ (a - m)); yuz(np.array([[*a, z0], [*b, z0], [*b, z1], [*a, z1]]), nn)
    for z, s_ in ((z0, -1.), (z1, 1.)):
        yuz(np.c_[K, np.full(n, z)], np.array([0, 0, s_]))
    P, N, U = map(np.concatenate, (P, N, U)); k = len(P)
    return {"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": U.astype("<f4"), "UV2": None, "C": np.tile(np.array(C, np.uint8), (k, 1)), "O": np.full(k, kat | (pal << 5), "<f4"), "I": np.array(I, "<i4")}


def _harc(n=48):
    """kaburganın harcı: önde halka, altta kemer yüzü; taştan 2 cm geride"""
    t = np.radians(np.linspace(4, 176, n)); r0, r1, z0, z1 = R0 + .02, R1 - .01, Z0 + .018, Z1 - .012; X, Y = np.cos(t), np.sin(t); P, N, U, I, C = [], [], [], [], []
    for a, b, no, c in (((r0, z0), (r1, z0), None, (44, 60)), ((r0, z0), (r0, z1), -1, (20, 120)), ((r0, z1), (r1, z1), None, (34, 60))):
        k = len(P) * 2 * n; q = np.empty((2 * n, 3)); q[::2] = np.c_[X * a[0], CY1 + Y * a[0], np.full(n, a[1])]; q[1::2] = np.c_[X * b[0], CY1 + Y * b[0], np.full(n, b[1])]
        nn = np.repeat(np.c_[-X, -Y, 0 * X], 2, 0) if no else np.tile([0, 0, -1. if a[1] == z0 else 1.], (2 * n, 1))
        P.append(q); N.append(nn); U.append(np.c_[np.repeat(t * 2.5, 2), np.tile([0, .4], n)]); C.append(np.tile([c[0], c[1], 90, 128], (2 * n, 1)))
        for i in range(n - 1):
            for f in ((0, 1, 2), (1, 3, 2)):
                f = [2 * i + j for j in f]; g = np.cross(q[f[1]] - q[f[0]], q[f[2]] - q[f[0]]); I.append([k + j for j in (f if g @ nn[f[0]] < 0 else f[::-1])])
    P, N, U, C = map(np.concatenate, (P, N, U, C))
    return {"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": U.astype("<f4"), "UV2": None, "C": C.astype(np.uint8), "O": np.full(len(P), 7 | (53 << 5), "<f4"), "I": np.array(I, "<i4")}


def ekle(a, ad):
    P = a["P"].astype(float); I = np.asarray(a["I"]).reshape(-1, 3); k = a["O"].astype(int) & 31; c = parca(a, bag(a["P"])); n = c.max() + 1
    lo, hi = np.full((n, 3), 9e9), np.full((n, 3), -9e9); np.minimum.at(lo, c, P); np.maximum.at(hi, c, P); tas = np.zeros(n, bool); tas[c[k < 4]] = True
    r = np.hypot(P[:, 0], P[:, 1] - CY0); rm = np.zeros(n); np.maximum.at(rm, c, r); t = np.degrees(np.arctan2(P[:, 1] - CY0, P[:, 0])); tm = np.bincount(c, t, n) / np.maximum(np.bincount(c, minlength=n), 1)
    on = tas & (lo[:, 2] < -3.9) & (hi[:, 2] < -3.3) & (rm < 3.3) & (lo[:, 1] > 2.6) & (np.abs(tm - 90) < 74)      # ön kemerin taşları
    eski = tas & (lo[:, 2] > -3.57) & (hi[:, 2] < -3.46) & (hi[:, 1] - lo[:, 1] < .75) & (lo[:, 1] > 2.32) & (rm < 2.78)      # tırtıklı diş
    v = on[c]; f = v[I[:, 0]]; j = np.unique(I[f]); yeni = np.full(len(P), -1); yeni[j] = np.arange(len(j)); q, N = P[j], a["N"][j].astype(float); ti = np.arctan2(q[:, 1] - CY0, q[:, 0]); ri = np.hypot(q[:, 0], q[:, 1] - CY0)
    t0, t1 = ti.min(), ti.max(); u = np.radians(5.5) + (ti - t0) / (t1 - t0) * np.radians(169); rr = R0 + (ri - 2.5) * (R1 - R0) / .65; rr = np.where(rr < R0 + .03, R0, rr); zz = Z0 + (q[:, 2] + 4.0) * (Z1 - Z0) / .46
    dt = u - ti; M = N.copy(); M[:, 0] = N[:, 0] * np.cos(dt) - N[:, 1] * np.sin(dt); M[:, 1] = N[:, 0] * np.sin(dt) + N[:, 1] * np.cos(dt); C = a["C"][j].copy(); ic = (M[:, 2] < -.5)
    C[:, 0] = np.minimum(C[:, 0], np.where(ic, 62, 34)); C[:, 1] = np.clip(C[:, 1], np.where(ic, 70, 90), 130); C[:, 2] = np.clip(C[:, 2], 40, 90); C[:, 3] = np.clip(C[:, 3].astype(int) * 7 % 97 + 80, 0, 255)      # kemerin içinde: gök payı az, yerden sekme
    kab = {**{x: (a[x][j] if a.get(x) is not None else None) for x in ("UV", "UV2", "O")}, "P": np.c_[np.cos(u) * rr, CY1 + np.sin(u) * rr, zz].astype("<f4"), "N": M.astype("<f4"), "C": C, "I": yeni[I[f]].astype("<i4")}
    if a.get("UV") is not None:
        kab["UV"] = (kab["UV"] * np.array([.86, .7]) + np.array([.37, .21])).astype("<f4")
    uz = tas & (lo[:, 2] > -3.6) & (hi[:, 2] < -3.44) & (np.abs(lo[:, 0] + hi[:, 0]) > 4.8) & (hi[:, 1] < 2.37); eski |= uz      # sövenin arka levhaları ve üzengisi: yırtık kenarlı ince parçalardı, yerlerine altta tam taşlar girer
    kal = ~eski[c[I[:, 0]]]; tt, y = np.unique(I[kal], return_inverse=True); ana = {x: (a[x][tt] if a.get(x) is not None else None) for x in ("N", "UV", "UV2", "C", "O")}; ana.update(P=P[tt].astype("<f4"), I=y.reshape(-1, 3).astype("<i4"))
    mil = [_kutu(*sorted((s * 2.605, s * 2.905)), .115, 3.42, -3.462, -3.27, 14, 19, (26, 34, 70, 118)) for s in (-1, 1)]
    sove = [_kutu(*sorted((s * 2.503, s * 2.70)), y0, y1, -3.60, Z1, kt, pl, (34, 60, 40, tn), .010) for s in (-1, 1) for y0, y1, kt, pl, tn in ((.118, .772, 2, 48, 118), (.788, 1.512, 0, 52, 140), (1.528, 2.196, 2, 51, 124))]
    sove += [_prizma([(s * 2.30, 2.352), (s * 2.30, 2.268), (s * 2.335, 2.238), (s * 2.506, 2.085), (s * 2.80, 2.085), (s * 2.80, 2.352)], Z0 - .01, Z1 - .010, 2, 48, (44, 78, 40, 132)) for s in (-1, 1)]      # pahlı üzengi: iki ince basamak "kıymık" (tur U), düz blok da altında 20 cm boşluk bırakıp "havada biten levha" (tur V) okundu
    L = [ana, kab, _harc()] + mil + sove
    if a.get("UV2") is not None:
        for q_ in L[2:]:
            q_["UV2"] = np.zeros((len(q_["P"]), 2), "<f4")
    print("  kaburga %s: %d kemer taşı, %d eski diş parçası kalktı (%d söve levhası)" % (ad, on.sum(), eski.sum(), uz.sum()))
    return birlestir(L)
