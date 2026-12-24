#!/usr/bin/env python3
"""konsey.py (F2): konsey masası ve 10h heyetinin bayrağı.
  P15=… CIKTI=… python3 konsey.py  → konsey_sus, konsey_ipek, konsey_alev, konsey_kit · heyet_bayrak (.i3d)
Konsey kökü: masanın ortası (byz_city.gd _build_council c), tahta x ±1,2, z ±0,55, üstü 0,82. Bayrağın kökü: elçinin kökü (gönder 0,35; ·; 0,1, bez z 0,1…1,0, y 1,8…2,4: eski kutunun yeri)"""
import sys, math, numpy as np
from sus import *
from esya_huzur import pervaz, IU, sacak
import esya_huzur as E
from zindan import yaz_kit, AH, DEM, kiris, boru, torna, blok, Ag, Cer, YER, rs, gur, ss, serit, dort, izgara
import saray as S
SY = (.62, .826, -.12)
def konsey():
    s = Sus(); r = np.random.default_rng(1453)
    for i in range(5): z0 = -.55+i*.22; s.kutu((-1.2, .780, z0+.0015), (1.2, .820+r.uniform(-.0012, .0012), z0+.2185), {"*": "ceviz"}, .005, ton=r.uniform(.3, .7), u0=r.uniform(0, 1), bos=("-y",))
    for q in (-1, 1): s.kutu((q*1.195-.026, .772, -.562), (q*1.195+.026, .824, .562), {"*": "ceviz"}, .008, ton=.35, u0=.3*q)
    pervaz(s, -1.10, 1.10, -.46, .46, [(0, .640), (.006, .643), (.006, .780)], ["ceviz", "oyma"], ton=.60); pervaz(s, -1.10, 1.10, -.46, .46, [(.004, .622), (.016, .630), (.016, .643), (.004, .648)], "ceviz", ton=.4)
    for x in (-1.08, 0, 1.08):
        for z in (-.44, .44):
            s.torna([(.030, 0), (.044, .008), (.047, .035), (.032, .06), (.036, .09), (.042, .12), (.042, .17), (.030, .185), (.022, .21), (.038, .29), (.044, .38), (.038, .46), (.025, .53), (.032, .545), (.040, .558), (.032, .572), (.028, .59), (.042, .61), (.044, .64)], 14, "ceviz", o=(x, 0, z), kir=lambda q: .5*ss(-q[:, 1], -.12, 0), ton=.45); s.torna([(.0435, .135), (.0448, .137), (.0448, .155), (.0435, .157)], 14, "tunc", o=(x, 0, z)); s.kutu((x-.045, .64, z-.045), (x+.045, .780, z+.045), {"*": "ceviz"}, .006, ton=.4)
        s.kutu((x-.020, .125, -.40), (x+.020, .162, .40), {"*": "ceviz"}, .006, ton=.4, kir=.2)
    s.kutu((-1.06, .128, -.022), (1.06, .160, .022), {"*": "ceviz"}, .006, ton=.5, kir=.2)
    # masa şamdanı: üç ayak, düğümlü gövde, damlalık; mum
    x, y, z = SY
    for i in range(3): a = i*2*math.pi/3+.4; t = np.linspace(0, 1, 7); s.boru(np.stack([x+(.012+.058*t)*math.cos(a), y+.040-.034*t**1.5+.006*np.sin(t*6), z+(.012+.058*t)*math.sin(a)], 1), .0075-.002*t, "tunc", 7)
    s.torna([(.012, .026), (.022, .036), (.024, .046), (.012, .058), (.009, .075), (.017, .092), (.018, .102), (.009, .116), (.0085, .150), (.015, .160), (.036, .172), (.048, .184), (.050, .190), (.044, .188), (.016, .182), (.015, .206), (.012, .207)], 16, "tunc", o=(x, y, z))
    s.torna([(.0118, .200), (.0118, .24), (.0112, .315), (.0108, .330), (.008, .334), (.0004, .330)], 14, "mum", o=(x, y, z), yiv=lambda ph, q: .10*np.sin(3*ph+1)*ss(q, .27, .33)+.2*np.clip(np.cos(ph-2), 0, 1)**10*ss(q, .25, .29)); s.boru([(x, y+.328, z), (x+.001, y+.338, z), (x+.002, y+.344, z)], .0016, "oyma", 5)
    # iki kadeh ve gümüş sahan yerine tunç tabak; kum saati
    for cx, cz in ((-.98, -.30), (.96, .30)): s.torna([(.026, 0), (.028, .004), (.010, .012), (.0075, .040), (.012, .050), (.0075, .058), (.014, .068), (.030, .085), (.037, .112), (.036, .135), (.033, .134), (.030, .100), (.0004, .088)], 16, "altin", o=(cx, .826, cz))
    yaz("konsey_sus", s, (), 0., 128, kapali_kir)
    a = Sus(); a.torna([(.0004, .336), (.0040, .342), (.0058, .351), (.0052, .362), (.0033, .375), (.0014, .388), (.0004, .397)], 10, "mum", o=SY); yaz("konsey_alev", a, (), 0., 16)
    # mor ipek yol örtüsü: iki uçtan sarkar
    a = Sus(); hx = 1.224; kv = np.array([(-hx-.006, .50), (-hx-.010, .58), (-hx-.008, .68), (-hx-.005, .77), (-hx+.002, .812), (-hx+.014, .8262), (-1.0, .8245), (-.5, .8238), (0, .8236)]); kv = np.r_[kv, (kv*[-1, 1])[::-1][1:]]; l = np.r_[0, np.cumsum(np.hypot(*np.diff(kv, axis=0).T))]; z = np.linspace(-.25, .25, 25); d = np.clip((.80-kv[:, 1])/.30, 0, 1)[:, None]*(.011*np.sin(z*28+2)+.008*np.sin(z*51+4))[None]; sg = np.sign(kv[:, 0])[:, None]
    G = np.stack([kv[:, :1]+sg*(d+np.abs(d)*.6), np.repeat(kv[:, 1:], 25, 1), np.repeat(z[None], len(kv), 0)], -1); a.yama(G, IU(np.repeat(z[None], len(kv), 0)+.125, np.repeat(l[:, None], 25, 1)), 180., .45, .05, cev=True)
    for q in (0, -1): e = G[q]; [sacak(a, e[i], e[i+1], .055, lambda t: ((.245, .245), (.255, .262)), .006, np.random.default_rng(i), gen=.0045) for i in range(24)]
    for i, U in enumerate(a.UV):
        if len(U) == 6: a.UV[i] = np.array([[.03+.002*(j % 2), .245+.004*(j//2)] for j in range(6)])
    yaz("konsey_ipek", a, engel("konsey_sus"), 0., 96, kapali_kir, cift=True)
    # surların haritası, mühürlü yazılar, tomarlar, cilt
    k = Ag(); y0 = .8265; c = YER.kay(-.40, -.10, y0, don=-12); w, h = .74, .52; us, vs = np.linspace(-w/2, w/2, 17), np.linspace(-h/2, h/2, 13); yuk = lambda K: .0015+.010*np.clip((np.abs(K[:, 0])-w*.36)/(w*.14), 0, 1)**2+.006*np.clip((np.abs(K[:, 1])-h*.36)/(h*.14), 0, 1)**2+.0022*(gur(np.c_[K, K[:, :1]*0], 6., 3.)+.4); izgara(k, c, us, vs, yuk, (22, 13, .9), lambda P: .06+.10*np.clip(gur(P, 5., 1.), 0, 1), uvk=.9)
    MU = (22, 43, .12); KZ = (22, 60, .4)
    def cizgi(p, en, m): 
        p = np.asarray(p, float); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n = np.c_[-t[:, 1], t[:, 0]]; A = p+n*en/2; B = p-n*en/2; Q = np.r_[A, B]; k.ekle(c(np.c_[Q, yuk(Q)+.0012]), [(len(p)+i, len(p)+i+1, i+1, i) for i in range(len(p)-1)], Q, *m, 0., N=c.N)
    t = np.linspace(0, 1, 26); kara = np.stack([-.26+.05*np.sin(t*2.2), -.18+.36*t], 1); halic = np.stack([-.21+.42*t, .18-.04*np.sin(t*3.1)-.05*t**2], 1); marm = np.stack([-.26+.47*t, -.18+.02*np.sin(t*9)+.22*t**2.2], 1); [cizgi(q, e, m) for q, e, m in ((kara, .0045, MU), (kara+[-.011, 0], .0022, MU), (kara+[-.019, 0], .0022, KZ), (halic, .0024, MU), (marm, .0024, MU))]
    for i in range(1, 25, 2): p = kara[i]; cizgi([p+[-.006, -.005], p+[-.006, .005]], .011, MU)
    for p in ((.02, .06), (.12, .05), (-.08, -.04), (.05, -.06)): cizgi([(p[0]-.012, p[1]), (p[0]+.012, p[1])], .003, KZ); cizgi([(p[0], p[1]-.012), (p[0], p[1]+.012)], .003, KZ)
    for i in range(5): cizgi([(.20, .20-.016*i), (.31-.03*(i % 2), .20-.016*i)], .003, MU)
    for i, (x, z) in enumerate(((-.70, -.30), (-.08, -.27), (-.72, .07), (-.09, .12))): blok(k, Cer((x, y0+.008, z), S.dy(20*i)[:, 0]), (.045, .020, .030), r, (21, 34, .4), pah=.004)
    S.kagit(k, YER.kay(.25, -.24, y0+.001, don=9), .21, .29, r, 0); S.muhur(k, YER.kay(.27, -.36, y0+.008), r, 0); S.kagit(k, YER.kay(.93, .22, y0+.001, don=-24), .20, .27, r, 0)
    for i, (x, z, q) in enumerate(((.42, .40, 12), (.47, .46, 5), (.45, .43, 9))): S.tomar(k, (x, y0+(.050 if i == 2 else 0), z), .30, .028, q, r, 0, i != 1)
    S.kitap(k, (.92, y0, -.02), (.27, .07, .20), 14, r, 0, 26); S.kitap(k, (.915, y0+.07, -.02), (.24, .055, .18), -6, r, 0, 22)
    torna(k, [(.036, 0), (.040, .012), (.034, .045), (.026, .058), (.030, .070), (.022, .070), (.018, .05)], 12, r, (6, 26, .3), o=(.06, y0, -.38), boz=.03, kir=.12); boru(k, np.array([(.06, y0+.045, -.38), (.072, y0+.13, -.395), (.102, y0+.24, -.415)]), [.003, .0035, .002], r, (22, 13, .9), n=5); S.tuy(k, (.102, y0+.24, -.415), (.05, y0+.05, -.37), r)
    yaz_kit("konsey_kit", k, engel("konsey_sus"), 0., 112)
def bayrak():
    r = np.random.default_rng(29); k = Ag(); x, z0 = .35, .1; kiris(k, (x, 0, z0), (x, 2.40, z0), (.046, .046), r, (14, 19, .55), yuv=True, kes=6, egri=.004, kir=lambda P: .10+.25*np.exp(-((P[:, 1]-1.15)/.2)**2))
    torna(k, [(.024, 2.385), (.030, 2.392), (.030, 2.41), (.018, 2.425), (.032, 2.455), (.030, 2.475), (.014, 2.50), (.004, 2.545), (.0005, 2.55)], 12, r, (21, 40, .75), o=(x, 0, z0), aci=60.)
    n, m = 40, 26; u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m)); f = [1.3, 4.1, 2.2]; d = (.006+.055*u**1.2)*(np.sin(u*10.5+v*1.6+f[0])+.35*np.sin(u*21+v*3+f[1]))+.03*u*np.sin(v*4+f[2]); dus = -.075*u**1.7*(1-.25*v)+.010*np.sin(u*12+1)*v-.012*np.sin(math.pi*np.clip(u*1.0, 0, 1))*0; cek = .018*np.abs(np.sin(v*math.pi*2.5))*(1-ss(u, 0, .12)); G = np.stack([x+d, 1.80+.60*v+dus, z0+.026+cek+(.9-.05*u)*u], -1); P = G.reshape(-1, 3); i = (np.arange(m-1)[:, None]*n+np.arange(n-1)).ravel(); F = [(a, a+1, a+n+1, a+n) for a in i]; ku = u.ravel(); kv = v.ravel()
    kenar = np.minimum(np.minimum(kv, 1-kv)*.6, (1-ku)*.9); k.ekle(P, F, np.c_[ku*.9, -kv*.6]*1.6, 22, 52, np.clip(.86-.30*(kenar < .016), 0, 1), np.clip(.05+.10*np.clip(gur(P, 3., 2.), 0, 1)+.22*np.clip(ku-.72, 0, 1), 0, .4), gev=.55*ku**1.4)
    for vv in (.02, .5, .98): y = 1.80+.60*vv; t = np.linspace(0, 2*math.pi, 11); boru(k, np.stack([x+.030*np.cos(t), y+.004*np.sin(2*t), z0+.004+.032*np.sin(t)], 1), .0042, r, (22, 41, .5), n=5, uc=False, kapali=True); boru(k, [(x+.02, y, z0+.03), (x+.028, y-.05, z0+.036), (x+.022, y-.10, z0+.030)], [.004, .0035, .003], r, (22, 41, .5), n=5)
    yaz_kit("heyet_bayrak", k, (), 0., 96)
if __name__ == "__main__":
    for q in sys.argv[1:] or ["konsey", "bayrak"]: globals()[q]()
