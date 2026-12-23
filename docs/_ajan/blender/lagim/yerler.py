"""F3 lağım: eşya, kuyu, odalar (kit.py bunu içe alır). Eksen ve birim geo.py'deki gibi."""
import numpy as np, math
from geo import *
import geo, atlas, kit as K_
from kit import parca, kama, civi, _yon, kay_, PARCA
def R(t): return np.random.default_rng(abs(int(t)))


def hucre(A, ad, kenar=0.03):
    """A'nın bütün UV'sini atlas hücresine sığdır (0..1 sınırına göre), katman = atlas"""
    q = A.dizi(); u = q["uv"]; a, b = u.min(0), u.max(0); cx, cy = atlas.HUC[ad]; q["uv"] = np.array([cx, cy])*0.25+0.25*(kenar+(1-2*kenar)*(u-a)/np.maximum(b-a, 1e-6)); q["uv2"][:, 0] = KN["atlas"]; B = Ag(); B.p = [q["p"]]; B.n = [q["n"]]; B.uv = [q["uv"]]; B.uv2 = [q["uv2"]]; B.r = [q["r"]]; B.f = [q["f"]]; B.k = len(q["p"]); return B


def yuv(k, r0): a = np.arange(k)/k*2*np.pi; return r0*np.stack([np.cos(a), np.sin(a)], -1)
def cubuk(A, yol, r0, kat="demir", k=8, ton=0.45, **g):
    yol = np.asarray(yol, float); r0 = np.broadcast_to(np.asarray(r0, float), (len(yol),)); return supur(A, yol, r0[:, None, None]*yuv(k, 1.0)[None], kat, ton, uc="ayni", **g)


def mum(A, t=(0, 0, 0), r=0.014, h=0.10, tohum=1, k=12):
    """don yağı mumu: üstü erimiş çanak, yanından akmış damlalar, kömürleşmiş fitil. Alev dibi t + (0, h+0,012, 0)"""
    q = R(tohum); g = Gur(tohum); W = Ag(); n = 10; y = np.linspace(0, h, n); ac = np.linspace(0, 2*np.pi, k+1); prof = [(r*1.7, 0), (r*1.35, 0.004)]+[(r*(1.0+0.06*np.sin(i*2.1)), v) for i, v in enumerate(y[1:])]+[(r*0.86, h+0.003), (r*0.55, h-0.003), (r*0.02, h-0.005)]; torna(W, prof, "kil", tohum, k=k, boz=0.05); D = W.dizi(); P = D["p"]; a = np.arctan2(P[:, 2], P[:, 0]); dam = np.zeros(len(P))
    for i in range(4): t0 = q.uniform(-np.pi, np.pi); dip = q.uniform(0.1, 0.7)*h; dam = np.maximum(dam, np.exp(-(np.arctan2(np.sin(a-t0), np.cos(a-t0))/0.30)**2)*ss(dip-0.012, dip+0.004, P[:, 1])*ss(h+0.004, h-0.004, P[:, 1]))
    rr = np.hypot(P[:, 0], P[:, 2]); m = rr > r*0.8; P[m, 0] *= 1+0.30*dam[m]; P[m, 2] *= 1+0.30*dam[m]; W.p = [P]; W.n = [normaller(P, D["f"])]; W.uv = [D["uv"]]; W.uv2 = [D["uv2"]]; W.r = [D["r"]]; W.f = [D["f"]]; W.k = len(P); A.ag(hucre(W, "mum"), t=t)
    F = Ag(); cubuk(F, [(0, h-0.004, 0), (0.001, h+0.006, 0), (0.004, h+0.014, 0.001)], [0.0016, 0.0016, 0.0012], k=5, ton=0.02); A.ag(F, t=t); return A


def son(A, cevre=(), mes=0.35, orn=64, guc=1.0): return kapanma(A.dizi(), cevre, mes, orn, guc=guc)


@parca("mum_civi")
def _mc(ad, orn):
    """direğe çakılmış demir mumluk: kök direğin yüzünde, +z yönüne çıkar. Alev dibi (0; 0,142; 0,105)"""
    A = Ag(); kare = lambda s: np.array([(s, -s), (s, s), (-s, s), (-s, -s)]); y = [(0, 0.012, -0.21), (0, 0.004, 0.0), (0, 0.0, 0.05), (0, 0.003, 0.092), (0, 0.016, 0.104)]; supur(A, np.array(y), np.array([kare(s) for s in (0.004, 0.0065, 0.0065, 0.0055, 0.0045)]), "demir", 0.40, uc="ayni")
    torna(A, [(0.0005, 0.010), (0.020, 0.012), (0.034, 0.018), (0.036, 0.0225), (0.033, 0.0215), (0.018, 0.017), (0.0005, 0.016)], "demir", 5, k=14, ton=0.42, boz=0.05, t=(0, 0.004, 0.105)); torna(A, [(0.024, 0.0), (0.022, 0.005), (0.0005, 0.007)], "demir", 6, k=8, ton=0.45, boz=0.1, M=_yon((0, 0, 1)), t=(0, 0.004, 0.0))
    mum(A, (0, 0.020, 0.105), 0.0145, 0.108, 3); return son(A, orn=orn, mes=0.10)


@parca("mum_kil")
def _mk(ad, orn):
    """kazı yüzünün mumu: duvara saplanmış demir çivi üstünde kil topağı, içine gömülü mum. Kök duvar yüzünde, +x'e çıkar. Alev dibi (0,075; 0,125; 0)"""
    A = Ag(); tas(A, (0.20, 0.26, 0.25), 78, (-0.075, -0.015, 0), ton=0.42, bol=7, kat="siki", yuz=14, yum=0.30, gur=0.16, nem=0.30); tas(A, (0.13, 0.075, 0.12), 77, (0.052, 0.0, 0), ton=0.5, bol=7, kat="siki", yuz=16, yum=0.22, gur=0.10, nem=0.35); cubuk(A, [(-0.10, 0.02, 0.01), (0.0, 0.0, 0.005), (0.10, -0.018, 0.0), (0.128, -0.018, 0.0)], [0.006, 0.0065, 0.0055, 0.002], k=6, ton=0.35)
    mum(A, (0.075, 0.018, 0), 0.0155, 0.095, 9); mum(A, (0.040, 0.020, 0.030), 0.013, 0.022, 11, k=9); return son(A, orn=orn, mes=0.12)


@parca("kandil")
def _kn(ad, orn):
    """pişmiş toprak yağ kandili (akçe burunlu), taş ya da tabla üstünde durur. Alev dibi (0,098; 0,040; 0)"""
    A = Ag(); torna(A, [(0.0005, 0), (0.030, 0), (0.034, 0.004), (0.048, 0.016), (0.052, 0.027), (0.046, 0.038), (0.030, 0.044), (0.019, 0.0445), (0.016, 0.040), (0.015, 0.030), (0.0005, 0.029)], "kil", 21, k=18, ton=0.42, boz=0.03)
    cubuk(A, [(0.035, 0.022, 0), (0.062, 0.025, 0), (0.084, 0.031, 0), (0.100, 0.037, 0)], [0.022, 0.018, 0.0145, 0.012], "kil", 10, ton=0.30); cubuk(A, [(-0.044, 0.034, 0), (-0.068, 0.046, 0), (-0.082, 0.036, 0), (-0.072, 0.020, 0), (-0.046, 0.016, 0)], 0.0055, "kil", 7, ton=0.42); cubuk(A, [(0.088, 0.036, 0), (0.099, 0.041, 0), (0.105, 0.047, 0)], [0.003, 0.003, 0.002], "bez", 5, ton=0.1); return son(A, orn=orn, mes=0.12)


# ------------------------------------------------------------------ genel yüzeyler
def levha(A, P, N, kat, tohum, ton, nem=0., kir=0., ters=False, bu=None, ad="levha", uv=None):
    """(nu, nv, 3) ızgara: P konum, uv metre"""
    nu, nv = P.shape[:2]; bu = bu or BOY["kazi"][0]; y = lambda v: np.broadcast_to(v, (nu, nv)).ravel() if np.ndim(v) else v; F = izgara(nu, nv, ters); A.ekle(P.reshape(-1, 3), F, (uv/bu).reshape(-1, 2), y(kat), y(ton), y(nem), y(kir), ad=ad); return A


def toprak_duvar(A, a, b, y0, y1, adim, tohum, der=0.05, oy=26, kose=0.0, ust_kat=None):
    """a→b (x, z) düşey toprak yüzü; içeri normal (b−a)'nın solunda. Tabaka tonu tünelle aynı haritadan"""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b-a); d = (b-a)/L; n = np.array([-d[1], 0, d[0]]); r, g, gs = R(tohum), Gur(tohum), Gur(900); nu, nv = int(L/adim)+2, int((y1-y0)/adim)+2; U, V = np.meshgrid(np.linspace(0, L, nu), np.linspace(y0, y1, nv), indexing='ij'); P = np.stack([a[0]+d[0]*U, V, a[1]+d[1]*U], -1); N = np.broadcast_to(n, P.shape); e = der*g(P, 0.95, 2)+0.5*der*g(P+7, 2.6, 2)
    f = P.reshape(-1, 3); e = e-K_.oyuk(f, N.reshape(-1, 3), r, oy, 0.12, 0.34, 0.045, np.ones(len(f), bool)).reshape(nu, nv)
    if kose > 0: k = np.minimum(U, L-U); e = e+kose*np.exp(-k/0.18)+0.8*kose*np.exp(-(V-y0)/0.14)
    P = P+N*e[..., None]; t = K_.tabaka(P[..., 0], V, P[..., 2], gs); t = np.where(V > 2.6, 0.44+0.10*g(P, 0.8, 2), t); k = 0.62*ss(0.05, 0.75, g(P+31, 1.1, 2)+0.2); k = np.maximum(k, ss(0.42, 0.08, V)); 
    if ust_kat is not None: k = np.maximum(k, ss(ust_kat-0.5, ust_kat, V)); t = np.where(V > ust_kat-0.25, 0.36, t)
    sz = ss(0.30, 0.62, g(np.stack([P[..., 0]*1.6, V*0.22+3, P[..., 2]*2.0], -1), 1.0, 2)); levha(A, P, N, k, tohum, t, 0.40*ss(0.55, 0.05, V)+0.55*sz, uv=np.stack([U, V], -1), ad="toprak"); return A


def zemin(A, x0, x1, z0, z1, adim, tohum, su=(), yuk=None, kat=2.0):
    """çiğnenmiş çamur zemin; su: (x, z, rx, rz) birikintileri"""
    g = Gur(tohum); nx, nz = int((x1-x0)/adim)+2, int((z1-z0)/adim)+2; X, Z = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(z0, z1, nz), indexing='ij'); H = 0.014*g(np.stack([X, X*0, Z], -1), 1.8, 2); nem = 0.22+0.25*ss(0.1, 0.6, g(np.stack([X, X*0+5, Z], -1), 0.9, 2)); 
    for cx, cz, rx, rz in su: q = np.hypot((X-cx)/rx, (Z-cz)/rz)+0.12*g(np.stack([X, X*0+2, Z], -1), 3.0, 2); c = ss(1.25, 0.75, q); H = H-0.022*c; nem = np.maximum(nem, c)
    if yuk is not None: H = yuk(X, Z, H)
    levha(A, np.stack([X, H, Z], -1), None, kat, tohum, 0.42, nem, ters=True, uv=np.stack([X, Z], -1), ad="zemin"); return A


def tahta(A, a, b, en, kal, tohum, ton=0.3, kir=0.35, nem=0.2, ust=None, n=4, **g): return kalas(A, a, b, en, kal, tohum, ton=ton, kir=kir, nem=nem, ust=ust, n=n, sade=True, pah=min(0.007, kal*0.25), dalga=0.008, **g)
def tas_sac(A, r, yer, n, bmin, bmax, tohum, kir=0.4, tugla=0.2, ton=(0.25, 0.65)):
    """yere saçılmış kırık taş; yer() → (x, z, taban y)"""
    for i in range(n):
        x, z, y = yer(); b = bmin+(bmax-bmin)*r.random()**2.6; tg = r.random() < tugla; tas(A, (b*1.4, b*(0.45 if tg else 0.85), b*1.1), tohum*31+i, (x, y+b*0.22, z), don(r.normal(size=3)*np.array([.4, 1, .4]), r.uniform(0, 180 if not tg else 30)), ton=0.97 if tg else r.uniform(*ton), kir=lambda Q, y=y, b=b: kir*0.6+0.6*ss(b*0.35, -0.01, Q[:, 1]-y), bol=3 if b < 0.09 else 4, gur=0.04, kup=1.0 if tg else r.choice([0, 0, 0.5]))
    return A


def ip(A, yol, r0=0.011, tohum=1, ton=0.62, adim=0.03):
    """burma halat: kesiti üç kollu, lifleri 38° eğik akar"""
    yol = np.asarray(yol, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(yol, axis=0), axis=1))]; n = max(4, int(L[-1]/adim)); t = np.linspace(0, L[-1], n); Y = np.stack([np.interp(t, L, yol[:, i]) for i in range(3)], -1); k = 6; a = np.arange(k)/k*2*np.pi; ra = r0*(1+0.16*np.cos(3*a)); f = t/(r0*14)*2*np.pi/3
    K = np.stack([np.cos(a[None]+f[:, None])*ra, np.sin(a[None]+f[:, None])*ra], -1); B = Ag(); supur(B, Y, K, "kalas", ton, uc="ayni", ad="ip", kir=0.05, kapak=False); D = B.dizi(); u, v = D["uv"][:, 0]*2.0, np.tile(np.linspace(0, 1, k+1), n)*2*np.pi*r0; c = 0.70; B.uv = [np.stack([(u*c+v*0.72)/1.1, (v*c-u*0.72)/0.16], -1)]; A.ag(B); return A


# ------------------------------------------------------------------ 10L giriş kuyusu (kök dünya 0; z 0 … 2,85, y 0 … 5,6)
def kuyu(dz=0.0, th=0, su=(-0.62, 0.55, 0.40, 0.30), yonga_n=18):
    r = R(501+th); A = Ag(); g = Gur(501+th); Y1 = 5.6; xk, z1 = 1.24, 2.87+dz
    toprak_duvar(A, (xk, -0.02), (xk, z1), 0, Y1, 0.17, 502+th, ust_kat=5.0); toprak_duvar(A, (xk, z1), (-xk, z1), 0, Y1, 0.17, 503+th, ust_kat=5.0); toprak_duvar(A, (-xk, z1), (-xk, -0.02), 0, Y1, 0.17, 504+th, ust_kat=5.0)
    # ön yüz: tünel kesitinden dik dörtgene
    K = K_.KES; us = np.flatnonzero(K[:, 1] > 1.55); ic = K[us]; n = len(ic); t = np.linspace(0, 1, n); s_ = np.interp(t, [0, 0.36, 0.64, 1], [0, 1, 2, 3]); dis = np.stack([np.interp(s_, [0, 1, 2, 3], [1.30, 1.30, -1.30, -1.30]), np.interp(s_, [0, 1, 2, 3], [1.55, Y1, Y1, 1.55])], -1); m = 16; q = np.linspace(0, 1, m)[:, None, None]**1.3; P2 = ic[None]*(1-q)+dis[None]*q; P = np.concatenate([P2, np.zeros(P2.shape[:2]+(1,))], -1); e = 0.06*g(P, 1.1, 2)+0.03*g(P+4, 3.1, 2); e = e*ss(0, 0.15, q[..., 0]); P[..., 2] = 0.02+e; gs = Gur(900); tt = np.where(P[..., 1] > 2.6, 0.44+0.10*g(P, 0.8, 2), K_.tabaka(P[..., 0], P[..., 1], P[..., 2]*0, gs)); tt = np.where(P[..., 1] > 4.75, 0.36, tt); k = np.maximum(0.62*ss(0.05, 0.75, g(P+31, 1.1, 2)+0.2), ss(4.5, 5.0, P[..., 1])); levha(A, P, None, k, 1, tt, 0.25, uv=P[..., :2], ters=False, ad="on")
    zemin(A, -1.32, 1.32, -0.01, 2.95+dz, 0.11, 505+th, su=[su], yuk=lambda X, Z, H: H*ss(0.0, 0.35, Z)-0.010*np.exp(-(X/0.32)**2)*ss(0.4, 0.0, Z)+0.10*np.exp(-(np.abs(X)-1.30)**2/0.012)+0.10*np.exp(-(Z-2.92-dz)**2/0.012))
    T = 0.20; tn = lambda: T+r.uniform(-0.08, 0.12)
    # ağız çerçevesi: kalın dörtköşe direk ve başlık, üstünde yastık kiriş
    for sx in (-1, 1): kalas(A, (sx*1.075, -0.03, 0.115), (sx*1.055, 2.24, 0.105), 0.19, 0.17, 510+th+sx, ton=tn(), kir=lambda Q: 0.75*ss(0.5, 0.0, Q[:, 1])+0.22, nem=0.3, pah=0.016, dalga=0.010, ust=(0, 0, 1))
    kalas(A, (-1.30, 2.345, 0.115), (1.30, 2.335, 0.12), 0.205, 0.20, 513+th, ton=tn()+0.05, kir=0.25, nem=0.2, pah=0.018, dalga=0.012, egri=-0.012)
    for sx in (-1, 1): kama(A, (sx*0.86, 2.232, 0.20), (0, 0, -1), 0.16, 0.06, 0.045, 520+th+sx, 0.45); civi(A, (sx*1.06, 2.335, 0.222), (0, 0, 1), r, 0.017); civi(A, (sx*1.00, 2.375, 0.222), (0, 0, 1), r, 0.015)
    x = -1.18
    while x < 1.12: en = r.uniform(0.17, 0.26); tahta(A, (x+en/2, 2.42, 0.055+r.normal(0, 0.006)), (x+en/2+r.normal(0, 0.015), 3.36+r.uniform(-0.05, 0.22), 0.060), en, 0.030, 530+th+int(x*50), tn(), ust=(0, 0, 1)); x += en+r.uniform(0.008, 0.05)
    # köşe dikmeleri ve kuşaklar
    for sx in (-1, 1):
        kalas(A, (sx*1.09, -0.03, 2.70+dz), (sx*1.09, 5.55, 2.70+dz), 0.13, 0.13, 540+th+sx, ton=tn(), kir=lambda Q: 0.6*ss(0.5, 0, Q[:, 1])+0.25, pah=0.014, dalga=0.010, n=9, sade=True); kalas(A, (sx*1.09, 2.50, 0.14), (sx*1.09, 5.55, 0.14), 0.13, 0.13, 543+th+sx, ton=tn(), kir=0.25, pah=0.014, n=9, sade=True)
        for i, y in enumerate((1.18, 2.52, 3.90, 5.30)): kalas(A, (sx*1.095, y+r.normal(0, 0.02), 0.05 if i else 0.20), (sx*1.095, y+r.normal(0, 0.02), 2.86+dz), 0.12, 0.125, 550+th+i*3+sx, ton=tn(), kir=0.25, pah=0.014, dalga=0.010, n=8, sade=True)
        # kaplama tahtaları: kuşakların arkasında, dik; boşluklardan toprak görünür
        z = 0.14
        while z < 2.72+dz:
            en = r.uniform(0.15, 0.25)
            if r.random() < 0.90: tahta(A, (sx*1.178, r.uniform(0.0, 0.05), z+en/2), (sx*1.172, 2.44+r.uniform(-0.06, 0.12), z+en/2+r.normal(0, 0.015)), en, 0.028, 560+th+int(z*40)+sx*500, tn(), kir=lambda Q: 0.30+0.55*ss(0.55, 0.0, Q[:, 1]), nem=0.3, ust=(1, 0, 0), n=4)
            if r.random() < 0.8: tahta(A, (sx*1.178, 2.60, z+en/2), (sx*1.176, 5.35+r.uniform(-0.3, 0.1), z+en/2), en, 0.028, 760+th+int(z*40)+sx*500, tn(), ust=(1, 0, 0), n=2)
            z += en+r.uniform(0.012, 0.075)
    x = -1.1
    while x < 1.05: en = r.uniform(0.16, 0.25); tahta(A, (x+en/2, 0.02, 2.80+dz), (x+en/2, 2.46+r.uniform(-0.05, 0.12), 2.80+dz), en, 0.028, 960+th+int(x*40), tn(), kir=lambda Q: 0.30+0.5*ss(0.5, 0, Q[:, 1]), ust=(0, 0, 1)); tahta(A, (x+en/2, 2.60, 2.80+dz), (x+en/2, 5.3+r.uniform(-0.3, 0.1), 2.80+dz), en, 0.028, 1060+th+int(x*40), tn(), ust=(0, 0, 1), n=2); x += en+r.uniform(0.012, 0.07)
    for i, y in enumerate((1.18, 2.52, 3.90, 5.30)): kalas(A, (-1.16, y+0.06, 2.725+dz), (1.16, y+0.06, 2.725+dz), 0.12, 0.12, 570+th+i, ton=tn(), kir=0.25, pah=0.014, n=6, sade=True)
    # makara kirişi ve ağız kenarı
    tomruk(A, (-1.5, 5.52, 1.12), (1.5, 5.56, 1.12), 0.085, 0.08, 580+th, kabuk=0.0, ton=0.25, k=11, n=9)
    for z in (0.02, 2.86+dz): kalas(A, (-1.45, 5.62, z), (1.45, 5.62, z), 0.20, 0.13, 590+th+int(z), ton=0.25, n=6, sade=True, pah=0.016)
    # dipte moloz, talaş
    def dip():          # kişilerin bastığı yer (0,8; 0,6) ve (∓0,55; 2,75) temiz
        while True:
            x, z = r.choice([-1, 1])*r.uniform(0.86, 1.10), r.uniform(0.3, 2.6+dz)
            if min(np.hypot(x-0.8, z-0.6), np.hypot(abs(x)-0.55, z-2.75)) > 0.46: return x, z, 0.03
    tas_sac(A, r, dip, 26, 0.025, 0.12, 600+th)
    for i in range(yonga_n): yonga(A, (r.normal(0.3, 0.4), 0.014, r.uniform(0.3, 1.6)), r, 640+th+i, 0.72)
    for i in range(8):          # ağızdan sarkan kökler
        x, z = r.uniform(-1.1, 1.1), r.choice([0.10, 2.78+dz]); p = np.array([x, r.uniform(4.7, 5.4), z]); q = [p]; d = np.array([0, -1, 0.]); L = r.uniform(0.3, 0.9)
        for t in range(8): d = birim(d+r.normal(0, 0.28, 3)+np.array([0, -0.3, 0])); q.append(q[-1]+d*L/8)
        cubuk(A, np.array(q), 0.008*np.linspace(1, 0.2, 9), "kabuk", 5, ton=0.3)
    return A
from kit import yonga
@parca("kuyu")
def _ku(ad, orn): return kapanma(kuyu().dizi(), [kay_(K_.dilim(**K_.DIL["dilim_a"]).dizi(), (0, 0, 0))], 0.55, orn)


@parca("merdiven")
def _me(ad, orn):
    """dal ayaklı merdiven: basamaklar çentiğe oturur, sicimle bağlı. Kök ayak ucunun ortası; +x duvara yaslanır (4,9 m)"""
    A = Ag(); r = R(701); dx, H = 0.20, 4.95
    for s in (-1, 1): tomruk(A, (0, -0.02, s*0.225), (dx, H, s*0.20), 0.034, 0.028, 702+s, kabuk=0.35, ton=0.28, k=8, n=16, egri=0.03, kir=lambda Q: 0.7*ss(0.5, 0, Q[:, 1])+0.1, yontma=0.6)
    y = 0.30; i = 0
    while y < H-0.2:
        f = y/H*dx; w = 0.250; tomruk(A, (f-0.012, y+r.normal(0, 0.008), -w), (f-0.012, y+r.normal(0, 0.008), w), 0.019, 0.018, 710+i, kabuk=0.0, ton=0.42+r.uniform(-0.05, 0.1), k=7, n=4, egri=0.006, budak=1, kir=0.25)
        for s in (-1, 1):
            t = np.linspace(0, 3.0*2*np.pi, 26); c = np.array([f, y, s*0.222]); ip(A, c+np.stack([0.038*np.cos(t), (t/t[-1]-0.5)*0.050+0.014*np.sin(t*1.5), 0.037*np.sin(t)], -1), 0.0078, 1, adim=0.045) if y < 3.2 else None
        y += r.uniform(0.29, 0.33); i += 1
    return son(A, orn=orn, mes=0.25)


def sepet(A, t, tohum, R0=0.20, H=0.26, dolu=True):
    """örme söğüt sepet: dik çubuklar arasında dönüşümlü geçen yatay sıra; ağzı burma, iki kulp"""
    r = R(tohum); B = Ag(); nd = 14; sira = 12; a = np.linspace(0, 2*np.pi, nd*2+1); pr = lambda y: R0*(0.72+0.28*ss(0, 1, y/H)+0.03*np.sin(y/H*np.pi))
    for i in range(sira):
        y = 0.008+i*(H-0.016)/sira; f = 1 if i % 2 else -1; rr = pr(y)+0.0065*f*np.cos(a*nd/2); yol = np.stack([rr*np.cos(a), y+0.003*np.sin(a*3+i)+0*a, rr*np.sin(a)], -1); cubuk(B, yol, 0.0110, "kabuk" if r.random() < 0.3 else "kalas", 4, ton=r.uniform(0.3, 0.6), kapak=False, kir=0.25)
    for j in range(nd): b = j/nd*2*np.pi; ys = np.linspace(0, H+0.012, 5); cubuk(B, np.stack([pr(ys)*np.cos(b), ys, pr(ys)*np.sin(b)], -1), 0.0062, "kalas", 4, ton=0.4, kir=0.2)
    for f in (0, np.pi): yol = np.stack([(pr(H)+0.004+0.006*np.cos(a*12+f))*np.cos(a), H+0.008*np.sin(a*12+f)+0.006, (pr(H)+0.004+0.006*np.cos(a*12+f))*np.sin(a)], -1); cubuk(B, yol, 0.0085, "kalas", 5, ton=0.45, kapak=False)
    torna(B, [(0.0005, 0.006), (pr(0)*0.98, 0.006)], "kalas", 3, k=22, ton=0.3)
    for s in (-1, 1): t_ = np.linspace(0, np.pi, 9); cubuk(B, np.stack([s*(pr(H)+0.002)+0*t_, H-0.01+0.085*np.sin(t_), 0.07*np.cos(t_)], -1), 0.0095, "bez", 6, ton=0.35)
    if dolu:
        g = Gur(tohum); n = 9; q = np.linspace(0, 1, n)[:, None]; b = np.linspace(0, 2*np.pi, 25)[None]; X, Z = q*pr(H)*0.97*np.cos(b), q*pr(H)*0.97*np.sin(b); Y = H-0.03+0.10*(1-q**1.8)+0.016*g(np.stack([X, X*0, Z], -1), 11, 2); P = np.stack([X, Y, Z], -1); P[:, -1] = P[:, 0]; levha(B, P, None, 1.0, 1, 0.42, 0.2, ters=True, uv=np.stack([X, Z], -1))
        for i in range(9): w, rr = r.uniform(0, 6.28), R0*0.8*r.random(); b_ = r.uniform(0.03, 0.075); tas(B, (b_*1.3, b_*0.9, b_), tohum*7+i, (rr*np.cos(w), H-0.03+0.10*(1-(rr/R0)**1.8)+b_*0.2, rr*np.sin(w)), don(r.normal(size=3), r.uniform(0, 90)), ton=r.uniform(0.3, 0.6), kir=0.3, bol=3)
    A.ag(B, don((0, 1, 0), r.uniform(0, 360)), t); return A


@parca("makara")
def _mk2(ad, orn):
    """makara, halat ve yerde bekleyen dolu sepet. Kök sepetin altı (y 0); kiriş y 5,54"""
    A = Ag(); r = R(731); sepet(A, (0, 0.0, 0), 733); ip(A, [(0, 5.36, 0.06), (0.004, 3.0, 0.03), (-0.004, 1.2, 0.01), (0.0, 0.62, 0)], 0.0125, 1, adim=0.10)
    for s in (-1, 1): ip(A, [(0, 0.64, 0), (s*0.10, 0.50, 0.0), (s*0.185, 0.345, 0.0)], 0.010, 2, adim=0.05)
    t = np.linspace(0, 4*np.pi, 40); ip(A, np.stack([0.018*np.cos(t), 0.60+t/t[-1]*0.07, 0.018*np.sin(t)], -1), 0.009, 3, adim=0.05)
    ip(A, [(0, 5.36, -0.06), (0.06, 3.6, -0.16), (0.20, 1.6, -0.26), (0.235, 0.9, -0.30), (0.22, 0.35, -0.30), (0.16, 0.05, -0.28)], 0.0125, 4, adim=0.10); kan = np.linspace(0, 5.3*np.pi, 60); ip(A, np.stack([0.18+(0.10+0.012*np.sin(kan*0.7))*np.cos(kan), 0.018+kan/kan[-1]*0.055, -0.34+(0.10+0.012*np.sin(kan*0.7))*np.sin(kan)], -1), 0.0125, 5, adim=0.05)
    torna(A, [(0.0005, -0.028), (0.062, -0.028), (0.066, -0.024), (0.052, -0.010), (0.052, 0.010), (0.066, 0.024), (0.062, 0.028), (0.0005, 0.028)], "kalas", 9, k=18, ton=0.35, M=_yon((1, 0, 0)), t=(0, 5.37, 0))
    for s in (-1, 1): kalas(A, (s*0.042, 5.27, 0), (s*0.042, 5.62, 0), 0.085, 0.016, 740+s, ton=0.3, ust=(1, 0, 0), n=3, sade=True)
    return son(A, orn=orn, mes=0.25)


def kazma(A, t, M, tohum=1):
    B = Ag(); tomruk(B, (0, 0, 0), (0, 0.92, 0), 0.017, 0.020, 751+tohum, kabuk=0.0, ton=0.55, k=9, n=9, egri=0.008, kir=0.2, yontma=0.6); s = np.linspace(-1, 1, 13); kk = [np.array(kesit8(0.034*(1-0.55*abs(q)**1.6)+0.004, 0.040*(1-0.80*abs(q)**1.2)+0.004, 0.003)) for q in s]; supur(B, np.stack([s*0.27, 0.885-0.055*s*s, 0*s], -1), np.array(kk), "demir", 0.45, uc="ayni", kir=0.25); torna(B, [(0.0265, -0.032), (0.031, -0.028), (0.031, 0.028), (0.0265, 0.032)], "demir", 3, k=10, ton=0.4, t=(0, 0.885, 0)); A.ag(B, M, t); return A


def kurek(A, t, M, tohum=1):
    B = Ag(); tomruk(B, (0, 0.27, 0), (0, 1.28, 0), 0.016, 0.018, 761+tohum, kabuk=0.0, ton=0.5, k=9, n=9, egri=0.010, kir=0.2, yontma=0.5); u, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 10), indexing='ij'); W = 0.105*(1-0.30*ss(0.55, 0.0, v)*0-0.55*ss(0.35, 0.0, v)**1.5); X = u*W; Y = 0.30*v; Zz = 0.030*u*u+0.018*np.sin(v*np.pi); 
    for sg in (1, -1): P = np.stack([X, Y, Zz+0.0016*sg], -1); levha(B, P, None, KN["demir"], 1, 0.42, 0, 0.45*(1-v)+0.1, ters=sg < 0, uv=np.stack([X, Y], -1), bu=0.6)
    torna(B, [(0.019, 0.0), (0.024, 0.01), (0.022, 0.12), (0.019, 0.125)], "demir", 2, k=9, ton=0.4, t=(0, 0.255, 0.004)); A.ag(B, M, t); return A


@parca("aletler")
def _al(ad, orn):
    """duvara dayalı kazma ve kürek. Kök yerde; +x duvar (0,12 m ötede)"""
    A = Ag(); kazma(A, (0.0, 0.0, 0.10), don((0, 0, 1), -7)@don((1, 0, 0), 4)@don((0, 1, 0), 78)); kurek(A, (-0.02, 0.0, -0.16), don((0, 0, 1), -6)@don((1, 0, 0), -5)@don((0, 1, 0), -96)); return son(A, orn=orn, mes=0.2)
import odalar      # karşı oda, sorgu odası, sofra
import osm      # 21 ve 21o: kuyu, gedik, barut, sorgu odası, çöküntü
