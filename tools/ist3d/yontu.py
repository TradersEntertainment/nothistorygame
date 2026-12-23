# yontu.py — göze yakın taşta gerçek kabartı (P6; ara 10 kör turu: "yakın taş yüzü düz ve yumuşak, köşe pahları çokgen, hedefteki dolgun yontu yok"). Yalnız k0, yalnız çizim.
#  1 taşın ağı 5–12 cm'lik üçgenlere bölünür (göz hizası sık, yukarı seyrek); 2 köşesi ve pahı yumuşatılır (arka kenarı, yani harca giren çizgi yerinde kalır);
#  3 yüzü keski yüzeyleriyle (12–25 cm, ±6 mm) ve kenar kopuğuyla oynar; 4 yeni eğimin gök ve yer payı köşe rengine işlenir: gölgede kalan taş da yontulmuş okunur.
import numpy as np
from ev_ince import bag, gur3, bol

uc = lambda g: 2 / np.pi * np.arcsin(np.clip(np.sin(g), -1, 1))                       # üçgen dalga: düz yüzey + sırt


def _komsu(I, n):
    E = np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]]); s = np.sort(E, 1)
    k, say = np.unique(s[:, 0].astype(np.int64) * n + s[:, 1], return_counts=True); u, v = k // n, k % n
    uc_ = np.zeros(n, bool); uc_[u[say == 1]] = True; uc_[v[say == 1]] = True
    return u, v, uc_


def _normal(P, I):
    f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); N = np.zeros_like(P)
    for j in range(3):
        np.add.at(N, I[:, j], f)
    return N


def uygula(a, c, sec, uz, guc=1.0, yum=3, ton=1.0, gc=None, kay_=.015):
    """c: köşe başına parça no (−1 yok) · sec: parça başına bool · uz: parça başına en uzun kenar (m). Dönen: ağ, yeni c"""
    I = a["I"]; ci = c[I]; t = (ci[:, 0] >= 0) & (ci[:, 0] == ci[:, 1]) & (ci[:, 1] == ci[:, 2]); t[t] = sec[ci[t, 0]]
    if not t.any():
        return a, c
    kul, yeni = np.unique(I[t], return_inverse=True); n0 = len(a["P"])
    alan = [k for k, v in a.items() if isinstance(v, np.ndarray) and k != "I" and len(v) == n0]
    b = {k: a[k][kul] for k in alan}; b["I"] = yeni.reshape(-1, 3).astype(np.int64); b["_c"] = c[kul].astype(np.float64)
    P0 = b["P"].astype(float); b["P"] = P0; ck = c[kul]; gc = np.ones(len(sec)) if gc is None else gc
    f = np.cross(P0[b["I"][:, 1]] - P0[b["I"][:, 0]], P0[b["I"][:, 2]] - P0[b["I"][:, 0]]); yon = np.zeros((len(sec), 3)); np.add.at(yon, ck[b["I"][:, 0]], b["N"][b["I"][:, 0]] * np.linalg.norm(f, axis=1)[:, None] ** 2)
    yon /= np.maximum(np.linalg.norm(yon, axis=1, keepdims=True), 1e-9)                   # parçanın baktığı yön (en büyük yüzü)
    def uzun(q, E, w):
        L = np.linalg.norm(q["P"][E[:, 0]] - q["P"][E[:, 1]], axis=1)
        gom = (q["N"][E[:, 0]] * q["N"][E[:, 1]]).sum(1) > .99                           # yan yüz (derzin içi): üç kat seyrek
        gom &= np.abs((q["N"][E[:, 0]] * yon[np.rint(q["_c"][E[:, 0]]).astype(int)]).sum(1)) < .5
        return L > uz[np.rint(q["_c"][E[:, 0]]).astype(int)] * np.where(gom, 3, 1)
    b = bol(b, uzun, 0.0)
    # kaynaklı ağ: parça no + yer (değen iki taş birbirine yapışmaz)
    cc = np.rint(b["_c"]).astype(int); _, w = np.unique(np.c_[np.round(b["P"] * 4000).astype(np.int64), cc], axis=0, return_inverse=True); w = w.reshape(-1)
    n = w.max() + 1; ilk = np.zeros(n, int); ilk[w[::-1]] = np.arange(len(w))[::-1]
    J = w[b["I"]]; J = J[(J[:, 0] != J[:, 1]) & (J[:, 1] != J[:, 2]) & (J[:, 0] != J[:, 2])]
    Q0 = b["P"][ilk]; cq = cc[ilk]; Q = Q0.copy(); u, v, sab = _komsu(J, n)
    No = np.zeros((n, 3)); np.add.at(No, w, b["N"].astype(float)); No /= np.maximum(np.linalg.norm(No, axis=1, keepdims=True), 1e-9)
    F0 = _normal(Q, J); isr = np.sign((F0 * No).sum()) or 1.
    for _ in range(yum):
        T = np.zeros_like(Q); s = np.zeros(n); np.add.at(T, u, Q[v]); np.add.at(T, v, Q[u]); np.add.at(s, u, 1); np.add.at(s, v, 1)
        Y = T / np.maximum(s, 1)[:, None]; Q = np.where(sab[:, None], Q, Q + .5 * (Y - Q))
    # yumuşama sınırlı: yüzde en çok 3 mm, kenarda 10 mm içeri; düzlem içinde 15 mm. Fazlası küçük taşı çakıla çeviriyor, arkadaki harcı köşeden çıkarıyordu
    De = Q - Q0; dn = (De * No).sum(1); Dt = De - dn[:, None] * No; bt = np.linalg.norm(Dt, axis=1); kn = np.clip(np.linalg.norm(De, axis=1) / .012, 0, 1)
    egr = np.abs(No).max(1) < .95; Q = Q0 + np.clip(dn, np.where(egr, -.010 * kay_ / .015, -.003), .003)[:, None] * No + Dt * np.minimum(1, kay_ / np.maximum(bt, 1e-9))[:, None]
    N = isr * _normal(Q, J); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    kay = (cq * 7.13)[:, None] * np.array([1., .37, .71])                                # her taşın deseni ayrı
    g1, g2 = gur3(Q + kay, 1.9, 91), gur3(Q + kay, 5.5, 92)
    d = guc * (.0052 * uc(g1[:, 0] * 2.1) + .0026 * uc(g1[:, 1] * 3.3) + .0011 * g2[:, 0] + .0065)
    d -= guc * kn * .009 * np.clip(g2[:, 1] - .35, 0, 1.2)
    d *= gc[cq]; d[sab] = 0
    Q = Q + d[:, None] * N
    Ny = isr * _normal(Q, J); u1 = np.linalg.norm(Ny, axis=1); bos = u1 < 1e-12; Ny /= np.maximum(u1, 1e-12)[:, None]; Ny[bos] = No[bos]
    eski = b["N"].astype(float); eski /= np.maximum(np.linalg.norm(eski, axis=1, keepdims=True), 1e-9)
    # doku yüzle birlikte kayar: köşe yer değiştirince UV de kendi eğimiyle gider (yoksa kenarda çizgi çizgi uzuyordu)
    I3 = b["I"]; Pe, Uv = b["P"], b["UV"].astype(float); e1, e2 = Pe[I3[:, 1]] - Pe[I3[:, 0]], Pe[I3[:, 2]] - Pe[I3[:, 0]]; nf = np.cross(e1, e2); a2 = (nf * nf).sum(1); iy = a2 > 1e-16
    I3, e1, e2, nf, a2 = I3[iy], e1[iy], e2[iy], nf[iy], a2[iy]; g_1, g_2 = np.cross(e2, nf) / a2[:, None], np.cross(nf, e1) / a2[:, None]; du1, du2 = Uv[I3[:, 1]] - Uv[I3[:, 0]], Uv[I3[:, 2]] - Uv[I3[:, 0]]
    Jt = du1[:, :, None] * g_1[:, None] + du2[:, :, None] * g_2[:, None]; al = np.sqrt(a2); Jv = np.zeros((len(Pe), 2, 3)); sv = np.zeros(len(Pe))
    for j in range(3):
        np.add.at(Jv, I3[:, j], Jt * al[:, None, None]); np.add.at(sv, I3[:, j], al)
    b["UV"] = Uv + np.einsum("ijk,ik->ij", Jv / np.maximum(sv, 1e-12)[:, None, None], Q[w] - Pe)
    b["P"], b["N"] = Q[w], Ny[w]
    # gölgede de okunan yontu: eğim göğe dönünce açılır, yere dönünce koyulur; yatay eğimin payı küçüktür (boyama dili)
    C = b["C"].astype(float); yn, ye = b["N"], eski; yat = lambda m: m[:, 0] * .6 + m[:, 2] * .8
    f = ton * (1.9 * (yn[:, 1] - ye[:, 1]) + .85 * np.abs(yat(yn) - yat(ye)) * np.sign(yat(yn) - yat(ye)))
    C[:, 0] *= np.clip(1 + f, .55, 1.55); C[:, 1] *= np.clip(1 + .45 * f, .7, 1.3)
    C[:, 3] += ton * (1500 * (d[w] - .0065 * guc) + 16 * kn[w] * (g2[w, 2] > -.2))        # sırt açık, çukur koyu, aşınmış kenar açık
    # P2'nin taşında yüz ile pah ayrı köşe taşır, gök payı arada birden atlar (119 → 213): kenar basamaklı çizgi okunuyordu. Aynı yerdeki köşeler ortak renk alır, pah boyunca yayılır
    s = np.bincount(w, minlength=n).astype(float); K = np.stack([np.bincount(w, C[:, j], n) / s for j in range(4)], 1); y_ = np.zeros(n); np.add.at(y_, u, 1); np.add.at(y_, v, 1)
    T = np.zeros_like(K); np.add.at(T, u, K[v]); np.add.at(T, v, K[u]); K = .6 * K + .4 * T / np.maximum(y_, 1)[:, None]; C = np.where(sab[w][:, None], C, K[w])
    b["C"] = np.clip(np.rint(C), 0, 255).astype(np.uint8)
    # geri ekle
    kalan = I[~t]; kk, ky = np.unique(kalan, return_inverse=True); o = {}
    for k in alan:
        o[k] = np.concatenate([a[k][kk], b[k].astype(a[k].dtype)])
    o["I"] = np.concatenate([ky.reshape(-1, 3), b["I"] + len(kk)]).astype(I.dtype)
    print("  yontu: %d parça, üçgen %d → %d" % (len(np.unique(cq)), t.sum(), len(b["I"])))
    return {**a, **o}, np.concatenate([c[kk], np.rint(b["_c"]).astype(c.dtype)])


def tas(a, c, ad):
    """taş numarası c olan ağ → hangi taş, ne sıklıkta"""
    P = a["P"].astype(float); m = c >= 0; n = c.max() + 1; say = np.maximum(np.bincount(c[m], minlength=n), 1)
    M = np.stack([np.bincount(c[m], P[m, j], n) / say for j in range(3)], 1)
    en = np.full((n, 3), 9e9); ek = -en; np.minimum.at(en, c[m], P[m]); np.maximum.at(ek, c[m], P[m]); b = np.sort(ek - en, 1)
    iri = (b[:, 1] > .09) & (b[:, 2] > .14) & (np.bincount(c[m], minlength=n) >= 5)
    y, x, z = M[:, 1], np.abs(M[:, 0]), M[:, 2]; kn_ = .015
    if ad.startswith("kule_alt"):                                                      # kule yüzünün cadde ve ara geçit tarafı; öte yanına oyuncu gitmez
        s = iri & (y < 3.4) & (z < -2.0) & (x < 7.2); uz = np.where(x < 6.2, np.interp(y, [2.1, 2.8, 3.4], [.062, .13, .22]), .15); kn_ = .026      # P2'nin yeni taşı az köşeli: kenarı daha çok yuvarlanır
    elif ad.startswith("kapi_agiz"):
        s = iri & (y < 7.4) & (z < -.8); uz = np.interp(y, [2.0, 3.0, 5], [.10, .22, .34])
    elif ad.startswith("ev31"):                                                        # kapı sövesi, köşe taşı, sıva kırığının içi; üstte yalnız denizlik
        den = (y > 3.2) & (y < 5) & (b[:, 0] < .17) & (b[:, 2] > .6) & (np.abs(ek[:, 1] - en[:, 1]) < .2); s = iri & (x < 4.80) & ((x < 4.72) & (y < 3.2) | den); uz = np.interp(y, [2.0, 2.8, 4.2], [.10, .17, .17])
        gc = np.where(den, 1.9, 1.)      # üst denizlik: kenarı kopuk, elle kırılmış
        # P4'te yer yer iki söve taşı aynı yeri paylaşıyor (biri 1 cm geride): kabartıyla iç içe geçip iki renk yama oluyordu. Geridekinin yüzü 3 cm içeri alınır
        P = a["P"].copy(); on = np.minimum(np.abs(en[:, 0]), np.abs(ek[:, 0])); J = np.where(s)[0]
        for i_, i in enumerate(J):
            for j in J[i_ + 1:]:
                if en[i, 0] * en[j, 0] < 0:
                    continue
                o = np.minimum(ek[i, 1:], ek[j, 1:]) - np.maximum(en[i, 1:], en[j, 1:])
                if o.min() > .03 and o[0] * o[1] > .12 * min(np.prod((ek - en)[i, 1:]), np.prod((ek - en)[j, 1:])):
                    g = i if on[i] > on[j] else j; q = c == g; P[q, 0] += (np.sign(P[q, 0]) * .03).astype(P.dtype)
        a = {**a, "P": P}
        return uygula(a, c, s, np.maximum(uz, b[:, 2] / 16), gc=gc)
    else:
        return a, c
    return uygula(a, c, s, np.maximum(uz, b[:, 2] / 16), kay_=kn_)


def kiris(a, c):
    """evin cadde yüzündeki kirişler (katman 15): balta yüzü, aşınmış kenar. Dönen c taş numarasıdır (kirişinki atılır)"""
    k = a["O"].astype(int) & 31; w = bag(a["P"]); from_ = (k == 15) & (np.abs(a["P"][:, 0]) < 5.2)
    if not from_.any():
        return a, c
    from tas_dil import tasci
    d = tasci(a, from_); d = np.where(from_, d, -1); n = d.max() + 1; m = d >= 0; P = a["P"].astype(float)
    en = np.full((n, 3), 9e9); ek = -en; np.minimum.at(en, d[m], P[m]); np.maximum.at(ek, d[m], P[m]); b = np.sort(ek - en, 1)
    a2, _ = uygula({**a, "_t": c.astype(np.float64)}, d, (b[:, 0] > .07) & (b[:, 2] > .5) & (en[:, 1] < 5.5), np.full(n, .23), .8, 2, .8)
    c2 = np.rint(a2.pop("_t")).astype(c.dtype); return a2, c2
