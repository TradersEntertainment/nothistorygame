#!/usr/bin/env python3
"""UFUK (S3): Bölüm 19'un Ege adaları ve 35o'nun Trakya sırtları → ham ağlar; yaz.gd .res yapar.
  python uret_yerel.py ege EGE.bin   |   python uret_yerel.py trakya TRAKYA.bin
Ölçü: sahnenin kendi metresi. Ege: merkez (0,0,0), su yüzü y 0. Trakya: merkez (0,0,60), zemin thrace_road.gd ground_y ile aynı formül.
Yüzey 0 opak (rgb örtü, a orman payı; Trakya'da a < 0,02 = yapı), yüzey 1 saydam (ağaç çizgisi a 0,25–0,5; duman a = 1). Yerler kurmacadır (KAYNAK.md)."""
import sys, struct
import numpy as np
r_ = np.random.default_rng(1905); G = r_.random((256, 256))
def gur(x, y):
    x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float)); i = np.floor(x).astype(int); j = np.floor(y).astype(int); u = x - i; v = y - j
    u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); g = lambda a, b: G[a & 255, b & 255]
    return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v
def kat(x, y, n=3): return sum(gur(x * 2 ** k + 7.3 * k, y * 2 ** k + 3.1 * k) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))
def yum(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def hx(s): return np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])
YUZ = [dict(P=[], N=[], C=[], U=[], T=[], n=0) for _ in range(2)]
def ekle(k, P, T, C, N=None, U=None):
    y = YUZ[k]; P = np.asarray(P, float).reshape(-1, 3); m = len(P)
    y['P'].append(P); y['C'].append(np.broadcast_to(np.asarray(C, float), (m, 4))); y['N'].append(np.zeros((m, 3)) if N is None else np.asarray(N, float).reshape(-1, 3))
    y['U'].append(np.zeros((m, 2)) if U is None else np.asarray(U, float).reshape(-1, 2)); y['T'].append(np.asarray(T, int).reshape(-1, 3) + y['n']); y['n'] += m
def izgara(nr, nc, halka=False):
    T = []
    for i in range(nr - 1):
        for j in range(nc if halka else nc - 1):
            a = i * nc + j; b = i * nc + (j + 1) % nc; T += [(a, a + nc, b), (b, a + nc, b + nc)]
    return np.array(T)
def yon(P, T, disari):
    """Köşe normalleri; disari(P) ile aynı yarıya çevrilir"""
    P = np.asarray(P).reshape(-1, 3); a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; f = np.cross(b - a, c - a); N = np.zeros_like(P)
    for k in range(3): np.add.at(N, T[:, k], f)
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; return np.where((N * disari).sum(1, keepdims=True) < 0, -N, N)
def yuz(ps, c, dis):
    ps = np.asarray(ps, float); n = np.cross(ps[1] - ps[0], ps[-1] - ps[0]); n /= np.linalg.norm(n) + 1e-9
    if n @ np.asarray(dis) < 0: n = -n
    ekle(0, ps, [(0, i, i + 1) for i in range(1, len(ps) - 1)], c, np.tile(n, (len(ps), 1)))

def yapi(x, y, z, yaw, w, d, h, dam, duvar, tur, kapi=True, baca=True, dip=2.5):
    """Ev: duvar + saçaklı kırma (tur 0) ya da beşik (1) dam; ön yüz +z'ye bakar, yaw ile döner"""
    ca, sa = np.cos(yaw), np.sin(yaw); R = lambda u, v, t: (x + u * ca + t * sa, y + v, z - u * sa + t * ca); D = lambda u, v, t: (u * ca + t * sa, v, -u * sa + t * ca)
    K = lambda c: (*c, 0.0); a, b = w / 2, d / 2; e = .55; rh = (b + e) * .52
    for (u0, t0, u1, t1, dn) in ((-a, b, a, b, (0, 0, 1)), (a, b, a, -b, (1, 0, 0)), (a, -b, -a, -b, (0, 0, -1)), (-a, -b, -a, b, (-1, 0, 0))):
        yuz([R(u0, .7, t0), R(u1, .7, t1), R(u1, h, t1), R(u0, h, t0)], K(duvar), D(*dn)); yuz([R(u0 * 1.02, -dip, t0 * 1.02), R(u1 * 1.02, -dip, t1 * 1.02), R(u1 * 1.02, .7, t1 * 1.02), R(u0 * 1.02, .7, t0 * 1.02)], K(hx('a89c86')), D(*dn))
    A, B = a + e, b + e; o = max(A - B, .01) if tur == 0 else A; y0 = h - .22; y1 = h - .22 + rh
    yuz([R(-A, y0, B), R(A, y0, B), R(o, y1, 0), R(-o, y1, 0)], K(dam), D(0, 1, 1)); yuz([R(-A, y0, -B), R(A, y0, -B), R(o, y1, 0), R(-o, y1, 0)], K(dam * .97), D(0, 1, -1))
    for s in (1, -1):
        if tur == 0: yuz([R(s * A, y0, B), R(s * A, y0, -B), R(s * o, y1, 0)], K(dam * .94), D(s, 1, 0))
        else: yuz([R(s * a, h - .1, b), R(s * a, h - .1, -b), R(s * a, h + rh * .86, 0)], K(duvar * .96), D(s, 0, 0))
    yuz([R(-A, y0, B), R(A, y0, B), R(A, y0, -B), R(-A, y0, -B)], K(hx('4a3c2c')), (0, -1, 0))
    KOYU = (*hx('352c24'), 2.6 / 255)      # a 0,01: geceleyin bir bölümü ışıklı pencere
    KP = K(hx('352c24')); q = b + .10
    if kapi: yuz([R(-.5, .1, q), R(.5, .1, q), R(.5, 2.0, q), R(-.5, 2.0, q)], KP, D(0, 0, 1))
    for u in ([-a * .62, a * .62] if w < 7.5 else [-a * .72, -a * .36, a * .40, a * .74]):
        for v in ([1.5] if h < 4 else [1.5, h - 1.5]): yuz([R(u - .36, v, q), R(u + .36, v, q), R(u + .36, v + .85, q), R(u - .36, v + .85, q)], KOYU, D(0, 0, 1))
    for s in (1, -1):
        for v in ([1.5] if h < 4 else [1.5, h - 1.5]): yuz([R(s * (a + .10), v, -.95), R(s * (a + .10), v, -.30), R(s * (a + .10), v + .8, -.30), R(s * (a + .10), v + .8, -.95)], KOYU, D(s, 0, 0))
    if baca:
        u, t = a * .45, -b * .35; bt = y1 + .75
        for (p, r, dn) in (((u - .35, t + .3), (u + .35, t + .3), (0, 0, 1)), ((u + .35, t + .3), (u + .35, t - .3), (1, 0, 0)), ((u + .35, t - .3), (u - .35, t - .3), (0, 0, -1)), ((u - .35, t - .3), (u - .35, t + .3), (-1, 0, 0))):
            yuz([R(p[0], h, p[1]), R(r[0], h, r[1]), R(r[0], bt, r[1]), R(p[0], bt, p[1])], K(hx('9a8c78')), D(*dn))
        yuz([R(u - .35, bt, t + .3), R(u + .35, bt, t + .3), R(u + .35, bt, t - .3), R(u - .35, bt, t - .3)], KP, (0, 1, 0))

def serit(P, boy, var, renk, yog=.4, olc=1.0):
    """Ağaç çizgisi: P (n,3) taban, var (n,) bool"""
    P = np.asarray(P, float); n = len(P); yol = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, [0, 2]], axis=0), axis=1))]) * olc
    boy = np.broadcast_to(boy, (n,)); V = np.stack([P - [0, .8, 0], P + np.stack([0 * boy, boy, 0 * boy], 1)], 1).reshape(-1, 3)
    T = [t for j in range(1, n) if var[j] and var[j - 1] for t in ((2 * j - 2, 2 * j - 1, 2 * j), (2 * j, 2 * j - 1, 2 * j + 1))]
    if T: ekle(1, V, T, (*renk, .25 + .25 * yog), None, np.stack([np.repeat(yol, 2), np.tile([0, 1], n)], 1))
def duman(x, y, z, en, boy, tohum, kay):
    n = 9; v = np.linspace(0, 1, n); r = np.array([-z, 0, x]) / np.hypot(x, z); P, U = [], []
    for k in v:
        c = np.array([x, y + boy * k, z]) + r * kay * k ** 1.6
        for s in (-1, 1): P.append(c + r * s * en * (.12 + .88 * k ** .8)); U.append((s + tohum * 10, k))
    ekle(1, P, [t for i in range(n - 1) for t in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))], (.62, .60, .58, 1.0), None, U)

# ================================================================ EGE: kuru, kayalık adalar; kerterizler eski beş adanınkiler (−z açık kalır)
def ege():
    KAYA, OT, MAKI, TOPRAK, ISLAK = hx('b5a98f'), hx('a3965f'), hx('5c6840'), hx('a07c58'), hx('6e6354')
    #        kerteriz°, uzaklık, yarı boy, yarı en, tepeler (s −1..1, boy, genişlik), tohum, kapel
    ADA = [(136.8, 455, 74, 40, [(-.42, 19, .30), (.18, 27, .26), (.62, 13, .20)], 3, .62), (-35.7, 520, 62, 34, [(-.25, 15, .30), (.40, 21, .30)], 11, None), (65.3, 500, 50, 34, [(0, 30, .34), (.55, 11, .2)], 19, None),
           (-82.7, 430, 92, 44, [(-.60, 12, .22), (-.10, 23, .30), (.45, 17, .22)], 29, -.60), (80.5, 555, 44, 30, [(-.2, 17, .4), (.5, 9, .3)], 37, None), (-128.0, 565, 38, 24, [(.1, 12, .45)], 43, None), (118.0, 560, 16, 12, [(0, 7, .5)], 47, None)]
    for (az, uz, boy, en, tepe, toh, kapel) in ADA:
        a = np.radians(az); c = np.array([np.sin(a), np.cos(a)]) * uz; ileri = np.array([np.sin(a), np.cos(a)]); don = np.radians((toh * 37 % 50) - 25); yan = np.array([np.cos(a + don), -np.sin(a + don)]); der = np.array([np.sin(a + don), np.cos(a + don)])
        ns, nr = (56, 11) if boy > 20 else (20, 6); s = np.linspace(-1, 1, ns); s = np.sign(s) * np.abs(s) ** .9; v = np.linspace(-1, .55, nr); v = np.sign(v) * np.abs(v) ** .85; SS, VV = np.meshgrid(s, v)
        kiyi = np.sqrt(np.maximum(1 - np.abs(SS) ** 2.4, 0)) * (.78 + .44 * gur(SS * 3.1 + toh, toh * 1.7)) + .02
        X = SS * boy; Z = VV * en * kiyi
        def yuk(ss, vv):
            p = sum(h * np.exp(-((ss - m) / g) ** 2) for (m, h, g) in tepe); zirve = max(h for _, h, _ in tepe); uc = np.sqrt(np.maximum(1 - np.abs(ss) ** 3.2, 0))
            ek = np.clip(1 - np.abs(vv) ** 1.7, 0, 1); kol = (1 - np.abs(2 * gur(ss * 5.5 + vv * .8 + toh, vv * 1.1 + toh) - 1)); ince = kat(ss * 13 + toh, vv * 5, 2) - .5
            h = p * uc * ek * (.70 + .42 * kol * (1 - ek * .5)) + ince * zirve * .16 * np.sqrt(ek) * uc
            yar = zirve * .13 * (.25 + 1.3 * gur(ss * 4 + toh * 2, 3.3 + vv)) * uc; return np.where(np.abs(vv) > .995, -2.5, np.maximum(h, 0) + yar + .4), kol, ek
        H, kol, ek = yuk(SS, VV); wx = c[0] + X * yan[0] + Z * der[0]; wz = c[1] + X * yan[1] + Z * der[1]; P = np.stack([wx, H, wz], -1); T = izgara(nr, ns); N = yon(P, T, np.array([0, 1, 0]) - np.array([ileri[0], 0, ileri[1]]) * .6)
        eg = 1 - N[:, 1].reshape(H.shape); m = np.clip(yum(.30, .78, kat(X / 15 + toh, Z / 9, 2)) * (1.25 - 1.1 * kol) + .15, 0, 1) * (1 - yum(.42, .72, eg)); k = yum(.34, .62, eg)[..., None]
        ot = np.where(gur(X / 11, Z / 11 + toh)[..., None] > .6, TOPRAK * .5 + OT * .5, OT); C = (ot * (1 - m[..., None]) + MAKI * m[..., None]) * (1 - k) + KAYA * k; C = np.where((np.abs(VV) > .8)[..., None], C * .4 + KAYA * .6, C); C[0] = ISLAK; C[1] = C[1] * .3 + KAYA * .7
        C[:, 0] = C[:, 1] * .5 + KAYA * .5; ekle(0, P, T, np.concatenate([C, np.ones((*H.shape, 1))], -1).reshape(-1, 4), N)
        if kapel is not None:          # kıyıya bakan küçük kapel
            j = np.argmin(abs(s - kapel)); i = int(np.argmax(H[:, j])); q = P[i, j]; yapi(q[0], q[1] - .1, q[2], a + np.pi, 3.4, 2.4, 1.7, hx('a85c40'), hx('ece6d8'), 1, True, False, 1.5)
    y = YUZ[0]; print('ege uclu', sum(map(len, y['T'])))

# ================================================================ TRAKYA (merkez z = 60)
MZ = 60.0
def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def yer(x, z):
    x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float)); h = 18 * sm(22, 95, np.abs(x)) + 4 * (1 - sm(-130, -40, z)); ch = 1 - sm(7, 9.6, np.abs(z)); h = h + (-2.7 - h) * ch; return h - 15 * sm(40, 110, z)
def trakya():
    OT, EKIN, KORU = hx('a5a666'), hx('c2b178'), hx('74804c')
    na = 216; th = np.linspace(0, 2 * np.pi, na, endpoint=False); sx, sz = np.sin(th), np.cos(th)
    def yar(a, b, p=2.8): return (np.abs(sx / a) ** p + np.abs(sz / b) ** p) ** (-1 / p)
    n1 = lambda f, t: kat(sx * f + 9 + t, sz * f + 5 + t * 1.7, 3) - .5
    kenar = np.degrees(np.arctan(.172 * np.abs(sx))); goz = 1.7 - 7.5 * yum(-.2, .9, sz)          # vadi ağzının yükseliş açısı; göz (yokuşun dibi alçak)
    uc = yum(.0, .42, np.abs(sx))                                                                  # 0 vadi ekseni, 1 yamaç
    tm = lambda f, t, g: sum(g[k] * np.exp(-((((th - m + np.pi) % (2 * np.pi)) - np.pi) / w) ** 2) for k, (m, w) in enumerate(zip(np.radians((np.arange(len(g)) * 360 / len(g) + t) % 360), [f] * len(g))))      # yuvarlak doruklar: sırt cetvelle çizilmiş gibi durmasın
    q0 = np.random.default_rng(77); D = [tm(.13, 9, q0.uniform(-.6, 1.5, 15)), tm(.17, 21, q0.uniform(-.9, 2.3, 11)), tm(.20, 4, q0.uniform(-1.0, 2.8, 9)), tm(.26, 30, q0.uniform(-.8, 3.2, 7))]
    A = [kenar * (.97) + .8 + 1.6 * n1(4.1, 1) + .4 * uc + D[0] * (.45 + .55 * uc), kenar + 1.7 + 1.8 * n1(3.7, 4) + .5 * uc + D[1] * (.5 + .5 * uc), kenar + 2.4 + 1.8 * n1(3.2, 8) + .6 * uc + D[2] * (.55 + .45 * uc), kenar + 3.1 + 1.6 * n1(2.6, 13) + .6 * uc + D[3] * (.6 + .4 * uc)]
    B = [(178, 330), (318, 560), (520, 800), (820, 1150)]; R = [yar(a, b) * (1 + .16 * n1(3.0, 20 + 3 * i)) for i, (a, b) in enumerate(B)]
    R0 = yar(122, 262); satir = []; T_h = []
    X = lambda r: r * sx; Z = lambda r: r * sz + MZ
    def don(r, h, koru, renk): satir.append((r, h, koru, renk))
    y0 = yer(X(R0), Z(R0)); tep = [goz + np.tan(np.radians(np.maximum(a, .35))) * r for a, r in zip(A, R)]; tep[0] = np.maximum(tep[0], yer(X(R[0]), Z(R[0])) + 3)
    k0 = yum(.40, .66, kat(sx * 5 + 2, sz * 5, 2)); karis = lambda t: (OT * (1 - t[:, None]) + EKIN * t[:, None])
    don(R0, y0 - 1.0, .30 * k0 + .1, karis(gur(sx * 6, sz * 6)))
    for f in (.34, .68): r = R0 + (R[0] - R0) * f; g = yer(X(r), Z(r)); don(r, np.maximum(y0 * (1 - f) + tep[0] * f + (tep[0] - y0) * .10 * np.sin(np.pi * f) + 5 * (gur(sx * 9 + f * 9, sz * 9) - .5), g + .4), .18 + .5 * k0 * f, karis(gur(sx * 7 + f * 5, sz * 7)))
    don(R[0], tep[0], .25 + .65 * k0, OT * .7 + KORU * .3 + 0 * sx[:, None])
    for i in range(1, 4):
        rd = R[i - 1] * .42 + R[i] * .58; ta = np.interp(.42, [0, 1], [0, 1]); hat = np.minimum(tep[i - 1], tep[i]) - .16 * tep[i - 1] - 3; ki = yum(.38, .64, kat(sx * (6 + i) + 3 * i, sz * (6 + i), 2))
        g = np.where((np.abs(X(rd)) < 500) & (Z(rd) > -400) & (Z(rd) < 600), yer(X(rd), Z(rd)) + .6, -30); don(rd, np.maximum(hat - 4 * i, g), .15 + .35 * ki, karis(gur(sx * 8 + i, sz * 8)))
        don(R[i], tep[i], .3 + .6 * ki, OT * .5 + KORU * .5 + 0 * sx[:, None])
    don(R[3] * 1.02, tep[3] - 60, 0 * sx + .5, OT * .5 + KORU * .5 + 0 * sx[:, None])
    P = np.stack([np.stack([X(r), h, Z(r) - MZ], -1) for (r, h, _, _) in satir]); T = izgara(len(satir), na, True); ic = -np.stack([sx, 0 * sx - 2.2, sz], -1); N = yon(P, T, np.tile(ic, (len(satir), 1)))
    C = np.concatenate([np.stack([c for *_, c in satir]) * (1 - .22 * np.stack([k for _, _, k, _ in satir])[..., None]), np.clip(np.stack([k for _, _, k, _ in satir]), .08, .94)[..., None]], -1); ekle(0, P, T, C.reshape(-1, 4), N); print('trakya sirt', len(T))
    # ağaç çizgileri: ilk iki sırtın tepesinde kopuk korular, yamaçta çit sıraları
    KR = hx('6c7a46')
    for i, (boy, esik, f) in enumerate(((7.5, .50, 13), (9.0, .46, 11))):
        m = 3; fi = np.linspace(0, 2 * np.pi, na * m + 1); ir = lambda q: np.interp(fi, np.append(th, 2 * np.pi), np.append(q, q[0])); r = ir(R[i]); h = ir(tep[i])
        serit(np.stack([r * np.sin(fi), h - .3, r * np.cos(fi)], 1), boy * (.7 + .5 * gur(fi * 9, i)), gur(np.sin(fi) * f + 40, np.cos(fi) * f + 11 * i) > esik, KR, .55, 1.5)
    for (az0, az1, f, yb) in ((48, 71, .30, 5.0), (62, 100, .62, 5.5), (112, 131, .45, 5.0), (228, 250, .34, 5.5), (244, 287, .66, 5.0), (292, 316, .40, 5.5), (170, 188, .5, 6.0), (8, 27, .55, 6.0), (205, 222, .7, 5.0), (330, 350, .4, 5.0)):
        fi = np.radians(np.linspace(az0, az1, 26)); ii = lambda q: np.interp(fi, np.append(th, 2 * np.pi), np.append(q, q[0])); f2 = f + .10 * np.sin(np.linspace(0, 4, 26) + az0); r = ii(R0) * (1 - f2) + ii(R[0]) * f2
        H0 = np.stack([satir[0][1], satir[1][1], satir[2][1], satir[3][1]]); h = np.array([np.interp(q, [0, .34, .68, 1], [ii(H0[k])[j] for k in range(4)]) for j, q in enumerate(f2)]); serit(np.stack([r * np.sin(fi), h - .5, r * np.cos(fi)], 1), yb, np.ones(26, bool), KR, .8, 1.6)
    # köyler: yamaca oturan küçük evler, yüzleri vadiye (kurmaca yer; Edirne yolu üstü)
    q = np.random.default_rng(3507); KIR = [hx('a45c40'), hx('b06a4a'), hx('96523a'), hx('b2784f')]; SAZ = [hx('a8925e'), hx('94804f')]; DUV = [hx('d8ccb2'), hx('c9b48e'), hx('e2dac6'), hx('b89f78'), hx('a89a84')]
    for (cx, cz, n, ex, ez, adu) in ((-68, -92, 11, 14, 27, 1), (74, 52, 9, 12, 22, 2), (-74, 172, 10, 13, 25, 3), (62, -150, 8, 14, 18, 4)):
        yerler = []; dene = 0
        while len(yerler) < n and dene < 900:
            dene += 1; x = cx + ex * q.uniform(-1, 1); z = cz + ez * q.uniform(-1, 1)
            if ((x - cx) / ex) ** 2 + ((z - cz) / ez) ** 2 < 1 and all((x - a) ** 2 + (z - b) ** 2 > 9.4 ** 2 for a, b in yerler): yerler.append((x, z))
        for i, (x, z) in enumerate(yerler):
            w = q.uniform(5.6, 8.8); d = q.uniform(4.6, 5.8); yaw = (np.pi / 2 if x < 0 else -np.pi / 2) + q.uniform(-.45, .45); ust = q.random() < .25; saz = q.random() < .28; dam = (SAZ if saz else KIR)[q.integers(2 if saz else 4)] * q.uniform(.9, 1.08)
            ks = [yer(x + a, z + b) for a in (-3, 3) for b in (-3, 3)]; yapi(x, float(np.mean(ks)) + .1, z - MZ, yaw, w, d, 4.7 if ust else 2.7, dam, DUV[q.integers(5)] * q.uniform(.92, 1.04), 1 if q.random() < .35 else 0, True, not saz or q.random() < .5, 3.2)
            if q.random() < .55:       # ot yığını
                u = x + q.uniform(4.8, 5.6) * (1 if q.random() < .5 else -1); t = z + q.uniform(-2, 2); g = float(yer(u, t)); pr = np.array([[1.25, -.6], [1.4, .5], [1.2, 1.3], [.75, 2.1], [.05, 2.7]]); an = np.linspace(0, 2 * np.pi, 9)[:-1]
                Ph = np.stack([np.stack([u + rr * np.cos(an) * (1 + .1 * np.sin(an * 3 + i)), g + hh + 0 * an, t - MZ + rr * np.sin(an)], -1) for rr, hh in pr]); Tt = izgara(5, 8, True); ekle(0, Ph, Tt, (*hx('b09a58'), 0.0), yon(Ph, Tt, (Ph - [u, g, t - MZ]).reshape(-1, 3)))
        # avlu duvarı parçaları: alçak taş örgü
        for (x, z) in yerler[::2]:
            s = 1 if x < 0 else -1; x0 = x + s * 5.4
            for (za, zb) in ((z - 5.5, z - 1.2), (z + 1.0, z + 5.0)):
                a, b = float(yer(x0, za)), float(yer(x0, zb)); k = (*hx('948a78'), 0.0)
                for dx, dn in ((.28, 1), (-.28, -1)): yuz([(x0 + dx, a - .8, za - MZ), (x0 + dx, b - .8, zb - MZ), (x0 + dx, b + 1.1, zb - MZ), (x0 + dx, a + 1.1, za - MZ)], k, (dn, 0, 0))
                yuz([(x0 - .28, a + 1.1, za - MZ), (x0 - .28, b + 1.1, zb - MZ), (x0 + .28, b + 1.1, zb - MZ), (x0 + .28, a + 1.1, za - MZ)], (*(hx('948a78') * 1.08), 0.0), (0, 1, 0))
        x, z = yerler[adu % n]; duman(x, float(yer(x, z)) + 5.5, z - MZ, 2.6, 24, adu, 7)
    duman(-300, 58, -330, 13, 95, 7, 40); print('trakya uclu', sum(map(len, YUZ[0]['T'])), 'saydam', sum(map(len, YUZ[1]['T'])))

(ege if sys.argv[1] == 'ege' else trakya)()
with open(sys.argv[2], 'wb') as f:
    f.write(b'UFUK')
    for y in YUZ:
        if not y['P']: continue
        P, N, C, U, T = (np.concatenate(y[k]) for k in 'PNCUT'); a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; T = T[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-6]
        f.write(struct.pack('<II', len(P), T.size) + P.astype('<f4').tobytes() + N.astype('<f4').tobytes() + (np.clip(C, 0, 1) * 255 + .5).astype('u1').tobytes() + U.astype('<f4').tobytes() + T.astype('<i4').tobytes()); print('yuzey', len(P), len(T))
