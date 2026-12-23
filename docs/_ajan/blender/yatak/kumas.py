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
    nx, nz = 120, 62; ua, ub = -.585, .745; uz = 0.50; V, R, pin = [], [], []; r = .0118; k = .13; y1 = r*math.pi
    for j in range(nz+1):
        for i in range(nx+1):
            u = ua+(ub-ua)*i/nx; v = uz*j/nz; R.append((u, 0., v)); ust = .23+.016*math.sin(u*4.2+.6)+.010*math.sin(u*9.1+2.); n0 = bk(N, u, 0.); n0 /= np.linalg.norm(n0); t0 = bk(G, u, .02)-bk(G, u, 0.); t0 /= max(np.linalg.norm(t0), 1e-6); kt = lambda f, e, en, k0: math.exp(-(((v-k-y1)-(k0+e*(u-f)))/en)**2)      # elin bıraktığı eğik, uzun katlar
            w_ = max(0., min(1., (v-k-y1)/.04))*(.35+.65*max(0., min(1., (k+y1+ust+.02-v)/.05))); ek = w_*(.0125*kt(-.30, .34, .018, .09)*max(0., 1-abs(u+.22)/.36)+.0140*kt(.28, -.42, .021, .11)*max(0., 1-abs(u-.24)/.34)+.0095*kt(.05, .10, .016, .16)*max(0., 1-abs(u-.02)/.42)+.0034*(1+g_(u, v, 2., 5.))+.0045*max(0., g_(u*1.6+v*.8, v*2.6, 5., 9.)))
            if v < k: s = k-v; p = bk(G, u, s)-bk(N, u, s)*(r-.0010*min(1., s/.05))
            elif v < k+y1: a = (v-k)/r; p = bk(G, u, 0.)-n0*r*math.cos(a)-t0*r*math.sin(a)
            elif v < k+y1+ust: s = v-k-y1; p = bk(G, u, s)+bk(N, u, s)*(r+ek)
            else:      # ucu içe kıvrık ikinci kat
                r2 = .0028; q = v-k-y1-ust; a = min(math.pi, q/r2); s = ust+r2*math.sin(a)-max(0., q-math.pi*r2); p = bk(G, u, s)+bk(N, u, s)*(r-r2+r2*math.cos(a)+ek)
            V.append(tuple(p))
            if j <= 1: pin.append(len(V)-1)
    A = yumusat(np.array(V), izgara(nx, nz), 3, .45); kaydet("carsaf", A, izgara(nx, nz), R, n=np.array([nx, nz]))
def yastik():
    """iki yüzü dikili kılıf, şişirilir; kapı yanındaki ağzı açık, içeride baş izi"""
    temiz(); yatak_carpan(); kutu_c((1.12, 0.6, 0.05), (0, 0.80, -1.035), pah=0.01)
    nx, nz = 74, 48; W0, D0 = 0.72, 0.50; ag = 0.060; V, R, F, ix = [], [], [], {}; bas = {}
    for y in (0, 1):
        for j in range(nz+1):
            for i in range(nx+1):
                u = (i/nx-0.5)*W0; v = (j/nz-0.5)*D0; kn = i in (0, nx) or j in (0, nz)      # dört kenar dikili: ağız yatağın kenarında yırtık gibi görünüyordu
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
def perde(ad, xa, xb, kv, zz, w, yalt, carp, dn=1.0, gen=.029):
    """pilili perde: halkalardan asılır, kendi ağırlığıyla kıvrılır"""
    temiz(); [f() for f in carp]; nx, ny = kv*16, int((2.165-yalt)/0.030); V, R, pin = [], [], []; bol = (xb-xa); rn = np.random.default_rng(len(ad)); fz = rn.uniform(-.25, .25, kv*2+2)
    for j in range(ny+1):
        t = j/ny
        for i in range(nx+1):
            q = i/nx; f = TAU*kv*q; am = gen*(0.80+1.0*g_(q*kv*.9, t*.8, 3.))*(1+.22*t); R.append((q*w, -t*(2.165-yalt), 0.)); pf = f+1.5*g_(q*2.6, .5, 7.)*4*q*(1-q)*2+2.2*g_(q*2.4, t*.9, 7.)*min(1, t*2.2)+.5*math.sin(t*2.0+q*4)*min(1, t*2)
            V.append((xa+bol*q+0.010*g_(q*5., t*2., 1.)*min(1, t*4), 2.165-t*(2.165-yalt), zz+am*math.sin(pf)*(0.55+0.45*min(1, t*5))))
            if j == 0: pin.append(len(V)-1)
    F = izgara(nx, ny); A = coz(V, F, R, 60, pin, None, kutle=0.10, ger=30., kes=5., bukul=2.0, kend=0., mes=0.004, sur=10., hava=2.5, kalite=5, ad=ad)
    kaydet(ad, yumusat(A, F, 5, .5), F, [(r[0], r[1], 0.) for r in R], n=np.array([nx, ny]))
def perde_sol(): perde("perde_sol", -0.86, -0.39, 6, -1.705, 1.05, 0.10, [lambda: kutu_c((4, 2.6, 0.1), (0, 1.3, -1.850), pah=0), lambda: kutu_c((0.45, 0.50, 0.40), (-0.45, 0.25, -1.45), pah=0.006), lambda: kutu_c((1.13, 1.05, 0.07), (-1.32, 0.52, -1.75), pah=0.01)])
def perde_sag(): perde("perde_sag", 0.775, 0.938, 4, -1.690, 0.72, 0.12, [lambda: kutu_c((4, 2.6, 0.1), (0, 1.3, -1.850), pah=0), lambda: kutu_c((1.0, 2.1, 0.55), (1.455, 1.05, -1.51), pah=0.004)])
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
def tepe(x):
    """sandalyenin tepe kayıtının üst çizgisi (oda.py sandalye_ ile aynı)"""
    u = max(-1., min(1., x/.186)); return .928+.074*math.cos(math.pi*u/2)**1.3
def sandalye_carpan(tam=True):
    for s in (-1, 1): boru_c([(s*.190, 0, -.225), (s*.178, .44, -.185), (s*.172, .925, -.257)], .0165, sur=30.)
    for q in (.62, .75, .88): kutu_c((.36, .062, .024), (0, q, -.215-(q-.6)*.13), pah=.008, sur=25.)
    for i in range(12): x = -.17+.34*(i+.5)/12; kutu_c((.034, .10, .026), (x, tepe(x)-.056, -.2575), pah=.009, sur=30.)
    kutu_c((.42, .060, .345), (0, .478, .037), pah=.02, sur=20.); kutu_c((3, .1, 3), (0, -.05, 0), pah=0)
def ceket():
    """arkalığa asılmış boş takım ceketi. Sandalyenin yerel çerçevesinde dış yüz -z. Yakanın içinden kayıtın tepesi görünür; omuzlar dikmede
       biter, uçları çöker; gövde boştur (ön ve arka parça arkalığa yaslanır). Çizilen duruştan başlayıp uzun kumaş benzetimiyle sarkar."""
    temiz(); DN = os.environ.get("DN", ""); sandalye_carpan(); na, ns, nb = 96, 11, 50; ort = na//2; YT = 37
    sg = lambda v, p: math.copysign(abs(v)**p, v); V, F, L, ix = [], [], [], {}; _yay = {}; OM = .222
    def aci(i, j, th0, W_, D_):
        if j not in _yay:
            T_ = np.linspace(th0, TAU-th0, 721); X_ = np.sign(np.sin(T_))*abs(np.sin(T_))**.72*W_; Z_ = np.sign(np.cos(T_))*abs(np.cos(T_))**.85*D_; q = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X_), np.diff(Z_)))]); _yay[j] = np.interp(np.linspace(0, q[-1], na+1), q, T_)
        return float(_yay[j][i])
    def nokta(i, j, yan=0):
        s = min(1., j/ns); t = max(0., (j-ns)/nb); th0 = .80-.62*min(1., s*.35+t*2.2); W = (.088+(OM-.088)*s**.85); th = aci(i, j, th0, W, .046); sn, cs = math.sin(th), math.cos(th); X, Z = sg(sn, .72), sg(cs, .85)
        D = .034+.006*s
        x = W*X; z = -.258+D*Z
        # omuz: kayıtın üstüne oturur, dikmeden sonra dik iner. Ense ortada kayıtın 5 cm altında kalır, önde açık
        ax = abs(x); y = tepe(x)+.012-.55*max(0., ax-.176)-.10*max(0., ax-.176)/.05
        if j <= ns: k = max(0., 1-(ax/.088)**2) if ax < .088 else 0.; y -= (.058*k*(1-s) if Z < 0 else .075*k*(1-s))+.052*s*abs(Z)**1.4
        else: y = tepe(x)+.012-.55*max(0., ax-.176)-.10*max(0., ax-.176)/.05-.052*abs(Z)**1.4; y = min(y, .965)
        if j > ns: y0 = y; y = y0+(.268-y0)*t; on = max(0., Z); z += on*.050*min(1., t*2.4)-.016*max(0., -Z)*(1-math.exp(-t*4))
        if yan: x += .010*yan*(-1); z -= .0015*yan
        return (x, y, z)
    for j in range(ns+nb+1):
        for i in range(na+1):
            if i == ort and j > ns+YT: ix[(i, j, 0)] = len(V); V.append(nokta(i, j, 1)); ix[(i, j, 1)] = len(V); V.append(nokta(i, j, -1)); L += [None, None]
            else: ix[(i, j, 0)] = ix[(i, j, 1)] = len(V); V.append(nokta(i, j)); L.append(None)
    for j in range(ns+nb):
        for i in range(na): F.append((ix[(i, j, 0)], ix[(i, j+1, 0)], ix[(i+1, j+1, 0)], ix[(i+1, j, 0)]) if i != ort else (ix[(i, j, 1)], ix[(i, j+1, 1)], ix[(i+1, j+1, 0)], ix[(i+1, j, 0)]))
    ref = [Vector(nokta(i, ns+6)) for i in range(na+1)]; yay = [0.]
    for i in range(na): yay.append(yay[-1]+(ref[i+1]-ref[i]).length)
    for i in range(na+1):
        b = 0.
        for j in range(ns+nb+1):
            if j: b += (Vector(nokta(i, j))-Vector(nokta(i, j-1))).length
            for q in (0, 1): L[ix[(i, j, q)]] = (yay[i]-yay[ort], -b, 0.)
    rx = np.array([q.x for q in ref]); rz = np.array([q.z for q in ref]); ya = np.array(yay)-yay[ort]
    for (i, j, q), k in ix.items():
        if j < ns+6:
            arka_ = V[k][2] < -.258; m_ = (rz < -.258) if arka_ else (rz >= -.258); c_ = [c for c in range(na+1) if m_[c] and (arka_ or (c < ort) == (i < ort))]; c_.sort(key=lambda c: rx[c]); g_x = float(np.interp(V[k][0], rx[c_], ya[c_])); w_ = min(1., (ns+6-j)/4); L[k] = (L[k][0]*(1-w_)+g_x*w_, L[k][1], 0.)
    V = np.array(V); G = np.array([[ix[(i, j, 0)] for i in range(na+1)] for j in range(ns+nb+1)])
    for _ in range(14):
        P_ = V[G]; w_ = np.exp(-((np.arange(ns+nb+1)-ns)/2.6)**2)[:, None, None]; Q_ = P_.copy(); Q_[1:-1] = (P_[:-2]+P_[2:])/2; Q_[:, 1:-1] = (Q_[:, 1:-1]*2+P_[:, :-2]+P_[:, 2:])/4; V[G] = P_+(Q_-P_)*w_*.6
    N = np.zeros_like(V)
    for f in F: q = np.cross(V[f[2]]-V[f[0]], V[f[3]]-V[f[1]]); N[list(f)] += q
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; N *= np.sign((N*(V-np.array((0, 0, -.250)))*(1, 0, 1)).sum(1))[:, None]
    # döküm tohumu: dikme uçlarından eteğe açılan iki derin pile, ortada gevşek bel
    for (i, j, q), k in ix.items():
        x, y, zz = V[k]; t = min(1., max(0., (.93-y)/.62)); ar = 1. if zz < -.258 else .5; h = 0.
        for x0, k_, g in ((-.150, .10, .026), (-.055, .02, .016), (.075, -.03, .018), (.165, -.09, .028)): d = (x-x0*(1+.35*t))/(.020+.022*t); h += g*t**.8*math.exp(-d*d)
        h -= .012*t*ar; h += .010*noise.noise(Vector((x*7., y*3.2, zz*5.+3.)))*min(1., t*2.5); V[k] += N[k]*h
    for (i, j, q), k in ix.items():
        if j > ns+YT and ort-3 <= i <= ort+3: V[k][2] -= .004*(1 if q == 0 and i >= ort else -.4)*min(1., (j-ns-YT)/3)
    pin = {k: (1. if j <= ns-2 or abs(V[k][0]) < .150 else .5) for (i, j, q), k in ix.items() if (j <= ns+1 and abs(V[k][0]) < .172)}
    A = coz(V, F, V, int(os.environ.get("KR", 40)), pin, None, hava=4., kutle=.26, ger=60., kes=16., bukul=float(os.environ.get("BUK", 6.0)), kend=.004, mes=.004, sur=14., sonum=10., kalite=8, ad="ceket")
    A = yumusat(A, F, 2, .40); ax = abs(A[:, 0]); w_ = np.clip((A[:, 1]-.80)/.07, 0, 1); A[:, 0] = np.sign(A[:, 0])*np.where(ax > .160, .160+(ax-.160)*(1-.72*w_), ax); A = yumusat(A, F, 2, .40)      # omuz ucu kol başının içinde kalsın
    kaydet("ceket"+DN, A, F, L, na=na, ns=ns, nb=nb, izg=G)
    if DN: return
    kollar()
def kollar():
    """boş kollar: omuz ucundan yassı sarkar. Yol gövdenin o yükseklikteki yan sınırının dışından çizilir (gövdeye girmez), kısa benzetimle oturur"""
    A, F, _ = oku("ceket"); d = np.load(SIM+"ceket.npz"); izg = d["izg"]; na, ns = int(d["na"]), int(d["ns"])
    for s, ad in ((1, "kol_sag"), (-1, "kol_sol")):
        temiz(); n, m = 32, 50; uz = .600; ys = np.linspace(.20, 1.02, 83); zc = -.262 if s > 0 else -.250
        gv = np.array([max([0.]+[float(v) for v in (A[(abs(A[:, 1]-y) < .02) & (abs(A[:, 2]-zc) < .075)][:, 0]*s)]) for y in ys]); gv = np.where(ys < .30, gv[(ys > .30) & (ys < .34)].max(), gv); gv = np.maximum(gv, np.concatenate([gv[2:], gv[-2:]])); k_ = np.ones(9)/9; gv = np.convolve(np.pad(gv, 4, mode='edge'), k_, 'valid')
        V, Lk, pin, yol = [], [], {}, []; q = np.array((s*.140, tepe(.140)-.020, zc)); ac = math.radians(24)
        for j in range(m+1):
            t = j/m; yol.append(q.copy()); hedef = float(np.interp(q[1]-.03, ys, gv))+.017; fark = hedef-abs(q[0]); hd = math.radians(90)-max(-.35, min(1.15, fark*14.)); ac += (hd-ac)*.42; q = q+np.array((s*math.cos(ac), -math.sin(ac), (.10*max(0., t-.25) if s > 0 else -.03*t)))*(uz/m)
        yol = np.array(yol); tw = .30 if s > 0 else -.22; print("KOL", ad, "uc", yol[-1].round(3))
        for _ in range(3): yol[1:-1] = (yol[:-2]+2*yol[1:-1]+yol[2:])/4
        for j in range(m+1):
            t = j/m; q = yol[j]; tn = yol[min(j+1, m)]-yol[max(j-1, 0)]; tn /= np.linalg.norm(tn); b = np.array((0, 0, 1.)); b = b-tn*b.dot(tn); b /= np.linalg.norm(b); c = np.cross(tn, b); fi = tw*max(0., t-.2); b, c = b*math.cos(fi)+c*math.sin(fi), c*math.cos(fi)-b*math.sin(fi)
            k = 1.-.18*t; g0 = min(1., t*6.); g0 = g0*g0*(3-2*g0); ry_ = .034+.042*g0; rx_ = .008+.014*g0
            for i in range(n+1):
                a = TAU*i/n; dis = c*math.cos(a)*rx_*s+b*math.sin(a)*ry_; yn = dis/np.linalg.norm(dis); h = 0.
                # boş kolun kırıkları: dirsek içinde üç çapraz çekme, boyunca iki uzun oluk
                for t0, eg, gu in ((.17, .9, .0050), (.40, .7, .0050), (.47, -.6, .0060), (.54, .5, .0045), (.80, -.5, .0030)): d_ = (t-t0-eg*.05*math.cos(a+.6))/.020; h += gu*math.exp(-d_*d_)
                h += (-.0060*math.exp(-((math.cos(a-.35)-1)/.10)**2)-.0050*math.exp(-((math.cos(a-math.pi+.5)-1)/.12)**2)+.007*noise.noise(Vector((math.cos(a)*1.3+s*4, math.sin(a)*1.3, t*4.))))*g0
                V.append(q+dis*k+yn*h); Lk.append((.8*s+(i/n)*.40, -uz*t, 0.))
                if j <= 5: pin[len(V)-1] = 1.
        Fk = izgara(n, m); V = np.array(V); V[n::n+1] = V[0::n+1]; Fk = [tuple((k//(n+1))*(n+1)+(k % (n+1)) % n if k % (n+1) == n else k for k in f) for f in Fk]
        B = coz(V, Fk, V, int(os.environ.get("KRK", 12)), pin, None, kutle=.12, ger=160., kes=30., bukul=1.5, kend=0., mes=.004, sur=8., sonum=12., kalite=12, ad=ad); B = yumusat(B, Fk, 2, .35)
        for j in range(m+1): B[j*(n+1)+n] = B[j*(n+1)]
        kaydet(ad, B, izgara(n, m), Lk, n=n, m=m)
def corap():
    """iki çorap: iki katlı kapalı kalıp (ağzı açık), havada kıvrılıp yere bırakılır; biri ayağın üstüne katlanmış, öbürü bileği yığılmış"""
    ark = lambda cx, cz, rr, a0, a1, n: [(cx+rr*math.cos(math.radians(a0+(a1-a0)*i/n)), cz+rr*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    K_ = [(-.040, -.165), (.040, -.165), (.0405, -.110), (.041, -.060)]+ark(.064, -.060, .023, 180, 90, 4)+[(.100, -.036), (.140, -.034)]+ark(.146, .006, .040, -88, 88, 8)+[(.100, .047), (.050, .048)]+ark(.004, .003, .046, 82, 182, 7)+[(-.041, -.070), (-.040, -.120)]
    P, F0, _ = kesim(K_, .0088); P = np.asarray(P); F0 = [tuple(int(i) for i in f if i >= 0) for f in F0]; e = {}
    F0 = [f if (P[f[1]][1]-P[f[0]][1])*(P[f[2]][0]-P[f[0]][0])-(P[f[1]][0]-P[f[0]][0])*(P[f[2]][1]-P[f[0]][1]) > 0 else f[::-1] for f in F0]      # üst katın yüzü yukarı baksın
    for f in F0:
        for a, b in zip(f, f[1:]+f[:1]): e[(a, b)] = 1
    ken = {a for (a, b) in e if (b, a) not in e} | {b for (a, b) in e if (b, a) not in e}; agiz = {i for i in ken if P[i][1] < -.1649}; dik = ken-({i for i in agiz if abs(P[i][0]) < .0399}); np_ = len(P); ikiz = {}; k = np_; F0 = [f for f in F0 if not all(i in dik for i in f)]      # yalnız kenar köşelerinden kurulu üçgen iki katta üst üste biner, çözücü patlar
    for i in range(np_):
        if i in dik: ikiz[i] = i
        else: ikiz[i] = k; k += 1
    F = F0+[tuple(ikiz[i] for i in f)[::-1] for f in F0]; PP = np.zeros((k, 2)); PP[:np_] = P; UST = np.zeros(k); UST[:np_] = 1.
    for i in range(np_): PP[ikiz[i]] = P[i]
    C = np.array(K_); D = np.full(k, 9.)
    for i in range(len(C)): a, b = C[i], C[(i+1) % len(C)]; ab = b-a; t = np.clip(((PP-a)@ab)/max(1e-12, ab.dot(ab)), 0, 1); D = np.minimum(D, np.linalg.norm(PP-a-t[:, None]*ab, axis=1))
    D[[i for i in range(k) if PP[i][1] < -.150]] = .012; kal = .0150*np.sqrt(1-(1-np.clip(D/.018, 0, 1))**2); isr = np.where(UST > 0, 1., -1.); isr[[i for i in dik]] = 0.
    L = [(x, 0., z-(0 if u else .6)) for (x, z), u in zip(PP, UST)]; flat = np.stack([PP[:, 0], isr*kal, PP[:, 1]], 1)
    for ad, tip in (("corap1", 0), ("corap2", 1)):
        temiz(); kutu_c((3, .1, 3), (0, -.05, 0), pah=0, sur=30.); V = flat.copy(); x, z = PP[:, 0], PP[:, 1]
        if tip == 0:      # boğaz ayağın üstüne katlanır
            z0, R_ = -.058, .020; eg = np.radians(12); u = -(z-z0)+x*math.tan(eg); a = np.clip(u, 0, None)/R_; am = math.radians(172); aa = np.minimum(a, am); kln = np.maximum(0., np.clip(u, 0, None)-am*R_)
            q = (u > 0); V[q, 2] = (z0+x*math.tan(eg)-np.sin(aa)*(R_-V[:, 1])-kln*math.cos(am))[q]; V[q, 1] = (R_-(R_-flat[:, 1])*np.cos(aa)+kln*math.sin(am))[q]; V[:, 1] += .012
        else:             # boğaz akordeon gibi yığılır, burun hafif kalkık
            q = np.clip((-.030-z)/.135, 0, 1); V[:, 1] += .012+.020*q*np.abs(np.sin(z*118.+x*9.)); V[:, 2] = np.where(z < -.030, -.030+(z+.030)*.62, z); V[:, 0] += .016*np.sin((z+.03)*26.)*q; V[:, 1] += .020*np.clip((x-.06)/.12, 0, 1)**2
        print("AG", k, len(F), flush=True); A = coz(V, F, flat, int(os.environ.get("KRC", 40)), None, None, basinc=float(os.environ.get("BAS", .6)), kutle=.15, ger=30., kes=8., bukul=.5, kend=.0035, mes=.003, sur=20., sonum=8., kalite=8, ad=ad); A = yumusat(A, F, 1, .35); kul = sorted({i for f in F for i in f}); A[:, 1] -= A[kul, 1].min()-.0016; A[[i for i in range(k) if i not in set(kul)], 1] = .01
        ey = np.array([(lambda c: 1 if (c[1] < -.143 or c[0] > .140 or math.hypot(c[0]+.018, c[1]-.030) < .034) else 0)(PP[list(f)].mean(0)) for f in F]); kaydet(ad, A, F, L, ey=ey)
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
        t = (i-i0)/(i1-i0); u = abs(2*t-1); kis = 1-.22*u**4; x = A[G[0, i]][0]; arka = A[G[0, i]][2] < -.25; kb = 0.; yay = i*.011; b = 0.; on = None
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
    V = yumusat(V, FF, 2, .35)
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
