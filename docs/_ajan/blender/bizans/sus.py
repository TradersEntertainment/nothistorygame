"""sus.py (F2): süs atlasıyla (doku_sus.py) giydirilen eşyanın çekirdeği. Godot ekseni (x sağ, y yukarı, +z ön), metre.
Kağ = Sus(); kağ.torna(…), .kutu(…), .kusak(…), .levha(…) … ; yaz("taht", kağ, …) → .i3d (COLOR gök/yer payı, kir, ton; UV2.x sallanma)"""
import os, sys, math, numpy as np
BU = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, BU); P15 = os.environ.get("P15", "/home/user/tradersentertainment/p15/devir/ist3d/p15"); sys.path.insert(0, P15+"/arac")
import i3d, kit15
from doku_sus import SUS
CIKTI = os.environ.get("CIKTI", "/home/user/is/f2"); os.makedirs(CIKTI, exist_ok=True)
gur, ss = kit15.gur, kit15.ss
def don(eks, a): a = math.radians(a); return {"x": kit15.dx, "y": kit15.dy, "z": kit15.dz}[eks](math.degrees(a))
def sat(ad, u, t):
    """kuşak UV'si: u metre, t 0 (alt) … 1 (üst)"""
    a, b = SUS[ad]; return np.stack([np.broadcast_to(np.asarray(u, float), np.shape(t)) if np.ndim(t) else np.asarray(u, float), (b-4-(b-a-8)*np.clip(np.asarray(t, float), 0, 1))/2048], -1)
class Sus(kit15.Ag):
    def yama(s, G, UV, aci=40., ton=.5, kir=0., cev=False, sal=None):
        """ızgara yüz: G (n, m, 3) dıştan bakınca +u × +v = dışa"""
        n, m = G.shape[:2]; i = np.arange(n-1)[:, None]*m+np.arange(m-1); F = np.stack([i, i+m, i+m+1, i+1], -1).reshape(-1, 4); F = F[:, ::-1] if cev else F
        s.ekle(G.reshape(-1, 3), [tuple(f) for f in F], np.asarray(UV).reshape(-1, 2), 0, 0, ton, kir, aci=aci, uv2=None if sal is None else np.stack([np.ravel(sal), np.zeros(n*m)], 1))
    def torna(s, prof, n, ad, o=(0, 0, 0), M=None, uk=1., u0=0., kir=0., ton=.5, yiv=None, aci=40., fas=0., f=(0., 360.), don_=0.):
        """prof: [(yarıçap, y) …] alttan üste; ad: kuşak adı ya da [ad …] (parça başına); v kuşağa sığmazsa gidip gelir"""
        P = np.asarray(prof, float); ads = [ad]*(len(P)-1) if isinstance(ad, str) else ad; L = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; ph = np.radians(np.linspace(f[0], f[1], n+1))+fas; i = 0; M = np.eye(3) if M is None else M; o = np.asarray(o, float)
        while i < len(P)-1:
            j = i+1
            while j < len(P)-1 and ads[j] == ads[i]: j += 1
            q = P[i:j+1]; l = L[i:j+1]-L[i]; a, b = SUS[ads[i]]; H = (b-a)/2048; t = l/H; t = l/max(l[-1], 1e-6) if ads[i] in ("kivrim", "orgu", "tas", "mermer", "oyma") else 1-np.abs((t % 2)-1); R = np.broadcast_to(q[:, 0][:, None]*(1+(0 if yiv is None else yiv(ph[None], q[:, 1][:, None]))), (len(q), n+1)); pp = ph[None]+don_*q[:, 1][:, None]
            G = np.stack([R*np.cos(pp), np.broadcast_to(q[:, 1][:, None], R.shape), -R*np.sin(pp)], -1); rm = max(q[:, 0].max(), .004); u = u0+uk*round(max(1, 2*math.pi*rm*(8 if ads[i] in ("orgu", "tas") else 1)))/(8 if ads[i] in ("orgu", "tas") else 1)*np.linspace(0, 1, n+1) if ads[i] in ("orgu", "tas", "kivrim", "oyma", "mermer") else u0+2*math.pi*rm*uk*np.linspace(0, 1, n+1)
            UV = np.stack([sat(ads[i], np.full(n+1, 0)+u, np.full(n+1, tt)) for tt in t]); s.yama(np.einsum("ij,abj->abi", M, G)+o, UV, aci, ton, kir, cev=True); i = j
    def kutu(s, a, b, yuz, r=.006, o=(0, 0, 0), M=None, ton=.5, kir=0., u0=0., bos=()):
        """pahlı kutu a…b; yuz: {"+z": kuşak, "*": kuşak}; kuşağın u'su yüzün yatay (üst/alt yüzde x) yönü, v'si kuşak boyuna sığarsa gerçek ölçü, sığmazsa yayılır"""
        a, b = np.asarray(a, float), np.asarray(b, float); M = np.eye(3) if M is None else M; o = np.asarray(o, float); m = (a+b)/2; h = (b-a)/2; r = min(r, h.min()*.6)
        for k in range(3):
            for q in (-1, 1):
                ad = "-+"[(q+1)//2]+"xyz"[k]; adk = yuz.get(ad, yuz.get("*"))
                if ad in bos or adk is None: continue
                iu, iv = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[k]; hu, hv = h[iu], h[iv]; U = np.array([-hu, -hu+r, hu-r, hu]); V = np.array([-hv, -hv+r, hv-r, hv]); G = np.zeros((4, 4, 3)); d = np.array([[1, 0, 0, 1]]).repeat(4, 0) | np.array([[1, 0, 0, 1]]).repeat(4, 0).T
                G[..., iu] = U[None]; G[..., iv] = V[:, None]; G[..., k] = q*(h[k]-r*.42*(np.abs(np.array([1, 0, 0, 1]))[None]+np.abs(np.array([1, 0, 0, 1]))[:, None])*.5*1.2); sn = {0: -q, 1: 1, 2: q}[k]; uu = (U*sn+u0+(m[iu] if adk in ("ceviz", "altin", "deri", "tunc", "mum", "porfir") else 0)); H = (SUS[adk][1]-SUS[adk][0])/2048; uu = uu*(H/(2*hv) if adk in ("kivrim", "orgu", "tas", "oyma", "mermer") else 1)
                t = (V+hv)/(2*hv); t = t if adk in ("kivrim", "orgu", "tas", "oyma", "mermer") or 2*hv > H else .5+V/H
                UV = np.stack([sat(adk, uu, np.full(4, tt)) for tt in t]); T = np.cross(np.eye(3)[iu], np.eye(3)[iv])[k]*q > 0; Q = np.einsum("ij,abj->abi", M, G+m)+o; s.yama(Q, UV, 25., ton, kir, cev=T)
    def kusak(s, Y, e, k, ad, yon, uk=1., u0=0., aci=60., ton=.5, kir=0., kapali=False, kal=None):
        """eğri boyunca giden düz kuşak (kemer bordürü): Y (n,3) merkez çizgisi, e en, yon (n,3) yüz normali, k öne çıkma"""
        Y = np.asarray(Y, float); T = np.gradient(Y, axis=0) if not kapali else np.roll(Y, -1, 0)-np.roll(Y, 1, 0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.broadcast_to(np.asarray(yon, float), Y.shape); B = np.cross(N, T); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Y, axis=0), axis=1))]*uk+u0
        kal = k if kal is None else kal; J = [(-.5, -kal), (-.5, 0), (-.46, .0025), (.46, .0025), (.5, 0), (.5, -kal)]; G = np.stack([Y+B*e*q+N*(k+d) for q, d in J]); t = [0, .03, .06, .94, .97, 1]; UV = np.stack([sat(ad, l, np.full(len(l), x)) for x in t]); s.yama(G, UV, aci, ton, kir, cev=True)
    def boru(s, Y, R, ad, n=6, uk=1., kir=0., ton=.5, uc=True, kapali=False):
        Y = np.asarray(Y, float); R = np.broadcast_to(np.asarray(R, float), (len(Y),)); T = np.gradient(Y, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.cross(T[0], [0, 1, 0] if abs(T[0][1]) < .9 else [1, 0, 0]); N /= np.linalg.norm(N); G = []; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Y, axis=0), axis=1))]; ph = np.linspace(0, 2*math.pi, n+1)
        for y, r, t in zip(Y, R, T): N = N-t*(N@t); N /= np.linalg.norm(N); B = np.cross(t, N); G.append(y+r*(np.cos(ph)[:, None]*N+np.sin(ph)[:, None]*B))
        H = (SUS[ad][1]-SUS[ad][0])/2048; UV = np.stack([sat(ad, np.full(n+1, q*uk), np.clip(.5+(ph/(2*math.pi)-.5)*min(1, 2*math.pi*R.max()/H), 0, 1)) for q in l]); s.yama(np.stack(G), UV, 60., ton, kir, cev=False)
        if uc: [s.ekle(np.r_[g[:-1], [g[:-1].mean(0)]], [((i+1) % n, i, n) if q == 0 else (i, (i+1) % n, n) for i in range(n)], sat(ad, l[-1]*q+.01*np.cos(np.r_[ph[:-1], 0]), .5+.03*np.sin(np.r_[ph[:-1], 0])), 0, 0, ton, kir) for q, g in ((0, G[0]), (1, G[-1]))]
    def yastik(s, o, h, uv, M=None, n=(24, 14), us=(4., 2.6), bur=.012, tohum=1, aci=80.):
        """yastık: üstelipsoit yarı boylar h; uv(P)→UV; dikişte büzgü"""
        t = np.linspace(-math.pi, math.pi, n[0]+1); f = np.linspace(-math.pi/2, math.pi/2, n[1]+1); T, F = np.meshgrid(t, f); w = lambda c, e: np.sign(c)*np.abs(c)**(2/e); X = np.stack([w(np.cos(F), us[1])*w(np.cos(T), us[0]), w(np.sin(F), 2.), w(np.cos(F), us[1])*w(np.sin(T), us[0])], -1); G = X*np.asarray(h, float); d = gur((G*9+tohum*3.1).reshape(-1, 3), 1.).reshape(G.shape[:2])*bur+bur*.7*np.sin(T*17+3*np.sin(T*5))*np.exp(-(F/.35)**2)*np.exp(-0*T); L = np.linalg.norm(X, axis=-1, keepdims=True); G = G+X/L*d[..., None]; G[:, -1] = G[:, 0]; G[0] = G[0].mean(0); G[-1] = G[-1].mean(0)
        M = np.eye(3) if M is None else M; UV = uv(G); s.yama(np.einsum("ij,abj->abi", M, G)+np.asarray(o, float), UV, aci, cev=False)
def sacak(ag, A, B, boy, ad_uv, sik=.012, r=None, asagi=(0, -1, 0), gen=.007, dal=.25):
    """iplik iplik saçak: A→B kenarından asagi yönünde; ad_uv(u)→UV çifti (üst, alt)"""
    r = r or np.random.default_rng(5); A, B, D = np.asarray(A, float), np.asarray(B, float), np.asarray(asagi, float); L = np.linalg.norm(B-A); n = max(2, int(L/sik)); e = (B-A)/L; no = np.cross(e, D)
    for i in range(n):
        t = (i+.5)/n; p = A+(B-A)*t; b = boy*r.uniform(.86, 1.06); s1 = e*r.normal(0, dal*.012)+no*r.normal(0, .004); s2 = e*r.normal(0, dal*.03)+no*r.normal(0, .008); g = gen*r.uniform(.8, 1.15); q = np.stack([p-e*g/2, p+e*g/2, p+D*b*.55+s1+e*g*.55, p+D*b*.55+s1-e*g*.55, p+D*b+s2+e*g*.35, p+D*b+s2-e*g*.35]); u0, u1 = ad_uv(t); du = .002
        ag.ekle(q, [(0, 1, 2, 3), (3, 2, 4, 5)], np.array([[u0[0]-du, u0[1]], [u0[0]+du, u0[1]], [u0[0]+du, (u0[1]+u1[1])/2], [u0[0]-du, (u0[1]+u1[1])/2], [u0[0]+du, u1[1]], [u0[0]-du, u1[1]]]), 0, 0, r.uniform(.3, .7), .05, N=np.tile(no, (6, 1)))
def yaz(ad, ag, engel=(), zemin=0., isin=160, kir=None, kademe="", cift=False):
    """gök/yer payı sayılır; engel: [(P, D saat tersi)] çevredeki yapı"""
    P, N, UV, U2, K, D = ag.bir(); Q, T, b = [], [], 0
    for p, d in engel: Q.append(p); T.append(np.asarray(d)+b); b += len(p)
    r, g = kit15.isik(P, N, D, (), zemin, isin, golge=(np.concatenate(Q), np.concatenate(T)) if Q else None)
    if cift: r2, g2 = kit15.isik(P, -N, D, (), zemin, isin, golge=(np.concatenate(Q), np.concatenate(T)) if Q else None); r, g = np.maximum(r, .6*r2), np.maximum(g, .6*g2)
    kr = K[:, 3] if kir is None else np.clip(K[:, 3]+kir(P, N, r+g), 0, 1)
    a = {"P": P, "N": N, "UV": UV, "UV2": U2 if U2.any() else None, "C": np.rint(np.clip(np.stack([r, g, kr, K[:, 2]], 1), 0, 1)*255).astype(np.uint8), "O": np.zeros(len(P)), "I": D[:, [0, 2, 1]]}
    b = i3d.yaz(f"{CIKTI}/{ad}{kademe}.i3d", a, ad=ad); print(ad+kademe, b["ucgen"], b["alt"], b["ust"], os.path.getsize(f"{CIKTI}/{ad}{kademe}.i3d")//1024, "KB", flush=True); return a
def engel(*adlar):
    L = []
    for ad in adlar: a = i3d.oku(f"{CIKTI}/{ad}.i3d"); L.append((a["P"].astype(float), a["I"][:, [0, 2, 1]]))
    return L
def kapali_kir(P, N, acik): return .55*np.clip(.75-acik, 0, .75)          # girintide toz ve is
