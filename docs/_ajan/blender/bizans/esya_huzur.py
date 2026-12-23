#!/usr/bin/env python3
"""esya_huzur.py (F2): huzur avlusunun süs eşyası. Kök: EMPEROR_POS (e), Godot ekseni; +x = taht önü (avlu).
  python3 esya_huzur.py [sus] [ipek] [hali] [alev] [sancak]
huzur_sus: taht, baldaken, şamdan, mangala masası, tabure, sancak askıları · huzur_ipek: perde, minder, örtü (iki yana sarılan ipek)
huzur_sancak: iki sancak (kumaş benzetimi) · huzur_hali: 23'ün halısı (kök: halının ortası) · huzur_alev: mum alevleri"""
import sys, math, numpy as np
from sus import *
R90 = kit15.dy(90)                                                       # yerel: x yan, z ön → dünya: z → +x
def haliC(t): return 0
# ---------------------------------------------------------------- yardımcılar
def pervaz(ag, x0, x1, z0, z1, prof, ads, u=1., ton=.5, kir=0., yuz="+z-z+x-x", o=(0, 0, 0), M=None):
    """dikdörtgenin çevresinde silme: prof [(dışa, y) …] alttan üste, köşeler gönyeli"""
    P = np.asarray(prof, float); M = np.eye(3) if M is None else M; o = np.asarray(o, float); S = ("kivrim", "orgu", "tas", "oyma", "mermer"); L = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; ads = [ads]*(len(P)-1) if isinstance(ads, str) else ads
    for y, (a, b, n) in {"+z": ((x0, z1), (x1, z1), (0, 1)), "-z": ((x1, z0), (x0, z0), (0, -1)), "+x": ((x1, z1), (x1, z0), (1, 0)), "-x": ((x0, z0), (x0, z1), (-1, 0))}.items():
        if y not in yuz: continue
        a, b, n = np.array(a, float), np.array(b, float), np.array(n, float); e = (b-a)/np.linalg.norm(b-a); i = 0
        while i < len(P)-1:
            j = i+1
            while j < len(P)-1 and ads[j] == ads[i]: j += 1
            q = P[i:j+1]; l = L[i:j+1]-L[i]; H = (SUS[ads[i]][1]-SUS[ads[i]][0])/2048; t = l/max(l[-1], 1e-6) if ads[i] in S else 1-np.abs((l/H % 2)-1); k = H/max(l[-1], 1e-6) if ads[i] in S else 1.; G, UV = [], []
            for (d, yy), tt in zip(q, t): A, B = a+n*d-e*d, b+n*d+e*d; G.append([[A[0], yy, A[1]], [B[0], yy, B[1]]]); w = np.linalg.norm(b-a); UV.append(sat(ads[i], np.array([-w/2-d, w/2+d])*k*u, np.full(2, tt)))
            ag.yama(np.einsum("ij,abj->abi", M, np.array(G))+o, np.array(UV), 35., ton, kir, cev=True); i = j
def topuz(ag, o, r, ad="altin", n=12, sap=.4, **k): t = np.linspace(-.5*math.pi+.25, .5*math.pi, 7); ag.torna([(r*sap, -r*1.25), (r*sap*1.2, -r*1.1)]+[(max(1e-4, r*math.cos(a)), r*math.sin(a)) for a in t], n, ad, o=o, **k)
def hac3(ag, o, s, kal=.012, M=None):
    """uçları açılan haç, kenarı pahlı"""
    M = np.eye(3) if M is None else M; K = []
    for a in range(4):
        c, n = math.cos(math.pi/2*(1-a)), math.sin(math.pi/2*(1-a)); L = 1.45 if a == 2 else 1.
        for p, q in ((.10, .10), (.62*L, .15), (1.*L, .30), (1.*L, -.30), (.62*L, -.15)): K.append((s*(p*c-q*n), s*(p*n+q*c)))
    K = np.array(K); D = kit15.ucgenle(K)
    for q in (-1, 1):
        ic = np.c_[K*.86, np.full(len(K), q*kal)]; ds = np.c_[K, np.zeros(len(K))]; ag.ekle(ic@M.T+o, [f if (q > 0) else f[::-1] for f in D], sat("altin", K[:, 0], .5+K[:, 1]*2), 0, 0, .6, 0., aci=30.)
        n = len(K); F = [(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]; alan = np.sum(K[:, 0]*np.roll(K[:, 1], -1)-np.roll(K[:, 0], -1)*K[:, 1]); F = F if (alan > 0) == (q > 0) else [f[::-1] for f in F]; ag.ekle(np.r_[ds, ic]@M.T+o, F, sat("altin", np.r_[K[:, 0], K[:, 0]], .5+np.r_[K[:, 1], K[:, 1]]*2), 0, 0, .5, 0., aci=30.)
def yaprakli(ph, y, n=8, k=.12): return k*np.cos(n*ph)
# ---------------------------------------------------------------- taht ve baldaken (yerel: ön +z, sonra döner)
SAM = (-.92, 1.02)                                                       # şamdanlar: halının başında, sütunların önünde
YB = .402                                                                 # basamağın üstü
def taht(ag):
    s = Sus(); zc = -3.86; a4 = lambda *z: list(z)
    # ön ayaklar + kolluk dikmesi
    def dikme(x, z, ust, r=.030): 
        P = [(r*1.7, YB), (r*1.75, YB+.03), (r*1.2, YB+.045), (r*1.5, YB+.075), (r*1.1, YB+.10), (r*.9, YB+.13), (r*1.25, YB+.20), (r*1.35, YB+.26), (r*.95, YB+.31), (r*1.3, YB+.33), (r*1.3, YB+.36)]; s.torna(P, 12, "altin", o=(x, 0, z), kir=lambda q: .25*ss(-q[:, 1], -YB-.12, -YB))
        P = [(r*1.0, YB+.48), (r*1.25, YB+.50), (r*.85, YB+.53), (r*.80, ust-.10), (r*1.2, ust-.07), (r*1.3, ust-.05), (r*.8, ust-.03), (r*.8, ust)]; s.torna(P, 12, "altin", o=(x, 0, z))
    for q in (-1, 1): dikme(q*.42, -3.56, 1.16); dikme(q*.42, -4.13, 1.62, .034); topuz(s, (q*.42, 1.205, -3.56), .040); topuz(s, (q*.42, 1.675, -4.13), .046); hac3(s, np.array([q*.42, 1.80, -4.13]), .055, .007)
    # oturak kuşağı (taşlı), altında kıvrım dallı pano, dipte pervaz
    pervaz(s, -.43, .43, -4.14, -3.55, [(0, YB+.36), (.020, YB+.37), (.022, YB+.38), (.010, YB+.385), (.010, YB+.455), (.022, YB+.46), (.022, YB+.475), (.0, YB+.485), (-.03, YB+.49)], a4("altin", "altin", "altin", "tas", "altin", "altin", "altin", "altin"), yuz="+z+x-x")
    pervaz(s, -.41, .41, -4.12, -3.575, [(.0, YB+.03), (.012, YB+.035), (.012, YB+.065), (-.012, YB+.08), (-.012, YB+.335), (.012, YB+.35), (.012, YB+.365)], a4("altin", "altin", "altin", "kivrim", "altin", "altin"), yuz="+z+x-x")
    # kolluklar: küçük sütun dizisi, üstünde kalın kol, önde aslan başı yerine sarmal
    for q in (-1, 1):
        s.boru([(q*.42, 1.16, z) for z in np.linspace(-4.10, -3.60, 6)], .021, "altin", 10); s.boru([(q*.42, 1.00, z) for z in np.linspace(-4.10, -3.58, 3)], .010, "altin", 6)
        for z in (-3.70, -3.845, -3.99): s.torna([(.016, .885), (.018, .90), (.009, .92), (.012, .955), (.009, .985), (.013, 1.0), (.009, 1.02), (.010, 1.09), (.017, 1.11), (.017, 1.145)], 8, "altin", o=(q*.42, 0, z))
        t = np.linspace(0, 1, 22); a = t*3.3*math.pi; r = .055*(1-t*.80); s.boru(np.stack([np.full(22, q*.42), 1.115+r*np.cos(a), -3.50+r*np.sin(a)], 1), .016*(1-.55*t), "altin", 7)
    # sırtlık: kemerli çerçeve (dışta kıvrım, içte taş kuşak)
    yk = 1.62; f = np.linspace(0, math.pi, 25); kemer = lambda R, z: np.r_[[(R, y, z) for y in np.linspace(.90, yk, 7)[:-1]], np.stack([R*np.cos(f), yk+R*np.sin(f), np.full(25, z)], 1), [(-R, y, z) for y in np.linspace(yk, .90, 7)[1:]]]
    zs = -4.13; s.kusak(kemer(.335, zs), .115, .040, "kivrim", (0, 0, 1), 1.09, kal=.07); s.kusak(kemer(.262, zs), .040, .054, "tas", (0, 0, 1), 1.55, kal=.07); s.kusak(kemer(.400, zs), .018, .052, "altin", (0, 0, 1), 1., kal=.09)
    G = np.stack([kemer(.405, zs-.05), kemer(.405, zs+.045)]); l = np.linspace(0, 2.6, G.shape[1]); s.yama(G, np.stack([sat("altin", l, np.full(len(l), t)) for t in (0, .7)]), 40.)          # dış kalınlık
    K = kemer(.40, zs-.05)[:, :2]; s.ekle(np.c_[K, np.full(len(K), zs-.05)], [t_[::-1] for t_ in kit15.ucgenle(K)], sat("altin", K[:, 0], (K[:, 1]*2) % 1), 0, 0, .3, .2)
    topuz(s, (0, yk+.45, zs), .036); hac3(s, np.array([0, yk+.60, zs]), .085, .010)
    for a in (35, 62, 118, 145): a = math.radians(a); topuz(s, (.425*math.cos(a), yk+.425*math.sin(a), zs), .018, n=8)
    # ayaklık
    pervaz(s, -.27, .27, -3.44, -3.10, [(.012, YB), (.014, YB+.018), (.0, YB+.026), (.0, YB+.075), (.014, YB+.082), (.014, YB+.095), (-.02, YB+.098)], a4("altin", "altin", "orgu", "altin", "altin", "altin"))
    ag.kat(s, R90)
def baldaken(ag):
    s = Sus(); ZF, ZB, X = -2.985, -4.17, .795; yk = 2.40; ust = 3.20
    for x in (-X, X):
        for z in (ZF, ZB):
            s.kutu((x-.080, YB, z-.080), (x+.080, YB+.055, z+.080), {"*": "altin"}, .008)
            s.torna([(.076, YB+.055), (.078, YB+.075), (.060, YB+.085), (.055, YB+.10), (.068, YB+.112), (.066, YB+.13), (.046, YB+.145)], 16, "altin", o=(x, 0, z), kir=.12)
            s.torna([(.0435, YB+.14), (.0440, 1.0), (.0425, 1.40)], 16, "porfir", o=(x, 0, z), kir=lambda q: .30*ss(-q[:, 1], -YB-.35, -YB)); s.torna([(.044, 1.385), (.052, 1.395), (.052, 1.41), (.046, 1.42), (.046, 1.46), (.052, 1.47), (.052, 1.485), (.043, 1.495)], 16, "altin", o=(x, 0, z)); s.torna([(.0425, 1.49), (.0395, 2.17)], 16, "porfir", o=(x, 0, z))
            s.torna([(.041, 2.155), (.052, 2.165), (.050, 2.18), (.043, 2.19), (.050, 2.23), (.066, 2.285), (.078, 2.315)], 24, "altin", o=(x, 0, z), yiv=lambda ph, y: .13*np.abs(np.cos(4*ph))*ss(y, 2.19, 2.28)-.05); s.kutu((x-.082, 2.312, z-.082), (x+.082, 2.355, z+.082), {"*": "altin"}, .010)
    # kemerler ve köşelikler
    d = .062                                                              # yarı kalınlık
    def yuz(c, U, N, w, r):
        """c: kemer merkezi (dış yüzde), U yatay, w yarı genişlik, r iç yarıçap"""
        U, N = np.asarray(U, float), np.asarray(N, float); c = np.asarray(c, float); f = np.linspace(math.pi, 0, 25); al = np.stack([r*np.cos(f), yk+r*np.sin(f)], 1)
        ys = np.r_[np.arange(yk, ust-.01, .0625), ust]; ic = np.where(ys < yk+r-1e-6, np.sqrt(np.maximum(r**2-(ys-yk)**2, 0)), 0); tt = 1-np.abs(((ys-yk)*8) % 2-1); tt[-1] = 1-abs(((ust-yk)*8) % 2-1); T = np.linspace(0, 1, 6)
        for yon in (-1, 1):                                               # köşelik: 6 cm'lik yatay bantlar (doku aynalanarak sürer)
            xs = (ic[:, None]*(1-T)+w*T)*yon; xs = xs if yon > 0 else xs[:, ::-1]; G = c+xs[..., None]*U+np.array([0, 1, 0])*ys[:, None, None]; UV = np.stack([sat("altin", x_, np.full(6, t_)) for x_, t_ in zip(xs, tt)]); s.yama(G, UV, 180., .40, .12, cev=True); s.yama(G-N*2*d, UV, 180., .3, .15)
        A = c+al[:, :1]*U+np.array([0, 1, 0])*al[:, 1:]; s.yama(np.stack([A, A-N*2*d]), np.stack([sat("altin", f*r, np.full(25, t)) for t in (0, 1)]), 180., .4, .2, cev=False)          # kemer altı
        Rk = r+.052; K = np.stack([Rk*np.cos(f), yk+Rk*np.sin(f)], 1); Y = c+K[:, :1]*U+np.array([0, 1, 0])*K[:, 1:]; L = math.pi*Rk
        s.kusak(Y[::-1], .100, .016, "kivrim", N, round(L*(.125/.100)*4)/4/L, kal=.018); K = np.stack([(r+.006)*np.cos(f), yk+(r+.006)*np.sin(f)], 1); s.kusak((c+K[:, :1]*U+np.array([0, 1, 0])*K[:, 1:])[::-1], .014, .022, "altin", N, 1., kal=.024)
        for q_ in (-1, 1):                                                # köşelikte madalyon
            m = c+U*q_*w*.80+np.array([0, ust-.115, 0]); B = np.stack([U, N, np.cross(U, N)], 1); s.torna([(.062, .0), (.062, .010), (.052, .016), (.046, .010), (.030, .012), (.016, .022), (.0005, .026)], 16, "altin", o=m, M=B)
    yuz((0, 0, ZF+d), (1, 0, 0), (0, 0, 1), X, X-.075); yuz((0, 0, ZB-d), (-1, 0, 0), (0, 0, -1), X, X-.075)
    zm, w = (ZF+ZB)/2, (ZF-ZB)/2; yuz((X+d, 0, zm), (0, 0, -1), (1, 0, 0), w, w-.075); yuz((-X-d, 0, zm), (0, 0, 1), (-1, 0, 0), w, w-.075)
    # korniş
    pervaz(s, -X-d, X+d, ZB-d, ZF+d, [(0, ust-.004), (.020, ust), (.022, ust+.014), (.008, ust+.020), (.008, ust+.082), (.030, ust+.088), (.055, ust+.105), (.060, ust+.118), (.060, ust+.128), (.044, ust+.134), (.044, ust+.225), (.066, ust+.232), (.085, ust+.250), (.085, ust+.264), (.0, ust+.300), (-.22, ust+.315)], ["altin"]*3+["orgu"]+["altin"]*5+["kivrim"]+["altin"]*5)
    pervaz(s, -X+d, X-d, ZB+d, ZF-d, [(0, ust-.01), (-.0, ust+.05)], "altin", yuz="")
    # dilimli kubbe, topuz, haç; köşelerde ateş çanağı biçimli topuzlar
    t = np.linspace(0, 1, 13); y0 = ust+.31; R = .50; pr = [(R*1.06, y0), (R*1.08, y0+.02), (R*1.02, y0+.035)]+[(max(.02, R*math.cos(a*1.50)), y0+.04+.52*math.sin(a*math.pi/2)) for a in t[:-1]]+[(.030, y0+.565)]; s.torna(pr, 48, "altin", o=(0, 0, zm), yiv=lambda ph, y: .045*(np.abs(np.cos(6*ph))**.7-.6)*ss(y, y0+.03, y0+.08), aci=50.)
    for i in range(12): a = (i+.5)*math.pi/6; y = np.linspace(0, .93, 10); r = R*np.cos(y*1.50)*.985; s.boru(np.stack([r*np.cos(a), y0+.045+.52*np.sin(y*math.pi/2), zm+r*np.sin(a)], 1), .009, "altin", 5, uc=False)
    topuz(s, (0, y0+.63, zm), .050, n=16); hac3(s, np.array([0, y0+.82, zm]), .105, .012)
    for x in (-X, X):
        for z in (ZF, ZB): topuz(s, (x, ust+.385, z), .044)
    for z in (ZF-.02, ZB+.02): s.boru([(x, 2.30, z) for x in np.linspace(-X+.02, X-.02, 5)], .0085, "altin", 8)          # perde çubukları
    ag.kat(s, R90)
def samdan(ag, x, z, don=0.):
    s = Sus()
    for i in range(3):
        a = i*2*math.pi/3+don; t = np.linspace(0, 1, 9); r = .05+.155*t**1.2; y = .20-.165*t**1.6+.02*np.sin(t*6); s.boru(np.stack([r*np.cos(a), y, r*np.sin(a)], 1), .020-.006*t, "tunc", 8); s.torna([(.012, .0), (.027, .003), (.030, .014), (.024, .028), (.010, .036)], 10, "tunc", o=(.205*math.cos(a), 0, .205*math.sin(a)))
    s.torna([(.030, .115), (.058, .13), (.062, .16), (.050, .20), (.030, .225), (.026, .25), (.040, .27), (.042, .285), (.022, .30), (.0175, .34), (.0165, .52), (.030, .535), (.040, .56), (.030, .585), (.017, .60), (.0155, .84), (.028, .855), (.036, .88), (.028, .905), (.0155, .92), (.0145, 1.14), (.026, 1.155), (.034, 1.18), (.024, 1.20), (.020, 1.22), (.050, 1.255), (.105, 1.275), (.128, 1.295), (.130, 1.303), (.118, 1.300), (.050, 1.290), (.036, 1.295), (.036, 1.33), (.028, 1.332)], 20, "tunc", yiv=lambda ph, y: .05*np.cos(8*ph)*ss(y, .30, .34)*ss(-y, -1.14, -1.10))
    r = np.random.default_rng(abs(int(x*100+z*10+500))); f = [r.uniform(0, 6) for _ in range(5)]
    s.torna([(.029, 1.325), (.0290, 1.36), (.0275, 1.45), (.0270, 1.565), (.0265, 1.585), (.022, 1.590), (.012, 1.582), (.0005, 1.580)], 20, "mum", yiv=lambda ph, y: .07*np.sin(3*ph+f[0]+y*3)*ss(y, 1.40, 1.58)+.16*np.clip(np.cos(ph-f[1]), 0, 1)**14*ss(y, 1.38, 1.44)+.18*np.clip(np.cos(ph-f[2]), 0, 1)**14*ss(y, 1.48, 1.53)); s.boru([(0, 1.578, 0), (.001, 1.595, .001), (.003, 1.606, .001)], .0022, "oyma", 5)
    ag.kat(s, np.eye(3), (x, .008, z))
def masa(ag, o):
    s = Sus(); r = np.random.default_rng(7)
    for i in range(4): z0 = -.35+i*.175; s.kutu((-.55, .672, z0+.0015), (.55, .708+r.uniform(-.0015, .0015), z0+.1735), {"*": "ceviz"}, .005, ton=r.uniform(.3, .7), u0=r.uniform(0, 1), bos=("-y",))
    for q in (-1, 1): s.kutu((q*.545-.022, .664, -.362), (q*.545+.022, .713, .362), {"*": "ceviz"}, .008, ton=.35, u0=.3*q)
    pervaz(s, -.485, .485, -.285, .285, [(0, .545), (.006, .548), (.006, .672)], ["ceviz", "oyma"], ton=.62); pervaz(s, -.485, .485, -.285, .285, [(.004, .530), (.014, .536), (.014, .548), (.004, .552)], "ceviz", ton=.4)
    for x in (-.475, .475):
        for z in (-.275, .275):
            s.torna([(.026, 0), (.036, .008), (.038, .03), (.026, .05), (.030, .075), (.034, .10), (.034, .145), (.024, .155), (.018, .175), (.030, .235), (.035, .31), (.030, .38), (.020, .44), (.026, .455), (.033, .465), (.026, .478), (.022, .49), (.034, .505), (.036, .53)], 12, "ceviz", o=(x, 0, z), kir=lambda q: .5*ss(-q[:, 1], -.12, 0), ton=.45); s.torna([(.0355, .112), (.0365, .114), (.0365, .130), (.0355, .132)], 12, "tunc", o=(x, 0, z)); s.kutu((x-.036, .53, z-.036), (x+.036, .672, z+.036), {"*": "ceviz"}, .006, ton=.4)
        s.kutu((x-.016, .108, -.25), (x+.016, .140, .25), {"*": "ceviz"}, .006, ton=.4, kir=.2)
    s.kutu((-.46, .110, -.018), (.46, .138, .018), {"*": "ceviz"}, .006, ton=.5, kir=.2)
    # mangala tahtası: on iki çukur, iki hazne
    w, h = .475, .20; xs = np.unique(np.r_[np.linspace(-w, w, 118)]); zs = np.linspace(-h, h, 52); X, Z = np.meshgrid(xs, zs); y = np.full(X.shape, .783)
    for i in range(6):
        for q in (-.09, .09): d = np.hypot(X+.3-i*.12, Z-q)/.050; y = np.minimum(y, .783-.030*np.sqrt(np.clip(1-d**2, 0, 1)))
    for q in (-.42, .42): d = ((np.abs(X-q)/.043)**4+(np.abs(Z)/.150)**4); y = np.minimum(y, .783-.032*np.sqrt(np.clip(1-d, 0, 1)))
    e = np.minimum(w-np.abs(X), h-np.abs(Z)); y -= .010*np.clip(1-e/.010, 0, 1)**2; G = np.stack([X, y, Z], -1)[::-1]; t = 1-np.abs(((Z[::-1]+h)/.09375) % 2-1); kr = .55*np.clip((.783-y[::-1]-.004)/.03, 0, 1); s.yama(G, sat("ceviz", X+.4, t), 180., .28, kr.ravel())
    pervaz(s, -w, w, -h, h, [(.004, .708), (.006, .716), (-.002, .724), (-.002, .762), (.0, .773)], "ceviz", ton=.25)
    ico = [(0, 1, .0)]; ph = np.linspace(0, 2*math.pi, 8)[:-1]
    def tane(x, yy, z, q, a): 
        P = [(0, .0065, 0)]+[(.0105*math.cos(t), .001, .0078*math.sin(t)) for t in ph]+[(0, -.005, 0)]; n = len(ph); F = [(0, 1+(i+1) % n, 1+i) for i in range(n)]+[(n+1, 1+i, 1+(i+1) % n) for i in range(n)]; P = np.array(P)@kit15.dy(a).T; uv = {0: sat("mum", .3, .5), 1: sat("porfir", .4, .5), 2: sat("altin", .3, .5)}[q]; s.ekle(P+[x, yy, z], F, np.tile(uv, (n+2, 1)), 0, 0, r.uniform(.35, .75), 0.)
    for i in range(6):
        for q in (-.09, .09):
            for j in range(int(r.integers(2, 6))): a = r.uniform(0, 6.3); d = r.uniform(.004, .024); tane(-.3+i*.12+d*math.cos(a), .783-.030*math.sqrt(1-(d/.05)**2)+.006+.004*(j > 2), q+d*math.sin(a), int(r.integers(2)), r.uniform(0, 180))
    for q in (-.42, .42):
        for j in range(9): tane(q+r.uniform(-.018, .018), .758+.004*(j % 2), r.uniform(-.10, .10), int(r.integers(2)), r.uniform(0, 180))
    # katlanır tabure: çapraz ayaklar, deri oturak (yer: masanın +z yanı)
    c = np.array([0, 0, .75])
    for x in (-.17, .17):
        for q in (-1, 1): t = np.linspace(0, 1, 9); s.boru(np.stack([np.full(9, x+q*.010), .012+.415*t, .75+q*(-.20+.40*t+.035*np.sin(t*2*math.pi))], 1), .0155, "ceviz", 7, kir=lambda P: .4*ss(-P[:, 1], -.12, 0)); topuz(s, (x+q*.010, .452, .75+q*.20), .021, "tunc", 8)
        s.torna([(.012, -.026), (.018, -.022), (.018, .022), (.012, .026)], 10, "tunc", o=(x, .220, .75), M=kit15.dz(90))
    for q in (-1, 1): s.boru([(x, .422, .75+q*.20) for x in np.linspace(-.20, .20, 4)], .014, "ceviz", 7); s.boru([(x, .018, .75+q*.20) for x in np.linspace(-.19, .19, 4)], .013, "ceviz", 7, kir=.3)
    u, v = np.linspace(-.165, .165, 9), np.linspace(-1, 1, 15); U, V = np.meshgrid(u, v); y = .436-.052*(1-V**2)*(1-.25*(U/.165)**2)+.004*np.sin(U*40)*(1-V**2); G = np.stack([U, y, .75+V*.215], -1); UV = np.stack([U+.3, sat("deri", 0, .5+V*.45)[..., 1]], -1)
    s.yama(G[::-1], UV[::-1], 180., .55, .10); s.yama(G-[0, .007, 0], UV, 180., .3, .3)
    for q in (-1, 1): t = np.linspace(-1.1, 1.9, 7); s.yama(np.stack([np.stack([u, .422+.017*np.cos(a)*np.ones(9), .75+q*(.20+.017*np.sin(a))*np.ones(9)], -1) for a in t])[::(-1 if q > 0 else 1)], np.stack([sat("deri", u+.3, np.full(9, .2+.1*i)) for i in range(7)]), 180., .5, .1)
    ag.kat(s, np.eye(3), o)
SY, SZ, SX = 4.42, 3.43, -4.10                                              # sancak çubuğu: yükseklik, ±z, x
def aski(ag):
    """duvara gömülü demir kol, ucunda çubuk; çubuğun ucunda püskül"""
    for q in (-1, 1):
        z = q*SZ; ag.kutu((-4.52, SY-.11, z-.045), (-4.455, SY+.09, z+.045), {"*": "tunc"}, .010, ton=.2); t = np.linspace(0, 1, 9)
        ag.boru(np.stack([-4.46+t*.36, SY+.05+0*t, np.full(9, z)], 1), .013, "tunc", 8, ton=.2); ag.boru(np.stack([-4.46+t*.30, SY-.09+.13*t**2, np.full(9, z)], 1), .009, "tunc", 6, ton=.2)
        ag.boru([(SX, SY+.034, z+w) for w in np.linspace(-.62, .62, 9)], .0155, "ceviz", 10); [topuz(ag, (SX, SY+.034, z+w*.655), .030, "altin", 12, M=kit15.dx(-90 if w > 0 else 90)@np.diag([1., 1, 1])) for w in (-1, 1)]
        for i in range(9): w = -.52+i*.13; a = np.linspace(0, 2*math.pi, 11); ag.boru(np.stack([SX+.024*np.cos(a), SY+.022+.026*np.sin(a), np.full(11, z+w)], 1), .0032, "altin", 5, uc=False)
        for w in (-1, 1): 
            c = np.array([SX+.010, SY-.02, z+w*.60]); ag.boru([c+[0, .05, 0], c+[.004, -.16, 0], c+[0, -.38, w*.01]], .0048, "altin", 6); ag.torna([(.006, 0), (.017, -.010), (.019, -.026), (.012, -.040), (.017, -.048)][::-1], 10, "altin", o=c+[0, -.37, w*.01]); ag.torna([(.034, -.205), (.030, -.17), (.017, -.048)], 14, "altin", o=c+[0, -.37, w*.01], yiv=lambda ph, y: .10*np.cos(14*ph), kir=.15)
def sus():
    a = Sus(); taht(a); baldaken(a); [samdan(a, SAM[0], q*SAM[1], .5*q) for q in (-1, 1)]; masa(a, (.6, .010, 4.2)); aski(a); e = engel("avlu_yapi_g"); yaz("huzur_sus", a, e, 0., 144, kapali_kir)
# ---------------------------------------------------------------- ipek: 0,5 m doku karesi
IU = lambda x, y: np.stack([np.asarray(x, float)/.5, -np.asarray(y, float)/.5], -1)
def perde(ag, c, w, a, L, n, y0, y1, U, N, tohum=1, m=72, k=44, bol=None, sal=.006):
    """c(t), w(t), a(t): t 0 üst … 1 alt; orta çizgi (U boyunca m), yarı en, kıvrım derinliği; L: bezin eni; n: kıvrım sayısı"""
    r = np.random.default_rng(tohum); t = np.linspace(0, 1, k); u = np.linspace(-1, 1, m+1); T, S = np.meshgrid(t, u, indexing="ij"); f = r.uniform(0, 6, 6); ph = math.pi*n*S+.9*np.sin(S*3+f[0])+.55*np.sin(T*5+S*2+f[1])*ss(T, .05, .5); gen = 1+.35*np.sin(S*4.3+f[2]+T*1.4); d = a(T)*gen*(np.sin(ph)+.22*np.sin(2*ph+f[3])); x = c(T)+w(T)*(S+.10/n*np.sin(2*ph)); y = y0+(y1-y0)*T+(0 if bol is None else bol(S, T))
    G = np.asarray(U, float)*x[..., None]+np.asarray(N, float)*d[..., None]+np.array([0, 1, 0])*y[..., None]; return G, IU(S*L/2, (y-y0)), sal*ss(T, .02, 1.)
def ipek():
    s = Sus(); X = .795; ZF, ZB = -2.985+.03, -4.17
    # arka perde
    G, UV, sl = perde(s, lambda t: 0*t, lambda t: .74+.02*t, lambda t: .012+.030*t, 1.9, 13, 2.29, YB+.02, (1, 0, 0), (0, 0, 1), 3, 110, 30); s.yama(G+[0, 0, ZB+.03], UV, 180., .40, .0, cev=False, sal=sl)
    # ön perdeler: iki yana toplanmış, kordonla bağlı; bağın üstünde torbalanır
    for q in (-1, 1):
        yb = .56; c = lambda t: np.interp(t, [0, .2, .42, yb, .66, 1], [.44, .50, .62, .725, .70, .665]); w = lambda t: np.interp(t, [0, .2, .42, yb, .66, 1], [.31, .25, .14, .035, .075, .115]); a = lambda t: np.interp(t, [0, .2, .42, yb, .66, 1], [.012, .035, .050, .022, .040, .048])
        G, UV, sl = perde(s, c, w, a, 1.15, 9, 2.29, YB+.025, (1, 0, 0), (0, 0, 1), 11+q, 84, 58); G = G*[q, 1, 1]+[0, 0, ZF]; s.yama(G, UV*[1, 1], 180., .5, 0., cev=q < 0, sal=sl*.6)
    # sırtlık döşemesi (kapitone), minderler, ayaklık minderi
    f = np.linspace(0, math.pi, 21); R, yk, zs = .245, 1.62, -4.10; K = np.r_[[(R, y) for y in np.linspace(.90, yk, 8)[:-1]], np.stack([R*np.cos(f), yk+R*np.sin(f)], 1), [(-R, y) for y in np.linspace(yk, .90, 8)[1:]]]; m = np.array([0, 1.36]); T = np.linspace(0, 1, 13)[:, None, None]; q = m+(K[None]-m)*T; bom = .035*np.sqrt(np.clip(1-T[..., 0]**3, 0, 1)); kap = .012*np.cos(q[..., 0]*math.pi/.075)*np.cos(q[..., 1]*math.pi/.095); s.yama(np.concatenate([q, (zs+bom-kap*np.clip(4*(1-T[..., 0]), 0, 1))[..., None]], -1), IU(q[..., 0], q[..., 1]), 180., .55, 0.)
    s.yastik((0, .955, -3.86), (.385, .070, .265), lambda G: IU(G[..., 0]+.12, G[..., 2]*1.0+G[..., 1]), n=(40, 16), us=(5., 2.8), bur=.007, tohum=2); s.yastik((0, .515, -3.27), (.245, .030, .155), lambda G: IU(G[..., 0]+.12, G[..., 2]+G[..., 1]), n=(32, 10), us=(5., 2.8), bur=.004, tohum=5)
    s.yastik((0, 1.185, -4.02), (.215, .165, .060), lambda G: IU(G[..., 0]+.125, G[..., 1]+.12), M=kit15.dx(-14), n=(36, 16), us=(3.4, 2.4), bur=.008, tohum=8)
    # basamağın örtüsü: üst yüzü kaplar, önden bir karış sarkar
    kv = np.array([(-4.27, .4075), (-3.6, .4080), (-2.96, .4085), (-2.905, .4060), (-2.886, .392), (-2.880, .345), (-2.882, .27), (-2.884, .20)]); kv = np.stack([np.interp(np.linspace(0, 7, 29), np.arange(8), kv[:, i]) for i in (0, 1)], 1); l = np.r_[0, np.cumsum(np.hypot(*np.diff(kv, axis=0).T))]; xx = np.linspace(-.715, .715, 41); sark = np.clip((.40-kv[:, 1])/.2, 0, 1)[:, None]; G = np.stack([np.repeat(xx[None], 29, 0), np.repeat(kv[:, 1:], 41, 1)+.0016*np.sin(xx*23+1)[None]*(1-sark), kv[:, :1]+sark*(.008+.008*np.sin(xx*19+.7))[None]], -1); s.yama(G, IU(np.repeat(xx[None], 29, 0), -np.repeat(l[:, None], 41, 1)), 180., .42, .12, cev=False)
    a = Sus(); a.kat(s, R90)
    # masa örtüsü: mangala tahtasının altında, iki uçtan sarkar, saçaklı
    o = np.array([.6, .010, 4.2]); hx_ = .572; kv = np.array([(-hx_-.004, .43), (-hx_-.007, .50), (-hx_-.006, .58), (-hx_-.004, .66), (-hx_+.002, .705), (-hx_+.014, .7175), (-.45, .7135), (-.2, .7125), (0, .7125)]); kv = np.r_[kv, (kv*[-1, 1])[::-1][1:]]; l = np.r_[0, np.cumsum(np.hypot(*np.diff(kv, axis=0).T))]; z = np.linspace(-.235, .235, 25); r = np.random.default_rng(4); f = r.uniform(0, 6, 4)
    d = np.clip((.70-kv[:, 1])/.27, 0, 1)[:, None]*(.010*np.sin(z*30+f[0])+.007*np.sin(z*53+f[1]))[None]*1.; sg = np.sign(kv[:, 0])[:, None]; G = np.stack([kv[:, :1]+sg*(d+np.abs(d)*.6), np.repeat(kv[:, 1:], 25, 1)+0*d, z[None]*(1-.0*d)], -1); a.yama(G+o, IU(np.repeat(z[None], len(kv), 0)+.125, np.repeat(l[:, None], 25, 1)), 180., .45, .05, cev=True)
    for q in (0, -1): e = G[q]+o; [sacak(a, e[i], e[i+1], .055, lambda t: ((.245, .245), (.255, .262)), .006, np.random.default_rng(i), gen=.0045) for i in range(24)]
    for i, U in enumerate(a.UV):                                           # saçak ipleri sırma: madalyon halkasının altın yerinden
        if len(U) == 6: a.UV[i] = np.array([[.03+.002*(j % 2), .245+.004*(j//2)] for j in range(6)])
    yaz("huzur_ipek", a, engel("avlu_yapi_g", "huzur_sus"), 0., 128, kapali_kir, cift=True)
    # bağ kordonları süs ağında olsaydı ipeğe gömülürdü: kalın halka, süs atlası
# ---------------------------------------------------------------- halı (kök: halının ortası, x boyu 9, z eni 1,6)
def hali(L=9.0, ad="huzur_hali"):
    """L: x boyu (2,25'in katı: desen uçta tam biter). Salonun halısı (KARAR 12): 11,25 m, kapıdan kürsü basamağına"""
    s = Sus(); W = 1.6; nx, nz = int(round(L/.0375)), 40; x = np.linspace(-L/2, L/2, nx+1); z = np.linspace(-W/2, W/2, nz+1); z = np.sign(z)*W/2*(np.abs(z)/(W/2))**.85; X, Z = np.meshgrid(x, z, indexing="ij"); Q = np.stack([X, 0*X, Z], -1).reshape(-1, 3); g = lambda f, k: gur(Q*[f, 1, f], 1., k).reshape(X.shape)
    e = np.minimum(L/2-np.abs(X), W/2-np.abs(Z)); kal = .010*np.sqrt(np.clip(e/.012, 0, 1)); dal = .0045*g(1.3, 2.)+.0025*g(4.2, 5.)
    # buruşmalar: atkı boyunca üç dört küçük kabarma, köşede kıvrılma; ortası basıla basıla yassı
    for xk, zk, a, b, boy in ((-2.95, .35, .35, .010, .55), (1.15, -.45, -.25, .012, .50), (2.75, .50, .5, .013, .45), (3.75, -.20, .12, .010, .65), (-.6, .62, -.6, .007, .30)):
        u = (X-xk)*math.cos(a)+(Z-zk)*math.sin(a); v = -(X-xk)*math.sin(a)+(Z-zk)*math.cos(a); dal += b*np.exp(-(u/.055)**2-(v/boy)**4)*(1+.4*np.sin(v*9))
    for sx, sz, h in ((1, 1, .030), (1, -1, .012), (-1, 1, .0)): d = np.clip(1-np.hypot(X-sx*L/2, Z-sz*W/2)/.22, 0, 1); dal += h*d**1.6
    y = kal+np.maximum(dal, -.004); zx = Z+.012*np.sin(X*1.1+.6)+.008*np.sin(X*2.9); G = np.stack([X, y, zx], -1); UV = np.stack([(X+L/2)/2.25, .5+Z/W*.997], -1); iz = .34*np.clip(1-(np.abs(Z)/.42)**2, 0, 1)*(.55+.45*g(1.7, 9.))+.24*np.clip(g(.9, 3.), 0, 1)+.10; s.yama(G, UV, 180., .5+.08*g(2., 8.).ravel(), np.clip(iz, 0, 1).ravel(), cev=True)
    r = np.random.default_rng(12)
    for q in (0, nx):
        for i in range(nz): sacak(s, G[q, i], G[q, i+1], .085, lambda t: ((.1, .0125), (.1, .0135)), .0105, r, asagi=(1 if q else -1, -.10, 0), gen=.0062, dal=.6)
    for i, U in enumerate(s.UV):
        if len(U) == 6: s.UV[i] = np.array([[.004+.0002*j, .188] for j in range(6)]); s.P[i][2:, 1] = np.minimum(s.P[i][2:, 1], .006)+r.uniform(0, .003)
    yaz(ad, s, (), -.012, 96)
def alev():
    """iki mumun alevi: sivri damla, köşe rengi yok (malzemesi ışır)"""
    s = Sus()
    for q in (-1, 1): s.torna([(.0004, 1.592), (.0062, 1.602), (.0088, 1.616), (.0080, 1.632), (.0050, 1.652), (.0022, 1.672), (.0004, 1.688)], 10, "mum", o=(SAM[0], .008, q*SAM[1]))
    yaz("huzur_alev", s, (), 0., 16)
# ---------------------------------------------------------------- sancak: 1,2 × 2,85 m ağır ipek, kumaş benzetimi (Blender)
def sancak():
    import bpy
    W, H, nx, ny = 1.2, 2.85, 44, 104; L = []
    for si, q in enumerate((-1, 1)):
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; r = np.random.default_rng(31+si); u, v = np.linspace(-.5, .5, nx+1), np.linspace(0, 1, ny+1); U, V = np.meshgrid(u, v); en = .90
        # başlangıç: halkalarda toplanmış, düzgün kıvrımlı; benzetim ağırlığını ve kırışını verir
        nk = 4; dal = np.sin(U*2*math.pi*nk+r.uniform(0, 6))*.045+np.sin(U*2*math.pi*(nk*2-1)+r.uniform(0, 6))*.012; P = np.stack([U*W*en, dal*(.35+.65*V)+r.normal(0, .001, U.shape), -V*H*.985], -1).reshape(-1, 3)
        me = bpy.data.meshes.new("s"); F = [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]; me.from_pydata(P.tolist(), [], F); ob = bpy.data.objects.new("s", me); sc.collection.objects.link(ob)
        g = ob.vertex_groups.new(name="pin"); ust = [i for i in range(nx+1) if i % 5 == 2 or i in (0, nx)]; g.add(ust, 1.0, "REPLACE")
        # duvar: bez duvara yaslanamasın
        d = bpy.data.meshes.new("d"); d.from_pydata([(-3, .30, -5), (3, .30, -5), (3, .30, 2), (-3, .30, 2)], [], [(0, 1, 2, 3)]); do = bpy.data.objects.new("d", d); sc.collection.objects.link(do); do.modifiers.new("c", "COLLISION")
        m = ob.modifiers.new("Cloth", "CLOTH"); c = m.settings; c.quality = 8; c.mass = .38; c.tension_stiffness = 22; c.compression_stiffness = 18; c.shear_stiffness = 9; c.bending_stiffness = .55; c.tension_damping = 8; c.bending_damping = .6; c.air_damping = 1.6; c.vertex_group_mass = "pin"; m.collision_settings.use_self_collision = False
        bpy.ops.object.effector_add(type="WIND", location=(q*.6, -2, -1.2), rotation=(math.radians(-90), 0, 0)); w = bpy.context.object; w.field.strength = 26; w.field.noise = 3.5; w.field.seed = 5+si; bpy.ops.object.effector_add(type="TURBULENCE", location=(0, 0, -1)); w2 = bpy.context.object; w2.field.strength = 5; w2.field.size = .8; w2.field.seed = 9+si
        sc.frame_end = 70
        for f in range(1, 64):
            if f == 34: w.field.strength = 6; w2.field.strength = 2
            sc.frame_set(f)
        e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); Q = np.zeros(len(e.vertices)*3); e.vertices.foreach_get("co", Q); Q = Q.reshape(ny+1, nx+1, 3); print("sancak", q, Q.reshape(-1, 3).min(0).round(3), Q.reshape(-1, 3).max(0).round(3), flush=True)
        # yerel: x yan, −y öne (duvar +y) → dünya: öne = +x, yan = −z (avludan bakınca sağ)
        G = np.stack([SX-Q[..., 1], SY-.004+Q[..., 2], q*SZ-Q[..., 0]], -1); L.append((G, U, V))
    a = Sus()
    for si, (G, U, V) in enumerate(L):
        q = (-1, 1)[si]; a.yama(G, np.stack([U+.5, V*.998+.001], -1), 180., .5+.0*U.ravel(), .10*ss(V, .9, 1.).ravel(), cev=False, sal=.012*ss(V, .05, 1.)*(1+.4*np.abs(U)*2))
        # üst kıvrım (çubuğun kılıfı) ve sırma saçak
        e = G[-1]; r = np.random.default_rng(si)
        for i in range(nx): sacak(a, e[i], e[i+1], .115, lambda t: ((.5, .004), (.5, .006)), .0075, r, gen=.0055, dal=.5)
    for i, U in enumerate(a.UV):
        if len(U) == 6: a.UV[i] = np.array([[.5+.003*(j % 2), .0085+.0006*(j//2)] for j in range(6)]); a.U2[i] = np.full((6, 2), (.013, 0.))
    yaz("huzur_sancak", a, engel("avlu_yapi_g", "huzur_sus"), 0., 128, kapali_kir, cift=True)
if __name__ == "__main__":
    for a in sys.argv[1:] or ["sus", "ipek", "hali", "alev"]: globals()[a]()
