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
    temiz(); yatak_carpan(); nx, nz = 136, 156; u0, u1, v0, v1 = -0.68, 0.80, -0.36, 1.30; V, R, H = [], [], []
    a = math.radians(4.)
    for j in range(nz+1):
        for i in range(nx+1):
            u = u0+(u1-u0)*i/nx; v = v0+(v1-v0)*j/nz; R.append((u, 0.60, v)); x = u*math.cos(a)+v*math.sin(a)*0.6; zz = -u*math.sin(a)*0.55+v
            x *= 0.965; zz = zz*0.955+0.02                                   # boyundan kısa serilir: fazlası kat olur
            V.append((x, 0.60+0.030*g_(u, v, 1., 2.6)+0.022*g_(u+0.6*v, v, 4., 5.), zz))
    d1 = kure_c((0.15, 0.20, 0.30), (-0.14, 0.52, 0.10), sur=20.); d2 = kure_c((0.11, 0.13, 0.42), (0.17, 0.50, 0.34), sur=20.)      # bacaklar: çekilince çöken diz izi
    oynat(d1, [(34, (0, 0, 0)), (62, (0.03, -0.15, 0.06))]); oynat(d2, [(34, (0, 0, 0)), (62, (0.0, -0.13, 0.02))])
    F = izgara(nx, nz); H = np.array(V); pin = {}
    # kapı yanındaki üst köşe avuçlanıp ayak ucuna çekilir: çapraz gergi katları
    for k, (u, y, v) in enumerate(R):
        r = math.hypot(u-0.40, v+0.30)
        if r < 0.045: pin[k] = 1.
    for k in pin: H[k] += (-0.10, 0.035, 0.17)
    A = coz(V, F, R, 46, pin, H, (24, 44), kutle=0.10, ger=35., kes=9., bukul=1.6, kend=0.0065, mes=0.007, sur=25., ad="battaniye1")
    # bırakılır, çöker
    temiz(); yatak_carpan(); d1 = kure_c((0.15, 0.20, 0.30), (-0.14, 0.52, 0.10)); d2 = kure_c((0.11, 0.13, 0.42), (0.17, 0.50, 0.34))
    oynat(d1, [(1, (0.012, -0.06, 0.02)), (14, (0.03, -0.155, 0.06))]); oynat(d2, [(1, (0, -0.05, 0)), (14, (0, -0.13, 0.02))])
    B = coz(A, F, R, 60, None, kutle=0.10, ger=35., kes=9., bukul=1.6, kend=0.0065, mes=0.007, sur=30., ad="battaniye2")
    B = yumusat(B, F, 2, .35); kaydet("battaniye", B, F, [(r[0], 0., r[2]) for r in R], kenar=np.array([u0, u1, v0, v1]), n=np.array([nx, nz]))
def carsaf():
    """battaniyenin baş kenarını saran ince çarşaf: iki kat (uç içe kıvrık)"""
    temiz(); yatak_carpan(); B, F, L = oku("battaniye"); d = np.load(SIM+"battaniye.npz"); nx0, nz0 = [int(q) for q in d["n"]]; ag_c(B, F, kal=0.012, sur=25., ic=0.05)
    bas = B[:nx0+1]; X = bas[:, 0]
    nx, nz = 120, 62; W0 = 1.50; uz = 0.52; V, R, pin = [], [], []
    srt = np.argsort(X)
    for j in range(nz+1):
        for i in range(nx+1):
            u = (i/nx-0.5)*W0; v = uz*j/nz; R.append((u, 0., v)); x = u*0.985; zb = np.interp(x, X[srt], bas[srt, 2]); yb = np.interp(x, X[srt], bas[srt, 1]); r = 0.030
            # v: 0 alttan başlar → kenarı döner → üstte ayak ucuna uzanır → uçta içe kıvrılıp geri gelir
            k = 0.05; y1 = r*math.pi; ust = 0.23
            if v < k: p = (yb-r*0.6, zb+k-v)
            elif v < k+y1: a = (v-k)/r; p = (yb+r*0.4-r*math.cos(a), zb-r*math.sin(a))
            elif v < k+y1+ust: p = (yb+1.4*r+0.02, zb+(v-k-y1))
            else:
                r2 = 0.008; q = v-k-y1-ust; a = min(math.pi, q/r2); p = (yb+1.4*r+0.02-r2+r2*math.cos(a), zb+ust+r2*math.sin(a)-max(0., q-math.pi*r2))
            V.append((x, p[0]+0.05+0.006*g_(u, v, 2., 9.), p[1]+0.05*u))
            if j <= 1: pin.append(len(V)-1)
    H = np.array(V)
    A = coz(V, izgara(nx, nz), R, 90, pin, None, kutle=0.05, ger=25., kes=4., bukul=0.12, kend=0.0035, mes=0.0035, sur=25., ad="carsaf")
    A = yumusat(A, izgara(nx, nz), 1, .35); kaydet("carsaf", A, izgara(nx, nz), R, n=np.array([nx, nz]))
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
    A = coz(V, F, R, 92, None, basinc=13., bgrup=bas, kutle=0.05, ger=30., kes=6., bukul=0.10, kend=0.004, mes=0.004, sur=12., sonum=10., ad="yastik")
    kaydet("yastik", yumusat(A, F, 1, .3), F, [(r[0], 0. if r[1] < 0 else 0.7, r[2]) for r in R])
def perde(ad, xa, xb, kv, zz, w, yalt, carp, dn=1.0):
    """pilili perde: halkalardan asılır, kendi ağırlığıyla kıvrılır"""
    temiz(); [f() for f in carp]; nx, ny = kv*18, int((2.165-yalt)/0.022); V, R, pin = [], [], []; bol = (xb-xa); rn = np.random.default_rng(len(ad)); fz = rn.uniform(-.25, .25, kv*2+2)
    for j in range(ny+1):
        t = j/ny
        for i in range(nx+1):
            q = i/nx; f = TAU*kv*q; am = 0.030*(0.8+0.35*g_(q*kv*.9, 0., 3.)); R.append((q*w, -t*(2.165-yalt), 0.)); pf = f+0.5*g_(q*4., t*1.3, 7.)*min(1, t*3)*2.2
            V.append((xa+bol*q+0.010*g_(q*5., t*2., 1.)*min(1, t*4), 2.165-t*(2.165-yalt), zz+am*math.sin(pf)*(0.55+0.45*min(1, t*5))))
            if j == 0: pin.append(len(V)-1)
    F = izgara(nx, ny); A = coz(V, F, R, 70, pin, None, kutle=0.10, ger=30., kes=5., bukul=0.35, kend=0.005, mes=0.004, sur=10., hava=2.5, ad=ad)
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
    kutu_c((.40, .085, .365), (0, .460, .018), pah=.02); kutu_c((3, .1, 3), (0, -.05, 0), pah=0)
def ceket():
    """arkalığa giydirilmiş takım ceketi: gövde (önü açık, arkada yırtmaç) + iki kol; sandalyenin yerel çerçevesinde, dış yüz -z"""
    temiz(); sandalye_carpan(); na, ns, nb = 96, 11, 50; ort = na//2; YT = 36          # YT: yırtmaç bu satırdan sonra açık
    sg = lambda v, p: math.copysign(abs(v)**p, v); V, F, L, ix = [], [], [], {}
    def nokta(i, j, yan=0):
        s = min(1., j/ns); t = max(0., (j-ns)/nb); th0 = .80-.62*min(1., s*.35+t*2.2); th = th0+(TAU-2*th0)*i/na; sn, cs = math.sin(th), math.cos(th); X, Z = sg(sn, .72), sg(cs, .85)
        W = (.082+(.226-.082)*s**.85) if j <= ns else .226-.012*math.sin(math.pi*min(1, t*1.4))+.016*t; D = (.052+(.066-.052)*s) if j <= ns else .066+.004*t
        x = W*X; z = -.246+D*Z; y = .972-.26*max(0., abs(x)-.080)-.075*s*abs(Z)**1.5-(.035*(1-s)*max(0., cs))
        if j > ns: y0 = y; y = y0+(.262-y0)*t; z += .012*t*(1 if cs < 0 else -.4)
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
    V = np.array(V); nz = np.array([[noise.noise(Vector(v)*9.)*.004, 0, noise.noise(Vector(v)*7.+Vector((5, 0, 0)))*.006] for v in V]); V0 = V+nz*np.clip((.90-V[:, 1])*6, 0, 1)[:, None]
    pin = {k: .9 for (i, j, q), k in ix.items() if j <= 1}
    A = coz(V0, F, V, 70, pin, None, kutle=.09, ger=45., kes=16., bukul=1.4, kend=.004, mes=.004, sur=25., sonum=12., ad="ceket")
    A = yumusat(A, F, 1, .3); kaydet("ceket", A, F, L, na=na, ns=ns, nb=nb, izg=np.array([[ix[(i, j, 0)] for i in range(na+1)] for j in range(ns+nb+1)]))
    # kollar: üst halka gövdenin omuz ucuna iğneli
    for s, ad in ((1, "kol_sag"), (-1, "kol_sol")):
        temiz(); sandalye_carpan(); ag_c(A, F, kal=.004, ic=.012, sur=10.); n, m = 34, 46; om = A[[ix[(int(na*(.25 if s > 0 else .75))+q, ns, 0)] for q in range(-3, 4)]].mean(0); V, Lk, pin = [], [], {}; top = 0.
        yol = []; p = np.array((om[0]-s*.010, om[1]-.070, om[2])); yon = math.radians(8)
        for j in range(m+1): yol.append((p.copy(), yon)); hed = math.radians(88); yon += (hed-yon)*.20; p = p+np.array((s*math.cos(yon), -math.sin(yon), .06*(j/m)*0.6))*(.62/m)
        for j, (q, y) in enumerate(yol):
            t = j/m; rv = .078*(1-t)**1.2+.062*(1-(1-t)**1.2)-.006*t; rz = .060-.006*t; e = np.array((s*math.sin(y), math.cos(y), 0.))
            for i in range(n+1):
                a = TAU*i/n-math.pi/2; V.append(tuple(q+e*rv*math.sin(a)*-1*-1+np.array((0, 0, 1.))*rz*math.cos(a)*s)); Lk.append((.8*s+(i/n)*.40, -.62*t, 0.))
                if j <= 1: pin[len(V)-1] = 1.
        Fk = izgara(n, m); V = np.array(V); dk = {}                                    # boru dikişi: ilk ve son sütun aynı köşe
        Fk = [tuple((k//(n+1))*(n+1)+(k % (n+1)) % n if k % (n+1) == n else k for k in f) for f in Fk]; W = V.copy(); nz = np.array([[noise.noise(Vector(v)*11.)*.007, 0, noise.noise(Vector(v)*8.)*.008] for v in V]); V0 = V+nz*np.clip(np.repeat(np.arange(m+1)/m, n+1)*3, 0, 1)[:, None]
        B = coz(V0, Fk, W, 70, pin, None, kutle=.08, ger=45., kes=14., bukul=.9, kend=.004, mes=.004, sur=12., sonum=12., ad=ad)
        for j in range(m+1): B[j*(n+1)+n] = B[j*(n+1)]
        kaydet(ad, yumusat(B, Fk, 1, .3) if False else B, izgara(n, m), Lk, n=n, m=m)
def kravat():
    """yakanın altından geçip sırttan sarkan kravat (yaka sonra üstüne örtülür)"""
    temiz(); sandalye_carpan(); A, F, _ = oku("ceket"); ag_c(A, F, kal=.004, ic=.02, sur=14.); [ag_c(*oku(k)[:2], kal=.004, ic=.02) for k in ("kol_sag", "kol_sol")]
    for ad, xo, ic_, dis, gen0, gen1 in (("kravat", -.088, .10, .58, .017, .043), ("kravat2", -.066, .10, .40, .015, .022)):
        n, m = 6, 90; V, L = [], []; uz = ic_+.10+dis; ust = max(A[(abs(A[:, 0]-xo) < .02)][:, 1])+.012
        for j in range(m+1):
            t = j/m; q = uz*t; g = gen0+(gen1-gen0)*max(0., (t-.35)/.65) if t < .93 else (gen1*(1-(t-.93)/.07)+.001)
            if q < ic_: y, z = ust-(ic_-q), -.196+.02*(ic_-q)
            elif q < ic_+.10: a = math.pi*(q-ic_)/.10; y, z = ust+.018*math.sin(a), -.246+.050*math.cos(a)
            else: y, z = ust-(q-ic_-.10), -.296-.020
            for i in range(n+1): k = (i/n-.5)*2; V.append((xo+k*g+.004*math.sin(t*9), y, z-(.004 if ad == "kravat2" else .0)-.0015*k*k)); L.append((k*g, -q, 0.))
        pin = [j*(n+1)+i for j in range(m+1) for i in range(n+1) if ic_*.6 < uz*j/m < ic_+.07]; Fk = izgara(n, m); B = coz(V, Fk, None, 60, pin, None, kutle=.07, ger=50., kes=20., bukul=.7, kend=0., mes=.0045, sur=8., ad=ad); kaydet(ad, B, Fk, L, n=n, m=m); ag_c(B, Fk, kal=.003, ic=.01) if ad == "kravat" and False else None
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
if __name__ == "__main__":
    for ad in sys.argv[1].split(","): globals()[ad]()
