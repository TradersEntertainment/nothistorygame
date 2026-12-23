# camasir.py : sepetteki çamaşır (sepet yereli; ağız yarıçapı .1945, ağız y .4275). Çizimle kurulur, her parça alttakinin üstüne oturur:
#   cam_gomlek (altta kabaran gömlek), cam_havlu (ağzın üstünden dışarı sarkan havlu), cam_tisort (üste atılmış tişört), cam_kol (ağızdan sarkan kol)
import sys, math; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from benz import *
g_ = lambda x, z, o, s: noise.noise(Vector((x*o, z*o, s)))
def yum(a, b, x): t = min(1., max(0., (x-a)/(b-a))); return t*t*(3-2*t)
def sirt(x, z, K):
    h = 0.
    for x0, z0, x1, z1, yk, en, kv in K:
        dx, dz = x1-x0, z1-z0; m = math.hypot(dx, dz); t = ((x-x0)*dx+(z-z0)*dz)/m; q = min(1, max(0, t/m)); y = (-(x-x0)*dz+(z-z0)*dx)/m-kv*math.sin(math.pi*q); h += yk*yum(-.12, .22, t/m)*yum(1.12, .72, t/m)/math.cosh(y/(en*(1.25 if y > 0 else .75)))**2
    return h
RA, YA = .1945, .4275
def H0(x, z): r = math.hypot(x, z); return .398+.082*(1-min(1., r/.186)**2.4)
K1 = ((-.15, -.05, .12, -.13, .020, .017, .02), (-.13, .06, .14, .05, .018, .015, -.02), (.02, -.16, .10, .14, .016, .016, .03), (-.10, .13, .06, .15, .015, .013, .01))
def H1(x, z): return H0(x, z)+sirt(x, z, K1)+.006*g_(x, z, 14., 3.)
def disk(ad, cx, cz, R, H, nt=68, nr=23, L0=(0, 0)):
    V, L = [], []
    for j in range(nr+1):
        ro = (j+.35)/(nr+.35)
        for i in range(nt):
            a = 2*math.pi*i/nt; r = R(a)*ro; x, z = cx+r*math.cos(a), cz+r*math.sin(a); V.append((x, H(x, z, ro), z)); L.append((x+L0[0], 0., z+L0[1]))
    F = [(j*nt+i, j*nt+(i+1) % nt, (j+1)*nt+(i+1) % nt, (j+1)*nt+i) for j in range(nr) for i in range(nt)]; V.append((cx, H(cx, cz, 0.), cz)); L.append((cx+L0[0], 0., cz+L0[1])); F += [(len(V)-1, (i+1) % nt, i) for i in range(nt)]; yaz(ad, V, F, L)
def yaz(ad, V, F, L):
    V = np.array(V, float); F = [tuple(f) for f in F]; n = np.zeros(3)
    for f in F: q = np.cross(V[f[1]]-V[f[0]], V[f[2]]-V[f[0]]); n += q*(np.sign(q[1]) if 0 else 1)
    if n[1] < 0: F = [f[::-1] for f in F]
    kaydet(ad, V, F, L); print(ad, len(F), "normal y", round(float(n[1]/np.linalg.norm(n)), 2), V.min(0).round(3), V.max(0).round(3))
disk("cam_gomlek", 0, 0, lambda a: .1805, lambda x, z, ro: H1(x, z)-.020*yum(.86, 1., ro))
# havlu: yığının üstünden gelir, ağzı aşar, dışarıda pilili sarkar
fi = math.radians(12); er = np.array((math.cos(fi), 0, -math.sin(fi))); et = np.array((math.sin(fi), 0, math.cos(fi))); nu, nv = 44, 66; V, L = [], []
for j in range(nv+1):
    for i in range(nu+1):
        q = i/nu*2-1; u = .150*q; v = .49*j/nv; bu = u*(1-.10*yum(.0, .16, v)); rim = math.sqrt(RA**2-min(abs(bu), .16)**2); v0 = .215; ic_ = v0-v          # v0: ağza varış
        kiv = math.sin(q*5.2+.6)+.45*math.sin(q*11.+2.1); kt = sirt(u, v, ((-.10, .0, -.05, .30, .014, .014, .01), (.02, .02, .07, .28, .012, .013, -.01), (.10, .05, .12, .25, .009, .010, .0)))
        if ic_ > .0:
            s = rim+.004-ic_; p = er*s+et*bu; y = max(H1(p[0], p[2])+.010, 0.)+kt+.004*g_(u, v, 16., 8.); k_ = yum(.055, .0, ic_); y = y*(1-k_)+(YA+.0185+.35*kt)*k_
        else:
            d = -ic_; r_ = .021; ya = r_*math.pi*.5
            if d < ya: a = d/r_; s = rim+.004+r_*math.sin(a); y = YA+.0185-r_*(1-math.cos(a))
            else: h = d-ya; s = rim+.004+r_+.0045+.050*h*(.9+kiv)+.004*yum(0, .05, h); y = YA+.0185-r_-h*.99
            p = er*s+et*(bu*(1-.12*yum(0, .2, d)))
        V.append((p[0], y, p[2])); L.append((u, 0., v-.215))
F = [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)]; yaz("cam_havlu", V, F, L)
from mathutils.bvhtree import BVHTree
B = [BVHTree.FromPolygons([tuple(map(float, q)) for q in d["V"]], [tuple(int(i) for i in f if i >= 0) for f in d["F"]]) for d in (np.load(SIM+a+".npz") for a in ("cam_gomlek", "cam_havlu"))]
def ust(x, z): h = [b.ray_cast(Vector((x, 1., z)), Vector((0, -1, 0)), 1.) for b in B]; h = [q[0].y for q in h if q[0] is not None]; return max(h) if h else .40
from scipy.ndimage import gaussian_filter, maximum_filter
n_ = 121; ek = np.linspace(-.21, .21, n_); T = np.array([[ust(x, z) for z in ek] for x in ek]); T = gaussian_filter(maximum_filter(T, 7), 2.6)
def alt(x, z): a, b = [(q+.21)/.42*(n_-1) for q in (x, z)]; a, b = min(max(a, 0), n_-1.001), min(max(b, 0), n_-1.001); i, j = int(a), int(b); f, g = a-i, b-j; return (T[i, j]*(1-f)+T[i+1, j]*f)*(1-g)+(T[i, j+1]*(1-f)+T[i+1, j+1]*f)*g
K2 = ((-.17, .10, .02, -.02, .020, .013, .02), (-.12, -.04, .03, .10, .017, .012, -.02), (-.02, .13, .05, -.01, .014, .011, .01), (-.16, .03, -.05, .02, .012, .010, .01))
YK = (-.018, .058); yaka = lambda x, z: math.hypot((x-YK[0])/.050, (z-YK[1])/.034)
def H2(x, z, ro): return alt(x, z)+.0045+(.017*(1-ro**5)+sirt(x, z, K2)*yum(1., .72, ro))*(1-.75*math.exp(-(yaka(x, z)/1.15)**4))+.0025*g_(x, z, 20., 5.)
disk("cam_tisort", -.045, .035, lambda a: .118*(1+.10*math.sin(3*a+.6)+.07*math.sin(5*a+2.)), H2)
P = [(YK[0]+.050*math.cos(a), 0, YK[1]+.034*math.sin(a)) for a in np.linspace(0, 2*math.pi, 49)[:-1]]; D = np.load(SIM+"cam_tisort.npz"); bt = BVHTree.FromPolygons([tuple(map(float, q)) for q in D["V"]], [tuple(int(i) for i in f if i >= 0) for f in D["F"]])
YY = np.array([(x, bt.ray_cast(Vector((x, 1., z)), Vector((0, -1, 0)), 1.)[0].y+.0022, z) for x, _, z in P])
from scipy.ndimage import gaussian_filter1d
YY[:, 1] = np.maximum(gaussian_filter1d(YY[:, 1], 4., mode="wrap"), YY[:, 1]-.0010); np.save(SIM+"cam_yaka.npy", YY)
# kol: tişörtten çıkıp ağzın üstünden sarkan yassı boru
f2 = math.radians(-66); e2 = np.array((math.cos(f2), 0, -math.sin(f2))); t2 = np.array((math.sin(f2), 0, math.cos(f2))); H = []; m = 26
for s, y, w, k in ((.095, .478, .046, .008), (.125, .474, .050, .010), (.155, .465, .053, .010), (.182, .4585, .055, .0085), (.203, .4535, .056, .008), (.2175, .4390, .056, .008), (.2235, .415, .056, .009), (.2255, .385, .057, .010), (.2270, .350, .058, .0105), (.2280, .322, .0585, .0100), (.2283, .3135, .0590, .0112), (.2285, .3000, .0590, .0112), (.2285, .2965, .0575, .0080)):
    H.append((s, y, w, k))
H = np.array(H); tt = np.linspace(0, len(H)-1, 34); H = np.stack([np.interp(tt, np.arange(len(H)), H[:, q]) for q in range(4)], 1); H = np.concatenate([H[:1], (H[:-2]+2*H[1:-1]+H[2:])/4, H[-1:]]); S = []
for j, (s, y, w, k) in enumerate(H):
    a = H[min(j+1, len(H)-1)]-H[max(j-1, 0)]; tg = e2*a[0]+np.array((0, a[1], 0)); tg /= np.linalg.norm(tg); nn = np.cross(t2, tg); nn *= 1 if nn@(e2+np.array((0, 1., 0))) > 0 else -1; c = e2*s+np.array((0, y, 0)); S.append([tuple(c+t2*w*math.copysign(abs(math.cos(b))**.8, math.cos(b))+nn*(k*math.copysign(abs(math.sin(b))**.9, math.sin(b))+.0035*math.sin(3.2*math.cos(b)+j*.09)*yum(3, 10, j))) for b in np.linspace(0, 2*math.pi, m+1)[:-1]])
np.save(SIM+"cam_kol.npy", np.array(S))
