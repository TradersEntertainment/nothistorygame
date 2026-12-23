# moloz.py — duvardan düşmüş kesme taş yığını (P6; GOZ_ARA11 madde 1c). P5'in kuru yığını kırık döşeme ve kiremitten: gölgede sivri kâğıt parçası gibi okunuyordu, hazır taşları da yassı küme.
# Burada köşesi yuvarlak, bir iki köşesi düzlemle kopmuş (kopuk yüz taze, moloz katmanında) dolu bloklar; alttakiler yere gömülü, üsttekiler onlara yaslı. Çarpışması yok, en çok 35 cm.
import numpy as np
from ev_ince import bag, gur3, parca
from i3d import birlestir

# x, z, taban yüksekliği (yerden, m), boy (x, y, z), dönüş (°), yatma (x, z ekseninde °), palet
YER = [(5.62, -5.17, -.05, (.38, .24, .26), 12, (4, -7), 0), (6.02, -5.14, -.06, (.30, .22, .24), 64, (-9, 5), 51), (5.24, -5.14, -.04, (.27, .20, .22), -28, (6, 9), 52), (5.80, -4.93, -.05, (.24, .17, .19), 38, (11, -4), 50),
       (5.43, -4.93, -.04, (.20, .15, .17), 100, (-7, 12), 0), (5.80, -5.17, .13, (.31, .19, .22), -21, (14, 16), 52), (5.44, -5.17, .11, (.21, .15, .16), 47, (-18, 9), 51), (6.36, -5.06, -.04, (.22, .16, .18), 15, (5, 14), 0),
       (5.12, -4.87, -.03, (.13, .10, .11), 70, (12, 3), 52), (6.16, -4.86, -.03, (.12, .09, .10), 20, (3, -16), 0), (6.62, -5.20, -.03, (.14, .11, .12), 55, (-6, 6), 50), (5.98, -4.76, -.02, (.09, .07, .08), 5, (9, 9), 51),
       (5.38, -4.70, -.03, (.12, .09, .10), 33, (7, -11), 50), (5.68, -4.68, -.02, (.10, .07, .08), 81, (-5, 8), 52), (6.36, -4.79, -.02, (.10, .08, .07), 140, (10, 4), 51), (6.86, -5.02, -.03, (.15, .10, .12), 10, (-8, 6), 0),
       (4.62, -4.92, -.05, (.25, .17, .19), 30, (6, -5), 52), (4.50, -4.60, -.03, (.14, .10, .12), 10, (5, 8), 0), (4.88, -4.66, -.04, (.19, .13, .15), 70, (-7, 4), 51), (4.98, -5.13, -.04, (.21, .15, .17), 100, (4, 9), 50),      # hazır döküntü taşları toprakta "yarı saydam" okunuyordu (tur V)
       (6.62, -4.60, -.05, (.24, .16, .18), 12, (5, -6), 0), (7.28, -4.52, -.04, (.17, .12, .14), 130, (-6, 7), 52), (7.02, -5.16, -.05, (.26, .16, .20), 60, (4, 6), 51), (7.60, -4.95, -.03, (.12, .09, .10), 25, (8, -5), 50)]
BANK = [(4.42, 9.6, -4.250, -1)]                                                       # duvar dibi toprak birikintisi: x0, x1, duvarın z'si, dışarı yön


def blok(tohum, boy, n=5):
    """yuvarlak köşeli, kırık blok: (köşe, normal, uv, kırık mı, üçgen); ortası sıfırda"""
    r = np.random.default_rng(tohum); H = np.array(boy) / 2; e = min(boy); yu = e * .16; P, U, F = [], [], []
    t = np.sin(np.linspace(-1, 1, n + 1) * np.pi / 2)                                    # köşeye yakın sık
    for ek in range(3):
        for y in (-1, 1):
            a, b = np.meshgrid(t, t, indexing="ij"); q = np.zeros((a.size, 3)); q[:, ek] = y; q[:, (ek + 1) % 3] = a.ravel(); q[:, (ek + 2) % 3] = b.ravel()
            i = np.arange(a.size).reshape(a.shape); f = np.concatenate([np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 3)])
            F.append((f if y > 0 else f[:, ::-1]) + sum(len(p) for p in P)); p = q * H; P.append(p); U.append(np.stack([p[:, (ek + 1) % 3], p[:, (ek + 2) % 3]], 1) / 2 + r.random(2))
    P, U, F = np.concatenate(P), np.concatenate(U), np.concatenate(F); ic = np.clip(P, -(H - yu), H - yu); d = P - ic; P = ic + yu * d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
    P *= 1 + .07 * r.standard_normal(3) * np.roll(np.clip(P / H, -1, 1), 1, 1) * .5          # yüzleri birbirine tam koşut değil
    kir = np.zeros(len(P), bool)
    for _ in range(r.integers(2, 4)):                                                   # kopan köşe: düzlemin ötesi düzleme iner, yüzü pürüzlü
        s = np.sign(r.standard_normal(3)); m = s * r.uniform(.35, 1, 3) / H; m /= np.linalg.norm(m); u = (P @ m); k = u.max() * r.uniform(.66, .84); o = u > k
        P[o] -= ((u[o] - k)[:, None] * m) * .94; kir |= o
    P += e * (.030 * gur3(P + tohum, 1.1 / e * .5, 41) + (.022 * kir[:, None]) * gur3(P + tohum, 2.6 / e * .5, 42))
    w = bag(P); N = np.zeros((w.max() + 1, 3)); f = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    for j in range(3):
        np.add.at(N, w[F[:, j]], f)
    N = N[w]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12); return P, N, U, kir, F


def bank(sor, adim):
    """duvarla yerin dümdüz çizgide kesiştiği yere yaslanmış toprak: 4–13 cm yüksek, 9–30 cm geniş, kıyısı girintili"""
    L = []
    for x0, x1, z0, yon in BANK:
        X = np.arange(x0, x1, adim); q = np.c_[X, 0 * X, 0 * X]; h = .085 + .045 * np.clip(gur3(q, .9, 61)[:, 0], -1, 1) + .018 * gur3(q, 3.1, 62)[:, 1]; w = .19 + .10 * np.clip(gur3(q, .7, 63)[:, 0], -1, 1) + .03 * gur3(q, 3.7, 64)[:, 1]
        uc = np.clip(np.minimum(X - x0, x1 - X) / .5, 0, 1); h, w = h * uc + .004, w * (.3 + .7 * uc); S = []
        for t, y_ in ((-.02, 1.0), (.03, .94), (.42, .46), (.74, .17), (1.0, -.10)):
            zz = z0 + yon * (t * w if t > .1 else t + 0 * w); yy = [sor(x, z) for x, z in zip(X, zz)]; yy = np.array([s_[0] if s_ else np.nan for s_ in yy]); yy = np.interp(X, X[~np.isnan(yy)], yy[~np.isnan(yy)]); S.append(np.c_[X, yy + h * y_, zz])
        S = np.array(S); m, n = S.shape[:2]; P = S.reshape(-1, 3); ix = np.arange(m * n).reshape(m, n); F = np.concatenate([np.stack([ix[:-1, :-1], ix[1:, :-1], ix[1:, 1:]], -1).reshape(-1, 3), np.stack([ix[:-1, :-1], ix[1:, 1:], ix[:-1, 1:]], -1).reshape(-1, 3)])
        g = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); t = g[:, 1] > 0; F[t] = F[t][:, ::-1]; g = np.where(t[:, None], g, -g); N = np.zeros_like(P); [np.add.at(N, F[:, j], g) for j in range(3)]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
        ust = np.repeat([.80, .88, 1, 1, 1], n)
        L.append({"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": (np.c_[P[:, 0], P[:, 2] - 1.2 * yon * P[:, 1]] / 2).astype("<f4"), "UV2": None, "C": np.c_[238 * ust, 16 + 0 * ust, 122 + 0 * ust, 118 + 10 * ust].astype(np.uint8), "O": np.full(len(P), 18 | (10 << 12), "<f4"), "I": F.astype("<i4")})
    return L


def ag_(sor, n):
    L = bank(sor, .11 if n > 3 else .5)
    for no, (x, z, y0, boy, don, (a, b), pal) in enumerate(YER):
        s = sor(x, z)
        if s is None:
            print("UYARI moloz: altında yer yok", x, z); continue
        P, N, U, kir, F = blok(200 + no, boy, n if max(boy) > .15 else max(n - 2, 2)); a, b, c = np.radians([a, b, don]); ca, sa, cb, sb, cc, sc = np.cos(a), np.sin(a), np.cos(b), np.sin(b), np.cos(c), np.sin(c)
        R = np.array([[cc, 0, sc], [0, 1, 0], [-sc, 0, cc]]) @ np.array([[1, 0, 0], [0, ca, -sa], [0, sa, ca]]) @ np.array([[cb, -sb, 0], [sb, cb, 0], [0, 0, 1]]); P, N = P @ R.T, N @ R.T; P[:, 1] -= P[:, 1].min()
        yk = P[:, 1] + y0; P += [x, s[0] + y0, z]; g = np.clip(yk / .10, 0, 1); ac = (.35 + .65 * g) * (1 if y0 > 0 else .96)
        C = np.stack([225 * (.5 + .5 * N[:, 1]) ** .8 * ac + 12, 120 * (.5 - .5 * N[:, 1]) * ac, 95 - 60 * g + 0 * yk, 118 + 34 * np.sin(no * 2.4) + 0 * yk], 1)
        kt = kir[F].all(1); I = F.copy(); J = F[kt].ravel(); m0 = len(P); I[kt] = m0 + np.arange(len(J)).reshape(-1, 3); C2 = C[J].copy(); C2[:, 2] *= .4; C2[:, 3] += 26      # kopuk yüz: ayrı köşe, taze ve açık
        kat = 2 if no % 3 == 1 else 0; O = np.concatenate([np.full(m0, kat | (pal << 5)), np.full(len(J), 3 | (52 << 5))]).astype("<f4")
        L.append({"P": np.concatenate([P, P[J]]).astype("<f4"), "N": np.concatenate([N, N[J]]).astype("<f4"), "UV": np.concatenate([U, U[J]]).astype("<f4"), "UV2": None, "C": np.clip(np.concatenate([C, C2]), 0, 255).astype(np.uint8), "O": O, "I": I[:, ::-1].astype("<i4")})      # kitin sarımı: ön yüz saat yönünde
    return birlestir(L)


YIGIN = ("enkaz_kucuk14_a", "enkaz_kucuk14_b", "enkaz_on45_a", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c")


def yenile(a, ad, k):
    """P5'in yığınındaki iri taşlar (en az bir boyu 18 cm) aynı yerde, aynı duruşta bu dosyanın bloğu olur: keskin kesilmiş, altı oyuk gövdeler iki göze de "içi boş kutu" okundu (tur U).
    Toz, tuğla, ahşap ve ufak kırık P5'in kalır"""
    P = a["P"].astype(float); I = np.asarray(a["I"]).reshape(-1, 3); c = parca(a, bag(a["P"])); O = a["O"].astype(int); kt = O & 31; n = c.max() + 1; tas = np.isin(kt, (0, 1, 2, 3, 7, 8, 9)); hep = np.zeros(n, bool); hep[c[np.isin(kt, (0, 1, 2, 3, 8, 9))]] = True; hep[c[~tas]] = False      # yalnız harç (7): yığının toz eteği, dokunulmaz
    lo, hi = np.full((n, 3), 9e9), np.full((n, 3), -9e9); np.minimum.at(lo, c, P); np.maximum.at(hi, c, P); iri = np.where(hep & ((hi - lo).max(1) > .18) & ((hi - lo).min(1) > .055))[0]; L = []
    for q in iri:
        m = c == q; w = P[m]; r = np.random.default_rng(int(q) + len(P)); en = None                # yatık oturur: taban alanı en küçük olan dönüş, yanında en çok 6° yatma
        for t in np.radians(np.arange(0, 90, 6)):
            e = w[:, [0, 2]] @ np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]]); g = np.ptp(e, axis=0)
            if en is None or g.prod() < en[0]:
                en = (g.prod(), t, g, (e.min(0) + e.max(0)) / 2)
        _, t, g, o2 = en; ct, st = np.cos(t), np.sin(t); y = w[:, 1]; boy = np.array([g[0], min(np.ptp(y), .82 * g.min() + .02), g[1]]) * .90; ax, az = np.radians(r.uniform(-6, 6, 2))
        R = np.array([[ct, 0, st], [0, 1, 0], [-st, 0, ct]]).T @ np.array([[1, 0, 0], [0, np.cos(ax), -np.sin(ax)], [0, np.sin(ax), np.cos(ax)]]) @ np.array([[np.cos(az), -np.sin(az), 0], [np.sin(az), np.cos(az), 0], [0, 0, 1]])
        ox, oz = np.array([[ct, -st], [st, ct]]) @ o2; o = np.array([ox, 0, oz])
        p, N, U, kir, F = blok(500 + int(q) * 7 + len(P) % 97, np.maximum(boy, .05), (4 if boy.max() > .30 else 3) if k == "k0" else 1); p, N = p @ R.T + o, N @ R.T; p[:, 1] += y.min() - p[:, 1].min() - .16 * boy[1]
        bek = abs((p.min(0) + p.max(0)) / 2 - (w.min(0) + w.max(0)) / 2)[[0, 2]].max(); assert bek < .05, (ad, q, bek)
        C0 = np.median(a["C"][m], 0); al = np.clip((p[:, 1] - w[:, 1].min()) / .08, 0, 1); pal = (0, 51, 52, 50, 52)[int(q) % 5]
        C = np.stack([np.clip(C0[0] * 1.25, 90, 235) * (.45 + .55 * N[:, 1]).clip(.12) ** .8 * (.45 + .55 * al), 120 * (.5 - .5 * N[:, 1]) * (.4 + .6 * al), np.clip(C0[2], 40, 110) + 50 * (1 - al), np.full(len(p), np.clip(C0[3] * .4 + 74, 84, 150))], 1)
        kf = kir[F].all(1); J = F[kf].ravel(); m0 = len(p); G = F.copy(); G[kf] = m0 + np.arange(len(J)).reshape(-1, 3); C2 = C[J].copy(); C2[:, 2] *= .6; C2[:, 3] += 9      # kırık yüz taşın kendi katmanı ve rengi, biraz açık: ayrı katman sarı yama gibi okunuyordu
        L.append({"P": np.concatenate([p, p[J]]).astype("<f4"), "N": np.concatenate([N, N[J]]).astype("<f4"), "UV": np.concatenate([U, U[J]]).astype("<f4"), "UV2": None, "C": np.clip(np.concatenate([C, C2]), 0, 255).astype(np.uint8),
                  "O": np.concatenate([np.full(m0, (2 if q % 3 else 0) | (pal << 5)), np.full(len(J), (2 if q % 3 else 0) | (pal << 5))]).astype("<f4"), "I": G[:, ::-1].astype("<i4")})
    kal = ~np.isin(c[I[:, 0]], iri); t, y = np.unique(I[kal], return_inverse=True); b = {x: (a[x][t] if a.get(x) is not None else None) for x in ("P", "N", "UV", "UV2", "C", "O")}; b["I"] = y.reshape(-1, 3).astype("<i4")
    if b["UV2"] is not None:
        for x in L:
            x["UV2"] = np.zeros((len(x["P"]), 2), "<f4")
    r = birlestir([b] + L); print("  yığın", ad, k, len(iri), "taş yenilendi,", len(I), "→", len(r["I"]), "üçgen"); return r


def kur(PARCA, _ag, sor):
    """→ (dizim kaydı, orta) listesi (serpinti.yerlestir ile aynı biçim)"""
    for k, n in (("k0", 5), ("k1", 2)):
        _ag["p6_moloz", k] = ag_(sor, n)
    PARCA["p6_moloz"] = {"ad": "p6_moloz", "paket": "p6", "dizin": "", "malzeme": "kit", "kademe": {k: {"dosya": "p6_moloz_" + k, "ucgen": len(_ag["p6_moloz", k]["I"])} for k in ("k0", "k1")}}
    print("  moloz", len(YER), "blok", len(_ag["p6_moloz", "k0"]["I"]), "üçgen"); P = _ag["p6_moloz", "k0"]["P"]
    return [({"ad": "p6_moloz", "yer": [0, 0, 0], "donus_y": 0, "olcek": [1, 1, 1], "ton": .5}, (P.min(0) + P.max(0)) / 2)]
