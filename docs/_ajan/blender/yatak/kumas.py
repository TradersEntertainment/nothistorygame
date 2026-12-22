# kumas.py <iş,...> : yatak odasının kumaşları (benz.py) → sim/<ad>.npz. İşler: battaniye carsaf yastik perde_sol perde_sag canta
#   Yatak takımı "yatak" çerçevesinde: kök (-1.32,0,-0.72). Sıra: battaniye → carsaf (battaniyenin üstüne kıvrılır); yastik ayrı.
import sys; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from benz import *
def g_(x, y, z, o=1.): return noise.noise(Vector((x*o, y*o, z*o)))
def yatak_carpan(ortu=True):
    kutu_c((1.02, 0.19, 1.99), (0, 0.425, -0.005), pah=0.045, sur=30.)
    for s in (-1, 1): kutu_c((0.034, 0.17, 2.02), (s*0.535, 0.255, 0), pah=0.008)
    kutu_c((1.13, 0.43, 0.045), (0, 0.325, 1.027), pah=0.015, sur=25.)
    kutu_c((0.12, 2.4, 2.6), (-0.74, 1.2, 0), pah=0.0)           # duvar
def battaniye():
    """ağır yün battaniye: düz serilir, diz izi; baş kenarı ayak ucuna doğru (kapı yanı daha çok) çekilir → çapraz, büyük katlar"""
    temiz(); yatak_carpan(); nx, nz = 100, 112; u0, u1, v0, v1 = -0.68, 0.82, -0.40, 1.28; V, R = [], []; a = math.radians(3.5)
    for j in range(nz+1):
        for i in range(nx+1):
            u = u0+(u1-u0)*i/nx; v = v0+(v1-v0)*j/nz; R.append((u, 0.60, v)); V.append((u*math.cos(a)+v*math.sin(a)*0.6, 0.585+0.016*g_(u, v, 1., 2.0), -u*math.sin(a)*0.55+v))
    diz = lambda: (kure_c((0.13, 0.17, 0.26), (-0.12, 0.50, 0.20), sur=12.), kure_c((0.10, 0.12, 0.44), (0.19, 0.48, 0.42), sur=12.))
    d1, d2 = diz(); oynat(d1, [(38, (0, 0, 0)), (62, (0.02, -0.11, 0.04))]); oynat(d2, [(38, (0, 0, 0)), (62, (0.0, -0.10, 0.02))])
    F = izgara(nx, nz); H = np.array(V); pin = {}
    for i in range(nx+1):
        u = R[i][0]; k = i
        if u > 0.60 or u < -0.55: continue
        q = (u+0.55)/1.15; pin[k] = 1.; H[k] += (-0.05*q, 0.020+0.020*math.sin(q*7.), 0.09+0.16*q**1.4+0.012*math.sin(q*11.))
    P = dict(kutle=0.16, ger=60., kes=22., bukul=9., kend=0.0065, mes=0.007, kalite=6)
    A = coz(V, F, R, 50, pin, H, (6, 40), sur=14., ad="battaniye1", **P)
    temiz(); yatak_carpan(); d1, d2 = diz(); oynat(d1, [(1, (0.010, -0.055, 0.02)), (14, (0.02, -0.115, 0.04))]); oynat(d2, [(1, (0, -0.05, 0.01)), (14, (0, -0.105, 0.02))])
    B = coz(A, F, R, 40, None, sur=25., ad="battaniye2", **P)
    B = yumusat(B, F, 2, .35); kaydet("battaniye", B, F, [(r[0], 0., r[2]) for r in R], kenar=np.array([u0, u1, v0, v1]), n=np.array([nx, nz]))
def carsaf():
    """battaniyenin baş kenarını saran ince çarşaf: battaniyenin yüzeyini birebir izleyerek sarılır, sonra kendi ağırlığıyla oturur; duvar yanında yatağın kenarında biter"""
    temiz(); yatak_carpan(); B, F, L = oku("battaniye"); d = np.load(SIM+"battaniye.npz"); nx0, nz0 = [int(q) for q in d["n"]]; ag_c(B, F, kal=0.010, sur=25., ic=0.04); G = np.asarray(B, float).reshape(nz0+1, nx0+1, 3); ru = np.asarray(L).reshape(nz0+1, nx0+1, 3)
    GY = yumusat(G.reshape(-1, 3), F, 10, .5).reshape(G.shape); Tv = np.gradient(GY, axis=0); Tu = np.gradient(GY, axis=1); N = np.cross(Tv, Tu); N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[..., None]; N *= np.sign(N[nz0//3, nx0//2, 1]); u0, u1, v0, v1 = [float(q) for q in d["kenar"]]
    def bk(A, u, s):      # battaniye yüzeyinde (u, kenardan s) noktası
        a = min(max((u-u0)/(u1-u0)*nx0, 0), nx0-1e-6); b = min(max(s/(v1-v0)*nz0, 0), nz0-1e-6); i, j = int(a), int(b); p, q = a-i, b-j; return (A[j, i]*(1-p)+A[j, i+1]*p)*(1-q)+(A[j+1, i]*(1-p)+A[j+1, i+1]*p)*q
    nx, nz = 120, 62; ua, ub = -.585, .745; uz = 0.50; V, R, pin = [], [], []; r = .0165; k = .13; y1 = r*math.pi
    for j in range(nz+1):
        for i in range(nx+1):
            u = ua+(ub-ua)*i/nx; v = uz*j/nz; R.append((u, 0., v)); ust = .23+.016*math.sin(u*4.2+.6)+.010*math.sin(u*9.1+2.); n0 = bk(N, u, 0.); n0 /= np.linalg.norm(n0); t0 = bk(G, u, .02)-bk(G, u, 0.); t0 /= max(np.linalg.norm(t0), 1e-6); kt = lambda f, e, en, k0: math.exp(-(((v-k-y1)-(k0+e*(u-f)))/en)**2)      # elin bıraktığı eğik, uzun katlar
            w_ = max(0., min(1., (v-k-y1)/.04))*(.35+.65*max(0., min(1., (k+y1+ust+.02-v)/.05))); ek = w_*(.0085*kt(-.30, .34, .018, .09)*max(0., 1-abs(u+.22)/.36)+.0100*kt(.28, -.42, .021, .11)*max(0., 1-abs(u-.24)/.34)+.0060*kt(.05, .10, .016, .16)*max(0., 1-abs(u-.02)/.42)+.0030*(1+g_(u, v, 2., 5.)))
            if v < k: s = k-v; p = bk(G, u, s)-bk(N, u, s)*(r-.0055*min(1., s/.05))
            elif v < k+y1: a = (v-k)/r; p = bk(G, u, 0.)-n0*r*math.cos(a)-t0*r*math.sin(a)
            elif v < k+y1+ust: s = v-k-y1; p = bk(G, u, s)+bk(N, u, s)*(r+ek)
            else:      # ucu içe kıvrık ikinci kat
                r2 = .0045; q = v-k-y1-ust; a = min(math.pi, q/r2); s = ust+r2*math.sin(a)-max(0., q-math.pi*r2); p = bk(G, u, s)+bk(N, u, s)*(r-r2+r2*math.cos(a)+ek)
            V.append(tuple(p))
            if j <= 1: pin.append(len(V)-1)
    A = yumusat(np.array(V), izgara(nx, nz), 7, .48); kaydet("carsaf", A, izgara(nx, nz), R, n=np.array([nx, nz]))
def yastik():
    """iki yüzü dikili kılıf, şişirilir; kapı yanındaki ağzı açık, içeride baş izi"""
    temiz(); yatak_carpan(); kutu_c((1.12, 0.6, 0.05), (0, 0.80, -1.035), pah=0.01)
    nx, nz = 74, 48; W0, D0 = 0.72, 0.50; ag = 0.060; V, R, F, ix = [], [], [], {}; bas = {}
    for y in (0, 1):
        for j in range(nz+1):
            for i in range(nx+1):
                u = (i/nx-0.5)*W0; v = (j/nz-0.5)*D0; kn = i == 0 or j in (0, nz); 
                if y and kn: ix[(y, i, j)] = ix[(0, i, j)]; continue            # üç kenar dikili, sağ ağız açık
                ix[(y, i, j)] = len(V); m = (1-(2*u/W0)**2)*(1-(2*v/D0)**2); V.append((u, (0.012+0.045*m)*(1 if y else -1)+0.003*g_(u, v, y*3., 14.), v)); R.append((u, 0.0005*(1 if y else -1), v)); ue = W0/2-u
                bas[len(V)-1] = max(0., min(1., (ue-ag)/0.03))
        for j in range(nz):
            for i in range(nx):
                q = [ix[(y, i, j)], ix[(y, i, j+1)], ix[(y, i+1, j+1)], ix[(y, i+1, j)]]; F.append(q if y else q[::-1])
    # yastığın içi ağız çizgisinde biter: iki yüz orada ince bir dikişle tutulur (şişkinlik ağza taşmasın)
    V = np.array(V); c, s = math.cos(math.radians(9)), math.sin(math.radians(9)); V = np.stack([V[:, 0]*c+V[:, 2]*s, V[:, 1], -V[:, 0]*s+V[:, 2]*c], 1)+np.array((0.02, 0.64, -0.735))
    b = kure_c((0.105, 0.085, 0.125), (0.0, 0.92, -0.735), sur=8.); oynat(b, [(26, (0, 0, 0)), (54, (0, -0.215, 0)), (66, (0, -0.215, 0)), (76, (0, 0, 0))])
    A = coz(V, F, R, 92, None, basinc=9., bgrup=bas, kutle=0.05, ger=30., kes=6., bukul=0.10, kend=0.004, mes=0.004, sur=12., sonum=10., ad="yastik")
    kaydet("yastik", yumusat(A, F, 1, .3), F, [(r[0], 0. if r[1] < 0 else 0.7, r[2]) for r in R])
def perde(ad, xa, xb, kv, zz, w, yalt, carp, dn=1.0):
    """pilili perde: halkalardan asılır, kendi ağırlığıyla kıvrılır"""
    temiz(); [f() for f in carp]; nx, ny = kv*15, int((2.165-yalt)/0.030); V, R, pin = [], [], []; bol = (xb-xa); rn = np.random.default_rng(len(ad)); fz = rn.uniform(-.25, .25, kv*2+2)
    for j in range(ny+1):
        t = j/ny
        for i in range(nx+1):
            q = i/nx; f = TAU*kv*q; am = 0.030*(0.85+0.9*g_(q*kv*.9, t*.8, 3.)); R.append((q*w, -t*(2.165-yalt), 0.)); pf = f+3.2*g_(q*3.1, t*1.1, 7.)*min(1, t*2.2)+.6*math.sin(t*2.4+q*5)*min(1, t*2)
            V.append((xa+bol*q+0.010*g_(q*5., t*2., 1.)*min(1, t*4), 2.165-t*(2.165-yalt), zz+am*math.sin(pf)*(0.55+0.45*min(1, t*5))))
            if j == 0: pin.append(len(V)-1)
    F = izgara(nx, ny); A = coz(V, F, R, 60, pin, None, kutle=0.10, ger=30., kes=5., bukul=0.6, kend=0., mes=0.004, sur=10., hava=2.5, kalite=5, ad=ad)
    kaydet(ad, yumusat(A, F, 1, .3), F, [(r[0], r[1], 0.) for r in R], n=np.array([nx, ny]))
def perde_sol(): perde("perde_sol", -0.86, -0.36, 7, -1.705, 1.05, 0.10, [lambda: kutu_c((4, 2.6, 0.1), (0, 1.3, -1.850), pah=0), lambda: kutu_c((0.45, 0.50, 0.40), (-0.45, 0.25, -1.45), pah=0.006), lambda: kutu_c((1.13, 1.05, 0.07), (-1.32, 0.52, -1.75), pah=0.01)])
def perde_sag(): perde("perde_sag", 0.775, 0.938, 5, -1.690, 0.72, 0.12, [lambda: kutu_c((4, 2.6, 0.1), (0, 1.3, -1.850), pah=0), lambda: kutu_c((1.0, 2.1, 0.55), (1.455, 1.05, -1.51), pah=0.004)])
def canta():
    """askıdaki bez çanta: iki yüz dikili torba, saplar çengelde; içindeki kitap dibi doldurur. Yerel: çengel (0,0,0), duvar z<0, z öne"""
    temiz(); kutu_c((2, 2, 0.1), (0, -0.5, -0.108), pah=0); nx, ny = 38, 44; W0, H0 = 0.36, 0.40; V, R, F, ix = [], [], [], {}
    ust = -0.30
    for y in (0, 1):
        for j in range(ny+1):
            for i in range(nx+1):
                u = (i/nx-0.5)*W0; v = -H0*j/ny; kn = i in (0, nx) or j == ny
                if y and kn: ix[(y, i, j)] = ix[(0, i, j)]; continue
                ix[(y, i, j)] = len(V); m = max(0., 1-(2*u/W0)**2)*(0.25+0.75*(j/ny))*min(1., (ny-j)/6); V.append((u*0.93, ust+v, 0.0+(0.030*m+0.004)*(1 if y else -1))); R.append((u, v, 0.0005*(1 if y else -1)))
        for j in range(ny):
            for i in range(nx): q = [ix[(y, i, j)], ix[(y, i, j+1)], ix[(y, i+1, j+1)], ix[(y, i+1, j)]]; F.append(q if y else q[::-1])
    # saplar: her yüzde bir kuşak (3 köşe eni); ortası çengelde iğneli
    pin = []; ns = 34; L = [tuple(r) for r in R]
    for y in (0, 1):
        s = 1 if y else -1; ia, ib = int(nx*0.27), int(nx*0.73); on = [ix[(y, ia+k, 1)] for k in (-1, 0, 1)]; son = [ix[(y, ib-k, 1)] for k in (-1, 0, 1)]
        ua, ub = V[on[1]][0], V[son[1]][0]; onceki = on; uzun = 0.62
        for q in range(1, ns):
            t = q/ns; aci = math.pi*t; x = (ua+ub)/2-math.cos(aci)*(ub-ua)/2*(1-0.80*math.sin(aci)); yy = ust+(0.300+0.0)*math.sin(aci)**0.75; nrm = Vector((-math.cos(aci), math.sin(aci), 0)).normalized(); sat = []
            for k in (-1, 0, 1):
                V.append((x-nrm.x*0.0115*k*-1, yy+nrm.y*0.0115*k*-1*-1, s*0.006+0.0)); R.append((ua+k*0.0115+2., uzun*t, 0.0005*s)); L.append((0.40+k*0.0115, uzun*t, 0.)); sat.append(len(V)-1)
                if abs(t-0.5) < 0.035: pin.append(len(V)-1)
            for k in (0, 1): F.append((onceki[k], onceki[k+1], sat[k+1], sat[k]))
            onceki = sat
        for k in (0, 1): F.append((onceki[k], onceki[k+1], son[k+1], son[k]))
    # rest biçimi: dikiş yerinde kopukluk olmasın diye sapların gerçek boyu başlangıçtan alınır
    R = np.array(R); V = np.array(V); R[len(ix)-0-(2*(ny)+nx+1-0)+0:] = R[len(ix)-0-(2*(ny)+nx+1-0)+0:]; nk = min(pin)
    bs = [k for k in range(len(V)) if R[k][0] > 1.]; R[bs] = V[bs]
    kt = kutu_c((0.215, 0.20, 0.060), (0.01, ust-H0+0.120, 0.012), pah=0.020, sur=8., ic=0.02)          # çantadaki dosya
    A = coz(V, F, None, 90, pin, None, kutle=0.10, ger=45., kes=8., bukul=0.25, kend=0.004, mes=0.004, sur=8., ad="canta")
    kaydet("canta", yumusat(A, F, 1, .3), F, L, igne=np.array(pin))
def kesim(cok, h, delik=None):
    """kumaş kalıbı: çokgen → eşit üçgen ağı (P n×2, F)"""
    from mathutils import geometry
    def sik(c):
        r = []
        for i in range(len(c)):
            a, b = Vector(c[i]), Vector(c[(i+1) % len(c)]); n = max(1, round((b-a).length/h)); r += [a.lerp(b, k/n) for k in range(n)]
        return r
    K = sik(cok); n = len(K); E = [(i, (i+1) % n) for i in range(n)]; xs = [p.x for p in K]; ys = [p.y for p in K]; ic = []; y = min(ys)+h*.8; s = 0
    while y < max(ys):
        x = min(xs)+h*(.5 if s % 2 else 1.)
        while x < max(xs):
            p = Vector((x, y))
            if geometry.intersect_point_line and min((p-q).length for q in K) > h*.62: ic.append(p)
            x += h
        y += h*.866; s += 1
    V, _, F, *_r = geometry.delaunay_2d_cdt(K+ic, E, [list(range(n))], 1, 1e-6); return [tuple(v) for v in V], [tuple(f) for f in F], n
def sandalye_carpan():
    for s in (-1, 1): boru_c([(s*.190, 0, -.225), (s*.178, .44, -.185), (s*.172, .905, -.255)], .0165, sur=25.)
    for q in (.62, .75, .88): kutu_c((.36, .062, .024), (0, q, -.215-(q-.6)*.13), pah=.008, sur=25.)
    kutu_c((.15, .10, .024), (0, .945, -.262), pah=.008, sur=25.)
    kutu_c((.40, .085, .330), (0, .460, .037), pah=.02); kutu_c((3, .1, 3), (0, -.05, 0), pah=0)
def ceket():
    """arkalığa giydirilmiş takım ceketi: gövde (önü açık, arkada yırtmaç) + iki kol; sandalyenin yerel çerçevesinde, dış yüz -z"""
    temiz(); DN = os.environ.get("DN", ""); sandalye_carpan() if DN != "b" else None; na, ns, nb = 96, 11, 50; ort = na//2; YT = 36          # YT: yırtmaç bu satırdan sonra açık
    sg = lambda v, p: math.copysign(abs(v)**p, v); V, F, L, ix = [], [], [], {}
    _yay = {}
    def aci(i, j, th0, W_, D_):
        if j not in _yay:
            T_ = np.linspace(th0, TAU-th0, 721); X_ = np.sign(np.sin(T_))*abs(np.sin(T_))**.72*W_; Z_ = np.sign(np.cos(T_))*abs(np.cos(T_))**.85*D_; q = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X_), np.diff(Z_)))]); _yay[j] = np.interp(np.linspace(0, q[-1], na+1), q, T_)
        return float(_yay[j][i])
    def nokta(i, j, yan=0):
        s = min(1., j/ns); t = max(0., (j-ns)/nb); th0 = .80-.62*min(1., s*.35+t*2.2); W_ = (.082+(.226-.082)*s**.85) if j <= ns else .226; th = aci(i, j, th0, W_, .050); sn, cs = math.sin(th), math.cos(th); X, Z = sg(sn, .72), sg(cs, .85)
        W = (.082+(.226-.082)*s**.85) if j <= ns else .226-.012*math.sin(math.pi*min(1, t*1.4))+.016*t; D = (.046+(.050-.046)*s) if j <= ns else .050-.010*math.sin(math.pi*min(1., t*1.1))+.006*t
        x = W*X; z = -.246+D*Z; y = .972-.40*max(0., abs(x)-.080)-.060*s*abs(Z)**1.5-(.035*(1-s)*max(0., cs))
        if j > ns:
            y0 = y; y = y0+(.262-y0)*t; on = max(0., Z); z += .012*t*(1 if Z < 0 else 0)+on*.034*min(1., t*2.2)      # ön parça arkalık çubuklarının önünden iner
        if yan: x += .010*yan*(-1); z -= .0015*yan
        return (x, y, z)
    for j in range(ns+nb+1):
        for i in range(na+1):
            if i == ort and j > ns+YT: ix[(i, j, 0)] = len(V); V.append(nokta(i, j, 1)); ix[(i, j, 1)] = len(V); V.append(nokta(i, j, -1)); L += [None, None]
            else: ix[(i, j, 0)] = ix[(i, j, 1)] = len(V); V.append(nokta(i, j)); L.append(None)
    for j in range(ns+nb):
        for i in range(na): F.append((ix[(i, j, 0)], ix[(i, j+1, 0)], ix[(i+1, j+1, 1 if i+1 == ort and False else 0)], ix[(i+1, j, 0)]) if i != ort else (ix[(i, j, 1)], ix[(i, j+1, 1)], ix[(i+1, j+1, 0)], ix[(i+1, j, 0)]))
    # kumaştaki yer: göğüs satırında yay boyu (çizgiler dik insin), aşağı doğru boy
    ref = [Vector(nokta(i, ns+6)) for i in range(na+1)]; yay = [0.]
    for i in range(na): yay.append(yay[-1]+(ref[i+1]-ref[i]).length)
    boy = {}
    for i in range(na+1):
        b = 0.
        for j in range(ns+nb+1):
            if j: b += (Vector(nokta(i, j))-Vector(nokta(i, j-1))).length
            for q in (0, 1): L[ix[(i, j, q)]] = (yay[i]-yay[ort], -b, 0.)
    rx = np.array([q.x for q in ref]); rz = np.array([q.z for q in ref]); ya = np.array(yay)-yay[ort]
    for (i, j, q), k in ix.items():
        if j < ns+6:
            arka_ = V[k][2] < -.246; m_ = (rz < -.246) if arka_ else (rz >= -.246); c_ = [c for c in range(na+1) if m_[c] and (arka_ or (c < ort) == (i < ort))]; c_.sort(key=lambda c: rx[c]); g_x = float(np.interp(V[k][0], rx[c_], ya[c_])); w_ = min(1., (ns+6-j)/4); L[k] = (L[k][0]*(1-w_)+g_x*w_, L[k][1], 0.)
    V = np.array(V); G = np.array([[ix[(i, j, 0)] for i in range(na+1)] for j in range(ns+nb+1)])
    for _ in range(26):      # omuz kenarı yuvarlansın (vatka)
        P_ = V[G]; w_ = np.exp(-((np.arange(ns+nb+1)-ns)/3.2)**2)[:, None, None]; Q_ = P_.copy(); Q_[1:-1] = (P_[:-2]+P_[2:])/2; Q_[:, 1:-1] = (Q_[:, 1:-1]*2+P_[:, :-2]+P_[:, 2:])/4; V[G] = P_+(Q_-P_)*w_*.6
    N = np.zeros_like(V)
    for f in F: q = np.cross(V[f[2]]-V[f[0]], V[f[3]]-V[f[1]]); N[list(f)] += q
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; N *= np.sign((N*(V-np.array((0, 0, -.235)))*(1, 0, 1)).sum(1))[:, None]
    # döküm: omuzdan eteğe açılan yumuşak dik dalgalar, kürek altından bele çapraz iki çekme, belde yatay kırık
    for (i, j, q), k in ix.items():
        x, y, zz = V[k]; t = min(1., max(0., (.90-y)/.62)); ar = 1. if zz < -.246 else .5
        h = .0150*t**1.2*math.sin(x*29.+1.2*math.sin(y*7.)+.7)+.0060*t*math.sin(x*57.+y*5.+2.)-.010*math.exp(-((y-.60)/.10)**2)*ar-.0022*math.exp(-(x/.0035)**2)*ar+.010*noise.noise(Vector((x*7., y*3.2, zz*5.)))*min(1., t*2.5)
        for s_ in (-1, 1): d = (x*s_-.190+(.86-y)*.62)/.028; h += .0085*math.exp(-d*d)*math.exp(-((y-.72)/.10)**2)*ar; d = (x*s_-.215+(.80-y)*.42)/.026; h += .0065*math.exp(-d*d)*math.exp(-((y-.62)/.08)**2)*ar
        d = (y-.565-.05*x-.012*math.sin(x*19.))/.022; h += .0050*math.exp(-d*d)*ar*(.5+.5*math.sin(x*11.+1.)); V[k] += N[k]*h
    # yırtmaç: sol parça hafif üste biner
    for (i, j, q), k in ix.items():
        if j > ns+YT and ort-3 <= i <= ort+3: V[k][2] -= .004*(1 if q == 0 and i >= ort else -.4)*min(1., (j-ns-YT)/3)
    pin = {k: (1. if j <= ns+3 else .35) for (i, j, q), k in ix.items() if j <= ns+3 or i in (0, na)}
    A = coz(V, F, V, int(os.environ.get("KR", 9)), pin, None, kutle=.10, ger=60., kes=24., bukul=3.0, kend=0., mes=.004, sur=10., sonum=12., kalite=6, ad="ceket")
    A = yumusat(A, F, 4, .45); kaydet("ceket"+DN, A, F, L, na=na, ns=ns, nb=nb, izg=G)
    if DN: return
    kollar()
def kollar():
    """kollar: omuzdan sarkar, dirsekte öne kırık; gövdeye değmeden başlar, bilek hafif öne ve yukarı itilir (dirsek içi katları)"""
    A, F, _ = oku("ceket"); d = np.load(SIM+"ceket.npz"); izg = d["izg"]; na, ns = int(d["na"]), int(d["ns"])
    for s, ad in ((1, "kol_sag"), (-1, "kol_sol")):
        temiz(); n, m = 32, 48; i0 = int(na*(.25 if s > 0 else .75)); om = A[[izg[ns-1, i0+q] for q in range(-3, 4)]].mean(0); gv = max(abs(A[(A[:, 1] > .45) & (A[:, 1] < .85) & (A[:, 0]*s > 0)][:, 0])); print("KOL", ad, "omuz", om.round(3), "gövde yarı en", gv.round(3))
        V, Lk, pin, yol = [], [], {}, []; rx, rz = .029, .064; uz = .605; xs = gv+.024; q = np.array((s*.150, .893, -.246)); aci = math.radians(20)
        for j in range(m+1):
            t = j/m; yol.append(q.copy()); hd = math.radians(90)+(.9*(xs-abs(q[0]))/.10 if abs(q[0]) > xs else 0.)-min(.9, max(0., (xs-abs(q[0]))*9.)); aci += (hd-aci)*.24; q = q+np.array((s*math.cos(aci), -math.sin(aci), .085*max(0., t-.42)-.02*math.exp(-((t-.2)/.15)**2)*0))*(uz/m)
        yol = np.array(yol)
        for j in range(m+1):
            t = j/m; q = yol[j]; tn = yol[min(j+1, m)]-yol[max(j-1, 0)]; tn /= np.linalg.norm(tn); b = np.array((0, 0, 1.)); b = b-tn*b.dot(tn); b /= np.linalg.norm(b); c = np.cross(tn, b); k = (1.-.20*t)*(.55+.45*min(1., t*9))
            for i in range(n+1):
                a = TAU*i/n; kz_ = min(1., max(0., (t-.10)/.26)); kz_ = kz_*kz_*(3-2*kz_); dis = c*math.cos(a)*rx*s*(.80+.20*kz_)+b*math.sin(a)*(.034+(rz-.034)*kz_); yn = dis/np.linalg.norm(dis); h = 0.
                on = max(0., math.sin(a))      # dirsek içi (öne bakan yüz) yatay kırıklar; dışta uzun yumuşak dalga
                for t0, eg, gu in ((.40, .5, .0060), (.455, -.6, .0075), (.505, .35, .0070), (.56, -.3, .0050), (.16, .8, .0045), (.215, .7, .0035)): d = (t-t0-eg*.05*math.cos(a+.6))/.017; h += gu*math.exp(-d*d)*(.35+.65*on if t0 > .3 else 1.)
                h += .0040*math.sin(3*a+t*5.+s)*min(1., t*4)+.006*noise.noise(Vector((math.cos(a)*1.3+s*4, math.sin(a)*1.3, t*5.)))*min(1., t*4); V.append(q+dis*k+yn*h); Lk.append((.8*s+(i/n)*.40, -uz*t, 0.))
                if j <= 2: pin[len(V)-1] = 1.
                elif j >= m-1: pin[len(V)-1] = .8
        Fk = izgara(n, m); V = np.array(V); V[n::n+1] = V[0::n+1]; Fk = [tuple((k//(n+1))*(n+1)+(k % (n+1)) % n if k % (n+1) == n else k for k in f) for f in Fk]
        B = coz(V, Fk, V, 9, pin, None, kutle=.09, ger=60., kes=20., bukul=1.6, kend=0., mes=.004, sur=8., sonum=12., kalite=6, ad=ad)
        for j in range(m+1): B[j*(n+1)+n] = B[j*(n+1)]
        kaydet(ad, B, izgara(n, m), Lk, n=n, m=m)
def kravat():
    """yakanın altından geçip sırttan sarkan kravat (yaka sonra üstüne örtülür)"""
    temiz(); sandalye_carpan(); A, F, _ = oku("ceket"); ag_c(A, F, kal=.004, ic=.02, sur=14.); None
    for ad, xo, ic_, dis, gen0, gen1 in (("kravat", -.058, .10, .56, .017, .043), ("kravat2", -.030, .10, .38, .015, .022)):
        n, m = 6, 90; V, L = [], []; uz = ic_+.10+dis; ust = max(A[(abs(A[:, 0]-xo) < .02)][:, 1])+.012
        for j in range(m+1):
            t = j/m; q = uz*t; g = gen0+(gen1-gen0)*max(0., (t-.35)/.65) if t < .93 else (gen1*(1-(t-.93)/.07)+.001)
            if q < ic_: y, z = ust-(ic_-q), -.196+.02*(ic_-q)
            elif q < ic_+.10: a = math.pi*(q-ic_)/.10; y, z = ust+.018*math.sin(a), -.246+.050*math.cos(a)
            else: y, z = ust-(q-ic_-.10), -.296-.020
            for i in range(n+1): k = (i/n-.5)*2; V.append((xo+k*g+.004*math.sin(t*9), y, z-(.004 if ad == "kravat2" else .0)-.0015*k*k)); L.append((k*g, -q, 0.))
        pin = [j*(n+1)+i for j in range(m+1) for i in range(n+1) if ic_*.6 < uz*j/m < ic_+.07]; Fk = izgara(n, m); B = coz(V, Fk, None, 60, pin, None, kutle=.07, ger=50., kes=20., bukul=.7, kend=0., mes=.0045, sur=8., ad=ad); kaydet(ad, B, Fk, L, n=n, m=m); ag_c(B, Fk, kal=.003, ic=.01) if ad == "kravat" and False else None
def yaka():
    """devrik yaka + klapalar: gövdenin üstüne oturan, ense çizgisinden katlanan ikinci kat"""
    A, F, _ = oku("ceket"); d = np.load(SIM+"ceket.npz"); G = d["izg"]; na, ns = int(d["na"]), int(d["ns"]); N = np.zeros_like(A)
    for f in F: q = np.cross(A[f[2]]-A[f[0]], A[f[3]]-A[f[1]]); N[list(f)] += q
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; N *= np.sign((N*(A-np.array((0, 0, -.235)))*(1, 0, 1)).sum(1))[:, None]; V, L, FF = [], [], []
    P = lambda j, i: (lambda a, b: A[G[a, i]]*(1-b)+A[G[a+1, i]]*b)(int(j), j-int(j)); Nn = lambda j, i: N[G[int(round(j)), i]]
    # yaka: her ense sütununda kesit
    i0, i1 = 3, na-3; K = [(0., 0., -.004), (0., .010, -.005), (0., .019, -.003), (0., .0245, .002), (0., .0245, .008)]; JJ = [1.2, 2.0, 2.9, 3.7, 4.4, 5.0]; nk = len(K)+len(JJ)
    for i in range(i0, i1+1):
        t = (i-i0)/(i1-i0); u = abs(2*t-1); kis = 1-.22*u**4; x = A[G[0, i]][0]; arka = A[G[0, i]][2] < -.25; kb = .0105*sum(math.exp(-((x-c)/.026)**2) for c in (-.055,)) if arka else 0.; kb = min(kb, .011); yay = i*.011; b = 0.; on = None
        for q in range(nk):
            if q < len(K): _, h, o = K[q]; n = Nn(1, i)*(1, 0, 1); n = n/max(1e-6, np.linalg.norm(n)); p = P(0, i)+np.array((0, h*kis, 0))+n*(o+kb*(q/len(K)))
            else: j = 1.0+(JJ[q-len(K)]-1.0)*kis*(1.06 if arka else 1.); p = P(j, i)+Nn(j, i)*(.0085+kb*.9-.0025*(q-len(K))/len(JJ))+np.array((0, .0045*max(0., 1-(q-len(K))/2), 0))
            b += 0. if on is None else np.linalg.norm(p-on); on = p; V.append(p); L.append((yay, -b, 0.))
    m = i1-i0; FF += [(i*nk+q, i*nk+q+1, (i+1)*nk+q+1, (i+1)*nk+q) for i in range(m) for q in range(nk-1)]
    # klapalar: ön kenardan dışa katlanır, göğüste kapanır
    for s in (0, 1):
        b0 = len(V); J = ns+17; nq = 7
        for j in range(1, J+1):
            t = (j-1)/(J-1); en = .074*(1-t)**.75*(1 if t > .16 else .72+.28*(t/.16))+.004
            for q in range(nq+1):
                w = q/nq*en/.0112; i = min(w, 14.); i = i if s == 0 else na-i; a_ = int(min(na-1, math.floor(i))); f_ = i-a_; p = A[G[j, a_]]*(1-f_)+A[G[j, a_+1]]*f_; n = N[G[j, a_]]; p = p+n*(.0075 if q else .0015)+np.array((0, .008*(q/nq)*(1-t), 0)); V.append(p); L.append((2.+s+q/nq*en, -j*.0125, 0.))
        fs = [(b0+(j)*(nq+1)+q, b0+(j+1)*(nq+1)+q, b0+(j+1)*(nq+1)+q+1, b0+j*(nq+1)+q+1) for j in range(J-1) for q in range(nq)]; FF += fs
    V = np.array(V); C = np.array((0, 0, -.235)); FY = []      # yüz yönü dışa
    for f in FF: n = np.cross(V[f[2]]-V[f[0]], V[f[3]]-V[f[1]]); FY.append(f if (n*(V[list(f)].mean(0)-C)*(1, .4, 1)).sum() > 0 else f[::-1])
    kaydet("yaka", V, FF if sum(a != b for a, b in zip(FY, FF)) < len(FF)/2 else [f[::-1] for f in FF], L)
def camasir():
    """hasır sepetten taşan çamaşır: havlu, tişört, gömlek sırayla düşer. Yerel: sepet kökü"""
    def sepet():
        kutu_c((3, .1, 3), (0, -.05, 0), pah=0); kure_c((.178, .105, .178), (0, .345, 0), sur=20.); boru_c([(.193*math.cos(TAU*i/28), .425, .193*math.sin(TAU*i/28)) for i in range(29)], .012, sur=25.); boru_c([(.181*math.cos(TAU*i/28), .30, .181*math.sin(TAU*i/28)) for i in range(29)], .016, sur=10.); boru_c([(.187*math.cos(TAU*i/28), .365, .187*math.sin(TAU*i/28)) for i in range(29)], .016, sur=10.)
        kutu_c((.1, 2, 3), (-.33, 1, 0), pah=0); kutu_c((3, 2, .1), (0, 1, .43), pah=0)
    ON = []
    def duser(ad, P, F, yer, don, buz, kare=80, **a):
        temiz(); sepet(); [ag_c(v, f, kal=.006, ic=.02, sur=20.) for v, f in ON]; c, s = math.cos(math.radians(don)), math.sin(math.radians(don)); V = []
        for x, z in P:
            q = buz; xx, zz = x*q, z*q; y = .035*math.sin(x*26+z*9)+.03*math.sin(z*21-x*12)+.05*noise.noise(Vector((x*7, z*7, don))); V.append((xx*c+zz*s+yer[0], yer[1]+y, -xx*s+zz*c+yer[2]))
        A = coz(V, F, [(x, 0., z) for x, z in P], kare, None, None, kutle=.06, ger=25., kes=5., bukul=a.get("b", .25), kend=.0045, mes=.0045, sur=25., ad=ad); A = yumusat(A, F, 1, .3); ON.append((A, F)); kaydet(ad, A, F, [(x, 0., z) for x, z in P])
    # havlu
    nx, nz = 40, 66; P = [((i/nx-.5)*.42, (j/nz-.5)*.74) for j in range(nz+1) for i in range(nx+1)]; duser("havlu", P, izgara(nx, nz), (.120, .60, -.05), 62., .90, b=.6)
    # tişört: tek kalıp (gövde + kollar + yaka oyuğu)
    T_ = [(-.23, .33), (-.23, -.12), (-.33, -.02), (-.41, -.12), (-.27, -.31), (-.085, -.345)]+[(.085*math.cos(math.pi+math.pi*i/8), -.345+.075*abs(math.sin(math.pi*i/8))) for i in range(1, 8)]+[(.085, -.345), (.27, -.31), (.41, -.12), (.33, -.02), (.23, -.12), (.23, .33)]
    P, F, _ = kesim(T_, .0135); duser("tisort", P, F, (.03, .72, -.06), -38., .72, b=.18)
    G = [(-.20, .28), (-.20, -.22), (.20, -.22), (.20, -.14), (.52, .02), (.48, .11), (.20, .00), (.20, .28)]; P, F, _ = kesim(G, .0135); duser("gomlek", P, F, (-.05, .80, -.04), 28., .66, b=.18)
def tisort():
    """sepetin ağzından odaya doğru sarkan tişört: yaka ve iki kısa kol dışarıda, etek ucu sepetin içinde (biçimi tek bakışta okunur)"""
    temiz(); kutu_c((3, .1, 3), (0, -.05, 0), pah=0); kure_c((.178, .105, .178), (0, .345, 0), sur=20.); kutu_c((.1, 2, 3), (-.33, 1, 0), pah=0); kutu_c((3, 2, .1), (0, 1, .43), pah=0)
    [boru_c([(r*math.cos(TAU*i/28), y, r*math.sin(TAU*i/28)) for i in range(29)], .014, sur=22.) for r, y in ((.195, .428), (.191, .39), (.187, .35), (.183, .31), (.179, .27), (.175, .22), (.170, .17))]
    Vh, Fh, _ = oku("havlu"); ag_c(Vh, Fh, kal=.006, ic=.02, sur=20.)
    T_ = [(-.21, .33), (-.215, -.10), (-.315, -.015), (-.395, -.115), (-.25, -.305), (-.085, -.345)]+[(.085*math.cos(math.pi+math.pi*i/8), -.345+.085*abs(math.sin(math.pi*i/8))) for i in range(1, 8)]+[(.085, -.345), (.25, -.305), (.395, -.115), (.315, -.015), (.215, -.10), (.21, .33)]
    P, F, _ = kesim(T_, .0125); q = .88; c, s = math.cos(math.radians(DON)), math.sin(math.radians(DON)); V = []
    for x, z in P:
        # z: boy (yaka -), dışarı doğru; içte kalan yarı sepetin içinde katlanır, dışarıdaki yarı kenardan aşağı eğik başlar
        d = .125-z*q; w = x*q*(.93 if z > 0 else 1.); y = .535+.018*math.sin(x*23+z*8)+.022*noise.noise(Vector((x*6, z*6, 3.)))+(-.55*max(0., d-.235) if d > .235 else 0.)
        if z > 0: d = .125-z*q*.62; y += .05*math.sin(z*38)
        V.append((d*c+w*s, y, -d*s+w*c))
    A = coz(V, F, [(x*.93, 0., z*.93) for x, z in P], 95, None, None, kutle=.09, ger=30., kes=8., bukul=.55, kend=.0045, mes=.0045, sur=30., ad="tisort"); A = yumusat(A, F, 2, .3); kaydet("tisort", A, F, [(x, 0., z) for x, z in P])
DON = 14.
if __name__ == "__main__":
    for ad in sys.argv[1].split(","): globals()[ad]()
