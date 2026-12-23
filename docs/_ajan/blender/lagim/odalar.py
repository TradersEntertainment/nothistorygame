"""F3 lağım: karşı oda (10L), sorgu odası (21), sofra ve eşya. yerler.py bunu içe alır."""
import numpy as np, math
from geo import *
import kit as K_
from kit import parca, kama, civi, _yon, kay_, yonga
from yerler import R, hucre, cubuk, mum, son, levha, toprak_duvar, zemin, tahta, tas_sac, ip, sepet, kazma, kurek
import atlas


# ------------------------------------------------------------------ taş örgü
def blok(A, f, u0, u1, v0, v1, cik, tohum, ton, kat="tas", pah=0.012, kir=0.1, nem=0.1, bom=0.006):
    """tek taş ya da tuğla yüzü: kenarı derzin içine döner, köşesi kırık, yüzü hafif bombeli. f(u, v, w) → konum (w dışarı)"""
    r = R(tohum); L, H = u1-u0, v1-v0; p = min(pah, 0.3*min(L, H)); nu = 4 if L > 0.45 else (3 if L > 0.16 else 2); us = np.r_[0, p, np.linspace(p, L-p, nu)[1:-1], L-p, L]; vs = np.r_[0, p, [H/2] if H > 0.12 else [], H-p, H]; U, V = np.meshgrid(us, vs, indexing='ij'); W = np.full(U.shape, cik); W[[0, -1], :] = -0.030; W[:, [0, -1]] = -0.030; ic = np.zeros(U.shape, bool); ic[1:-1, 1:-1] = True; j = r.normal(0, 1, U.shape)
    W = np.where(ic, W+j*bom*0.6, W); 
    if W.shape[0] > 4 and W.shape[1] > 4: W[2:-2, 2:-2] += bom
    U2, V2 = U+u0+np.where(ic, r.normal(0, 0.22*p, U.shape), 0), V+v0+np.where(ic, r.normal(0, 0.22*p, U.shape), 0)
    if r.random() < 0.30: a, b = r.choice([1, -2]), r.choice([1, -2]); W[a, b] -= r.uniform(0.010, 0.025)          # kopuk köşe
    P = f(U2, V2, W); bu, bv = BOY[kat]; o = r.random(2); d = np.cross(P[1, 0]-P[0, 0], P[0, 1]-P[0, 0]); n = f(U2[:1, :1], V2[:1, :1], W[:1, :1]*0+1)-f(U2[:1, :1], V2[:1, :1], W[:1, :1]*0); ters = (d*n[0, 0]).sum() < 0
    # normal elle: pah dar kalır, taşın yüzü düz ışık alır (yumuşatınca kenarın eğimi bütün yüze yayılıp taşın yarısını karartıyordu)
    um, vm = np.full((1, 1), (u0+u1)/2), np.full((1, 1), (v0+v1)/2); z0 = np.zeros((1, 1)); fk = lambda a, b, c: f(um+a, vm+b, z0+c)[0, 0]; eu, ev, en_ = birim(fk(1e-3, 0, 0)-fk(-1e-3, 0, 0)), birim(fk(0, 1e-3, 0)-fk(0, -1e-3, 0)), birim(fk(0, 0, 1)-fk(0, 0, 0)); tu, tv = r.normal(0, 0.05, U.shape), r.normal(0, 0.05, U.shape)
    for k_, g_ in ((0, 1.6), (1, 0.28)): tu[k_, :] -= g_; tu[-1-k_, :] += g_; tv[:, k_] -= g_; tv[:, -1-k_] += g_
    N = birim(en_+tu[..., None]*eu+tv[..., None]*ev)
    A.ekle(P.reshape(-1, 3), izgara(*U.shape, ters), np.stack([(U2/bu+o[0]).ravel(), (V2/bv+o[1]).ravel()], -1), kat, ton, nem, kir, N=N.reshape(-1, 3), ad="orgu"); return A


def orgu(A, f, L, H, siralar, tohum, bos=None, kir=0.12, nem=0.1, v0=0.0):
    """sıralar: ('t'|'g', yükseklik). t: taş sırası (boyları farklı bloklar), g: tuğla sırası. bos(u, v) → True: açıklık"""
    r = R(tohum); v = v0; k = 0
    for tur, h in siralar:
        if v >= H-0.02: break
        h = min(h, H-v); derz = 0.016 if tur == "t" else 0.030; u = -r.uniform(0, 0.3)
        while u < L:
            b = r.uniform(0.26, 0.68) if tur == "t" else r.uniform(0.30, 0.36); a0, a1 = max(u, 0), min(u+b-derz, L); u += b; k += 1
            if a1-a0 < 0.06: continue
            if bos is not None:
                q = [bos(x, v+h/2) for x in np.linspace(a0, a1, 7)]
                if all(q): continue
                if any(q): x = np.linspace(a0, a1, 7)[~np.array(q)]; a0, a1 = x.min(), x.max()
                if a1-a0 < 0.05: continue
            blok(A, f, a0, a1, v+derz*0.4, v+h-derz*0.6, r.uniform(-0.004, 0.026) if tur == "t" else r.uniform(-0.012, 0.012), tohum*1000+k, r.uniform(0.28, 0.72) if tur == "t" else r.uniform(0.96, 0.999), pah=0.018 if tur == "t" else 0.006, kir=kir+(0.5 if v < 0.25 else 0)+0.25*r.random(), nem=nem+0.25*r.random()*(v < 0.9), bom=0.010 if tur == "t" else 0.004)
        v += h
    # harç: taşların 2 cm gerisinde, kireçli, pürüzlü
    g = Gur(tohum); nu, nv = int(L/0.22)+2, int((H-v0)/0.22)+2; U, V = np.meshgrid(np.linspace(0, L, nu), np.linspace(v0, H, nv), indexing='ij'); W = -0.014+0.006*g(np.stack([U, V, U*0], -1), 3.0, 2); P = f(U, V, W); F = izgara(nu, nv)
    if bos is not None: m = np.array([[bos(a, b) for b in V[0]] for a in U[:, 0]]).ravel(); F = F[~m[F].all(1)]
    fn = np.cross(P.reshape(-1, 3)[F[0, 1]]-P.reshape(-1, 3)[F[0, 0]], P.reshape(-1, 3)[F[0, 2]]-P.reshape(-1, 3)[F[0, 0]]); n = f(U[:1, :1], V[:1, :1], W[:1, :1]*0+1)-f(U[:1, :1], V[:1, :1], W[:1, :1]*0); F = F[:, ::-1] if (fn*n[0, 0]).sum() < 0 else F
    A.ekle(P.reshape(-1, 3), F, np.stack([U.ravel()/1.3, V.ravel()/1.3], -1), "tas", 0.80, 0.1, 0.35, ad="harc"); return A


def duz(o, e, n):
    """düzlem haritası: o başlangıç (x, y, z), e boyunca yön (x, z), n içeri normal"""
    o, e, n = np.array(o, float), np.array([e[0], 0, e[1]], float), np.array([n[0], 0, n[1]], float); return lambda u, v, w: o+u[..., None]*e+v[..., None]*np.array([0, 1., 0])+w[..., None]*n


def arka(A, X, Z, H, m=0.55, kenar="arka on sol sag"):
    """duvarların ardına kapalı toprak levha: köşe aralığından boşluk görünmesin"""
    for ad, (p0, p1) in dict(arka=((-X-m, -Z), (X+m, -Z)), on=((X+m, Z), (-X-m, Z)), sag=((X, -Z-m), (X, Z+m)), sol=((-X, Z+m), (-X, -Z-m))).items():
        if ad not in kenar.split(): continue
        U, V = np.meshgrid(np.linspace(0, 1, 5), np.linspace(-0.1, H, 4), indexing='ij'); P = np.stack([p0[0]+(p1[0]-p0[0])*U, V, p0[1]+(p1[1]-p0[1])*U], -1); levha(A, P, None, 0.8, 1, 0.30, 0.3, uv=np.stack([U*7, V], -1), ters=False, ad="arka")
    return A


def kemer(A, c, r0, r1, z0, z1, a0, a1, n, tohum, tas_uc=2):
    """tuğla kemer: ışınsal örgü (alın yüzü +z'de, karın yüzü altta). c = (x, y) merkez"""
    r = R(tohum); a = np.linspace(a0, a1, n+1); da = a[1]-a[0]
    alin = lambda u, v, w: np.stack([c[0]+v*np.cos(u), c[1]+v*np.sin(u), z1+w], -1); karin = lambda u, v, w: np.stack([c[0]+(r0-w)*np.cos(u), c[1]+(r0-w)*np.sin(u), v], -1)
    for i in range(n):
        ts = i < tas_uc or i >= n-tas_uc; t = r.uniform(0.35, 0.6) if ts else r.uniform(0.96, 0.999); g = 0.010/r0; ck = r.uniform(-0.004, 0.014)
        for f, b in ((alin, (r0-0.004, r1+r.uniform(-0.015, 0.015))), (karin, (z0, z1+0.004))):
            u0, u1 = a[i]+g/2, a[i+1]-g/2; U, V = np.meshgrid(np.r_[u0, u0+0.18*(u1-u0), u1-0.18*(u1-u0), u1], np.r_[b[0], b[0]+0.012, (b[0]+b[1])/2, b[1]-0.012, b[1]], indexing='ij'); W = np.full(U.shape, ck)+r.normal(0, 0.0025, U.shape); W[[0, -1], :] = -0.022; W[:, [0, -1]] = ck-0.010; P = f(U, V, W); F = izgara(*U.shape); d = np.cross(P[1, 0]-P[0, 0], P[0, 1]-P[0, 0]); nn = f(U[:1, :1], V[:1, :1], W[:1, :1]*0+1)-f(U[:1, :1], V[:1, :1], W[:1, :1]*0); F = F[:, ::-1] if (d*nn[0, 0]).sum() < 0 else F
            o = r.random(2); A.ekle(P.reshape(-1, 3), F, np.stack([(U*r0/1.2+o[0]).ravel(), (V/1.2+o[1]).ravel()], -1), "tas", t, 0.1, 0.10+0.2*r.random(), ad="kemer")
    # derz dolgusu
    m = max(12, n); ub = np.linspace(a0, a1, m); U, V = np.meshgrid(ub, [r0-0.0, r1], indexing='ij'); P = alin(U, V, U*0-0.012); F = izgara(m, 2); d = np.cross(P[1, 0]-P[0, 0], P[0, 1]-P[0, 0]); A.ekle(P.reshape(-1, 3), F[:, ::-1] if d[2] < 0 else F, np.stack([U.ravel()*r0/1.3, V.ravel()/1.3], -1), "tas", 0.8, 0.1, 0.3)
    U, V = np.meshgrid(ub, [z0, z1], indexing='ij'); P = karin(U, V, U*0-0.012); F = izgara(m, 2); d = np.cross(P[1, 0]-P[0, 0], P[0, 1]-P[0, 0]); ic = np.array([c[0], c[1], 0])-P[0, 0]; A.ekle(P.reshape(-1, 3), F[:, ::-1] if d@(ic*np.array([1, 1, 0])) < 0 else F, np.stack([U.ravel()*r0/1.3, V.ravel()/1.3], -1), "tas", 0.8, 0.1, 0.3); return A


def tavan(A, x0, x1, z0, z1, y, adim, tohum, der=0.06):
    g = Gur(tohum); nx, nz = int((x1-x0)/adim)+2, int((z1-z0)/adim)+2; X, Z = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(z0, z1, nz), indexing='ij'); P0 = np.stack([X, X*0+y, Z], -1); Y = y+der*g(P0, 0.9, 2)+0.5*der*g(P0+5, 2.7, 2); k = 0.55*ss(0.0, 0.7, g(P0+31, 1.1, 2)+0.2)
    levha(A, np.stack([X, Y, Z], -1), None, k, tohum, 0.44+0.12*g(P0+3, 0.8, 2), 0.25+0.4*ss(0.2, 0.6, g(P0+9, 1.0, 2)), ters=False, uv=np.stack([X, Z], -1), ad="tavan"); return A


# ------------------------------------------------------------------ 10L karşı oda. Kök oda merkezi (0; 0; −15,6). Tünel ağzı z +1,6
def karsi():
    r = R(801); A = Ag(); X, ZA, ZO, H = 2.36, -2.33, 1.62, 2.66
    zemin(A, -2.5, 2.5, -2.5, 1.66, 0.105, 802, su=[(1.15, 0.35, 0.42, 0.28), (-0.55, -0.75, 0.30, 0.22)], yuk=lambda a, b, h: h*ss(1.62, 1.3, b)-0.010*np.exp(-(a/0.32)**2)*ss(1.3, 1.62, b)+0.09*np.exp(-(np.abs(a)-2.42)**2/0.015)+0.07*np.exp(-(b+2.42)**2/0.015))
    # sol duvar toprak; sağ ve arka duvar surun temeli
    toprak_duvar(A, (-X, ZO), (-X, ZA), 0, 2.8, 0.14, 803, kose=0.06)
    sira = [("t", 0.40), ("t", 0.33), ("t", 0.30)]+[("g", 0.075)]*4+[("t", 0.31), ("t", 0.27)]+[("g", 0.075)]*4+[("t", 0.30), ("t", 0.3), ("t", 0.3)]
    bos = lambda u, v: (abs(u-X) < 0.86 and v < 1.12) or (np.hypot(u-X, v-1.12) < 0.93 and v >= 1.12)
    orgu(A, duz((-X, 0, ZA), (1, 0), (0, 1)), 2*X, 2.8, sira, 805, bos=bos); orgu(A, duz((X, 0, ZO), (0, -1), (-1, 0)), ZO-ZA, 2.8, sira, 806)
    kemer(A, (0, 1.12), 0.86, 1.09, ZA-0.34, ZA+0.030, 0, np.pi, 27, 807, tas_uc=0)
    # niş: yan söveler, arka dolgu (moloz taş ve toprak)
    for s in (-1, 1): orgu(A, duz((s*0.86, 0, ZA if s < 0 else ZA-0.36), (0, -1) if s < 0 else (0, 1), (-s, 0)), 0.36, 1.12, [("t", 0.28)]*4, 808+s)
    g = Gur(809); U, V = np.meshgrid(np.linspace(-0.95, 0.95, 15), np.linspace(0, 2.1, 16), indexing='ij'); P = np.stack([U, V, ZA-0.34+0.05*g(np.stack([U, V, U*0], -1), 2, 2)+0.22*ss(0.9, 0.0, V)*(1+0.4*g(np.stack([U, V, U*0+3], -1), 2.2, 2))], -1); levha(A, P, None, 0.8, 1, 0.40, 0.45, uv=np.stack([U, V], -1), ters=False)
    for i in range(20): u, v = r.uniform(-0.8, 0.8), r.uniform(0.05, 1.5)*r.random()**0.6; b = r.uniform(0.08, 0.24); tas(A, (b*1.3, b*0.8, b), 8100+i, (u, v, ZA-0.33+0.22*ss(0.9, 0, v)), don(r.normal(size=3), r.uniform(-25, 25)), ton=r.uniform(0.25, 0.6), kir=lambda Q, v=v: 0.3+0.5*ss(0.25, 0.0, Q[:, 1]), bol=3, kup=0.5)
    # payanda ayakları ve basık kaburga kemeri: tavanı ortadan taşır
    zk = -0.62
    for s in (-1, 1):
        f1 = duz((s*X, 0, zk+0.22), (-s, 0), (0, 1)); f2 = duz((s*(X-0.36), 0, zk+0.22 if s > 0 else zk-0.22), (0, -1) if s > 0 else (0, 1), (-s, 0)); f3 = duz((s*X, 0, zk-0.22), (-s, 0), (0, -1)); sr = [("t", 0.34), ("t", 0.30)]+[("g", 0.075)]*2+[("t", 0.32), ("t", 0.27), ("t", 0.25), ("t", 0.2)]
        orgu(A, f1, 0.36, 1.62, sr, 820+s); orgu(A, f2, 0.44, 1.62, sr, 823+s); orgu(A, f3, 0.36, 1.62, sr, 826+s)
        kalas(A, (s*(X-0.155), 0, zk), (s*(X-0.155), 1.62, zk), 0.40, 0.375, 819+s, ton=0.10, kir=0.45, kat="tas", pah=0.02, dalga=0.0, n=4, ust=(1, 0, 0))
        kalas(A, (s*(X+0.02), 1.655, zk), (s*(X-0.43), 1.655, zk), 0.52, 0.075, 829+s, ton=0.5, kat="tas", pah=0.014, dalga=0.006, n=5, uc_ton=0.4)
    yr = 2.36; a = math.asin(2.0/yr); kemer(A, (0, 2.62-yr-0.0), yr, yr+0.26, zk-0.20, zk+0.20, np.pi/2-a, np.pi/2+a, 46, 830, tas_uc=3)
    U, V = np.meshgrid(np.linspace(-X, X, 25), np.linspace(0, 1, 5), indexing='ij'); yk = 2.62-yr+np.sqrt(np.maximum((yr+0.24)**2-U*U, 0.01))
    for sg in (1, -1): P = np.stack([U, np.minimum(yk, 2.9)*(1-V)+2.95*V, U*0+zk+sg*(0.19-0.02*V)], -1); levha(A, P, None, KN["tas"], 1, 0.7, 0.15, 0.5, uv=np.stack([U, V*0.3], -1), bu=1.2, ters=sg < 0)
    arka(A, X+0.07, 2.75, 3.0, kenar="arka sag sol")
    # tavan: önde kirişli ve tahtalı, arkada çıplak toprak
    tavan(A, -2.5, 2.5, -2.5, 1.66, 2.80, 0.17, 840)
    for i, z in enumerate((0.18, 1.12)): tomruk(A, (-2.45, 2.60, z), (2.45, 2.62, z+0.03), 0.095, 0.085, 841+i, kabuk=0.35, ton=0.25, k=10, n=14, egri=0.03, budak=2)
    x = -2.3
    while x < 2.2: en = r.uniform(0.18, 0.28); tahta(A, (x+en/2, 2.715, -0.30+r.uniform(-0.1, 0.1)), (x+en/2+r.normal(0, 0.03), 2.715, 1.55), en, 0.03, 850+int(x*30), 0.22+r.uniform(-0.08, 0.1), n=3); x += en+r.uniform(0.02, 0.12)
    for s in (-1, 1): tomruk(A, (s*2.20, -0.02, 0.20), (s*2.18, 2.53, 0.19), 0.088, 0.08, 870+s, kabuk=0.6, ton=0.25, k=11, n=12, kir=lambda Q: 0.75*ss(0.4, 0, Q[:, 1])+0.15); tomruk(A, (s*2.20, -0.02, 1.12), (s*2.18, 2.53, 1.13), 0.085, 0.08, 873+s, kabuk=0.6, ton=0.25, k=11, n=12, kir=lambda Q: 0.75*ss(0.4, 0, Q[:, 1])+0.15)
    # ön duvar (tünel ağzının çevresi) ve kırık kenarın taşları
    K = K_.KES; us = np.flatnonzero(K[:, 1] > 0.02); ic = K[us]; ic = ic[np.argsort(np.arctan2(ic[:, 1]-1.2, ic[:, 0])%(2*np.pi) if False else np.arange(len(ic)))]; n = len(ic); t = np.linspace(0, 1, n); s_ = t*3; dis = np.stack([np.interp(s_, [0, 1, 2, 3], [2.5, 2.5, -2.5, -2.5]), np.interp(s_, [0, 1, 2, 3], [0, 2.9, 2.9, 0])], -1); gk = Gur(880); dn = birim(ic-np.array([0, 1.2])); ro = np.array([-0.012, 0.0, 0.030, 0.085, 0.17]); zo = np.array([0.03, -0.02, -0.10, -0.16, -0.18]); hal = [np.concatenate([ic+dn*(o_+ss(0, 0.05, o_)*0.075*gk(np.concatenate([ic*1.6, ic[:, :1]*0+o_], -1), 1.4, 3)[:, None]), np.full((n, 1), ZO+z_)], -1) for o_, z_ in zip(ro, zo)]; q = np.linspace(0, 1, 6)[1:, None, None]; e5 = hal[-1][None]; P2 = np.concatenate([e5[..., :2]*(1-q)+dis[None]*q, np.full((5, n, 1), ZO-0.18)], -1); P = np.concatenate([np.stack(hal), P2]); P[2:, :, 2] += -0.05*np.abs(gk(P[2:], 1.6, 2))+0.03*gk(P[2:], 4.5, 2); P[..., 1] = np.maximum(P[..., 1], -0.02); levha(A, P, None, 0.7, 1, K_.tabaka(P[..., 0], P[..., 1], P[..., 2]*0, Gur(900)), 0.2, uv=np.stack([np.broadcast_to(np.r_[0, np.cumsum(np.linalg.norm(np.diff(ic, axis=0), axis=1))], P.shape[:2]), np.cumsum(np.r_[np.zeros((1, n)), np.linalg.norm(np.diff(P, axis=0), axis=-1)], 0)], -1), ters=True)
    ob = [r.integers(n) for _ in range(9)]       # kırık kenar: öbek öbek kalmış taş ve tuğla, araları çıplak toprak
    for i in range(30):
        j = int(np.clip(ob[i % 9]+r.normal(0, 1.6), 0, n-1)); p = ic[j]; b = (0.07+0.24*r.random()**1.6)*(1 if p[1] < 1.7 else 0.5); tg = r.random() < 0.4; d = p-np.array([0, 1.2]); d = d/np.linalg.norm(d); o = p+d*(0.05+b*(0.80 if tg else r.uniform(0.46, 0.60)))
        if p[1] < 0.15: continue
        tas(A, (b*1.4, min(b*0.4, 0.05) if tg else b*0.85, b*1.2), 8900+i, (o[0], o[1], ZO-r.uniform(0.02, 0.15)), don((0, 0, 1), r.normal(0, 12))@don((0, 1, 0), r.uniform(-60, 60)), ton=0.97 if tg else r.uniform(0.25, 0.6), kir=0.35+0.4*r.random(), bol=5 if b > 0.17 else 3, kup=0.8 if tg else 0.0, yuz=10, gur=0.04, yum=0.05 if tg else 0.065)
    tas_sac(A, r, lambda: (r.choice([-1, 1])*r.uniform(1.0, 2.1), r.uniform(0.7, 1.55), 0.02), 22, 0.05, 0.22, 890, tugla=0.35); tas_sac(A, r, lambda: (r.uniform(-2.2, 2.2), r.uniform(-2.2, 1.0), 0.005), 20, 0.02, 0.07, 891, tugla=0.3)
    for i, (x0, en) in enumerate(((-0.17, 0.23), (0.10, 0.22))): kalas(A, (x0, 0.012, 1.60), (x0+0.03, 0.010, -0.9-0.25*i), en, 0.04, 895+i, ton=0.3, kir=lambda Q: 0.45+0.5*ss(0.02, 0, Q[:, 1]), nem=0.35, pah=0.01, dalga=0.01)
    return A


@parca("karsi")
def _ka(ad, orn): return kapanma(karsi().dizi(), [esya_().dizi()], 0.6, orn)      # eşyanın dibi zeminde kararır


def su_kase(A, t, r0, tohum, ton=0.45):
    """dinleme kâsesi: ağzına dek su dolu geniş toprak kap"""
    B = Ag(); h = r0*0.62; torna(B, [(0.0005, 0), (r0*0.48, 0), (r0*0.50, 0.008), (r0*0.80, h*0.42), (r0*0.97, h*0.80), (r0*1.03, h), (r0*1.0, h+0.009), (r0*0.92, h+0.004), (r0*0.86, h*0.66), (r0*0.80, h*0.52)], "kil", tohum, k=22, ton=ton, boz=0.015); a = np.linspace(0, 2*np.pi, 23); hal = np.linspace(0, 1, 6)[:, None]; P = np.stack([hal*r0*0.862*np.cos(a), 0*hal+h*0.66+0.0022*np.sin(hal*26)*(1-hal)+0*a, hal*r0*0.862*np.sin(a)], -1); levha(B, P, None, "kil", 1, 0.62, 0.74, ters=True, uv=np.stack([P[..., 0], P[..., 2]], -1)); A.ag(B, don((0, 1, 0), tohum*77), t); return A


def masa_kaba(A, t, L, W, H, tohum, M=None, ton=0.35):
    """kaba tahta masa: üç tabla tahtası, çatma ayak, kuşak, ağaç çivi"""
    B = Ag(); r = R(tohum); z = -W/2; n = 3
    for i in range(n): en = W/n+r.uniform(-0.02, 0.02); kalas(B, (-L/2+r.uniform(-0.02, 0.02), H-0.02+r.normal(0, 0.002), z+en/2), (L/2+r.uniform(-0.02, 0.02), H-0.02+r.normal(0, 0.002), z+en/2+r.normal(0, 0.004)), en-0.006, 0.040, tohum*3+i, ton=ton+r.uniform(-0.07, 0.07), kir=0.08, pah=0.008, dalga=0.005, uc_ton=0.4); z += W/n
    for s in (-1, 1):
        kalas(B, (s*(L/2-0.13), H-0.062, -W/2+0.03), (s*(L/2-0.13), H-0.062, W/2-0.03), 0.07, 0.045, tohum*5+s, ton=ton-0.05, n=5, sade=True)
        for q in (-1, 1): kalas(B, (s*(L/2-0.10), 0.0, q*(W/2-0.02)), (s*(L/2-0.14), H-0.045, q*(W/2-0.10)), 0.062, 0.062, tohum*7+s*2+q, ton=ton-0.05, kir=lambda Q: 0.6*ss(0.2, 0, Q[:, 1])+0.05, n=5, sade=True, pah=0.010, ust=(0, 0, 1))
        kalas(B, (s*(L/2-0.11), 0.20, -W/2+0.02), (s*(L/2-0.11), 0.20, W/2-0.02), 0.045, 0.045, tohum*9+s, ton=ton-0.05, n=4, sade=True)
    kalas(B, (-L/2+0.10, 0.21, 0), (L/2-0.10, 0.21, 0), 0.05, 0.04, tohum*11, ton=ton-0.03, n=6, sade=True)
    for s in (-1, 1):
        for i in range(3): q = Ag(); torna(q, [(0.011, 0), (0.0105, 0.004), (0.0005, 0.0045)], "kalas", i, k=7, ton=0.15); B.ag(q, t=(s*(L/2-0.13)+r.normal(0, 0.005), H+0.0005, -W/2+W/3*(i+0.5)))
    A.ag(B, np.eye(3) if M is None else M, t); return A


def tabure(A, t, H, tohum, M=None, ton=0.38):
    B = Ag(); r = R(tohum); torna(B, [(0.0005, H-0.042), (0.150, H-0.042), (0.163, H-0.034), (0.165, H-0.012), (0.156, H-0.001), (0.09, H-0.004), (0.0005, H-0.007)], "kalas", tohum, k=22, ton=ton, boz=0.03)
    for i in range(3): a = i*2.094+0.4; tomruk(B, (0.20*np.cos(a), 0, 0.20*np.sin(a)), (0.10*np.cos(a), H-0.03, 0.10*np.sin(a)), 0.022, 0.026, tohum*3+i, kabuk=0.0, ton=ton-0.04, k=8, n=5, egri=0.004, budak=1, kir=lambda Q: 0.5*ss(0.12, 0, Q[:, 1]), yontma=1.0)
    A.ag(B, np.eye(3) if M is None else M, t); return A


def testi(A, t, tohum, o=1.0, ton=0.45, M=None):
    B = Ag(); torna(B, [(0.0005, 0), (0.052, 0), (0.056, 0.004), (0.082, 0.050), (0.092, 0.098), (0.080, 0.150), (0.048, 0.190), (0.030, 0.212), (0.029, 0.238), (0.039, 0.252), (0.036, 0.256), (0.025, 0.240), (0.024, 0.205)], "kil", tohum, k=20, ton=ton, boz=0.02); cubuk(B, [(0.031, 0.236, 0), (0.066, 0.238, 0), (0.092, 0.205, 0), (0.094, 0.160, 0), (0.078, 0.140, 0)], [0.009, 0.010, 0.0095, 0.009, 0.011], "kil", 7, ton=ton); A.ag(B, np.eye(3) if M is None else M, t, olc=o); return A


def kagit(A, t, L, W, hucre_, tohum, aci=0.0, kivrim=0.018, uclar=True):
    """elde kıvrılmış kâğıt: köşeleri kalkık, kat yerinde kırık; iki yüzlü. hucre_: atlas (u0, v0, u1, v1)"""
    r = R(tohum); g = Gur(tohum); n, m = 13, 10; U, V = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'); X, Z = (U-0.5)*L, (V-0.5)*W; Y = 0.0035+0.004*np.abs(g(np.stack([X, X*0, Z], -1), 7, 2))+0.0035*(np.exp(-((U-0.335)/0.03)**2)+np.exp(-((U-0.668)/0.03)**2))
    if uclar: Y = Y+kivrim*(ss(0.80, 1.0, U)**2+0.8*ss(0.16, 0.0, U)**2)+kivrim*0.9*ss(1.35, 1.95, U+V)
    u0, v0, u1, v1 = hucre_; UV = np.stack([u0+(u1-u0)*(0.02+0.96*U), v0+(v1-v0)*(0.02+0.96*V)], -1); B = Ag()
    for sg in (1, -1): P = np.stack([X, Y+0.0006*sg, Z], -1).reshape(-1, 3); B.ekle(P, izgara(n, m, sg > 0), UV.reshape(-1, 2), "atlas", 0.5, 0, 0, ad="kagit")
    A.ag(B, don((0, 1, 0), aci), t); return A
HARITA, YAZI = (0.5, 0.5, 1.0, 1.0), (0.0, 0.5, 0.5, 1.0)


def esya_():
    """karşı odanın eşyası (kök oda merkezi): masa, harita, kâseler, tabure, sepet, halat, alet"""
    A = Ag(); r = R(901); M = don((0, 1, 0), 58); t = np.array([-1.62, 0, 0.02]); masa_kaba(A, t, 1.10, 0.56, 0.74, 902, M); y = lambda x, z, h=0.742: tuple(M@np.array([x, h, z])+t)
    kagit(A, y(-0.14, 0.02), 0.58, 0.44, HARITA, 903, 58-6); kagit(A, y(0.33, 0.12, 0.742), 0.22, 0.30, YAZI, 904, 58+24); tas(A, (0.07, 0.04, 0.055), 905, y(-0.40, 0.17, 0.765), ton=0.5, bol=4); testi(A, y(0.44, -0.16), 906, 0.85)
    B = Ag()     # pergel
    for s in (-1, 1): cubuk(B, [(0, 0.012, 0), (s*0.045, 0.008, 0.085), (s*0.058, 0.004, 0.13)], [0.0045, 0.004, 0.0012], "demir", 5, ton=0.6)
    torna(B, [(0.0005, 0.004), (0.010, 0.006), (0.010, 0.018), (0.0005, 0.020)], "demir", 1, k=8, ton=0.65); A.ag(B, don((0, 1, 0), 20), y(-0.05, -0.02, 0.752)); tabure(A, (-1.02, 0, -0.42), 0.44, 907)
    for x, z, r0, i in ((-1.55, -1.62, 0.17, 1), (-0.98, -1.95, 0.145, 2), (1.62, -0.28, 0.19, 3), (0.78, 0.62, 0.155, 5)): su_kase(A, (x, 0.012, z), r0, 910+i, ton=r.uniform(0.35, 0.55))
    sepet(A, (1.85, 0.0, 0.70), 920, 0.21, 0.28); kan = np.linspace(0, 7*np.pi, 70); ip(A, np.stack([-1.95+(0.17+0.014*np.sin(kan*0.8))*np.cos(kan), 0.03+kan/kan[-1]*0.085, 0.86+(0.17+0.014*np.sin(kan*0.8))*np.sin(kan)], -1), 0.014, 1, adim=0.06)
    kazma(A, (2.10, 0, -0.10), don((0, 0, 1), -9)@don((0, 1, 0), 80)); kurek(A, (2.02, 0, 0.36), don((0, 0, 1), -8)@don((1, 0, 0), 4)@don((0, 1, 0), -90))
    return A


@parca("karsi_esya")
def _ke(ad, orn): return kapanma(esya_().dizi(), [karsi().dizi()], 0.30, orn)


@parca("asma_kandil")
def _as(ad, orn):
    """zincirle asılı demir kandil: üç kollu tabla üstünde üç yağ çanağı. Kök zincirin tavana bağlandığı yer; alevler y −0,585 (r 0,115; açılar 90, 210, 330)"""
    A = Ag(); 
    for i in range(9): B = Ag(); a = np.linspace(0, 2*np.pi, 9); cubuk(B, np.stack([0.009*np.cos(a), 0.021*np.sin(a), 0*a], -1), 0.0030, "demir", 5, ton=0.4, kapak=False); A.ag(B, don((0, 1, 0), 90*(i % 2)+8*i), (0, -0.018-i*0.036, 0))
    for i in range(3): a = np.pi/2+i*2*np.pi/3; e = np.array([np.cos(a), 0, np.sin(a)]); cubuk(A, [(0, -0.335, 0), tuple(e*0.03+np.array([0, -0.40, 0])), tuple(e*0.10+np.array([0, -0.55, 0])), tuple(e*0.115+np.array([0, -0.622, 0]))], 0.0036, "demir", 5, ton=0.4); torna(A, [(0.0005, -0.004), (0.024, -0.002), (0.036, 0.014), (0.038, 0.024), (0.035, 0.024), (0.030, 0.016), (0.0005, 0.013)], "demir", i, k=12, ton=0.42, t=tuple(e*0.115+np.array([0, -0.625, 0]))); cubuk(A, [tuple(e*0.128+np.array([0, -0.610, 0])), tuple(e*0.140+np.array([0, -0.592, 0]))], 0.003, "bez", 5, ton=0.1)
    a = np.linspace(0, 2*np.pi, 19); cubuk(A, np.stack([0.115*np.cos(a), 0*a-0.600, 0.115*np.sin(a)], -1), 0.0042, "demir", 5, ton=0.4, kapak=False); return son(A, orn=orn, mes=0.12)


# ------------------------------------------------------------------ sofra. Kök bezin ortası, yerde
def somun(A, t, r0, h, tohum, eksik=80, M=None):
    """yuvarlak somun; eksik derece kadarı koparılmış, içi görünür"""
    g = Gur(tohum); n, m = 9, 25; a0 = np.radians(eksik) if eksik else 0; th = np.linspace(a0, 2*np.pi, m); q = np.linspace(0, 1, n)[:, None]; e = np.sin(q*np.pi/2); rr = r0*e*(1+0.05*g(np.stack([e*np.cos(th), e*np.sin(th), 0*e+0*th], -1), 1.3, 2)); yy = h*np.cos(q*np.pi/2)**0.75*(1+0.10*g(np.stack([e*np.cos(th)*2, e*np.sin(th)*2, 0*e+0*th+5], -1), 1.6, 2)); P = np.stack([rr*np.cos(th), yy+0.004, rr*np.sin(th)], -1); B = Ag(); U = np.stack([(0.5+0.47*e*np.cos(th)), (0.5+0.47*e*np.sin(th))], -1)*0.25; B.ekle(P.reshape(-1, 3), izgara(n, m, True), U.reshape(-1, 2), "atlas", 0.5, 0, 0)
    alt = np.concatenate([P[-1], [[0, 0.004, 0]]]); B.ekle(alt, [(i, i+1, m) for i in range(m-1)], np.concatenate([U[-1], [[0.125, 0.125]]]), "atlas", 0.4)
    if eksik:
        for s, j in ((1, 0), (-1, -1)):
            k = 6; q2 = np.linspace(0, 1, k)[:, None]; C = P[:, j][None]*(1-q2[..., None])+(P[:, j]*np.array([1, 0, 1])+np.array([0, 0.004, 0]))[None]*q2[..., None]; nn = np.array([-np.sin(th[j]), 0, np.cos(th[j])])*(-1 if j == 0 else 1); C = C+nn*(0.010*g(C*9, 6.0, 2)+0.004)[..., None]*ss(0, 0.2, q2[..., None])*(np.linspace(0, 1, n)[None, :, None] < 0.99); u = np.stack([0.25+0.25*(0.05+0.9*np.broadcast_to(np.linspace(0, 1, n), (k, n))), 0.25*(0.05+0.9*np.broadcast_to(q2, (k, n)))], -1); F = izgara(k, n); fn = np.cross(C.reshape(-1, 3)[F[:, 1]]-C.reshape(-1, 3)[F[:, 0]], C.reshape(-1, 3)[F[:, 2]]-C.reshape(-1, 3)[F[:, 0]]).sum(0); B.ekle(C.reshape(-1, 3), F if fn@nn > 0 else F[:, ::-1], u.reshape(-1, 2), "atlas", 0.5)
    A.ag(B, np.eye(3) if M is None else M, t); return A


def parca_ekmek(A, t, b, tohum, M=None):
    """koparılmış parça: bir yüzü kabuk, öbürü pürüzlü iç"""
    B = Ag(); tas(B, (b*1.3, b*0.75, b), tohum, ton=0.5, bol=6, yuz=8, yum=0.22, gur=0.12); D = B.dizi(); u = (D["p"][:, [0, 2]]/np.abs(D["p"]).max()*0.42+0.5); ic = D["n"][:, 1]+0.35*D["n"][:, 0] < 0.25; D["uv"] = np.where(ic[:, None], np.array([0.25, 0])+0.25*u, 0.25*u); D["uv2"][:, 0] = KN["atlas"]; D["uv2"][:, 1] = 0.5; f = D["f"]; f = f[(ic[f].sum(1) % 3) == 0] if False else f; B2 = Ag(); m = ic[f].sum(1) >= 2
    for sec, kk in ((m, 1), (~m, 0)):
        F = f[sec]; k = np.unique(F); y = -np.ones(len(ic), int); y[k] = np.arange(len(k)); uv = np.array([0.25*kk, 0])+0.25*np.clip(u[k], 0.03, 0.97); B2.ekle(D["p"][k], y[F], uv, "atlas", 0.5, N=D["n"][k])
    A.ag(B2, np.eye(3) if M is None else M, t); return A


def peynir(A, t, tohum, M=None):
    """bıçakla kesilmiş beyaz peynir kalıbı, yanında iki dilim"""
    B = Ag(); 
    for c, b, a in (((0, 0.030, 0), (0.115, 0.058, 0.085), 0), ((0.082, 0.0300, 0.004), (0.021, 0.056, 0.082), 4), ((0.128, 0.0125, 0.016), (0.058, 0.020, 0.080), 3)): C = Ag(); tas(C, b, tohum+int(b[0]*999), ton=0.5, bol=5, kup=1.0, yuz=3, yum=0.035, gur=0.03); B.ag(hucre(C, "peynir"), don((0, 0, 1), a), c)
    A.ag(B, np.eye(3) if M is None else M, t); return A


def bez_(A, t, L, W, tohum, aci=0.0, taban=None):
    """serilmiş kaba bez: uzun kıvrımlar, eğri kenar"""
    g = Gur(tohum); n, m = 40, 30; U, V = np.meshgrid(np.linspace(-0.5, 0.5, n), np.linspace(-0.5, 0.5, m), indexing='ij'); X, Z = U*L, V*W; ke = np.minimum(0.5-np.abs(U), 0.5-np.abs(V)); Q = np.stack([X*1.1+Z*0.5, X*0, Z*1.7-X*0.6], -1); kv = 1-np.abs(g(Q, 3.2, 1)); Y = 0.003+0.012*np.clip(kv-0.72, 0, 1)/0.28*ss(0.0, 0.10, ke+0.05)+0.004*np.abs(g(Q+7, 7.0, 2))+0.007*ss(0.05, 0.0, ke)*np.clip(g(np.stack([X, X*0, Z], -1), 6, 1), 0, 1); X = X+0.03*g(np.stack([U*3, U*0, V*3], -1), 1.0, 2); Z = Z+0.03*g(np.stack([U*3, U*0+4, V*3], -1), 1.0, 2)
    if taban is not None: Y = Y+taban(X, Z)
    for q, a_, gn, yu in ((0.30, 0.5, 0.030, 0.012), (-0.33, -0.7, 0.024, 0.010), (0.05, 1.25, 0.022, 0.008)): Y = Y+yu*np.exp(-((X*np.cos(a_)+Z*np.sin(a_)-q+0.02*g(np.stack([X*2, X*0, Z*2], -1), 1.0, 1))/gn)**2)*ss(0.02, 0.20, np.abs(X)+np.abs(Z)-0.18)      # üç uzun kat izi
    esy = np.zeros_like(X)          # tahta, çanak ve testinin altında bez basık
    for ax, az, ra in ((-0.28, 0.115, 0.23), (0.26, 0.155, 0.19), (0.165, -0.17, 0.09), (0.42, -0.05, 0.10), (-0.10, -0.24, 0.07), (-0.02, 0.27, 0.07), (0.0, -0.05, 0.07)): esy = np.maximum(esy, ss(1.35, 0.95, np.hypot(X-ax, Z-az)/ra))
    if taban is not None: Y = np.where(esy > 0, Y*(1-esy)+(taban(X, Z)+0.003)*esy, Y)
    Y = Y-0.008*ss(0.07, 0.0, ke)*(1-esy)          # kenarı yere yatar
    B = Ag()
    for sg in (1, -1): P = np.stack([X, Y+0.0010*sg, Z], -1).reshape(-1, 3); B.ekle(P, izgara(n, m, sg > 0), np.stack([(U*L/0.5).ravel(), (V*W/0.5).ravel()], -1), "bez", 0.58, 0.0, 0.10+0.10*ss(0.05, 0.0, ke).ravel(), ad="bez")
    A.ag(B, don((0, 1, 0), aci), t); return A


def canak(A, t, r0, tohum, kat="kil", ton=0.45): B = Ag(); h = r0*0.55; torna(B, [(0.0005, 0), (r0*0.45, 0), (r0*0.47, 0.005), (r0*0.80, h*0.50), (r0, h*0.96), (r0*0.98, h), (r0*0.92, h*0.95), (r0*0.70, h*0.45), (r0*0.40, 0.012), (0.0005, 0.010)], kat, tohum, k=18, ton=ton, boz=0.02); A.ag(B, t=t); return A
def zeytinler(A, t, r0, n, tohum):
    r = R(tohum)
    for i in range(n):
        a, q = r.uniform(0, 6.28), r0*np.sqrt(r.random()); B = Ag(); torna(B, [(0.0005, -0.011), (0.006, -0.0085), (0.0088, -0.001), (0.0075, 0.007), (0.0005, 0.0112)], "kil", i, k=7, ton=0.5, boz=0.04); A.ag(hucre(B, "zeytin"), don(r.normal(size=3), 90), (t[0]+q*np.cos(a), t[1]+0.007*(1-q/r0)*(i % 3)+0.004, t[2]+q*np.sin(a)))
    return A


def bicak(A, t, aci):
    B = Ag(); u = np.linspace(0, 1, 7); K = np.array([[(0, -0.0008), (0.018*(1-q**3)+0.001, 0), (0, 0.0008)] for q in u])-np.array([0.009, 0]); supur(B, np.stack([0.02+0.135*u, 0*u, 0*u], -1), np.array(K), "demir", 0.75, uc="ayni"); tomruk(B, (-0.085, 0, 0), (0.024, 0, 0), 0.0105, 0.009, 5, kabuk=0.0, ton=0.25, k=8, n=5, egri=0.003, budak=0, yontma=1.0); A.ag(B, don((0, 1, 0), aci), t); return A


@parca("sofra")
def _so(ad, orn):
    A = Ag(); r = R(951); bez_(A, (0, 0.034, 0), 1.14, 0.84, 952, 4, taban=lambda x, z: -0.026*ss(0.30, 0.40, np.abs(x-0.0)))
    y = 0.045; tahta(A, (-0.46, y+0.008, 0.10), (-0.10, y+0.010, 0.13), 0.25, 0.016, 953, 0.5, kir=0.0, nem=0.0, n=4); somun(A, (-0.285, y+0.016, 0.11), 0.140, 0.060, 954, 100, don((0, 1, 0), 8)); parca_ekmek(A, (-0.13, y+0.030, 0.24), 0.060, 955, don((1, 0, 0.4), 20)); parca_ekmek(A, (-0.42, y+0.022, -0.10), 0.052, 956, don((0, 1, 0), 60)); bicak(A, (-0.16, y+0.027, 0.045), 28)
    for i in range(14): b = r.uniform(0.005, 0.011); B = Ag(); tas(B, (b*1.3, b, b), 957+i, bol=2, ton=0.5); A.ag(hucre(B, "ekmek_ic" if i % 3 else "ekmek"), t=(-0.22+r.normal(0, 0.11), y+0.004, 0.17+r.normal(0, 0.07)))
    tahta(A, (0.13, y+0.004, 0.205), (0.39, y+0.004, 0.10), 0.15, 0.014, 959, 0.35, kir=0.0, nem=0.0, n=3); peynir(A, (0.215, y+0.012, 0.168), 960, don((0, 1, 0), 22)); canak(A, (0.165, y-0.006, -0.17), 0.075, 961); zeytinler(A, (0.165, y+0.022, -0.17), 0.048, 26, 962)
    for i in range(5): zeytinler(A, (0.29+r.normal(0, 0.03), y-0.002, -0.10+r.normal(0, 0.04)), 0.001, 1, 970+i)
    testi(A, (0.42, y-0.018, -0.05), 963, 0.95, 0.40); canak(A, (-0.10, y-0.004, -0.24), 0.050, 964, "kalas", 0.4); canak(A, (-0.02, y-0.004, 0.27), 0.048, 965, "kalas", 0.4)
    canak(A, (0, y-0.004, -0.05), 0.052, 966, ton=0.35); mum(A, (0, y+0.006, -0.05), 0.017, 0.105, 967, k=14); return son(A, orn=orn, mes=0.22)
