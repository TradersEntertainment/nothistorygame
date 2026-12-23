# degme.py — sokaktaki kişilerin, eşeğin ve sepetin ayak altı gölgesi (P6; ara 12a: "ayağının altında gölge yok, yere oturmuyor"). Gölgedeki kişinin güneş gölgesi düşmez, değme koyuluğu kalmalı.
#  Yerler scripts/world/ist/ist3d_halk.gd ve ates_yeri.py ile aynı. Taş döşemenin yüzüne köşe köşe oturur; P5'in değme gölgesiyle aynı malzeme (katman 4 × palet 34, örtme COLOR.a).
import numpy as np

#        x, z, yarı en, yarı boy, dönüş°, örtme 0…1
YER = [(-2.35, -13.35, .44, .40, 0, .78), (-1.35, -9.70, .34, .30, 0, .80), (3.80, -18.78, .52, .60, 0, .74), (3.05, -18.45, .44, .42, 0, .78), (-3.72, -5.20, .32, .28, 0, .80),
       (-1.20, 8.30, .34, .30, 0, .80), (-1.96, 8.95, .30, .27, 0, .72), (-2.06, 9.65, .30, .27, 0, .72), (-1.32, -22.05, .36, .30, 78, .86)]
HALKA = ((.0, 1.), (.38, .96), (.62, .60), (.82, .22), (1., 0.))


def kur(sor, z0, z1, n=18):
    L = []
    for x, z, a, b, don, ort in YER:
        if not z0 <= z < z1:
            continue
        P, C, I = [], [], []; t = np.linspace(0, 2 * np.pi, n, endpoint=False); d = np.radians(don); y0 = sor(x, z); y0 = y0[0] if y0 else 0.
        for h, g in HALKA:
            for u in (t if h else t[:1]):
                q = np.array([np.cos(u) * a, np.sin(u) * b]) * h * (1 + .10 * np.sin(3 * u + x)); px, pz = x + q[0] * np.cos(d) - q[1] * np.sin(d), z + q[0] * np.sin(d) + q[1] * np.cos(d)
                y = sor(px, pz); y = y[0] if y and abs(y[0] - y0) < .09 else y0; P.append([px, y + .007, pz]); C.append([102, 31, 8, 255 * ort * g])
        for i in range(n):
            j = (i + 1) % n; I.append((0, 1 + i, 1 + j))
            for h in range(len(HALKA) - 2):
                k, m = 1 + h * n, 1 + (h + 1) * n; I += [(k + i, m + i, m + j), (k + i, m + j, k + j)]
        P, I = np.array(P), np.array(I); e = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]])[:, 1] > 0; I[e] = I[e][:, ::-1]                      # ön yüz saat yönü, yukarı bakar
        L.append({"P": P.astype("<f4"), "N": np.tile(np.float32([0, 1, 0]), (len(P), 1)), "UV": (P[:, [0, 2]] * .5).astype("<f4"), "UV2": None, "C": np.array(C).astype(np.uint8), "O": np.full(len(P), 4 | (34 << 5), "<f4"), "I": I.astype("<i4")})
    return L
