#!/usr/bin/env python3
"""kancilarya.py (F2): Logothetis kançılaryası. Kök: hub yereli (0; 0; 0), Godot ekseni. Ölçüler byz_city.gd _build_chancery: ön duvar z −30, oda duvarı z −32,5, arka z −40, x ±14, tavan 5; sütunlar z −29.
  P15=… CIKTI=… python3 kancilarya.py [dis] [ic | kor | 0…6 | alev] → kanc_dis_k0, kanc_kor, kanc_oda_0…6, kanc_g, kanc_alev, kanc_gun (.i3d)"""
import sys, math, numpy as np
from zindan import *
import pisir
import saray as S
from saray import tomar, kitap, kagit, samdan
X0, X1, Z0, ZR, Z1, Y = -14., 14., -30., -32.5, -40., 5.
MB = lambda r: (4, int(r.choice((11, 0, 11))), rs(r, .35, .75)); PORF = lambda r: (4, 38, rs(r, .35, .6)); YES = lambda r: (4, 33, rs(r, .5, .8)); SIVA = (12, 50, .55); BANT = (10, 60, .45)
KOYU = lambda r: (15, 0, rs(r, .20, .45)); CEV = lambda r: (15, 0, rs(r, .45, .75))
def ucy(U): return math.degrees(math.atan2(-U[2], U[0]))
def panel(ag, c, u0, u1, v0, v1, r, mal, cer=None, kal=.018, ds=.035):
    """çerçeveli mermer levha: içte levha, çevresinde pahlı pervaz"""
    ic = dort(u0+ds, u1-ds, v0+ds, v1-ds); tas(ag, c.kay(n=kal*.55), ic, r, mal, pah=.006, sade=True, kir=.08); cer = cer or MB(r)
    for a in ((u0, u1, v0, v0+ds), (u0, u1, v1-ds, v1), (u0, u0+ds, v0+ds, v1-ds), (u1-ds, u1, v0+ds, v1-ds)): tas(ag, c.kay(n=kal), dort(*a), r, cer, pah=.008, sade=True, kir=.08)
def duvar_ic(ag, c, w, r, acik=(), et=1.28, y=Y, renk=0, dadosuz=()):
    """iç duvar: dipte süpürgelik, mermer levha kuşağı, silme; üstte elle çekilmiş sıva, iki boya bandı. acik: [(u0, u1, vust)] kapılar, dadosuz: [(u0, u1)] mobilyanın örttüğü yer"""
    ar = []; u = 0.
    for a, b, h in sorted(acik): ar.append((u, a)); u = b
    ar.append((u, w))
    for a, b in ar:
        if b-a < .03: continue
        us = np.linspace(a, b, max(2, int((b-a)/.36)+2)); vs = np.linspace(et, y, 12); izgara(ag, c, us, vs, lambda K: .006*gur(np.c_[K, K[:, :1]*0+renk], 1.1, 5.), SIVA, lambda P: np.clip(.02+.10*ss(P[:, 1], 3.6, 5.)+.05*np.clip(gur(P, .9, 2.), 0, 1), 0, .2), uv=r.random(2))
        serit(ag, c.kay(n=.001), dort(a, b, 0, et), HR_, r, kir=.3)
        n = max(1, int(round((b-a)/.78))); x = np.linspace(a, b, n+1)
        for i in range(n): panel(ag, c, x[i]+.004, x[i+1]-.004, .17, et-.09, r, (YES if (i+renk) % 3 == 1 else PORF if (i+renk) % 3 == 2 and renk % 2 else MB)(r))
        silme(ag, c, [(0, 0), (.040, 0), (.040, .12), (.022, .15), (0, .165)], a, b, r, MB, parca=1.3, kir=.22, uc=(True, True)); silme(ag, c, [(0, et-.09), (.030, et-.08), (.036, et-.045), (.050, et-.02), (.050, et), (0, et+.012)], a, b, r, MB, parca=1.5, kir=.10)
        for v, h, m in ((et+.10, .030, BANT), (et+.155, .010, BANT), (y-.86, .030, BANT), (y-.915, .010, BANT)): 
            uu = np.linspace(a+.04, b-.04, max(2, int((b-a)/.5)+1)); izgara(ag, c.kay(n=.009), uu, np.array([v, v+h]), lambda K: .006*gur(np.c_[K, K[:, :1]*0+renk], 1.1, 5.), m, .08)
    for a, b, h in acik:
        us = np.array([a, b]); izgara(ag, c, us, np.linspace(h, y, 6), lambda K: .0*K[:, 0], SIVA, .25, uv=r.random(2)); 
        for v, q in ((y-.86, .030), (y-.915, .010)): izgara(ag, c.kay(n=.009), us, np.array([v, v+q]), 0., BANT, .08)
HR_ = (7, 14, .55)
def kapi_cerceve(ag, c, cu, w, h, r, en=.17, derin=.2, mal=MB, tac=True, iki=True):
    """mermer söve: iki dikme, lento, taç silmesi; açıklığın iç yanakları"""
    for s in (-1, 1): a, b = sorted((cu+s*w, cu+s*(w+en))); 
    for s in (-1, 1):
        a, b = sorted((cu+s*w, cu+s*(w+en))); m = mal(r)
        for v0, v1 in ((0, h*.52), (h*.52, h)): tas(ag, c.kay(n=.045), dort(a, b, v0+.002, v1-.002), r, m, pah=.014, derin=.05, kir=lambda P: .10+.25*np.clip(1-P[:, 1]/.4, 0, 1))
        tas(ag, c.kay(n=.058), dort(a+.045, b-.045, .02, h-.01), r, mal(r), pah=.010, derin=.02, sade=True, kir=.1)
        cc = Cer(c(np.array([cu+s*w, 0, 0])).reshape(3), c.N*(1 if s > 0 else -1)*-1 if s > 0 else -c.N, (0, 1, 0)) if False else None
        o = c(np.array([cu+s*w, 0, .04])).reshape(3); U = -c.N if np.cross(-c.N, [0, 1, 0])@(-s*c.U) > 0 else c.N; cc = Cer(o, U); q = dort(0, derin+.05, 0, h) if U@c.N < 0 else dort(-derin-.05, 0, 0, h); serit(ag, cc, q, m, r, kir=.18)
    tas(ag, c.kay(n=.050), dort(cu-w-en-.03, cu+w+en+.03, h, h+en), r, mal(r), pah=.014, derin=.055, kir=.1)
    o = c(np.array([cu, h, 0.])).reshape(3); alt = Cer(o, c.U, c.N); serit(ag, alt if alt.N[1] < 0 else Cer(o, c.U, -c.N), dort(-w, w, -derin, .05) if alt.N[1] < 0 else dort(-w, w, -.05, derin), mal(r), r, kir=.25)
    if tac: silme(ag, c, [(.02, h+en-.005), (.060, h+en+.005), (.070, h+en+.03), (.105, h+en+.055), (.105, h+en+.075), (0, h+en+.085)], cu-w-en-.07, cu+w+en+.07, r, mal, 1, kir=.12)
def kanat(ag, mz, yon, w, h, r, dis):
    """kapı kanadı: menteşe noktasından açık duran çakma tahta kanat; yon: kanadın uzandığı yön, dis: görünen yüz"""
    yon, dis = np.asarray(yon, float), np.asarray(dis, float); c = Cer(mz, yon) if np.cross(yon, [0, 1, 0])@dis > 0 else Cer(np.asarray(mz)+yon*w, -yon); n = 4; b = np.linspace(0, w, n+1)
    for i in range(n): tahta(ag, c, b[i]+.002, b[i+1]-.002, .02, h, .035, r, KOYU(r), 0, arka=True, kir=.12)
    for v in (.32, h*.52, h-.28): kiris(ag, c((.015, v, .045)), c((w-.015, v, .045)), (.09, .022), r, KOYU(r), pah=.006, egri=0); [civi(ag, c.kay((b[i]+b[i+1])/2, v, .057), .010, r) for i in range(n)]
    t = np.linspace(0, 2*math.pi, 13); boru(ag, c(np.stack([w-.09+.035*np.sin(t), 1.02-.035*np.cos(t)-.03, .062+0*t], 1)), .006, r, DEM(r), n=6, uc=False, kapali=True)
def rulo(ag, c, u, v, R, d0, d1, r, bag=False):
    """rafta ucu görünen tomar: sarmal ağız, içeri çökük göbek; arkası çizilmez"""
    n = 7; f = np.arange(n)*2*math.pi/n+r.random(); k, p, t = 22, int(r.choice((5, 11, 35))), rs(r, .2, .6); cs, sn = np.cos(f), np.sin(f)*rs(r, .88, 1.); H = lambda q, z: c(np.stack([u+cs*q, v+R+sn*q, np.full(n, z)], 1)); uv = r.random(2); a = np.arange(n); b = (a+1) % n
    ag.ekle(np.r_[H(R, d0), H(R, d1)], [(i, j, n+j, n+i) for i, j in zip(a, b)], np.c_[np.tile(f*R, 2), np.repeat([0, .15], n)]+uv, k, p, t, .08, aci=60.)
    ag.ekle(np.r_[H(R, d1), H(R*.45, d1-rs(r, .006, .02)), c(np.array([[u, v+R, d1-.05]]))], [(i, j, n+j, n+i) for i, j in zip(a, b)]+[(n+i, n+j, 2*n) for i, j in zip(a, b)], np.r_[np.c_[np.tile(cs, 2), np.tile(sn, 2)]*np.repeat([[.03], [.012]], n, 0), [[0, 0]]]+uv, k, p, np.r_[np.full(n, t), np.full(n+1, .12)], np.r_[np.full(n, .05), np.full(n+1, .55)], aci=60.)
    if bag: ag.ekle(np.r_[H(R*1.05, d1-.06), H(R*1.05, d1-.045)], [(i, j, n+j, n+i) for i, j in zip(a, b)], np.c_[np.tile(f*R, 2), np.repeat([0, .015], n)], 22, 44, .5, .1, aci=60.)
def cilt(ag, c, u0, u1, v, h, d0, d1, r, pal, don=0.):
    """rafta yatan deri cilt: dışa bakan yuvarlak sırt (kabarık iki bant) ya da sayfa ağzı ve toka; üst ve yan yüz"""
    um = (u0+u1)/2; co_, si = math.cos(don), math.sin(don); q = lambda P: c(np.array([(um+(x-um)*co_-(n-d1)*si, y, d1+(x-um)*si+(n-d1)*co_) for x, y, n in P])); m = (22, pal, rs(r, .12, .55)); uv = r.random(2); k = min(.006, h*.12); sirt = r.random() < .6
    t = [(0, 0), (.22, .75), (.5, 1), (.78, .75), (1, 0)] if sirt else [(0, 0), (1, 0)]; e = min(.014, h*.3); Y0 = d1-e
    if sirt:
        P = [(x, v+h*a, Y0+e*b) for x in (u0, u1) for a, b in t]; ag.ekle(q(P), [(i, 5+i, 6+i, 1+i) for i in range(4)], np.array([(x, a*h) for x in (u0, u1) for a, b in t])*1.5+uv, *m, .12, aci=70.)
        for x in (u0+(u1-u0)*.3, u0+(u1-u0)*.7): ag.ekle(q([(x+z, v+h*a, Y0+e*b+.0035*(0 if a in (0, 1) else 1)) for z in (-.006, .006) for a, b in t]), [(i, 5+i, 6+i, 1+i) for i in range(4)], np.array([(z, a*h) for z in (0, .012) for a, b in t])+uv, 22, pal, min(1, m[2]+.18), .05, aci=70.)
    else:
        ag.ekle(q([(u0, v+k, Y0-.004), (u1, v+k, Y0-.004), (u1, v+h-k, Y0-.004), (u0, v+h-k, Y0-.004)]), [(0, 1, 2, 3)], np.array([(0, 0), (.2, 0), (.2, .05), (0, .05)])+uv, 22, int(r.choice((35, 5, 35))), rs(r, .15, .5), .30)
        for a in (0, h-k): ag.ekle(q([(u0, v+a, Y0), (u1, v+a, Y0), (u1, v+a+k, Y0), (u0, v+a+k, Y0)]), [(0, 1, 2, 3)], np.array([(0, 0), (.2, 0), (.2, .01), (0, .01)])+uv, *m, .1)
        for x in (u0+(u1-u0)*.28, u0+(u1-u0)*.72): ag.ekle(q([(x-.006, v+k*.4, Y0+.002), (x+.006, v+k*.4, Y0+.002), (x+.006, v+h-k*.4, Y0+.002), (x-.006, v+h-k*.4, Y0+.002)]), [(0, 1, 2, 3)], np.array([(0, 0), (.01, 0), (.01, .05), (0, .05)])+uv, 21, 40, .8, .1)
    ag.ekle(q([(u0, v+h, Y0), (u1, v+h, Y0), (u1, v+h, d0), (u0, v+h, d0)]), [(0, 1, 2, 3)], np.array([(0, 0), (.2, 0), (.2, .25), (0, .25)])+uv, *m, .2)
    for x, F in ((u0, (0, 1, 2, 3)), (u1, (3, 2, 1, 0))): ag.ekle(q([(x, v, d0), (x, v, Y0), (x, v+h, Y0), (x, v+h, d0)]), [F], np.array([(0, 0), (.25, 0), (.25, .05), (0, .05)])+uv, 22, 13 if x == u0 or not sirt else pal, .5, .3)
def dolap(ag, c, w, h, d, kat, r, dolu=.9, duzenli=False, ton=None, yuk=None, kutu_=(), iri=1.):
    """açık raflı dolap; c: duvar yüzü, sol alt. Yassı yatan ciltler ve tomar istifi"""
    m = ton or KOYU
    for u in (.02, w-.02): kiris(ag, c((u, 0, d/2)), c((u, h, d/2)), (.040, d), r, m(r), ust=c.N, pah=.007, egri=.002, kir=.12)
    for a in range(int(w/.30)+1): u0 = a*w/(int(w/.30)+1); tahta(ag, c, u0+.003, u0+w/(int(w/.30)+1)-.003, .03, h-.02, .016, r, m(r), 1, kir=.35)
    vs = np.linspace(.12, h-.30, kat) if yuk is None else yuk; vs = list(vs)
    for v in vs+[h]: kiris(ag, c((.0, v-.015, d/2)), c((w, v-.015, d/2)), (d+(.05 if v == h else 0), .032 if v < h else .045), r, m(r), pah=.006, egri=.003 if v < h else 0, kir=.08)
    silme(ag, c.kay(n=d/2), [(d/2-.02, h-.10), (d/2+.015, h-.09), (d/2+.025, h-.045), (d/2+.055, h-.01), (d/2+.055, h+.02), (0, h+.03)], -.03, w+.03, r, m, 1, kir=.05); tahta(ag, c.kay(n=d-.03), .0, w, .0, .10, .025, r, m(r), 1, dik=False, kir=.3)
    dn = ucy(-c.N); vs = vs+[h-.05]; ref = [31, 31, 31, 31]
    for ki, (a, b) in enumerate(zip(vs[:-1], vs[1:])):
        u = .07; H = b-a-.05; tur = 0
        if ki in kutu_:                                              # belge kutusu sırası: ahşap yüz, tunç halka, parşömen etiket
            nk = int(round((w-.12)/.40)); g = (w-.12)/nk
            for q in range(nk):
                cu = .06+g*(q+.5); hk = H-rs(r, .02, .05); ck = c.kay(cu+rs(r, -.004, .004), a+.004, d*.55+rs(r, .10, .13), don=rs(r, -.6, .6)); tas(ag, ck, dort(-g/2+.012, g/2-.012, 0, hk), r, m(r), pah=.008, derin=.18, kir=.12, sade=True)
                t_ = np.linspace(0, 2*math.pi, 8); boru(ag, ck(np.stack([.026*np.sin(t_), hk*.42-.026*np.cos(t_), .012+0*t_], 1)), .0042, r, (21, 40, .7), n=3, uc=False, kapali=True); serit(ag, ck.kay(n=.003), dort(-.055, .055, hk*.62, hk*.62+.052), (22, 13, rs(r, .6, .9)), r, kir=.1); [serit(ag, ck.kay(n=.0042), dort(-.042, rs(r, .01, .042), hk*.62+z_, hk*.62+z_+.005), (22, 43, .1), r) for z_ in (.012, .026, .038)]
            continue
        while u < w-.24:
            z = r.random() if not duzenli else (.2 if tur % 3 < 2 else .8); tur += 1
            if z < .56:
                L = rs(r, .17, .23)*iri if not duzenli else .20; y = a+.002; pal = int(r.choice((22, 26, 31, 22, 13)))
                while y-a < H*(rs(r, .55, .95) if not duzenli else .86):
                    k = rs(r, .035, .075)*iri if not duzenli else .055; k = min(k, H-(y-a)); 
                    if k < .025: break
                    z_ = rs(r, 0, .02)*(not duzenli); cilt(ag, c, u+z_, u+L-rs(r, .005, .02), y, k, .03, d*.52+.135-(rs(r, 0, .025) if not duzenli else 0), r, pal if duzenli else int(r.choice((22, 26, 31, 22, 13))), rs(r, -.06, .06) if not duzenli else 0.); y += k+.001
                u += L+rs(r, .02, .06)
            elif z < dolu:
                R = rs(r, .024, .031)*(1+.5*(iri-1)); n = int(r.integers(3, 6)); y = a+.002; q = 0
                while n > 0 and y-a+2*R < H:
                    d_ = d*.52+rs(r, .10, .13); [rulo(ag, c, u+R+(i+q*.5)*2*R*1.02, y, R, d*.25, d_+rs(r, -.02, .02), r, r.random() < .4) for i in range(n)]; n -= 1; q += 1; y += 2*R*.87
                u += 2*R*1.02*int(5)+.03
            else: u += rs(r, .12, .30)
def sandalye(ag, o, don, r):
    """kâtibin arkalıksız iskemlesi: tornalı dört ayak, deri oturak, minder"""
    M = dy(don); o = np.asarray(o, float); q = lambda x, y, z: M@np.array([x, y, z])+o
    for x in (-.19, .19):
        for z in (-.16, .16): torna(ag, [(.018, 0), (.024, .03), (.015, .07), (.026, .16), (.016, .25), (.024, .36), (.020, .44)], 8, r, KOYU(r), o=q(x, 0, z), kir=.15)
        kiris(ag, q(x, .13, -.16), q(x, .13, .16), (.022, .028), r, KOYU(r), pah=.004, egri=0)
    kiris(ag, q(-.19, .16, 0), q(.19, .16, 0), (.022, .028), r, KOYU(r), pah=.004, egri=0); blok(ag, Cer(q(0, .435, 0), M[:, 0]), (.46, .035, .40), r, KOYU(r), pah=.008, alt=True)
    torna_ = np.linspace(0, 1, 7); us = np.linspace(-.21, .21, 9); vs = np.linspace(-.18, .18, 8); c = Cer(q(0, .47, 0), M[:, 0], -M[:, 2]); izgara(ag, c, us, vs, lambda K: .045*np.clip(1-(np.abs(K[:, 0])/.212)**4, 0, 1)**.5*np.clip(1-(np.abs(K[:, 1])/.182)**4, 0, 1)**.5, (22, 44, .45), .1)
def zemin(ag, x0, x1, z0, z1, r, tur=0, kare=.46, b=.22, cilali=False):
    """tuğla-mermer döşeme: kenarda mermer bordür, içte verev dama ya da balıksırtı yerine büyük levha + porfir köşe taşı"""
    c = Cer((x0, 0, z1), (1, 0, 0), (0, 0, -1)); w, h = x1-x0, z1-z0; dz_ = .0034 if cilali else .002; serit(ag, c.kay(n=.0012 if cilali else -.004), dort(0, w, 0, h), (7, 14, .62) if cilali else HR_, r, kir=.34 if cilali else .55, n=c.N, bol_=6); k = lambda P: np.clip(.12+.30*np.clip(gur(P, .8, 2.), 0, 1)+.10*np.clip(gur(P, 3.1, 7.), 0, 1), 0, .6); ce = c.kay(n=.004); MB = (lambda r: (4, 13, rs(r, .55, .8))) if cilali else globals()["MB"]
    for a in ((0, w, 0, b), (0, w, h-b, h), (0, b, b, h-b), (w-b, w, b, h-b)):
        if a[1]-a[0] > a[3]-a[2]: x = bol(a[0], a[1], .5, 1.1, r); [tas(ag, ce, dort(p+dz_, q-dz_, a[2]+dz_, a[3]-dz_), r, MB(r), pah=.004, sade=True, kir=k) for p, q in zip(x[:-1], x[1:])]
        else: x = bol(a[2], a[3], .5, 1.1, r); [tas(ag, ce, dort(a[0]+dz_, a[1]-dz_, p+dz_, q-dz_), r, MB(r), pah=.004, sade=True, kir=k) for p, q in zip(x[:-1], x[1:])]
    W_, H_ = w-2*b, h-2*b; nx, ny = max(1, round(W_/kare)), max(1, round(H_/kare)); dx, dz = W_/nx, H_/ny; e = .185*kare
    for i in range(nx):
        for j in range(ny):
            u, v = b+(i+.5)*dx, b+(j+.5)*dz; hx, hz = dx/2-dz_, dz/2-dz_; m = (4, int(r.choice((11, 13, 3, 11))), rs(r, .40, .75)) if cilali else (6 if tur == 1 else 5, int(r.choice((0, 21, 23))), rs(r, .35, .8)) if tur else ((8, 0) if r.random() < .5 else (4, 11))+(rs(r, .3, .8),); K = [(u-hx+e, v-hz), (u+hx-e, v-hz), (u+hx, v-hz+e), (u+hx, v+hz-e), (u+hx-e, v+hz), (u-hx+e, v+hz), (u-hx, v+hz-e), (u-hx, v-hz+e)]; tas(ag, ce.kay(n=rs(r, -.0015, .0015)*(.5 if cilali else 1)), np.array(K), r, m, pah=.0035, sade=True, kir=k)
    for i in range(nx+1):
        for j in range(ny+1):
            u, v = b+i*dx, b+j*dz; q = e-(.009 if cilali else .004); K = np.clip(np.array([(u-q, v), (u, v-q), (u+q, v), (u, v+q)]), [b+.002, b+.002], [w-b-.002, h-b-.002]); 
            if .5*abs((K[:, 0]*np.roll(K[:, 1], -1)-np.roll(K[:, 0], -1)*K[:, 1]).sum()) > .001: Kq = K[[k for k in range(4) if np.linalg.norm(K[k]-K[k-1]) > .004]]; tas(ag, ce, Kq, r, PORF(r) if (i+j) % 2 else YES(r), pah=.003, sade=True, kir=k)
def tavan(ag, x0, x1, z0, z1, r, y=4.97, adim=.62, yon="z", ks=(.13, .17)):
    """kaplama tahtası + boyalı kirişler"""
    c = Cer((x0, y, z0), (1, 0, 0), (0, 0, 1)); serit(ag, c.kay(n=-.03), dort(-.1, x1-x0+.1, -.1, z1-z0+.1), (15, 0, .1), r, kir=.6, n=c.N, bol_=4)
    if yon == "z": n = int((x1-x0)/.26); [tahta(ag, c, i*(x1-x0)/n+.003, (i+1)*(x1-x0)/n-.003, 0, z1-z0, .02, r, KOYU(r), 1, kir=.25) for i in range(n)]; m = int(round((z1-z0)/adim)); [kiris(ag, (x0, y-.10, z0+(i+.5)*(z1-z0)/m), (x1, y-.10, z0+(i+.5)*(z1-z0)/m), ks, r, KOYU(r), pah=.014, egri=.004, kir=.2, uc=(False, False)) for i in range(m)]
    else: n = int((z1-z0)/.26); [tahta(ag, c, 0, x1-x0, i*(z1-z0)/n+.003, (i+1)*(z1-z0)/n-.003, .02, r, KOYU(r), 1, dik=False, kir=.25) for i in range(n)]; m = int(round((x1-x0)/adim)); [kiris(ag, (x0+(i+.5)*(x1-x0)/m, y-.10, z0), (x0+(i+.5)*(x1-x0)/m, y-.10, z1), ks, r, KOYU(r), pah=.014, egri=.004, kir=.2, uc=(False, False)) for i in range(m)]
def sandik(ag, o, don, b, r):
    """demir kuşaklı belge sandığı, bombeli kapak"""
    w, h, d = b; c = Cer(o, dy(don)[:, 0]); blok(ag, c, (w, h*.68, d), r, CEV(r), pah=.012, kir=.15); fa = np.linspace(0, math.pi, 9); us = np.linspace(-w/2, w/2, 4); G = np.array([[c((u, h*.68+.006+h*.32*math.sin(a), d/2*math.cos(a))).reshape(3) for u in us] for a in fa]); levha(ag, G, r, CEV(r), kal=.012, cift=False, kenar=True, uvk=.5, kir=.1)
    for s in (-1, 1): F = np.array([(s*w/2, h*.68+.006, 0)]+[(s*w/2, h*.68+.006+h*.32*math.sin(a), d/2*math.cos(a)) for a in fa]); ag.ekle(c(F), [(0, i, i+1) if s > 0 else (0, i+1, i) for i in range(1, 9)][::1], F[:, [2, 1]]/2, *CEV(r), .15, N=c.U*s)
    for u in (-w*.33, 0, w*.33):
        kiris(ag, c((u, .01, d/2+.004)), c((u, h*.68, d/2+.004)), (.035, .006), r, DEM(r), ust=c.N, pah=.0015, egri=0); boru(ag, c(np.array([(u, h*.68+.012+h*.32*math.sin(a)*1.02, d/2*math.cos(a)*1.01) for a in fa])), .0075, r, DEM(r), n=4, uc=False)
    blok(ag, c.kay(0, h*.52, d/2+.008), (.09, .11, .014), r, DEM(r), pah=.003)
def dis():
    r = np.random.default_rng(1204); ag = Ag(); z = Z0+.15; c = Cer((X0-.15, 0, z)); w = X1-X0+.30; cu = w/2; kir = lambda P: np.clip(.30*(1-ss(P[:, 1], .02, .8+.25*gur(P*[1, 0, 0], 1.7, 3)))+.12*np.clip(gur(P, .7, 2.), 0, 1)+.18*ss(P[:, 1], 4.0, 4.8), 0, .5)
    pc = [cu+q for q in (-10.5, -7.5, -4.5, 4.5, 7.5, 10.5)]; kap = Acik(cu, 1.42, 0, 3.42); pen = [Acik(p, .56, 1.42, 2.55, .56) for p in pc]; pd = [Acik(p, .40, 1.55, 2.55, .40) for p in pc]; AC = [kap]+pen
    # derz gövdesi (açıklıklar boş)
    xs = sorted([0, w]+[q for a in [Acik(cu, 1.2, 0, 3.2)]+pd for q in (a.cu-a.w, a.cu+a.w)])
    for a, b in zip(xs[:-1], xs[1:]):
        m = [k for k in [Acik(cu, 1.2, 0, 3.2)]+pd if abs(k.cu-(a+b)/2) < .01]
        if not m: serit(ag, c.kay(n=-.012), dort(a, b, 0, Y), HR_, r, kir=kir, bol_=4)
        else: k = m[0]; (serit(ag, c.kay(n=-.012), dort(a, b, 0, k.v0), HR_, r, kir=kir) if k.v0 else 0); q = kemer_k(k.cu, k.vs, k.w, 8) if k.R else np.array([(b, k.vs), (a, k.vs)]); K = np.vstack([q, [(a, Y), (b, Y)]]); [serit(ag, c.kay(n=-.012), [q[i], q[i+1], (q[i+1][0], Y), (q[i][0], Y)], HR_, r, kir=kir, n=c.N) for i in range(len(q)-1)]
    v = .0; sira(ag, c.kay(n=.035), 0, .52, 0, w, [kap], r, "tas", 0, en=(.7, 1.2), kir=kir, mal=lambda r: (4, 11, rs(r, .35, .7)) if r.random() < .45 else (0, 0, rs(r, .45, .9)), pah=.022)
    for a, b in ((0, cu-1.42), (cu+1.42, w)): silme(ag, c, [(0, .50), (.075, .515), (.085, .55), (.062, .585), (.03, .605), (0, .625)], a, b, r, MB, parca=1.1, kir=.12)
    v = .625; t = 0
    while v < Y-.06:
        if t % 2 == 0: h = min(rs(r, .24, .30), Y-v); sira(ag, c, v, v+h, 0, w, AC, r, "tas", 0, en=(.34, .62), kir=kir, sade="ucuz"); v += h
        else:
            for j in range(3):
                if v+.08 > Y: break
                sira(ag, c, v, v+.08, 0, w, AC, r, "tugla", 0, en=(.27, .36), kir=lambda P: np.clip(kir(P)+.2, 0, .55), derz=.022, sade=True, kay=.5*(j % 2)); v += .08
        t += 1
    for p in pc:                                                      # kafesli pencereler (içeriden de aynı levha)
        kemer_dolgu(ag, c, p, 2.55, .404, .57, 8, n0=-.006); kemer(ag, c, p, 2.55, .40, .55, 15, r, S.mal_kemer(r, 2), n0=.012, soffit=.30, boz=.15)
        for s in (-1, 1): K = sorted((p+s*.40, p+s*.55)); tas(ag, c.kay(n=.014), dort(K[0], K[1], 1.55, 2.55), r, MB(r), pah=.01, sade=True, kir=.12); cc = Cer(c((p+s*.40, 0, .012)).reshape(3), (0, 0, -1) if s < 0 else (0, 0, 1)); serit(ag, cc, dort(0, .32, 1.55, 2.55) if s < 0 else dort(-.32, 0, 1.55, 2.55), MB(r), r, kir=.2)
        silme(ag, c, [(0, 1.42), (.07, 1.435), (.08, 1.50), (.05, 1.545), (0, 1.55)], p-.60, p+.60, r, MB, 1, kir=.15); cy = Cer(c((p, 1.55, 0)).reshape(3), (1, 0, 0), (0, 0, -1)); serit(ag, cy, dort(-.41, .41, -.01, .31), MB(r), r, kir=.3)
        S.kafes(ag, c.kay(n=-.13), p-.40, p+.40, 1.55, 2.55, .40, r, 1, hucre=.20); ci = Cer(c((p, 0, -.175)).reshape(3), (-1, 0, 0)); S.kafes(ag, ci, -.40, .40, 1.55, 2.55, .40, r, 1, hucre=.20)
    kapi_cerceve(ag, c, cu, 1.2, 3.2, r, en=.22, derin=.32); 
    # levha: yazının arkası (4,6 m yazı aynı yerde)
    f = Cer((0, 4.0, Z0+.20)); tas(ag, f.kay(n=.045), dort(-2.42, 2.42, -.29, .29), r, (4, 13, .35), pah=.012, derin=.05, kir=.05)
    for a in ((-2.52, 2.52, -.36, -.28), (-2.52, 2.52, .28, .36), (-2.52, -2.40, -.28, .28), (2.40, 2.52, -.28, .28)): tas(ag, f.kay(n=.062), dort(*a), r, MB(r), pah=.014, derin=.10, kir=.08)
    # revak döşemesi: iki basamak
    cz = Cer((X0-.35, .0, Z0+2.0), (1, 0, 0), (0, 0, -1)); serit(ag, cz.kay(n=.010), dort(0, 28.7, 0, 1.9), HR_, r, kir=.5, n=cz.N, bol_=8); v = 0.
    for d in (.42, .52, .50, .42): sira(ag, cz.kay(n=.018), v, v+d, 0, 28.7, [], r, "tas", 0, en=(.6, 1.3), derz=.008, kir=lambda P: np.clip(.12+.3*np.clip(gur(P, .8, 2.), 0, 1), 0, .5), sade=True, mal=lambda r: ((4, 11), (4, 0), (8, 0))[int(r.integers(3))]+(rs(r, .3, .75),)); v += d
    # sütunlar: 4,72'ye kadar; gövde renkleri değişir
    for i, x in enumerate((-12, -9, -6, -3, 3, 6, 9, 12)):
        q = Ag(); S.sutun(q, 0, 0, r, 0, *S.SUT["b" if i in (2, 5) else "a"]); k = 4.62/3.62; M = np.diag([1, 1, 1]); q.bukul(lambda P: np.c_[P[:, 0], np.where(P[:, 1] < .37, P[:, 1], np.where(P[:, 1] < 2.92, .37+(P[:, 1]-.37)*(3.92-.37)/(2.92-.37), P[:, 1]+1.0)), P[:, 2]]); ag.kat(q, M, (x, .02, Z0+1.0))
    # baş taban ve alınlık
    ca = Cer((-14.45, 0, Z0+1.42)); pr = [(0, 4.64), (.02, 4.64), (.02, 4.80), (.045, 4.805), (.045, 4.955), (.075, 4.975), (.085, 5.02)]; silme(ag, ca, pr, 0, 28.9, r, MB, parca=1.6, kir=.12); alt = Cer((-14.45, 4.64, Z0+.58), (1, 0, 0), (0, 0, 1)); sira(ag, alt, 0, .84, 0, 28.9, [], r, "tas", 0, en=(2.6, 3.2), mal=MB, sade=True, kir=.2); ci = Cer((14.45, 0, Z0+.58), (-1, 0, 0)); silme(ag, ci, pr, 0, 28.9, r, MB, parca=2.4, kir=.2)
    S.kirpi(ag, ca, 5.02, .075, r, 0, cik=.07, n=170, n0=.02); serit(ag, ca.kay(n=.02), dort(0, 28.9, 5.0, 5.12), HR_, r); silme(ag, ca, [(.05, 5.095), (.13, 5.11), (.16, 5.17), (.20, 5.20), (.20, 5.27), (0, 5.30)], -.12, 29.02, r, MB, parca=1.8, kir=.12)
    ust = lambda x: 5.30+2.05*(1-abs(x)/14.7)                          # alınlık üçgeni: tuğla ve taş sıraları kırpılmış
    ct = Cer((0, 0, Z0+1.40)); serit(ag, ct.kay(n=-.012), [(-14.5, 5.29), (14.5, 5.29), (0, 7.32)], HR_, r, kir=.2); v = 5.31; t = 0
    while v < 7.15:
        h = .08 if t % 3 else .24; h = min(h, 7.2-v); e = 14.7*(1-(v+h-5.30)/2.05)-.05
        if e > .2: sira(ag, ct, v, v+h, -e, e, [Acik(0, .80, 5.60, 6.40, .0)], r, "tugla" if t % 3 else "tas", 0, en=(.27, .36) if t % 3 else (.4, .7), sade="ucuz", kir=.15, derz=.02 if t % 3 else .012)
        v += h; t += 1
    fm = Cer((0, 6.12, Z0+1.42)); fa = np.arange(28)*2*math.pi/28; tas(ag, fm.kay(n=.03), np.stack([.62*np.cos(fa), .62*np.sin(fa)], 1), r, (4, 13, .35), pah=.012, derin=.06); S.halka(ag, fm.kay(n=.03), 0, 0, .66, .13, .055, r, MB(r), n=28); GN = (21, 40, .8)
    kiris(ag, fm((0, -.46, .045)), fm((0, .44, .045)), (.055, .028), r, GN, ust=fm.N, pah=.008, egri=0); [kiris(ag, fm((-s*.30, -.30, .045)), fm((s*.30, .30, .045)), (.055, .026), r, GN, ust=fm.N, pah=.008, egri=0) for s in (-1, 1)]; t_ = np.linspace(-math.pi/2, math.pi/2, 9); boru(ag, fm(np.stack([.02+.15*np.cos(t_), .29+.14*np.sin(t_), .055+0*t_], 1)), .024, r, GN, n=6)          # hi-ro
    eg = math.atan2(2.05, 14.7); L = math.hypot(14.9, 2.05)
    for s in (-1, 1):                                                 # eğik silme + çatı yüzü
        U = np.array([s*math.cos(eg), -math.sin(eg), 0]) ; o = np.array([0, 7.36, Z0+1.40]); cr = Cer(o, U) if np.cross(U, [0, 1, 0])[2] > 0 else Cer(o+U*L, -U); silme(ag, cr, [(0, -.17), (.05, -.16), (.09, -.10), (.15, -.06), (.15, .02), (0, .03)], 0, L, r, MB, parca=1.7, kir=.12)
        ck = Cer((s*14.95, 7.38-math.tan(eg)*14.95, Z0+1.62 if s > 0 else Z1-.5), (0, 0, -1) if s > 0 else (0, 0, 1), np.array([-s*math.cos(eg), math.sin(eg), 0])); kiremit(ag, ck, 12.12, 14.95/math.cos(eg), r, lod=1, kir=.15)
    boru(ag, [(0, 7.44, Z0+1.66), (0, 7.45, Z1-.5)], .085, r, (17, 25, .5), n=8)
    # yan ve arka duvar (uzaktan)
    for cs, L_ in ((Cer((X1+.15, 0, Z0+.15), (0, 0, -1)), 10.3), (Cer((X0-.15, 0, Z1-.15), (0, 0, 1)), 10.3), (Cer((X1+.15, 0, Z1-.15), (-1, 0, 0)), 28.3)):
        serit(ag, cs.kay(n=-.012), dort(0, L_, 0, 5.25), HR_, r, kir=kir, bol_=4); v = 0; t = 0
        while v < 5.2: h = .26 if t % 2 == 0 else .24; (sira(ag, cs, v, min(v+h, 5.22), 0, L_, [], r, "tas", 0, en=(.5, .9), kir=kir, sade="ucuz") if t % 2 == 0 else sira(ag, cs, v, min(v+h, 5.22), 0, L_, [], r, "tas", 0, en=(.8, 1.4), kir=kir, sade="ucuz", mal=lambda r: (5, 0, rs(r, .3, .7)))); v += h; t += 1
    [serit(ag, Cer((0, 0, Z1-.15), (-1, 0, 0)), [(-14.15, 5.2), (14.15, 5.2), (0, 7.3)], (0, 0, .5), r, kir=.2)]
    return ag
def ic(bolum):
    r = np.random.default_rng(1453); ag = Ag(); zh, zo, zi = Z0-.15, ZR+.10, ZR-.10; w = X1-X0-.30
    K = [X0+4*(i+.5) for i in range(7)]
    if bolum == 'kor': koridor(ag, r, zh, zo, zi, w, K); return ag
    odalar(ag, zo, zi, K, [int(bolum)]); return ag
def koridor(ag, r, zh, zo, zi, w, K):
    cg = Cer((X1-.15, 0, zh), (-1, 0, 0)); pu = [w/2-q for q in (-10.5, -7.5, -4.5, 4.5, 7.5, 10.5)]
    duvar_ic(ag, cg, w, r, [(w/2-1.2, w/2+1.2, 3.2)]); 
    for p in pu: serit(ag, cg.kay(n=.012), np.vstack([kemer_k(p, 2.55, .40, 8), [(p-.40, 1.55), (p+.40, 1.55)]]), (9, 39, .95), r, n=cg.N); GUN.append(cg.kay(n=.016)(np.c_[np.vstack([kemer_k(p, 2.55, .40, 8), [(p-.40, 1.55), (p+.40, 1.55)]]), np.zeros(11)])); S.kafes(ag, cg.kay(n=.030), p-.40, p+.40, 1.55, 2.55, .40, r, 1, hucre=.20, kal=.02); kemer(ag, cg, p, 2.55, .40, .53, 13, r, lambda i: MB(r), n0=.030); [tas(ag, cg.kay(n=.03), dort(*sorted((p+s*.40, p+s*.53)), 1.50, 2.55), r, MB(r), pah=.01, sade=True) for s in (-1, 1)]; silme(ag, cg, [(0, 1.42), (.06, 1.43), (.07, 1.50), (0, 1.52)], p-.58, p+.58, r, MB, 1)
    kapi_cerceve(ag, cg, w/2, 1.2, 3.2, r, en=.20, derin=.05); co = Cer((X0+.15, 0, zo)); duvar_ic(ag, co, w, r, [(k-.7-(X0+.15), k+.7-(X0+.15), 2.6) for k in K], renk=1)
    for s, cs in ((1, Cer((X1-.15, 0, zo), (0, 0, 1))), (-1, Cer((X0+.15, 0, zh), (0, 0, -1)))): duvar_ic(ag, cs, zh-zo, r, renk=2)
    zemin(ag, X0+.15, X1-.15, zo, zh, r); tavan(ag, X0+.15, X1-.15, zo, zh, r, yon="x", adim=.70)
    for x in (-10, -2, 6, 10): 
        for zz, U, s in ((zo, (1, 0, 0), 1),): f = Cer((x, 2.05, zz), U); kiris(ag, f((0, 0, .0)), f((0, 0, .20)), (.03, .03), r, DEM(r), egri=0); torna(ag, [(.012, 0), (.055, .012), (.075, .045), (.080, .062), (.070, .060), (.04, .03), (0, .025)], 12, r, (21, 40, .6), o=f((0, .01, .20)).reshape(3), aci=60.)
    ka = S.kandil(0, 1.10); [ag.kat(ka, np.eye(3), (x, 4.90, (zo+zh)/2)) for x in (-9, 0, 9)]
    for x in (-10, 10):                                               # koridorda bekleyenlerin sırası (ön duvar dibinde)
        zz = zh-.24; [kiris(ag, (x-.95, .43, zz+dz_), (x+.95, .43, zz+dz_), (.17, .045), r, KOYU(r), pah=.008, egri=.002) for dz_ in (-.09, .09)]; [blok(ag, Cer((x+q, .01, zz)), (.07, .40, .30), r, KOYU(r), pah=.01) for q in (-.75, .75)]
    for i, cx in enumerate(K):
        kapi_cerceve(ag, co, cx-(X0+.15), .7, 2.6, r, en=.15, derin=.2); f = Cer((cx, 3.1, zo)); fa = np.arange(24)*2*math.pi/24; tas(ag, f.kay(n=.035), np.stack([.34*np.cos(fa), .34*np.sin(fa)], 1), r, (21, 40, .85), pah=.012, derin=.035, kir=.1); S.halka(ag, f.kay(n=.035), 0, 0, .325, .05, .016, r, (21, 40, .9), n=24)          # levha: harfin arkası
def odalar(ag, zo, zi, K, hangi):
    for i in hangi:
        cx = K[i]; r = np.random.default_rng(1453+i)
        theo = i == 6; x0, x1 = (cx-2+(.10 if i else .15)), (cx+2-(.10 if i < 6 else .15)); za = Z1+.15; W = x1-x0
        ck = Cer((x1, 0, zi), (-1, 0, 0)); kapi_cerceve(ag, ck, x1-cx, .7, 2.6, r, en=.12, derin=.0, tac=False); duvar_ic(ag, ck, W, r, [(x1-cx-.7, x1-cx+.7, 2.6)], renk=i)
        [kanat(ag, (cx+s*.86, 0, zi-.05), (s*math.cos(.10), 0, -math.sin(.10)), .66, 2.5, r, (0, 0, -1)) for s in (-1, 1)]; ag_es = Cer((cx, 0, ZR), (1, 0, 0), (0, 0, -1)); tas(ag, ag_es.kay(n=.012), dort(-.70, .70, -.14, .14), r, MB(r), pah=.006, derin=.02, kir=.3)
        cb = Cer((x0, 0, zi), (0, 0, -1)); cd = Cer((x1, 0, za), (0, 0, 1)); ca = Cer((x0, 0, za)); D_ = zi-za
        duvar_ic(ag, cb, D_, r, renk=i); duvar_ic(ag, cd, D_, r, renk=i+1); duvar_ic(ag, ca, W, r, renk=i); zemin(ag, x0, x1, za, zi, r, tur=(i % 3) if not theo else 0); tavan(ag, x0, x1, za, zi, r)
        # arka duvar: kemerli niş dolabı (ortada), iki yanında dikey kuşak
        ca2 = ca.kay(n=.0); nw = 1.9; u0 = W/2-nw/2; dolap(ag, ca2.kay(u=u0, n=.03), nw, 2.55, .34, 6, r, duzenli=theo, iri=1.25, yuk=[.12, .56, .98, 1.40, 1.80, 2.18] if not theo else [.12, .50, .88, 1.26, 1.64, 2.02])
        kemer(ag, ca2, W/2, 3.0, .62, .78, 17, r, S.mal_kemer(r, 2) if not theo else (lambda k: MB(r) if k % 2 else PORF(r)), n0=.030); serit(ag, ca2.kay(n=.012), np.vstack([kemer_k(W/2, 3.0, .62, 14), [(W/2-.62, 2.98)]]), (10, 65 if not theo else 60, .42), r, n=ca.N); silme(ag, ca2, [(0, 2.90), (.06, 2.915), (.07, 2.98), (0, 3.0)], W/2-.86, W/2+.86, r, MB, 1); fh = ca2.kay(W/2, 3.24, .016); S.hac(ag, fh, 0, 0, .19, r, (21, 40, .85), h=.02); S.halka(ag, fh, 0, -.02, .32, .03, .012, r, (21, 40, .85), n=24)
        # yan duvar: raf; öbür yanda sandık ve tomar askısı
        s = 1 if i % 2 else -1; cr, cl = (cb, cd) if s > 0 else (cd, cb); uA = 2.2 if s > 0 else D_-2.2-1.9; dolap(ag, cr.kay(u=uA, n=.05), 1.9, 2.3, .32, 5, r, duzenli=theo, iri=1.25, ton=CEV if i % 3 == 0 else KOYU)
        uB = (D_-1.7 if s > 0 else 1.7); q = cl.kay(u=uB if s < 0 else 1.7, n=.36); q = cl((1.7 if s > 0 else D_-1.7, 0, .36)).reshape(3); sandik(ag, q+[0, .010, 0], ucy(cl.U), (.98, .56, .48), r)
        for k in range(3): tomar(ag, q+[0, .575+(.05 if k == 2 else 0), 0]+cl.U*(-.16+.05*k), .34, .026, ucy(cl.N)+rs(r, -8, 8), r, 0)
        # duvardaki tomar askısı: iki sıra çivili tahta, asılı mühürlü fermanlar
        ue = 3.6 if s > 0 else D_-3.6; n = 7 if theo else 5; kiris(ag, cl((ue-.85, 1.92, .02)), cl((ue+.85, 1.92, .02)), (.09, .03), r, KOYU(r), ust=cl.U*0+cl.N, pah=.006, egri=0)
        for k in range(n):
            u = ue-.72+1.44*k/(n-1); boru(ag, cl(np.array([(u, 1.92, .03), (u, 1.925, .075), (u, 1.94, .08)])), .006, r, (21, 40, .6), n=5); L = .46 if theo else rs(r, .34, .52); wd = .15 if theo else rs(r, .13, .19); kk = Cer(cl((u, 1.90-L/2, .052)).reshape(3), cl.U); kagit(ag, kk, wd, L, r, 0); boru(ag, cl(np.array([(u-wd*.4, 1.90, .056), (u, 1.935, .072), (u+wd*.4, 1.90, .056)])), .0022, r, (22, 44, .5), n=3, uc=False)
            km = Cer(cl((u, 1.90-L-.03 if theo else 1.90-L*.86, .066)).reshape(3), cl.U, -cl.V if False else cl.V); S.muhur(ag, km, r, 0)
        # masa ve takımı (P15), arkasında iskemle, önünde kilim yok: kâtip ayakta
        mz = Z1+2.2; q = Ag(); q = S.masa(0); ag.kat(q, dy(180 if False else 0), (cx, .008, mz)); sandalye(ag, (cx+.62*(1 if i % 2 else -1), .008, Z1+.82), 12*(1 if i % 2 else -1), r)
        if theo:                                                      # yedi nüsha, yedi mühür: cetvelle dizilmiş
            for k in range(7): x = cx-.84+.28*k; kitap(ag, (x, .81, mz+.27), (.17, .045, .21), 90, r, 0, 31); kagit(ag, YER.kay(x, -(mz+.27), .857), .13, .17, r, 1); S.muhur(ag, YER.kay(x, -(mz+.30), .866), r, 0)
        ka = Ag(); ka = S.kandil(0, 1.34); ag.kat(ka, np.eye(3), (cx, 4.90, Z1+2.5))
GUN = []; OD = [X0+4*(i+.5) for i in range(7)]; KAN = (-9, 0, 9)
def alev(ag, o, h=.034):
    from sus import Sus
    ag.torna([(.0004, 0), (.18*h, .16*h), (.27*h, .40*h), (.24*h, .64*h), (.12*h, .92*h), (.0004, 1.25*h)], 8, "mum", o=o)
def lambalar():
    """(ışık, alev yeri): masa mumu, odanın ve koridorun kandilleri, duvar kandilleri"""
    L, A = [], []
    for i, cx in enumerate(OD): L += [(cx, 3.46, Z1+2.5, .62, .20), (cx-.33, 1.17, Z1+1.98, .22, .02)]; A += [((cx-.33+.004, .808+.281, Z1+1.98+.002), .036)]+[((cx+.27*math.cos(a), 3.56+.030, Z1+2.5+.27*math.sin(a)), .030) for a in 2*math.pi*(np.arange(6)+.25)/6]
    for x in KAN: L.append((x, 3.70, (ZR+Z0)/2-.025, .62, .20)); A += [((x+.27*math.cos(a), 3.80+.030, (ZR+Z0)/2-.025+.27*math.sin(a)), .030) for a in 2*math.pi*(np.arange(6)+.25)/6]
    for x in (-10, -2, 6, 10): L.append((x, 2.20, ZR+.32, .20, .02)); A.append(((x, 2.09, ZR+.30), .040))
    return L, A
def pencereler(): z = Z0-.16; return [((p-.40, 1.55, z), (.80, 0, 0), (0, 1.35, 0), (0, 0, -1), 1.5) for p in (-10.5, -7.5, -4.5, 4.5, 7.5, 10.5)]+[((-1.2, 0, z), (2.4, 0, 0), (0, 3.2, 0), (0, 0, -1), .34)]
if __name__ == "__main__":
    L = sys.argv[1:] or ["dis", "ic"]
    if "dis" in L: yaz_kit("kanc_dis_k0", dis(), (), 0., 96); yaz_golge("kanc_g", [(X0-.1, 0, Z0-.1, -1.2, 5, Z0+.1), (1.2, 0, Z0-.1, X1+.1, 5, Z0+.1), (-1.2, 3.2, Z0-.1, 1.2, 5, Z0+.1), (X0-.1, 0, Z1-.1, X0+.1, 5, Z0), (X1-.1, 0, Z1-.1, X1+.1, 5, Z0), (X0, 0, Z1-.1, X1, 5, Z1+.1), (-14.6, 5.0, Z1-.3, 14.6, 5.25, Z0+1.55), (-10, 5.25, Z1-.3, 10, 5.95, Z0+1.5), (-5, 5.95, Z1-.3, 5, 6.65, Z0+1.5), (-1.5, 6.65, Z1-.3, 1.5, 7.25, Z0+1.5)]+[(x-.27, 0, Z0+.73, x+.27, 4.7, Z0+1.27) for x in (-12, -9, -6, -3, 3, 6, 9, 12)])
    if set(L) & {"ic", "kor", "alev", *"0123456"}:
        LA, AL = lambalar()
        from sus import Sus, yaz
        if "ic" in L or "alev" in L:
            a = Sus(); [alev(a, o, h) for o, h in AL]; yaz("kanc_alev", a, (), 0., 8)
        H = {b: ic(b) for b in ("kor", *"0123456")}
        if GUN: gk = Sus(); [gk.ekle(q, [(0, i, i+1) for i in range(1, len(q)-1)], np.zeros((len(q), 2)), 0, 0, .5, 0.) for q in GUN]; yaz("kanc_gun", gk, (), 0., 8)
        for b, ad in [("kor", "kanc_kor")]+[(q, "kanc_oda_"+q) for q in "0123456"]:
            if "ic" in L or b in L:
                Q, T, n = [], [], 0
                for k in H:
                    if k != b: p, _, _, _, _, d = H[k].bir(); Q.append(p); T.append(d+n); n += len(p)
                pisir.yaz(ad, H[b], LA, pencereler(), CIKTI, engel=(np.concatenate(Q), np.concatenate(T)), ortam=.022, ortam_g=.012, sekme=.16)
