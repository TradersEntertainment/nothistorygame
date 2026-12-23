"""KUMAŞ 43 DÖKÜM: kumaş düğümleri oyunun pozlarında yerçekimi, kenar/bükülme bağları ve bacak borularıyla çarpışma altında dökülür
(yarı durağan konum tabanlı benzetim; pozlar arası ara adımlı, tünelleme yok). Sonra köşe ağırlıkları bu dökümlere en küçük kareyle
uydurulur (4 kemik, toplam 1, komşuyla yumuşak): deri aynı ağırlıkla bütün pozlarda döküme en yakın durur. kumas43.py kullanır."""
import numpy as np
from numba import njit

NT, NA = 10, 12
G_ADIM = 0.0016
ARA = 8
DURUL = 26
# uyluk, baldır, ayak: (gerçek bacak yüzü yoksa) varsayılan yarıçap (m; boya göre)
VARS = ((0.105, 0.07), (0.068, 0.048), (0.045, 0.04))


def borular(A):
    """iki bacağın üç parçası: eksen, dik çerçeve, yarıçap tablosu (dinlenme uzayı, m)"""
    m = A.m
    kem = []
    P0, D, E1, E2, L, R = [], [], [], [], [], []
    bn = np.nonzero(A.bacak)[0]
    kn = np.nonzero(A.kumas)[0]
    bilek = m.kem_yer["L_Foot"][1] * m.olcek
    for y in ("L_", "R_"):
        nok = [m.kem_yer[y + q] * m.olcek for q in ("Thigh", "Calf", "Foot", "ToeBase")]
        for g in range(3):
            p, q = nok[g], nok[g + 1]
            d = q - p; l = np.linalg.norm(d); d = d / l
            e1 = np.array([1.0, 0, 0]) - d * d[0]
            if np.linalg.norm(e1) < 0.3:
                e1 = np.array([0, 1.0, 0]) - d * d[1]
            e1 /= np.linalg.norm(e1)
            e2 = np.cross(d, e1)
            T = np.zeros((NT, NA))

            def kutu(X):
                v = X - p
                t = v @ d
                r = v - t[:, None] * d
                n = np.linalg.norm(r, axis=1)
                a = np.arctan2(r @ e2, r @ e1) % (2 * np.pi)
                return t / l, n, a
            t, n, a = kutu(A.X[bn])
            zs = (A.X[bn, 2] - (nok[0][2] + (m.kem_yer["R_Thigh"][2] + m.kem_yer["L_Thigh"][2]) * m.olcek - nok[0][2]) * 0.5) * np.sign(nok[0][2] - (m.kem_yer["R_Thigh"][2] + m.kem_yer["L_Thigh"][2]) * 0.5 * m.olcek)
            s = (t > -0.02) & (t < 1.02) & (n < 0.24) & (zs > -0.01)
            if g < 2:
                s &= A.X[bn, 1] > bilek - 0.03
            ti = np.clip((t[s] * NT).astype(int), 0, NT - 1); ai = (a[s] / (2 * np.pi) * NA).astype(int) % NA
            np.maximum.at(T, (ti, ai), n[s])
            var = T > 0
            olc_ = m.olcek / 1.95
            v0 = np.linspace(VARS[g][0], VARS[g][1], NT)[:, None] * olc_ * np.ones((1, NA))
            # kumaş dinlenmede daha yakınsa varsayılan boru onun altında kalır
            tk, nk, ak = kutu(A.X[kn])
            sk = (tk > 0) & (tk < 1) & (nk < 0.25)
            enk = np.full((NT, NA), 9.0)
            np.minimum.at(enk, (np.clip((tk[sk] * NT).astype(int), 0, NT - 1), (ak[sk] / (2 * np.pi) * NA).astype(int) % NA), nk[sk])
            v0 = np.minimum(v0, np.maximum(enk - 0.006, 0.02))
            # boş kutular: dolu komşulardan (satır içi), yoksa varsayılan
            for i in range(NT):
                if var[i].sum() >= 3:
                    k = np.nonzero(var[i])[0]
                    ek = np.concatenate([k - NA, k, k + NA]); T[i] = np.interp(np.arange(NA), ek, np.tile(T[i, k], 3))
                else:
                    T[i] = np.where(var[i], T[i], v0[i])
            kem.append(m.kemik.index(y + ("Thigh", "Calf", "Foot")[g]))
            P0.append(p); D.append(d); E1.append(e1); E2.append(e2); L.append(l); R.append(T)
    return np.array(kem), np.array(P0), np.array(D), np.array(E1), np.array(E2), np.array(L), np.array(R)


@njit(cache=True, fastmath=True)
def _carp(p, Mi, M, P0, D, E1, E2, L, R, d0, pay):
    """p'yi (dünya) altı borunun dışına iter"""
    for b in range(6):
        A = Mi[b]
        x = A[0, 0] * p[0] + A[0, 1] * p[1] + A[0, 2] * p[2] + A[0, 3] - P0[b, 0]
        y = A[1, 0] * p[0] + A[1, 1] * p[1] + A[1, 2] * p[2] + A[1, 3] - P0[b, 1]
        z = A[2, 0] * p[0] + A[2, 1] * p[1] + A[2, 2] * p[2] + A[2, 3] - P0[b, 2]
        t = (x * D[b, 0] + y * D[b, 1] + z * D[b, 2]) / L[b]
        if t < -0.06 or t > 1.06:
            continue
        rx = x - t * L[b] * D[b, 0]; ry = y - t * L[b] * D[b, 1]; rz = z - t * L[b] * D[b, 2]
        n = np.sqrt(rx * rx + ry * ry + rz * rz)
        if n > 0.26 or n < 1e-5:
            continue
        a = np.arctan2(rx * E2[b, 0] + ry * E2[b, 1] + rz * E2[b, 2], rx * E1[b, 0] + ry * E1[b, 1] + rz * E1[b, 2]) / (2 * np.pi) * NA - 0.5
        ti = min(max(t * NT - 0.5, 0.0), NT - 1.001)
        i = int(ti); fi = ti - i
        aj = np.floor(a); fj = a - aj; j = int(aj) % NA; k = (j + 1) % NA
        r = (R[b, i, j] * (1 - fj) + R[b, i, k] * fj) * (1 - fi) + (R[b, i + 1, j] * (1 - fj) + R[b, i + 1, k] * fj) * fi
        r = min(r + pay, d0[b])
        if n < r:
            s = (r - n) / n
            rx *= s; ry *= s; rz *= s
            B = M[b]
            p[0] += B[0, 0] * rx + B[0, 1] * ry + B[0, 2] * rz
            p[1] += B[1, 0] * rx + B[1, 1] * ry + B[1, 2] * rz
            p[2] += B[2, 0] * rx + B[2, 1] * ry + B[2, 2] * rz


@njit(cache=True, fastmath=True)
def benzet(X0, SW, SM, MB, MP, tut, E, L0, kE, B, B0, kB, P0, D, E1, E2, L, R, d0, taban):
    """X0: düğümler (dinlenme, m). SW: (kare, n, 3) şimdiki ağırlıklarla konum (tutulan düğümler). MB: (kare,6,3,4) boru kemikleri
    (dinlenme m -> dünya m). MP: (kare,3,4) leğen. tut: şimdiki konuma bağlılık 0..1. Döner: (kare, n, 3)"""
    nf = SW.shape[0]; n = X0.shape[0]
    O = np.empty((nf, n, 3))
    x = SW[0].copy(); xo = x.copy()
    Mi = np.empty((6, 3, 4))
    M = np.empty((6, 3, 4)); Pv = np.empty((3, 4))
    kn = np.empty(3)
    for f in range(nf):
        g = max(f - 1, 0)
        for s in range(ARA + DURUL):
            u = min((s + 1) / ARA, 1.0)
            for b in range(6):
                for i in range(3):
                    for j in range(4):
                        M[b, i, j] = MB[g, b, i, j] * (1 - u) + MB[f, b, i, j] * u
                # ters (afin)
                a = M[b]
                c00 = a[1, 1] * a[2, 2] - a[1, 2] * a[2, 1]; c01 = a[1, 2] * a[2, 0] - a[1, 0] * a[2, 2]; c02 = a[1, 0] * a[2, 1] - a[1, 1] * a[2, 0]
                det = a[0, 0] * c00 + a[0, 1] * c01 + a[0, 2] * c02
                v = 1.0 / det
                Mi[b, 0, 0] = c00 * v; Mi[b, 0, 1] = (a[0, 2] * a[2, 1] - a[0, 1] * a[2, 2]) * v; Mi[b, 0, 2] = (a[0, 1] * a[1, 2] - a[0, 2] * a[1, 1]) * v
                Mi[b, 1, 0] = c01 * v; Mi[b, 1, 1] = (a[0, 0] * a[2, 2] - a[0, 2] * a[2, 0]) * v; Mi[b, 1, 2] = (a[0, 2] * a[1, 0] - a[0, 0] * a[1, 2]) * v
                Mi[b, 2, 0] = c02 * v; Mi[b, 2, 1] = (a[0, 1] * a[2, 0] - a[0, 0] * a[2, 1]) * v; Mi[b, 2, 2] = (a[0, 0] * a[1, 1] - a[0, 1] * a[1, 0]) * v
                for i in range(3):
                    Mi[b, i, 3] = -(Mi[b, i, 0] * a[0, 3] + Mi[b, i, 1] * a[1, 3] + Mi[b, i, 2] * a[2, 3])
            for i in range(3):
                for j in range(4):
                    Pv[i, j] = MP[g, i, j] * (1 - u) + MP[f, i, j] * u
            # öngörü: sönümlü hız + yerçekimi
            for i in range(n):
                for k in range(3):
                    h = (x[i, k] - xo[i, k]) * 0.55
                    xo[i, k] = x[i, k]
                    x[i, k] += min(max(h, -0.03), 0.03)
                x[i, 1] -= G_ADIM
            for it in range(5):
                for e in range(E.shape[0]):
                    a = E[e, 0]; b = E[e, 1]
                    dx = x[b, 0] - x[a, 0]; dy = x[b, 1] - x[a, 1]; dz = x[b, 2] - x[a, 2]
                    l = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-9
                    q = (l - L0[e]) / l * 0.5 * (kE if l > L0[e] else kE * 0.6)
                    dx *= q; dy *= q; dz *= q
                    x[a, 0] += dx; x[a, 1] += dy; x[a, 2] += dz
                    x[b, 0] -= dx; x[b, 1] -= dy; x[b, 2] -= dz
                for e in range(B.shape[0]):
                    a = B[e, 0]; b = B[e, 1]
                    dx = x[b, 0] - x[a, 0]; dy = x[b, 1] - x[a, 1]; dz = x[b, 2] - x[a, 2]
                    l = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-9
                    q = (l - B0[e]) / l * 0.5 * kB
                    dx *= q; dy *= q; dz *= q
                    x[a, 0] += dx; x[a, 1] += dy; x[a, 2] += dz
                    x[b, 0] -= dx; x[b, 1] -= dy; x[b, 2] -= dz
                for i in range(n):
                    t = tut[i]
                    # leğenle katı dinlenme biçimine zayıf çekim (etek açıklığı, pliler)
                    for k in range(3):
                        h = Pv[k, 0] * X0[i, 0] + Pv[k, 1] * X0[i, 1] + Pv[k, 2] * X0[i, 2] + Pv[k, 3]
                        x[i, k] += (h - x[i, k]) * 0.004
                    if t > 0:
                        for k in range(3):
                            h = SW[g, i, k] * (1 - u) + SW[f, i, k] * u
                            x[i, k] += (h - x[i, k]) * t
                    if t < 0.95:
                        _carp(x[i], Mi, M, P0, D, E1, E2, L, R, d0[i], 0.004)
                    if x[i, 1] < taban[i]:
                        x[i, 1] = taban[i]
        O[f] = x
    return O


@njit(cache=True)
def simpleks(w):
    """satır satır olasılık simpleksine izdüşüm"""
    n, m = w.shape
    for i in range(n):
        u = np.sort(w[i])[::-1]
        c = 0.0; th = 0.0
        for k in range(m):
            c += u[k]
            t = (c - 1) / (k + 1)
            if u[k] - t > 0:
                th = t
        for k in range(m):
            w[i, k] = max(w[i, k] - th, 0.0)
    return w


@njit(cache=True, fastmath=True)
def uydur(H, g, w, ka, kb, kw, mu, tur, ic, sabit):
    """min Σ w'Hw - 2g'w + mu Σ kw |w_a - w_b|²; w simplekste. H: (n,m,m), g: (n,m)"""
    n, m = w.shape
    der = np.zeros(n)
    for e in range(len(ka)):
        der[ka[e]] += kw[e]; der[kb[e]] += kw[e]
    adim = np.zeros(n)
    for i in range(n):
        t = 0.0
        for k in range(m):
            t += H[i, k, k]
        adim[i] = 1.0 / (t + mu * der[i] + 1e-9)
    kom = np.zeros((n, m))
    for z in range(tur):
        kom[:] = 0
        for e in range(len(ka)):
            a = ka[e]; b = kb[e]
            for k in range(m):
                kom[a, k] += kw[e] * w[b, k]; kom[b, k] += kw[e] * w[a, k]
        for y in range(ic):
            r = np.empty((n, m))
            for i in range(n):
                for k in range(m):
                    t = 0.0
                    for j in range(m):
                        t += H[i, k, j] * w[i, j]
                    r[i, k] = w[i, k] - adim[i] * (t - g[i, k] + mu * (der[i] * w[i, k] - kom[i, k]))
            r = simpleks(r)
            for i in range(n):
                if not sabit[i]:
                    w[i] = r[i]
    return w
