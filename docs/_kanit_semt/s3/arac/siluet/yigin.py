# Üçgen yığını ve parçalar: ev, ağaç, duvar. Köşe rengi (doğrusal) + tür + örtme (0..1) + metrik uv
import math, numpy as np
DUZ, DUVAR, DAM, AGAC, ZEMIN, SU, KANDIL, UFUK = range(8)
def lin(h):
    x = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); return np.where(x <= .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4)
class Yigin:
    def __init__(s): s.V, s.N, s.C, s.T, s.O, s.U, s.G = [], [], [], [], [], [], []; s.grup = 0
    def ekle(s, v, n, c, t, o, u):
        """v (m,3,3) n (m,3,3) c (m,3,3) t (m,) o (m,3) u (m,3,2)"""
        m = len(v); s.V.append(np.asarray(v, np.float32)); s.N.append(np.asarray(n, np.float32)); s.C.append(np.broadcast_to(np.asarray(c, np.float32), (m, 3, 3)))
        s.T.append(np.broadcast_to(np.asarray(t, np.uint8), (m,))); s.O.append(np.broadcast_to(np.asarray(o, np.float32), (m, 3))); s.U.append(np.broadcast_to(np.asarray(u, np.float32), (m, 3, 2)))
        s.G.append(np.full(m, s.grup, np.int32))
    def bitir(s):
        for k in 'VNCTOUG': setattr(s, k, np.concatenate(getattr(s, k)))
        f = (np.cross(s.V[:, 1] - s.V[:, 0], s.V[:, 2] - s.V[:, 0]) * s.N.sum(1)).sum(1) < 0           # sıra normale uyar
        for k in 'VNCOU': q = getattr(s, k); q[f] = q[f][:, ::-1]
        return s
    def sec(s, m):
        for k in 'VNCTOUG': setattr(s, k, getattr(s, k)[m])
        return s
def yelpaze(P):
    """çokgen listesi → üçgenler. P: [(noktalar, renk, tür, örtme(liste|sayı), uv)], yerel; normal köşe sırasından (dıştan saat yönü tersi)"""
    V, N, C, T, O, U = [], [], [], [], [], []
    for pts, c, t, o, uv in P:
        p = np.asarray(pts, float); n = np.cross(p[1] - p[0], p[2] - p[0]); n /= np.linalg.norm(n) + 1e-12
        o = np.broadcast_to(np.asarray(o, float), (len(p),)); uv = np.asarray(uv, float)
        for i in range(1, len(p) - 1):
            k = (0, i, i + 1); V.append(p[list(k)]); N.append([n] * 3); C.append([c] * 3); T.append(t); O.append(o[list(k)]); U.append(uv[list(k)])
    return [np.array(q) for q in (V, N, C, T, O, U)]
def koy(y, P, x, yy, z, yaw, s=1.0):
    V, N, C, T, O, U = yelpaze(P) if isinstance(P, list) else P
    c, q = math.cos(yaw), math.sin(yaw); R = np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]])
    y.ekle(V @ R.T * s + (x, yy, z), N @ R.T, C, T, O, U * s)

KIREMIT = [lin(h) for h in ('b8694a', 'a85a40', 'c47d5a', '9c5642', 'b57455', 'a9694f', 'c08a66', '94503c')]
SIVA = [lin(h) for h in ('d9c7a4', 'cdb994', 'e2d3b4', 'c4ae8a', 'd6bfa0', 'c9b7a0', 'dccdb0')]
TAS = [lin(h) for h in ('a39780', '998c74', 'aa9c80', '968d7c')]          # P16 deniz suruyla (ozel_marmara_suru) aynı taş tonu
SAZ = [lin(h) for h in ('a08a5a', '8f7a50', 'ac9666')]
AHSAP = [lin(h) for h in ('8a6c4c', '7a6148')]

def ev(tip, w, h, d, r, taban=1.6):
    """yerel: cephe +z, x en; dam sokağa paralel mahya. r: rastgele üreteç"""
    kr = KIREMIT[r.integers(len(KIREMIT))] * r.uniform(.82, 1.12); du = (SIVA if r.random() < .55 else TAS)[r.integers(4)] * r.uniform(.85, 1.08)
    if tip == 'kulube': kr = SAZ[r.integers(3)] if r.random() < .6 else kr; du = (AHSAP if r.random() < .4 else TAS)[r.integers(2)]
    h = h * r.uniform(.94, 1.08); a, b = w / 2, d / 2; P = []
    def duvar(x0, z0, x1, z1, ust=h, c=du):
        L = math.hypot(x1 - x0, z1 - z0)
        P.append(([(x0, -taban, z0), (x1, -taban, z1), (x1, ust, z1), (x0, ust, z0)], c, DUVAR, (.62, .62, .9, .9), [(0, ust + taban), (L, ust + taban), (L, 0), (0, 0)]))
    if tip == 'harap':
        for q in ((-a, b, a, b), (a, -b, -a, -b), (a, b, a, -b), (-a, -b, -a, b)): duvar(*q, ust=h * r.uniform(.45, .9), c=du * .82)
        return P
    for q in ((-a, b, a, b), (a, -b, -a, -b), (a, b, a, -b), (-a, -b, -a, b)): duvar(*q)
    if tip == 'teras':                                     # düz dam: alçak korkuluklu, toprak-sıva
        P.append(([(-a, h - .02, b), (a, h - .02, b), (a, h - .02, -b), (-a, h - .02, -b)], du * .8, DUZ, .9, [(0, 0)] * 4)); return P
    if tip == 'kule':
        P.append(([(-a, h - .5, b), (a, h - .5, b), (a, h - .5, -b), (-a, h - .5, -b)], du * .7, DUZ, .8, [(0, 0)] * 4)); return P
    ov = .45; m = math.tan(math.radians(r.uniform(21, 29) if tip != 'kulube' else 34)); y0 = h - ov * m; A, Bz = a + .18, b + ov
    if tip in ('konak', 'han', 'ambar', 'kulube') or r.random() < .16:        # kırma dam
        e = min(A, Bz) * .92; A = a + ov
        if A >= Bz: M0, M1, t = (-(A - e), 0), (A - e, 0), Bz * m
        else: M0, M1, t = (0, Bz - e), (0, -(Bz - e)), A * m
        yt = y0 + t; f = lambda p: (p[0], yt, p[1]); k = lambda X, Z: (X, y0, Z); L = 2 * A; D = 2 * Bz
        if A >= Bz:
            P.append(([k(-A, Bz), k(A, Bz), f(M1), f(M0)], kr, DAM, (.95, .95, 1, 1), [(0, Bz), (L, Bz), (L - e, 0), (e, 0)]))
            P.append(([k(A, -Bz), k(-A, -Bz), f(M0), f(M1)], kr, DAM, (.95, .95, 1, 1), [(0, Bz), (L, Bz), (L - e, 0), (e, 0)]))
            P.append(([k(A, Bz), k(A, -Bz), f(M1)], kr, DAM, 1, [(0, e), (D, e), (Bz, 0)])); P.append(([k(-A, -Bz), k(-A, Bz), f(M0)], kr, DAM, 1, [(0, e), (D, e), (Bz, 0)]))
        else:
            P.append(([k(A, Bz), k(A, -Bz), f(M1), f(M0)], kr, DAM, (.95, .95, 1, 1), [(0, A), (D, A), (D - e, 0), (e, 0)]))
            P.append(([k(-A, -Bz), k(-A, Bz), f(M0), f(M1)], kr, DAM, (.95, .95, 1, 1), [(0, A), (D, A), (D - e, 0), (e, 0)]))
            P.append(([k(-A, Bz), k(A, Bz), f(M0)], kr, DAM, 1, [(0, e), (L, e), (A, 0)])); P.append(([k(A, -Bz), k(-A, -Bz), f(M1)], kr, DAM, 1, [(0, e), (L, e), (A, 0)]))
        return P
    kay = r.uniform(-.12, .12) * d; yt = y0 + Bz * m; s0, s1 = math.hypot(Bz - kay, Bz * m), math.hypot(Bz + kay, Bz * m)      # mahya biraz kaçık
    P.append(([(-A, y0, Bz), (A, y0, Bz), (A, yt, kay), (-A, yt, kay)], kr, DAM, (.93, .93, 1, 1), [(0, s0), (2 * A, s0), (2 * A, 0), (0, 0)]))
    P.append(([(A, y0, -Bz), (-A, y0, -Bz), (-A, yt, kay), (A, yt, kay)], kr * .97, DAM, (.93, .93, 1, 1), [(0, s1), (2 * A, s1), (2 * A, 0), (0, 0)]))
    yk = yt - .1
    P.append(([(a, h, b), (a, h, -b), (a, yk, kay)], du, DUVAR, .85, [(0, .0), (d, .0), (b, 40)])); P.append(([(-a, h, -b), (-a, h, b), (-a, yk, kay)], du, DUVAR, .85, [(0, .0), (d, .0), (b, 40)]))
    return P

# ---------------------------------------------------------------- ağaç
_f = (1 + 5 ** .5) / 2
_iv = np.array([(-1, _f, 0), (1, _f, 0), (-1, -_f, 0), (1, -_f, 0), (0, -1, _f), (0, 1, _f), (0, -1, -_f), (0, 1, -_f), (_f, 0, -1), (_f, 0, 1), (-_f, 0, -1), (-_f, 0, 1)]) / math.sqrt(1 + _f * _f)
_it = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
YAPRAK = {'cinar': ('7f9456', '8c9d5e', '74894f'), 'mese': ('6f8450', '7b8c56'), 'zeytin': ('8f9c7c', '87957a', '9aa588'), 'meyve': ('8fa35c', 'a3b06c', 'c9bfae', 'd8c4c2'), 'dut': ('86a052', '7c9850'), 'servi': ('4a6340', '536a46', '445a3c')}
def yelpaze_agac(y, tur, x, yy, z, boy, r, bakan):
    """uzak ağaç: bakana dönük altı üçgenlik kubbe (servide dört)"""
    c = lin(YAPRAK[tur][r.integers(len(YAPRAK[tur]))]) * r.uniform(.85, 1.12); b = np.array([bakan[0] - x, 0, bakan[1] - z]); b /= np.linalg.norm(b); s = np.array([b[2], 0, -b[0]])
    if tur == 'servi': en = boy * .13; K = [(-.6, .02), (.6, .02), (1, .35), (.0, 1.0), (-1, .35)]; o = (.45, .45, .8, 1, .8)
    else: en = boy * r.uniform(.36, .46); K = [(-.55, .26), (.5, .26), (1, .52), (.62, .86), (-.1, 1.0), (-.72, .84), (-1, .5)]; o = (.5, .5, .75, 1, 1, 1, .75)
    yy = yy - (0 if tur == 'servi' else boy * .25); m = np.array([x, yy + boy * (.4 if tur == 'servi' else .6), z]) + b * en * .55; Q = np.array([np.array([x, yy + boy * q, z]) + s * en * a * r.uniform(.88, 1.12) for a, q in K]); n = len(K)
    V, N, O = [], [], []
    for i in range(n):
        j = (i + 1) % n; T = np.array([m, Q[i], Q[j]]); V.append(T); O.append((.95, o[i], o[j])); q = T - (m - b * en * .7); q[..., 1] *= .8; N.append(q / np.linalg.norm(q, axis=1, keepdims=True))
    V, N, O = map(np.array, (V, N, O)); t = (np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]) @ b) < 0; V[t], N[t], O[t] = V[t][:, ::-1], N[t][:, ::-1], O[t][:, ::-1]
    y.ekle(V, N, c, AGAC, O, np.stack([V[..., 0] + V[..., 2], V[..., 1]], -1))
def agac(y, tur, x, yy, z, boy, r, govde=True, lob=1):
    c = lin(YAPRAK[tur][r.integers(len(YAPRAK[tur]))]) * r.uniform(.85, 1.12)
    if tur == 'servi':
        n = 6; en = boy * r.uniform(.10, .135); ph = r.uniform(0, 6.28); H = [(.04, .55), (.32, 1.0), (.68, .74)]; ust = (x, yy + boy, z)
        R = [[(x + math.cos(ph + 6.2832 * i / n) * en * q, yy + boy * hh, z + math.sin(ph + 6.2832 * i / n) * en * q) for i in range(n)] for hh, q in H]
        V, O = [], []
        for k in range(2):
            for i in range(n):
                j = (i + 1) % n; a, b, cc, d = R[k][i], R[k][j], R[k + 1][j], R[k + 1][i]; o = (.45, .75, .95)
                V += [(a, cc, b), (a, d, cc)]; O += [(o[k], o[k + 1], o[k]), (o[k], o[k + 1], o[k + 1])]
        for i in range(n): V.append((R[2][i], ust, R[2][(i + 1) % n])); O.append((.95, 1, .95))
        V = np.array(V); m = np.array([x, 0, z]); N = V - m; N[..., 1] = en * .35; N /= np.linalg.norm(N, axis=2, keepdims=True)
        U = np.stack([V[..., 0] + V[..., 2], V[..., 1]], -1); y.ekle(V, N, c, AGAC, O, U); return
    R0 = boy * .36
    if govde:
        g = lin('6b5a48'); q = boy * .035; b = boy * .42
        P = [([(math.cos(a) * q, -.5, math.sin(a) * q), (math.cos(a - 2.094) * q, -.5, math.sin(a - 2.094) * q), (math.cos(a - 2.094) * q * .8, b, math.sin(a - 2.094) * q * .8), (math.cos(a) * q * .8, b, math.sin(a) * q * .8)], g, DUZ, (.6, .6, .5, .5), [(0, 0)] * 4) for a in (0.3, 2.394, 4.488)]
        koy(y, P, x, yy, z, r.uniform(0, 6))
    for l in range(lob):
        a = r.uniform(0, 6.28); k = 0 if lob == 1 else R0 * .62; R = R0 * (1 if lob == 1 else r.uniform(.62, .85)); m = np.array([x + math.cos(a + l * 2.2) * k, yy + boy * (.63 if lob == 1 else r.uniform(.52, .74)), z + math.sin(a + l * 2.2) * k])
        th = r.uniform(0, 6.28); Q = np.array([[math.cos(th), 0, math.sin(th)], [0, 1, 0], [-math.sin(th), 0, math.cos(th)]])
        p = _iv @ Q.T * (R * 1.12 * r.uniform(.8, 1.2, (12, 1))) * (1, .82, 1)
        V = (p + m)[_it]; N = (p / (np.linalg.norm(p, axis=1, keepdims=True)))[_it]; O = np.clip(.72 + .32 * N[..., 1], .35, 1)
        e1, e2 = V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]; ters = (np.cross(e1, e2) * N.sum(1)).sum(1) < 0; V[ters] = V[ters][:, ::-1]; N[ters] = N[ters][:, ::-1]; O[ters] = O[ters][:, ::-1]
        U = np.stack([V[..., 0] + V[..., 2], V[..., 1]], -1); y.ekle(V, N, c * r.uniform(.94, 1.06), AGAC, O, U)

def agac_kucuk(y, tur, x, yy, z, boy, r):
    """her yandan görünen uzak ağaç: beş kenarlı çift piramit (10 üçgen), yere oturur"""
    c = lin(YAPRAK[tur][r.integers(len(YAPRAK[tur]))]) * r.uniform(.85, 1.12); n = 5; ph = r.uniform(0, 6.28); se = tur == 'servi'; en = boy * (.12 if se else r.uniform(.34, .44)); k = .3 if se else .5
    R = np.array([[x + math.cos(ph + 6.2832 * i / n) * en * r.uniform(.85, 1.15), yy + boy * k * r.uniform(.85, 1.1), z + math.sin(ph + 6.2832 * i / n) * en * r.uniform(.85, 1.15)] for i in range(n)]); u, a = np.array([x, yy + boy * (1. if se else .86), z]), np.array([x, yy - .4, z]); m = np.array([x, yy + boy * k * .8, z]); V, O = [], []
    for i in range(n): j = (i + 1) % n; V += [(R[i], u, R[j]), (R[j], a, R[i])]; O += [(.8, 1, .8), (.8, .4, .8)]
    V = np.array(V); N = V - m; N[..., 1] *= .3 if se else 1.; N /= np.linalg.norm(N, axis=2, keepdims=True); y.ekle(V, N, c, AGAC, O, np.stack([V[..., 0] + V[..., 2], V[..., 1]], -1))
