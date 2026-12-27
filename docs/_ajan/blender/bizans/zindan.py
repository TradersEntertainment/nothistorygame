#!/usr/bin/env python3
"""zindan.py (F2): CELL_START hücresi. Kök: CELL_START (−19,4; 0; −26), Godot ekseni. İç 4 × 3,2 × 6,4 (duvar gövdeleri _build_cell'deki kutular), parmaklık x +2, kapı aralığı z ±0,8.
  P15=… CIKTI=… python3 zindan.py  → zindan_k0.i3d, zindan_g.i3d. Kit malzemesi (IST3D katmanları); taş, ahşap ve demir kurucuları P15 kit15."""
import os, sys, math, numpy as np
BU = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, BU); P15 = os.environ["P15"]; CIKTI = os.environ["CIKTI"]; sys.path.insert(0, P15+"/arac")
import i3d, kit15
from kit15 import *
DEM = lambda r: (21, int(r.choice((0, 34, 43))), rs(r, .10, .45)); AH = lambda r: (15, 0, rs(r, .15, .55)) if r.random() < .6 else (14, int(r.choice((18, 19, 43))), rs(r, .2, .55))
def dagit(ag): 
    P, N, UV, U2, K, D = ag.bir(); return P, N, UV, K, D
def yaz_kit(ad, ag, engel=(), zemin=0., isin=160, dusuk=None):
    """kit15.Ag → .i3d (CUSTOM0: katman + 32·palet + 4096·nem + 262144·gevşeklik)"""
    P, N, UV, U2, K, D = ag.bir(); Q, T, b = [], [], 0
    for p, d in engel: Q.append(p); T.append(np.asarray(d)+b); b += len(p)
    r, g = kit15.isik(P, N, D, (), zemin, isin, golge=(np.concatenate(Q), np.concatenate(T)) if Q else None)
    O = np.rint(K[:, 0])+32*np.rint(K[:, 1])+4096*np.rint(K[:, 4]*63)+262144*np.rint(K[:, 5]*63); a = {"P": P, "N": N, "UV": UV, "UV2": None, "C": np.rint(np.clip(np.stack([r, g, K[:, 3], K[:, 2]], 1), 0, 1)*255).astype(np.uint8), "O": O, "I": D[:, [0, 2, 1]]}
    b = i3d.yaz(f"{CIKTI}/{ad}.i3d", a, ad=ad); print(ad, b["ucgen"], b["alt"], b["ust"], os.path.getsize(f"{CIKTI}/{ad}.i3d")//1024, "KB", flush=True); return a
def yaz_golge(ad, kutular):
    P, _, _, _, _, D = kutu_ag(kutular).bir(); n = len(P); i3d.yaz(f"{CIKTI}/{ad}.i3d", {"P": P, "N": np.tile([0., 1, 0], (n, 1)), "UV": np.zeros((n, 2)), "UV2": None, "C": np.zeros((n, 4), np.uint8), "O": np.zeros(n), "I": D[:, [0, 2, 1]]}, ad=ad); print(ad, len(D))
def duvar(ag, c, u0, u1, v0, v1, acik, r, kir, en=(.24, .62), h=(.15, .30), ton=None):
    """sıralı moloz: harç yatağı + taş sıraları; ara ara tuğla dolgu"""
    serit(ag, c.kay(n=-.014), dort(u0, u1, v0, v1), (7, 5, .30), r, kir=kir, n=c.N, bol_=6) if not acik else [serit(ag, c.kay(n=-.014), dort(a, b, e, f), (7, 5, .30), r, kir=kir, n=c.N, bol_=3) for a, b, e, f in acik_bol(u0, u1, v0, v1, acik)]
    v = v0
    while v < v1-.02:
        d = min(rs(r, *h), v1-v); d = v1-v if v1-v-d < .10 else d
        if r.random() < .12 and d > .14: sira(ag, c, v, v+d*.33, u0, u1, acik, r, "tugla", 1, en=(.24, .34), kir=kir, sade=True); sira(ag, c, v+d*.33, v+d*.66, u0, u1, acik, r, "tugla", 1, en=(.24, .34), kir=kir, sade=True, kay=.5); v += d*.66; continue
        sira(ag, c, v, v+d, u0, u1, acik, r, "tas", 0, en=en, derz=.018, kir=kir, sade="ucuz", mal=ton); v += d
def acik_bol(u0, u1, v0, v1, acik):
    a = acik[0]; x0, x1, y0, y1 = a.cu-a.w, a.cu+a.w, a.v0, a.vs; return [q for q in ((u0, x0, v0, v1), (x1, u1, v0, v1), (x0, x1, v0, y0), (x0, x1, y1, v1)) if q[1]-q[0] > .01 and q[3]-q[2] > .01]
def saman(ag, r, n, merkez, yari, y0=.0, boy=(.10, .34)):
    """saman: alçak kabartı üstünde tek tek saplar"""
    nx, nz = 26, 30; X, Z = np.meshgrid(np.linspace(-1, 1, nx+1), np.linspace(-1, 1, nz+1), indexing="ij"); P = np.stack([merkez[0]+X*yari[0], 0*X, merkez[1]+Z*yari[1]], -1); g = gur(P.reshape(-1, 3), 1.6).reshape(X.shape); e = np.clip(1.10-np.hypot(np.abs(X)**1.3, np.abs(Z)**1.3)+.22*g, 0, 1); h = .115*ss(e, .0, .55)*(.72+.38*gur(P.reshape(-1, 3), 3.1, 4.).reshape(X.shape)); P[..., 1] = y0-.012+h
    i = np.arange(nx)[:, None]*(nz+1)+np.arange(nz); F = np.stack([i, i+1, i+nz+2, i+nz+1], -1).reshape(-1, 4); F = F[(h.ravel()[F] > .004).any(1)]; ag.ekle(P.reshape(-1, 3), [tuple(f) for f in F], P.reshape(-1, 3)[:, [0, 2]]*1.3, 18, 35, .60, .25)
    k = 0; from scipy.interpolate import RegularGridInterpolator as RG; hy = RG((np.linspace(-1, 1, nx+1), np.linspace(-1, 1, nz+1)), h, bounds_error=False, fill_value=0.)
    while k < n:
        x, z = r.uniform(-1.12, 1.12, 2); q = float(hy((x, z)))
        if q < .012 and r.random() < .82: continue
        L = rs(r, *boy); a = r.uniform(0, math.pi); egim = r.normal(0, .16)+(.25 if r.random() < .08 else 0); d = np.array([math.cos(a)*math.cos(egim), math.sin(egim), math.sin(a)*math.cos(egim)]); o = np.array([merkez[0]+x*yari[0], y0+q+.004+abs(math.sin(egim))*L/2+r.uniform(0, .012), merkez[1]+z*yari[1]]); w = rs(r, .0022, .0042); s = np.cross(d, [0, 1, 0]); s /= np.linalg.norm(s); u = np.cross(s, d); m = d*L*.5; bk = u*rs(r, -.012, .012)
        Q = np.array([o-m-s*w, o-m+s*w, o+bk-s*w, o+bk+s*w, o+m-s*w*.7, o+m+s*w*.7]); ag.ekle(Q, [(0, 1, 3, 2), (2, 3, 5, 4)], np.c_[[0, .01, 0, .01, 0, .01], [0, 0, .1, .1, .2, .2]]+r.random(2), 22, int(r.choice((35, 41, 40, 35))), rs(r, .25, .85), rs(r, 0, .25), N=u+[0, .3, 0]); k += 1
def yuvkutu(ag, a, b, r, mal, kir=.1, **k): blok(ag, Cer(((a[0]+b[0])/2, a[1], (a[2]+b[2])/2)), None, r, mal, **k)
def hucre():
    r = np.random.default_rng(1453); ag = Ag(); dg = Ag(); H = 3.2
    kir = lambda P: np.clip(.18+.42*np.clip(1-P[:, 1]/.75, 0, 1)*(.6+.5*(gur(P, 1.3)+1)/2)+.22*np.clip(gur(P, .8, 3.), 0, 1)+.28*ss(P[:, 1], 2.3, 3.2), 0, .9); dkir = lambda P: np.clip(.10+.38*np.clip(1-P[:, 1]/.5, 0, 1)+.16*np.clip(gur(P, .8, 3.), 0, 1), 0, .8)
    # iç yüzler: batı (mazgallı), güney, kuzey
    mz = Acik(3.0, .26, 1.95, 2.40); cb = Cer((-2.0, 0, 3.0), (0, 0, -1)); duvar(ag, cb, 0, 6.0, 0, H, [mz], r, kir); ck = Cer((2.0, 0, 3.0), (-1, 0, 0)); duvar(ag, ck, 0, 4.0, 0, H, [], r, kir); cg = Cer((-2.0, 0, -3.0), (1, 0, 0)); duvar(ag, cg, 0, 4.0, 0, H, [], r, kir)
    # dış yüzler
    db = Cer((-2.4, 0, -3.4), (0, 0, 1)); mzd = Acik(3.4, .20, 2.0, 2.36); duvar(dg, db, 0, 6.8, 0, H+.62, [mzd], r, dkir); duvar(dg, Cer((-2.4, 0, 3.4), (1, 0, 0)), 0, 4.4, 0, H+.25, [], r, dkir); duvar(dg, Cer((2.0, 0, -3.4), (-1, 0, 0)), 0, 4.4, 0, H+.25, [], r, dkir)
    for cs, K in ((Cer((-2.4, 0, 3.4), (1, 0, 0)), [(0, 3.44), (4.4, 3.44), (4.4, 3.40), (0, 3.82)]), (Cer((2.0, 0, -3.4), (-1, 0, 0)), [(0, 3.44), (4.4, 3.44), (4.4, 3.82), (0, 3.40)])): serit(dg, cs.kay(n=-.004), K, (0, 0, .4), r, kir=.2)
    for z in (-3.4, 3.0): cc = Cer((2.0, 0, z+.4), (0, 0, -1)); duvar(dg, cc, 0, .4, 0, H+.25, [], r, dkir, en=(.2, .4))          # duvar başları (parmaklık yanı)
    # mazgal: derin boğaz, iki demir
    for s in (-1, 1): z = -0+s*.23; co = Cer((-2.4, 0, z), (1, 0, 0)) if s < 0 else Cer((-2.0, 0, z), (-1, 0, 0)); serit(ag, co, dort(-.01, .41, 1.93, 2.42), (1, 0, .35), r, kir=.35)
    ag.ekle([(-2.41, 1.97, .26), (-1.99, 1.97, .26), (-1.99, 1.97, -.26), (-2.41, 1.97, -.26)], [(0, 1, 2, 3)], [(0, 0), (.2, 0), (.2, .26), (0, .26)], 4, 11, .3, .5); ag.ekle([(-2.41, 2.38, .26), (-1.99, 2.38, .26), (-1.99, 2.38, -.26), (-2.41, 2.38, -.26)], [(3, 2, 1, 0)], [(0, 0), (.2, 0), (.2, .26), (0, .26)], 1, 0, .2, .6)
    for z in (-.08, .08): boru(ag, [(-2.22, 1.95, z), (-2.22, 2.40, z)], .011, r, DEM(r), n=6, uc=False)
    for c_, w, v, a_ in ((cb, .40, 2.40, ag), (db.kay(u=.4), .34, 2.36, dg)): tas(a_, c_.kay(n=.012), dort(3.0-w, 3.0+w, v, v+.17), r, (1, 0, .5), pah=.018, sade=True, kir=.3)
    # döşeme: iri kaba levhalar
    cz = Cer((-2.02, .0, 3.02), (1, 0, 0), (0, 0, -1)); serit(ag, cz.kay(n=.002), dort(0, 4.10, 0, 6.04), (18, 0, .35), r, kir=.45, n=cz.N, bol_=8); v = 0.
    zk = lambda P: np.clip(.26+.34*np.clip(gur(P, .7, 2.), 0, 1)+.30*np.exp(-np.maximum(P[:, 0]+2.0, 0)/.3), 0, .85)
    while v < 6.0: d = min(rs(r, .38, .66), 6.02-v); d = 6.02-v if 6.02-v-d < .25 else d; sira(ag, cz.kay(n=.012), v, v+d, 0, 4.08, [], r, "tas", 0, en=(.42, .95), derz=.022, kir=zk, sade="ucuz", mal=lambda r: ((8, 0), (9, 0), (1, 0))[int(r.integers(3))]+(rs(r, .1, .5),)); v += d
    # parmaklık: dövme demir çubuklar, üç yassı kuşak, perçinler, taş eşik ve ahşap lento
    X = 2.0
    for s in (-1, 1):
        zz = [s*(.8+k*.4) for k in range(6)]
        for z in zz:
            b = r.normal(0, .004, 5); boru(ag, [(X+b[i], y, z+b[(i+2) % 5]) for i, y in enumerate((.03, .8, 1.5, 2.2, 3.02))], .0175, r, DEM(r), n=8, uc=False, kir=lambda P: .55*np.clip(1-P[:, 1]/.35, 0, 1))
        for z in [s*(1.0+k*.4) for k in range(5)]: boru(ag, [(X, .03, z), (X, 3.02, z)], .0125, r, DEM(r), n=6, uc=False)          # aradaki ince çubuk (görünüş; çarpışma eski)
        a, b = sorted((s*.775, s*2.98))
        for y in (.24, 1.46, 2.66):
            kiris(ag, (X+.024, y, a), (X+.024, y, b), (.050, .012), r, DEM(r), pah=.003, egri=.002, kir=.15); [civi(ag, Cer((X+.030, y, z), (0, 0, -1)), .013, r) for z in zz]
    kiris(ag, (X, .030, -3.0), (X, .030, 3.0), (.24, .075), r, mal=(4, 13, .35), pah=.018, kir=.45); kiris(ag, (X, 3.14, -3.12), (X, 3.14, 3.12), (.26, .26), r, AH(r), pah=.022, egri=.010, kir=.30)
    # açık duran kapı kanadı: sağ parmaklığın dışına yaslanmış
    for k in range(5): z = .84+k*.37; boru(ag, [(X+.115, .07, z), (X+.115, 2.12, z)], .0145, r, DEM(r), n=7, uc=True)
    for y in (.12, 1.05, 2.06): kiris(ag, (X+.128, y, .81), (X+.128, y, 2.36), (.050, .012), r, DEM(r), pah=.003, egri=.001, kir=.15); [civi(ag, Cer((X+.134, y, .84+k*.37), (0, 0, -1)), .012, r) for k in range(5)]
    for z in (.82, 2.35): kiris(ag, (X+.115, .06, z), (X+.115, 2.12, z), (.040, .016), r, DEM(r), pah=.003)
    for y in (.45, 1.75): boru(ag, [(X+.115+.025*math.cos(a), y+(.03*i/12), .80+.025*math.sin(a)) for i, a in enumerate(np.linspace(0, 2*math.pi, 12))], .008, r, DEM(r), n=5)
    t = np.linspace(0, 2*math.pi, 14); boru(ag, np.stack([X+.15+.0*t, 1.05-.055+.055*np.cos(t), 2.22+.055*np.sin(t)], 1), .0075, r, DEM(r), n=6, uc=False, kapali=True)          # kapı halkası
    kutu = [((X+.112, .98, 2.24), (.10, .15, .035))]
    # tavan: meşe kirişler, üstünde kaplama; dışta kiremit
    for i, z in enumerate(np.linspace(-2.72, 2.72, 8)): kiris(ag, (-2.06, 3.13+rs(r, -.01, .01), z+rs(r, -.03, .03)), (2.10, 3.13+rs(r, -.01, .01), z+rs(r, -.03, .03)), (.17, .20), r, AH(r), pah=.018, egri=.014, kir=.28, uc=(False, False))
    z = -3.02; ct = Cer((-2.05, 3.245, 0), (1, 0, 0), (0, 0, 1))                                      # N = −y: alttan görünür
    while z < 3.02: w = min(rs(r, .17, .27), 3.06-z); tahta(ag, ct, 0., 4.12, z+.004, z+w-.004, .03, r, AH(r), 0, dik=False, kir=.25); z += w
    ck = Cer((2.32, 3.36, 0), (0, 0, -1), np.array([-1, .10, 0])/math.hypot(1, .10)); cc = Cer((2.32, 3.36, 3.62), (0, 0, -1), np.array([-1, .10, 0])/math.hypot(1, .10)); kiremit(dg, cc, 7.24, 5.0, r, lod=1, kir=.2)
    serit(dg, cc.kay(n=-.02), dort(0, 7.24, 0, 5.0), (17, 23, .3), r, kir=.5); serit(dg, Cer((2.32, 3.33, -3.62), (0, 0, 1), np.array([-1, .10, 0])/math.hypot(1, .10)), dort(0, 7.24, 0, 5.0), (15, 0, .2), r, kir=.5)
    for z in np.linspace(-3.4, 3.4, 11): kiris(dg, (1.90, 3.27, z), (2.36, 3.265, z), (.07, .08), r, AH(r), pah=.008, egri=0)          # saçak mertekleri
    # duvarda: iki halka ve zincir, çentikler, raf
    for z, L in ((-1.55, .62), (1.30, .48)):
        o = np.array([-1.985, 1.28, z]); blok_ = tas(ag, Cer(o-[0, .06, -.05], (0, 0, -1)), dort(-.045, .055, 0, .11), r, DEM(r), pah=.008, sade=True, derin=.02); ph = np.linspace(0, 2*math.pi, 13)[:-1]; boru(ag, np.stack([o[0]+.022+0*ph, o[1]-.045+.045*np.cos(ph), o[2]+.045*np.sin(ph)], 1), .008, r, DEM(r), n=6, uc=False, kapali=True)
        y = o[1]-.095
        for i in range(int(L/.040)): f = np.stack([.0085*np.cos(ph), .026*np.sin(ph), 0*ph], 1); f = f if i % 2 else f[:, [2, 1, 0]]; x_ = o[0]+.030+.012*math.sin(i*.9); boru(ag, f+[x_, y-.040*i, o[2]+.006*math.sin(i*1.7)], .0045, r, DEM(r), n=5, uc=False, kapali=True)
        ye = y-.040*int(L/.040)-.04; f = np.stack([.040*np.cos(ph)+.03, 0*ph, .040*np.sin(ph)], 1); boru(ag, f+[o[0], ye, o[2]], .0085, r, DEM(r), n=6, uc=False, kapali=True)
    for g in range(7):                                                   # gün çentikleri: beşli demetler
        for k in range(4 if g < 6 else 2): u = .55+g*.20+k*.033; kiris(ag, cg((u, 1.42+rs(r, -.01, .01), .010)).reshape(3), cg((u+rs(r, -.006, .006), 1.55+rs(r, -.01, .01), .010)).reshape(3), (.006, .003), r, (7, 11, .95), pah=.0008, egri=0, kir=0.)
        if g < 6: kiris(ag, cg((.53+g*.20, 1.44, .012)).reshape(3), cg((.67+g*.20, 1.53, .012)).reshape(3), (.006, .003), r, (7, 11, .95), pah=.0008, egri=0, kir=0.)
    saman(ag, r, 2600, (-.80, .0), (1.12, 1.52), .012)
    # kova: çıtalı, iki demir çember, ip kulp
    o = np.array([.9, .012, -2.1]); n = 13
    for i in range(n):
        a = i*2*math.pi/n; b = (i+1)*2*math.pi/n-.018; R0, R1 = .150, .195; h = .40+rs(r, -.004, .004); q = lambda R, a, y: (o[0]+R*math.cos(a), o[1]+y, o[2]-R*math.sin(a)); m = AH(r); P = [q(R0, a, 0), q(R0, b, 0), q(R1, b, h), q(R1, a, h), q(R0-.018, a, .02), q(R0-.018, b, .02), q(R1-.018, b, h), q(R1-.018, a, h)]; uv = np.c_[[0, .04, .05, 0]*2, [0, 0, .2, .2]*2]+r.random(2); ag.ekle(P, [(0, 1, 2, 3), (5, 4, 7, 6), (3, 2, 6, 7), (1, 5, 6, 2), (4, 0, 3, 7)], uv, *m, lambda P: .15+.4*np.clip(1-(P[:, 1]-o[1])/.12, 0, 1), aci=30.)
    for y, R in ((.07, .159), (.31, .186)): torna(ag, [(R, y-.016), (R+.006, y-.015), (R+.006, y+.015), (R+.002, y+.016)], 20, r, DEM(r), o=o, aci=40.)
    ph = np.linspace(0, 2*math.pi, 21)[:-1]; ag.ekle([o+[.163*math.cos(a), .14, .163*math.sin(a)] for a in ph], [(0, i+1, i) for i in range(1, 19)], np.c_[np.cos(ph), np.sin(ph)]*.08, 18, 34, .2, .6)          # içinde su
    t = np.linspace(0, math.pi, 12); boru(ag, np.stack([o[0]+.198*np.cos(t), o[1]+.40+.02*np.sin(t), o[2]+.21*np.sin(t)], 1), .007, r, (22, 41, .4), n=5)
    # testi, kâse, ekmek kabuğu
    torna(ag, [(.045, 0), (.075, .02), (.092, .08), (.085, .14), (.048, .20), (.036, .225), (.040, .26), (.050, .275), (.044, .276), (.030, .25)], 18, r, (6, 19, .5), o=(1.35, .014, -1.75), kir=.2, aci=60.); torna(ag, [(.030, 0), (.055, .008), (.082, .040), (.085, .050), (.078, .049), (.050, .020), (.0, .016)], 16, r, (14, 18, .5), o=(1.10, .014, -1.42), kir=.2, aci=60.)
    # kandil: kirişe asılı küçük demir yağ kandili (ışığın yeri 0; 2,6; 0)
    boru(ag, [(0, 3.05, 0), (.002, 2.80, .001), (0, 2.62, 0)], .004, r, DEM(r), n=5); torna(ag, [(.006, 0), (.042, .006), (.062, .024), (.066, .034), (.058, .033), (.035, .018), (.0, .014)], 16, r, (21, 40, .4), o=(0, 2.50, 0), kir=.3, aci=60.); [boru(ag, [(.060*math.cos(a), 2.532, .060*math.sin(a)), (0, 2.63, 0)], .0028, r, DEM(r), n=4) for a in (0, 2.1, 4.2)]
    yaz_kit("zindan_dis", dg, (), 0., 128); P, _, _, _, _, D = dg.bir()
    import pisir; from sus import Sus, yaz; AL = [((.0, 2.532, .0), .045)]; a = Sus(); h = .045; a.torna([(.0004, 0), (.18*h, .16*h), (.27*h, .40*h), (.24*h, .64*h), (.12*h, .92*h), (.0004, 1.25*h)], 8, "mum", o=(.0, 2.532, .0)); yaz("zindan_alev", a, (), 0., 8)
    pisir.yaz("zindan_ic", ag, [(0, 2.56, 0, .62, .05)], [((2.35, 0, -3.0), (0, 0, 6.0), (0, 3.05, 0), (-1, 0, 0), .55), ((-2.42, 1.97, -.24), (0, 0, .48), (0, .41, 0), (1, 0, 0), 2.2)], CIKTI, engel=(P, D), ortam=.035, ortam_g=.02)
    yaz_golge("zindan_g", [(-2.35, 0, -3.35, -2.05, 3.2, 3.35), (-2.2, 0, 3.05, 1.95, 3.2, 3.35), (-2.2, 0, -3.35, 1.95, 3.2, -3.05), (-2.4, 3.22, -3.5, 2.25, 3.34, 3.5)]+[(1.982, 0, s*(.8+k*.4)-.018, 2.018, 3.0, s*(.8+k*.4)+.018) for s in (-1, 1) for k in range(6)])
def civi(ag, c, R, r): fa = np.arange(6)*math.pi/3+r.random(); P = np.array([(R*math.cos(a), R*math.sin(a), 0) for a in fa]+[(0, 0, R*.6)]); ag.ekle(c(P), [(i, (i+1) % 6, 6) for i in range(6)], P[:, :2]/2, *DEM(r), .1, aci=80.)
if __name__ == "__main__": hucre()
