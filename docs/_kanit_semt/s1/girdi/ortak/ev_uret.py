# ev_uret.py — IST3D ev üreteci. Girdi: plan sözlüğü (ev_plan_292.json) + hâl; çıktı k0, k1, k2 ve gölge gövdesi `_g`.
# Eksen: x cephe boyunca, y yukarı, +z sokak; taban ortası (0,0,0); cephe düzlemi z = D/2. Yan düzlemden (x = ±L/2) dışarı hiçbir şey taşmaz.
# Kullanım: python ev_uret.py "55|sira" [...]            (deneme sokağının on evi: python ev_uret.py sokak)
from ogeler import *
import isik, hashlib, time, uzak, egri, insan
EGIM_YUK, SACAK = 1.6, .46                                                            # çarpışma sırtı 1,6; saçak payı
class Ev: pass
def plan_md5(p): return hashlib.md5(json.dumps(p, sort_keys=True, ensure_ascii=False).encode()).hexdigest()
def hazirla(kayit):
    """plan + çarpışmadan türeyen yerler (tente, tezgâh, sundurma, sandık çarpışma dökümünden okunur)"""
    p = kayit["plan"]; e = Ev(); e.p = p; e.L, e.D, e.H, e.gf, e.over = p["L"], p["D"], p["H"], min(p["gf"], p["H"]), p["over"]; e.b = int(p["bicim"]); e.rng = np.random.default_rng([int(p["tohum"]), 31]); e.tip = p["tip"]
    e.pust = palet(p["ust"], {1: "badana", 4: "kerpic"}.get(e.b, "siva")); e.pah = palet(p["ahsap"], "ahsap"); e.pkir = palet(p["kiremit"], "kiremit"); e.pkep = palet(p["kepenk"], "kepenk"); e.pdam = palet(p["dam"], "dam"); e.palt = palet(p["ust"], "badana" if e.b == 1 else "siva")
    e.ston = (.20, .84, .46, .66)[int(p["tohum"]) % 4]                                    # bitişik evler aynı bej olmasın: badanası taze, solmuş, isli
    if p["ust_desen"] == "plaster" and e.b != 4: e.pust, e.ston = insan.boya(kayit["anahtar"], p["tohum"]); e.palt = e.pust      # bitişik evlerin sıvası gerçekten ayrı
    e.tente = e.tezgah = e.sundurma = e.sandik = None; e.kay = []; e.ad = kayit["anahtar"]; e.kom = komsu(e.ad) if e.ad in SOKAK and not os.environ.get("YALIN") else {1: None, -1: None}; e.yan_iz = []
    for k in kayit.get("carpisma", []):
        b = k.get("boyut"); m = k["merkez"]
        if not b: continue
        if abs(b[1]-.12) < .01 and p["tip"] == "dukkan": e.tente = (b, m)
        elif abs(b[1]-1) < .01 and abs(b[2]-.7) < .01 and p["tip"] == "dukkan" and e.tente and not e.tezgah: e.tezgah = (b, m)
        elif abs(b[1]-.16) < .01 and abs(b[0]-2.6) < .01: e.sundurma = (b, m)
        elif b == [1.0, 1.0, .7]: e.sandik = (b, m)
    e.isaret = (("halka", "cetele"), ("gemi", "halka"), ("hac", "halka"))[int(round(e.L*100+e.D*10)) % 3]      # sıvalı alt kat cephesindeki iz
    L, D = e.L, e.D; e.za, e.zu, e.zb = D/2, D/2+e.over, -D/2; e.x0, e.x1 = -L/2, L/2; e.tek = e.H < 4.; e.zs = e.over/2; e.yari = (D+e.over)/2; e.eg = EGIM_YUK/e.yari
    r = e.rng; e.alt_ac, e.ust_ac = [], []; kx = 1. if L >= 5 else .8                  # açıklıklar: HŞ §2.2
    if p["tip"] == "dukkan": e.alt_ac += [Acik("kapi", 1.1, .10, 1.0, 1.75, sv=.20, halka=.19, alt=0.), Acik("dukkan", e.tezgah[1][0]+L/2, 0., e.tezgah[0][0]-.24, 2.02, kemer=False, sv=.12, alt=0., lento=.24)]
    else:
        s_ = (1 if e.sundurma and e.sundurma[1][0] > 0 else -1) if not e.tek else -1; e.alt_ac.append(Acik("kapi", L/2+s_*.2*L, .10, 1.1*kx, 1.80, sv=.22, halka=.20, alt=0., **(dict(kemer=False, lento=.27) if e.sundurma else {})))
        if e.tek: e.alt_ac.append(Acik("pencere", L/2+L/4, 1.9-.475, .6, .95, sv=.18, halka=.15))
    if not e.tek:
        n = 1 if L < 5 else 2 if L < 7 else 3
        for vc in ([4.35] if e.H < 7 else [4.35, 7.05]): e.ust_ac += [Acik("pencere", (i+.5)*L/n, vc-.475, .6, .95, sv=.17, halka=.15) for i in range(n)]
    return e
def kir_yap(e, izler=()):
    """anlamlı kir: yer sıçraması, su izi (x,z,y0,boy,en)"""
    def f(W):
        y = W[:, 1]; g = gur(W, 1.7, 9)*.5+.5; k = .64*np.exp(-np.maximum(y, 0)/.34)*(.45+.7*g)+.20*np.clip(1-y/1.5, 0, 1)*g
        for x, z, y0, boy, en, guc in izler: d = np.exp(-((W[:, 0]-x)/en)**2)*(abs(W[:, 2]-z) < .25)*np.clip((y0-y)/.06, 0, 1)*np.clip(1-(y0-y)/boy, 0, 1); k = k+guc*d
        for sx, z, y0, boy, en, guc in e.yan_iz: d = np.exp(-((W[:, 2]-z)/en)**2)*(W[:, 0]*sx > e.L/2-.06)*np.clip((y0-y)/.05+.3, 0, 1)*np.clip(1-(y0-y)/boy, 0, 1); k = k+guc*d
        yn = abs(W[:, 0]) > e.L/2-.06; ys_ = e.H-.15+e.eg*(e.yari-abs(W[:, 2]-e.zs)); k = k+yn*.22*np.exp(-np.clip(ys_-y, 0, 9)/.26)*(.35+.9*g); return np.clip(k, 0, .85)
    return f
def nem_yap(e): return lambda W: np.clip(.33-W[:, 1]/1.05, 0, .30)*np.clip(gur(W, 1.1, 21)*.9+.42, .02, 1)     # nem bandı ve yosun artık P1 gölgelendiricisinde: köşe nemi az tutulur
SOKAK = {k["anahtar"]: k for k in json.load(open(ORTAK+"/deneme_sokagi.json"))["evler"]}
def komsu(ad):
    """deneme sokağında yan duvarı örten bitişik ev: {±1: komşunun kalkan silueti (bu evin yerel z, y'sinde) ya da None}"""
    b = SOKAK[ad]; R = {1: None, -1: None}
    for k in SOKAK.values():
        if k is b or k["yana_m"]*b["yana_m"] < 0: continue
        d = k["boyunca_m"]-b["boyunca_m"]
        if abs(d)-(k["L"]+b["L"])/2 > .35: continue
        zc = abs(b["yana_m"])-abs(k["yana_m"]); D, H, o = k["D"], k["H"], k["over"]; R[(1 if d > 0 else -1)*(1 if b["yana_m"] > 0 else -1)] = dict(K=np.array([(zc-D/2, 0), (zc+D/2, 0), (zc+D/2, min(H, 3.)), (zc+D/2+o, min(H, 3.)), (zc+D/2+o, H), (zc+o/2, H+EGIM_YUK), (zc-D/2, H)]), on=zc+D/2, over=o)
    return R
def ortulu(k, z, y, pay=.12):
    """(z, y) noktaları komşunun siluetinde mi"""
    return np.zeros(len(z), bool) if k is None else icinde(np.stack([z, y], 1), ic_ofset(k["K"], -pay))
def bicimle(K, rng):
    """modülün sıva dökükü her evde başka biçim alsın: lop, en-boy, ayna"""
    K = np.asarray(K, float); o = (K.min(0)+K.max(0))/2; d = K-o; t = np.arctan2(d[:, 1], d[:, 0]); f = rng.uniform(0, 6.28, 3); s_ = 1+.13*np.sin(2*t+f[0])+.09*np.sin(3*t+f[1])+.05*np.sin(5*t+f[2]); K = o+d*s_[:, None]*[rs(rng, .80, 1.20), rs(rng, .82, 1.16)]
    for _ in range(2):                                             # sivri köşe kütleşir
        a, b = np.roll(K, 1, 0)-K, np.roll(K, -1, 0)-K; c = (a*b).sum(1)/np.maximum(np.linalg.norm(a, axis=1)*np.linalg.norm(b, axis=1), 1e-9); K = K+(a+b)*(.30*np.clip((c+.45)/.9, 0, 1))[:, None]
    return K
def yama_sec(b, L, y0, y1, acik, rng, istek=1., ic=None):
    """sıva dökükleri modülden: (faz, çeşit seçimi, duvar koordinatında çokgenler); açıklığa ve kenara değmeyeni seçer"""
    en = None
    for _ in range(60):
        f = (rs(rng, 0, 5), y0 if False else 0.); s_ = {}; Y = []
        for i in range(int((f[0])//5), int((L+f[0])//5)+1):
            for j in range(int(y0//2.5), int((y1-1e-6)//2.5)+1):
                c = int(rng.integers(3)); ok = []
                for K in orgu.yamalar(b, c):
                    K0 = bicimle(K+[i*5-f[0], j*2.5], rng)
                    for kc in (1., .8, .62):                       # açıklığa sığmazsa küçülür
                        K = K0.mean(0)+(K0-K0.mean(0))*kc; a, z = K.min(0), K.max(0)
                        if not any(z[0] > q[0] and a[0] < q[1] and z[1] > q[2] and a[1] < q[3] for q in (x.kutu(.07) for x in acik)): break
                    if z[0] < 0 or a[0] > L or z[1] < y0 or a[1] > y1: continue
                    if a[0] < .34 or z[0] > L-.34 or a[1] < y0+.12 or z[1] > y1-.14 or any(z[0] > q[0] and a[0] < q[1] and z[1] > q[2] and a[1] < q[3] for q in (x.kutu(.07) for x in acik)): ok = None; break
                    if ic is not None and not icinde(K.mean(0)+(K-K.mean(0))*1.45, ic).all(): ok = None; break
                    ok.append(K)
                if ok is None: c, ok = 2, []
                s_[i, j] = c; Y += ok
        p = len(Y)-abs(len(Y)-istek*L*(y1-y0)/11)*1.5
        if en is None or p > en[0]: en = (p, f, s_, Y)
    _, f, s_, Y = en; return f, (lambda i, j: s_.get((i, j), 2)), Y
def ev_k0(e, hal="saglam"):
    ag, r, L, D, H, b = Ag(), e.rng, e.L, e.D, e.H, e.b; x0, x1, za, zu, zb, gf = e.x0, e.x1, e.za, e.zu, e.zb, e.gf; ya = gf+(.16 if e.over else 0.)                       # üst duvar taban kirişinin üstünden başlar
    izler = [(a.uo+x0+s_*.33, za, a.v0-.10, rs(r, .5, .9), .055, .42) for a in e.alt_ac if a.tur == "pencere" for s_ in (-1, 1)]+[(a.uo+x0+s_*.33, zu, a.v0-.10, rs(r, .5, 1.), .055, .42) for a in e.ust_ac for s_ in (-1, 1)]
    kir = kir_yap(e, izler); nem = nem_yap(e); on = Cer((x0, 0, za), (1, 0, 0)); us = Cer((x0, 0, zu), (1, 0, 0)); ar = Cer((x1, 0, zb), (-1, 0, 0)); sag = Cer((x1, 0, za), (0, 0, -1)); sol = Cer((x0, 0, zb), (0, 0, 1)); tas_alt = b in (0, 4) or b == 3; ag.etk = "zemin kat"
    ts = {PAL["tas_1"]: (5, .7, 5, .2), PAL["tas_2"]: (5, .8, 4, .3), PAL["tas_3"]: (6, .5, 4, 0), PAL["tas_4"]: (4, 1.2, 3, .5)}.get(palet(e.p["tas"], "tas") if b != 4 else -1, (4, 1, 4, 1.2)); faz = (rs(r, 0, 5), 0.); cs = {}; sec = lambda i, j: cs.setdefault((i, j if b == 0 else 0), int(r.integers(3)))
    bt = 4 if b == 4 else 0; tust = gf+(.035 if e.over else 0)
    # --- köşe zincirleri (dört köşe) ve zemin kat cephesi
    zin = {}
    tekz = e.kom.get(-1) is not None and abs(e.kom[-1]["on"]-za) < .12
    e.kk = {}
    if not tas_alt:                                                   # sıvalı zemin kat: köşe taşı dizilmez (yapıştırılmış kutu gibi okunuyordu), sıva köşeyi döner
        for sx in (-1, 1): zin[sx, 1] = []; zin[sx, -1] = []; e.zind = {**getattr(e, 'zind', {}), sx: []}; e.kk[sx] = None if sx < 0 and tekz else kose_sivali(ag, e, sx, x1 if sx > 0 else x0, za, tust, min([(L-(a.uo+a.en/2+a.sv) if sx > 0 else a.uo-a.en/2-a.sv) for a in e.alt_ac]+[9.]), r, ts, kir, nem, e.palt)
    for sx in ((-1, 1) if tas_alt else ()): zin[sx, 1] = [] if sx < 0 and tekz else zincir(ag, (x1 if sx > 0 else x0)-sx*.002, za, sx, 1, 0., tust, r, agirlik=ts, kir=kir, nem=nem, basla=0 if sx > 0 else 1, disa=.020 if tas_alt else .024, ortulu=yakin_ortulu(e, sx, za, gf), siva=None, atla=0. if tas_alt else .17, bitisik=e.kom.get(sx) is not None, enmax=min([(L-(a.uo+a.en/2+a.sv) if sx > 0 else a.uo-a.en/2-a.sv)+.010 for a in e.alt_ac]+[9.])); e.zind = {**getattr(e, 'zind', {}), sx: list(getattr(ag, 'zin_d', [])) if not (sx < 0 and tekz) else []}; zin[sx, -1] = zincir(ag, x1 if sx > 0 else x0, zb, sx, -1, 0., gf, r, agirlik=ts, kir=kir, nem=nem, basla=1 if sx > 0 else 0, sade=True) if tas_alt else []
    e.zin = zin
    if not tas_alt: [kose_yuvar(ag, (sx*L/2, zb), (sx, 0), (0, -1), 0., gf, e.palt, r=.03, kir=kir, nem=nem, rng=r) for sx in (-1, 1)]
    dis = dikd(0, L, 0, tust)
    if tas_alt: harc_yuz(ag, on, dikd(.03 if not tekz else 0., L-.03, 0, tust), [a.ic(.012) for a in e.alt_ac], r, kir=kir, nem=nem); duvar_tas(ag, on, bt, dis, e.alt_ac, faz, sec, r, 2, ts, kir, nem, zincir_sinir((zin[-1, 1], zin[1, 1]), L))
    else:
        f2, s2, Y = yama_sec(b, L, 0, tust, e.alt_ac, r, 1.2); q_ = np.random.default_rng(int(L*1000)); KN = {sx: e.kk[sx][0] if e.kk[sx] else np.array([(0., 0.), (0., tust)]) for sx in (-1, 1)}; Y = [z for z in Y if (tekz or np.asarray(z)[:, 0].min() > .52) and np.asarray(z)[:, 0].max() < L-.52]
        SO, SA = KN[-1], KN[1]*[-1, 1]+[L, 0]; vs_ = []; duvar_siva(ag, on, b, np.concatenate([SA, SO[::-1]]), e.alt_ac, Y, r, e.palt, f2, s2, kir=kir, nem=nem, agirlik=ts, kat=AK["siva_a"], catlak_n=int(e.p["tohum"]) % 2, dip=True, bad=1, pul_n=3, ver=vs_, ton=e.ston-.06); isaret(ag, on, vs_[0], np.concatenate([SA, SO[::-1]]), Y, e.alt_ac, np.random.default_rng(int(L*977)), e.isaret)
        qi = np.random.default_rng([int(e.p["tohum"]), 5]); insan.yuz_bol(ag, on, vs_[0], np.concatenate([SA, SO[::-1]]), Y, e.alt_ac, qi, 10 if e.pust in (13, 6) else 7, .34 if e.pust in (13, 6) else .62, .10, "yama" if int(e.p["tohum"]) % 2 else ("ham", "yesil")[int(L) % 2]) if L > 4.6 else None
        for sx in (-1, 1):
            if e.kk[sx] and e.kk[sx][2] is not None: P_ = e.kk[sx][2]; dokuk_kenar(ag, on, vs_[0], P_ if sx < 0 else P_*[-1, 1]+[L, 0], sx, e.palt, kir)
    ag.etk = "yan ve arka"
    for c, en, z in ((sag, D, ((1, 1), (1, -1))), (sol, D, ((-1, -1), (-1, 1))), (ar, L, ((1, -1), (-1, -1)))):
        dd = dikd(0, en, 0, gf); Zs = [[(a_, b_, .38) for a_, b_, w in zin[k]] for k in z]
        if tas_alt:
            fz = (rs(r, 0, 5), 0.); yk, uz_ = (None, dd) if c is ar or yakin_ortulu(e, 1 if c is sag else -1, za, gf) else yan_bol(c, 1 if c is sag else -1, dd)
            if uz_ is not None: uzak_duvar(ag, e, c, dd, bt, sec, fz, r, kir, nem, n0=-.026 if yk is not None else -.008)
            if yk is None and c is not ar: harc_yuz(ag, c, dikd(*((.05, .6) if c is sag else (en-.6, en-.05)), 0, gf), [], r, kir=kir, sik=3.)
            if yk is not None:
                sn = zincir_sinir(Zs, en)
                with ag.sus(): duvar_tas(ag, c, bt, dd, [], fz, sec, r, 1, ts, kir, nem, sn, n0=-.012, derin=.030, kademe=yan_kademe(en, 0 if c is sag else en), suz=lambda K, q0=yk[:, 0].min(), q1=yk[:, 0].max(): q0 <= K[:, 0].mean() <= q1)
        elif c is not ar: continue                                     # sıvalı evde yan duvar tek parça (ust_kat)
        else: a_, b_ = (.20, en-.03) if c is sag else (.03, en-.20) if c is sol else (.03, en-.03); levha(ag, c, dikd(a_, b_, 0, gf), [], nokta_koy(dikd(a_, b_, 0, gf), [], r, 1.4, ust=(.2,), yan=()), dalga(5, .008, None, True), SIVA, e.palt, .5, kir, nem)
    # --- üst kat
    if e.over: cikma(ag, e, r, kir)
    ust_kat(ag, e, r, kir, ts, ya, sec)
    cati(ag, e, r); 
    # --- cephe öğeleri
    for a in e.alt_ac:
        ag.etk = a.tur
        if a.tur == "kapi": kapi(ag, on, a, r, dpal=e.pah, kir=kir, nem=nem, desen="almasik" if b in (0, 2, 3) else "tugla", tepe="demir")
        elif a.tur == "pencere": pencere(ag, on, a, r, "tugla" if b != 4 else "almasik", kpal=e.pkep, apal=e.pah, kir=kir, saksi=True)
        else: dukkan(ag, on, a, e, r, kir)
    ag.etk = "pencere"
    hv = [(("acik", "acik"), True), (("kapali", "acik"), True), ((None, None), "sik"), (("acik", "kapali"), True), (("acik", "acik"), "sik")]; k0 = int(r.integers(5)); ad_ = 1 if r.random() < .5 else 2          # yan yana iki pencere aynı hâlde olmaz
    for i, a in enumerate(e.ust_ac): h, kf_ = hv[(k0+i*ad_) % 5]; pencere(ag, us, a, r, {3: "ahsap"}.get(b, "tugla"), kpal=e.pkep, apal=e.pah, kir=kir, kepenk=h, saksi=r.random() < .5, spal=e.pust, kafes=kf_)
    if e.sundurma: ag.etk = "sundurma"; sundurma(ag, e, r)
    if e.sandik: ag.etk = "sandık"; sandik(ag, e.sandik, r, e.pah)
    if e.p["baca"]: ag.etk = "baca"; baca(ag, e, r)
    for P in ag.P:                                                   # cephe öğesi çarpışma yüzünden en çok 14,5 cm taşar
        for z in {za, zu}: P[:, 2] = np.where((P[:, 2] > z+.145) & (P[:, 2] < z+.16), z+.145, P[:, 2])
    return ag
def yan_yana(e, sx):
    """komşunun üst kat yüzü bu evinkiyle aşağı yukarı aynı düzlemde mi"""
    k = e.kom.get(sx); return k is not None and e.H > 4. and k["K"][4][1] > 4. and abs(k["on"]+k["over"]-e.zu) < .25
def yakin_ortulu(e, sx, za, h):
    """yan duvarın sokağa yakın parçasını komşu ev bütünüyle örtüyor mu (öyleyse taş taş kurulmaz)"""
    k = e.kom.get(sx); return k is not None and k["on"] > za-.25 and bool(ortulu(k, np.array([za-.3, za-YAKIN]), np.array([h-.1, h-.1]), .02).all())
def yan_oge(e, sx, K, r, dolu, ts, siva=True):
    """açıkta kalan yan duvarın öğeleri: kalkan gözü, örülmüş eski pencere, sıva yaması, saçaktan inen su izi. Dönen: (delikler, çizenler, ek noktalar)"""
    e.__dict__.setdefault("yan_ak", {}); zf = lambda u: (e.zu-np.asarray(u, float)) if sx > 0 else (np.asarray(u, float)+e.zb); km = e.kom.get(sx); yr = lambda u: e.H-.15+e.eg*(e.yari-abs(u-e.yari)); al = [(p.min(0), p.max(0)) for p in dolu]; D, C, N = [], [], []; du = e.D+e.over
    def bos(u0, u1, v0, v1, pay=.10):
        q = np.array([(u0, v0), (u1, v0), (u1, v1), (u0, v1)]); return icinde(ic_ofset(q, -pay), K).all() and not ortulu(km, zf(q[:, 0]), q[:, 1], .10).any() and all(u1+pay < a[0] or u0-pay > b[0] or v1+pay < a[1] or v0-pay > b[1] for a, b in al)
    u = e.yari+rs(r, -.35, .35); a = Acik("goz", u, e.H+rs(r, .28, .42), .36, .46, kemer=False, alt=0., lento=.10, pal=e.pust)
    if bos(u-.33, u+.33, a.v0-.08, a.v0+.60, .04): al.append((np.array([u-.36, a.v0-.10]), np.array([u+.36, a.v0+.62]))); D.append(dikd(u-.18, u+.18, a.v0, a.v0+.46)); C.append(lambda ag, c, kir, a=a: tepe_goz(ag, c, a, r, e.pah, kir))
    if siva and not e.tek and K[:, 0].max()-K[:, 0].min() > 3:
        for q_ in range(46):                                         # komşunun çatısı alçaksa pencere onun üstüne çıkar
            u = e.over+rs(r, 1.3, 2.7); u = u if sx > 0 else du-u; a = Acik("pencere", u, 4.35-.40, .5, .8, sv=.12, halka=.12)
            if q_ > 15: u = rs(r, 1., du-1.); a = Acik("pencere", u, rs(r, 4.25, max(4.3, e.H-.9)), .46, .62, sv=.12, halka=.12)
            if bos(u-.52, u+.52, a.v0-.14, a.v0+1.22, .05): al.append((np.array([u-.55, a.v0-.16]), np.array([u+.55, a.v0+1.25]))); D.append(a.ic(.05)); C.append(lambda ag, c, kir, a=a: arka_pencere(ag, c, a, e, r, kir)); e.yan_ak.setdefault(sx, []).extend([(u+s_*.30, a.v0-.12, rs(r, .6, 1.1), .10) for s_ in (-1, 1)]); N += [(u+p, a.v0+q) for p, q in ((-.45, 0.), (-.45, .55), (-.50, 1.10), (0., 1.32), (.50, 1.10), (.45, .55), (.45, 0.), (0., -.24), (-.36, -.24), (.36, -.24))]; break
    if siva:
        for _ in range(12):
            u = rs(r, .9, du-.9) if K[:, 0].max()-K[:, 0].min() > 2 else e.yari; v0 = (rs(r, 1.15, 1.6) if K[:, 1].min() < .5 else 9.) if e.tek or r.random() < .4 else rs(r, 3.75, 4.1); o_ = Acik("orulu", u, v0, rs(r, .58, .70), rs(r, .66, .86), sv=.1, halka=.05, alt=0., pal=e.pust)
            if bos(u-.4, u+.4, v0-.05, v0+o_.dik+.42, .22): al.append((np.array([u-.42, v0-.05]), np.array([u+.42, v0+o_.dik+.42]))); D.append(o_.ic(.0, 6)); C.append(lambda ag, c, kir, o_=o_: orulu_goz(ag, c, o_, r, kir)); break
        for _ in range(40):
            u, v, ru, rv = rs(r, .8, du-.8), rs(r, .9, e.H+.5), rs(r, .50, 1.0), rs(r, .36, .72); sk_ = 1. if _ < 18 else .66; L_ = ufala(leke(r, u, v, ru*sk_, rv*sk_), r, .17, .022)
            if L_[:, 1].min() < e.gf+.24 and L_[:, 1].max() > e.gf-.08: continue      # kat hatılını kesmesin
            if False and K[:, 1].min() < v-rv-.05 and bos(*L_[:, 0][[np.argmin(L_[:, 0]), np.argmax(L_[:, 0])]], *L_[:, 1][[np.argmin(L_[:, 1]), np.argmax(L_[:, 1])]], .10): al.append((L_.min(0), L_.max(0))); D.append(L_); C.append(L_); break
    N += [(u_, float(yr(u_))-d_) for u_ in np.arange(.35, du-.2, .85) for d_ in (.16, .50) if float(yr(u_))-d_ > K[:, 1].min()+.1 and not ortulu(km, zf([u_]), np.array([yr(u_)-d_]), -.05)[0]]
    for i in range(5):
        if r.random() < .2: continue
        u = du*(i+rs(r, .15, .85))/5; y = float(yr(u)); boy = rs(r, .7, 1.9); en = rs(r, .07, .22)
        if y-.4 < K[:, 1].min() or ortulu(km, zf([u]), np.array([y-.4]), -.05)[0]: continue
        e.yan_ak.setdefault(sx, []).append((u, y-.02, boy, en+.05))
    return D, C, N
def dip_kopuk(e, sx, K, r, dolu, km, zf):
    """açıkta kalan sıvalı yan duvarın dibinde, sokağa yakın, rutubetin döktüğü iri kopuk"""
    for _ in range(14):
        z = e.za-rs(r, 1.15, 2.3); u = e.zu-z if sx > 0 else z-e.zb; L_ = leke(r, u, rs(r, .72, .95), rs(r, .62, .95), rs(r, .40, .56), 21); a, b = L_.min(0), L_.max(0); q = np.array([a, (b[0], a[1]), b, (a[0], b[1])])
        if a[1] > .12 and b[1] < e.gf-.30 and icinde(ic_ofset(q, -.10), K).all() and not ortulu(km, zf(q[:, 0]), q[:, 1], .10).any() and all(b[0]+.2 < np.min(np.asarray(p)[:, 0]) or a[0]-.2 > np.max(np.asarray(p)[:, 0]) or b[1]+.15 < np.min(np.asarray(p)[:, 1]) or a[1]-.15 > np.max(np.asarray(p)[:, 1]) for p in dolu): return [L_]
    return []
def yan_iskelet(ag, c, y, a0, a1, y0, dolu, r, kir):
    """açık yan duvarın üst katında gömme ahşap hatıl: saçak hizasında tek yatay kuşak (dikme ve payanda Orta Avrupa evi gibi okunuyordu, 12. tur)"""
    B = [(z.min(0), z.max(0)) for z in dolu if z[:, 1].max() > y0+.05]; bos = lambda u0, u1, v0, v1: all(u1 < a[0] or u0 > b[0] or v1 < a[1] or v0 > b[1] for a, b in B); ag.etk = "yan ve arka"; yb = min(y(a0), y(a1))-.10
    if yb > y0+1.2 and bos(a0, a1, yb-.04, yb+.16): kiris(ag, c((a0+.03, yb+.06, -.018)), c((a1-.03, yb+.06, -.018)), .078, .13, r, yukari=c.V, pah=.014, seg=5, egri=.010, uc=(0, 0), kat=KIRIS, ton=.5+rs(r, -.10, .10), kir=kir, ham=.004)
def yan_ciz(ag, c, C, f, e, r, kir, nem=0.):
    for q in C: q(ag, c, kir) if callable(q) else onarim(ag, c, q, f, r, e.pust, kir, nem)
def uzak_duvar(ag, e, c, dis, bt, sec, faz, r, kir, nem=0., n0=-.008, acik=(), pal=0, ton=.5, kay=True):
    """uzak sayfadan okunan k0 duvarı (arka ve yanın dibi): aynı modül, aynı kayma"""
    sayfa_levha(ag, c, dis, [a.ic(.05) for a in acik], nokta_koy(dis, [a.ic() for a in acik], r, 1.3, ust=(.2,) if len(dis) == 4 else (), alt=(.12, .4) if dis[:, 1].min() < .5 else (.3,), yan=(), cevre=(.12,)), lambda i, j: GOZ["orgu", bt, int(sec(i, j))], faz, n0, pal, ton, kir, nem)
YAKIN = 3.0; YP = .008                                               # YP: sıvalı yan yüz, yan düzlemin bu kadar gerisinde (hatıl ve köşe taşı önünde durur)
def basamak_kapat(ag, c, sx, K, kir):
    """yakın taş yüzü ile uzak sayfa yüzü arasındaki 2 cm'lik basamağın sokağa bakan yanı"""
    u = float(K[:, 0].min() if sx > 0 else K[:, 0].max()); y = K[abs(K[:, 0]-u) < 1e-6, 1]; v0, v1 = y.min(), y.max(); P = np.array([(u, v0, -.045), (u, v0, -.008), (u, v1, -.008), (u, v1, -.045)]); W = c(P); f = (0, 1, 2, 3)
    ag.ekle(W, [f if np.dot(np.cross(W[1]-W[0], W[2]-W[0]), -c.U*sx) > 0 else f[::-1]], P[:, [2, 1]]/2, HARC, 0, .5, kir(W))
def yan_bol(c, sx, K):
    """yan yüz çokgenini sokağa yakın ve uzak diye ikiye böl"""
    u = K[:, 0].max(); return (kes_yari(K, 1, 0, YAKIN), kes_yari(K, -1, 0, -YAKIN)) if sx > 0 else (kes_yari(K, -1, 0, -(u-YAKIN)), kes_yari(K, 1, 0, u-YAKIN))
def cikma(ag, e, r, kir):
    """üst katı taşıyan kirişler, döşeme tahtası, taban kirişi, payandalar"""
    ag.etk = "çıkma"; L, gf, za, zu, x0 = e.L, e.gf, e.za, e.zu, e.x0; n = max(4, round(L/.70)); X = x0+.11+(L-.22)*np.arange(n+1)/n
    for x in X: h = rs(r, -.008, .008); kiris(ag, (x+h, gf-.075, za-.03), (x-h, gf-.075+rs(r, -.004, .004), zu+rs(r, .045, .085)), .135+rs(r, -.012, .012), .165, r, pah=.022, seg=1, uc=(0, 1), kat=KIRIS, ton=.5+rs(r, -.08, .08), kir=.05)
    c = Cer((x0, gf+.008, za), (1, 0, 0), (0, 0, 1)); c.N = -np.array([0, 1., 0]); Z = np.linspace(0, e.over, 4)
    for i in range(3): P = np.array([(x0, gf+.008+rs(r, 0, .005), za+Z[i]+.004), (e.x1, gf+.008, za+Z[i]+.004), (e.x1, gf+.008, za+Z[i+1]-.004), (x0, gf+.008, za+Z[i+1]-.004)]); k = 5; Q = np.array([P[0]+(P[1]-P[0])*t for t in np.linspace(0, 1, k)]+[P[3]+(P[2]-P[3])*t for t in np.linspace(0, 1, k)]); ag.ekle(Q, [(q, q+1, k+q+1, k+q) for q in range(k-1)], np.stack([Q[:, 0]/2, Q[:, 2]/2], 1)+r.random(2), TAHTA, e.pah, .42+rs(r, -.06, .06), .1)
    P = np.array([(x0+.01, gf+.045, za-.12), (e.x1-.01, gf+.045, za-.12), (e.x1-.01, gf+.045, zu-.02), (x0+.01, gf+.045, zu-.02)]); ag.ekle(P, [(0, 1, 2, 3)], P[:, [0, 2]]/2, TAHTA, KARA, .3, .3, N=np.tile([0, -1., 0], (4, 1))); ag.ilkel("yuz", np.array([(x0+.01, gf-.005, za-.04), (e.x1-.01, gf-.005, za-.04), (e.x1-.01, gf+.02, zu-.05), (x0+.01, gf+.02, zu-.05)]), kat=TAHTA, pal=e.pah, ton=.36, kir=.25, zor=True, yon=np.array([0, -1., 0]))
    kiris(ag, (x0+(.007 if not yan_yana(e, -1) else -.004), gf+.085, zu-.055), (e.x1-(.007 if not yan_yana(e, 1) else -.004), gf+.085, zu-.055), .19, .17, r, pah=.020, seg=3, egri=.006, uc=(1, 1), kat=KIRIS, ton=.52, kir=.04)
    pn = 4 if L >= 5 else 3; bos = [(a.uo+x0-a.en/2-a.sv-.02, a.uo+x0+a.en/2+a.sv+.02) for a in e.alt_ac]; sec = [i for i in range(len(X)) if not any(p < X[i] < q for p, q in bos) or True]; ix = np.unique(np.round(np.linspace(0, n, pn)).astype(int))
    for i in ix:
        x = X[i]
        if any(p-.06 < x < q+.06 and True for p, q in bos) and 0 < i < n: continue
        if e.sundurma and abs(x-e.sundurma[1][0]) < 1.2 and 0 < i < n: continue
        if i == n and e.kom.get(1) is not None and e.kom[1]["over"] > 0 and abs(e.kom[1]["on"]-za) < .8: continue              # ortak duvarın payandası komşununki
        kiris(ag, (x, gf-.72, za-.02), (x, gf-.13, zu-.10), .11, .12, r, yukari=(0, 1, 1), pah=.018, seg=2, egri=.012, uc=(0, 0), kat=KIRIS, ton=.5+rs(r, -.06, .06), kir=.05); blok(ag, DUNYA, (x-.085, x+.085), (gf-.86, gf-.665), (za-.05, za+.10), r, pah=.022, kat=AK["kirec_c"], ton=.50, kir=.12, yok="n-")
def ust_kat(ag, e, r, kir, ts, ya, sec):
    L, D, H, b, x0, x1, zu, zb, za = e.L, e.D, e.H, e.b, e.x0, e.x1, e.zu, e.zb, e.za; us = Cer((x0, 0, zu), (1, 0, 0)); ag.etk = "üst kat"; stas = e.p["ust_desen"] == "ashlar" or b == 4; bt = 4 if b == 4 else 0; h = H-ya; dis = dikd(0, L, ya, H-.03); du = D+e.over
    zin = {}
    if b == 3: ahsap_cephe(ag, us, e, r, kir, ya)
    elif stas:
        for sx in (-1, 1): zin[sx] = zincir(ag, x1 if sx > 0 else x0, zu, sx, 1, ya, H-.02, r, agirlik=ts, kir=kir, uz=(.40, .26), basla=0 if sx > 0 else 1)
        harc_yuz(ag, us, dikd(.03, L-.03, ya, H-.03), [a.ic(.012) for a in e.ust_ac], r, kir=kir); dis = dikd(0, L, ya, H-.11); duvar_tas(ag, us, bt, dis, e.ust_ac, (rs(r, 0, 5), 0.), sec, r, 1, ts, kir, 0., zincir_sinir((zin[-1], zin[1]), L), derin=.040)
    else:
        yy = {sx: yan_yana(e, sx) for sx in (-1, 1)}; kr_ = {sx: (.0, .0) if yy[sx] else (.060, YP) for sx in (-1, 1)}; dk = dikd(sum(kr_[-1]), L-sum(kr_[1]), ya, H-.03); bs = 1 if b == 1 else 2
        f2, s2, Y = yama_sec(bs, L, ya, H, e.ust_ac, r, 1.0) if h > 1.5 else ((0, 0), lambda i, j: 2, [])
        duvar_siva(ag, us, bs, dk, e.ust_ac, Y, r, e.pust, f2, s2, kir=kir, agirlik=ts, kat=AK["siva_a"], catlak_n=1-int(e.p["tohum"]) % 2 if not (b in (0, 4) or b == 3) else 1, akint=[(a.uo+s_*(a.en/2+rs(r, .02, .10)), a.v0-.085, rs(r, .45, .95), rs(r, .07, .12)) for a in e.ust_ac for s_ in (-1, 1) if r.random() < .8], bad=1, pul_n=2, ton=e.ston)
        for sx in (-1, 1):
            if yy[sx]: blok(ag, us, (-.013, .062) if sx < 0 else (L-.062, L+.013), (ya, H-.05), (-.05, .030), r, pah=.012, oyna=.003, kat=KIRIS, ton=.47, kir=kir, yok="n- v- v+ "+("u-" if sx < 0 else "u+"), boy="v")      # iki evin arasındaki dikme: yarısı bu evin
            else: kose_yuvar(ag, (sx*(L/2-kr_[sx][1]), zu), (sx, 0), (0, 1), ya, H-.03, e.pust, r=kr_[sx][0], kir=kir, rng=r)
    # yanlar: çıkma payı + kalkan duvarı; arka
    ag.etk = "yan ve arka"; t = .150; pk = e.pust if not stas else 0
    for c, sx in ((Cer((x1-(0 if stas else YP), 0, zu), (0, 0, -1)), 1), (Cer((x0+(0 if stas else YP), 0, zb), (0, 0, 1)), -1)):
        kh = .002 if stas or b == 3 or yan_yana(e, sx) else .060; a0, a1 = (kh, du-.02) if sx > 0 else (.02, du-kh); y = lambda u: H-t+e.eg*(e.yari-abs(u-e.yari)); y0 = e.gf; K = np.array([(a0, y0), (a1, y0), (a1, y(a1)), (e.yari, y(e.yari)), (a0, y(a0))])
        if stas:
            fz = (rs(r, 0, 5), 0.); yk, uz_ = yan_bol(c, sx, K) if not yakin_ortulu(e, sx, zu, H) else (K, K); Z = [(p, q, .33) for p, q, w in zin[sx]]; sn = zincir_sinir((Z, []) if sx > 0 else ([], Z), du); uzak_duvar(ag, e, c, K, bt, sec, fz, r, kir, n0=-.026)
            with ag.sus(): duvar_tas(ag, c, bt, K, [], fz, sec, r, 1, ts, kir, 0., sn, n0=-.012, derin=.035, kademe=lambda K, s_=sx: 1 if (K[:, 0].mean() if s_ > 0 else du-K[:, 0].mean()) < 1.0 else 0, suz=lambda K, q0=yk[:, 0].min(), q1=yk[:, 0].max(): q0 <= K[:, 0].mean() <= q1)
        elif b in (1, 2):
            gf = e.gf; q0 = e.over+.09; ku = (lambda u: u-e.over) if sx > 0 else (lambda u: du-u-e.over); K = np.array([(q0, 0), (a1, 0), (a1, y(a1)), (e.yari, y(e.yari)), (a0, y(a0)), (a0, gf), (q0, gf)] if sx > 0 else [(a0, 0), (du-q0, 0), (du-q0, gf), (a1, gf), (a1, y(a1)), (e.yari, y(e.yari)), (a0, y(a0))]); zg = e.kk.get(sx) and not yakin_ortulu(e, sx, za, gf); q_ = np.random.default_rng(int(L*1000)+sx); KP = None
            if zg:                                                   # sıva sokak köşesindeki taşların üstüne dişli biner
                P_ = np.array(e.kk[sx][1]); P_[-1, 1] = gf; KP = P_+[e.over, 0] if sx > 0 else P_*[-1, 1]+[du-e.over, 0]; K = np.concatenate([[KP[0]], K[1:6], KP[::-1][:-1]]) if sx > 0 else np.concatenate([[K[0]], KP, K[3:]])
            up = lambda t: e.over+t if sx > 0 else du-e.over-t
            cn = lambda Q, zg=zg: (0. if zg else -.022)*np.clip((.95-ku(Q[:, 0]))/.42, 0, 1)*np.clip((gf+.10-Q[:, 1])/.07, 0, 1); f2, s2, Y = yama_sec(b, du, 0, H+.8, [], r, .38, ic=K); km = e.kom.get(sx); zf = lambda u: (zu-u) if sx > 0 else (u+zb)
            Y = [q for q in Y if not ortulu(km, zf(np.asarray(q)[:, 0]), np.asarray(q)[:, 1], -.04).all() and not (np.asarray(q)[:, 1].min() < gf+.24 and np.asarray(q)[:, 1].max() > gf-.05)]; Y += dip_kopuk(e, sx, K, r, Y, km, zf); D_, C_, N_ = yan_oge(e, sx, K, r, [np.asarray(q) for q in Y], ts); N_ += [(up(t), v) for t in (.53, .95) for v in (*np.arange(.3, gf-.4, .75), gf+.03, gf+.10, gf+.24)]+[(up(t), v) for t in (-.40, .06, .30) for v in (gf+.24,)]+[(up(t), gf+.62) for t in (-.2, .7)]; fz = []
            duvar_siva(ag, c, b, K, [], Y, r, e.pust, f2, s2, kir=kir, nem=nem_yap(e), gen=.009, tek=True, sik=1.75, agirlik=ts, yama_basamak=1, kademe=yan_kademe(du, 0 if sx > 0 else du, 3.2, 1.9), harc_sik=3., ust=(), alt=(.12, .4), kat=AK["siva_a"], delik=D_, ek_nokta=N_, ek_n=cn, ver=fz, catlak_n=1, dip=True, bad=2, pul_n=3, hat=[gf+.02], hat_s=(gf+.095, min(y(a0), y(a1))-.04), ton=e.ston-.03, akint=getattr(e, "yan_ak", {}).get(sx, [])); yan_ciz(ag, c, C_, fz[0], e, r, kir, nem_yap(e))
            if not yakin_ortulu(e, sx, za, gf): qi = np.random.default_rng([int(e.p["tohum"]), 6, sx+1]); insan.yuz_bol(ag, c, fz[0], K, list(Y)+list(D_), [], qi, 10 if e.pust in (13, 6) else 7, .34 if e.pust in (13, 6) else .62, .10, {"32|dukkan": "kilim", "13|sira": "yesil"}.get(e.ad, "yama"), v_bez=(.80, 1.1), v_yama=(gf+.35, H-1.6) if H > 5 else (.8, 1.2), gol=lambda q: ortulu(km, zf(q[:, 0]), q[:, 1], -.15).any() or (q[:, 1].min() < gf+.25 and q[:, 1].max() > gf-.12))
            if zg and e.kk[sx][3] is not None: P_ = e.kk[sx][3]; dokuk_kenar(ag, c, fz[0], P_+[e.over, 0] if sx > 0 else P_*[-1, 1]+[du-e.over, 0], -sx, e.pust, kir)
            if not yakin_ortulu(e, sx, zu-.5, gf+.2): p0, p1 = c(((.03, gf+.095, -.064), (du-.05, gf+.095, -.064))); kiris(ag, p0, p1, .14, .15, r, pah=.018, seg=4, egri=.0, uc=(1, 1), kat=KIRIS, ton=.48, kir=kir, ham=.003)      # kat hatılı yan duvarda da sürer
            if e.kom.get(sx) is None: subasman(ag, c.kay(n=YP), *((e.over+.20, du-.02) if sx > 0 else (.02, du-e.over-.20)), r, kir, nem_yap(e), agirlik=ts, dolu=list(Y)+list(D_), cift=True)
            if e.kom.get(sx) is None: yan_iskelet(ag, c, y, a0, a1, gf+.17, [np.asarray(q, float) for q in list(D_)+list(Y)], np.random.default_rng([int(e.p["tohum"]), 11, sx+1]), kir)
        else:
            D_, C_, N_ = yan_oge(e, sx, K, r, [], ts); f_ = dalga(7+sx, .008, None, True); levha(ag, c, K, D_, N_+nokta_koy(K, D_, r, 1.4, ust=(), alt=(.3,), yan=(.3,), cevre=()), f_, AK["siva_a"], e.pust, .5, kir, uvk=r.random(2)); yan_ciz(ag, c, C_, f_, e, r, kir)
    c = Cer((x1, 0, zb), (-1, 0, 0)); dd = dikd(.02, L-.02, e.gf, H-.03); ab = [Acik("pencere", L*(.33 if L > 5.5 else .5), (4.35 if not e.tek else 1.9)-.40, .5, .8, sv=.12, halka=.12)] if not e.tek else []
    if stas: uzak_duvar(ag, e, c, dd, bt, sec, (rs(r, 0, 5), 0.), r, kir, acik=ab)
    else: levha(ag, c, dd, [a.ic(.05) for a in ab], nokta_koy(dd, [a.ic() for a in ab], r, 1.4, ust=(.1, .4), alt=(.3,), yan=(), cevre=(.12,)), dalga(9, .008, None), SIVA, e.pust, .5, kir)
    for a in ab: arka_pencere(ag, c, a, e, r, kir)
def arka_pencere(ag, c, a, e, r, kir):
    """arka duvarın kapalı kepenkli küçük penceresi: kalas çerçeve, iki düz kanat"""
    u0, u1, v0, v1 = a.uo-a.en/2, a.uo+a.en/2, a.v0, a.v0+a.dik+a.en/2; d4 = lambda p, q, y0, y1, n: c(np.array([(p, y0, n), (q, y0, n), (q, y1, n), (p, y1, n)])); um = (u0+u1)/2
    L_ = [dict(P=d4(u0-.02, um, v0, v1, .010), kat=TAHTA, pal=e.pkep, ton=.47, kir=kir), dict(P=d4(um, u1+.02, v0, v1, .010), kat=TAHTA, pal=e.pkep, ton=.54, kir=kir)]+[dict(P=d4(*b, .024), kat=KIRIS, ton=.47, kir=kir) for b in ((u0-.11, u0, v0-.02, v1), (u1, u1+.11, v0-.02, v1), (u0-.20, u1+.20, v1, v1+.13), (u0-.16, u1+.16, v0-.11, v0))]; ag.ilkel("grup", L=L_, puan=58., ort=c(np.array([(um, (v0+v1)/2, 0.)]))[0])
    if c.N[2] < -.5:                                               # evin arkası sokaktan görünmez: çerçeve ve kanat yalın yüz
        with ag.sus():
            for q in L_: ag.ekle(q["P"], [(0, 1, 2, 3)], (np.stack([q["P"][:, 0], q["P"][:, 1]], 1) if np.ptp(q["P"][:, 0]) > np.ptp(q["P"][:, 1]) else np.stack([q["P"][:, 1], q["P"][:, 0]], 1))/2+r.random(2), q["kat"], q.get("pal", 0), q["ton"], kir, N=np.tile(c.N, (4, 1)))
        return
    with ag.sus(): _arka_pencere(ag, c, a, e, r, kir, u0, u1, v0, v1)
def _arka_pencere(ag, c, a, e, r, kir, u0, u1, v0, v1):
    for s_ in (-1, 1): blok(ag, c, (u0-.11, u0) if s_ < 0 else (u1, u1+.11), (v0-.02, v1), (-.10, .035), r, pah=.012, kat=KIRIS, ton=.47, kir=kir, yok="n- v-f v+f", boy="v")
    for y0, y1, w in ((v1, v1+.13, .20), (v0-.11, v0, .16)): blok(ag, c, (u0-w, u1+w), (y0, y1), (-.10, .05), r, pah=.012, kat=KIRIS, ton=.48, kir=kir, yok="n-")
    ars = c.N[2] < -.5; X = np.linspace(u0, u1, 2 if ars else 4); karanlik(ag, c, dikd(u0-.03, u1+.03, v0-.03, v1+.03), -.095)          # sokaktan görünmeyen arka yüzde kepenk tek parça
    for i in range(len(X)-1): blok(ag, c, (X[i]+.004, X[i+1]-.004), (v0+.01, v1-.01), (-.08, -.03), r, pah=.006, kat=TAHTA, pal=e.pkep, ton=.5+rs(r, -.07, .07), kir=kir, yok="n- v-f v+f", boy="v")
    for y in (() if ars else (v0+.2, v1-.2)): blok(ag, c, (u0+.01, u1-.01), (y-.035, y+.035), (-.034, -.008), r, pah=.006, kat=TAHTA, pal=e.pkep, ton=.42, kir=kir, yok="n- u- u+")
def ahsap_cephe(ag, c, e, r, kir, ya):
    """biçim 3: kalas iskelet arası sıva"""
    L, H = e.L, e.H; dk = dikd(.02, L-.02, ya, H-.03); duvar_siva(ag, c, 3, dk, e.ust_ac, [], r, e.pust, kir=kir, gen=.005); w = .13; K = lambda a, b, en=w, seg=2, uz=(1, 1): kiris(ag, c((a[0], a[1], .012)), c((b[0], b[1], .012)), .075, en, r, yukari=c.V if abs(a[1]-b[1]) < abs(a[0]-b[0]) else c.U, pah=.014, seg=seg, egri=.010, uc=(0, 0), kat=KIRIS, ton=.5+rs(r, -.08, .08), kir=.05)
    K((0, H-.21), (L, H-.21), .15, 3)
    for u in (.066, L-.066): blok(ag, c, (u-.066, u+.066), (ya, H-.28), (-.16, .040), r, pah=.014, kat=KIRIS, ton=.5, kir=.04, yok="n-", boy="v")
    if H-ya > 1.5:
        ks = sorted([(a.uo-a.en/2-.24, a.uo+a.en/2+.24) for a in e.ust_ac]); v1 = e.ust_ac[0].v0-.16; K((.13, v1), (L-.13, v1), .11, 3); kon = [.13]
        for p, q in ks:
            for u in (p, q): K((u, ya), (u, H-.28))
            kon += [p, q]
        kon.append(L-.13)
        for i in range(0, len(kon), 2):
            p, q = kon[i]+.05, kon[i+1]-.05
            if q-p > .28: s_ = 1 if i < len(kon)/2 else -1; K((p if s_ > 0 else q, ya+.02), (q if s_ > 0 else p, v1-.05), .10, 1); K((q if s_ > 0 else p, v1+.06), (p if s_ > 0 else q, H-.31), .10, 2)
def cati(ag, e, r):
    L, H, x0, x1 = e.L, e.H, e.x0, e.x1; S = math.hypot(e.yari+SACAK, (e.yari+SACAK)*e.eg); ca, sa = 1/math.hypot(1, e.eg), e.eg/math.hypot(1, e.eg); y0 = H-SACAK*e.eg; ys = H+EGIM_YUK; sirt = .055; kn = [int(getattr(e, 'kom', {}).get(s_) is None) for s_ in (-1, 1)]
    alan = 2*L*S; ad = float(np.clip(.280*math.sqrt(alan/50), .278, .32)); boy = float(np.clip(.56*math.sqrt(alan/46), .56, .64)); kf = lambda W: np.clip(.08+.13*gur(W, .40, 33)+.05*gur(W, 1.3, 35), 0, .22); nf = lambda W: np.clip(gur(W, .55, 41)*.90-.14+.10*gur(W, 2.3, 43), 0, .46); dy = [int(yan_yana(e, s_) and abs(e.kom[s_]['K'][4][1]-H) < .22)*(1 if H-e.kom[s_]['K'][4][1] > .03 else 2) if hasattr(e, 'kom') and e.kom.get(s_) is not None else 0 for s_ in (-1, 1)]
    on = Cer((x0, y0, e.zu+SACAK), (1, 0, 0), (0, sa, -ca)); ar = Cer((x1, y0, e.zb-SACAK), (-1, 0, 0), (0, sa, ca)); tv = SACAK/ca; ekk = getattr(e, "eksik", None); kfo = getattr(e, "cati_kir", kf); kiremit(ag, on, L, S, r, e.pkir, ad, boy, kfo, sirt=sirt, nemf=nf, kenar=kn, dayali=dy, tahta_v=tv, eksik=ekk); kiremit(ag, ar, L, S, r, e.pkir, ad*1.15, boy*1.12, kf, sirt=sirt, nemf=nf, agiz=False, uzun=True, kenar=kn[::-1], dayali=dy[::-1], tahta_v=tv); mahya(ag, (x0, ys, e.zs), (x1, ys, e.zs), r, e.pkir, sirt=sirt, kir=.08)
    ag.etk = "saçak"; sk = getattr(e, "sacak_kir", .06)
    for c, zz, k in ((on, e.zu, 1), (ar, e.zb, 0)):               # kaplama tahtası + mertek uçları + alın tahtası
        d = -.125; w = SACAK/ca+.05; q = 5; P = np.array([(u, v, d) for v in (0., w*.5, w) for u in np.linspace(0, L, q)]); W = c(P); ag.ilkel("yuz", W[[0, 2*q, 3*q-1, q-1]], kat=TAHTA, pal=e.pah, ton=.40, kir=sk, zor=True); ag.ekle(W, [(j*q+i, (j+1)*q+i, (j+1)*q+i+1, j*q+i+1) for j in range(2) for i in range(q-1)], P[:, :2]/2, TAHTA, e.pah, .40, sk)
        n = max(3, round(L/(.95 if k else 2.2)))
        for i in range(n+1): u = .07+(L-.14)*i/n; kiris(ag, c((u, w+.02, d-.044)), c((u, .035+rs(r, 0, .02), d-.044)), .085, .10, r, yukari=c.N, pah=.014, uc=(0, 1), kat=KIRIS, ton=.5+rs(r, -.07, .07), kir=sk, kaba=not k, alin=False)
        blok(ag, c, (0, L), (-.012, .014), (d-.012, -.022), r, pah=.005, kat=TAHTA, pal=e.pah, ton=.46, kir=.06, yok="v+")
def baca(ag, e, r):
    L, H = e.L, e.H; x = e.x0+L*.72; z = e.zs-.95; w, d = .27, .25; y0 = H+EGIM_YUK-(abs(z-e.zs)+d)*e.eg-.15; y1 = H+EGIM_YUK+.55; c = Cer((x-w, 0, z+d), (1, 0, 0)); kr = lambda W: np.clip(np.clip((W[:, 1]-y1+.55)*1.4, 0, .75)+.10, 0, .8)
    blok(ag, DUNYA, (x-w, x+w), (y0, y1-.125), (z-d, z+d), r, pah=.035, kat=HARC, pal=0, ton=.5, kir=kr, yok="v- v+", oyna=.010, boy="u")
    yb = lambda z_: H+EGIM_YUK-np.abs(z_-e.zs)*e.eg-.03-.055*math.sin(math.pi*.72)**1.3*np.clip(1-np.abs(z_-e.zs)/(e.yari+SACAK), 0, 1); t_ = np.linspace(0, 1, 13)[:-1]*4; kr_ = lambda a, b: np.array([[(x-a+2*a*(q % 1), z+b), (x+a, z+b-2*b*(q % 1)), (x+a-2*a*(q % 1), z-b), (x-a, z-b+2*b*(q % 1))][int(q)] for q in t_]); a0, a1 = kr_(w+.004, d+.004), kr_(w+.066, d+.066)+r.uniform(-.010, .010, (12, 2)); a1[::3] = [x, z]+(a1[::3]-[x, z])*.93; m = 12      # dipteki harç yaka: kiremit oluğuna oturur, kiremit sırtı içinden çıkar
    P = np.concatenate([np.stack([a0[:, 0], yb(a0[:, 1])+.155+r.uniform(-.02, .02, m), a0[:, 1]], 1), np.stack([a1[:, 0], yb(a1[:, 1])-np.where(np.arange(m) % 3 == 0, .165, .120), a1[:, 1]], 1)]); ag.ekle(P, [(m+i, m+(i+1) % m, (i+1) % m, i) for i in range(m)], np.stack([np.tile(t_*.27, 2), np.repeat([0, .1], m)], 1)+r.random(2), HARC, 0, np.repeat([.50, .42], m), np.repeat([.36, .62], m))
    for i in range(2): o = .03+.02*i; blok(ag, DUNYA, (x-w-o, x+w+o), (y1-.18+i*.045, y1-.122+i*.062), (z-d-o, z+d+o), r, pah=.010, kat=AK["tugla_a"], ton=.5+.1*i, kir=.12, oyna=.006, yok="v-" if i else "")
    blok(ag, DUNYA, (x-w*.72, x+w*.72), (y1-.07, y1-.04), (z-d*.7, z+d*.7), r, pah=.004, kat=YANIK, ton=.5, yok="v-")
    G_ = [dict(P=np.array([(x+s_*.36, y1-.07, z-s_*.27), (x+s_*.36, y1-.07, z+s_*.27)[:3], (x, y1+.23, z+s_*.27), (x, y1+.23, z-s_*.27)])[::-1], kat=KIREMIT, pal=e.pkir, ton=.55, kir=.1) for s_ in (-1, 1)]+[dict(P=np.array([(x-s_*.34, y1-.07, z+s_*.26), (x+s_*.34, y1-.07, z+s_*.26), (x+.02, y1+.21, z+s_*.26), (x-.02, y1+.21, z+s_*.26)])[[0, 1, 2, 3] if s_ > 0 else [0, 1, 3, 2]], kat=KIREMIT, pal=e.pkir, ton=.35, kir=.45) for s_ in (-1, 1)]; ag.ilkel("grup", L=G_, puan=45.)
    for s_ in (-1, 1):                                              # iki eğik kapak kiremidi
        for i in range(2):
            zz = z+(i-.5)*.27; o = np.array([x+s_*.255, y1-.075, zz]); T = np.array([-s_*.78, .62, 0]); T /= np.linalg.norm(T); c = Cer(o-np.array([0, 0, 1.])*0, np.cross(T, (0, 0, 1.))*0+np.array([0, 0, 1. if s_ > 0 else -1.])*-1, T); P = []
            for v, q in ((0, .135), (.40, .120)):
                for a in np.linspace(0, math.pi, 6): P.append((-q*math.cos(a), v, .085*math.sin(a)))
            for v, q in ((0, .115), (.40, .10)):
                for a in np.linspace(0, math.pi, 6): P.append((-q*math.cos(a), v, .085*math.sin(a)-.018))
            P = np.array(P); F = [(j, j+1, 7+j, 6+j) for j in range(5)]+[(12+j, 18+j, 19+j, 13+j) for j in range(5)]+[(j, 12+j, 13+j, j+1) for j in range(5)]; W = c(P); ag.ekle(W[:12], F[:5], P[:12, :2]/2, KIREMIT, e.pkir, .55+.05*i, .1); ag.ekle(W, F[5:], P[:, :2]/2, KIREMIT, e.pkir, .42, .3)
def sundurma(ag, e, r):
    (bx, by, bz), (mx, my, mz) = e.sundurma; x0, x1, y1, z0, z1 = mx-bx/2, mx+bx/2, my+by/2, mz-bz/2, mz+bz/2; n = 9; X = np.linspace(x0, x1, n+1)
    for i in range(n): o = rs(r, -.025, .03); kiris(ag, ((X[i]+X[i+1])/2, y1-.018+rs(r, -.004, 0), z0), ((X[i]+X[i+1])/2, y1-.018, z1+o), X[1]-X[0]-.010, .034, r, kaba=True, uc=(0, 1), kat=TAHTA, pal=e.pah, ton=.52+rs(r, -.12, .12), kir=.05, ham=.002)
    for z in (z0+.05, z1-.12): kiris(ag, (x0+.02, y1-.095, z), (x1-.02, y1-.095, z), .10, .12, r, pah=.016, seg=2, egri=.006, kat=KIRIS, ton=.5, kir=.05)
    for x in (x0+.16, x1-.16): blok(ag, DUNYA, (x-.075, x+.075), (y1-1.06, y1-.89), (z0-.03, z0+.085), r, pah=.018, kat=AK["kirec_c"], ton=.52, kir=.12, yok="n-"); kiris(ag, (x, y1-.93, z0+.02), (x, y1-.17, z1-.24), .085, .095, r, yukari=(0, 1, 1), pah=.014, seg=2, egri=.010, uc=(0, 0), kat=KIRIS, ton=.5, kir=.06); kiris(ag, (x, y1-.155, z0), (x, y1-.155, z1-.05), .09, .09, r, pah=.014, uc=(0, 1), kat=KIRIS, ton=.47, kir=.06)
def sandik(ag, k, r, pal):
    (bx, by, bz), (mx, my, mz) = k; c = Cer((mx, 0, mz), (1, 0, 0)); u, n = (-bx/2, bx/2), (-bz/2, bz/2); Y = .05+(by-.10)*np.array([0., .23, .52, .74, 1.]); kr = lambda W: np.clip(.10+.62*np.clip(1-np.atleast_2d(W)[:, 1]/.34, 0, 1)**1.2+.30*np.clip(gur(np.atleast_2d(W), 2.2, 33), -.2, 1)+.22*np.clip((np.atleast_2d(W)[:, 1]-by+.16)/.16, 0, 1), .06, .80)      # dip çamuru, el kiri
    with ag.sus(): blok(ag, c, (u[0]+.034, u[1]-.034), (.02, by-.02), (n[0]+.034, n[1]-.034), r, pah=.002, kat=TAHTA, pal=KARA, ton=.4, kir=.6, yok="v- v+ u-e")
    for i in range(4):
        for a, b_ in ((u, (n[1]-.03, n[1]-.012)), (u, (n[0]+.012, n[0]+.03))): blok(ag, c, (a[0]+.03, a[1]-.03), (Y[i]+rs(r, .002, .009), Y[i+1]-rs(r, .002, .007)), b_, r, pah=.006, kat=TAHTA, pal=pal, ton=.5+rs(r, -.22, .20), kir=kr, yok="u- u+ "+("n-" if b_[0] > 0 else "n+"))
        for s_ in (-1, 1): blok(ag, c, (s_*(bx/2-.012), s_*(bx/2-.03)) if s_ < 0 else (bx/2-.03, bx/2-.012), (Y[i]+.003, Y[i+1]-.003), (n[0]+.03, n[1]-.03), r, pah=.006, kat=TAHTA, pal=pal, ton=.5+rs(r, -.22, .20), kir=kr, boy="n", yok="n- n+ "+("u-" if s_ > 0 else "u+"))
    for x in u:
        for z in n: s_, t = np.sign(x), np.sign(z); blok(ag, c, tuple(sorted((x, x-s_*.075))), (0, by-.04), tuple(sorted((z, z-t*.075))), r, pah=.012, kat=KIRIS, ton=.44+rs(r, -.08, .08), kir=kr, boy="v", yok="v- v+")
    X = np.linspace(u[0]-0., u[1], 5)
    for i in range(4): blok(ag, c, (X[i]+.003, X[i+1]-.003), (by-.045, by+rs(r, -.010, .003)), n, r, pah=.008, kat=TAHTA, pal=pal, ton=.55+rs(r, -.2, .16), kir=lambda W: np.clip(.10+.34*np.clip(gur(np.atleast_2d(W), 1.7, 35), -.2, 1), .03, .6), boy="n", yok="v-")
    kiris(ag, c((u[0]+.07, .10, n[1]-.004)), c((u[1]-.07, by-.10, n[1]-.004)), .020, .070, r, yukari=c.V, kaba=True, uc=(0, 0), kat=TAHTA, pal=pal, ton=.40, kir=kr)      # ön yüzün çapraz kuşağı
def dukkan(ag, c, a, e, r, kir):
    """dükkân ağzı: 0,55 derin göz, raflar ve kaplar, kalın tezgâh, duvardan payandalı çizgili bez tente (yere direk inmez)"""
    u0, u1, v1 = a.uo-a.en/2, a.uo+a.en/2, a.v0+a.dik; d = .55; k_ = lambda W: np.full(len(W), .12); ag.etk = "dükkân"
    z_ = None
    for s_ in (-1, 1): z_ = sove_dik(ag, c, *((u0-a.sv+.012, u0) if s_ < 0 else (u1, u1+a.sv-.012)), 0., v1, -s_, r, kir=kir, ic=-.24, uzengi=0., z=z_)
    kiris(ag, c((u0-a.sv-.02, v1+.12, -.09)), c((u1+a.sv+.02, v1+.12, -.09)), .26, .24, r, pah=.022, seg=3, egri=.008, kat=KIRIS, ton=.5, kir=.06)
    for K, n_ in (((u0, 0, -d), (u1, 0, -d), (u1, v1+.02, -d), (u0, v1+.02, -d)), 7), (((u0, 0, 0.), (u0, 0, -d), (u0, v1+.02, -d), (u0, v1+.02, 0.)), 2), (((u1, 0, -d), (u1, 0, 0.), (u1, v1+.02, 0.), (u1, v1+.02, -d)), 2):
        P = np.array(K, float); P[:, 0] += np.where(P[:, 0] < (u0+u1)/2, -.006, .006); m = 3; A = np.array([(P[0]*(1-i/n_)+P[1]*i/n_)*(1-j/m)+(P[3]*(1-i/n_)+P[2]*i/n_)*j/m for j in range(m+1) for i in range(n_+1)]); W = c(A); d1, d2 = P[1]-P[0], P[3]-P[0]; ag.ilkel("yuz", c(np.where((P[:, 2:] > -.01) & (np.arange(3) == 0), P+[(-.06 if P[0, 0] < (u0+u1)/2 else .06), 0, 0], P)), kat=SIVA, pal=e.palt, ton=.43, kir=.18, zor=True); ag.ekle(W, [(j*(n_+1)+i, j*(n_+1)+i+1, (j+1)*(n_+1)+i+1, (j+1)*(n_+1)+i) for j in range(m) for i in range(n_)], np.stack([A@d1/np.linalg.norm(d1), A@d2/np.linalg.norm(d2)], 1)/2, SIVA, e.palt, .44, .18)
    P = np.array([(u0, v1+.005, 0.), (u1, v1+.005, 0.), (u1, v1+.005, -d), (u0, v1+.005, -d)]); W = c(P); ag.ekle(W, [(0, 1, 2, 3)], P[:, [0, 2]]/2, TAHTA, e.pah, .4, .2, N=np.tile([0, -1., 0], (4, 1)))
    P = np.array([(u0, .02, 0.), (u1, .02, 0.), (u1, .02, -d), (u0, .02, -d)]); ag.ekle(c(P), [(0, 1, 2, 3)], P[:, [0, 2]]/2, AK["doseme_b"], 0, .4, .3, N=np.tile([0, 1., 0], (4, 1)))
    cesit = int(e.p["tohum"]) % 3; rk = [(AK["kerpic"], 0), (AK["tugla_b"], 0), (AK["hasir"], 0), (AK["kerpic"], 0), (AK["hasir"], 0), (AK["tugla_b"], 0)]; ag.ilkel("grup", L=[dict(P=c(np.array([(p, y+.02, -d+.14), (p+w, y+.02, -d+.14), (p+w, y+.02+h, -d+.14), (p, y+.02+h, -d+.14)])), kat=k_t, pal=p_l, ton=.40, kir=.50) for i, (k_t, p_l) in enumerate(rk) for y, p, w, h in [((1.18, 1.58)[i % 2], u0+.18+(u1-u0-.7)*(i+.4*(i % 2))/6, (.16, .24)[i % 3 == 1], (.22, .12)[i % 3 == 1])]], puan=47.)
    for y in (1.18, 1.58):                                           # raflar + kap kacak, somun, top kumaş
        kiris(ag, c((u0+.01, y, -d+.13)), c((u1-.01, y, -d+.13)), .24, .035, r, pah=.006, uc=(0, 0), kat=TAHTA, pal=e.pah, ton=.52, kaba=True, ham=.002); x = u0+.16
        while x < u1-.16:
            t = r.random(); o = c((x, y+.018, -d+.14)).reshape(3); w = .10
            if t < (.86, .22, .30)[cesit]: h = rs(r, .13, .29); testi(ag, o, h*rs(r, .30, .44), h, r); w = .115
            elif t < (.90, .92, .42)[cesit]:                        # katlanmış bez yığını: çoğu boyasız, arada bir boyalı
                w = .13; y_ = -.018
                for i in range(int(r.integers(2, 5))): hb = rs(r, .034, .058); wb = w*rs(r, .80, 1.); blok(ag, Cer(o+c.U*rs(r, -.012, .012), c.U, c.V), (-wb, wb), (y_, y_+hb+.010), (-.10, .10-rs(r, 0, .02)), r, pah=.020, kat=KUMAS, pal=PAL["kumas_"+str(int(r.choice([1, 1, 2, 2, 2, 3, 3, 4, 5, 6])))], ton=rs(r, .18, .52), kir=.30, yok="v- n-"); y_ += hb
            else: w = .14; sepet(ag, o, .115, .12, r, 1)
            x += 2*w+(rs(r, .02, .08) if r.random() < .5 else rs(r, .25, .55))
    (bx, by, bz), (mx, my, mz) = e.tezgah; q = Cer((mx, 0, mz), (1, 0, 0)); ag.etk = "tezgâh"; n = max(4, round(bx/.62)); X = np.linspace(-bx/2+.03, bx/2-.03, n+1)
    if e.b in (0, 4):                                                # taş ayaklı tezgâh
        fr = Cer((mx-bx/2, 0, mz+bz/2-.02), (1, 0, 0)); harc_yuz(ag, fr, dikd(.02, bx-.02, 0, by-.07), [], r, kir=kir); duvar_tas(ag, fr, 4 if e.b == 4 else 0, dikd(0, bx, 0, by-.07), [], (1.7, 0.), lambda i, j: 0, r, 1, (5, 4, .8, 1), kir)
        for s_ in (-1, 1): blok(ag, q, tuple(sorted((s_*(bx/2-.005), s_*(bx/2-.30)))), (0, by-.07), (-bz/2, bz/2-.03), r, pah=.02, kat=AK["kirec_c"], ton=.5, kir=kir, yok="v- v+ n-")
    else:
        for i in range(n): blok(ag, q, (X[i]+.004, X[i+1]-.004), (.06, by-.050), (bz/2-.07, bz/2-.035+rs(r, -.003, .003)), r, pah=.008, kat=TAHTA, pal=e.pah, ton=.60+rs(r, -.14, .14), kir=kir, yok="n- v- v+", boy="v")
        for x in np.linspace(-bx/2+.05, bx/2-.05, 4): blok(ag, q, (x-.05, x+.05), (0, by-.050), (bz/2-.05, bz/2-.004), r, pah=.012, kat=KIRIS, ton=.5, kir=kir, yok="n- v- v+", boy="v")
        for s_ in (-1, 1):                                          # yanı üç kalas ve iki kuşak: tek levha hâliyle kutu gibi duruyordu
            G = np.linspace(-bz/2-.10, bz/2-.05, 4); yk_ = "v- v+ n- n+ "+("u-" if s_ > 0 else "u+")
            for i in range(3): blok(ag, q, tuple(sorted((s_*(bx/2-.022+rs(r, -.003, .003)), s_*(bx/2-.05)))), (.05, by-.055), (G[i]+.001, G[i+1]-.001), r, pah=.008, kat=TAHTA, pal=e.pah, ton=.58+rs(r, -.12, .12), kir=kir, yok=yk_, boy="v")
            P = np.array([(s_*(bx/2-.040), y_, z_) for y_, z_ in ((.05, -bz/2-.08), (.05, bz/2-.06), (by-.06, bz/2-.06), (by-.06, -bz/2-.08))]); ag.ekle(q(P), [(0, 1, 2, 3)], P[:, [2, 1]]/2, TAHTA, e.pah, .10, .75, N=np.tile([s_, 0, 0.], (4, 1)))      # kalas arasından öbür yan görünmesin
            for y in (.17, by-.20): blok(ag, q, tuple(sorted((s_*(bx/2+.004), s_*(bx/2-.030)))), (y-.045, y+.045), (-bz/2+.02, bz/2-.02), r, pah=.010, kat=KIRIS, ton=.5, kir=kir, yok="n- "+("u-" if s_ > 0 else "u+"))
        blok(ag, q, (-bx/2+.02, bx/2-.02), (.02, .11), (bz/2-.05, bz/2-.012), r, pah=.01, kat=KIRIS, ton=.46, kir=kir, yok="n-")
    Z = np.linspace(-bz/2, bz/2, 4)
    for i in range(3): blok(ag, q, (-bx/2, bx/2), (by-.07, by-rs(r, 0, .004)), (Z[i]+.003, Z[i+1]-.003), r, pah=.010, kat=TAHTA, pal=e.pah, ton=.56+rs(r, -.08, .08), kir=.04, yok="v-" if i in (0, 2) else "v- n- n+")
    P = q(np.array([(-bx/2+.02, by-.066, -bz/2+.02), (bx/2-.02, by-.066, -bz/2+.02), (bx/2-.02, by-.066, bz/2-.03), (-bx/2+.02, by-.066, bz/2-.03)])); ag.ekle(P[::-1], [(0, 1, 2, 3)], P[:, [0, 2]]/2, TAHTA, e.pah, .2, .6, N=np.tile([0, 1., 0], (4, 1)))      # tahta aralarının altı
    ag.etk = "örtü"; w_ = bx*rs(r, .34, .44); u_ = (-1 if r.random() < .5 else 1)*(bx/2-w_/2-.16); n_ = 10; X = np.linspace(-w_/2, w_/2, n_+1); fz = rs(r, 0, 6.); bo = .40+.05*np.sin(X*5.2+fz)+.03*np.sin(X*13.+fz)          # tezgâhtan sarkan bez: kıvrımlı, eteği düzensiz
    kv = .016+.015*np.sin(X*17.+fz)+.006*np.sin(X*39.+fz); dk_ = .5+.32*np.cos(X*17.+fz); R_ = [(np.full(n_+1, by+.007), np.full(n_+1, bz/2-.30), dk_*0+.62), (np.full(n_+1, by+.009), bz/2+.004+kv*.2, dk_*0+.62), (np.full(n_+1, by-.035), bz/2+.012+kv*.5, dk_), (by-bo*.55, bz/2+.008+kv*.9, dk_), (by-bo+.045, bz/2+.006+kv*1.2, dk_), (by-bo, bz/2+.005+kv*1.25, dk_-.1)]
    P = np.array([(u_+x*(1+.03*j/5), y[i], z[i]) for j, (y, z, _) in enumerate(R_) for i, x in enumerate(X)]); m_ = n_+1; su = np.concatenate([[0], np.cumsum([.30, .05, .22, .17, .045])]); UV = np.array([(x, su[j]) for j in range(6) for x in X])/2; tn = np.clip(np.concatenate([t for _, _, t in R_]), .1, .95); F = [(j*m_+i, (j+1)*m_+i, (j+1)*m_+i+1, j*m_+i+1) for j in range(5) for i in range(n_)]
    zem, ser = int(r.choice([PAL["kumas_1"], PAL["kumas_2"]])), int(r.choice([PAL["kumas_4"], PAL["kumas_6"], PAL["kumas_5"]])); ag.ekle(q(P), [f for k, f in enumerate(F) if k < 4*n_], UV, KUMAS, zem, tn, .10); ag.ekle(q(P), [f for k, f in enumerate(F) if k >= 4*n_], UV, KUMAS, ser, tn, .16)
    g_ = lambda j, x: (u_+x, np.interp(x, X, R_[j][0]), np.interp(x, X, R_[j][1])); ag.ilkel("yuz", q(np.array([g_(4, X[0]), g_(4, X[-1]), g_(2, X[-1]), g_(2, X[0])])), kat=KUMAS, pal=zem, ton=.5, kir=.10, zor=True)
    ag.etk = "mal"; x = -bx/2+.30                                      # tezgâh üstü: çarpışmadan en çok 14 cm taşar
    while x < bx/2-.25:
        o = np.array([mx+x, by, mz+rs(r, -.08, .10)]); t = r.random()
        if t < (.75, .35, .15)[cesit]: canak(ag, o, rs(r, .13, .17), .075, r, [AK["toprak"], AK["tugla_a"], AK["hasir"], AK["kerpic"]][int(r.integers(4))])
        elif t < (.80, .55, .70)[cesit]:
            for i in range(3): u_ = i*2.09+fz; somun(ag, o+np.array([math.cos(u_)*.10*(i < 2), .0 if i < 2 else .052, math.sin(u_)*.09*(i < 2)]), .098, r)
        else: sepet(ag, o, .15, .10, r)
        x += rs(r, .50, .85)
    ag.etk = "tente"; (bx, by, bz), (mx, my, mz) = e.tente; x0, x1, yu, z0, z1 = mx-bx/2, mx+bx/2, my+by/2, mz-bz/2, mz+bz/2
    kiris(ag, (x0+.02, yu-.075, z0+.05), (x1-.02, yu-.075, z0+.05), .09, .10, r, pah=.014, seg=2, egri=.006, kat=KIRIS, ton=.5, kir=.05); kiris(ag, (x0+.02, yu-.065, z1-.05), (x1-.02, yu-.065, z1-.05), .075, .085, r, pah=.014, seg=3, egri=.012, kat=KIRIS, ton=.52, kir=.05); m = 4
    for x in np.linspace(x0+.10, x1-.10, m): kiris(ag, (x, yu-.108, z0), (x, yu-.100, z1-.06), .055, .060, r, pah=.010, uc=(0, 0), kat=KIRIS, ton=.5, kir=.05)
    for x in (x0+.06, x1-.06): kiris(ag, (x, yu-.66, z0+.02), (x, yu-.10, z1-.34), .062, .070, r, yukari=(0, 1, 1), pah=.014, seg=2, egri=.012, uc=(0, 0), kat=KIRIS, ton=.5, kir=.06); blok(ag, DUNYA, (x-.058, x+.058), (yu-.80, yu-.63), (z0-.03, z0+.08), r, pah=.016, kat=AK["kirec_c"], ton=.5, kir=.1, yok="n-")
    ns = max(6, round(bx/.42)); X = np.linspace(x0, x1, ns+1); tk_ = []; T = np.array([0., .55, 1.]); rk = [PAL["kumas_1"], int(r.choice([PAL["kumas_2"], PAL["kumas_2"], PAL["kumas_5"]]))]
    f = lambda x, t: yu-.004-.050*math.sin(math.pi*t)**1.2*(.65+.35*math.sin((x-x0)*(m-1)/(bx-.2)*math.pi)**2)
    et = lambda x: .165+.012*math.sin(x*3.1+x0)+.007*math.sin(x*8.3)
    for i in range(ns):
        xa, xb = X[i], X[i+1]; ton = .5+rs(r, -.05, .05); mu = (xa+xb)/2; E = [xa, mu, xb]; P = np.array([(x, f(x, t), z0+.01+(z1-z0-.01)*t) for t in T for x in E]); G = [(j*3+k, (j+1)*3+k, (j+1)*3+k+1, j*3+k+1) for j in range(2) for k in range(2)]; uv = np.stack([P[:, 2]/2, P[:, 0]/2], 1); ag.ekle(P, G, uv, KUMAS, rk[i % 2], ton, .05); ag.ekle(P-[0, .010, 0], [g[::-1] for g in G], uv, KUMAS, rk[i % 2], ton-.05, .08); tk_ += [dict(P=q, kat=KUMAS, pal=rk[i % 2], ton=ton, kir=.05) for q in (P[[0, 6, 8, 2]], np.array([(xa, yu-.20, z1+.01), (xb, yu-.20, z1+.01), (xb, yu-.004, z1+.004), (xa, yu-.004, z1+.004)]))]
        P = np.array([(x, yu-.004-y, z1+.004+.012*math.sin(x*9)*y/.2) for x, y in ((xa, 0), (xa, et(xa)), (mu, et(mu)), (xb, et(xb)), (xb, 0))]); ag.ekle(P, [(0, k, k+1) for k in range(1, 4)], P[:, [1, 0]]/2, KUMAS, rk[i % 2], ton, .10, N=np.tile([0, 0, 1.], (5, 1))); ag.ekle(P-[0, 0, .010], [(0, k+1, k) for k in range(1, 4)], P[:, [1, 0]]/2, KUMAS, rk[i % 2], ton-.06, .14, N=np.tile([0, 0, -1.], (5, 1)))      # etek düz kesik, hafif dalgalı (dilimli etek geç dönem çarşısı gibi okunuyordu)
    ag.ilkel("grup", L=tk_, puan=61.)
def _donel_n(pr, A):
    """dönel kabın yuvarlak yüzeyi: kesitin dik yönü, halka boyunca döner"""
    q = np.asarray(pr, float); t = np.diff(q, axis=0); t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9); t = np.concatenate([t[:1], (t[:-1]+t[1:]), t[-1:]]); n = np.stack([t[:, 1], -t[:, 0]], 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); return np.array([(a*math.cos(x), b, a*math.sin(x)) for a, b in n for x in A])
def donel(ag, o, pr, n, r, kat, pal=0, ton=.5, kir=.05, keskin=False):
    """dönel kap: pr [(yarıçap, yükseklik)] dıştan içe"""
    A = np.arange(n+1)/n*2*np.pi; P = np.array([(o[0]+q*math.cos(t), o[1]+y, o[2]+q*math.sin(t)) for q, y in pr for t in A]); m = n+1; ag.ekle(P, [(j*m+i, (j+1)*m+i, (j+1)*m+i+1, j*m+i+1) for j in range(len(pr)-1) for i in range(n)], np.stack([np.tile(A, len(pr))*pr[0][0]/2, np.repeat(np.cumsum([0]+[math.hypot(a[0]-b[0], a[1]-b[1]) for a, b in zip(pr, pr[1:])]), m)/2], 1)+r.random(2), kat, pal, ton, kir, N=None if keskin else _donel_n(pr, A))
def testi(ag, o, R, h, r): donel(ag, o, [(R*.50, 0), (R*.92, h*.27), (R*.94, h*.50), (R*.44, h*.82), (R*.56, h), (R*.36, h*.93)], 6, r, *[(AK["tugla_b"], 0), (AK["tugla_a"], 0), (AK["kerpic"], 0), (AK["siva_c"], PAL["kepenk_1"]), (AK["siva_c"], PAL["fetih_siva_6"])][int(r.choice([0, 0, 0, 1, 2, 2, 3, 4]))], rs(r, .3, .60), .14)
def canak(ag, o, R, h, r, mal):
    donel(ag, o, [(R*.5, 0), (R*.86, h*.6), (R, h), (R*.93, h)], 10, r, AK["tugla_b"], 0, rs(r, .4, .6)); A = np.arange(10)/10*2*np.pi; P = np.array([(o[0]+R*.93*math.cos(t), o[1]+h*.92, o[2]+R*.93*math.sin(t)) for t in A]+[(o[0]+R*.4*math.cos(t+.3), o[1]+h*1.45, o[2]+R*.4*math.sin(t+.3)) for t in A[::2]]+[(o[0], o[1]+h*1.62, o[2])]); F = []
    for i in range(5): a, b, c_ = 2*i, (2*i+1) % 10, (2*i+2) % 10; F += [(10+i, b, a), (10+i, 10+(i+1) % 5, b), (10+(i+1) % 5, c_, b), (15, 10+(i+1) % 5, 10+i)]
    ag.ekle(P, F, P[:, [0, 2]]/2, mal, 0, .62)
def somun(ag, o, R, r): donel(ag, o, [(R*.94, 0), (R*.96, R*.40), (R*.62, R*.74), (.004, R*.86)], 5 if R > .07 else 4, r, AK["siva_c"], PAL["fetih_siva_6"], rs(r, .50, .72), .12)
def sepet(ag, o, R, h, r, dolu=3):
    donel(ag, o, [(R*.78, 0), (R, h), (R*.90, h), (R*.86, h*.7)], 7, r, AK["hasir"], 0, rs(r, .4, .6))
    if dolu == 1: somun(ag, np.array(o)+[0, h*.55, 0], R*.84, r); return
    for i in range(3): t = i*2.09+.4; q = R*.36; somun(ag, np.array(o)+[math.cos(t)*q, h*(.58+.14*(i == 2)), math.sin(t)*q], R*.54, r)
def ek_golge(e):
    """cephedeki ince öğelerin gölge kutuları: denizlik, açık kepenk, direk, kat kirişi. Görünen yüzün 1–1,5 cm içinde kalır"""
    P, F = [], []
    def kut(c, u, v, n):
        i = len(P); K = np.array([(a, b, d) for d in n for a, b in ((u[0], v[0]), (u[1], v[0]), (u[1], v[1]), (u[0], v[1]))], float); P.extend(c(K).tolist()); F.extend([(i+a, i+b, i+d) for q in ((4, 5, 6, 7), (1, 0, 3, 2), (5, 1, 2, 6), (0, 4, 7, 3), (7, 6, 2, 3), (0, 1, 5, 4)) for a, b, d in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))])
    for ac, z in ((e.alt_ac, e.za), (e.ust_ac, e.zu)):
        c = Cer((e.x0, 0, z), (1, 0, 0))
        for a in ac:
            if a.tur == "pencere": kut(c, (a.uo-a.en/2-a.sv*.75-.018, a.uo+a.en/2+a.sv*.75+.018), (a.v0-a.alt+.018, a.v0-.012), (-.09, .070))
            for q, en, boy in getattr(a, "kg", ()): kut(q, (.012, en-.012), (.012, boy-.012), (.010, .020))
    for y in getattr(e, "direk", ()): t = math.radians(55); d = np.array([0, math.cos(t), math.sin(t)]); kut(Cer(y, (1, 0, 0), d), (-.012, .012), (-1.02, 1.09), (-.012, .012))
    if getattr(e, "hal", "") in ("isli", "yanik"): kut(Cer((e.x0, 3., 3.), (1, 0, 0)), (.0, e.L), (-.060, .060), (-.09, .055))
    return P, F
def g_ag(e):
    """gölge gövdesi: çarpışma düzleminin 5 cm gerisinde gövde, çıkma, çatı, sundurma/tente; açıklıklar gerçek oyuk"""
    P, F = [], []; g = .08; g0, g1 = [0. if getattr(e, 'kom', {}).get(s_) is not None else g for s_ in (-1, 1)]
    def dort(q): i = len(P); P.extend([tuple(x) for x in q]); F.append((i, i+1, i+2)); F.append((i, i+2, i+3))
    def kut(a, b):
        x0, y0, z0 = a; x1, y1, z1 = b; dort([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]); dort([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)]); dort([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)]); dort([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)]); dort([(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)]); dort([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)])
    def yuz(z, y0, y1, ac):
        """cephe: dikdörtgen açıklıklı düz yüz + 0,30 oyuk"""
        x0, x1 = e.x0+g0, e.x1-g1; X = sorted({x0, x1, *[a.uo+e.x0-a.en/2-g for a in ac], *[a.uo+e.x0+a.en/2+g for a in ac]}); R = [(a.uo+e.x0-a.en/2-g, a.uo+e.x0+a.en/2+g, max(y0, a.v0-g), a.v0+a.dik+(a.en*.40 if a.kemer else 0)+g, .56 if a.tur == "dukkan" else .32) for a in ac]
        for p, q in zip(X, X[1:]):
            m = (p+q)/2; d = [w for w in R if w[0] < m < w[1]]
            if not d: dort([(p, y0, z), (q, y0, z), (q, y1, z), (p, y1, z)]); continue
            w = d[0]; 
            if w[2] > y0+.02: dort([(p, y0, z), (q, y0, z), (q, w[2], z), (p, w[2], z)])
            dort([(p, w[3], z), (q, w[3], z), (q, y1, z), (p, y1, z)]); h = z-w[4]; dort([(p, w[2], h), (q, w[2], h), (q, w[3], h), (p, w[3], h)]); dort([(p, w[2], z), (p, w[2], h), (p, w[3], h), (p, w[3], z)]); dort([(q, w[2], h), (q, w[2], z), (q, w[3], z), (q, w[3], h)]); dort([(p, w[3], h), (q, w[3], h), (q, w[3], z), (p, w[3], z)]); dort([(p, w[2], z), (q, w[2], z), (q, w[2], h), (p, w[2], h)])
    x0, x1, za, zu, zb, gf, H = e.x0+g0, e.x1-g1, e.za-g, e.zu-g, e.zb+g, e.gf, e.H; yuz(za, 0, gf, e.alt_ac)
    if e.over: yuz(zu, gf+.02, H, e.ust_ac); dort([(x0, gf+.02, za), (x1, gf+.02, za), (x1, gf+.02, zu), (x0, gf+.02, zu)])
    else: yuz(za, gf, H, e.ust_ac)
    dort([(x1, 0, zb), (x0, 0, zb), (x0, H, zb), (x1, H, zb)]); ys = H+EGIM_YUK-.06
    for x, s_ in ((x1, 1), (x0, -1)):
        for q in ([(x, 0, za), (x, 0, zb), (x, H, zb), (x, H, za)], [(x, gf, zu), (x, gf, za), (x, H, za), (x, H, zu)], [(x, H, zu), (x, H, zb), (x, ys, e.zs), (x, ys, e.zs)]): dort(q if s_ > 0 else q[::-1])
    t = SACAK-.02; y0 = H-t*e.eg-.05                              # çatı levhası (iki yüzlü: üst + saçak altı)
    for z, k in ((e.zu+t, 1), (e.zb-t, -1)):
        q = [(e.x0, y0, z), (e.x1, y0, z), (e.x1, ys, e.zs), (e.x0, ys, e.zs)]; q = q if k > 0 else [q[1], q[0], q[3], q[2]]; dort(q); dort([(a, b-.07, c_) for a, b, c_ in q][::-1]); dort([(q[1][0], q[1][1], q[1][2]), (q[0][0], q[0][1], q[0][2]), (q[0][0], q[0][1]-.07, q[0][2]), (q[1][0], q[1][1]-.07, q[1][2])][::1])
    if e.tente: b, m = e.tente; kut([m[0]-b[0]/2+.03, m[1]+b[1]/2-.135, m[2]-b[2]/2+.02], [m[0]+b[0]/2-.03, m[1]+b[1]/2-.095, m[2]+b[2]/2-.05])      # bez ortada 5 cm sarkar
    for k, pay in ((e.sundurma, .02), (e.sandik, .05), (e.tezgah, .09)):              # tahtaların ardında kalır: önde durursa yüzü benek benek gölgeler
        if k: b, m = k; kut([m[i]-b[i]/2+pay for i in range(3)], [m[i]+b[i]/2-(pay if i != 1 else min(pay, .05)) for i in range(3)])
    A, B = ek_golge(e); i0 = len(P); P += [tuple(q) for q in A]; F += [tuple(i0+k_ for k_ in f) for f in B]
    if e.p["baca"]: x = e.x0+e.L*.72; z = e.zs-.95; kut((x-.25, H+.6, z-.23), (x+.25, H+EGIM_YUK+.62, z+.23))
    P, F = np.array(P, float), np.array(F); k = np.linalg.norm(np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]), axis=1) > 1e-6; F = F[k]; n = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]); n /= np.linalg.norm(n, axis=1, keepdims=True); Q = P[F].reshape(-1, 3); m = len(Q)
    return {"P": Q, "N": np.repeat(n, 3, 0), "U": np.zeros((m, 2)), "U2": np.zeros((m, 2)), "K": np.full((m, 2), .5), "O": np.zeros((m, 4)), "I": np.arange(m).reshape(-1, 3)}
def ahsap_taban(d, r, g):
    """dışa bakan ahşap ve demir: karşı cepheden seken ışık tek sekmeli pişirmede yok; gök ve yer payına taban (P6 ölçümü: kapı ve kepenk simsiyah kalıyordu)"""
    m = np.isin(d["O"][:, 0].astype(int), (14, 15, 21)) & (np.abs(d["P"][:, 2]) > 2.4); return np.where(m, np.maximum(r, .28+.4*np.minimum(r, .2)), r), np.where(m, np.maximum(g, .36+.4*np.minimum(g, .2)), g)
# geniş sıva: siva_c'nin saman kırığı ve mala izi (10 düz kalıyor, harç 3–5 cm'lik tümseklerle duvarı pütürlü gösteriyordu). (katman, palet, ton çarpanı); cephe boyası sokakta yan yana iki evde aynı düşmez
SIVA_ES = {**{p: (12, p, 1.) for p in range(5, 14)}, 35: (12, 35, 1.), 36: (12, 36, .92), 37: (12, 37, 1.), 38: (12, 36, 1.), 39: (12, 33, 1.12), 40: (12, 35, .97), 28: (12, 28, 1.)}      # 40 (hardal) güneşte fazla doygundu
def kir_tavan(d):
    """isli olmayan taşta kir ≤ 0,30 (BULUT_KOK ölçümü); is ağız üstünde ve duvar başında kalır"""
    b = d["K"][:, 0]; y = d["P"][:, 1]; w = np.isin(d["O"][:, 0].astype(int), (10, 11, 12))*np.clip((1.30-y)/.40, 0, 1); d["K"][:, 1] = np.clip(d["K"][:, 1]-.42*w*np.minimum(b, .8), 0, 1); b = d["K"][:, 0] = b*(1-w*.94)      # sıvanın dip kiri ton kanalında: orta kir orada saç teli gibi yırtılıyordu
    m = np.isin(d["O"][:, 0].astype(int), (0, 1, 2, 3, 4, 7, 8, 9, 31)); d["K"][:, 0] = np.where(m & (b > .30), .30+np.clip((b-.55)/.45, 0, 1)*.60, b)
    kt, pl = d["O"][:, 0].astype(int), d["O"][:, 1].astype(int); sv = np.isin(kt, (10, 11, 12)) | ((kt == 31) & (pl >= 5) & (pl <= 40))
    for p, (k_, p_, c_) in SIVA_ES.items(): w = sv & (pl == p); d["O"][w & (kt != 31), 0] = k_; d["O"][w, 1] = p_; d["K"][w, 1] = np.clip((.8+.4*d["K"][w, 1])*c_*2.5-2., 0, 1)
ss_ = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((np.asarray(x, float)-a)/(b-a), 0, 1))
def kir_bant(d, e, y0):
    """kirin nedeni (ATILIM_P4 4. iş): saçak altındaki ilk 40–60 cm ve yere yakın 60–80 cm, sıvada. Koyuluk kir kanalında (0,5 → yüzün 0,70'i, 0,65 → 0,60'ı); kenarını gölgelendirici akıntıyla yırtar. y0: bükülmeden önceki yükseklik"""
    P, N = d["P"].astype(float), d["N"]; h = e.L/2; x, z = P[:, 0], P[:, 2]; m = siva_mi(d["O"]) | ((d["O"][:, 0] == 31) & np.isin(d["O"][:, 1].astype(int), (*range(5, 14), 35, 36, 37, 38, 39, 40))); on, ya = m & (N[:, 2] > .5) & (z > e.za-.12), m & (abs(N[:, 0]) > .5) & (abs(x) > h-.12); hal = getattr(e, "hal", "saglam"); u = np.where(on, x, z); g1, g2_ = gur(np.stack([u, 0*u, 0*u+3], 1), 1.1, 51), gur(np.stack([u, 0*u, 0*u+7], 1), 3.1, 52); k = np.zeros(len(P))
    if hal == "saglam": q_ = d["K"][:, 0]; d["K"][:, 0] = np.where((on | ya) & m, q_*ss_(q_, .10, .42), q_)      # duvar ortasında nedensiz ince kir kalmaz (gölgelendirici onu dokuyla yırtıp lekeye çeviriyordu)
    if hal in ("saglam", "isli"):
        yt = np.where(on, e.H-.03, e.H-.15+e.eg*(e.yari-abs(z-e.zs))); k = np.where(on & (y0 > e.gf-.02*(e.over == 0)) & ((z > e.zu-.12) | (e.over == 0)) | ya, .64*np.clip(1-(yt-y0)/np.clip(.52+.16*g1+.10*g2_, .32, .72), 0, 1)**.8, 0.)
        if e.over: k = np.maximum(k, np.where(on & (z < e.zu-.12), .40*np.clip(1-(e.gf-y0)/np.clip(.34+.10*g1, .2, .5), 0, 1), 0.))
    k = np.maximum(k, np.where(on | ya, .56*np.clip(1-y0/np.clip(.70+.22*g1+.14*g2_, .40, 1.0), 0, 1)**.7, 0.)); d["K"][:, 0] = np.maximum(d["K"][:, 0], k)
def yaz_ag(yol, ag, isin=int(os.environ.get("ISIN", 96)), L=None, kom=(-1, 1), **k):
    eg, ek = getattr(ag, "eg", None), getattr(ag, "ek", None)
    d = ag.son(); kalk = getattr(ag, "kalk", 0.); d["P"][:, 1] += kalk      # sancak: başlangıcı bezin ortası; ışığı havadaki yerinde pişer, sonra geri iner
    if L: x = d["P"][:, 0]; d["P"][:, 0] = np.where((abs(x) < L/2+.06) & np.isin(np.sign(x), kom), np.clip(x, -L/2, L/2), x)                  # bitişik uç: birkaç mm'lik el oynaması bile yan düzlemi aşmaz
    d["P"][:, 1] = np.where((d["P"][:, 1] < 0) & (d["P"][:, 1] > -.02), 0., d["P"][:, 1])
    I_, P_ = d["I"], d["P"].astype("f4"); d["I"] = I_[np.linalg.norm(np.cross(P_[I_[:, 1]]-P_[I_[:, 0]], P_[I_[:, 2]]-P_[I_[:, 0]]), axis=1) > 3e-8]      # yere oturtulunca ezilen kıl üçgen
    y0 = d["P"][:, 1].astype(float).copy()
    if eg: d = eg.uygula(d); ek = (ek[0]+eg.fark(ek[0]), ek[1])
    kir_tavan(d)
    if eg: kir_bant(d, eg.e, y0)
    r, g, tr_ = isik.pisir(d, isin, ek); r, g = isik.oturt(d, r, g, tr_, isin)
    if getattr(ag, "oda", None) is not None:                         # karanlık oda: kapıdan giren ışığın ikinci sekmesi (tek sekmeli pişirme bunu görmez)
        a, b = ag.oda; m = ((d["P"] > a) & (d["P"] < b)).all(1); u = np.linalg.norm((d["P"]-ag.oda_kapi)*[1, .7, 1], axis=1); f = np.exp(-np.maximum(u-.35, 0)/1.25); r, g = np.where(m, np.maximum(r, .05+.17*f), r), np.where(m, np.maximum(g, .12+.40*f), g); m &= np.isin(d["O"][:, 0].astype(int), (5, 6, 14, 15, 21)); r, g = np.where(m, np.maximum(r, .16+.22*f), r), np.where(m, np.maximum(g, .26+.40*f), g)
    r, g = ahsap_taban(d, r, g); d["r"], d["g"] = r, g; d["P"][:, 1] -= kalk; return isik.yaz_i3d(yol, d, r, g, **k), d
def yaz_uzak(yol, ag, e, k0, but, **k):
    """k1: kayıttan sade ağ, ışığı k0'dan"""
    G, atl = uzak.k1(ag, e, but); d = G.son(); kir_tavan(d); kir_bant(d, e, d["P"][:, 1].astype(float)) if getattr(ag, "eg", None) else None; x = d["P"][:, 0]; kom = [s_ for s_ in (-1, 1) if getattr(e, 'kom', {}).get(s_) is not None]; d["P"][:, 0] = np.where((abs(x) < e.L/2+.06) & np.isin(np.sign(x), kom), np.clip(x, -e.L/2, e.L/2), x); d = ag.eg.uygula(d, False) if getattr(ag, "eg", None) else d; r, g = uzak.aktar(d, k0); b = isik.yaz_i3d(yol, d, r, g, **k); d["r"], d["g"] = r, g; yaz_k2(yol.replace("_k1.i3d", "_k2.i3d"), ag, e, d, 160 if but > 1000 else 120, **{**k, "kademe": 2}); return b, G, atl
def yaz_tas(cik, ad, ag):
    os.makedirs(f"{cik}/taslar", exist_ok=True); json.dump({"tas": ag.taslar}, open(f"{cik}/taslar/{ad}.json", "w"), separators=(",", ":"))
def yaz_k2(yol, ag, e, d1, but, **k):
    d, say, atl = uzak.k2(ag, e, but, d1); kir_tavan(d); x = d["P"][:, 0]; kom = [s_ for s_ in (-1, 1) if getattr(e, 'kom', {}).get(s_) is not None]; d["P"][:, 0] = np.where((abs(x) < e.L/2+.06) & np.isin(np.sign(x), kom), np.clip(x, -e.L/2, e.L/2), x); d = ag.eg.uygula(d, False) if getattr(ag, "eg", None) else d; b = isik.yaz_i3d(yol, d, d["r"], d["g"], **k); print("   k2", b["ucgen"], say, "atılan", atl); return b
PLAN = {k["anahtar"]: k for k in json.load(open(ORTAK+"/ev_plan_292.json"))["evler"]}
if __name__ == "__main__":
    A = sys.argv[1:]; A = [x["anahtar"] for x in json.load(open(ORTAK+"/deneme_sokagi.json"))["evler"]] if A == ["sokak"] else A; cik = os.environ.get("CIKTI", P4+"/cikti")
    for a in A:
        t = time.time(); e = hazirla(PLAN[a]); ad = "ev_"+a.replace("|", "_"); ag = ev_k0(e); eg = egri.hazir(ag, e, 16000, egri.GEV); b, d0 = yaz_ag(f"{cik}/{ad}_k0.i3d", ag, L=e.L, kom=[s_ for s_ in (-1, 1) if e.kom.get(s_) is not None], ad=ad, kademe=0); b1, G1, atl = yaz_uzak(f"{cik}/{ad}_k1.i3d", ag, e, d0, 900, ad=ad, kademe=1); yaz_tas(cik, ad, ag); g = egri.golge(g_ag(e), e, eg); isik.yaz_i3d(f"{cik}/{ad}_g.i3d", g, np.ones(len(g["P"])), np.ones(len(g["P"])), ad=ad, kademe="g"); print(ad, b["ucgen"], "alan", b["alan_m2"], "alt", b["alt"], "ust", b["ust"], "g", len(g["I"]), f"{time.time()-t:.1f}s"); print("   k1", b1["ucgen"], dict(sorted(G1.say.items(), key=lambda x: -x[1])), "atılan", atl)
