#!/usr/bin/env python3
"""arsiv.py (F2): 10a arşivi (chapter10a.gd _build_archive). Kök: odanın yereli; oda x ±8,85, z −12,85…8,85, tavan 6,85. Raflar, masa, etkileşim ve çarpışma ölçüleri eski kodun.
  P15=… CIKTI=… python3 arsiv.py → arsiv_oda, arsiv_raf (kit, ışığı pişmiş), arsiv_sus (süs atlası), arsiv_ipek (sancak bezi), arsiv_alev, arsiv_dosya_{red,blue,green}"""
import sys, math, numpy as np
from kancilarya import *
from sus import Sus, sat, yaz as sus_yaz
import esya_huzur as E, pisir, i3d
X, ZA, ZB, YT = 8.85, -12.85, 8.85, 6.85; TB = (0., 0., -2.)
RAF = {"red": (-6.2, -8.0, 60), "blue": (0., -10.6, 46), "green": (6.2, -8.0, 45)}; KATL = (.9, 1.8, 2.7)
KAN2 = [(2., -2.), (-2., 4.)]; SAMD = [(-6., 5.), (6., 4.2)]; MUM = [(-1.0, .25), (1.0, -.25)]
PEN = [(-5.2, 3.75), (0., 4.15), (5.2, 3.75)]
def ust_duvar(ag, c, w, r, v0, v1, acik=(), renk=0):
    """dolap üstü sıva, boya bantları; acik: kemerli pencereler [(cu, w, v0, vs)]"""
    us = np.unique(np.r_[np.linspace(0, w, int(w/.42)+2), [q for a in acik for q in (a[0]-a[1], a[0]+a[1])]]); vs = np.unique(np.r_[np.linspace(v0, v1, int((v1-v0)/.36)+2), [q for a in acik for q in (a[2], a[3], a[3]+a[1])]])
    ic = lambda u, v: any(abs(u-a[0]) < a[1] and a[2] < v < a[3]+a[1] for a in acik); izgara(ag, c, us, vs, lambda K: .006*gur(np.c_[K, K[:, :1]*0+renk], 1.1, 5.), SIVA, lambda P: np.clip(.03+.10*ss(P[:, 1], 5.6, 6.8), 0, .2), uv=r.random(2), f=lambda u, v: not ic(u, v))
    for cu, ww, a, s_ in acik:                                          # kemerin iki yanındaki köşelik
        q = kemer_k(cu, s_, ww, 12); 
        for s in (0, 1): h = q[:7] if s == 0 else q[6:]; K = [(cu+(ww if s == 0 else -ww), s_+ww)]; [ag.ekle(c(np.array([(*K[0], 0), (*h[i], 0), (*h[i+1], 0)])), [(0, 1, 2)], np.array([K[0], h[i], h[i+1]])/2*[1, -1], *SIVA, .05, N=c.N) for i in range(len(h)-1)]
        kemer(ag, c, cu, s_, ww-.02, ww+.15, 15, r, lambda i: MB(r) if i % 2 else PORF(r), n0=.020, soffit=.42, boz=.1)
        for s in (-1, 1):
            u0, u1 = sorted((cu+s*(ww-.02), cu+s*(ww+.15))); [tas(ag, c.kay(n=.020), dort(u0, u1, a+(s_-a)*k/3+.002, a+(s_-a)*(k+1)/3-.002), r, MB(r), pah=.012, sade=True) for k in range(3)]; cc = Cer(c((cu+s*(ww-.02), 0, .02)).reshape(3), -c.N if s < 0 else c.N) if np.cross(-c.N, [0, 1, 0])@c.U*(-s) > 0 or True else None; U = -c.N if s < 0 else c.N; cc = Cer(c((cu+s*(ww-.02), 0, .02)).reshape(3), U); serit(ag, cc, dort(0, .44, a, s_) if s < 0 else dort(-.44, 0, a, s_), MB(r), r, kir=.15)
        silme(ag, c, [(0, a-.13), (.08, a-.115), (.095, a-.05), (.06, a), (0, a+.005)], cu-ww-.22, cu+ww+.22, r, MB, 1, kir=.12); cy = Cer(c((cu, a, 0)).reshape(3), c.U, -c.N if np.cross(c.U, -c.N)[1] > 0 else c.N); serit(ag, cy, dort(-ww, ww, -.02, .42), MB(r), r, kir=.2)
        S.kafes(ag, c.kay(n=-.20), cu-ww+.02, cu+ww-.02, a, s_, ww-.02, r, 1, hucre=.30, kal=.05)
def madalyon(ag, c, R, r):
    """duvar resmi: porfir rengi daire, toprak sarısı halka, haç ve dört çiçek (kireç sıvaya boya)"""
    t = np.linspace(0, 2*math.pi, 41)[:-1]; d = c.kay(n=.005); ag.ekle(d(np.r_[[[0, 0, 0]], np.c_[R*np.cos(t), R*np.sin(t), 0*t]]), [(0, 1+i, 1+(i+1) % 40) for i in range(40)], np.r_[[[0, 0]], np.c_[np.cos(t), np.sin(t)]*R]/2+r.random(2), 12, 22, .30, .10, N=c.N); f = c.kay(n=.007); O = (12, 35, .45); S.halka(ag, f, 0, 0, R*.93, .030, .002, r, O, n=36); S.halka(ag, f, 0, 0, R*.84, .010, .002, r, O, n=36); S.hac(ag, f, 0, .03, R*.60, r, O, h=.002); [S.cicek(ag, f, R*.42*math.cos(a), R*.42*math.sin(a), R*.10, 8, r, O, h=.002) for a in math.pi/4+math.pi/2*np.arange(4)]
def lamba():
    L = [(x, 2.92, z, 3.0, .45) for x, z in KAN2]+[(x, 1.72, z, 1.15, .05) for x, z in SAMD]+[(TB[0]+x, 1.30, TB[2]+z, 1.0, .02) for x, z in MUM]; return L
def pencere(): return [((x-.62, v, ZA+.05), (1.24, 0, 0), (0, 1.9, 0), (0, -.42, .91), 5.6 if x == 0 else 5.) for x, v in PEN]
def oda():
    r = np.random.default_rng(1204); ag = Ag()
    zemin(ag, -X, -2.55, ZA, ZB, r, kare=.92, b=.30, cilali=True); zemin(ag, -2.55, 2.55, ZA, ZB, r, kare=.80, b=.36, cilali=True); zemin(ag, 2.55, X, ZA, ZB, r, kare=.92, b=.30, cilali=True)
    tavan(ag, -X, X, ZA, ZB, r, y=YT, adim=1.24, ks=(.24, .30))
    for x in (-3.4, 3.4): kiris(ag, (x, YT-.42, ZA), (x, YT-.42, ZB), (.30, .32), r, KOYU(r), pah=.022, egri=.004, kes=12, kir=.2, uc=(False, False))
    B, F = Cer((-X, 0, ZA)), Cer((X, 0, ZB), (-1, 0, 0)); LS, RS = Cer((-X, 0, ZB), (0, 0, -1)), Cer((X, 0, ZA), (0, 0, 1)); D_ = ZB-ZA
    # arka duvar: mermer etek, üç kemerli pencere; altlarında hi-ro madalyonlu kuşak
    duvar_ic(ag, B, 2*X, r, y=3.42, renk=1); ust_duvar(ag, B, 2*X, r, 3.42, YT, [(X+x, .62, v, v+1.35) for x, v in PEN], 1); silme(ag, B, [(0, 3.34), (.05, 3.35), (.065, 3.40), (.09, 3.43), (.09, 3.47), (0, 3.49)], 0, 2*X, r, MB, 1, kir=.1)
    for x in (-2.6, 2.6): kf = B.kay(X+x, 4.62, .010); madalyon(ag, kf, .52, r); 0
    # giriş duvarı: iki kanatlı kapı (kapalı), üstünde kemer aynası; iki yanda dolap
    duvar_ic(ag, F, 2*X, r, [(X-1.1, X+1.1, 3.0)], y=4.5, renk=2); ust_duvar(ag, F, 2*X, r, 4.5, YT, renk=2); kapi_cerceve(ag, F, X, 1.1, 3.0, r, en=.26, derin=.12); [kanat(ag, (s*1.09, .01, ZB+.06), (-s, 0, 0), 1.08, 2.96, r, (0, 0, -1)) for s in (-1, 1)]
    kemer(ag, F, X, 3.42, 1.02, 1.30, 21, r, lambda i: MB(r) if i % 2 else PORF(r), n0=.030); serit(ag, F.kay(n=.014), np.vstack([kemer_k(X, 3.42, 1.02, 18), [(X-1.02, 3.40)]]), (12, 26, .3), r, n=F.N); fm = F.kay(X, 3.86, .018); S.hac(ag, fm, 0, 0, .28, r, (21, 40, .85), h=.03); S.halka(ag, fm, 0, -.03, .40, .035, .016, r, (21, 40, .85), n=28)
    # giriş duvarının iki yanı: mermer ayaklar arasında sağır kemerler, aynalarında boyalı haçlı madalyon
    for s in (-1, 1):
        for q in (2.15, 4.95, 7.75): u = X+s*q; [tas(ag, F.kay(n=.075), dort(u-.17, u+.17, v0+.003, v1-.003), r, MB(r), pah=.012, derin=.08, kir=.08) for v0, v1 in ((.24, 1.5), (1.5, 2.75), (2.75, 3.62))]; silme(ag, F, [(0, 0), (.13, 0), (.13, .13), (.10, .19), (.085, .24), (0, .24)], u-.21, u+.21, r, MB, 1, kir=.2); silme(ag, F, [(.075, 3.60), (.10, 3.64), (.145, 3.76), (.17, 3.80), (.17, 3.88), (0, 3.89)], u-.22, u+.22, r, MB, 1, kir=.06)
        for q in (3.55, 6.35):
            u = X+s*q; kemer(ag, F, u, 3.88, 1.16, 1.40, 23, r, lambda i: MB(r) if i % 2 else PORF(r), n0=.035, soffit=.03); kf = F.kay(u, 3.62, .010); madalyon(ag, kf, .62, r); 0
    # yan duvarlar: dolapların üstünde silme ve sıva, aralarda mermer ayak
    for c, s in ((LS, -1), (RS, 1)):
        ust_duvar(ag, c, D_, r, 4.40, YT, renk=3+s); silme(ag, c, [(0, 4.34), (.05, 4.35), (.07, 4.41), (.12, 4.45), (.12, 4.50), (0, 4.53)], 0, D_, r, MB, parca=1.6, kir=.1); serit(ag, c, dort(0, D_, 0, 4.4), HR_, r, kir=.4, bol_=5)
        U = lambda z: ZB-z if s < 0 else z-ZA; zz = [-11, -8, -5, -2, 1, 4, 7]
        for z in [-9.5, -6.5, -3.5, -.5, 2.5, 5.5]: u = U(z); [tas(ag, c.kay(n=.10), dort(u-.21, u+.21, v0+.003, v1-.003), r, MB(r), pah=.015, derin=.11, kir=lambda P: .08+.25*np.clip(1-P[:, 1]/.3, 0, 1)) for v0, v1 in ((.24, 1.6), (1.6, 2.95), (2.95, 4.08))]; silme(ag, c, [(0, 0), (.16, 0), (.16, .13), (.125, .19), (.11, .24), (0, .24)], u-.26, u+.26, r, MB, 1, kir=.25); silme(ag, c, [(.10, 4.07), (.125, 4.10), (.17, 4.22), (.20, 4.26), (.20, 4.34), (0, 4.35)], u-.27, u+.27, r, MB, 1, kir=.08)
        for z in (-12.6, 8.6): u = U(z); w_ = .25; a, b = max(0, u-w_), min(D_, u+w_); [panel(ag, c, a, b, v0, v1, r, MB(r)) for v0, v1 in ((.02, 1.4), (1.4, 2.9), (2.9, 4.3))]
        if s < 0:                                                       # belge panosunun duvarı: çerçeveli levhalar
            u = U(-2); panel(ag, c, u-1.27, u+1.27, .06, 1.20, r, MB(r), kal=.03); [panel(ag, c, u+a, u+b, 1.24, 4.30, r, YES(r), kal=.03) for a, b in ((-1.27, -.72), (.72, 1.27))]; panel(ag, c, u-.70, u+.70, 1.24, 4.30, r, PORF(r), kal=.03)
    return ag, (LS, RS)
def raflar(cs):
    r = np.random.default_rng(1453); ag = Ag()
    for c, s in zip(cs, (-1, 1)):
        for i, z in enumerate((-11, -8, -5, -2, 1, 4, 7)):
            if s < 0 and z == -2: continue
            rr = np.random.default_rng(100+i*7+s); u = (ZB-z if s < 0 else z-ZA)-1.24; dolap(ag, c.kay(u=u, n=.012), 2.48, 4.24, .44, 7, rr, dolu=.93, iri=1.35, ton=KOYU if (i+s) % 3 else CEV, yuk=[.14, .58, 1.04, 1.50, 1.98, 2.52, 3.10, 3.66], kutu_=(4, 5, 6, 7) if (i+s) % 2 else (0, 5, 6, 7))
    # üç renk kodlu raf: tornalı dikmeler, boyalı levha; kat yükseklikleri 0,9 / 1,8 / 2,7 aynen
    for id_, (x, z, pal) in RAF.items():
        m = CEV; c = Cer((x-1.5, 0, z-.40)); w = 3.0
        for i in range(10): tahta(ag, c.kay(n=.0), .02+i*.296, .02+(i+1)*.296-.004, .06, 3.16, .028, r, KOYU(r), 0, arka=True, kir=.2)
        for sx in (.05, w-.05):
            for n_ in (.06, .74): blok(ag, Cer(c((sx, 0, n_)).reshape(3)), (.10, .90, .10), r, m(r), pah=.012, kir=.15); [torna(ag, [(.040, a+.03), (.048, a+.05), (.034, a+.09), (.030, a+.20), (.042, (a+b)/2-.05), (.046, (a+b)/2), (.042, (a+b)/2+.05), (.030, b-.20), (.034, b-.11), (.048, b-.07), (.040, b-.05)], 10, r, m(r), o=c((sx, 0, n_)).reshape(3), boz=.004) for a, b in ((.93, 1.77), (1.83, 2.67), (2.73, 3.16))]
            tahta(ag, Cer(c((sx, 0, .40)).reshape(3), (0, 0, -1) if sx < 1 else (0, 0, 1)), -.33, .33, .06, 3.14, .018, r, KOYU(r), 0, arka=True, kir=.2)
        for v in (.06,)+KATL: kiris(ag, c((.0, v, .40)), c((w, v, .40)), (.76, .06), r, m(r), pah=.010, egri=0, kir=.12); tahta(ag, c.kay(n=.775), .10, w-.10, v-.10, v-.03, .018, r, m(r), 1, dik=False, kir=.12)
        kiris(ag, c((-.02, 3.20, .40)), c((w+.02, 3.20, .40)), (.84, .08), r, m(r), pah=.014, egri=0, kir=.1)
        f = Cer((x, 0, z+.395)); tas(ag, f.kay(n=.020), dort(-1.61, 1.61, 3.13, 3.53), r, KOYU(r), pah=.012, derin=.05, kir=.08); tas(ag, f.kay(n=.036), dort(-1.50, 1.50, 3.20, 3.47), r, (14, pal, .62), pah=.006, derin=.02, kir=.10); S.hac(ag, f.kay(0, 3.335, .036), 0, .01, .085, r, (21, 40, .85), h=.010); [S.cicek(ag, f.kay(q, 3.335, .036), 0, 0, .075, 8, r, (21, 40, .8), h=.010) for q in (-1.2, -.6, .6, 1.2)]
        for v in (KATL[0], KATL[2], .06):                               # alt ve üst katlar dolu; orta kat Tolga'nın
            u = .14; H = .60 if v != KATL[2] else .34
            while u < w-.32:
                z_ = r.random(); y = v+.031
                if z_ < .6:
                    L = rs(r, .24, .34)
                    while y-v < H*rs(r, .5, .95): k = rs(r, .06, .11); cilt(ag, c, u, u+L, y, k, .16, .66-rs(r, 0, .05), r, int(r.choice((22, 26, 31, 13, pal))), rs(r, -.07, .07)); y += k+.001
                    u += L+rs(r, .02, .10)
                else:
                    R = rs(r, .034, .044); n = int(r.integers(3, 5)); q = 0; nn = n
                    while n > 0 and y-v+2*R < H: [rulo(ag, c, u+R+(i+q*.5)*2*R*1.02, y, R, .20, .64+rs(r, -.03, .03), r, r.random() < .4) for i in range(n)]; n -= 1; q += 1; y += 2*R*.87
                    u += 2*R*1.02*nn+rs(r, .03, .10)
    # masanın üstündekiler: mühür mumu tabağı, damga, hokka, kalem, tomarlar
    y0 = .905; o = (TB[0]+.86, y0, TB[2]+.27); torna(ag, [(.05, 0), (.075, .006), (.095, .022), (.098, .028), (.09, .027), (.05, .010), (0, .009)], 16, r, (21, 40, .5), o=o, aci=60.); torna(ag, [(.022, .012), (.022, .05), (.018, .056), (0, .057)], 10, r, (22, 44, .5), o=o); torna(ag, [(.030, 0), (.034, .010), (.020, .026), (.016, .070), (.026, .105), (.028, .125), (.001, .14)], 12, r, CEV(r), o=(o[0]-.20, y0, o[2]+.02))
    torna(ag, [(.036, 0), (.040, .012), (.034, .045), (.026, .058), (.030, .070), (.022, .070), (.018, .05)], 12, r, (6, 26, .3), o=(.34, y0, TB[2]+.28), boz=.03); S.tuy(ag, (.40, y0+.24, TB[2]+.24), (.33, y0+.05, TB[2]+.29), r); boru(ag, [(.34, y0+.04, TB[2]+.28), (.40, y0+.24, TB[2]+.24)], .003, r, (22, 13, .9), n=5); kagit(ag, YER.kay(.10, 2.-.20, y0+.001, don=8), .24, .32, r, 0); kagit(ag, YER.kay(.52, 2.+.16, y0+.001, don=-14), .22, .30, r, 0); [tomar(ag, (.95, y0+(.05 if k == 2 else 0), TB[2]-.02-.07*k*(k < 2)-.035*(k == 2)), .30, .029, 84+5*k, r, 0, k != 1) for k in range(3)]
    # iki kâtibin yüksek yazı kürsüsü, girişteki üçüncü (eski arsiv_kursu)
    kursu(ag, (-3.0, .004, 6.6), 90, r); [rahle(ag, (x, .004, z), r) for x, z in ((3.2, -4.2), (-4.2, -4.6))]
    # yazı masası, mühür presi, sandık, cilt yığını, tomar sepetleri, harita masası (eski eşyanın yeri ve gövdesi)
    q = Ag(); q = S.masa(0); ag.kat(q, dy(180)@np.diag([.62, 1., 1.05]), (4.2, .004, 7.6)); sandalye(ag, (4.2, .004, 6.85), 180, r); pres(ag, (-6.6, .004, -12.1), r); sandik(ag, (6.9, .004, -12.2), 0, (1.0, .72, .62), r)
    for lv, (w_, n_) in enumerate(((.66, 2), (.60, 2))): [kitap(ag, (-7.2+rs(r, -.02, .02), .004+.40*lv+.13*k, 2.6), (.46-.05*k-.06*lv, .125, .36-.03*k), rs(r, -14, 14)+90*(k % 2), r, 0, int((22, 26, 31, 44)[k+lv])) for k in range(3 if lv == 0 else 2)]
    for x, z in ((7.25, 5.6), (-7.2, -6.5)): sepet(ag, (x, .004, z), r)
    harita(ag, (6.3, .004, 1.6), r); return ag
def kursu(ag, o, dn, r):
    """eğik tablalı yazı kürsüsü: iki tornalı dikme, ayak kirişi, tabla (ön +z'ye alçalır), parşömen ve kalem"""
    q = Ag(); 
    for x in (-.30, .30): torna(q, [(.040, .10), (.030, .14), (.044, .24), (.028, .36), (.040, .56), (.028, .76), (.038, .90), (.030, .98)], 10, r, CEV(r), o=(x, 0, 0)); kiris(q, (x, .05, -.25), (x, .05, .25), (.075, .10), r, KOYU(r), pah=.014, egri=0, kir=.2)
    kiris(q, (-.30, .30, 0), (.30, .30, 0), (.05, .06), r, KOYU(r), pah=.008, egri=0); a = math.radians(20); c = Cer((0, 1.00, .22), (1, 0, 0), (0, math.sin(a), -math.cos(a))); [tahta(q, c, -.40, .40, i*.135, (i+1)*.135-.003, .028, r, CEV(r), 0, dik=False, arka=True, kir=.08) for i in range(4)]; kiris(q, c((-.40, -.012, .030)), c((.40, -.012, .030)), (.030, .050), r, KOYU(r), pah=.006, egri=0)
    for x in (-.32, .32): kiris(q, (x, .96, .20), (x, 1.13, -.26), (.04, .06), r, KOYU(r), pah=.006, egri=0)
    kagit(q, c.kay(-.03, .27, .030), .44, .36, r, 0); boru(q, c(np.array([(.20, .20, .040), (.26, .30, .046), (.30, .42, .060)])), [.003, .0035, .002], r, (22, 13, .9), n=5); torna(q, [(.022, 0), (.026, .01), (.020, .035), (.022, .042), (.014, .042)], 10, r, (6, 26, .3), o=c((.33, .47, .030)).reshape(3)); ag.kat(q, dy(dn), o)
def rahle(ag, o, r):
    """yerde oturan kâtibin yazı takımı: kapaklı alçak dolap, üstünde burma ayaklı kitaplık ve açık kodeks (asıl nüsha), hokka, kamış; altında kilim. Gövde 0,8 × 1,1 × 0,5 (eski çarpışma); kâtip +z'de"""
    q = Ag(); w, h, d = .78, .46, .46; [kiris(q, (sx*(w/2-.03), 0, sz*(d/2-.03)), (sx*(w/2-.03), h, sz*(d/2-.03)), (.055, .055), r, KOYU(r), pah=.008, egri=0, kir=.15) for sx in (-1, 1) for sz in (-1, 1)]
    f = Cer((0, 0, d/2-.02)); a = Cer((0, 0, -d/2+.02), (-1, 0, 0)); [tahta(q, k, -w/2+.05+i*(w-.10)/4, -w/2+.05+(i+1)*(w-.10)/4-.003, .05, h-.02, .012, r, CEV(r), 1, kir=.15) for k in (f, a) for i in range(4)]; [kiris(q, (-w/2, y, sz*(d/2-.012)), (w/2, y, sz*(d/2-.012)), (.03, .045), r, KOYU(r), pah=.006, egri=0) for y in (.05, h-.03) for sz in (-1, 1)]
    for s in (-1, 1): k = Cer((s*(w/2-.02), 0, 0), (0, 0, -s)); tahta(q, k, -d/2+.05, d/2-.05, .05, h-.02, .012, r, CEV(r), 1, kir=.15)
    blok(q, Cer((0, h+.018, 0)), (w+.05, .036, d+.05), r, CEV(r), pah=.010, alt=True, kir=.1); [S.halka(q, f.kay(s*.05, h*.52, .014), 0, 0, .020, .006, .006, r, (21, 40, .7), n=10) for s in (-1, 1)]
    torna(q, [(.10, h+.036), (.105, h+.05), (.07, h+.065), (.035, h+.09), (.045, h+.13), (.028, h+.17), (.030, h+.30), (.040, h+.33), (.028, h+.36), (.028, h+.42), (.06, h+.45)], 12, r, KOYU(r), o=(0, 0, -.08)); t = math.radians(38); c = Cer((0, h+.44, .04), (1, 0, 0), (0, math.sin(t), -math.cos(t))); tahta(q, c, -.27, .27, 0, .33, .022, r, CEV(r), 1, dik=False, arka=True, kir=.05); kiris(q, c((-.27, .005, .035)), c((.27, .005, .035)), (.022, .05), r, KOYU(r), pah=.005, egri=0)
    us = np.linspace(-.23, .23, 15); vs = np.linspace(.025, .305, 5); yay = lambda K: .026+.030*np.sqrt(np.clip(np.abs(K[:, 0])/.05, 0, 1))*(1-.35*np.abs(K[:, 0])/.23)-.012*(np.abs(K[:, 0]) < .004); izgara(q, c, us, vs, yay, (22, 13, .75), .08); serit(q, c.kay(n=.0235), dort(-.245, .245, .015, .315), (22, 22, .3), r)
    for s in (-1, 1): [serit(q, c.kay(n=.0525-.012*0), dort(s*.12-.075, s*.12+(.075 if j % 5 else .03), .275-.021*j, .275-.021*j+.0055), (22, 60 if j == 0 else 43, .15), r) for j in range(12)]
    torna(q, [(.024, 0), (.028, .01), (.022, .036), (.025, .044), (.016, .044)], 10, r, (6, 26, .3), o=(.28, h+.036, .10)); boru(q, [(.285, h+.05, .10), (.33, h+.22, .06)], .003, r, (22, 13, .8), n=4); kagit(q, Cer((-.22, h+.037, .08), (1, 0, 0), (0, 0, -1)), .22, .17, r, 0)
    k = Cer((0, .001, .62), (1, 0, 0), (0, 0, -1)); dl = lambda K: .010+.004*gur(np.c_[K, K[:, :1]*0], 2.6, 9.); [izgara(q, k.kay(n=e*.0012), np.linspace(-a_, a_, 13), np.linspace(-b_, b_, 13), dl, (22, p_, .4), lambda P: .15+.25*np.clip(gur(P, 2.2, 4.), 0, 1)) for e, (a_, b_, p_) in enumerate(((.62, .56, 22), (.55, .49, 35), (.53, .47, 21), (.30, .26, 35), (.28, .24, 22)))]; ag.kat(q, np.eye(3), o)
def pres(ag, o, r):
    """mühür presi: iki dikme, üst kiriş, ahşap vida ve kol, baskı tablası"""
    x, y, z = o; [kiris(ag, (x+s*.38, y, z), (x+s*.38, y+1.62, z), (.14, .16), r, KOYU(r), ust=(0, 0, 1), pah=.016, egri=.003, kir=.15) for s in (-1, 1)]; [kiris(ag, (x-.50, y+h, z), (x+.50, y+h, z), k, r, KOYU(r), pah=.016, egri=.002, kir=.15) for h, k in ((.09, (.52, .16)), (.52, (.44, .14)), (1.42, (.24, .22)))]; tahta(ag, YER.kay(x, -z, y+.60), -.29, .29, -.20, .20, .07, r, CEV(r), 0, arka=True)
    ph = np.linspace(0, 2*math.pi*9, 160); torna(ag, [(.050, .84), (.050, 1.56), (.066, 1.57), (.070, 1.62), (.040, 1.66), (0, 1.67)], 14, r, CEV(r), o=(x, y, z)); boru(ag, np.stack([x+.052*np.cos(ph), y+.90+.40*ph/ph[-1], z+.052*np.sin(ph)], 1), .010, r, CEV(r), n=4, uc=False); kiris(ag, (x-.36, y+.88, z+.05), (x+.36, y+.88, z-.05), (.045, .045), r, CEV(r), yuv=True, egri=.004); blok(ag, Cer((x, y+.74, z)), (.50, .09, .34), r, CEV(r), pah=.012, alt=True); torna(ag, [(.09, .83), (.10, .85), (.08, .90), (.05, .92)], 14, r, (21, 34, .4), o=(x, y, z)); [S.muhur(ag, YER.kay(x+q, -z+.05*q, y+.672), r, 0) for q in (-.20, .21)]
def sepet(ag, o, r):
    """örme sepet: dikey çubuklar, dolanan sazlar; içinde ağzı yukarı tomarlar"""
    x, y, z = o; n = 18; f = lambda t: .20+.075*math.sin(1.25*t); fa = np.arange(n)*2*math.pi/n
    for k in range(12):
        t = k/11; R = f(t); ph = np.linspace(0, 2*math.pi, n+1); w = .0075*np.cos(ph*n/2+math.pi*(k % 2)); boru(ag, np.stack([x+(R+w)*np.cos(ph), y+.02+.40*t+0*ph, z+(R+w)*np.sin(ph)], 1), .0185, r, (23, int(r.choice((0, 0, 35))), rs(r, .3, .8)), n=4, uc=False, kapali=True)
    [boru(ag, np.array([(x+f(t)*math.cos(a), y+.42*t, z+f(t)*math.sin(a)) for t in np.linspace(0, 1, 5)]), .007, r, (14, 19, .5), n=4, uc=False) for a in fa]; ph = np.linspace(0, 2*math.pi, 28); boru(ag, np.stack([x+.272*np.cos(ph), y+.435+.004*np.sin(9*ph), z+.272*np.sin(ph)], 1), .020, r, (23, 35, .5), n=6, uc=False, kapali=True); ag.ekle([(x+.2*math.cos(a), y+.10, z+.2*math.sin(a)) for a in fa], [(0, i+1, i) for i in range(1, n-1)], np.c_[np.cos(fa), np.sin(fa)]*.1, 15, 0, .1, .6)
    for i in range(11):
        a = r.uniform(0, 2*math.pi); d = .15*math.sqrt(r.random()); c = Cer((x+d*math.cos(a), y+.10, z+d*math.sin(a)), (1, 0, 0), (0, 0, -1)); egim = np.array([math.cos(a)*d*.6+rs(r, -.08, .08), 1, math.sin(a)*d*.6+rs(r, -.08, .08)]); N = egim/np.linalg.norm(egim); U = np.cross([0, 0, -1.], N); c = Cer(c.o, U, np.cross(N, U)); rulo(ag, c, 0, -.03, rs(r, .026, .034), 0, rs(r, .42, .60), r, r.random() < .6)
def harita(ag, o, r):
    """harita masası 1,1 × 2,2: üstte İmparatorluğun haritası, taşlarla tutturulmuş"""
    x, y, z = o; H = .84; [tahta(ag, YER.kay(x, -z, y+H-.045), -.54+.27*i+.002, -.54+.27*(i+1)-.002, -1.08, 1.08, .045, r, CEV(r), 0, arka=True, kir=.08) for i in range(4)]; [torna(ag, [(.046, 0), (.050, .04), (.034, .09), (.048, .22), (.032, .40), (.046, .60), (.040, .66)], 10, r, KOYU(r), o=(x+sx*.42, y, z+sz*.94)) for sx in (-1, 1) for sz in (-1, 0, 1)]; [kiris(ag, (x+sx*.42, y+.72, z-1.0), (x+sx*.42, y+.72, z+1.0), (.05, .12), r, KOYU(r), pah=.008, egri=0) for sx in (-1, 1)]; [kiris(ag, (x-.44, y+.72, z+sz*.94), (x+.44, y+.72, z+sz*.94), (.05, .12), r, KOYU(r), pah=.008, egri=0) for sz in (-1, 1)]
    c = Cer((x, y+H+.001, z), (0, 0, 1), (1, 0, 0)); c = c if c.N[1] > 0 else Cer((x, y+H+.001, z), (0, 0, -1), (1, 0, 0)); w, h = 1.62, .90; yuk = lambda K: .002+.018*np.clip((np.abs(K[:, 0])-w*.42)/(w*.08), 0, 1)**2+.004*(gur(np.c_[K, K[:, :1]*0], 4., 3.)+.5); izgara(ag, c, np.linspace(-w/2, w/2, 30), np.linspace(-h/2, h/2, 16), yuk, (22, 13, .85), lambda P: .06+.12*np.clip(gur(P, 3., 1.), 0, 1), uvk=.9)
    def cizgi(p, en, m): p = np.asarray(p, float); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n = np.c_[-t[:, 1], t[:, 0]]; Q = np.r_[p+n*en/2, p-n*en/2]; ag.ekle(c(np.c_[Q, yuk(Q)+.0016]), [(len(p)+i, len(p)+i+1, i+1, i) for i in range(len(p)-1)], Q, *m, 0., N=c.N)
    t = np.linspace(0, 1, 60); 
    for k, (y0, g) in enumerate(((.18, .10), (-.12, .13), (-.30, .06))): cizgi(np.stack([-.70+1.40*t, y0+g*(gur(np.c_[t*5+k*3, 0*t, 0*t], 1., 2.+k))+.05*np.sin(t*7+k)], 1), .005, (22, 43, .1))
    for i in range(14): p = np.array([r.uniform(-.64, .64), r.uniform(-.34, .34)]); a = np.linspace(0, 2*math.pi, 9); cizgi(p+.012*np.stack([np.cos(a), np.sin(a)], 1), .004, (22, 60, .4))
    for i in range(3): a = np.linspace(0, 2*math.pi, 17); cizgi(np.array([.55, -.28])+(.05+.02*i)*np.stack([np.cos(a), np.sin(a)], 1), .003, (22, 60 if i == 1 else 43, .2))
    [cizgi([(.55-.10*math.cos(q), -.28-.10*math.sin(q)), (.55+.10*math.cos(q), -.28+.10*math.sin(q))], .003, (22, 43, .2)) for q in (0, math.pi/2, .785, -.785)]; [blok(ag, Cer(c((u, v, .012)).reshape(3), dy(30*u)[:, 0]), (.075, .035, .055), r, (4, 38, .5), pah=.008) for u, v in ((-.72, -.38), (-.72, .38), (.72, .38), (.72, -.36))]
def sus():
    """tunç polikandilonlar, ayaklı şamdanlar, masa şamdanları, çalışma masası, belgenin yaldızlı çerçevesi"""
    s = Sus(); r = np.random.default_rng(3)
    for x, z in KAN2:
        y = 2.86; R = .62; kw = lambda R0, R1, y0, h, ad: s.torna([(R1, y0), (R1, y0+h), (R0, y0+h), (R0, y0), (R1, y0)], 48, [ad, "tunc", "tunc", "tunc"], o=(x, 0, z), aci=30.); kw(R-.05, R+.05, y, .035, "kivrim"); kw(.20, .27, y, .03, "tunc")
        for i in range(6): a = 2*math.pi*i/6; e = np.array([math.cos(a), 0, math.sin(a)]); o = np.array([x, y, z]); s.boru([o+e*.26+[0, .015, 0], o+e*.42+[0, .03, 0], o+e*(R-.04)+[0, .017, 0]], .011, "tunc", 7); s.boru([o+e*R+[0, .03, 0], o+e*R*.62+[0, .62, 0], o+[0, 1.12, 0]], .007, "tunc", 5, uc=False); E.hac3(s, o+e*.42+[0, .10, 0], .045, .006, M=dy(-math.degrees(a)+90))
        for i in range(12): a = 2*math.pi*(i+.5)/12; o = (x+R*math.cos(a), y, z+R*math.sin(a)); s.torna([(.004, -.11), (.012, -.10), (.030, -.02), (.044, .045), (.046, .062), (.040, .060), (.025, .02), (.001, .012)], 12, ["tunc", "tunc", "altin", "altin", "altin", "altin", "mum"], o=o)
        s.torna([(.02, y+1.06), (.05, y+1.10), (.05, y+1.14), (.02, y+1.18), (.012, y+1.22)], 14, "tunc", o=(x, 0, z)); zk = (y+1.2, 6.42); n = int((zk[1]-zk[0])/.085)
        for i in range(n): ph = np.linspace(0, 2*math.pi, 11); f = np.stack([.020*np.cos(ph), .052*np.sin(ph), 0*ph], 1); f = f if i % 2 else f[:, [2, 1, 0]]; s.boru(f+[x, zk[0]+.045+i*(zk[1]-zk[0])/n, z], .0065, "tunc", 5, uc=False)
        s.torna([(.07, 6.36), (.075, 6.40), (.03, 6.44)], 12, "tunc", o=(x, 0, z))
    for x, z in SAMD: E.samdan(s, x, z, .3*x)
    x0, z0 = TB[0], TB[2]                                              # masa 2,40 × 0,87, üstü 0,90
    for i in range(4): a = -.435+i*.2175; s.kutu((-1.2, .858, z0+a+.0015), (1.2, .900+r.uniform(-.0012, .0012), z0+a+.216), {"*": "ceviz"}, .005, ton=r.uniform(.3, .7), u0=r.uniform(0, 1), bos=("-y",))
    for q in (-1, 1): s.kutu((q*1.195-.026, .850, z0-.445), (q*1.195+.026, .904, z0+.445), {"*": "ceviz"}, .008, ton=.35, u0=.3*q)
    E.pervaz(s, -1.10, 1.10, z0-.35, z0+.35, [(0, .715), (.006, .718), (.006, .858)], ["ceviz", "oyma"], ton=.6); E.pervaz(s, -1.10, 1.10, z0-.35, z0+.35, [(.004, .697), (.016, .705), (.016, .718), (.004, .723)], "ceviz", ton=.4)
    for x in (-1.08, 1.08):
        for z in (-.33, .33): s.torna([(.030, 0), (.044, .008), (.047, .035), (.032, .06), (.036, .09), (.042, .12), (.042, .17), (.030, .185), (.022, .21), (.038, .30), (.044, .40), (.038, .50), (.025, .59), (.032, .605), (.040, .618), (.032, .632), (.028, .65), (.042, .68), (.044, .72)], 14, "ceviz", o=(x, 0, z0+z), ton=.45); s.kutu((x-.045, .715, z0+z-.045), (x+.045, .858, z0+z+.045), {"*": "ceviz"}, .006, ton=.4)
        s.kutu((x-.020, .125, z0-.30), (x+.020, .162, z0+.30), {"*": "ceviz"}, .006, ton=.4, kir=.2)
    s.kutu((-1.06, .128, z0-.022), (1.06, .160, z0+.022), {"*": "ceviz"}, .006, ton=.5, kir=.2)
    for mx, mz in MUM:
        x, y, z = mx, .902, z0+mz
        for i in range(3): a = i*2*math.pi/3+.4; t = np.linspace(0, 1, 7); s.boru(np.stack([x+(.012+.058*t)*math.cos(a), y+.040-.034*t**1.5+.006*np.sin(t*6), z+(.012+.058*t)*math.sin(a)], 1), .0075-.002*t, "tunc", 7)
        s.torna([(.012, .026), (.022, .036), (.024, .046), (.012, .058), (.009, .075), (.017, .092), (.018, .102), (.009, .116), (.0085, .150), (.015, .160), (.036, .172), (.048, .184), (.050, .190), (.044, .188), (.016, .182), (.015, .206), (.012, .207)], 16, "tunc", o=(x, y, z)); s.torna([(.0118, .200), (.0118, .24), (.0112, .315), (.0108, .330), (.008, .334), (.0004, .330)], 14, "mum", o=(x, y, z)); s.boru([(x, y+.328, z), (x+.001, y+.338, z), (x+.002, y+.344, z)], .0016, "oyma", 5)
    # duvar üstü yaldızlı kıvrım frizi ve kapı aynasının altın mozaiği
    for a, b, n_ in (((-X, ZA), (X, ZA), (0, 0, 1)), ((X, ZB), (-X, ZB), (0, 0, -1)), ((-X, ZB), (-X, ZA), (1, 0, 0)), ((X, ZA), (X, ZB), (-1, 0, 0))):
        n_ = np.array(n_, float); p = lambda y, m: np.linspace((a[0], y, a[1]), (b[0], y, b[1]), m)+n_*.004; s.kusak(p(6.02, 25), .30, .010, "kivrim", tuple(n_), kal=.010); [s.kusak(p(y, 13), .045, .016, "altin", tuple(n_), kal=.016) for y in (5.85, 6.19)]
    fk = np.linspace(0, math.pi, 25); rr_ = np.linspace(0, 1, 5); G = np.stack([np.stack([-1.01*t*np.cos(fk), 3.425+1.01*t*np.sin(fk), np.full(25, ZB-.020)], -1) for t in rr_]); UV = np.stack([sat("altin", G[i, :, 0]*1.3+.2*i, .1+.8*((G[i, :, 1]*2.3) % 1)) for i in range(5)]); s.yama(G, UV, 180., .55, .1, cev=False)
    # belge çerçevesi: duvardaki asıl belge 0,9 × 1,3 (x −8,74); çevresinde yaldızlı kıvrım
    M = np.array([[0, 0, 1.], [0, 1, 0], [-1, 0, 0]]); fr = Sus(); w, h = .47, .66
    for a, b in (((-w-.07, -h-.035), (w+.07, -h-.035)), ((-w-.07, h+.035), (w+.07, h+.035)), ((-w-.035, -h), (-w-.035, h)), ((w+.035, -h), (w+.035, h))): fr.kusak(np.linspace((*a, 0), (*b, 0), 5), .075, .05, "kivrim", (0, 0, 1), kal=.09)
    for a, b in (((-w, -h), (w, -h)), ((-w, h), (w, h)), ((-w, -h), (-w, h)), ((w, -h), (w, h))): fr.boru([(*a, .052), (*b, .052)], .010, "altin", 6)
    s.kat(fr, M, (-8.80, 2.2, -2.0)); return s
def ipek():
    a = i3d.oku(f"{CIKTI}/huzur_sancak.i3d"); P = a["P"].astype(float); D = a["I"][:, [0, 2, 1]]; k = P[:, 2] < 0; m = -np.ones(len(P), int); m[k] = np.arange(k.sum()); D = m[D[k[D].all(1)]]; q = P[k]; mer = np.array([q[:, 0].mean(), q[:, 1].max(), q[:, 2].mean()]); q = (q-mer)*.66; return q, a["N"][k].astype(float)/np.abs(a["N"].astype(float)).max(), a["UV"][k], a["UV2"][k]*.0, D, a["C"][k]
def alevler():
    from kancilarya import alev; a = Sus()
    for x, z in KAN2: [alev(a, (x+.62*math.cos(q), 2.86+.052, z+.62*math.sin(q)), .046) for q in 2*math.pi*(np.arange(12)+.5)/12]
    for x, z in SAMD: alev(a, (x, 1.612, z), .072)
    for x, z in MUM: alev(a, (TB[0]+x+.002, 1.246, TB[2]+z), .046)
    return a
if __name__ == "__main__":
    O, cs = oda(); Ra = raflar(cs); Su = sus(); pq = lambda A: (lambda q: (q[0], q[-1]))(A.bir()); po, pr, ps = pq(O), pq(Ra), pq(Su); bir2 = lambda *L: (np.concatenate([p for p, _ in L]), np.concatenate([d+sum(len(L[j][0]) for j in range(i)) for i, (_, d) in enumerate(L)])); LA, PE = lamba(), pencere()
    print("üçgen", O.ucgen, Ra.ucgen, Su.ucgen, flush=True); hangi = sys.argv[1:] or ["oda", "raf", "sus", "dosya"]
    if "oda" in hangi: pisir.yaz("arsiv_oda", O, LA, PE, CIKTI, ortam=.038, engel=bir2(pr, ps), isin=64)
    if "raf" in hangi: pisir.yaz("arsiv_raf", Ra, LA, PE, CIKTI, ortam=.038, engel=bir2(po, ps), isin=48)
    if "sus" in hangi: pisir.yaz_sus("arsiv_sus", Su, LA, PE, CIKTI, ortam=.038, engel=bir2(po, pr)); sus_yaz("arsiv_alev", alevler(), (), 0., 8); gk = Sus(); [gk.yama(np.array([[(x-.8, v-.1, ZA-.43), (x+.8, v-.1, ZA-.43)], [(x-.8, v+2.1, ZA-.43), (x+.8, v+2.1, ZA-.43)]]), np.zeros((4, 2)), cev=True) for x, v in PEN]; sus_yaz("arsiv_gun", gk, (), 0., 8)
    if "sus" in hangi:                                                 # iki sancak: pencerelerin arasında
        q, n, uv, u2, d, c0 = ipek(); R = dy(-90); L = []
        for x in (-2.75, 2.75): L.append((q@R.T+[x, 3.18, ZA+.16], n@R.T))
        P = np.concatenate([l[0] for l in L]); N = np.concatenate([l[1] for l in L]); N /= np.linalg.norm(N, axis=1)[:, None]; D = np.concatenate([d, d+len(q)]); rg = pisir.isikla(P, N, D, LA, PE, engel=bir2(po, pr, ps)); rh = pisir.isikla(P, -N, D, LA, PE, engel=bir2(po, pr, ps)); C = np.concatenate([c0, c0]).copy(); C[:, 0] = np.clip(np.maximum(rg[0], .6*rh[0]), 0, 1)*255; C[:, 1] = np.clip(np.maximum(rg[1], .6*rh[1]), 0, 1)*255; i3d.yaz(f"{CIKTI}/arsiv_ipek.i3d", {"P": P, "N": N, "UV": np.concatenate([uv, uv]), "UV2": None, "C": C, "O": np.zeros(len(P)), "I": D[:, [0, 2, 1]]}, ad="arsiv_ipek"); print("arsiv_ipek", len(D))
    if "dosya" in hangi:
        for ad, pal in (("red", 44), ("blue", 46), ("green", 45)):      # 0,55 × 0,06 × 0,40, kökü ortası
            r = np.random.default_rng(pal); a = Ag(); kitap(a, (0, -.03, 0), (.55, .058, .40), 0, r, 0, pal); [kiris(a, (x, .0285, -.203), (x, .0285, .203), (.014, .002), r, (22, 60 if pal != 44 else 41, .6), pah=0, egri=0) for x in (-.14, .16)]; serit(a, YER.kay(.0, .0, .0292), dort(-.09, .10, -.055, .055), (22, 13, .9), r); [serit(a, YER.kay(.0, .0, .0298), dort(-.075, .06-.03*k, .03-.026*k, .035-.026*k), (22, 43, .1), r) for k in range(3)]; S.muhur(a, YER.kay(.16, -.02, .030), r, 0); P, N, UV, U2, K, D = a.bir(); O_ = np.rint(K[:, 0])+32*np.where((K[:, 0] == 22) & (K[:, 1] == 13) & (K[:, 2] < .85), 35, np.rint(K[:, 1])); i3d.yaz(f"{CIKTI}/arsiv_dosya_{ad}.i3d", {"P": P, "N": N, "UV": UV, "UV2": None, "C": np.tile(np.array([48, 40, 25, 150], np.uint8), (len(P), 1)), "O": O_, "I": D[:, [0, 2, 1]]}, ad=ad); print("dosya", ad, len(D))
