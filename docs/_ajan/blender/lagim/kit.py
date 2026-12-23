"""F3 lağım kiti: python3 kit.py <çıktı dizini> [parça…]
Ölçü 10L'nin (dilim 2,0 m; iç kesit 2,3 × 2,4). 21/21o aynı parçayı KUCUK = (0,957; 0,917; 1,25) ölçeğiyle kullanır.
Dilim yeri: başlangıç z 0, dilim −2'ye uzanır. Destek yeri: çerçeve düzlemi z 0, taban y 0 (scale.y 0,05→1 kökten kalkar)."""
import sys, os, numpy as np, math
from geo import *
BU = BOY["kazi"][0]; ADIM = 0.074
SEG = 2.0


# ------------------------------------------------------------------ kesit
def kesit():
    """dış kesit (sağ yarı, tabandan tavana), sonra ayna. Duvar yüzü çarpışma düzleminin 6–12 cm gerisinde: direkler önde durur"""
    q = [(0, 0), (0.55, 0.0), (0.86, 0.005), (1.02, 0.05), (1.14, 0.17), (1.215, 0.40), (1.245, 0.80), (1.245, 1.25), (1.215, 1.70), (1.155, 2.06), (1.03, 2.31), (0.82, 2.445), (0.5, 2.50), (0, 2.52)]
    q = np.array(q+[(-x, y) for x, y in q[-2:0:-1]]); q = np.concatenate([q, q[:1]]); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    from scipy.interpolate import CubicSpline
    P = int(t[-1]/ADIM); u = np.linspace(0, t[-1], P+1); c = CubicSpline(t, q, bc_type='periodic'); K = c(u); K[:, 1] = np.where((np.abs(K[:, 0]) < 0.8) & (K[:, 1] < 0.1), 0, K[:, 1]); return K, u
KES, YAY = kesit()
def _kn():
    d = np.gradient(KES, axis=0); d[0] = d[-1] = KES[1]-KES[-2]; return birim(np.stack([-d[:, 1], d[:, 0]], -1))      # içeri bakan normal (taban → sağ duvar → tavan sırası)
KNR = _kn()


def tabaka(x, y, z, g):
    """toprak ton haritası: altta gri-kahve kil, ortada açık çakıllı kuşak, üstte kızıl kahve. z'de dilim uçlarında aynı"""
    d = 0.10*g(np.stack([x*0+2, y*0+z*0.9, z*0], -1))*np.sin(np.pi*np.clip(-z/SEG, 0, 1))
    k = y+d+0.035*x; return 0.46-0.26*ss(0.75, 0.45, k)+0.42*np.exp(-((k-0.98)/0.14)**2)+0.06*ss(1.5, 2.2, k)


def oyuk(P, N, r, n, rmin, rmax, der, alan):
    """kazmayla koparılmış iri çanaklar: yüzü dışarı (duvarın içine) iter. Döner: köşe başına itme"""
    it = np.zeros(len(P)); idx = np.flatnonzero(alan)
    for _ in range(n):
        c = P[r.choice(idx)]; a, b = r.uniform(rmin, rmax), 0; b = a*r.uniform(0.38, 0.62); t = birim(r.normal(size=3)*np.array([0.4, 0.8, 1.0])); d = P-c; n0 = N[np.argmin((d**2).sum(1))]; t = birim(t-n0*(t@n0)); s = np.cross(n0, t); u, v, w = d@t/a, d@s/b, d@n0/a; q = np.clip(1-(u*u+v*v+w*w), 0, 1); it = np.maximum(it, der*r.uniform(0.5, 1)*q**0.7)
    return it


def dilim(tohum, tas_n=13, moloz=1.0, su=0.0, yol=0, kok=3, damla=1):
    r = np.random.default_rng(abs(int(tohum))); g = Gur(tohum); gs = Gur(900); nz = int(SEG/ADIM)+1; z = -np.linspace(0, SEG, nz); nk = len(KES); P = np.zeros((nz, nk, 3)); P[..., :2] = KES; P[..., 2] = z[:, None]; N = np.zeros_like(P); N[..., :2] = KNR
    w = (np.sin(np.pi*np.clip(-z/SEG, 0, 1))**0.45)[:, None]; X, Y, Z = P[..., 0], P[..., 1], P[..., 2]; yer = ss(0.10, 0.0, Y)*ss(1.10, 0.95, np.abs(X)); duv = 1-yer
    ic = 0.050*g(P, 0.95, 2)+0.026*g(P+7, 2.6, 2); es = 0.030*gs(np.stack([np.abs(X), Y, X*0], -1), 1.7, 2)          # uçta ortak, x'te simetrik kesit
    D = (ic*w+es*(1-w))*duv; f = P.reshape(-1, 3); fn = N.reshape(-1, 3)
    oy = oyuk(f, fn, r, 46, 0.14, 0.34, 0.040, (duv.ravel() > 0.9) & (np.abs(f[:, 2]+SEG/2) < 0.80)).reshape(nz, nk)*w*duv; D = D-oy+0.012*w*duv
    # tavandan ufak çöküntü
    if damla > 1: c = np.array([r.uniform(-0.4, 0.4), 2.5, -r.uniform(0.7, 1.3)]); D -= 0.13*np.exp(-((P-c)**2).sum(-1)/0.10)*w
    # taban: çiğnenmiş, ortası hafif çukur; kenarda dökülmüş etek
    H0 = 0.012*g(P*np.array([1, 0, 1]), 2.2, 2)*w-0.010*np.exp(-(X/0.32)**2); D = D+H0*yer; D = np.minimum(D, 0.085); P = P+N*D[..., None]; P[..., 1] = np.where(yer > 0.5, np.minimum(P[..., 1], 0.012), P[..., 1])
    cuk = 0.
    if su > 0: cx, cz = r.uniform(-0.45, 0.45), -r.uniform(0.7, 1.3); e = 0.10*g(P, 3.0, 2); q = np.hypot((X-cx)/0.42, (Z-cz)/0.62)+e; cuk = ss(1.25, 0.75, q)*yer*su; P[..., 1] -= 0.028*cuk
    A = Ag(); F = izgara(nz, nk, True); f = P.reshape(-1, 3); UV = np.stack(np.broadcast_arrays(-z[:, None]/BU, YAY[None]/BU), -1)
    kat = 0.55*ss(0.05, 0.75, g(P+31, 1.1, 2)+0.18)*w+0.10; kat = np.where(Y < 0.45, np.maximum(kat, ss(0.46, 0.14, Y)*0.95), kat); kat = np.maximum(kat, 2.0*yer); kat = np.where(yer < 0.02, np.minimum(kat, 1.0), kat)
    ton = tabaka(X, Y, Z, gs); ton = np.where(yer > 0.3, 0.42, ton); sz = ss(0.30, 0.62, g(np.stack([X*1.6, Y*0.22+3, Z*2.0], -1), 1.0, 2))*w; nem = 0.45*ss(0.55, 0.05, Y)+0.62*sz*duv+0.20*yer; nem = np.maximum(nem, cuk)
    A.ekle(f, F, UV, kat.ravel(), ton.ravel(), nem.ravel(), 0., N=normaller(f, F), ad="toprak")
    # yüzde duran yeri bul
    fN = A.n[0]; dv = np.flatnonzero((np.abs(f[:, 2]+SEG/2) < 0.86) & (f[:, 1] > 0.12) & (f[:, 1] < 2.35))
    def yer_sec(olas): p = np.exp(-((f[dv, 1]-0.98)/0.22)**2)+olas; return dv[r.choice(len(dv), p=p/p.sum())]
    for i in range(tas_n):
        v = yer_sec(0.22); b = 0.05+0.17*r.random()**2.2; boy = np.array([b*r.uniform(0.9, 1.3), b*r.uniform(0.6, 0.95), b*r.uniform(0.9, 1.4)]); c = f[v]-fN[v]*b*r.uniform(0.18, 0.34); gir = lambda Q, v=v, b=b: ss(0.20*b, -0.02, (Q-f[v])@fN[v])*0.95
        tas(A, boy, tohum*100+i, c, don(r.normal(size=3), r.uniform(-24, 24)), ton=r.uniform(0.25, 0.72), nem=0.25*r.random(), kir=gir, bol=3 if b < 0.09 else (4 if b < 0.14 else 5), kup=0.0, yuz=10, yum=0.065, gur=0.03)
    for i in range(5):          # tuğla kırığı: surun dibinde Bizans molozu
        v = yer_sec(0.6); b = r.uniform(0.07, 0.13); gir = lambda Q, v=v: ss(0.030, -0.01, (Q-f[v])@fN[v])*0.9; tas(A, (b*1.5, 0.036, b*1.1), tohum*200+i, f[v]-fN[v]*b*0.52, don((0, 0, 1), r.normal(0, 22))@don((0, 1, 0), r.uniform(-60, 60)), ton=0.97, kir=gir, bol=4, kup=1.0, yuz=4, yum=0.045, gur=0.035)
    # kökler: tavandan ve üst köşeden sarkar
    for i in range(kok):
        v = dv[r.choice(np.flatnonzero(f[dv, 1] > 1.95))]; p = f[v]+np.array([0, 0.04, 0]); L = r.uniform(0.18, 0.55); n = 9; q = [p]; d = np.array([r.normal(0, 0.5), -1, r.normal(0, 0.5)])
        for t in range(n-1): d = birim(d+r.normal(0, 0.35, 3)+np.array([0, -0.25, 0])); q.append(q[-1]+d*L/n)
        rr = r.uniform(0.004, 0.011)*(1-np.linspace(0, 0.85, n)); ac = np.arange(5)/5*2*np.pi; supur(A, np.array(q), rr[:, None, None]*np.stack([np.cos(ac), np.sin(ac)], -1)[None], "kabuk", 0.28, uc="ayni", kir=0.2)
        for e in range(2):
            k0 = r.integers(2, 6); q2 = [q[k0]]; d2 = birim(r.normal(size=3)+np.array([0, -0.6, 0]))
            for t in range(4): d2 = birim(d2+r.normal(0, 0.4, 3)); q2.append(q2[-1]+d2*L/14)
            supur(A, np.array(q2), (rr[0]*0.45*np.linspace(1, 0.3, 5))[:, None, None]*np.stack([np.cos(ac), np.sin(ac)], -1)[None], "kabuk", 0.28, uc="ayni", kapak=False)
    # dökülmüş toprak: duvar dibinde yığın
    oy_ = [(sx*r.uniform(0.98, 1.14), -r.uniform(0.35, 1.65), r.uniform(0.16, 0.34)*moloz, r.uniform(0.10, 0.24)*moloz) for sx in (-1, 1) for _ in range(2)]
    def yuk(x, z_):
        h = -0.03+0*x; e = g(np.stack([x, x*0, z_], -1), 5.0, 2)
        for a, b_, rr, hh in oy_: h = np.maximum(h, hh*(1-np.hypot((x-a)/rr/1.15, (z_-b_)/rr/1.7)*(1+0.25*e))+0.012*e)
        return h
    yigin(A, yuk, -1.24, 1.24, -1.96, -0.04, 0.075, kat=lambda Q: 1.0+0*Q[:, 0], nem=0.15, enaz=0.0, ton=0.40)
    for i in range(int(16*moloz)):
        a, b_, rr, hh = oy_[r.integers(len(oy_))]; x = a+r.normal(0, rr*0.8); z_ = b_+r.normal(0, rr*1.2); x = np.clip(x, -1.16, 1.16); z_ = np.clip(z_, -1.9, -0.1); b = 0.022+0.075*r.random()**2.5; y = max(float(yuk(np.array([x]), np.array([z_]))[0]), 0.0); tas(A, (b*1.3, b*0.9, b*1.1), tohum*300+i, (x, y+b*0.22, z_), don(r.normal(size=3), r.uniform(0, 180)), ton=r.uniform(0.2, 0.65), kir=lambda Q, y=y, b=b: 0.35+0.6*ss(b*0.35, -0.01, Q[:, 1]-y), bol=3 if b < 0.06 else 4, gur=0.04, kat="tas")
    # yürüme kalasları (yarı gömülü), altında kısa taban
    if yol:
        for i, (x0, en) in enumerate([(-0.16, 0.235), (0.13, 0.21)][:2 if yol > 1 else 1]):
            a = r.uniform(-0.03, 0.03); kalas(A, (x0+a, 0.006, -0.02-0.05*i), (x0-a, 0.004, -SEG+0.02+0.16*r.random()), en, 0.040, tohum*7+i, ton=r.uniform(0.22, 0.40), kir=lambda Q: 0.30+0.45*g(Q, 2.4, 2)+0.55*ss(0.018, 0.0, Q[:, 1]), nem=0.35, pah=0.010, dalga=0.010, burk=r.normal(0, 3))
        for zz in (-0.45, -1.52): kalas(A, (-0.42, -0.012, zz), (0.40, -0.012, zz+r.normal(0, 0.05)), 0.10, 0.05, tohum*9, ton=0.25, kir=0.75, nem=0.4)
    return A


# ------------------------------------------------------------------ destek çerçevesi (z 0 düzleminde; tahtalar ±0,95 m)
def destek(tohum, yeni=False, payanda=True, egik=0.0):
    r = np.random.default_rng(abs(int(tohum))); Y = {-1: Ag(), 1: Ag(), 0: Ag(), 2: Ag()}; T = 0.58 if yeni else 0.28; kb = 0.35 if yeni else 0.62; tn = lambda: T+r.uniform(-0.06, 0.08)
    alt = lambda Q: (0.25 if yeni else 0.75)*ss(0.34, 0.02, Q[:, 1])+(0. if yeni else 0.18)
    for sx in (-1, 1):
        A = Y[sx]; dx = r.normal(0, 0.012); tomruk(A, (sx*1.055+dx, -0.02, r.normal(0, 0.015)), (sx*(1.04-egik*0.02), 2.275, r.normal(0, 0.015)), 0.098, 0.086, tohum*3+sx, kabuk=kb, ton=tn(), kir=alt, nem=0.1 if yeni else 0.35, k=13, budak=3, egri=0.022, yontma=0.5)
        kalas(A, (sx*1.05-0.19, 0.012, 0.01), (sx*1.05+0.13, 0.008, -0.01), 0.24, 0.055, tohum*5+sx, ton=T-0.08, kir=0.35 if yeni else 0.7, nem=0.3, pah=0.012, dalga=0.008, ust=(0, 1, 0))
        A = Y[0]      # başlık altı yastık ve sıkıştırma takozları
        kalas(A, (sx*1.045-0.17, 2.262, 0), (sx*1.045+0.12, 2.266, 0), 0.19, 0.045, tohum*6+sx, ton=tn(), kir=0.05, pah=0.008)
        for q in (-1, 1): p = np.array([sx*(1.045)+r.normal(0, 0.02), 2.262, q*0.105]); kama(A, p, (0, 0, -q), 0.15, 0.055, 0.040, tohum*8+sx*2+q, tn()+0.08)
        if payanda: tomruk(A, (sx*1.045, 2.02+r.normal(0, 0.01), 0.0), (sx*0.76, 2.285, 0.0), 0.050, 0.046, tohum*9+sx, kabuk=0.0 if yeni else 0.4, ton=tn(), k=10, budak=1, egri=0.006, yontma=1.0)
        # dövme çivi başları
        for q in range(2): civi(A, (sx*(1.02-0.10*q), 2.352+0.03*q, 0.100), (0, 0.1, 1), r)
        civi(A, (sx*0.985, 2.075, 0.050), (0, 0, 1), r)
    A = Y[0]
    # başlık: yontulmuş meşe, iki ucu taşkın
    tomruk(A, (-1.215, 2.355, 0.0), (1.215, 2.362, 0.0), 0.092, 0.088, tohum*11, kabuk=0.0 if yeni else 0.25, ton=tn()+0.03, kir=0.0 if yeni else 0.15, k=13, budak=3, egri=0.018, yontma=1.5)
    # tavan tahtaları: başlığa oturur, iki ucu yukarı kıvrılıp toprağa girer (yükü taşıyan kaplama); arası dar, biri eksik
    ucta = lambda b: (lambda Q: np.clip(b+0.75*ss(0.55, 0.90, np.abs(Q[:, 2])), 0, 1))
    x = -1.03; eks = r.integers(1, 4)
    while x < 0.97:
        en = r.uniform(0.17, 0.27); y = 2.466+r.normal(0, 0.004); eg = r.uniform(0.085, 0.105)
        if eks != 0 or yeni: kalas(A, (x+en/2, y+eg, r.uniform(0.95, 1.04)), (x+en/2+r.normal(0, 0.02), y+eg, -r.uniform(0.95, 1.04)), en, 0.032, tohum*13+int(x*50), ton=tn()-0.02, kir=ucta(0.24 if yeni else 0.34), nem=0.05 if yeni else 0.3, pah=0.006, dalga=0.008, burk=r.normal(0, 3), egri=-eg, sade=True, n=10)
        eks -= 1; x += en+r.uniform(0.008, 0.040)
    for sx in (-1, 1):          # yan kaplama: direğin arkasında üst üste istif; toprak iter, ortası içeri bel verir, uçları duvara gömülü
        A = Y[sx]; y = (0.92 if yeni else 1.28)+r.uniform(-0.10, 0.12)
        while y < 2.02:
            en = r.uniform(0.15, 0.24); xx = 1.158-0.055*ss(1.70, 2.1, y+en/2); eg = 0.185+r.uniform(-0.01, 0.015); dy = r.normal(0, 0.014); kalas(A, (sx*(xx+eg), y+en/2-dy, r.uniform(0.95, 1.05)), (sx*(xx+eg), y+en/2+dy, -r.uniform(0.95, 1.05)), en, 0.030, tohum*21+int(y*70)+sx, ton=tn()-0.05, kir=ucta(0.34 if yeni else 0.46), nem=0.1 if yeni else 0.35, pah=0.006, dalga=0.009, ust=(1, 0, 0), burk=r.normal(0, 2), egri=-sx*eg, sade=True, n=10); y += en+(r.uniform(0.006, 0.030) if r.random() < 0.8 else 0.10)
    # tahtaların uçları toprağın altında: sıkıştırılmış dolgu, elle basılmış, kenarı incelir
    gd = Gur(tohum*31+3); gz = lambda z0, z1, n: np.linspace(z0, z1, n)
    for sx in (-1, 1):
        for sz in (-1, 1):
            ny, nz_ = 26, 11; V, W = np.meshgrid(np.linspace(0.02, 2.16, ny), gz(0.40, 0.98, nz_), indexing='ij'); e = gd(np.stack([V*1.3, V*0+sx*3, V*0+sz*5], -1), 1.3, 2); e2 = gd(np.stack([V, W*1.6, V*0+sx+sz*2], -1), 4.5, 2)
            bmp = np.exp(-((W-0.670-0.075*e)/(0.150+0.04*e2))**2)*(0.098+0.040*e+0.034*e2)*ss(2.16, 2.02, V)*ss((0.80 if yeni else 1.10), (0.98 if yeni else 1.34), V); xb = np.interp(V, KES[:len(KES)//2, 1][np.argsort(KES[:len(KES)//2, 1])], np.abs(KES[:len(KES)//2, 0])[np.argsort(KES[:len(KES)//2, 1])]); xx = np.minimum(xb, 1.245)+0.055-bmp
            P = np.stack([sx*xx, V, sz*W], -1).reshape(-1, 3); F = izgara(ny, nz_); fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]).sum(0); F = F if fn[0]*sx < 0 else F[:, ::-1]
            Y[sx].ekle(P, F, np.stack([(-P[:, 2]+7*sz)/BU, P[:, 1]/BU], -1), 0.30+0.25*ss(-0.2, 0.7, gd(P, 2.0, 2)), tabaka(P[:, 0], P[:, 1], P[:, 2]*0, Gur(900)), 0.28, 0., ad="dolgu")
    for sz in (-1, 1):
        nx, nz_ = 24, 10; U, W = np.meshgrid(np.linspace(-1.02, 1.02, nx), gz(0.42, 0.98, nz_), indexing='ij'); e = gd(np.stack([U*1.3, U*0+9, U*0+sz*5], -1), 1.3, 2); e2 = gd(np.stack([U, W*1.6, U*0+sz*2+8], -1), 4.5, 2); bmp = np.exp(-((W-0.69-0.055*e)/(0.100+0.03*e2))**2)*(0.090+0.035*e+0.035*e2)*ss(1.02, 0.90, np.abs(U))
        tv = KES[KES[:, 1] > 1.9]; tv = tv[np.argsort(tv[:, 0])]; yy = np.interp(U, tv[:, 0], tv[:, 1])+0.050-bmp; P = np.stack([U, yy, sz*W], -1).reshape(-1, 3); F = izgara(nx, nz_); fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]).sum(0); F = F if fn[1] < 0 else F[:, ::-1]
        Y[0].ekle(P, F, np.stack([(-P[:, 2]+7*sz)/BU, P[:, 0]/BU], -1), 0.30, 0.50, 0.22, 0., ad="dolgu")
    # direk dibi: çukura dikilmiş, çevresi toprak ve taşla sıkıştırılmış
    for sx in (-1, 1):
        A = Y[sx]; cx = sx*1.055; n1, n2 = 9, 20; q, a = np.meshgrid(np.linspace(0, 1, n1), np.linspace(0, 2*np.pi, n2), indexing='ij'); R_ = 0.085+0.30*q*(1+0.18*gd(np.stack([np.cos(a), np.sin(a), a*0+sx*2], -1), 1.2, 2)); X_, Z_ = cx+R_*np.cos(a), R_*np.sin(a); H_ = (0.135*(1-q)**1.5+0.030*(1-q)*gd(np.stack([X_*2, Z_*2, X_*0], -1), 3.0, 2)*ss(0, 0.2, q)-0.022*q); P = np.stack([X_, H_, Z_], -1).reshape(-1, 3); F = izgara(n1, n2); fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]).sum(0); F = F if fn[1] > 0 else F[:, ::-1]
        A.ekle(P, F, np.stack([P[:, 0]/BU, P[:, 2]/BU], -1), 1.25, 0.40, 0.30, 0., ad="dip")
        for i in range(5): a_ = r.uniform(0, 6.28); b = r.uniform(0.045, 0.12); q_ = 0.13+0.12*r.random(); tas(A, (b*1.25, b*0.75, b), tohum*37+i*3+sx, (cx+q_*np.cos(a_), 0.060*(1-(q_-0.13)/0.15)+b*0.10, q_*np.sin(a_)), don(r.normal(size=3), r.uniform(-25, 25)), ton=r.uniform(0.25, 0.6), nem=0.2, kir=lambda Q: ss(0.09, 0.02, Q[:, 1])*0.8, bol=4 if b > 0.08 else 3, kup=0.0, yuz=10, yum=0.07, gur=0.03)
    A = Y[0]
    for q in (-0.62, 0.05, 0.58): kama(A, (q, 2.445, 0.10), (0, 0, -1), 0.16, 0.07, 0.036, tohum*17+int(q*10), tn()+0.1)
    if yeni:            # talaş ve yonga
        for i in range(26): sx = r.choice([-1, 1]); yonga(Y[2], (sx*0.92+r.normal(0, 0.16), 0.010, r.normal(0, 0.22)), r, tohum*19+i, 0.78)
    return Y


def kama(A, p, yon, L, en, h, tohum, ton):
    """sıkıştırma takozu: ucu incelen kama; geniş ucu dışarıda"""
    yon = birim(np.array(yon, float)); n = 5; t = np.linspace(0, 1, n); yol = np.array(p, float)+yon*((t-0.35)*L)[:, None]; K = np.stack([kesit8(en*(1-0.15*q), max(h*(1-0.80*q), 0.006), min(0.004, max(h*(1-0.80*q), 0.006)*0.4)) for q in t]); supur(A, yol, K, "kalas", np.clip(ton, 0, 1), uvo=(tohum*0.37 % 1, tohum*0.61 % 1), ad="kama", uc_ton=0.7)


def civi(A, p, n, r, R=0.013):
    n = birim(np.array(n, float)); M = _yon(n)@don((0, 1, 0), r.uniform(0, 90)); torna(A, [(R*0.9, 0), (R, 0.003), (R*0.7, 0.008), (0.0005, 0.0105)], "demir", 1, k=7, ton=0.45, boz=0.10, M=M, t=np.array(p), ad="civi")


def _yon(n):
    """+Y'yi n'ye çeviren dönüş"""
    y = birim(np.array(n, float)); a = np.array([1., 0, 0]) if abs(y[0]) < 0.9 else np.array([0, 0, 1.]); x = birim(np.cross(y, a)); z = np.cross(x, y); return np.stack([x, y, z], 1)


def yonga(A, p, r, tohum, ton=0.75):
    L, W = r.uniform(0.02, 0.06), r.uniform(0.008, 0.018); a = r.uniform(0, 2*np.pi); d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); n = 4; t = np.linspace(-0.5, 0.5, n); e = r.uniform(0.0, 0.10); yol = np.array(p)+d*(t*L)[:, None]+np.array([0, 1, 0])*(e*L*(1-4*t*t)+0.002)[:, None]; K = np.array([(-W/2, -0.0012), (W/2, -0.0012), (W/2, 0.0012), (-W/2, 0.0012)])
    supur(A, yol, K, "kalas", ton+r.uniform(-0.1, 0.15), uvo=(r.random(), r.random()), kapak=False, ad="yonga")


# ------------------------------------------------------------------ kazı yüzü (düğüm yeri: çarpışma kutusunun ortası; ön düzlem z +0,2)
def yuz(tohum, adim=0.050):
    r = np.random.default_rng(abs(int(tohum))); g = Gur(tohum); nx, ny = int(2.96/adim)+1, int(2.86/adim)+1; X, Y = np.meshgrid(np.linspace(-1.48, 1.48, nx), np.linspace(-0.12, 2.74, ny), indexing='ij'); q = np.maximum(np.abs(X)/1.26, np.abs(Y-1.24)/1.30); q = 0.5*q+0.5*np.hypot(X/1.26, (Y-1.24)/1.30)
    e_ = g(np.stack([X*0+9, Y, X], -1), 1.9, 2); Z = 0.20+0.62*np.clip(q-0.52+0.07*e_, 0, 1.0)**2.0-0.10*np.exp(-((X+0.15)**2+(Y-1.15)**2)/0.55)+0.05*g(np.stack([X, Y, X*0], -1), 1.5, 2)+0.025*g(np.stack([X, Y, X*0+4], -1), 4.0, 2)
    P = np.stack([X, Y, Z], -1).reshape(-1, 3); N = np.tile([0, 0, 1.], (len(P), 1)); it = np.zeros(len(P)); aln = np.flatnonzero((np.abs(P[:, 0]) < 1.1) & (P[:, 1] > 0.1) & (P[:, 1] < 2.3)); dudak = np.zeros(len(P))
    for i in range(150):            # kazma çukurları: yukarıdan çapraz iner, girişi derin çıkışı sığ
        c = P[r.choice(aln)]; a, b = r.uniform(0.10, 0.21), r.uniform(0.045, 0.080); t = np.radians(r.normal(-58 if c[0]+r.normal(0, 0.5) > 0 else -122, 16)); u = ((P[:, 0]-c[0])*np.cos(t)+(P[:, 1]-c[1])*np.sin(t))/a; v = (-(P[:, 0]-c[0])*np.sin(t)+(P[:, 1]-c[1])*np.cos(t))/b; k = np.clip(1-u*u-v*v, 0, 1); d = r.uniform(0.018, 0.048)*k**0.75*(1-0.45*u); it = np.where(k > 0, np.maximum(it*0.80, d), it)
        dudak += 0.006*np.exp(-((np.sqrt(u*u+v*v)-1.08)/0.12)**2)*(v > 0)
    P[:, 2] += dudak-it
    # yüze gömülü taşlar: bir iri, yanında iki orta, geri kalanı küçük ve seyrek. Toprak çevrelerinde kabarır, dibinde çukur kalır
    m0 = np.array([r.uniform(-0.45, -0.15), r.uniform(1.10, 1.35)]); tl = [(m0[0], m0[1], 0.36), (m0[0]+r.uniform(0.30, 0.40), m0[1]-r.uniform(0.16, 0.28), 0.26), (m0[0]-r.uniform(0.28, 0.36), m0[1]-r.uniform(0.24, 0.34), 0.20)]+[(r.normal(m0[0]+0.25, 0.42), np.clip(r.normal(0.98, 0.30), 0.3, 1.9), 0.06+0.10*r.random()**1.6) for _ in range(9)]; tv = []
    for x_, y_, b in tl:
        v = np.argmin((P[:, 0]-x_)**2+(P[:, 1]-y_)**2); rr = np.hypot(P[:, 0]-P[v, 0], (P[:, 1]-P[v, 1])*1.25)/(b*0.46); tv.append((v, b, P[v].copy()))
        P[:, 2] += (0.150*b*np.exp(-((rr-1.18)/0.34)**2)*(0.55+0.45*(P[:, 1] < P[v, 1]+0.1*b))*(1+0.5*g(P*1.0+2, 6.0, 1))) if b > 0.12 else 0.
    F = izgara(nx, ny); A = Ag(); ton = tabaka(P[:, 0], P[:, 1], P[:, 2]*0, Gur(900)); sz = ss(0.15, 0.5, g(np.stack([P[:, 0]*2.4, P[:, 1]*0.35, P[:, 0]*0+2], -1), 1.0, 2)); nem = 0.30+0.45*sz+0.3*ss(0.4, 0, P[:, 1]); kat = 0.45*ss(0.0, 0.6, g(P+11, 1.5, 2)); kat = np.maximum(kat, ss(0.45, 0.10, P[:, 1])*0.95)
    A.ekle(P, F, np.stack([P[:, 0]/BU, P[:, 1]/BU], -1), kat, ton, nem, 0., ad="toprak"); fN = A.n[0]; dv = aln
    for i, (v, b, p0) in enumerate(tv): gir = lambda Q, p0=p0, v=v, b=b: ss(0.24*b, 0.04*b, (Q-p0)@fN[v]+0.05*b*g(Q, 9.0, 2))*0.95; tas(A, (b*r.uniform(1.05, 1.35), b*r.uniform(0.72, 0.95), b), tohum*50+i, p0-fN[v]*b*r.uniform(0.17, 0.25), don(r.normal(size=3), r.uniform(-40, 40)), ton=r.uniform(0.25, 0.6), nem=0.3, kir=gir, bol=8 if b > 0.3 else (6 if b > 0.17 else 4), kup=0.0, yuz=16, yum=0.085, gur=0.045)
    for i in range(4): v = r.choice(dv); b = r.uniform(0.05, 0.15); tas(A, (b*1.5, r.uniform(0.030, 0.042), b*1.2), tohum*70+i, P[v]-fN[v]*b*0.40, don((0, 0, 1), r.normal(0, 30))@don((0, 1, 0), r.normal(0, 40)), ton=0.97, kir=lambda Q, v=v: ss(0.025, -0.015, (Q-P[v])@fN[v])*0.95, bol=5, kup=0.7, yuz=6, yum=0.045, gur=0.05)
    # dipte taze moloz
    def yuk(x, z_): e = g(np.stack([x, x*0, z_], -1), 4.5, 2); return 0.40*np.exp(-((x-0.25)/0.62)**2)*(1-np.clip((z_-0.16)/0.62, -1, 1.4))*(1+0.25*e)+0.13*np.exp(-((x+0.75)/0.4)**2)*(1-np.clip((z_-0.16)/0.5, -1, 1.4))+0.014*e-0.03
    yigin(A, yuk, -1.2, 1.2, 0.02, 1.0, 0.045, kat=1.0, nem=0.3, enaz=0.0, ton=0.46)
    for i in range(54):
        x = np.clip(r.normal(0.18, 0.55), -1.1, 1.1); z_ = 0.24+abs(r.normal(0, 0.34)); b = 0.025+0.13*r.random()**2.8; y = max(float(yuk(np.array([x]), np.array([z_]))[0]), 0.0); 
        if z_ > 1.15: continue
        tas(A, (b*1.35, b*0.85, b*1.1), tohum*90+i, (x, y+b*0.25, z_), don(r.normal(size=3), r.uniform(0, 180)), ton=r.uniform(0.25, 0.7), nem=0.15, kir=lambda Q, y=y, b=b: 0.30+0.6*ss(b*0.4, -0.01, Q[:, 1]-y), bol=5 if b > 0.09 else 3, gur=0.04)
    import yerler as Y_
    Y_.kurek(A, (0.62, 0.02, 0.66), don((0, 0, 1), -9)@don((1, 0, 0), -17)@don((0, 1, 0), 160), 3)      # moloza saplanmış kürek: iş yarım
    ob = [r.uniform(-0.95, 0.95) for _ in range(2)]
    for i in range(9):          # kopuk kökler: iki öbek saçak, boyu ve kalınlığı farklı
        x = np.clip(ob[i % 2]+r.normal(0, 0.16), -1.1, 1.1); L = r.uniform(0.10, 0.50)*(1.3 if i < 2 else 0.7); p = np.array([x, r.uniform(1.75, 2.28), 0.29]); q = [p]; d = np.array([r.normal(0, 0.7), -0.5, 0.45]); n = 8
        for t in range(n-1): d = birim(d+r.normal(0, 0.5, 3)+np.array([0, -0.22, -0.02*t])); q.append(q[-1]+d*L/n)
        ac = np.arange(5)/5*2*np.pi; supur(A, np.array(q), (r.uniform(0.0022, 0.0075)*np.linspace(1, 0.2, n))[:, None, None]*np.stack([np.cos(ac), np.sin(ac)], -1)[None], "kabuk", 0.35, uc="ayni", kapak=False)
    return A


def kay_(D, t, olc=1.0): E = dict(D); E["p"] = D["p"]*np.asarray(olc)+np.asarray(t); return E


PARCA = {}
def parca(ad):
    def s(f): PARCA[ad] = f; return f
    return s

DIL = dict(dilim_a=dict(tohum=1, yol=2, tas_n=12), dilim_b=dict(tohum=2, yol=1, su=1.0, tas_n=15, damla=2), dilim_c=dict(tohum=3, yol=2, tas_n=10, moloz=1.25, kok=5), dilim_d=dict(tohum=4, yol=0, su=0.8, tas_n=17, moloz=0.8), dilim_e=dict(tohum=5, yol=2, tas_n=11, moloz=1.1, damla=2))
def _dilim(ad, orn): D = dilim(**DIL[ad]).dizi(); return kapanma(D, [kay_(D, (0, 0, SEG)), kay_(D, (0, 0, -SEG))], 0.55, orn)
DES = dict(eski=dict(tohum=1), eski2=dict(tohum=2, payanda=False, egik=1), yeni=dict(tohum=3, yeni=True), yeni2=dict(tohum=4, yeni=True, payanda=False))
BOLUM = dict(sol=-1, sag=1, ust=0, talas=2)      # üç gövde: kutuları içi boş kalmaz (görüş denetimi kutuyla sınar), kök ortak
def _destek(ad, orn):
    _, d, b = ad.split("_"); t = dilim(**DIL["dilim_a"]).dizi(); Y = destek(**DES[d]); return kapanma(Y[BOLUM[b]].dizi(), [kay_(t, (0, 0, 1.0))]+[Y[k].dizi() for k in (-1, 0, 1) if k != BOLUM[b]], 0.40, orn, taban=0.22)
YUZ = dict(yuz_a=1, yuz_b=2)
def _yuz(ad, orn): t = dilim(**DIL["dilim_a"]).dizi(); return kapanma(yuz(YUZ[ad]).dizi(), [kay_(t, (0, 0, SEG+0.2))], 0.6, orn)
for k in DIL: PARCA[k] = _dilim
for k in DES:
    for b in BOLUM:
        if b != "talas" or "yeni" in k: PARCA[f"destek_{k}_{b}"] = _destek
for k in YUZ: PARCA[k] = _yuz


if __name__ == "__main__":
    o = sys.argv[1]; os.makedirs(o, exist_ok=True); orn = int(os.environ.get("ORNEK", 64))
    sys.modules["kit"] = sys.modules["__main__"]
    try: import yerler      # kuyu, odalar, eşya
    except ImportError: pass
    for k in (sys.argv[2:] or list(PARCA)): yaz(f"{o}/{k}.bin", PARCA[k](k, orn))
