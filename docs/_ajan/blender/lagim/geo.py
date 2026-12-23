"""F3 lağım geometri çekirdeği: numpy ağları + Blender (bpy) Cycles ile köşeye pişen kapanma.
Eksen Godot'nunki: +Y yukarı, tünel −Z'ye gider, metre.
Köşe verisi: COLOR = (kapanma, pişmiş dolaylı pay, nem, kir) · UV = metre / döşeme boyu · UV2 = (katman, ton 0..1; 0,5 nötr)
  toprakta katman 0..2 arası kesirli: 0 kazma izli, 1 sıkı/ufalanmış, 2 çamur."""
import numpy as np, math
from doku import BOY, KATMAN
KN = {k: i for i, k in enumerate(KATMAN)}


# ------------------------------------------------------------------ gürültü
class Gur:
    """dönemsiz 3B değer gürültüsü (üç doğrusal, yumuşak), birkaç kat"""
    def __init__(s, tohum): s.t = np.random.default_rng(abs(int(tohum))).random((32, 32, 32)).astype(np.float32)*2-1
    def __call__(s, p, f=1.0, kat=1, dus=0.5):
        p = np.asarray(p, np.float64)*f; o = 0.; g = 1.; t = 0.
        for _ in range(kat):
            i = np.floor(p).astype(int); u = p-i; u = u*u*(3-2*u); r = 0.
            for a in (0, 1):
                for b in (0, 1):
                    for c in (0, 1):
                        r = r+s.t[(i[..., 0]+a) % 32, (i[..., 1]+b) % 32, (i[..., 2]+c) % 32]*(u[..., 0] if a else 1-u[..., 0])*(u[..., 1] if b else 1-u[..., 1])*(u[..., 2] if c else 1-u[..., 2])
            o = o+r*g; t += g; g *= dus; p = p*2.03+17.1
        return o/t


def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def birim(v): return v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
def don(eks, derece):
    a = math.radians(derece); c, s = math.cos(a), math.sin(a); x, y, z = birim(np.array(eks, float)); C = 1-c
    return np.array([[c+x*x*C, x*y*C-z*s, x*z*C+y*s], [y*x*C+z*s, c+y*y*C, y*z*C-x*s], [z*x*C-y*s, z*y*C+x*s, c+z*z*C]])


class Ag:
    """köşe dizileri biriktiren ağ; parca() her parçayı kendi yumuşak normaliyle ekler (sırt açısı üstünde köşe ayrılır)"""
    def __init__(s): s.p = []; s.n = []; s.uv = []; s.uv2 = []; s.r = []; s.f = []; s.k = 0; s.adlar = []
    def ekle(s, P, F, UV, kat, ton=0.5, nem=0., kir=0., dol=1., N=None, ad=""):
        P = np.asarray(P, float).reshape(-1, 3); F = np.asarray(F, int).reshape(-1, 3); m = len(P); y = lambda v: np.broadcast_to(np.asarray(v, float), (m,)).copy()
        if N is None: N = normaller(P, F)
        s.p.append(P); s.n.append(N); s.uv.append(np.asarray(UV, float).reshape(-1, 2)); s.uv2.append(np.stack([y(KN[kat] if isinstance(kat, str) else kat), y(ton)], -1)); s.r.append(np.stack([np.ones(m), y(dol), y(nem), y(kir)], -1)); s.f.append(F+s.k); s.k += m; s.adlar.append((ad, len(F))); return s
    def ag(s, o, M=None, t=(0, 0, 0), olc=1.0, ton=None):
        """başka bir ağı dönüştürüp ekle"""
        q = o.dizi(); M = np.eye(3) if M is None else np.asarray(M, float); A = M*np.asarray(olc, float); P = q["p"]@A.T+np.asarray(t, float); Nn = birim(q["n"]@np.linalg.inv(A)); F = q["f"]
        if np.linalg.det(A) < 0: F = F[:, ::-1]
        s.p.append(P); s.n.append(Nn); s.uv.append(q["uv"]); u2 = q["uv2"].copy()
        if ton is not None: u2[:, 1] = np.where(u2[:, 0] > 2.01, np.clip(u2[:, 1]+ton, 0, 1), u2[:, 1])
        s.uv2.append(u2); s.r.append(q["r"].copy()); s.f.append(F+s.k); s.k += len(P); s.adlar += [(a or 'ag', n) for a, n in o.adlar]; return s
    def dizi(s): return dict(p=np.concatenate(s.p), n=np.concatenate(s.n), uv=np.concatenate(s.uv), uv2=np.concatenate(s.uv2), r=np.concatenate(s.r), f=np.concatenate(s.f))
    def ucgen(s): return sum(len(f) for f in s.f)


def normaller(P, F):
    fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]); N = np.zeros_like(P)
    for i in range(3): np.add.at(N, F[:, i], fn)
    # aynı yerdeki köşeler (UV dikişi) ortak normal alır
    k = np.round(P/1e-5).astype(np.int64); _, inv = np.unique(k, axis=0, return_inverse=True); inv = inv.ravel(); T = np.zeros((inv.max()+1, 3)); np.add.at(T, inv, N); return birim(T[inv])


def izgara(nu, nv, ters=False):
    """(nu, nv) köşeli ızgaranın üçgenleri; köşe = i*nv+j"""
    i, j = np.meshgrid(np.arange(nu-1), np.arange(nv-1), indexing='ij'); a = (i*nv+j).ravel(); b = a+nv; c = b+1; d = a+1
    F = np.concatenate([np.stack([a, b, c], -1), np.stack([a, c, d], -1)]); return F[:, ::-1] if ters else F


def ayir_aci(P, F, UV, aci=38.):
    """keskin kenarda köşe ayır (yalnız sırtı olan parçalar için): üçgen başına köşe, sonra normal kümeleme"""
    fn = birim(np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]])); ar = np.linalg.norm(np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]), axis=1); c = math.cos(math.radians(aci)); k = np.round(P/1e-5).astype(np.int64); _, inv = np.unique(k, axis=0, return_inverse=True); inv = inv.ravel()
    kom = {}
    for t, f in enumerate(F):
        for v in f: kom.setdefault(inv[v], []).append(t)
    Pn, Nn, Un, Fn, harita = [], [], [], np.zeros_like(F), {}
    for t, f in enumerate(F):
        for q, v in enumerate(f):
            l = [u for u in kom[inv[v]] if fn[u]@fn[t] > c]; n = birim((fn[l]*ar[l][:, None]).sum(0)); key = (v, tuple(np.round(n, 3)))
            if key not in harita: harita[key] = len(Pn); Pn.append(P[v]); Nn.append(n); Un.append(UV[v])
            Fn[t, q] = harita[key]
    return np.array(Pn), Fn, np.array(Un), np.array(Nn)


# ------------------------------------------------------------------ temel biçimler (hiçbiri düz ilkel değil: hepsi gürültü, pah ve eğrilik alır)
def cerceve(yol):
    """yol boyunca kaymayan dik çerçeve: teğet, yan, üst"""
    T = birim(np.gradient(yol, axis=0)); u = np.array([0, 1., 0]) if abs(T[0][1]) < 0.9 else np.array([0, 0, 1.]); S = [birim(np.cross(T[0], u))]
    for t in T[1:]: q = S[-1]-t*(S[-1]@t); S.append(birim(q))
    S = np.array(S); return T, S, np.cross(S, T)


def supur(ag, yol, kesit, kat, ton=0.5, nem=0., kir=0., uc="tahta", uvo=(0, 0), ad="", cev=None, kapak=True, u0=None, uc_ton=0.62):
    """kapalı kesiti (K,2) ya da (n,K,2) yol boyunca süpür. uv: u boyunca, v çevrede. uçlar atlasın kesit yüzü ya da aynı katman"""
    yol = np.asarray(yol, float); n = len(yol); K = np.asarray(kesit, float); K = np.broadcast_to(K, (n,)+K.shape) if K.ndim == 2 else K; k = K.shape[1]; T, S, U = cerceve(yol)
    P = yol[:, None]+K[..., 0:1]*S[:, None]+K[..., 1:2]*U[:, None]; P = np.concatenate([P, P[:, :1]], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(yol, axis=0), axis=1))]
    c = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.concatenate([K[n//2], K[n//2][:1]]), axis=0), axis=1))]; bu, bv = BOY[kat]; UV = np.stack(np.meshgrid(L/bu+uvo[0], c/bv+uvo[1], indexing='ij'), -1)
    y = lambda v: v if np.ndim(v) == 0 else np.repeat(np.asarray(v, float), k+1)
    ag.ekle(P, izgara(n, k+1), UV, kat, y(ton), y(nem), y(kir), ad=ad)
    if kapak:
        for i, ters in ((0, True), (n-1, False)):
            q = P[i, :k]; m = q.mean(0); r = np.abs(K[i]).max(); al = T[i]*(-1 if ters else 1); hal = [q, m+(q-m)*0.86+al*r*0.05, m+(q-m)*0.45+al*r*0.07, m[None]+al*r*0.075]; PP = np.concatenate(hal); F = []
            for h in range(2):
                for j in range(k): a, b = h*k+j, h*k+(j+1) % k; c_, d_ = a+k, b+k; F += [(a, b, d_), (a, d_, c_)]
            F += [(2*k+j, 2*k+(j+1) % k, 3*k) for j in range(k)]; F = np.array(F); F = F[:, ::-1] if ters else F
            if uc == "tahta":
                e = (K[i]/r*0.112)+np.array([0.375, 0.375]); e = np.concatenate([e, 0.375+(e-0.375)*0.86, 0.375+(e-0.375)*0.45, [[0.375, 0.375]]]); ag.ekle(PP, F, e, "atlas", uc_ton, y0(nem, i), y0(kir, i), ad=ad)
            else: e = np.concatenate([K[i], K[i]*0.86, K[i]*0.45, [[0, 0]]])/np.array(BOY[kat]); ag.ekle(PP, F, e, kat, y0(ton, i), y0(nem, i), y0(kir, i), ad=ad)
    return ag
def y0(v, i): return v if np.ndim(v) == 0 else np.asarray(v)[i]


def kesit_kalas(en, kal, pah=0.008, r=None, bol=3):
    """köşesi yuvarlanmış, yüzleri hafif bombeli dikdörtgen kesit (en: yan, kal: üst)"""
    q = []; hx_, hy = en/2, kal/2
    for (cx, cy, a0) in ((hx_-pah, hy-pah, 0), (-hx_+pah, hy-pah, 90), (-hx_+pah, -hy+pah, 180), (hx_-pah, -hy+pah, 270)):
        for t in (0, 45, 90): a = math.radians(a0+t); q.append((cx+pah*math.cos(a), cy+pah*math.sin(a)))
    q = np.array(q)
    # yüz ortasına köşe (eğrilsin, kenarı dalgalansın)
    o = []
    for i in range(len(q)):
        a, b = q[i], q[(i+1) % len(q)]; o.append(a); d = np.linalg.norm(b-a)
        if d > pah*2.2:
            m = max(1, min(bol, int(d/0.05)))
            for t in range(1, m+1): o.append(a+(b-a)*t/(m+1))
    return np.array(o)


def kesit8(en, kal, pah):
    x, y = en/2, kal/2; return np.array([(x, y-pah), (x-pah, y), (-x+pah, y), (-x, y-pah), (-x, -y+pah), (-x+pah, -y), (x-pah, -y), (x, -y+pah)])


def kalas(ag, a, b, en, kal, tohum, ton=0.45, kir=0., nem=0., pah=0.009, dalga=0.006, ust=None, n=None, ad="kalas", egri=0.0, kat="kalas", uc_ton=0.62, burk=0.0, sade=False):
    """iki nokta arasında elde biçilmiş kalas/kiriş: kenarı dalgalı, köşesi kırık, az eğri. ust: kalınlık yönü"""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b-a); n = n or max(4, int(L/0.16)+2); r = np.random.default_rng(abs(int(tohum))); g = Gur(tohum); t = np.linspace(0, 1, n); T = (b-a)/L; u = np.array(ust if ust is not None else ((0, 1, 0) if abs(T[1]) < 0.9 else (0, 0, 1)), float); u = birim(u-T*(u@T)); s = np.cross(u, T)*-1; s = np.cross(T, u)
    K0 = kesit8(en, kal, min(pah, 0.45*min(en, kal))) if sade else kesit_kalas(en, kal, min(pah, 0.45*min(en, kal))); k = len(K0); yol = a+(b-a)*t[:, None]+u*(egri*np.sin(t*np.pi))[:, None]+s*(dalga*0.8*g(np.stack([t*L*1.3, t*0+3.1, t*0], -1)))[:, None]
    q = np.zeros((n, k, 3)); q[..., 0] = (t*L*3.2)[:, None]; q[..., 1] = K0[:, 0]*9+5; q[..., 2] = K0[:, 1]*9+tohum % 13; e = g(q, 1.0, 2); kose = (np.abs(K0[:, 0]) > en/2-pah*1.01)*(np.abs(K0[:, 1]) > kal/2-pah*1.01)
    K = K0[None]*(1+(e*dalga/np.maximum(np.abs(K0).max(1), 1e-3)[None])[..., None]); kirik = ss(0.25, 0.75, g(q*np.array([1.9, 1, 1]), 1.0))*kose[None]*pah*1.3; K = K-np.sign(K0)[None]*kirik[..., None]
    if burk: 
        w = np.radians(burk)*(t-0.5); c_, s_ = np.cos(w)[:, None], np.sin(w)[:, None]; K = np.stack([K[..., 0]*c_-K[..., 1]*s_, K[..., 0]*s_+K[..., 1]*c_], -1)
    # süpürme çerçevesi u'ya kilitli: kendi çerçevemiz
    P = yol[:, None]+K[..., 0:1]*s+K[..., 1:2]*u; tn = lambda v: v(P) if callable(v) else v
    return _serit(ag, P, T, L, K, kat, ton, nem, kir, (r.random()*3, r.random()), ad, uc_ton)


def _serit(ag, P, T, L, K, kat, ton, nem, kir, uvo, ad, uc_ton=0.62, kapak=True):
    n, k = P.shape[:2]; bu, bv = BOY[kat]; Q = np.concatenate([P, P[:, :1]], 1); c = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.concatenate([K[n//2], K[n//2][:1]]), axis=0), axis=1))]
    UV = np.stack(np.meshgrid(np.linspace(0, L, n)/bu+uvo[0], c/bv+uvo[1], indexing='ij'), -1); d = lambda v, X: v(X.reshape(-1, 3)) if callable(v) else v
    F = izgara(n, k+1); fn = np.cross(Q.reshape(-1, 3)[F[:, 1]]-Q.reshape(-1, 3)[F[:, 0]], Q.reshape(-1, 3)[F[:, 2]]-Q.reshape(-1, 3)[F[:, 0]]); m = Q.reshape(-1, 3)[F].mean(1)-np.repeat(P.mean(1), 1, 0).mean(0); ax = m-(m@T)[:, None]*T
    ters = (fn*ax).sum() < 0; F = F[:, ::-1] if ters else F
    ag.ekle(Q, F, UV, kat, d(ton, Q), d(nem, Q), d(kir, Q), ad=ad)
    if not kapak: return ag
    for i, yn in ((0, -1), (n-1, 1)):
        q = P[i]; o = q.mean(0); r = np.abs(K[i]).max(); al = T*yn; PP = np.concatenate([q, o+(q-o)*0.88+al*r*0.035, o[None]+al*r*0.045]); F = []
        for j in range(k): j2 = (j+1) % k; F += [(j, j2, k+j2), (j, k+j2, k+j), (k+j, k+j2, 2*k)]
        F = np.array(F); fn = np.cross(PP[F[:, 1]]-PP[F[:, 0]], PP[F[:, 2]]-PP[F[:, 0]]).sum(0); F = F[:, ::-1] if fn@al < 0 else F; e = K[i]/r*0.108+0.375; e = np.concatenate([e, 0.375+(e-0.375)*0.88, [[0.375, 0.375]]])
        # uç yüz ayrı köşeler: normal yüz yönünde
        ag.ekle(PP, F, e, "atlas", uc_ton, d(nem, PP), d(kir, PP), N=birim(normaller(PP, F)*0.4+al), ad=ad)
    return ag


def tomruk(ag, a, b, r0, r1, tohum, kabuk=0.6, ton=0.42, kir=0., nem=0., k=14, n=None, ad="tomruk", egri=0.02, budak=3, uc_ton=0.6, yontma=0.3):
    """yuvarlak direk: eğri, kesiti bozuk, budak şişi; kabuk payı kadar yüzü kabuklu, kalanı soyulmuş"""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b-a); n = n or max(6, int(L/0.11)+2); g = Gur(tohum); r = np.random.default_rng(abs(int(tohum))); t = np.linspace(0, 1, n); T = (b-a)/L; u = np.array((0, 0, 1.) if abs(T[1]) > 0.5 else (0, 1., 0)); u = birim(u-T*(u@T)); s = np.cross(T, u); e1, e2 = r.uniform(-1, 1, 2)
    yol = a+(b-a)*t[:, None]+(s*e1+u*e2)*(egri*np.sin(t*np.pi))[:, None]; ac = np.arange(k)/k*2*np.pi; C = np.stack([np.cos(ac), np.sin(ac)], -1); R = (r0+(r1-r0)*t)[:, None]; q = np.zeros((n, k, 3)); q[..., 0] = (t*L*1.6)[:, None]; q[..., 1] = C[:, 0]*0.9+4; q[..., 2] = C[:, 1]*0.9+7
    R = R*(1+0.09*g(q, 1.0, 2)+0.05*g(q, 3.1)); 
    for _ in range(budak):
        ti, ai = r.uniform(0.1, 0.9), r.uniform(0, 2*np.pi); d2 = ((t[:, None]-ti)*L/0.055)**2+(np.arctan2(np.sin(ac-ai), np.cos(ac-ai))[None]*r0/0.045)**2; R = R+0.020*r.uniform(0.6, 1.2)*np.exp(-d2)
    if yontma > 0:       # keserle alınmış düz yüzler
        for ai in r.uniform(0, 2*np.pi, 3): c = np.cos(ac-ai); R = np.where((c > 0.5), np.minimum(R, (r0+(r1-r0)*t[:, None])*(1-0.10*yontma)/np.maximum(c, 0.1)), R)
    K = R[..., None]*C; P = yol[:, None]+K[..., 0:1]*s+K[..., 1:2]*u; kab = g(q*np.array([0.30, 0.55, 0.55])+9, 1.0, 1)*0.62+0.5
    if kabuk >= 1.0: return _serit(ag, P, T, L, K, "kabuk", ton, nem, kir, (r.random()*3, r.random()), ad, uc_ton)
    if kabuk <= 0.0: return _serit(ag, P, T, L, K, "kalas", ton, nem, kir, (r.random()*3, r.random()), ad, uc_ton)
    # kabuk kenarı yırtık: üçgenler ikiye ayrılır, kabuklu yüz 6 mm dışarıda
    Q = np.concatenate([P, P[:, :1]], 1).reshape(-1, 3); kb = np.concatenate([kab, kab[:, :1]], 1).ravel(); F = izgara(n, k+1); m = kb[F].mean(1) > 1-kabuk; A2 = Ag(); _serit(A2, P, T, L, K, "kalas", ton, nem, kir, (r.random()*3, r.random()), ad, uc_ton); D = A2.dizi(); ag.ag(A2)
    K2 = K*(1+0.007/np.maximum(np.linalg.norm(K, axis=-1, keepdims=True), 1e-3)); P2 = yol[:, None]+K2[..., 0:1]*s+K2[..., 1:2]*u; A3 = Ag(); _serit(A3, P2, T, L, K2, "kabuk", ton, nem, kir, (r.random()*3, r.random()), ad, uc_ton, kapak=False); D = A3.dizi(); F3 = D["f"]; kb3 = kb[F3].mean(1) > 1-kabuk; F3 = F3[kb3]
    # kabuk kenarındaki köşeler gövdeye yapışır (basamak yerine incelen kenar)
    say = np.zeros(len(D["p"])); top = np.zeros(len(D["p"])); np.add.at(top, D["f"].ravel(), 1); np.add.at(say, F3.ravel(), 1); kn = (say > 0) & (say < top*0.99); Pk = D["p"].copy(); Pk[kn] = Q[kn]-birim(Q-np.repeat(yol, k+1, 0))[kn]*0.002; kul = np.unique(F3); yeni = -np.ones(len(Pk), int); yeni[kul] = np.arange(len(kul))
    ag.p.append(Pk[kul]); ag.n.append(D["n"][kul]); ag.uv.append(D["uv"][kul]); ag.uv2.append(D["uv2"][kul]); ag.r.append(D["r"][kul]); ag.f.append(yeni[F3]+ag.k); ag.k += len(kul); return ag


def torna(ag, prof, kat, tohum=0, k=24, ton=0.5, kir=0., nem=0., boz=0.012, ad="torna", M=None, t=(0, 0, 0), tepe=None, vol=1.0):
    """çevresel profil (r, y) listesi; el işi çarpıklık. Dönüş yönü: profil alttan üste gidip içeri dönerse yüz dışa bakar"""
    prof = np.asarray(prof, float); n = len(prof); g = Gur(tohum); ac = np.linspace(0, 2*np.pi, k+1); C = np.stack([np.cos(ac), np.sin(ac)], -1); P = np.zeros((n, k+1, 3)); P[..., 0] = prof[:, :1]*C[:, 0]; P[..., 2] = prof[:, :1]*C[:, 1]; P[..., 1] = prof[:, 1:]
    q = np.stack([np.broadcast_to(C[:, 0], P.shape[:2])*0.8, np.broadcast_to(prof[:, 1:]*2.5, P.shape[:2]), np.broadcast_to(C[:, 1], P.shape[:2])*0.8], -1); e = 1+boz*g(q+tohum*0.37, 1.0, 2)/0.5*0.5; P[..., 0] *= e; P[..., 2] *= e; P[..., 1] += boz*0.25*prof[:, :1]*g(q*0.7+3)
    P[:, -1] = P[:, 0]; Lp = np.r_[0, np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))]; bu, bv = BOY[kat]; rm = prof[:, 0].max(); UV = np.stack(np.meshgrid(Lp/bv, ac*rm*vol/bu, indexing='ij'), -1)[..., ::-1]; d = lambda v: v(P.reshape(-1, 3)) if callable(v) else v
    A = Ag(); F = izgara(n, k+1); A.ekle(P, F, UV, kat, d(ton), d(nem), d(kir), ad=ad); ag.ag(A, M, t); return ag


def tas(ag, boy, tohum, t=(0, 0, 0), M=None, ton=0.5, kir=0., nem=0., bol=8, yuz=14, yum=0.10, kup=0.0, kat="tas", ad="tas", gur=0.02):
    """kırık yüzlü taş: rastgele düzlemlerin kestiği yumuşatılmış gövde. kup 0 yumru … 1 kesme taş bloğu"""
    r = np.random.default_rng(abs(int(tohum))); g = Gur(tohum); n = bol; v = []; F = []; 
    for ax in range(3):         # küp yüzleri → küre yönleri
        for sg in (-1, 1):
            a = np.linspace(-1, 1, n+1); U, V = np.meshgrid(np.tan(a*np.pi/4), np.tan(a*np.pi/4), indexing='ij'); q = np.zeros((n+1, n+1, 3)); q[..., ax] = sg; q[..., (ax+1) % 3] = U; q[..., (ax+2) % 3] = V; k0 = sum(len(x) for x in v); v.append(q.reshape(-1, 3)); f = izgara(n+1, n+1, sg < 0); F.append(f+k0)
    Dk = np.concatenate(v); F = np.concatenate(F); D = birim(Dk); nr = birim(r.normal(size=(yuz, 3))); h = r.uniform(0.80, 1.02, yuz)
    if kup > 0: e = np.concatenate([np.eye(3), -np.eye(3)])+r.normal(0, 0.035, (6, 3)); nr = np.concatenate([birim(e), nr]); h = np.concatenate([np.full(6, 0.80), h*(1+0.62*kup)])
    q = (D@nr.T)/h[None]; m = np.max(q, 1); p = 1/max(yum, 0.02); R = 1/np.maximum((np.sum(np.maximum(q, 0)**p, 1))**(1/p), 1e-3); P = D*R[:, None]*(1+gur*g(D*2.2+5, 1.0, 3)[:, None]); s = np.asarray(boy, float)/2; bx = np.abs(P).max(0); P = P/bx*s
    bu, bv = BOY[kat]; UV = np.zeros((len(P), 2)); o = r.random(2)
    for i in range(6): sl = slice(i*(n+1)**2, (i+1)*(n+1)**2); ax = i//2; UV[sl, 0] = P[sl, (ax+1) % 3 if ax != 1 else 0]/bu+o[0]+i*0.17; UV[sl, 1] = P[sl, (ax+2) % 3 if ax != 1 else 2]/bv+o[1]+i*0.31
    A = Ag(); d = lambda v: v(P) if callable(v) else v; A.ekle(P, F, UV, kat, d(ton), d(nem), 0., ad="%s%d" % (ad, bol)); q = A.dizi(); M = np.eye(3) if M is None else M; PW = P@np.asarray(M).T+np.asarray(t); A.r[0][:, 3] = kir(PW) if callable(kir) else kir; ag.ag(A, M, t); return ag


def yigin(ag, yuk, x0, x1, z0, z1, adim, kat=1.0, tohum=0, nem=0., ad="yigin", enaz=0.004, ton=0.5):
    """yükseklik işlevinden toprak yığını (yalnız enaz'dan yüksek yer); kenarı incelerek biter"""
    nx, nz = int((x1-x0)/adim)+1, int((z1-z0)/adim)+1; X, Z = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(z0, z1, nz), indexing='ij'); H = yuk(X, Z); P = np.stack([X, H, Z], -1).reshape(-1, 3); F = izgara(nx, nz, True); m = H.ravel()[F].max(1) > enaz; F = F[m]; kul = np.unique(F); y = -np.ones(len(P), int); y[kul] = np.arange(len(kul)); P = P[kul]; bu, bv = BOY["siki"]; k = kat(P) if callable(kat) else kat
    ag.ekle(P, y[F], np.stack([P[:, 0]/bu, P[:, 2]/bv], -1), k, ton, nem(P) if callable(nem) else nem, 0., ad=ad); return ag


# ------------------------------------------------------------------ Blender: köşeye pişen kapanma
_bpy = None
def blender():
    global _bpy
    if _bpy is None:
        import bpy; bpy.ops.wm.read_factory_settings(use_empty=True); _bpy = bpy; sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.world = bpy.data.worlds.new("w"); sc.render.threads_mode = 'AUTO'
    return _bpy


def nesne(D, ad="p"):
    bpy = blender(); me = bpy.data.meshes.new(ad); P = D["p"]; me.from_pydata(np.stack([P[:, 0], -P[:, 2], P[:, 1]], -1).tolist(), [], D["f"].tolist()); me.shade_smooth(); N = D["n"]; me.normals_split_custom_set_from_vertices(np.stack([N[:, 0], -N[:, 2], N[:, 1]], -1).tolist()); o = bpy.data.objects.new(ad, me); bpy.context.scene.collection.objects.link(o); return o


def kapanma(D, cevre=(), mes=0.7, ornek=96, taban=0.0, guc=1.0):
    """Cycles AO → D['r'][:,0]. cevre: gölge veren öteki ağların dizileri (pişmez)"""
    bpy = blender(); sc = bpy.context.scene; [bpy.data.objects.remove(o, do_unlink=True) for o in list(bpy.data.objects)]; o = nesne(D); [nesne(c, "c") for c in cevre]; sc.world.light_settings.distance = mes; sc.cycles.samples = ornek
    a = o.data.color_attributes.new("ao", 'FLOAT_COLOR', 'POINT'); o.data.color_attributes.active_color = a
    if not o.data.materials: m = bpy.data.materials.new("m"); m.use_nodes = True; o.data.materials.append(m)
    bpy.context.view_layer.objects.active = o; [x.select_set(x is o) for x in bpy.data.objects]; bpy.ops.object.bake(type='AO', target='VERTEX_COLORS'); v = np.zeros(len(D["p"])*4, np.float32); a.data.foreach_get("color", v); v = v.reshape(-1, 4)[:, 0]
    D["r"][:, 0] = np.clip(v, 0, 1)**guc*(1-taban)+taban; return D


def yaz(yol, D):
    """ham ikili: köşe sayısı, üçgen sayısı, konum, normal, uv, uv2, renk (float32), indis (int32). Godot sarımı saat yönü"""
    n, t = len(D["p"]), len(D["f"])
    with open(yol, "wb") as f:
        f.write(np.array([n, t], np.int32).tobytes()); f.write(D["p"].astype("<f4").tobytes()); f.write(D["n"].astype("<f4").tobytes()); f.write(D["uv"].astype("<f4").tobytes()); f.write(D["uv2"].astype("<f4").tobytes()); f.write(np.clip(D["r"], 0, 1).astype("<f4").tobytes()); f.write(D["f"][:, ::-1].astype("<i4").tobytes())
    print(yol.split("/")[-1], "köşe", n, "üçgen", t, "kutu", D["p"].min(0).round(2), D["p"].max(0).round(2))
