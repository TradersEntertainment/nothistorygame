# moloz.py — duvardan düşmüş kesme taş yığını (P6; GOZ_ARA11 madde 1c). P5'in kuru yığını kırık döşeme ve kiremitten: gölgede sivri kâğıt parçası gibi okunuyordu, hazır taşları da yassı küme.
# Burada köşesi yuvarlak, bir iki köşesi düzlemle kopmuş (kopuk yüz taze, moloz katmanında) dolu bloklar; alttakiler yere gömülü, üsttekiler onlara yaslı. Çarpışması yok, en çok 35 cm.
import numpy as np
from ev_ince import bag, gur3
from i3d import birlestir

# x, z, taban yüksekliği (yerden, m), boy (x, y, z), dönüş (°), yatma (x, z ekseninde °), palet
YER = [(5.62, -5.17, -.05, (.38, .24, .26), 12, (4, -7), 0), (6.02, -5.14, -.06, (.30, .22, .24), 64, (-9, 5), 51), (5.24, -5.14, -.04, (.27, .20, .22), -28, (6, 9), 52), (5.80, -4.93, -.05, (.24, .17, .19), 38, (11, -4), 50),
       (5.43, -4.93, -.04, (.20, .15, .17), 100, (-7, 12), 0), (5.80, -5.17, .13, (.31, .19, .22), -21, (14, 16), 52), (5.44, -5.17, .11, (.21, .15, .16), 47, (-18, 9), 51), (6.36, -5.06, -.04, (.22, .16, .18), 15, (5, 14), 0),
       (5.12, -4.87, -.03, (.13, .10, .11), 70, (12, 3), 52), (6.16, -4.86, -.03, (.12, .09, .10), 20, (3, -16), 0), (6.62, -5.20, -.03, (.14, .11, .12), 55, (-6, 6), 50), (5.98, -4.76, -.02, (.09, .07, .08), 5, (9, 9), 51),
       (5.38, -4.70, -.03, (.12, .09, .10), 33, (7, -11), 50), (5.68, -4.68, -.02, (.10, .07, .08), 81, (-5, 8), 52), (6.36, -4.79, -.02, (.10, .08, .07), 140, (10, 4), 51), (6.86, -5.02, -.03, (.15, .10, .12), 10, (-8, 6), 0)]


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


def ag_(sor, n):
    L = []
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


def kur(PARCA, _ag, sor):
    """→ (dizim kaydı, orta) listesi (serpinti.yerlestir ile aynı biçim)"""
    for k, n in (("k0", 5), ("k1", 2)):
        _ag["p6_moloz", k] = ag_(sor, n)
    PARCA["p6_moloz"] = {"ad": "p6_moloz", "paket": "p6", "dizin": "", "malzeme": "kit", "kademe": {k: {"dosya": "p6_moloz_" + k, "ucgen": len(_ag["p6_moloz", k]["I"])} for k in ("k0", "k1")}}
    print("  moloz", len(YER), "blok", len(_ag["p6_moloz", "k0"]["I"]), "üçgen"); P = _ag["p6_moloz", "k0"]["P"]
    return [({"ad": "p6_moloz", "yer": [0, 0, 0], "donus_y": 0, "olcek": [1, 1, 1], "ton": .5}, (P.min(0) + P.max(0)) / 2)]
