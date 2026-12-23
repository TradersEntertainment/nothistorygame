#!/usr/bin/env python3
"""salon.py (F2, KARAR 12): kapalı taht salonu. Kök: EMPEROR_POS (c), Godot ekseni: x+ doğu (kapı, sokak), z+ güney.
İç hacim x −4,5…10,5 · z ±7,95; orta sahın |z| < 4,0 tavan 8,95; yan sahın tavanı 5,35; batıda tahtın arkasında apsis (R 1,75); doğuda 2,4 × 3,6 kapı.
Sütunlar x −0,5 / 3,1 / 6,7 · z ±4,35: 23. bölümün muhafız sırası (x 0,4 2,2 4,0 … z −4,9 / +5,3) sütun aralarında kalır.
  P15=… CIKTI=… python3 salon.py [ic] [sus] [esya] [hali] [dis] [golge]
→ salon_ic, salon_sus, salon_taht, salon_ipek, salon_sancak, salon_hali (ışığı pişmiş) · salon_alev, salon_gun · salon_dis_k0/k1 · salon_g"""
import sys, math, numpy as np
from kancilarya import *
from sus import Sus, sat, yaz as sus_yaz
import esya_huzur as E, pisir, i3d, arsiv as AR, avlu_diz as AV
XW, XE, ZI, ZN, ZY = -4.5, 10.5, 7.95, 4.0, 4.70          # iç yüzler; orta sahın duvarının iki yüzü
YS, YK, YA, YN = 3.62, 5.30, 5.35, 8.95                   # kemer üzengisi, kemer üstü silme, yan tavan, orta tavan
KX = (-.5, 3.1, 6.7); GX = (-2.3, 1.3, 4.9, 8.5); RK = 1.41  # sütunlar, göz eksenleri, kemer iç yarıçapı
RA, YAP = 1.75, 4.05                                      # apsis
PU = [(g, .48, 6.85, 7.70) for g in GX]                   # üst pencereler (eksen, yarı en, denizlik, üzengi)
PD = [(q*1.08, .38, 6.44, 7.06) for q in (-1, 0, 1)]      # kapının üstündeki üçlü pencere (z ekseni)
PYG = [g for g in GX]; PYK = GX[:2]                       # yan sahın pencereleri (güney dört; kuzeyde doğu yarısı zindana dayalı)
PY = (.42, 3.15, 4.05)
KAN = [(1.3, 0.), (4.9, 0.), (8.5, 0.)]; YKAN = 4.75; YK2 = 3.45
SILME = [(0, 0), (.05, .01), (.065, .06), (.10, .09), (.13, .15), (.13, .19), (0, .20)]
def cer(yon, x=0., z=0.):
    """yüzün baktığı yön → çerçeve: u ekseni yatay, v yukarı"""
    return Cer((x, 0, z), {"x+": (0, 0, -1), "x-": (0, 0, 1), "z+": (1, 0, 0), "z-": (-1, 0, 0)}[yon])
def yuz(ag, c, w, v0, v1, acik, r, mal=SIVA, kir=.05, adim=.40, renk=0, kab=.006):
    """ızgara yüz; acik: [(eksen, R, alt, üzengi)] kemerli boşluklar (köşelikler kemere yelpaze)"""
    us = np.unique(np.round(np.r_[np.linspace(0, w, int(w/adim)+2), [q for a in acik for q in (a[0]-a[1], a[0]+a[1]) if 0 < q < w]], 4)); vs = np.unique(np.round(np.r_[np.linspace(v0, v1, int((v1-v0)/adim)+2), [q for a in acik for q in (a[2], a[3], a[3]+a[1]) if v0 < q < v1]], 4))
    ic_ = lambda u, v: any(abs(u-a[0]) < a[1] and a[2] < v < a[3]+a[1] for a in acik)
    izgara(ag, c, us, vs, lambda K: kab*gur(np.c_[K, K[:, :1]*0+renk], 1.1, 5.), mal, kir, uv=r.random(2), f=lambda u, v: not ic_(u, v))
    for cu, R, a, s in acik:
        q = kemer_k(cu, s, R, 16)
        for h, k in ((q[:9], (cu+R, s+R)), (q[8:], (cu-R, s+R))): [ag.ekle(c(np.array([(*k, 0), (*h[i], 0), (*h[i+1], 0)])), [(0, 1, 2)], np.array([k, h[i], h[i+1]])/2*[1, -1], *mal, kir if not callable(kir) else .05, N=c.N) for i in range(len(h)-1)]
BOYA = (12, 35, .85)                                      # duvar resminin toprak sarısı (metal değil: gölgede kararmaz)
def kemer(ag, c, cu, cv, r0, r1, n, r, mal, n0=0., soffit=0., boz=.3, kir=0.):
    """kit kemeri + karın: taşlar yüzle aynı bölümde, derz 1,2 cm geride ve taş sayısının iki katı dilimli; arkada harç halkası"""
    w = r.uniform(1-boz, 1+boz, n) if boz else np.ones(n); fa = np.pi*np.r_[0, np.cumsum(w)/w.sum()]; pk = lambda R, q: (cu+R*math.cos(q), cv+R*math.sin(q)); mm = [mal(i) if callable(mal) else mal for i in range(n)]
    for i in range(n):
        a, b = fa[i], fa[i+1]; k0, k1 = .005/r0, .005/r1; K = np.array([pk(r0, a+k0), pk(r1+rs(r, -.006, .006), a+k1), pk(r1+rs(r, -.006, .006), b-k1), pk(r0, b-k0)]); K = K if (np.roll(K, -1, 0)[:, 1]*K[:, 0]-np.roll(K, -1, 0)[:, 0]*K[:, 1]).sum() > 0 else K[::-1]; tas(ag, c, K, r, mm[i], pah=.010, derin=.028, n0=n0+rs(r, -.003, .004), sade=True, kir=kir)
    kemer_dolgu(ag, c, cu, cv, r0+.004, r1+.02, 2*n, n0=n0-.022)
    if not soffit: return
    def karin(R, t, z0, z1, kes=0.):
        for i in range(len(t)-1):
            a, b = t[i]+kes, t[i+1]-kes; q = np.array([(*pk(R, a), z0), (*pk(R, b), z0), (*pk(R, b), z1), (*pk(R, a), z1)]); nn = np.cross(q[1]-q[0], q[2]-q[0]); yon = np.array([cu, cv])-q[:2, :2].mean(0); yield q, [(0, 1, 2, 3) if nn[:2]@yon > 0 else (3, 2, 1, 0)], np.c_[np.array([0, (b-a)*r0, (b-a)*r0, 0])/2, q[:, 2]/2]
    for i, (q, F, uv) in enumerate(karin(r0, fa, n0-.008, n0-soffit+.004, .005/r0)): ag.ekle(c(q), F, uv*(MU if mm[i][0] == 4 else 1)+r.random(2), *mm[i], kir)
    for q, F, uv in karin(r0+.014, np.linspace(0, math.pi, 2*n+1), n0-.004, n0-soffit): ag.ekle(c(q), F, uv, 7, 5, .40, .12)
MR = lambda r: (4, int(r.choice((11, 13, 0, 3))), rs(r, .45, .80))
VS = lambda r: (lambda i: MR(r) if i % 2 else PORF(r))
SM = lambda r: (4, 13, rs(r, .56, .68))                   # silmeler: tek renk açık mermer (parça parça renk değiştirince kırık okunuyordu)
_silme = silme
def silme(*a, **k): k.setdefault("kirik", .05); return _silme(*a, **k)
def rozet(ag, c, u, v, R, r, m=None):
    """kemer aralarında porfir göbekli mermer halka"""
    f = c.kay(u, v, .004); t = np.arange(24)*2*math.pi/24; tas(ag, f.kay(n=.012), np.stack([R*.70*np.cos(t), R*.70*np.sin(t)], 1), r, m or PORF(r), pah=.008, derin=.02, kose=False, sade=True); S.halka(ag, f, 0, 0, R, R*.26, .030, r, MR(r), n=24); S.cicek(ag, f, 0, 0, R*.48, 8, r, MR(r), h=.020)
def arka(ag, c, u0, u1, v0, v1, delik, r, n=-.05):
    """duvarın 5 cm gerisinde koyu harç yüzü: taş ve silme derzinden dışarısı görünmez. delik: [(eksen, yarı en, alt, üst)]"""
    x = sorted({u0, u1, *[q for a in delik for q in (a[0]-a[1], a[0]+a[1]) if u0 < q < u1]})
    for a, b in zip(x[:-1], x[1:]):
        y = v0
        for _, _, q0, q1 in sorted([h for h in delik if h[0]-h[1] < (a+b)/2 < h[0]+h[1]], key=lambda h: h[2])+[(0, 0, v1, v1)]:
            if q0-y > .01: serit(ag, c.kay(n=n), dort(a, b, y, q0), HR_, r, kir=.4, bol_=3)
            y = max(y, q1)
def dado(ag, c, a, b, r, renk=0, y1=2.62):
    """yan sahın ve apsis yanı: altta boy boy mermer levha (dörtte biri porfir ya da yeşil, içi çerçeveli), üstte mermer içine kakma renkli göz; süpürgelik, silme"""
    if b-a < .06: return
    serit(ag, c.kay(n=.001), dort(a, b, 0, y1+.09), HR_, r, kir=.18, bol_=3); n = max(1, int(round((b-a)/.92))); x = np.linspace(a, b, n+1); ym = 1.62; f = c.kay(n=.0099)
    for i in range(n):
        k = (i+renk) % 4; u0, u1 = x[i]+.0025, x[i+1]-.0025; panel(ag, c, u0, u1, .17, ym-.03, r, (YES if k == 1 else PORF if k == 3 else MR)(r), cer=SM(r))
        if k % 2 and u1-u0 > .5: S.cerceve(ag, f, u0+.11, u1-.11, .30, ym-.13, .030, .009, r, SM(r))
        panel(ag, c, u0, u1, ym+.045, y1-.02, r, MR(r), cer=SM(r))
        if u1-u0 > .5: q = (u0+.17, u1-.17, ym+.19, y1-.165); tas(ag, f.kay(n=.004), dort(*q), r, (PORF if k in (0, 1) else YES)(r), pah=.003, derin=.01, sade=True, kir=.06); S.cerceve(ag, f, q[0]-.028, q[1]+.028, q[2]-.028, q[3]+.028, .030, .011, r, SM(r))
    silme(ag, c, [(0, 0), (.050, 0), (.050, .13), (.028, .17), (0, .19)], a, b, r, SM, parca=1.4, kir=.2); silme(ag, c, [(0, ym-.050), (.026, ym-.044), (.040, ym-.016), (.040, ym+.024), (.028, ym+.054), (0, ym+.062)], a, b, r, SM, parca=1.6, kir=.06); silme(ag, c, [(0, y1-.05), (.035, y1-.04), (.045, y1+.01), (.075, y1+.04), (.085, y1+.09), (0, y1+.10)], a, b, r, SM, parca=1.4, kir=.08)
def pen_ic(ag, c, cu, R, a, s, r, der=.42):
    """pencerenin içi: kemer taşları, söve, denizlik, mermer kafes"""
    kemer(ag, c, cu, s, R-.02, R+.15, 13, r, VS(r), n0=.018, soffit=der, boz=.1)
    for q in (-1, 1):
        u0, u1 = sorted((cu+q*(R-.02), cu+q*(R+.15))); [tas(ag, c.kay(n=.018), dort(u0, u1, a+(s-a)*k/2+.002, a+(s-a)*(k+1)/2-.002), r, MR(r), pah=.012, sade=True) for k in range(2)]
        o = c((cu+q*(R-.02), 0, .02)).reshape(3); U = -c.N if np.cross(-c.N, [0, 1, 0])@(-q*c.U) > 0 else c.N; cc = Cer(o, U); serit(ag, cc, dort(0, der+.02, a, s) if U@c.N < 0 else dort(-der-.02, 0, a, s), MR(r), r, kir=.15)
    silme(ag, c, [(0, a-.11), (.06, a-.10), (.075, a-.04), (.05, a), (0, a+.005)], cu-R-.20, cu+R+.20, r, MR, 1, kir=.12); cy = Cer(c((cu, a, 0)).reshape(3), c.U, -c.N if np.cross(c.U, -c.N)[1] > 0 else c.N); serit(ag, cy, dort(-R, R, -.02, der) if (cy.V@c.N) < 0 else dort(-R, R, -der, .02), MR(r), r, kir=.2)
    S.kafes(ag, c.kay(n=-der*.55), cu-R+.02, cu+R-.02, a, s, R-.02, r, 1, hucre=.24, kal=.045)
def sahin_yuzu(ag, z, r):
    """bir sütun sırasının üstündeki duvar: iki yüz, kemerler, üst pencereler"""
    s = 1 if z > 0 else -1; cn = cer("z-", XE, ZN) if s > 0 else cer("z+", XW, -ZN); ca = cer("z+", XW, ZY) if s > 0 else cer("z-", XE, -ZY); L = XE-XW
    un = lambda x: XE-x if s > 0 else x-XW; ua = lambda x: x-XW if s > 0 else XE-x
    kem = lambda f: [(f(g), RK+.20, YS-.5, YS) for g in GX]
    yuz(ag, cn, L, YS, YK, kem(un), r, (4, 11, .62), .06, renk=s+3, kab=.0); yuz(ag, ca, L, YS, YA+.05, kem(ua), r, SIVA, .10, renk=s+7)
    for g in GX:
        for c, u in ((cn, un(g)), (ca, ua(g))): kemer(ag, c, u, YS, RK, RK+.24, 25, r, VS(r), n0=.022, soffit=.372, boz=.08, kir=.05)
        t = np.linspace(0, math.pi, 25); [boru(ag, cn(np.stack([un(g)+q*np.cos(t), YS+q*np.sin(t), .030+0*t], 1)), .014, r, (4, 0, .7), n=5, uc=False) for q in (RK+.255,)]
    for x in KX: rozet(ag, cn, un(x), YS+1.02, .24, r); rozet(ag, ca, ua(x), YS+1.02, .22, r, YES(r))
    # duvar ayakları: batıda ve doğuda yarım
    for x0, x1 in ((XW, GX[0]-RK), (GX[-1]+RK, XE)):
        b = x1-x0; q = Cer(((x0+x1)/2, 0, s*4.35)); blok(ag, q.kay(u=-.05 if x0 == XW else .05), (b+.07, 3.60, .66), r, HR_, pah=.0, kir=.2); m = [MR(r) for _ in range(4)]; [blok(ag, q.kay(v=a), (b, h-.004, .70), r, m[i], pah=.012, kir=lambda P: .06+.25*np.clip(1-P[:, 1]/.35, 0, 1)) for i, (a, h) in enumerate(((.30, .95), (1.25, 1.02), (2.27, .95)))]; blok(ag, q, (b+.04, .30, .80), r, MR(r), pah=.018, kir=.25); blok(ag, q.kay(v=3.22), (b+.03, .14, .78), r, MR(r), pah=.014, alt=True); blok(ag, q.kay(v=3.36), (b+.06, .26, .86), r, MR(r), pah=.03, alt=True)
    # altın frizin zemini, iki silme, üst duvar ve pencereler
    silme(ag, cn, [(n, YK+v) for n, v in SILME], 0, L, r, SM, parca=1.5, kir=.06); yuz(ag, cn, L, YK+.20, 6.40, [], r, (12, 46, .35), .08, renk=s); silme(ag, cn, [(n, 6.40+v*.8) for n, v in SILME], 0, L, r, SM, parca=1.5, kir=.06)
    ac = [(un(g), R, a, sp) for g, R, a, sp in PU]; arka(ag, cn, -.1, L+.1, YA-.1, YN+.1, [(u, R+.03, a-.03, sp+R+.03) for u, R, a, sp in ac], r); yuz(ag, cn, L, 6.55, YN+.05, ac, r, SIVA, lambda P: np.clip(.03+.12*ss(P[:, 1], 8.1, 8.9), 0, .2), renk=s+1); [pen_ic(ag, cn, *a, r) for a in ac]
    for g0, g1 in zip(GX[:-1], GX[1:]): AR.madalyon(ag, cn.kay(un((g0+g1)/2), 7.45, .004), .50, r)
    for v, h in ((6.70, .030), (6.755, .010), (8.52, .030), (8.465, .010)): izgara(ag, cn.kay(n=.008), np.linspace(.02, L-.02, 30), np.array([v, v+h]), 0., BANT, .06, f=lambda u, vv: not any(abs(u-a[0]) < a[1]+.22 and vv > 6.6 and vv < 8.0 for a in ac))
def apsis(ag, r):
    """tahtın arkasındaki yarım daire niş: mermer levha kaplama, silme, gece mavisi üstüne altın haçlı yarım kubbe"""
    n = 9; fa = np.linspace(0, math.pi, n+1); o = np.array([XW, 0, 0.]); nok = lambda a, R=RA: o+[-R*math.sin(a), 0, R*math.cos(a)]
    for i in range(n):
        p, q = nok(fa[i]), nok(fa[i+1]); w = np.linalg.norm(q-p); c = Cer(q, (p-q)/w) if np.cross((p-q)/w, [0, 1, 0])@(o-(p+q)/2) > 0 else Cer(p, (q-p)/w); serit(ag, c.kay(n=-.002), dort(-.02, w+.02, 0, YAP), HR_, r, kir=.3)
        silme(ag, c, [(0, 0), (.055, 0), (.055, .27), (.032, .34), (0, .40)], 0, w, r, MR, 1, kir=.25); panel(ag, c, .008, w-.008, .42, 2.05, r, (PORF if i % 2 == 0 else YES)(r)); panel(ag, c, .008, w-.008, 2.12, 3.40, r, MR(r)); silme(ag, c, [(0, 2.05), (.03, 2.06), (.03, 2.11), (0, 2.12)], 0, w, r, MR, 1); silme(ag, c, [(0, 3.42), (.035, 3.43), (.045, 3.50), (.08, 3.56), (.09, 3.62), (0, 3.63)], 0, w, r, MR, 1, kir=.05); serit(ag, c.kay(n=.004), dort(0, w, 3.63, YAP), (12, 60, .35), r)
    # nişin döşemesi: yarım göbek ve ışınsal altı taş (altı harç)
    cf = Cer((XW, .004, 0), (1, 0, 0), (0, 0, -1)); yay = lambda t0, t1, R, m: [(-R*math.sin(t), R*math.cos(t)) for t in np.linspace(t0, t1, m)]
    serit(ag, cf.kay(n=-.008), dort(-RA-.05, .02, -RA-.05, RA+.05), HR_, r, kir=.4, n=cf.N); tas(ag, cf, np.array(yay(.004, math.pi-.004, .70, 13)), r, PORF(r), pah=.004, sade=True, kir=.12)
    for i in range(6): t0, t1 = math.pi*i/6, math.pi*(i+1)/6; tas(ag, cf, np.array(yay(t0+.003, t1-.003, RA+.02, 6)+yay(t0+.004, t1-.004, .706, 5)[::-1]), r, (YES if i % 2 else MR)(r), pah=.004, sade=True, kir=.12)
    ag_ = Cer((XW, 0, 0), (0, 0, -1)); m, k = 24, 12; A, B = np.meshgrid(np.linspace(0, math.pi, m+1), np.linspace(-.035, math.pi/2, k+1)); G = np.stack([XW-RA*np.sin(A)*np.cos(B), YAP+RA*np.sin(B), RA*np.cos(A)*np.cos(B)], -1); F = [(j*(m+1)+i, j*(m+1)+i+1, (j+1)*(m+1)+i+1, (j+1)*(m+1)+i) for j in range(k) for i in range(m)]; P = G.reshape(-1, 3); Nn = o+[0, YAP, 0]-P; Nn /= np.linalg.norm(Nn, axis=1)[:, None]
    f0 = F[0]; tr = np.cross(P[f0[1]]-P[f0[0]], P[f0[2]]-P[f0[0]])@Nn[f0[0]]; F = F if tr > 0 else [f[::-1] for f in F]; ag.ekle(P, F, np.stack([A.ravel()*RA, -B.ravel()*RA], 1)/2, 12, 46, .30, .10, N=Nn)
    # yıldızlar ve büyük haç: kubbe yüzüne teğet
    def tegt(a, b, R=RA-.012): d = np.array([-math.sin(a)*math.cos(b), math.sin(b), math.cos(a)*math.cos(b)]); N_ = -d; U = np.cross([0, 1, 0], N_); U = U/np.linalg.norm(U); return Cer(o+[0, YAP, 0]+d*R, U, np.cross(N_, U))
    GN = BOYA; rr = np.random.default_rng(8)
    for j, (b, nn) in enumerate(((.16, 15), (.42, 13), (.68, 10), (.94, 7), (1.18, 4))):
        for i in range(nn):
            a = math.pi*(i+.5+.0*(j % 2))/nn
            if abs(a-math.pi/2) < .42 and .12 < b < 1.0: continue
            f = tegt(a, b); K = [(q*math.cos(t), q*math.sin(t)) for t, q in ((math.pi*k_/8, .052 if k_ % 2 == 0 else .018) for k_ in range(16))]; ag.ekle(f(np.array([(0, 0, .004)]+[(*q, .0) for q in K])), [(0, 1+k_, 1+(k_+1) % 16) for k_ in range(16)], np.zeros((17, 2)), *GN, 0., N=f.N)
    f = tegt(math.pi/2, .56, RA-.05); S.hac(ag, f, 0, .02, .40, r, GN, h=.018); S.halka(ag, f, 0, -.05, .60, .035, .012, r, GN, n=36)
    kemer(ag, cer("x+", XW, 0), 0, YAP, RA, RA+.26, 23, r, VS(r), n0=.026, soffit=.05, boz=.08); t = np.linspace(0, math.pi, 31); [boru(ag, np.stack([XW+.035+0*t, YAP+q*np.sin(t), q*np.cos(t)], 1), .016, r, (21, 40, .9), n=6, uc=False) for q in (RA+.01, RA+.275)]
    for s in (-1, 1): u0, u1 = sorted((s*(RA-.03), s*(RA+.32))); serit(ag, cer("x+", XW, 0).kay(n=-.004), dort(u0, u1, 0, YAP+.02), MR(r), r, kir=.2)      # sütuncenin arkası dolu: aradan gök görünmesin
    for s in (-1, 1):                                                  # apsis ağzında gömme sütunce
        S.sutunce(ag, cer("x+", XW, 0), s*(RA+.13), .0, YAP, .105, r, n0=.05)
def kabart(ag, c, o, a, L, w, h, r, mal, ns=9, nt=5):
    """yumuşak kabartma dil: o'dan a açısında L boy, w(s) yarı en; ortası sırtlı, kenarı sıfıra iner (yaprak, haç kolu)"""
    d = np.array([math.cos(a), math.sin(a)]); q = np.array([-d[1], d[0]]); S_, T_ = np.meshgrid(np.linspace(0, 1, ns), np.linspace(-1, 1, nt)); W = np.array([w(x) for x in S_[0]])[None]; U = np.asarray(o, float)+(S_*L)[..., None]*d+(T_*W)[..., None]*q; H = h*(1-np.abs(T_)**2.4)*np.minimum(1, (1-S_)/.10)**.6; P = np.c_[U.reshape(-1, 2), H.ravel()]; F = [(j*ns+i, j*ns+i+1, (j+1)*ns+i+1, (j+1)*ns+i) for j in range(nt-1) for i in range(ns-1)]
    ag.ekle(c(P), F, P[:, :2]/2*[1, -1], *mal, .06, aci=55.)
def gobek(ag, c, u, v, R, h, r, mal, m=14, k=4):
    """yuvarlak kabara"""
    t = np.arange(m)*2*math.pi/m; f = np.linspace(0, math.pi/2, k+1)[:-1]; P = np.concatenate([np.c_[u+R*math.cos(b)*np.cos(t), v+R*math.cos(b)*np.sin(t), np.full(m, h*math.sin(b))] for b in f]+[[(u, v, h)]]); F = [(i*m+j, i*m+(j+1) % m, (i+1)*m+(j+1) % m, (i+1)*m+j) for i in range(k-1) for j in range(m)]+[((k-1)*m+j, (k-1)*m+(j+1) % m, k*m) for j in range(m)]
    ag.ekle(c(P), F, P[:, :2]/2*[1, -1], *mal, .06, aci=70.)
def kanat(ag, mz, yon, w, h, r, dis):
    """sarayın kapı kanadı: koyu ceviz tahta, dövme demir çerçeve ve kuşaklar, dört gözde tunç halka içinde haç ve sekiz yapraklı gül; iki yüzü de işli"""
    yon, dis = np.asarray(yon, float), np.asarray(dis, float); T = lambda: (21, 40, rs(r, .86, .98)); DK = lambda: (21, 43, rs(r, .30, .42)); KY = lambda: (15, 0, rs(r, .10, .22))
    for yz in (dis, -dis):
        o = np.asarray(mz, float)+(0 if yz is dis else 1)*(-dis*.05); c = Cer(o, yon) if np.cross(yon, [0, 1, 0])@yz > 0 else Cer(o+yon*w, -yon); b = np.linspace(0, w, 5)
        for i in range(4): tahta(ag, c, b[i]+.002, b[i+1]-.002, .02, h, .026, r, KY(), 0, arka=False, kir=.12)
        for u in (.045, w-.045): kiris(ag, c((u, .03, .034)), c((u, h-.01, .034)), (.09, .016), r, DK(), ust=c.N, pah=.005, egri=0)
        for v in (.09, .92, 1.78, 2.64, h-.07): kiris(ag, c((.09, v, .034)), c((w-.09, v, .034)), (.085, .016), r, DK(), ust=c.N, pah=.005, egri=0); [gobek(ag, c.kay(n=.041), u, v, .019, .013, r, T(), 9, 2) for u in np.linspace(.15, w-.15, 6)]
        for k, v in enumerate((.505, 1.35, 2.21, 3.06)):
            f = c.kay(w/2, v, .030); S.halka(ag, f, 0, 0, .262, .030, .017, r, T(), n=36); S.halka(ag, f, 0, 0, .226, .010, .009, r, T(), n=30)
            if k % 2: [kabart(ag, f, (0, 0), a*math.pi/2, .205 if a < 3 else .212, lambda x: .020+.050*x**2.2, .021, r, T(), 8, 5) for a in range(4)]; [gobek(ag, f, .122*math.cos(a), .122*math.sin(a), .017, .012, r, T(), 9, 2) for a in math.pi/4+math.pi/2*np.arange(4)]; gobek(ag, f, 0, 0, .046, .030, r, T(), 14, 3)
            else: [kabart(ag, f, (.036*math.cos(a), .036*math.sin(a)), a, .168, lambda x: .046*math.sin(math.pi*min(1, .10+.90*x**.85))**.8, .020, r, T(), 7, 5) for a in np.arange(8)*math.pi/4]; gobek(ag, f, 0, 0, .050, .030, r, T(), 14, 3)
        t = np.linspace(0, 2*math.pi, 33); boru(ag, c(np.stack([w-.17+.058*np.sin(t), 1.30-.058*np.cos(t), .064+0*t], 1)), .010, r, T(), n=8, uc=False, kapali=True); gobek(ag, c.kay(n=.030), w-.17, 1.365, .040, .036, r, DK(), 18)
def ic():
    r = np.random.default_rng(453); ag = Ag(); L = XE-XW
    # döşeme: orta sahın büyük kare, yanlar küçük; sütun altı mermer bant
    zemin(ag, XW, XE, -3.92, 3.92, r, kare=.98, b=.34, cilali=True); [zemin(ag, XW, XE, min(a, b), max(a, b), r, kare=.80, b=.24, cilali=True) for a, b in ((4.78, ZI), (-4.78, -ZI))]
    for s in (-1, 1): c = Cer((XW, .004, s*4.35+.43), (1, 0, 0), (0, 0, -1)); serit(ag, c.kay(n=-.0026), dort(0, L, 0, .86), (7, 14, .62), r, kir=.34, n=c.N, bol_=6); x = bol(0, L, .9, 1.5, r); [tas(ag, c, dort(a+.003, b-.003, .003, .857), r, (4, int(r.choice((11, 13))), rs(r, .50, .66)), pah=.004, sade=True, kir=.12) for a, b in zip(x[:-1], x[1:])]
    sutunlar(ag, r)
    [sahin_yuzu(ag, z, r) for z in (-4.35, 4.35)]; apsis(ag, r)
    tavan(ag, XW, XE, -ZN, ZN, r, y=YN, adim=1.20, yon="x", ks=(.24, .32)); [kiris(ag, (XW, YN-.30, z), (XE, YN-.30, z), (.22, .20), r, KOYU(r), pah=.018, egri=.003, kes=12, kir=.2, uc=(False, False)) for z in (-3.86, -1.3, 1.3, 3.86)]
    for s in (-1, 1): a, b = sorted((s*ZY, s*ZI)); tavan(ag, XW, XE, a, b, r, y=YA, adim=.90, yon="x", ks=(.16, .20)); [kiris(ag, (XW, YA-.27, s*z), (XE, YA-.27, s*z), (.18, .16), r, KOYU(r), pah=.016, egri=.003, kes=12, kir=.2, uc=(False, False)) for z in (ZI-.08, ZY+.08)]
    # batı duvarı: apsisin iki yanı mermer, üstü sıva; yan sahınların başı
    cw = cer("x+", XW, 0); [dado(ag, cw, a, b, r, 1, 3.30) for a, b in ((-ZN, -RA-.26), (RA+.26, ZN))]
    q = cw.kay(u=-ZN); yuz(ag, q, 2*ZN, 3.38, YN+.05, [(ZN, RA+.20, -1., YAP)], r, SIVA, lambda P: np.clip(.03+.10*ss(P[:, 1], 8.1, 8.9), 0, .2), renk=11); silme(ag, q, [(n, 6.40+v*.8) for n, v in SILME], 0, 2*ZN, r, SM, parca=1.5, kir=.06); AR.madalyon(ag, cw.kay(0, 7.55, .006), .62, r); [AR.madalyon(ag, cw.kay(s*2.45, 7.45, .006), .46, r) for s in (-1, 1)]
    # doğu duvarı: kapı, üstünde kemer aynası, üçlü pencere
    ce = cer("x-", XE, 0); [dado(ag, ce, a, b, r, 0, 3.30) for a, b in ((-ZN, -1.46), (1.46, ZN))]; q = ce.kay(u=-ZN); ac = [(z+ZN, R, a, s) for z, R, a, s in PD]
    yuz(ag, q, 2*ZN, 3.38, 6.2, [(ZN, 1.42, -1., 4.35)], r, SIVA, .05, renk=13); yuz(ag, q, 2*ZN, 6.2, YN+.05, ac, r, SIVA, lambda P: np.clip(.03+.10*ss(P[:, 1], 8.1, 8.9), 0, .2), renk=14); [pen_ic(ag, q, *a, r, der=.60) for a in ac]
    kapi_cerceve(ag, ce, 0, 1.2, 3.6, r, en=.28, derin=.55); kemer(ag, ce, 0, 4.35, 1.38, 1.64, 21, r, VS(r), n0=.030); serit(ag, ce.kay(n=.010), np.vstack([kemer_k(0, 4.35, 1.46, 18), [(-1.46, 3.80), (1.46, 3.80)]]), (12, 46, .30), r, n=ce.N); fm = ce.kay(0, 4.86, .016); S.hac(ag, fm, 0, 0, .40, r, BOYA, h=.02); S.halka(ag, fm, 0, -.04, .62, .035, .014, r, BOYA, n=32); silme(ag, q, [(n, 6.0+v*.7) for n, v in SILME], 0, 2*ZN, r, SM, parca=1.5, kir=.06)
    # derzlerin arkası (batı, doğu; yan duvarlar ve orta sahının üst duvarı kendi döngülerinde)
    arka(ag, cw, -ZI, ZI, 0, YN+.1, [(0, RA+.10, -1., YAP+RA)], r, -.30); arka(ag, ce, -ZI, ZI, 0, YN+.1, [(0, 1.46, -1., 3.9)]+[(z, R+.03, a-.03, sp+R+.03) for z, R, a, sp in PD], r, -.12)
    # kapının üstü ve iki yanı: batıdaki gibi madalyon ve çizgi
    [AR.madalyon(ag, ce.kay(q*2.78, 4.72, .006), .58, r) for q in (-1, 1)]; [AR.madalyon(ag, ce.kay(q*2.62, 7.30, .006), .46, r) for q in (-1, 1)]
    for c in (cw, ce):
        for v, h in ((8.52, .030), (8.465, .010)): izgara(ag, c.kay(n=.008), np.linspace(-ZN+.02, ZN-.02, 18), np.array([v, v+h]), 0., BANT, .06)
    # yan sahınlar: uzun duvarlar (pencereli) ve kısa başlar
    for c, W_, pen in ((cer("z-", XE, ZI), L, [XE-g for g in PYG]), (cer("z+", XW, -ZI), L, [g-XW for g in PYK])):
        dado(ag, c, 0, W_, r, 2); ac = [(u, *PY[:1], PY[1], PY[2]) for u in pen]; arka(ag, c, -.1, W_+.1, 0, YA+.1, [(u, R+.03, a-.03, sp+R+.03) for u, R, a, sp in ac], r); yuz(ag, c, W_, 2.70, YA+.03, ac, r, SIVA, lambda P: np.clip(.04+.14*ss(P[:, 1], 4.7, 5.3), 0, .2), renk=5+len(pen)); [pen_ic(ag, c, *a, r) for a in ac]
        bos = [u for u in np.arange(2.2, W_, 3.6) if not any(abs(u-p) < .3 for p in pen)]; [AR.madalyon(ag, c.kay(u, 3.85, .006), .52, r) for u in bos]
        for v, h in ((2.84, .030), (2.895, .010), (5.02, .030), (4.965, .010)): izgara(ag, c.kay(n=.008), np.linspace(.02, W_-.02, 30), np.array([v, v+h]), 0., BANT, .06)
    for x, yn in ((XW, "x+"), (XE, "x-")):
        for a, b in ((-ZI, -ZY), (ZY, ZI)):
            c = cer(yn, x, 0); u0, u1 = sorted((-a, -b)) if yn == "x+" else (a, b); dado(ag, c, u0, u1, r, 1); yuz(ag, c.kay(u=u0), u1-u0, 2.70, YA+.03, [], r, SIVA, .06, renk=x); AR.madalyon(ag, c.kay((u0+u1)/2, 3.90, .006), .62, r)
    # kapı kanatları: içeri, duvara dik açık (menteşe söveden 6 cm içeride)
    for s in (-1, 1): kanat(ag, (XE-.06, .01, s*1.235), (-1, 0, 0), 1.16, 3.56, r, (0, 0, -s))
    # taht kürsüsü: alt basamak (0,2 m), üstte P15'in basamağı
    blok(ag, Cer((-3.66, 0, 0)), (1.84, .198, 2.46), r, PORF(r), pah=.016, kir=.10)
    return ag
def sutunlar(ag, r):
    """P15 sütunu, iç mekâna göre: gövde dikişsiz ve 24 yüzlü, kir payı az, tabla döşemeyle aynı mermer"""
    t0, b0 = S.torna, S.blok
    def torna_(ag, prof, n, r, mal, lod=0, **k):
        if k.pop("ayna", False): k.pop("f0"); k.pop("f1"); k["uvk"] = .5; kr = k["kir"]; k["kir"] = lambda P: .4*kr(P)
        t0(ag, prof, 24 if n == 14 else n, r, mal, lod, **k)
    S.torna = torna_; S.blok = lambda ag, c, b, r, mal=None, lod=0, **k: b0(ag, c, b, r, (4, 11, .55) if mal == (3, 0, .55) else mal, lod, **k)
    try: [S.sutun(ag, x, s*4.35, r, 0, *S.SUT["b" if (i+(s > 0)) % 2 else "a"]) for i, x in enumerate(KX) for s in (-1, 1)]
    finally: S.torna, S.blok = t0, b0
def lambalar():
    L = [(x, YKAN+.06, z, 3.2, .55) for x, z in KAN]+[(x, YK2+.05, s*6.3, .72, .20) for x in GX for s in (-1, 1)]+[(E.SAM[0], 1.68, s*E.SAM[1], .8, .03) for s in (-1, 1)]; return L
def pencereler():
    L = []
    for g, R, a, s in PU: h = s-a+R*.80; L += [((g-R, a, -ZN-.30), (2*R, 0, 0), (0, h, 0), (0, -.45, .89), 9.), ((g-R, a, ZN+.30), (2*R, 0, 0), (0, h, 0), (0, -.45, -.89), 7.)]
    L += [((XE+.45, a, z-R), (0, 0, 2*R), (0, s-a+R*.8, 0), (-.93, -.36, 0), 9.) for z, R, a, s in PD]; L += [((XE+.55, 0, -1.2), (0, 0, 2.4), (0, 3.6, 0), (-1, 0, 0), 3.6)]
    for g in PYG: L.append(((g-PY[0], PY[1], ZI+.30), (2*PY[0], 0, 0), (0, PY[2]-PY[1]+.34, 0), (0, -.4, -.92), 3.8))
    for g in PYK: L.append(((g-PY[0], PY[1], -ZI-.30), (2*PY[0], 0, 0), (0, PY[2]-PY[1]+.34, 0), (0, -.4, .92), 3.8))
    return L
def polik(s, x, z, y, R, ust, n=12, kol=6, zr=True):
    """tunç polikandilon: bordürlü halka, haçlı kollar, cam kâseler, zincir"""
    kw = lambda R0, R1, y0, h, ad: s.torna([(R1, y0), (R1, y0+h), (R0, y0+h), (R0, y0), (R1, y0)], 40 if R > .4 else 24, [ad, "tunc", "tunc", "tunc"], o=(x, 0, z), aci=30.); b = R/.62; kw(R-.05*b, R+.05*b, y, .035, "kivrim" if R > .4 else "tunc"); kw(.32*R, .43*R, y, .03, "tunc")
    for i in range(kol):
        a = 2*math.pi*i/kol; e = np.array([math.cos(a), 0, math.sin(a)]); o = np.array([x, y, z]); s.boru([o+e*.42*R+[0, .015, 0], o+e*.68*R+[0, .03, 0], o+e*(R-.04)+[0, .017, 0]], .011, "tunc", 6)
        if i % (kol//3 if kol > 3 else 1) == 0 or R > .4: s.boru([o+e*R+[0, .03, 0], o+e*R*.62+[0, .62*b, 0], o+[0, 1.12*b, 0]], .007, "tunc", 4, uc=False)
        if R > .4: E.hac3(s, o+e*.42+[0, .10, 0], .045, .006, M=dy(-math.degrees(a)+90))
    for i in range(n): a = 2*math.pi*(i+.5)/n; s.torna([(.004, -.11), (.012, -.10), (.030, -.02), (.044, .045), (.046, .062), (.040, .060), (.025, .02), (.001, .012)], 10 if R > .4 else 7, ["tunc", "tunc", "altin", "altin", "altin", "altin", "mum"], o=(x+R*math.cos(a), y, z+R*math.sin(a)))
    t = y+1.12*b; s.torna([(.02, t-.06), (.05, t-.02), (.05, t+.02), (.02, t+.06), (.012, t+.10)], 12, "tunc", o=(x, 0, z)); a, b_ = t+.08, ust; m = max(1, int((b_-a)/.10))
    for i in range(m): ph = np.linspace(0, 2*math.pi, 8); f = np.stack([.020*np.cos(ph), .062*np.sin(ph), 0*ph], 1); f = f if i % 2 else f[:, [2, 1, 0]]; s.boru(f+[x, a+.05+i*(b_-a)/m, z], .0065, "tunc", 4, uc=False)
def sus():
    s = Sus(); al = Sus()
    for x, z in KAN: polik(s, x, z, YKAN, .72, YN-.44, 12); [alev(al, (x+.72*math.cos(2*math.pi*(i+.5)/12), YKAN+.045, z+.72*math.sin(2*math.pi*(i+.5)/12)), .050) for i in range(12)]
    for x in GX:
        for q in (-1, 1): polik(s, x, q*6.3, YK2, .30, YA-.22, 6, 3); [alev(al, (x+.30*math.cos(2*math.pi*(i+.5)/6), YK2+.045, q*6.3+.30*math.sin(2*math.pi*(i+.5)/6)), .042) for i in range(6)]
    # altın kıvrım frizi: orta sahnın iki yanı ve batı/doğu
    for q in (-1, 1):
        p = lambda y, m: np.stack([np.linspace(XW, XE, m) if q < 0 else np.linspace(XE, XW, m), np.full(m, y), np.full(m, q*(ZN-.006))], 1); n_ = (0, 0, -q); s.kusak(p(5.95, 46), .54, .012, "kivrim", n_, uk=.55, kal=.012); [s.kusak(p(y, 24), .055, .018, "altin", n_, kal=.018) for y in (5.62, 6.28)]
    for x, q in ((XW, 1), (XE, -1)):
        if x == XE: continue
        for a, b in ((ZN, -ZN),): p = np.stack([np.full(14, x+q*.006), np.full(14, 6.225), np.linspace(a, b, 14)], 1); s.kusak(p, .20, .012, "kivrim", (q, 0, 0), kal=.012)
    sus_alev = al; return s, al
def hale():
    """alevlerin çevresindeki ışıltı: her nokta bir dörtgen (dört köşe aynı yerde), köşe UV'de, yarıçap UV2.x; hale.gdshader kameraya çevirir"""
    N_ = [(x+.72*math.cos(2*math.pi*(i+.5)/12), YKAN+.075, z+.72*math.sin(2*math.pi*(i+.5)/12), .21) for x, z in KAN for i in range(12)]+[(x+.30*math.cos(2*math.pi*(i+.5)/6), YK2+.07, q*6.3+.30*math.sin(2*math.pi*(i+.5)/6), .16) for x in GX for q in (-1, 1) for i in range(6)]+[(E.SAM[0], 1.645, q*E.SAM[1], .24) for q in (-1, 1)]
    A = np.array(N_); n = len(A); P = np.repeat(A[:, :3], 4, 0); uv = np.tile([(0., 0.), (1, 0), (1, 1), (0, 1)], (n, 1)); I = (np.arange(n)[:, None]*4+[0, 1, 2, 0, 2, 3]).reshape(-1, 3)
    i3d.yaz(f"{CIKTI}/salon_hale.i3d", {"P": P, "N": np.tile([0., 1, 0], (4*n, 1)), "UV": uv, "UV2": np.c_[np.repeat(A[:, 3], 4), np.zeros(4*n)], "C": np.full((4*n, 4), 255, np.uint8), "O": np.zeros(4*n), "I": I}, ad="salon_hale"); print("salon_hale", n)
GUNES = np.array([-.335, -.743, .579])                    # ışığın gidişi (KARAR 7, gündüz)
def huzme():
    """kuzey pencerelerinden inen gün: her pencereye iki çapraz yaprak (en × yol, boy × yol); UV.x enine, UV.y yol boyunca (0 pencere, 1 yer)"""
    P, N, UV, I = [], [], [], []
    for (g, R, a, sp), z in [(q, -ZN-.05) for q in PU]+[((g, *PY), -ZI-.05) for g in PYK]:
        m = np.array([g, (a+sp+R)/2, z]); h = (sp+R-a)/2; L = min((m[1]-.05)/-GUNES[1], (XW+.1-m[0])/GUNES[0] if GUNES[0] < 0 else 99)
        for e, w in (((1, 0, 0), R*.92), ((0, 1, 0), h*.92)):
            e = np.array(e, float); q = [m-e*w, m+e*w, m+e*w+GUNES*L, m-e*w+GUNES*L]; n = np.cross(e, GUNES); n /= np.linalg.norm(n); b = len(P); P += q; N += [n]*4; UV += [(0, 0), (1, 0), (1, L/10.), (0, L/10.)]; I += [(b, b+1, b+2), (b, b+2, b+3)]
    n = len(P); i3d.yaz(f"{CIKTI}/salon_huzme.i3d", {"P": np.array(P), "N": np.array(N), "UV": np.array(UV), "UV2": None, "C": np.full((n, 4), 255, np.uint8), "O": np.zeros(n), "I": np.array(I)}, ad="salon_huzme"); print("salon_huzme", n//4)
def bir2(*A):
    Q, T, n = [], [], 0
    for a in A: p, _, _, _, _, d = a.bir(); Q.append(p); T.append(d+n); n += len(p)
    return np.concatenate(Q), np.concatenate(T)
ISIK = dict(ortam=.020, ortam_g=.022, sekme=.16)
def yeniden(ad, yeni, L, W_, engel, dx=0., cift=False, tasi=None):
    """hazır süs ağının (azaltılmış) ışığını salonda yeniden pişirir"""
    a = i3d.oku(f"{CIKTI}/{ad}.i3d"); P = a["P"].astype(float); N = a["N"].astype(float); N /= np.linalg.norm(N, axis=1)[:, None]+1e-12; D = a["I"][:, [0, 2, 1]]
    if tasi is not None: P = P+np.asarray(tasi)
    R, G = pisir.isikla(P, N, D, L, W_, engel=engel, **ISIK)
    if cift: R2, G2 = pisir.isikla(P, -N, D, L, W_, engel=engel, **ISIK); R, G = np.maximum(R, .55*R2), np.maximum(G, .55*G2)
    C = a["C"].copy(); C[:, 0] = np.rint(np.clip(R, 0, 1)*255); C[:, 1] = np.rint(np.clip(G, 0, 1)*255); b = {k: v for k, v in a.items() if k != "b"}; b.update(P=P.astype(np.float32), C=C); q = i3d.yaz(f"{CIKTI}/{yeni}.i3d", b, ad=yeni); print(yeni, q["ucgen"], q["alt"], q["ust"], "r", np.percentile(R, [5, 50, 95]).round(3), "g", np.percentile(G, [5, 50, 95]).round(3), flush=True)
# ================================================================ dış
W3 = 3.66; EN = (17.1-W3)/6; XF = 11.5
def orta_goz():
    """cephenin ortası: kapı, kemer aynası, üçlü pencere; sıraların yükseklikleri P15 modülleriyle aynı"""
    eski = S.W; S.W = W3; r = np.random.default_rng(23); ag = Ag(); c = Cer(); cu = W3/2; kp = Acik(cu, 1.50, 0, 3.90); ky = Acik(cu, 1.62, 4.43, 4.43, 1.62)
    try:
        [serit(ag, c.kay(n=-.012), dort(*q), HR_, r, kir=.15) for q in ((-.02, cu-1.22, 0, 6.42), (cu+1.22, W3+.02, 0, 6.42), (-.02, cu-1.6, 6.42, 8.0), (cu+1.6, W3+.02, 6.42, 8.0))]; serit(ag, c.kay(n=-.012), dort(cu-1.22, cu+1.22, 3.62, 6.44), HR_, r, kir=.15); serit(ag, c.kay(n=-.012), dort(cu-1.6, cu+1.6, 7.46, 8.0), HR_, r); xs = [cu-1.6]+[cu+z+q*.38 for z in (-1.08, 0, 1.08) for q in (-1, 1)]+[cu+1.6]; [serit(ag, c.kay(n=-.012), dort(xs[i], xs[i+1], 6.4, 7.5), HR_, r) for i in range(0, 8, 2)]
        for z in (-1.08, 0, 1.08): q = kemer_k(cu+z, 7.06, .38, 8); [serit(ag, c.kay(n=-.012), [q[i], q[i+1], (q[i+1][0], 7.47), (q[i][0], 7.47)], HR_, r, n=c.N) for i in range(8)]
        sira(ag, c.kay(n=.035), 0., .52, 0, W3, [kp], r, "tas", 0, en=(.3, .6), kir=S.kir_yuz, pah=.022); S.orgu(ag, c, .52, 4.20, [kp], r, 0); kapi_cerceve(ag, c, cu, 1.2, 3.6, r, en=.28, derin=.50); S.kirpi(ag, c, 4.215, .068, r, 0, n=25); serit(ag, c, dort(0, W3, 4.20, 4.30), (7, 5, .35), r)
        silme(ag, c, [(.0, 4.283), (.075, 4.29), (.095, 4.315), (.095, 4.35), (.06, 4.375), (.05, 4.40), (0., 4.43)], 0, W3, r, MB, parca=1.2, uc=(False, False), kir=.12); S.orgu(ag, c, 4.43, 6.20, [Acik(cu, 1.62, 4.40, 4.43, 1.62)], r, 0, ust=True, bas=5)
        kemer(ag, c, cu, 4.44, 1.30, 1.60, 27, r, S.mal_kemer(r, 2), n0=.03, soffit=.05, boz=.12); serit(ag, c.kay(n=-.006), np.vstack([kemer_k(cu, 4.44, 1.32, 18)]), (12, 46, .30), r, n=c.N, kir=.1); f = c.kay(cu, 5.02, .004); S.hac(ag, f, 0, 0, .36, r, BOYA, h=.02); S.halka(ag, f, 0, -.03, .56, .035, .014, r, BOYA, n=32); [S.cicek(ag, f, s*.86, -.32, .13, 8, r, BOYA, h=.012) for s in (-1, 1)]
        silme(ag, c, [(.0, 6.20), (.05, 6.21), (.085, 6.245), (.085, 6.285), (.04, 6.31), (0., 6.33)], 0, W3, r, MB, parca=1.2, uc=(False, False), kir=.12); pe = [Acik(cu+z, .54, 6.36, 7.06, .54) for z in (-1.08, 0, 1.08)]; S.orgu(ag, c, 6.33, 7.60, pe, r, 0, ust=True, bas=11)
        for z in (-1.08, 0, 1.08): pen_dis(ag, c, cu+z, 6.44, 7.06, .38, r)
        sira(ag, c.kay(n=.012), 7.60, 7.67, -.05, W3-.05, [], r, "tugla", 0, en=(.28, .34)); S.kirpi(ag, c, 7.67, .07, r, 0, cik=.055, n=25, n0=.004); serit(ag, c.kay(n=.004), dort(0, W3, 7.60, 8.02), (7, 5, .35), r); sira(ag, c.kay(n=.060), 7.742, 7.81, .04, W3+.04, [], r, "tugla", 0, en=(.28, .34)); ca = Cer((0, 7.742, 0), (1, 0, 0), (0, 0, 1)); serit(ag, ca, dort(0, W3, 0, .058), (5, 19, .3), r); S.kirpi(ag, c, 7.81, .07, r, 0, cik=.055, n=25, n0=.050); serit(ag, c.kay(n=.050), dort(0, W3, 7.80, 7.90), (7, 5, .35), r)
        silme(ag, c, [(.05, 7.88), (.115, 7.89), (.135, 7.95), (.15, 7.99), (.15, 8.06), (.12, 8.075)], 0, W3, r, MB, parca=1.25, uc=(False, False), kir=.10); S.dam(ag, r, 0)
    finally: S.W = eski
    return ag
def pen_dis(ag, c, p, a, s, R, r):
    kemer_dolgu(ag, c, p, s, R+.004, R+.16, 8, n0=-.006); kemer(ag, c, p, s, R, R+.15, 15, r, S.mal_kemer(r, 2), n0=.012, soffit=.30, boz=.15)
    for q in (-1, 1):
        K = sorted((p+q*R, p+q*(R+.14))); tas(ag, c.kay(n=.014), dort(K[0], K[1], a, s), r, MB(r), pah=.01, sade=True, kir=.12); o = c((p+q*R, 0, .012)).reshape(3); U = -c.N if np.cross(-c.N, [0, 1, 0])@(-q*c.U) > 0 else c.N; cc = Cer(o, U); serit(ag, cc, dort(0, .30, a, s) if U@c.N < 0 else dort(-.30, 0, a, s), MB(r), r, kir=.2)
    silme(ag, c, [(0, a-.11), (.06, a-.10), (.07, a-.04), (.045, a), (0, a+.005)], p-R-.18, p+R+.18, r, MB, 1, kir=.15); cy = Cer(c((p, a, 0)).reshape(3), c.U, np.cross([0, 1, 0], c.U)); serit(ag, cy, dort(-R, R, -.01, .30) if cy.V@c.N < 0 else dort(-R, R, -.30, .01), MB(r), r, kir=.3)
    S.kafes(ag, c.kay(n=-.13), p-R, p+R, a, s, R, r, 1, hucre=.22); serit(ag, c.kay(n=-.24), np.vstack([kemer_k(p, s, R+.02, 10), [(p-R-.02, a), (p+R+.02, a)]]), (15, 43, .0), r, kir=.6, n=c.N)
KIR = lambda P: np.clip(.32*(1-ss(P[:, 1], .02, .9+.25*gur(P*[1, 0, 1], 1.7, 3)))+.12*np.clip(gur(P, .7, 2.), 0, 1)+.16*ss(P[:, 1], 4.4, 5.6)*(P[:, 1] < 6), 0, .5)
def almasik(ag, c, v0, v1, yari, acik, r):
    """sade almaşık örgü (öbür yüzler): iki taş, üç tuğla; yari(v): sıranın yatay sınırları (u0, u1)"""
    v = v0; t = 0
    while v < v1-.04:
        if t % 3 != 2: h = min(rs(r, .24, .31), v1-v); u0, u1 = yari(v+h); (sira(ag, c, v, v+h, u0, u1, acik, r, "tas", 0, en=(.38, .72), kir=KIR, sade="ucuz") if u1-u0 > .3 else 0); v += h
        else:
            for j in range(3):
                if v+.08 > v1: break
                u0, u1 = yari(v+.08); (sira(ag, c, v, v+.08, u0, u1, acik, r, "tugla", 0, en=(.36, .50), kir=lambda P: np.clip(KIR(P)+.2, 0, .55), derz=.022, sade="ucuz", kay=.5*(j % 2)) if u1-u0 > .3 else 0); v += .08
        t += 1
def govde(ag, c, K, acik, r):
    """derz gövdesi: K (u0, u1, v0, v1) dikdörtgeni, pencere boşlukları (kemer hariç tam dikdörtgen) dışarıda"""
    u0, u1, v0, v1 = K; xs = sorted([u0, u1]+[q for a in acik for q in (a.cu-a.w, a.cu+a.w)])
    for a, b in zip(xs[:-1], xs[1:]):
        k = [q for q in acik if abs(q.cu-(a+b)/2) < .02]
        if k: k = k[0]; serit(ag, c.kay(n=-.012), dort(a, b, v0, k.v0), HR_, r, kir=KIR); q = kemer_k(k.cu, k.vs, k.w, 6); [serit(ag, c.kay(n=-.012), [q[i], q[i+1], (q[i+1][0], v1), (q[i][0], v1)], HR_, r, n=c.N) for i in range(6)]
        else: serit(ag, c.kay(n=-.012), dort(a, b, v0, v1), HR_, r, kir=KIR, bol_=5)
def dis():
    r = np.random.default_rng(31); ag = Ag(); T = .60; x0, x1 = XW-T, XE; zo = ZI+T; L = x1-x0
    # yan sahın duvarları, eğik damları; orta sahnın pencereli üst duvarı ve beşik çatısı
    for s in (-1, 1):
        c = cer("z+", x0, zo) if s > 0 else cer("z-", x1, -zo); u = (lambda x: x-x0) if s > 0 else (lambda x: x1-x); ac = [Acik(u(g), PY[0], PY[1], PY[2], PY[0]) for g in (PYG if s > 0 else PYK)]; ag_ = [Acik(a.cu, a.w+.15, a.v0-.10, a.vs, a.w+.15) for a in ac]
        govde(ag, c, (0, L, 0, 5.45), ac, r); almasik(ag, c, .0, 5.40, lambda v: (0, L), ag_, r); [pen_dis(ag, c, a.cu, a.v0, a.vs, a.w, r) for a in ac]; silme(ag, c, [(0, 5.34), (.05, 5.35), (.09, 5.41), (.16, 5.45), (.16, 5.52), (0, 5.54)], -.05, L, r, MB, parca=1.6, kir=.12)
        w = L+.30; ck = Cer((x0-.25, 5.52, s*(zo+.30)) if s > 0 else (x1+.05, 5.52, s*(zo+.30)), (s, 0, 0), (0, 1.06, -s*4.15)); kiremit(ag, ck, w, math.hypot(1.06, 4.15), r, lod=1, kir=.15)
        c = cer("z+", x0, ZY) if s > 0 else cer("z-", x1, -ZY); ac = [Acik(u(g), R, a, sp, R) for g, R, a, sp in PU]; ag_ = [Acik(a.cu, a.w+.15, a.v0-.10, a.vs, a.w+.15) for a in ac]; govde(ag, c, (0, L, 6.4, 9.25), ac, r); almasik(ag, c, 6.45, 9.10, lambda v: (0, L), ag_, r); [pen_dis(ag, c, a.cu, a.v0, a.vs, a.w, r) for a in ac]; silme(ag, c, [(0, 9.04), (.05, 9.05), (.09, 9.12), (.18, 9.18), (.18, 9.26), (0, 9.28)], -.05, L, r, MB, parca=1.6, kir=.12)
        ck = Cer((x0-.30, 9.26, s*5.05) if s > 0 else (x1+.55, 9.26, s*5.05), (s, 0, 0), (0, 2.18, -s*5.05)); kiremit(ag, ck, L+.85, math.hypot(2.18, 5.05), r, lod=1, kir=.15)
    AL = lambda: (15, 0, rs(r, .15, .35))
    def saczalt(K):                                                    # damın altı: koyu kaplama, aşağı bakar
        K = np.asarray(K, float); n_ = np.cross(K[1]-K[0], K[2]-K[0]); K = K if n_[1] < 0 else K[::-1]; n_ = np.cross(K[1]-K[0], K[2]-K[0]); ag.ekle(K, [(0, 1, 2, 3)], np.c_[K[:, 0], K[:, 2]]/2, *AL(), .3, N=n_/np.linalg.norm(n_))
    for s in (-1, 1):
        y2 = lambda z: 9.26+(5.05-abs(z))*2.18/5.05-.05; y1 = lambda z: 5.52+(zo+.30-abs(z))*1.06/4.15-.05
        saczalt([(x0-.30, y2(5.05), s*5.05), (x1+.55, y2(5.05), s*5.05), (x1+.55, y2(0), 0), (x0-.30, y2(0), 0)]); saczalt([(x0-.25, y1(zo+.3), s*(zo+.30)), (x1, y1(zo+.3), s*(zo+.30)), (x1, y1(ZY), s*ZY), (x0-.25, y1(ZY), s*ZY)])
        for x, dy_ in ((x1+.53, 0), (x0-.28, 0)): kiris(ag, (x, y2(5.05)-.02, s*5.05), (x, y2(0)-.02, 0), (.05, .20), r, AL(), pah=.010, egri=.002, kes=6, kir=.2)
        kiris(ag, (x0-.23, y1(zo+.3)-.02, s*(zo+.30)), (x0-.23, y1(ZY)-.02, s*ZY), (.05, .16), r, AL(), pah=.010, egri=.002, kes=5, kir=.2)
        for x in np.arange(x0-.1, x1+.5, .62): kiris(ag, (x, y2(4.75)-.07, s*4.75), (x, y2(5.02)-.07, s*5.02), (.09, .11), r, AL(), pah=.010, egri=0, kir=.2); kiris(ag, (x, y1(zo-.02)-.07, s*(zo-.02)), (x, y1(zo+.27)-.07, s*(zo+.27)), (.09, .11), r, AL(), pah=.010, egri=0, kir=.2)
    boru(ag, np.stack([np.linspace(x0-.3, x1+.55, 24), 11.46+.015*np.sin(np.arange(24)*1.7), np.zeros(24)], 1), .10, r, (17, 25, .5), n=8)
    # batı yüzü: bazilika kesiti; apsis beş köşeli, külah damlı
    def yari(v): e = zo if v < 5.5 else max(4.70, zo-(v-5.5)*4.0) if v < 9.25 else 5.05*(1-(v-9.25)/2.18)-.04; return (-e, e)
    cw = cer("x+", 0, 0); cb = Cer((x0, 0, 0), (0, 0, 1)); serit(ag, cb.kay(n=-.012), [(-zo, 0), (zo, 0), (zo, 5.5), (4.70, 6.46), (4.70, 9.25), (0, 11.4), (-4.70, 9.25), (-4.70, 6.46), (-zo, 5.5)][:3]+[(-zo, 5.5)], HR_, r, kir=KIR, bol_=5); serit(ag, cb.kay(n=-.012), [(-zo, 5.5), (zo, 5.5), (4.70, 6.46), (-4.70, 6.46)], HR_, r); serit(ag, cb.kay(n=-.012), dort(-4.70, 4.70, 6.4, 9.25), HR_, r); serit(ag, cb.kay(n=-.012), [(-5.0, 9.25), (5.0, 9.25), (0, 11.42)], HR_, r)
    almasik(ag, cb, 0, 11.2, yari, [Acik(0, RA+.42, 0, 5.9)], r); R2 = RA+.62; fa = np.linspace(0, math.pi, 6); nok = [np.array([XW-R2*math.sin(a)*1.03, 0, R2*math.cos(a)]) for a in fa]
    for i in range(5): p, q = nok[i+1], nok[i]; w = np.linalg.norm(q-p); U = (q-p)/w; c = Cer(p, U) if np.cross(U, [0, 1, 0])@((p+q)/2-[XW, 0, 0]) > 0 else Cer(q, -U); govde(ag, c, (0, w, 0, 6.0), [], r); almasik(ag, c, 0, 5.92, lambda v: (0, w), [], r); silme(ag, c, [(0, 5.86), (.05, 5.87), (.12, 5.95), (.12, 6.03), (0, 6.05)], -.04, w+.04, r, MB, parca=1.2, kir=.1)
    tp = np.array([XW-.15, 7.35, 0]); 
    for i in range(5):
        p, q = [(k-[XW, 0, 0])*1.09+[XW, 6.02, 0] for k in (nok[i+1], nok[i])]; K = np.array([p, q, tp]); n_ = np.cross(q-p, tp-p); K = K if n_[1] > 0 else K[[1, 0, 2]]; n_ = n_*np.sign(n_[1])/np.linalg.norm(n_); ag.ekle(K, [(0, 1, 2)], K[:, [2, 1]]/2, 17, 23, .5, .2, N=n_)
        for t in np.linspace(0, 1, 6)[:-1]+.1: a = p+(q-p)*t; boru(ag, np.array([a+[0, .03, 0], a+(tp-a)*.93+[0, .03, 0]]), np.array([.075, .03]), r, (17, int(r.choice((21, 23, 25))), rs(r, .3, .8)), n=5)
    # ön yüzün arkasında kalan orta sahın alınlığı
    ce = Cer((XE+.10, 0, 0), (0, 0, -1)); serit(ag, ce.kay(n=-.012), dort(-4.7, 4.7, 7.9, 9.26), HR_, r); serit(ag, ce.kay(n=-.012), [(-5.0, 9.25), (5.0, 9.25), (0, 11.42)], HR_, r); al = [Acik(0, .60, 9.45, 9.95, .0)]; almasik(ag, ce, 8.05, 11.2, lambda v: yari(v), al, r); fm = Cer((XE+.12, 9.98, 0), (0, 0, -1)); fa = np.arange(24)*2*math.pi/24; tas(ag, fm.kay(n=.03), np.stack([.52*np.cos(fa), .52*np.sin(fa)], 1), r, (4, 13, .4), pah=.012, derin=.06); S.halka(ag, fm.kay(n=.03), 0, 0, .56, .11, .05, r, MB(r), n=24); S.hac(ag, fm.kay(n=.03), 0, .02, .30, r, MB(r), h=.03)
    # kapı önü: iki sıra eşik levhası
    cz = Cer((XE+.0, .004, 2.6), (1, 0, 0), (0, 0, -1)); serit(ag, cz.kay(n=-.003), dort(0, 3.0, 0, 5.2), HR_, r, kir=.4, n=cz.N); [sira(ag, cz.kay(n=.010), v, v+1.02, .0, 3.0, [], r, "tas", 0, en=(.8, 1.2), derz=.008, kir=.22, sade=True, mal=lambda r: (4, int(r.choice((11, 13, 0))), rs(r, .35, .7))) for v in np.arange(0, 5.1, 1.04)]
    return ag
def kirp(a, k):
    """k(P) → yeni P: iç duvarın önüne düşen köşeleri geri iter; orta sahının arkasında kalan (hiç görünmeyen) arka yüzleri atar"""
    P = a["P"].copy(); I = a["I"].reshape(-1, 3); x = P[:, 0] < XE+.04; P[x, 0] = XE+.04; gz = x & (np.abs(P[:, 2]) < 7.9) & ((np.abs(P[:, 2]) < 4.6) | (P[:, 1] < 5.4)); I = I[~gz[I].all(1)] if k else I
    return dict(a, P=P, I=I.astype(np.int32))
def dis_yaz():
    ek = dis(); P, N, UV, _, K, D = ek.bir(); O = np.rint(K[:, 0])+32*np.rint(K[:, 1]); b = {"P": P.astype(np.float32), "N": N.astype(np.float32), "UV": UV.astype(np.float32), "UV2": None, "C": np.rint(np.clip(np.c_[np.full((len(P), 2), .5), K[:, 3], K[:, 2]], 0, 1)*255).astype(np.uint8), "O": O.astype(np.float32), "I": D[:, [0, 2, 1]].astype(np.int32)}
    og = Ag(); og.kat(orta_goz(), dy(90), (XF, 0, W3/2)); P, N, UV, _, K, D = og.bir(); o = dict(b, P=P.astype(np.float32), N=N.astype(np.float32), UV=UV.astype(np.float32), C=np.rint(np.clip(np.c_[np.full((len(P), 2), .5), K[:, 3], K[:, 2]], 0, 1)*255).astype(np.uint8), O=(np.rint(K[:, 0])+32*np.rint(K[:, 1])).astype(np.float32), I=D[:, [0, 2, 1]].astype(np.int32))
    yg = Ag(); r_ = np.random.default_rng(5)
    for t, L_ in (((8.55, "cab")), ((-W3/2, "bac"))):
        for i, q in enumerate(L_):
            if q == "c": continue
            g = EN/2.5; u0, u1, m = (1.055, 1.63, 1.345) if q == "a" else (.815, 1.705, 1.25); tas(yg, Cer((XF-.003, 0, t-EN*i), (0, 0, -1)), np.array([(u0*g, 5.812), (u1*g, 5.812), ((m+.04)*g, 6.05), ((m-.04)*g, 6.05)]), r_, (2, 0, .55), pah=.008, derin=.012, sade=True, kir=.06)
    P, N, UV, _, K, D = yg.bir(); yg_ = dict(b, P=P.astype(np.float32), N=N.astype(np.float32), UV=UV.astype(np.float32), C=np.rint(np.clip(np.c_[np.full((len(P), 2), .5), K[:, 3], K[:, 2]], 0, 1)*255).astype(np.uint8), O=(np.rint(K[:, 0])+32*np.rint(K[:, 1])).astype(np.float32), I=D[:, [0, 2, 1]].astype(np.int32))
    o = kirp(o, True); x = (b["P"][:, 0] > XW-.03) & (b["P"][:, 0] < XW+.5) & (np.abs(b["P"][:, 2]) < 3.0) & (b["P"][:, 1] < 7.6); b["P"][x, 0] = XW-.03
    for k in ("k0", "k1"):
        Y = []
        for i, q in enumerate("cab"): Y.append((f"saray_cephe25_{q}", (XF, 0, 8.55-EN*i), 90, (EN/2.5, 1, 1)))
        for i, q in enumerate("bac"): Y.append((f"saray_cephe25_{q}", (XF, 0, -W3/2-EN*i), 90, (EN/2.5, 1, 1)))
        Y += [("saray_cephe_uc", (XF, 0, 8.55), 90, (1, 1, 1)), ("saray_cephe_uc", (XF-1.0, 0, -8.55), 270, (1, 1, 1))]; a = AV.topla(Y, k); kt = AV.kat(a); a = AV.boya(a); m = kt == 31; a["O"] = np.where(m, 0, a["O"]).astype(np.float32); a = kirp(a, True); a = AV.sakin(a, np.random.default_rng(44), .52 if k == "k0" else 9.); a = {x: v for x, v in a.items() if x != "b"}; a = i3d.birlestir([a, o, b, yg_]); a = AV.pay(a, [], 0., 128 if k == "k0" else 64); p_ = a["P"]; m = (p_[:, 0] > XE) & (p_[:, 0] < XF-.10) & (p_[:, 1] > 6.40) & (p_[:, 1] < 7.6) & (np.abs(p_[:, 2]) > 1.9) & (np.abs(p_[:, 2]) < 8.5); a["C"] = a["C"].copy(); a["C"][m, :2] = np.rint(a["C"][m, :2]*.34); AV.yaz("salon_dis_"+k, a)
def golge():
    K = []; T = .7
    for s in (-1, 1):
        z0, z1 = sorted((s*ZN, s*ZY)); K += [(XW, YK, z0, XE, 6.55, z1), (XW, 8.30, z0, XE, 9.3, z1)]; z0, z1 = sorted((s*(ZN+.12), s*(ZN+.34))); K += [(XW, 6.5, z0, XE, 6.85, z1), (XW, 8.02, z0, XE, 8.35, z1)]; xs = [XW]+[q for g in GX for q in (g-.46, g+.46)]+[XE]; K += [(xs[i], 6.85, z0, xs[i+1], 8.02, z1) for i in range(0, 10, 2)]; z0, z1 = sorted((s*ZN, s*ZY)); [K.append((x-.33, YS-.3, z0, x+.33, YK, z1)) for x in KX]
        z0, z1 = sorted((s*(ZN+.1), s*(ZI+.9))); K.append((XW-.8, 5.42, z0, XE+.5, 5.62, z1)); z0, z1 = sorted((s*ZI, s*(ZI+.6))); pn = PYG if s > 0 else PYK; K += [(XW-.6, 0, z0, XE+.5, PY[1]-.3, z1), (XW-.6, PY[2]+.62, z0, XE+.5, 5.5, z1)]; z0, z1 = sorted((s*(ZI+.10), s*(ZI+.30))); K += [(XW-.6, PY[1]-.35, z0, XE+.5, PY[1], z1), (XW-.6, PY[2]+.34, z0, XE+.5, PY[2]+.66, z1)]; xs = [XW-.6]+[q for g in pn for q in (g-PY[0], g+PY[0])]+[XE+.5]; K += [(xs[i], PY[1], z0, xs[i+1], PY[2]+.34, z1) for i in range(0, len(xs), 2)]
    K += [(XW-.9, 9.0, -5.1, XE+1.0, 9.3, 5.1), (XW-.9, 9.3, -3.0, XE+1.0, 10.5, 3.0), (XW-.6, 0, -8.55, XW-.05, 5.5, -RA), (XW-.6, 0, RA, XW-.05, 5.5, 8.55), (XW-.6, 5.5, -4.7, XW-.05, 9.2, 4.7), (XW-RA-.6, 0, -1.6, XW-RA-.1, 6.0, 1.6), (XW-RA-.3, 5.9, -2.2, XW, 6.3, 2.2), (XW-1.9, 0, -2.4, XW, 6.0, -RA-.1), (XW-1.9, 0, RA+.1, XW, 6.0, 2.4)]
    K += [(XE+.02, 0, -8.55, XF, 8.2, -1.6), (XE+.02, 0, 1.6, XF, 8.2, 8.55), (XE+.02, 3.6, -1.6, XF, 6.44, 1.6), (XE+.02, 7.36, -1.6, XF, 8.2, 1.6), (XE+.02, 0, -1.6, XF, 3.6, -1.2), (XE+.02, 0, 1.2, XF, 3.6, 1.6), (XE+.02, 8.2, -4.7, XE+.4, 9.2, 4.7)]+[(XE+.02, 6.44, a, XF, 7.36, b) for a, b in ((-.70, -.38), (.38, .70), (-1.6, -1.46), (1.46, 1.6))]
    # pencere kafesleri: güneş lekesi delikli düşsün
    def kafes_g(yer, u, a, s, R):                                      # yer(u0, u1, v0, v1) → kutu
        k = np.arange(-R+.20, R-.05, .24); y = np.arange(a+.20, s+R-.05, .24); return [yer(u+q-.022, u+q+.022, a, s+math.sqrt(max(R*R-q*q, 0))) for q in k]+[yer(u-R, u+R, v-.022, v+.022) for v in y]
    for g, R, a, sp in PU:
        for z in (-ZN-.24, ZN+.22): K += kafes_g(lambda u0, u1, v0, v1: (u0, v0, z, u1, v1, z+.02), g, a, sp, R)
    for s, pn in ((1, PYG), (-1, PYK)):
        for g in pn: z = s*(ZI+.20); K += kafes_g(lambda u0, u1, v0, v1: (u0, v0, z, u1, v1, z+.02), g, PY[1], PY[2], PY[0])
    for z, R, a, sp in PD: K += kafes_g(lambda u0, u1, v0, v1: (XE+.30, v0, u0, XE+.34, v1, u1), z, a, sp, R)
    P, _, _, _, _, D = kutu_ag(K).bir(); q = Ag(); [q.kat(kit15.silindir_ag(x, s*4.35, 0, 3.4, .29, 10)) for x in KX for s in (-1, 1)]; p2, _, _, _, _, d2 = q.bir(); P, D = np.concatenate([P, p2]), np.concatenate([D, d2+len(P)]); n = len(P); i3d.yaz(f"{CIKTI}/salon_g.i3d", {"P": P, "N": np.tile([0., 1, 0], (n, 1)), "UV": np.zeros((n, 2)), "UV2": None, "C": np.zeros((n, 4), np.uint8), "O": np.zeros(n), "I": D[:, [0, 2, 1]]}, ad="salon_g"); print("salon_g", len(D))
def gun():
    """pencerelerin arkasındaki gök: tek yüzlü, içeri bakar"""
    s = Sus(); q = []
    for g, R, a, sp in PU: q += [cer("z+", 0, -ZN-.36)(np.c_[np.vstack([kemer_k(g, sp, R, 10), [(g-R, a), (g+R, a)]]), np.zeros(13)]), cer("z-", 0, ZN+.36)(np.c_[np.vstack([kemer_k(-g, sp, R, 10), [(-g-R, a), (-g+R, a)]]), np.zeros(13)])]
    for g in PYG: q.append(cer("z-", 0, ZI+.36)(np.c_[np.vstack([kemer_k(-g, PY[2], PY[0], 10), [(-g-PY[0], PY[1]), (-g+PY[0], PY[1])]]), np.zeros(13)]))
    for g in PYK: q.append(cer("z+", 0, -ZI-.36)(np.c_[np.vstack([kemer_k(g, PY[2], PY[0], 10), [(g-PY[0], PY[1]), (g+PY[0], PY[1])]]), np.zeros(13)]))
    for z, R, a, sp in PD: q.append(cer("x-", XE+.54, 0)(np.c_[np.vstack([kemer_k(z, sp, R, 10), [(z-R, a), (z+R, a)]]), np.zeros(13)]))
    for K in q: s.ekle(K, [(0, i, i+1) for i in range(1, len(K)-1)], np.zeros((len(K), 2)), 0, 0, .5, 0.)
    sus_yaz("salon_gun", s, (), 0., 8)
if __name__ == "__main__":
    A = sys.argv[1:] or ["ic", "sus", "esya", "hali", "dis", "golge"]; L, W_ = lambalar(), pencereler()
    if {"ic", "sus", "esya", "hali"} & set(A):
        G = ic(); st = i3d.tasi({k: v for k, v in i3d.oku(P15+"/cikti/saray_set_k0.i3d").items() if k != "b"}, (-3.6, 0, 0), 0, (1, 1, 1)); print("iç", G.ucgen, flush=True)
        hu = i3d.oku(f"{CIKTI}/huzur_sus.i3d"); hp, hd = hu["P"].astype(float), hu["I"][:, [0, 2, 1]]; gp, _, _, _, _, gd = G.bir()
        if "ic" in A:
            g2 = Ag(); p, _, _, _, _, d = G.bir(); G.ekle(st["P"], [tuple(t) for t in st["I"][:, [0, 2, 1]]], st["UV"], 4, 11, .6, .1, N=st["N"]); pisir.yaz("salon_ic", G, L, W_, CIKTI, engel=(hp, hd), **ISIK)
        if "sus" in A: s, al = sus(); pisir.yaz_sus("salon_sus", s, L, W_, CIKTI, engel=(gp, gd), **ISIK); [alev(al, (E.SAM[0], 1.600, q*E.SAM[1]), .074) for q in (-1, 1)]; sus_yaz("salon_alev", al, (), 0., 8); gun(); hale(); huzme()
        if "esya" in A: yeniden("huzur_sus", "salon_taht", L, W_, (gp, gd)); yeniden("huzur_ipek", "salon_ipek", L, W_, (np.concatenate([gp, hp]), np.concatenate([gd, hd+len(gp)])), cift=True); yeniden("huzur_sancak", "salon_sancak", L, W_, (gp, gd), cift=True)
        if "hali" in A: yeniden("huzur_hali2", "salon_hali", L, W_, (np.concatenate([gp, hp]), np.concatenate([gd, hd+len(gp)])), tasi=(2.98, .012, 0))
    if "dis" in A: dis_yaz()
    if "golge" in A: golge()
