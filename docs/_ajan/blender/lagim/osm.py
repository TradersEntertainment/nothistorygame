"""F3 lağım: 21o (Osmanlı lağımı) ve 21 (karşı lağım, sorgu odası) parçaları; çöküntü ve gedik. yerler.py bunu içe alır."""
import numpy as np, math
from geo import *
import geo, kit as K_, yerler as Y_
from kit import parca, kama, civi, _yon, kay_, yonga
from yerler import R, hucre, cubuk, mum, son, levha, toprak_duvar, zemin, tahta, tas_sac, ip, sepet, kazma, kurek, kuyu
from odalar import orgu, duz, arka, kemer, tavan, masa_kaba, tabure, testi, kagit, su_kase, canak, zeytinler, somun, parca_ekmek, HARITA, YAZI


@parca("kuyu_o")
def _kuo(ad, orn): return kapanma(kuyu(1.0, 3000, su=(0.10, 1.15, 0.34, 0.26), yonga_n=10).dizi(), [K_.dilim(**K_.DIL["dilim_a"]).dizi()], 0.55, orn)


@parca("direk_yigini")
def _dy(ad, orn):
    """kesilmiş meşe direkler, iki taban ağacı üstünde; duvara dayalı kaplama tahtaları. Kök (1,0; 0; 2,4); duvar x +0,14"""
    A = Ag(); r = R(1201)
    for z in (-0.62, 0.66): tomruk(A, (-0.46, 0.045, z), (0.12, 0.045, z+0.03), 0.050, 0.048, 1202+int(z*9), kabuk=0.8, ton=0.3, k=9, n=5, kir=0.6)
    yer = [(-0.38, 0.175), (-0.20, 0.178), (-0.02, 0.172), (-0.29, 0.330), (-0.10, 0.332), (-0.20, 0.486)]
    for i, (x, y) in enumerate(yer): L = r.uniform(1.02, 1.14); s = r.normal(0, 0.05); tomruk(A, (x+r.normal(0, 0.006), y, -L+s), (x+r.normal(0, 0.012), y+r.normal(0, 0.005), L+s), 0.086, 0.078, 1210+i, kabuk=[0.85, 0.5, 0.9, 0.35, 0.8, 0.6][i], ton=0.55+r.uniform(-0.06, 0.06), k=12, n=15, egri=0.016, budak=3, uc_ton=0.75)
    for s in (-1, 1): tomruk(A, (-0.505, -0.05, s*0.60), (-0.515, 0.46, s*0.62), 0.026, 0.022, 1230+s, kabuk=0.6, ton=0.35, k=8, n=5, egri=0.004, budak=1)
    for i in range(4): z = 1.20+i*0.055; en = r.uniform(0.17, 0.24); tahta(A, (-0.20+0.02*i, 0.0, z-0.10*i), (0.085, 1.72+r.uniform(-0.1, 0.12), z+0.02), en, 0.028, 1240+i, 0.55+r.uniform(-0.05, 0.08), kir=lambda Q: 0.35*ss(0.3, 0, Q[:, 1])+0.05, ust=(1, 0, 0), n=5)
    for i in range(14): yonga(A, (r.normal(-0.45, 0.2), 0.012, r.normal(0, 0.8)), r, 1260+i, 0.8)
    return son(A, orn=orn, mes=0.35)


# ------------------------------------------------------------------ yan gedik (21o baskını): sol duvarı delinmiş dilim
def dilim_gedik():
    D = K_.dilim(31, yol=2, tas_n=9, moloz=0.8, kok=3).dizi(); r = R(1301); g = Gur(1301); cy, cz, ry, rz = 0.92, -0.98, 0.92, 0.66; P = D["p"]; a = np.arctan2((P[:, 1]-cy)/ry, (P[:, 2]-cz)/rz); kn = lambda a: 1+0.13*g(np.stack([np.cos(a)*1.3, np.sin(a)*1.3, a*0], -1), 1.0, 2); q = np.hypot((P[:, 1]-cy)/ry, (P[:, 2]-cz)/rz)/kn(a); ic = (q < 1.0) & (P[:, 0] < -0.92) & (P[:, 1] > 0.02); F = D["f"]; F = F[~ic[F].all(1)]; A = Ag(); A.p, A.n, A.uv, A.uv2, A.r, A.f, A.k = [P], [D["n"]], [D["uv"]], [D["uv2"]], [D["r"]], [F], len(P)
    # gediğin içi: −x'e giden, daralan kırık ağız ve ardındaki dar lağım
    n, m = 12, 34; th = np.linspace(-np.pi, np.pi, m); q = np.linspace(0, 1, n); X = -1.05-1.9*q**1.2; TH, X_ = np.meshgrid(th, X); k = kn(TH)*(1.06-0.20*ss(0.0, 0.35, q)[:, None])*(1+0.05*g(np.stack([X_*3, np.cos(TH)*2, np.sin(TH)*2], -1), 1.0, 2)); Yy = np.maximum(cy+ry*k*np.sin(TH), 0.02+0.02*g(np.stack([X_, TH*0, TH], -1), 3.0, 1)); Zz = cz+rz*k*np.cos(TH); Q = np.stack([X_, Yy, Zz], -1); Q[:, -1] = Q[:, 0]; kat = 0.6+0.3*g(Q+4, 1.4, 2); kat = np.where(Yy < 0.06, 1.8, kat); levha(A, Q, None, np.clip(kat, 0, 2), 1, K_.tabaka(Q[..., 0], Yy, Zz, Gur(900)), 0.35, uv=np.stack([X_, TH*0.75], -1), ters=False, ad="gedik_ic")
    k2 = np.concatenate([Q[-1, :-1], [[X[-1], cy, cz]]]); A.ekle(k2, np.array([(i, (i+1) % (m-1), m-1) for i in range(m-1)]), k2[:, 1:]/1.7, 0.8, 0.35, 0.4, 0.)
    for i in range(22):         # kırık ağzın taşları ve kesekleri
        t = r.uniform(-0.35*np.pi, 1.35*np.pi); k_ = float(kn(np.array([t]))[0])*r.uniform(0.96, 1.10); b = 0.07+0.20*r.random()**1.5; tg = r.random() < 0.25; tas(A, (b*1.3, b*(0.35 if tg else 0.85), b*1.1), 1320+i, (-1.13+r.uniform(-0.12, 0.05), max(cy+ry*k_*np.sin(t), 0.05), cz+rz*k_*np.cos(t)), don(r.normal(size=3), r.uniform(-60, 60)), ton=0.97 if tg else r.uniform(0.3, 0.65), kir=0.35+0.4*r.random(), bol=4 if b > 0.13 else 3, kup=1.0 if tg else 0.4, gur=0.05)
    def yuk(x, z_): e = g(np.stack([x, x*0, z_], -1), 4.0, 2); return 0.44*np.exp(-((z_-cz)/0.55)**2)*ss(-0.15, -1.15, x)*(1+0.3*e)+0.02*e-0.03
    yigin(A, yuk, -1.9, 0.1, -1.95, -0.05, 0.07, kat=1.0, nem=0.25, enaz=0.0, ton=0.46)
    for i in range(30): x, z_ = -0.35-0.85*r.random()**0.7, cz+r.normal(0, 0.42); b = 0.03+0.17*r.random()**2.4; y = max(float(yuk(np.array([x]), np.array([z_]))[0]), 0); tas(A, (b*1.35, b*0.85, b*1.1), 1360+i, (x, y+b*0.22, np.clip(z_, -1.9, -0.1)), don(r.normal(size=3), r.uniform(0, 180)), ton=0.97 if r.random() < 0.2 else r.uniform(0.25, 0.7), kir=lambda Q, y=y, b=b: 0.30+0.6*ss(b*0.4, -0.01, Q[:, 1]-y), bol=4 if b > 0.09 else 3, gur=0.05)
    return A
@parca("dilim_gedik")
def _dg(ad, orn): t = K_.dilim(**K_.DIL["dilim_a"]).dizi(); return kapanma(dilim_gedik().dizi(), [kay_(t, (0, 0, 2.0)), kay_(t, (0, 0, -2.0))], 0.6, orn)


@parca("agiz")
def _ag(ad, orn):
    """yıkılmış kazı yüzünden kalan kırık çerçeve: tünel kesitine oturur, ortası açık (z ±0,2)"""
    A = Ag(); r = R(1401); g = Gur(1401); n, m = 7, len(K_.KES); c = np.array([0, 1.15]); d = K_.KES-c; t = np.linspace(0, 1, m); ang = np.arctan2(d[:, 1], d[:, 0]); ic = 0.80+0.12*g(np.stack([np.cos(ang)*1.6, np.sin(ang)*1.6, ang*0], -1), 1.0, 2); ic = np.where(d[:, 1] < -0.9, 0.96, ic)
    prof = [(1.04, 0.30), (0.5, 0.24), (0.12, 0.13), (0.0, 0.0), (0.15, -0.13), (0.5, -0.24), (1.04, -0.30)]; P = np.zeros((n, m, 3))
    for i, (q, z) in enumerate(prof): k = ic+(1.03-ic)*q; P[i, :, :2] = c+d*k[:, None]; P[i, :, 2] = z+0.05*g(np.stack([d[:, 0]*2, d[:, 1]*2, t*0+i], -1), 1.0, 2)
    P[..., 1] = np.where(d[None, :, 1] < -1.05, P[..., 1]-0.03, P[..., 1]); levha(A, P, None, np.clip(0.6+0.4*g(P, 2.0, 2), 0, 1), 1, K_.tabaka(P[..., 0], P[..., 1], P[..., 2]*0, Gur(900)), 0.3, uv=np.stack([np.broadcast_to(K_.YAY, (n, m)), np.broadcast_to(np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=-1).mean(1))][:, None], (n, m))], -1), ters=True)
    for i in range(20): j = r.integers(m); p = c+d[j]*(ic[j]+r.uniform(0.0, 0.10)); b = 0.07+0.17*r.random()**1.6; tg = r.random() < 0.3; (tas(A, (b*1.4, b*(0.35 if tg else 0.85), b*1.2), 1410+i, (p[0], p[1], r.uniform(-0.15, 0.15)), don(r.normal(size=3), r.uniform(-40, 40)), ton=0.97 if tg else r.uniform(0.3, 0.7), kir=0.35+0.4*r.random(), bol=4, kup=1.0 if tg else 0.5, gur=0.04) if p[1] > 0.1 else None)
    def yuk(x, z_): e = g(np.stack([x, x*0, z_], -1), 4.0, 2); return (0.10+0.24*np.exp(-((np.abs(x)-0.95)/0.35)**2))*np.exp(-(z_/0.55)**2)*(1+0.4*e)+0.02*e-0.03
    yigin(A, yuk, -1.2, 1.2, -1.0, 1.1, 0.075, kat=1.0, nem=0.25, enaz=0.0, ton=0.46)
    for i in range(26): x, z_ = r.uniform(-1.05, 1.05), r.normal(0.1, 0.42); b = 0.03+0.13*r.random()**2.4; y = max(float(yuk(np.array([x]), np.array([z_]))[0]), 0); tas(A, (b*1.35, b*0.85, b*1.1), 1440+i, (x, y+b*0.2, z_), don(r.normal(size=3), r.uniform(0, 180)), ton=0.97 if r.random() < 0.2 else r.uniform(0.25, 0.7), kir=lambda Q, y=y, b=b: 0.3+0.6*ss(b*0.4, -0.01, Q[:, 1]-y), bol=3, gur=0.05)
    return kapanma(A.dizi(), [K_.dilim(**K_.DIL["dilim_a"]).dizi(), kay_(K_.dilim(**K_.DIL["dilim_a"]).dizi(), (0, 0, 2.0))], 0.5, orn)


for i_, (b_, s_) in enumerate((((1.0, 0.72, 0.85), 1501), ((1.0, 0.55, 0.70), 1502), ((0.85, 0.90, 0.80), 1503))):
    def _kes(ad, orn, b_=b_, s_=s_, i_=i_):
        """kopan toprak keseği: birim boyda, ölçekle kullanılır; içinde taş, dibinde kazma yüzü"""
        A = Ag(); r = R(s_); tas(A, b_, s_, ton=0.42 if i_ != 1 else 0.60, bol=9, kat=["siki", "kazi", "siki"][i_], yuz=11, yum=0.13, gur=0.16, nem=0.25); D = A.dizi()
        for i in range(4): v = r.integers(len(D["p"])); b = r.uniform(0.10, 0.22); tas(A, (b*1.3, b*0.8, b), s_*10+i, D["p"][v]*0.94, don(r.normal(size=3), 40), ton=r.uniform(0.3, 0.7), kir=0.4, bol=4, gur=0.04)
        return kapanma(A.dizi(), [], 0.4, orn)
    parca("kesek_%s" % "abc"[i_])(_kes)


@parca("cokuntu")
def _co(ad, orn):
    """çökmüş tavan: tüneli dolduran toprak, taş ve kırık kalaslar. Kök yıkıntının ucu (z 0), −z'ye 4,5 m yükselir"""
    A = Ag(); r = R(1601); g = Gur(1601)
    def yuk(x, z_): e = g(np.stack([x*1.1, x*0, z_*1.1], -1), 1.6, 3); return ss(0.25, -3.4, z_)*2.45*(1+0.10*np.cos(x*1.5))+0.24*e*ss(0.2, -0.7, z_)-0.03
    yigin(A, yuk, -1.24, 1.24, -4.5, 0.4, 0.085, kat=lambda Q: 0.7+0.3*g(Q, 1.5, 2), nem=0.25, enaz=0.0, ton=0.45)
    for i in range(70): x, z_ = r.uniform(-1.05, 1.05), 0.35-3.4*r.random()**1.3; b = 0.05+0.34*r.random()**2.6; y = max(float(yuk(np.array([x]), np.array([z_]))[0]), 0); tg = r.random() < 0.15; tp = r.random() < 0.35; tas(A, (b*1.35, b*(0.4 if tg else 0.8), b*1.1), 1610+i, (x, y+b*0.15, z_), don(r.normal(size=3), r.uniform(0, 180)), ton=0.97 if tg else r.uniform(0.25, 0.65), kat="siki" if tp and not tg else "tas", kir=lambda Q, y=y, b=b: 0.35+0.55*ss(b*0.4, -0.02, Q[:, 1]-y), bol=5 if b > 0.16 else 3, gur=0.10 if tp else 0.04, yuz=11, kup=1.0 if tg else 0.0)
    for i, (a, b, en) in enumerate((((-0.9, 0.35, -0.6), (0.35, 1.55, -2.3), 0.2), ((0.95, 0.10, -0.1), (0.35, 1.35, -1.7), 0.17), ((-0.35, 0.30, -0.3), (-0.95, 1.75, -2.0), 0.22), ((0.1, 0.9, -1.2), (1.05, 1.95, -2.4), 0.19))): kalas(A, a, b, en, 0.035 if i % 2 else 0.10, 1690+i, ton=0.32, kir=0.45, pah=0.012, dalga=0.012)
    tomruk(A, (-1.05, 0.02, -0.35), (0.75, 1.15, -1.25), 0.095, 0.085, 1699, kabuk=0.5, ton=0.3, kir=0.35, k=11)
    return kapanma(A.dizi(), [K_.dilim(**K_.DIL["dilim_a"]).dizi()], 0.6, orn)


@parca("zift")
def _zf(ad, orn):
    """yere dökülmüş zift: kenarı dilimli ince birikinti, yarıçap 0,9"""
    A = Ag(); g = Gur(1701); n, m = 7, 31; th = np.linspace(0, 2*np.pi, m); q = np.linspace(0, 1, n)[:, None]; k = 0.9*(1+0.30*g(np.stack([np.cos(th)*1.4, np.sin(th)*1.4, th*0], -1), 1.0, 2)); P = np.stack([q*k*np.cos(th), 0*q+0.016*(1-q**6)+0*th+0.002, q*k*np.sin(th)*0.75], -1); P[:, -1] = P[:, 0]; levha(A, P, None, 2.0, 1, 0.0, 1.0, ters=True, uv=P[..., [0, 2]]); D = A.dizi(); D["r"][:, 0] = 0.25; return D


@parca("kazma_ucu")
def _ku(ad, orn): A = Ag(); supur(A, [(0, 0, -0.30), (0, 0.004, -0.05), (0, 0.002, 0.15), (0, -0.004, 0.28)], np.array([np.array([(1, -1), (1, 1), (-1, 1), (-1, -1)])*s for s in (0.021, 0.020, 0.013, 0.002)]), "demir", 0.55, uc="ayni"); return son(A, orn=orn, mes=0.1)


@parca("cali")
def _cali(ad, orn):
    """çalı demeti: iki yerinden bağlı kuru dallar; kök ortası, boy x yönünde 1,2 m"""
    A = Ag(); r = R(1801)
    for i in range(34):
        a, q = r.uniform(0, 6.28), 0.185*np.sqrt(r.random()); x0, x1 = -0.6+r.normal(0, 0.07), 0.6+r.normal(0, 0.08); c = np.array([0, q*np.cos(a), q*np.sin(a)]); yol = np.array([(x0, *(c[1:]*1.35+r.normal(0, 0.02, 2))), (-0.25, *c[1:]*0.92), (0.05, *(c[1:]+r.normal(0, 0.008, 2))), (0.28, *c[1:]*0.92), (x1, *(c[1:]*1.5+r.normal(0, 0.03, 2)))]); cubuk(A, yol, r.uniform(0.006, 0.013)*np.array([1.2, 1, 0.9, 0.8, 0.3]), "kabuk", 5, ton=r.uniform(0.25, 0.6), kapak=False)
        if i % 2 == 0: p = yol[4]*0.6+yol[3]*0.4; d = birim(np.array([0.5, *r.normal(0, 0.8, 2)])); cubuk(A, [p, p+d*0.10, p+d*0.19+r.normal(0, 0.02, 3)], [0.005, 0.004, 0.0012], "kabuk", 4, ton=0.45, kapak=False)
    for x in (-0.26, 0.28): t = np.linspace(0, 4*np.pi, 26); ip(A, np.stack([x+0.012*np.sin(t*0.5), 0.186*np.cos(t), 0.186*np.sin(t)], -1), 0.008, 1, adim=0.045)
    return son(A, orn=orn, mes=0.25)


@parca("mesale")
def _mes(ad, orn):
    """zift emdirilmiş bez sarılı meşale; kök sapın ortası, alev dibi y 0,37"""
    A = Ag(); tomruk(A, (0, -0.32, 0), (0.004, 0.30, 0), 0.019, 0.016, 1851, kabuk=0.4, ton=0.35, k=8, n=7, egri=0.006, budak=2); torna(A, [(0.018, 0.17), (0.040, 0.185), (0.049, 0.23), (0.045, 0.27), (0.050, 0.31), (0.036, 0.355), (0.0005, 0.37)], "bez", 1852, k=12, ton=0.12, kir=0.3, boz=0.12); t = np.linspace(0, 5*np.pi, 24); ip(A, np.stack([0.049*np.cos(t), 0.19+t/t[-1]*0.13, 0.049*np.sin(t)], -1), 0.004, 1, adim=0.03, ton=0.2); return son(A, orn=orn, mes=0.1)


@parca("ates_kabi")
def _ak(ad, orn):
    """Rum ateşi kabı: ağzı bezle tıkalı toprak küp, ortası kök"""
    A = Ag(); torna(A, [(0.0005, -0.13), (0.045, -0.13), (0.085, -0.09), (0.125, -0.01), (0.118, 0.06), (0.070, 0.105), (0.040, 0.118), (0.040, 0.140), (0.050, 0.150), (0.0005, 0.150)], "kil", 1861, k=18, ton=0.40, boz=0.03); torna(A, [(0.036, 0.145), (0.040, 0.165), (0.022, 0.19), (0.0005, 0.195)], "bez", 1862, k=9, ton=0.3, boz=0.2); return son(A, orn=orn, mes=0.15)


# ------------------------------------------------------------------ barut
def fici(A, t, tohum, H=0.56, R0=0.175, M=None, acik=False, ton=0.42):
    """on altı tahtalı küçük fıçı, dört çift söğüt çember; kapak ağzın içinde"""
    r = R(tohum); B = Ag(); n = 13; v = np.linspace(0, 1, 7); rad = R0*(1+0.19*np.sin(np.pi*v)); da = 2*np.pi/n
    for i in range(n):
        a = i*da+r.normal(0, 0.01); e = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-e[2], 0, e[0]]); cik = r.normal(0, 0.0018); P = []
        for j, vv in enumerate(v): w = rad[j]*np.tan(da/2)*0.985; rr = rad[j]+cik; P.append([e*(rr-0.020)+s*w*0.9, e*(rr-0.001)+s*w, e*(rr+0.0015)+s*w*0.4, e*(rr+0.0015)-s*w*0.4, e*(rr-0.001)-s*w, e*(rr-0.020)-s*w*0.9])
        P = np.array(P)+np.array([0, 1, 0])*(v*H)[:, None, None]; U = np.stack(np.meshgrid(v*H/BOY["kalas"][0]+r.random(), np.linspace(0, 0.10, 6)/BOY["kalas"][1]+r.random(), indexing='ij'), -1); F = izgara(7, 6); Pf = P.reshape(-1, 3); fn = np.cross(Pf[F[:, 1]]-Pf[F[:, 0]], Pf[F[:, 2]]-Pf[F[:, 0]]).sum(0); B.ekle(Pf, F if fn@e > 0 else F[:, ::-1], U, "kalas", np.clip(ton+r.uniform(-0.07, 0.07), 0, 1), 0.05, 0.12+0.18*r.random(), ad="fici")
        for j, sg in ((0, -1), (-1, 1)): q = P[j]; F2 = np.array([(0, 1, 5), (1, 4, 5), (1, 2, 4), (2, 3, 4)]); fn = np.cross(q[F2[1][1]]-q[F2[1][0]], q[F2[1][2]]-q[F2[1][0]]); B.ekle(q, F2 if fn[1]*sg > 0 else F2[:, ::-1], np.full((6, 2), 0.375)+0.05*np.arange(6)[:, None]/6, "atlas", 0.6, ad="fici")
    for q, vv in enumerate((0.045, 0.105, 0.29, 0.71, 0.895, 0.955)):          # yarma söğüt çember: yassı, kenarı ezik
        w = (0.023+0.004*r.random())*H/0.56*0.5; r1, r2 = np.interp(vv-w/H, v, rad), np.interp(vv+w/H, v, rad); torna(B, [(r1-0.002, vv*H-w), (r1+0.0075, vv*H-w+0.002), (max(r1, r2)+0.0100, vv*H), (r2+0.0075, vv*H+w-0.002), (r2-0.002, vv*H+w)], "demir" if q in (0, 2, 3, 5) else "kalas", tohum+q, k=26, ton=0.62 if q in (0, 2, 3, 5) else 0.16+r.uniform(-0.05, 0.08), kir=0.12, boz=0.004)
    y = H-0.030
    if acik: C = Ag(); torna(C, [(R0*0.96, y-0.02), (R0*0.7, y-0.012), (R0*0.35, y+0.018), (0.0005, y+0.030)], "kil", tohum, k=18, ton=0.5, boz=0.05); B.ag(hucre(C, "barut"))
    else:
        for i in range(4): w = R0*2/4; x = -R0+w*(i+0.5); L = np.sqrt(max((R0*0.985)**2-(abs(x)-w*0.45 if abs(x) > w*0.5 else 0)**2, 0.001)); tahta(B, (x, y, -L), (x, y, L), w*0.97, 0.012, tohum+i, ton+0.06, kir=0.1, nem=0, n=3)
    A.ag(B, np.eye(3) if M is None else M, t); return A


def cuval(A, t, tohum, L=0.44, W=0.30, H=0.20, M=None, ton=0.42):
    """dolu bez çuval: ağzı büzülüp bağlanmış, tabana yayılmış"""
    g = Gur(tohum); n, m = 13, 18; u = np.linspace(0, 1, n); th = np.linspace(0, 2*np.pi, m); pr = np.sin(np.pi*np.clip(u*0.92+0.02, 0, 1))**0.38; pr[-3:] = [0.42, 0.15, 0.30]; X = (u-0.45)*L; k = 1+0.10*g(np.stack([np.cos(th)[None]*1.4+0*u[:, None], np.sin(th)[None]*1.4+0*u[:, None], u[:, None]*3+0*th[None]], -1), 1.0, 2)+0.05*np.sin(th*7+u[:, None]*3)*ss(0.65, 0.9, u)[:, None]; P = np.stack([np.broadcast_to(X[:, None], (n, m)), H*0.5+pr[:, None]*k*H*0.5*np.sin(th)[None], pr[:, None]*k*W*0.5*np.cos(th)[None]], -1); P[..., 1] = np.maximum(P[..., 1], 0.004); P[:, -1] = P[:, 0]; B = Ag(); F = izgara(n, m); Pf = P.reshape(-1, 3); fn = np.cross(Pf[F[:, 1]]-Pf[F[:, 0]], Pf[F[:, 2]]-Pf[F[:, 0]]); ters = (fn*(Pf[F].mean(1)-np.array([0, H/2, 0]))).sum() < 0; B.ekle(P, F[:, ::-1] if ters else F, np.stack(np.meshgrid(u*L/0.5, th*W*0.5/0.5, indexing='ij'), -1), "bez", ton, 0.05, 0.25*ss(0.05, 0.0, P[..., 1]).ravel()+0.08, ad="cuval"); a = np.linspace(0, 4*np.pi, 18); ip(B, np.stack([X[-2]+0*a, H*0.5+0.021*np.sin(a)*W/H*0.6, 0.026*np.cos(a)], -1), 0.005, 1, adim=0.03); A.ag(B, np.eye(3) if M is None else M, t); return A


@parca("barut")
def _ba(ad, orn):
    """Osmanlı lağımının barutu: sağ duvar dibinde altı fıçı (biri açık), çuvallar, yerde fitil. Kök lağımın ortası (21: z −19,4)"""
    A = Ag(); r = R(1901)
    for z in (-0.36, -2.22): tomruk(A, (0.50, 0.035, z), (0.98, 0.035, z), 0.040, 0.038, 1902+int(z*10), kabuk=0.8, ton=0.3, k=8, n=4, kir=0.5)
    for i, x in enumerate((0.60, 0.86)): tahta(A, (x, 0.085, -0.20), (x+0.01, 0.085, -2.36), 0.20, 0.03, 1905+i, 0.35, n=6)
    for i, (x, y, z) in enumerate(((0.735, 0.10, -0.50), (0.75, 0.10, -0.96), (0.735, 0.10, -1.43), (0.745, 0.10, -1.90), (0.76, 0.662, -0.75), (0.75, 0.662, -1.66))): fici(A, (x, y, z), 1910+i, M=don((0, 1, 0), r.uniform(0, 90)), ton=0.42+r.uniform(-0.08, 0.1), acik=False)
    fici(A, (-0.70, 0.0, -2.05), 1920, acik=True); cuval(A, (-0.74, 0.0, -1.42), 1921, M=don((0, 1, 0), 78)); cuval(A, (-0.78, 0.0, -1.02), 1922, M=don((0, 1, 0), 100)); cuval(A, (-0.76, 0.175, -1.22), 1923, M=don((0, 1, 0), 84)@don((1, 0, 0), 4))
    C = Ag(); g = Gur(1930); levha(C, np.stack([*(lambda X, Z: (X, 0.004+0.03*np.exp(-((X+0.42)/0.10)**2-((Z+1.86)/0.13)**2), Z))(*np.meshgrid(np.linspace(-0.60, -0.24, 9), np.linspace(-2.08, -1.62, 9), indexing='ij'))], -1), None, 2.0, 1, 0.5, uv=np.stack(np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 9), indexing='ij'), -1), ters=True); A.ag(hucre(C, "barut"))
    t = np.linspace(0, 1, 26); ip(A, np.stack([0.52-0.32*t+0.05*np.sin(t*9), 0.018+0*t, -0.45+2.6*t], -1), 0.007, 1, ton=0.3, adim=0.05); return kapanma(A.dizi(), [kay_(K_.dilim(**K_.DIL["dilim_a"]).dizi(), (0, 0, 0.0))], 0.35, orn)


# ------------------------------------------------------------------ sorgu odası (21). Kök CAP; iç yüzler ±3,24, tavan 2,6
def sorgu():
    r = R(2001); A = Ag(); g = Gur(2001); X, Z, H = 3.23, 3.23, 2.72
    zemin(A, -3.35, 3.35, -3.35, 3.35, 0.17, 2002, su=[(-2.35, 0.75, 0.42, 0.30), (0.55, -2.35, 0.36, 0.24)], yuk=lambda a, b, h: h+0.09*np.exp(-(np.abs(a)-3.28)**2/0.015)+0.08*np.exp(-(np.abs(b)-3.28)**2/0.015))
    sira = [("t", 0.42), ("t", 0.34), ("t", 0.30)]+[("g", 0.075)]*4+[("t", 0.32), ("t", 0.28)]+[("g", 0.075)]*4+[("t", 0.31), ("t", 0.3)]
    kx = X-1.8; bos = lambda u, v: (abs(u-kx) < 0.64 and v < 1.62) or (np.hypot((u-kx), (v-1.62)) < 0.66 and v >= 1.62)
    orgu(A, duz((-X, 0, -Z), (1, 0), (0, 1)), 2*X, H, sira, 2005, bos=bos); orgu(A, duz((X, 0, Z), (0, -1), (-1, 0)), 2*Z, H, sira, 2006)
    kemer(A, (-1.8, 1.62), 0.62, 0.84, -Z-0.22, -Z+0.030, 0, np.pi, 21, 2007, tas_uc=0)
    for s in (-1, 1): orgu(A, duz((-1.8+s*0.62, 0, -Z if s < 0 else -Z-0.22), (0, -1) if s < 0 else (0, 1), (-s, 0)), 0.22, 1.62, [("t", 0.32), ("t", 0.36), ("t", 0.30), ("t", 0.34), ("t", 0.34)], 2008+s)
    # kapı: dik kalaslar, iki demir kuşak, halka, çiviler; üstü kemere göre kesik
    x = -2.40
    while x < -1.22: en = min(r.uniform(0.16, 0.23), -1.19-x); xm = x+en/2; yt = 1.62+np.sqrt(max(0.60**2-(xm+1.8)**2, 0.0)); tahta(A, (xm, 0.02, -Z-0.10+r.normal(0, 0.003)), (xm, yt, -Z-0.10), en-0.006, 0.045, 2020+int(x*50), 0.26+r.uniform(-0.06, 0.08), kir=lambda Q: 0.55*ss(0.4, 0, Q[:, 1])+0.08, nem=0.15, ust=(0, 0, 1), n=8); x += en
    for y in (0.42, 1.36): supur(A, [(-2.42, y, -Z-0.072), (-1.8, y+0.004, -Z-0.070), (-1.24, y, -Z-0.072)], kesit8(0.012, 0.052, 0.003), "demir", 0.42, uc="ayni"); [civi(A, (-2.34+i*0.18, y, -Z-0.064), (0, 0, 1), r, 0.013) for i in range(6)]
    a = np.linspace(0, 2*np.pi, 13); cubuk(A, np.stack([-1.36+0.045*np.cos(a), 1.00+0.045*np.sin(a), 0*a-Z-0.055], -1), 0.006, "demir", 6, ton=0.5, kapak=False); torna(A, [(0.030, 0), (0.028, 0.006), (0.0005, 0.010)], "demir", 5, k=10, ton=0.45, M=_yon((0, 0, 1)), t=(-1.36, 1.045, -Z-0.076))
    # sol ve ön duvar toprak: dikmeler ve aralıklı kaplama
    toprak_duvar(A, (-X, Z), (-X, -Z), 0, H, 0.17, 2031, kose=0.05); toprak_duvar(A, (X, Z), (-X, Z), 0, H, 0.20, 2032, kose=0.05)
    for z in (-0.95, 0.55, 2.10):
        tomruk(A, (-X+0.10, -0.02, z), (-X+0.12, 2.42, z+0.02), 0.092, 0.084, 2040+int(z*10), kabuk=0.6, ton=0.26, k=11, n=12, kir=lambda Q: 0.7*ss(0.45, 0, Q[:, 1])+0.12)
    for z0, z1 in ((-1.72, -0.95), (-0.95, 0.55), (0.55, 2.10), (2.10, 3.30)):      # kaplama: dikmeden dikmeye, üst üste istif; altta ve bir iki arada toprak açık
        y = 0.52+r.uniform(-0.06, 0.12)
        while y < 2.36:
            en = r.uniform(0.16, 0.26)
            if r.random() < 0.88: kalas(A, (-X+0.045, y+en/2+r.normal(0, 0.008), z0-0.07), (-X+0.050, y+en/2+r.normal(0, 0.012), z1+0.07), en, 0.03, 2050+int(y*40+z1*100), ton=0.24+r.uniform(-0.09, 0.10), kir=0.38, nem=0.3, pah=0.006, dalga=0.009, ust=(1, 0, 0), sade=True, n=7, burk=r.normal(0, 2))
            y += en+r.uniform(0.006, 0.035)
    # basık tuğla kaburga ve payandaları
    zk, Rk, tepe = -2.02, 7.05, 2.40; am = math.asin(2.86/Rk); kemer(A, (0, tepe-Rk), Rk, Rk+0.24, zk-0.20, zk+0.20, np.pi/2-am, np.pi/2+am, 64, 2060, tas_uc=3); U, V = np.meshgrid(np.linspace(-X, X, 21), np.linspace(0, 1, 3), indexing='ij'); yk = tepe-Rk+np.sqrt((Rk+0.22)**2-U*U)
    for sg in (1, -1): P = np.stack([U, np.minimum(yk, 2.78)*(1-V)+2.85*V, U*0+zk+sg*(0.19-0.02*V)], -1); levha(A, P, None, KN["tas"], 1, 0.7, 0.15, 0.5, uv=np.stack([U, V*0.3], -1), bu=1.2, ters=sg < 0)
    for s in (-1, 1):
        sr = [("t", 0.38), ("t", 0.32)]+[("g", 0.075)]*2+[("t", 0.34), ("t", 0.28), ("t", 0.3)]; h0 = tepe-Rk+math.sqrt(Rk**2-2.86**2)-0.07
        orgu(A, duz((s*X, 0, zk+0.24), (-s, 0), (0, 1)), 0.40, h0, sr, 2070+s); orgu(A, duz((s*(X-0.40), 0, zk+0.24 if s > 0 else zk-0.24), (0, -1) if s > 0 else (0, 1), (-s, 0)), 0.48, h0, sr, 2073+s); orgu(A, duz((s*X, 0, zk-0.24), (-s, 0), (0, -1)), 0.40, h0, sr, 2076+s)
        kalas(A, (s*(X-0.175), 0, zk), (s*(X-0.175), h0, zk), 0.44, 0.415, 2069+s, ton=0.10, kir=0.45, kat="tas", pah=0.02, dalga=0.0, n=4, ust=(1, 0, 0))
        kalas(A, (s*(X+0.02), h0+0.035, zk), (s*(X-0.47), h0+0.035, zk), 0.56, 0.075, 2079+s, ton=0.5, kat="tas", pah=0.014, dalga=0.006, n=5, uc_ton=0.4)
    arka(A, X+0.07, Z+0.40, 3.0, kenar="arka"); arka(A, X+0.07, Z+0.12, 3.0, kenar="on sag sol")
    # tavan: kirişler ve tahtalar önde, kaburganın ardı çıplak toprak
    tavan(A, -3.35, 3.35, -3.35, 3.35, 2.74, 0.24, 2080)
    for i, z in enumerate((-1.25, 0.40, 2.00)): tomruk(A, (-3.28, 2.500, z), (3.28, 2.505, z+0.03), 0.098, 0.09, 2090+i, kabuk=0.3, ton=0.24, k=11, n=18, egri=0.03, budak=3)
    x = -3.1
    while x < 3.0:
        en = r.uniform(0.19, 0.30); acik = x+en > -2.62 and x < -1.88; tn_ = 0.20+r.uniform(-0.08, 0.1)          # sol önde havalandırma kapağı: tahtalar orada kesik
        for za, zb in (((-1.72+r.uniform(-0.1, 0.1), 0.72), (1.46, 3.2)) if acik else ((-1.72+r.uniform(-0.1, 0.1), 3.2),)): tahta(A, (x+en/2, 2.612, za), (x+en/2+(0 if acik else r.normal(0, 0.04)), 2.612, zb), en, 0.03, 2100+int(x*30)+int(zb*7), tn_, n=4)
        x += en+r.uniform(0.02, 0.13)
    for a_, b_ in (((-2.72, 0.70), (-1.80, 0.70)), ((-2.72, 1.48), (-1.80, 1.48)), ((-2.70, 0.62), (-2.70, 1.56)), ((-1.82, 0.62), (-1.82, 1.56))): kalas(A, (a_[0], 2.568, a_[1]), (b_[0], 2.572, b_[1]), 0.095, 0.075, 2160+int(a_[1]*9), ton=0.22, kir=0.25, pah=0.010, dalga=0.008, n=5, sade=True)
    for i in range(5): xx = -2.56+i*0.150+r.normal(0, 0.006); cubuk(A, [(xx, 2.602, 0.70), (xx+r.normal(0, 0.006), 2.597, 1.09), (xx, 2.602, 1.48)], 0.0095, "demir", 6, ton=0.35, kapak=False)
    for z in (0.95, 1.23): cubuk(A, [(-2.70, 2.586, z), (-2.26, 2.584, z+0.004), (-1.82, 2.586, z)], 0.0085, "demir", 6, ton=0.35, kapak=False)
    for z in (0.40, 2.00): tomruk(A, (X-0.12, -0.02, z), (X-0.13, 2.42, z+0.01), 0.090, 0.082, 2130+int(z), kabuk=0.5, ton=0.26, k=11, n=11, kir=lambda Q: 0.7*ss(0.45, 0, Q[:, 1])+0.12)
    tas_sac(A, r, lambda: (r.choice([-1, 1])*r.uniform(2.5, 3.1), r.uniform(-3, 3), 0.02), 30, 0.03, 0.16, 2140, tugla=0.35); tas_sac(A, r, lambda: (r.uniform(-2.6, 2.6), r.uniform(-2.8, 2.6), 0.004), 24, 0.015, 0.055, 2141, tugla=0.3)
    return A
@parca("sorgu")
def _so(ad, orn): return kapanma(sorgu().dizi(), [K_.PARCA[k](k, 1) for k in ("sorgu_masa", "sorgu_sol", "sorgu_sag", "sorgu_direk", "mangal")], 0.6, orn)


@parca("sorgu_direk")
def _sd(ad, orn):
    """Kasım'ın bağlandığı direk ve tabure (kök CAP): direk (−0,6; −1,25), tabure ortası (−0,6; −0,95), üstü 0,45"""
    A = Ag(); tomruk(A, (-0.6, -0.03, -1.25), (-0.595, 2.44, -1.25), 0.112, 0.100, 2201, kabuk=0.55, ton=0.30, k=14, n=20, egri=0.02, budak=4, kir=lambda Q: 0.7*ss(0.4, 0, Q[:, 1])+0.05, yontma=0.8)
    for s in (-1, 1): tomruk(A, (-0.6+s*0.05, 1.86, -1.25), (-0.6+s*0.50, 2.44, -1.25), 0.044, 0.040, 2203+s, kabuk=0.2, ton=0.32, k=9, budak=1, egri=0.005, yontma=1.0)
    tabure(A, (-0.6, 0, -0.95), 0.45, 2205); t = np.linspace(0, 6*np.pi, 44); ip(A, np.stack([-0.6+(0.122+0.004*np.sin(t*3))*np.cos(t), 1.30+t/t[-1]*0.075, -1.25+(0.122+0.004*np.cos(t*2))*np.sin(t)], -1), 0.0125, 1, adim=0.045); ip(A, [(-0.72, 1.31, -1.22), (-0.735, 1.10, -1.20), (-0.725, 0.90, -1.21), (-0.74, 0.74, -1.18)], 0.0115, 1); return son(A, orn=orn, mes=0.35)


@parca("bag_ip")
def _bi(ad, orn):
    """gövdeyi direğe bağlayan dört sarım halat ve düğüm; kök gövde ile direğin ortası (x 0,29; z 0,30 yarıçap)"""
    A = Ag(); t = np.linspace(0, 8*np.pi, 90); g = Gur(2301); e = g(np.stack([t, t*0, t*0], -1), 0.7, 2); ip(A, np.stack([(0.285+0.010*e)*np.cos(t), -0.05+t/t[-1]*0.10+0.012*np.sin(t+1)+0.006*e, (0.30+0.010*e)*np.sin(t)], -1), 0.0125, 1, adim=0.05)
    u = np.linspace(0, 2*np.pi, 15); ip(A, np.stack([0.10+0.030*np.sin(u), 0.0+0.045*np.cos(u), 0.292+0.018*np.sin(2*u)], -1), 0.012, 1, adim=0.035); ip(A, [(0.10, -0.03, 0.30), (0.12, -0.10, 0.315), (0.105, -0.17, 0.312)], 0.011, 1, adim=0.04); ip(A, [(0.09, -0.02, 0.305), (0.065, -0.08, 0.32), (0.07, -0.13, 0.316)], 0.011, 1, adim=0.04); return son(A, orn=orn, mes=0.1)


@parca("sorgu_masa")
def _sm(ad, orn):
    """Grant'in masası (kök CAP; tabla üstü 0,82): surun krokisi, mektup, hokka ve tüy, su kâsesi, testi, kitap yerine deri kılıf"""
    A = Ag(); c = np.array([1.6, 0, 0.4]); masa_kaba(A, c, 1.62, 0.92, 0.82, 2401, ton=0.30); y = 0.822; kagit(A, (1.47, y, 0.43), 0.74, 0.56, HARITA, 2402, 4, kivrim=0.014); kagit(A, (2.13, y+0.001, 0.62), 0.21, 0.29, YAZI, 2403, -22); kagit(A, (2.20, y+0.004, 0.55), 0.20, 0.28, YAZI, 2404, 14)
    for i, (x, z) in enumerate(((1.14, 0.20), (1.79, 0.68))): tas(A, (0.075, 0.042, 0.058), 2405+i, (x, y+0.024, z), don((0, 1, 0), 40*i), ton=0.5, bol=5)
    torna(A, [(0.0005, 0), (0.026, 0), (0.030, 0.006), (0.030, 0.030), (0.020, 0.040), (0.015, 0.042), (0.013, 0.034), (0.0005, 0.032)], "kil", 2410, k=14, ton=0.22, t=(1.98, y, 0.36)); q = np.array([(0, 0.030, 0), (0.030, 0.10, -0.012), (0.075, 0.18, -0.03), (0.135, 0.245, -0.052)]); cubuk(A, q+np.array([1.98, y, 0.36]), [0.0016, 0.0018, 0.0014, 0.0008], "bez", 5, ton=0.85); n = 7; u = np.linspace(0.32, 1, n); yl = np.stack([np.interp(u, np.linspace(0, 1, 4), q[:, i]) for i in range(3)], -1)+np.array([1.98, y, 0.36]); w = 0.016*np.sin(np.pi*np.clip(u*0.95-0.25, 0.02, 1)); s = np.array([0.35, -0.10, 0.93]); s /= np.linalg.norm(s)
    for sg in (1, -1): P = np.stack([yl-s*w[:, None], yl+np.array([0, 0.0006*sg, 0]), yl+s*w[:, None]*0.7], 1).reshape(-1, 3); A.ekle(P, izgara(n, 3, sg > 0), P[:, [0, 2]]/0.5, "bez", 0.85, 0, 0)
    su_kase(A, (1.12, y, 0.62), 0.105, 2420, ton=0.45); testi(A, (2.27, y, 0.16), 2421, 0.95, 0.42); canak(A, (2.10, y, 0.10), 0.045, 2422, "kalas", 0.35)
    B = Ag(); [cubuk(B, [(0, 0.012, 0), (sg*0.050, 0.008, 0.095), (sg*0.064, 0.004, 0.145)], [0.005, 0.0042, 0.0012], "demir", 5, ton=0.6) for sg in (-1, 1)]; torna(B, [(0.0005, 0.004), (0.011, 0.006), (0.011, 0.020), (0.0005, 0.022)], "demir", 1, k=8, ton=0.65); A.ag(B, don((0, 1, 0), 200), (1.55, y+0.010, 0.62)); return son(A, orn=orn, mes=0.30)


@parca("mangal")
def _mn(ad, orn):
    """üç ayaklı demir mangal: içinde köz, ağzında üç demir. Kök yerde; köz yüzü y 0,47"""
    A = Ag(); torna(A, [(0.0005, 0.33), (0.10, 0.335), (0.185, 0.375), (0.225, 0.45), (0.238, 0.500), (0.248, 0.505), (0.246, 0.515), (0.228, 0.512), (0.212, 0.455), (0.0005, 0.44)], "demir", 2501, k=22, ton=0.36, boz=0.03, kir=0.15)
    for i in range(3): a = i*2.094+0.5; e = np.array([np.cos(a), 0, np.sin(a)]); supur(A, [tuple(e*0.27+np.array([0, 0.0, 0])), tuple(e*0.215+np.array([0, 0.18, 0])), tuple(e*0.200+np.array([0, 0.385, 0])), tuple(e*0.236+np.array([0, 0.49, 0]))], kesit8(0.022, 0.014, 0.004), "demir", 0.36, uc="ayni", kir=0.2)
    a = np.linspace(0, 2*np.pi, 19); cubuk(A, np.stack([0.222*np.cos(a), 0*a+0.165, 0.222*np.sin(a)], -1), 0.0065, "demir", 5, ton=0.36, kapak=False)
    for i, (a, l, d) in enumerate(((2.5, 0.62, 0.30), (2.9, 0.55, 0.42), (0.4, 0.58, 0.34))): e = np.array([np.cos(a), 0, np.sin(a)]); p0, p1 = -e*0.05+np.array([0, 0.468, 0]), e*l*0.86+np.array([0, 0.50+d*0.55, 0]); cubuk(A, [p0, e*0.24+np.array([0, 0.468+0.29*(p1[1]-0.468)/(l*0.86+0.05), 0]), p1], [0.0075, 0.0075, 0.0070], "demir", 6, ton=0.45); q = birim(p1-p0); tomruk(A, tuple(p1-q*0.02), tuple(p1+q*0.13), 0.016, 0.014, 2510+i, kabuk=0, ton=0.3, k=8, n=4, budak=0, egri=0.002)
    return son(A, orn=orn, mes=0.25)


@parca("koz")
def _kz(ad, orn):
    """mangalın közü: ayrı malzemeyle ışır (kök mangalınki)"""
    A = Ag(); r = R(2551)
    for i in range(46): a, q = r.uniform(0, 6.28), 0.195*np.sqrt(r.random()); b = r.uniform(0.028, 0.060); tas(A, (b*1.4, b*0.8, b), 2552+i, (q*np.cos(a), 0.455+0.030*(1-q/0.2)+b*0.2, q*np.sin(a)), don(r.normal(size=3), 90), bol=2, ton=r.uniform(0.3, 0.7), kat="siki", gur=0.10)
    return son(A, orn=orn, mes=0.06)


@parca("sorgu_sol")
def _ss(ad, orn):
    """sol duvar dibi (kök CAP): Grant'in dinleme kâseleri, kürek, kazma, toprak sepetleri, halat kangalı, su fıçısı"""
    A = Ag(); r = R(2601)
    for i, (x, z, r0) in enumerate(((-2.72, 1.42, 0.17), (-2.42, 1.86, 0.15), (-2.78, 2.28, 0.18))): su_kase(A, (x, 0.012, z), r0, 2602+i, ton=r.uniform(0.35, 0.55))
    sepet(A, (-2.78, 0.0, 0.18), 2610, 0.23, 0.30); sepet(A, (-2.92, 0.0, -0.36), 2611, 0.19, 0.26); kazma(A, (-3.02, 0, -1.28), don((0, 0, 1), 8)@don((0, 1, 0), 95)); kurek(A, (-2.98, 0, -1.55), don((0, 0, 1), 9)@don((0, 1, 0), 90)); return kapanma(A.dizi(), [], 0.30, orn)


@parca("sorgu_sag")
def _sg(ad, orn):
    """sağ duvar dibi (kök CAP): barut denemesi fıçıları, çuval, halat kangalı, sırık"""
    A = Ag(); fici(A, (2.86, 0, -1.02), 2701, H=0.72, R0=0.23, ton=0.32); fici(A, (2.42, 0, -1.34), 2702, H=0.56, R0=0.18, ton=0.42); cuval(A, (2.80, 0, 1.30), 2703, 0.52, 0.34, 0.24, don((0, 1, 0), 84)); cuval(A, (2.84, 0, 1.72), 2704, 0.50, 0.34, 0.22, don((0, 1, 0), 98)); kan = np.linspace(0, 7*np.pi, 70); ip(A, np.stack([2.86+(0.17+0.014*np.sin(kan*0.8))*np.cos(kan), 0.735+kan/kan[-1]*0.080, -1.02+(0.17+0.014*np.sin(kan*0.8))*np.sin(kan)], -1), 0.014, 1, adim=0.06); return kapanma(A.dizi(), [], 0.30, orn)


@parca("raf")
def _rf(ad, orn):
    """duvara çakılı iki kollu raf: kandil bunun üstünde durur. Kök rafın arka orta noktası, +z'ye çıkar; üstü y 0"""
    A = Ag(); tahta(A, (-0.17, -0.016, 0.075), (0.17, -0.016, 0.077), 0.15, 0.028, 2801, 0.32, kir=0.15, nem=0.1)
    for s in (-1, 1): tahta(A, (s*0.11, -0.19, 0.012), (s*0.11, -0.036, 0.125), 0.030, 0.026, 2803+s, 0.30, kir=0.15, nem=0.1, n=3)
    return son(A, orn=orn, mes=0.12)
