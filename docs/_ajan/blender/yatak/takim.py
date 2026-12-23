# takim.py <battaniye,carsaf,yastik> : yatak takımının üçüncü kuruluşu (yatak uzayı, kök -1.32,0,-0.72).
#   battaniye: yatağın üstüne ve yanlarına dökülmüş biçim (boyuna/çapraz büyük katlar, dalgalı etek, ayak ucunda yuvarlak köşe külahı) → kısa benzetimle oturur → süzgeç
#   carsaf: battaniyenin üst zarfı (ışınla ölçülür) + önde yuvarlak dönüş; zarf olduğu için kendine giremez
#   yastik: ağız dudakları birbirine yaklaşır, iç yastık dudağın içinde görünür (yastik_ic)
import sys, os; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from benz import *
from mathutils.bvhtree import BVHTree
from scipy.ndimage import maximum_filter, gaussian_filter
import yumusak as ym
A_, B_, R0, UST = .556, 1.066, .050, .532; U0, U1, V0, V1 = -.665, .835, -.190, 1.275
g_ = lambda x, y, z, o=1.: noise.noise(Vector((x*o, y*o, z*o)))
def yum(a, b, x): t = np.clip((np.asarray(x, float)-a)/(b-a), 0, 1); return t*t*(3-2*t)
def taban(u, v, dal=1.):
    """kumaş yeri (u,v) → yatağı saran taban yüzeyi, dış normali ve aşağı sarkma payı"""
    cx, cz = min(max(u, -(A_-R0)), A_-R0), min(v, B_-R0); ox, oz = u-cx, v-cz; ro = math.hypot(ox, oz)
    if ro < 1e-9: return np.array((u, UST, v)), np.array((0., 1., 0.)), 0.
    dx, dz = ox/ro, oz/ro; t = min(ro/R0, math.pi/2); sar = max(0., ro-R0*math.pi/2); fi = math.degrees(math.atan2(abs(dz), abs(dx)))
    kul = .46*sar*math.exp(-((fi-45)/25)**2) if 2 < fi < 88 else 0.      # köşede külah
    s = v if fi < 45 else u; w = math.sin(s*15.+2.2*math.sin(s*4.3+.8))*.6+math.sin(s*27.+1.5)*.25+.15; yk = (1-math.exp(-((fi-45)/20)**2)) if 2 < fi < 88 else 1.
    dis = R0*math.sin(t)+(.036*math.exp(-((fi-42)/24)**2)*math.sin(t) if 2 < fi < 88 else 0.)+kul+dal*yk*(.115*sar*(.75+w))*(1. if ox > 0 or oz > 0 else .15); y = UST-R0*(1-math.cos(t))-sar*(.985 if kul < .02 else .93)
    n = np.array((dx*math.sin(t), math.cos(t), dz*math.sin(t))); X = max(cx+dx*dis, -.660); X = max(X, .5665) if ox > 0 and y < .40 and dx > .35 else X; return np.array((X, y, cz+dz*dis)), n, sar      # karyola kayıtının dışından iner
KAT = (      # x0,z0 → x1,z1, yükseklik, yarı en, kavis: uzun, yumuşak sırtlar (göz yastıktan boyuna bakar, çizgi basamaklanmaz)
    (.47, -.10, -.02, .78, .034, .050, .05), (.22, -.22, -.24, .52, .027, .044, -.04), (.50, .22, .24, 1.00, .028, .048, -.03), (-.18, -.20, -.44, .62, .024, .050, .05), (.05, .38, -.16, 1.00, .022, .052, .03), (.40, -.22, .30, .22, .018, .032, .02), (-.36, .30, -.30, .98, .017, .046, -.02))
def kabarik(x, z):
    h = .030*math.exp(-((x+.14)/.17)**2-((z-.34)/.26)**2)+.026*math.exp(-((x-.18)/.15)**2-((z-.52)/.28)**2)+.004*g_(x, z, 3., 5.)+.0022*g_(x, z, 8., 13.)      # dizlerin bıraktığı kabarıklık
    for x0, z0, x1, z1, yk, en, kv in KAT:
        dx, dz = x1-x0, z1-z0; m = math.hypot(dx, dz); t = ((x-x0)*dx+(z-z0)*dz)/m; q = min(max(t/m, 0), 1); y = (-(x-x0)*dz+(z-z0)*dx)/m-kv*math.sin(math.pi*q); e = en*(.70+.50*q)*(1.30 if y > 0 else .72); ol = float(yum(-.10, .30, t/m)*yum(1.10, .62, t/m)); h += 1.25*yk*ol/math.cosh(y/e)**2
    return h
def battaniye():
    nx, nz = 104, 106; V, R = [], []; rc = .15
    for j in range(nz+1):
        for i in range(nx+1):
            u, v = U0+(U1-U0)*i/nx, V0+(V1-V0)*j/nz; R.append((u, .6, v)); a, b = max(0., (u-(U1-rc))/rc), max(0., (v-(V1-rc))/rc); u2, v2 = u, v      # köşe yuvarlanır
            if a > 0 and b > 0: u2, v2 = U1-rc+rc*a*math.sqrt(1-b*b/2), V1-rc+rc*b*math.sqrt(1-a*a/2)
            v2 += (.055*yum(-.2, .6, u)*(1-(v-V0)/(V1-V0))**2+.010*math.sin(u*9.+1.)*(1-(v-V0)/(V1-V0))**6)      # baş kenarı kapı yanında daha çok çekilmiş
            p, n, sar = taban(u2, v2); h = kabarik(p[0], p[2])*max(.0, 1-sar/.10)*float(yum(-.56, -.42, p[0])); V.append(tuple(p+n*(h+.006)))
    F = izgara(nx, nz); V = np.array(V); np.savez(SIM+"battaniye_cizim.npz", V=V, F=np.array(F), L=np.array([(r[0], 0., r[2]) for r in R]))
    if "cizim" not in sys.argv:
        # kumaş yataktan %BOL bol: etek çizildiği yerde tutulur, üst yüz bol kumaşı gerçek kırışığa çevirir; altta yatan dizlerin kabartısı çarpandır
        temiz(); yatak_carpan2(); kure_c((.15, .045, .30), (-.13, .528, .36), sur=30.); kure_c((.13, .040, .30), (.19, .528, .50), sur=30.); bol = float(os.environ.get("BOL", .080))
        sr = np.array([taban(r[0], r[2])[2] for r in R]); pin = {i: float(yum(.0, .11, s)) for i, s in enumerate(sr) if s > .004}; V2 = V.copy()
        for i, r in enumerate(R):
            if sr[i] <= .002 and (r[0] < U0+.02 or r[2] < V0+.02): pin[i] = 1.
        W = coz(V, F, V, int(os.environ.get("KRB", 40)), pin, None, kucul=-bol, kutle=.16, ger=40., kes=10., bukul=float(os.environ.get("BUKB", .9)), kend=0., mes=.006, sur=12., sonum=10., kalite=6, ad="battaniye"); W = np.asarray(W, float)
    else: W = V
    G = W.reshape(nz+1, nx+1, 3); G = ym.gauss(ym.gauss(G, .9, 0), .9, 1); ust = (abs(G[..., 0]) < .50) & (G[..., 2] < 1.03); G[..., 1] = np.where(ust, np.maximum(G[..., 1], .5315), G[..., 1])
    kaydet("battaniye", G.reshape(-1, 3), F, [(r[0], 0., r[2]) for r in R], kenar=np.array([U0, U1, V0, V1]), n=np.array([nx, nz])); print("benzetim oynatma cm", round(float(np.linalg.norm(W-V, axis=1).mean()*100), 2), "enb", round(float(np.linalg.norm(W-V, axis=1).max()*100), 2))
def yatak_carpan2():
    kutu_c((1.02, 0.19, 1.99), (0, 0.425, -0.005), pah=0.045, sur=30.)
    for s in (-1, 1): kutu_c((0.034, 0.17, 2.02), (s*0.535, 0.255, 0), pah=0.008)
    kutu_c((1.13, 0.38, 0.045), (0, 0.310, 1.027), pah=0.015, sur=25.); kutu_c((0.12, 2.4, 2.6), (-0.74, 1.2, 0), pah=0.0)
def carsaf():
    B, F, L = oku("battaniye"); d = np.load(SIM+"battaniye.npz"); nx0, nz0 = [int(q) for q in d["n"]]; G = np.asarray(B, float).reshape(nz0+1, nx0+1, 3); bv = BVHTree.FromPolygons([tuple(q) for q in np.asarray(B, float)], [tuple(int(i) for i in f) for f in F])
    nx, ua, ub = 116, -.560, .700; us = np.linspace(ua, ub, nx+1); P, N = zip(*[taban(u, 0., 0.)[:2] for u in us]); P, N = np.array(P), np.array(N); kol = lambda j: np.stack([np.interp(us, np.linspace(U0, U1, nx0+1), G[j, :, q]) for q in range(3)], 1); ze = gaussian_filter(kol(0)[:, 2], 2., mode='nearest')
    dz = .0075; m0 = 44; H = np.full((m0, nx+1), np.nan)
    for i in range(nx+1):
        for j in range(m0):
            z = ze[i]+.004+j*dz; o = Vector(P[i]+N[i]*.25); o.z = z; r = bv.ray_cast(o, Vector(-N[i]), .5); H[j, i] = .25-r[3] if r[0] is not None else np.nan
    for j in range(m0):      # ışının kaçtığı tek tük yer
        g = np.isnan(H[j]); H[j, g] = np.interp(us[g], us[~g], H[j, ~g]) if (~g).any() else H[j-1, g]
    E = gaussian_filter(maximum_filter(H, (5, 5), mode='nearest'), (2.2, 2.2), mode='nearest'); E = gaussian_filter(np.maximum(E, H+.0010), .8, mode='nearest'); ustu = lambda i, s: float(np.interp((s-.004)/dz, np.arange(m0), E[:, i]))
    w = .215+.014*np.sin(us*4.6+.9)+.008*np.sin(us*11.+2.); nf, nt = 12, 42; V, LL = [], []; pay = .0108
    KT = ((-.34, .02, -.10, .20, .0105, .020), (.02, .015, .20, .21, .0120, .022), (.40, .01, .26, .20, .0095, .018), (-.12, .03, -.16, .20, .0060, .015), (-.50, .02, -.40, .19, .0070, .018))      # elin bıraktığı uzun eğik katlar (u, s)
    def kat(u, s, W):
        h = .0016*(1+g_(u, s, 2., 9.))
        for a0, b0, a1, b1, yk, en in KT: x, y = a1-a0, b1-b0; m = math.hypot(x, y); t = ((u-a0)*x+(s-b0)*y)/m; q = (-(u-a0)*y+(s-b0)*x)/m; h += yk*float(yum(-.05, .35, t/m)*yum(1.15, .80, t/m))/math.cosh(q/en)**2
        return h*float(yum(-.02, .05, s))*(.45+.55*float(yum(W, W-.05, s)))
    for j in range(nf+nt+1):
        for i in range(nx+1):
            tp = ustu(i, .016)+pay+kat(us[i], .016, w[i]); al = -.009
            if j <= nf: f = math.pi*j/nf; h = al+(tp-al)*(.5-.5*math.cos(f)); z = ze[i]+.002-.027*math.sin(f)+.012*(j/nf); s_ = -.05*(1-j/nf)
            else: s = .016+(w[i]-.016)*(j-nf)/nt; h = ustu(i, s)+pay+kat(us[i], s, w[i])-.0030*float(yum(w[i]-.035, w[i], s)); z = ze[i]+s; s_ = s
            p = P[i]+N[i]*h; p[2] = z; V.append(tuple(p)); LL.append((us[i], 0., .30+(w[i] and (s_ if j <= nf else .016+(.215-.016)*(j-nf)/nt)))); 
    F2 = izgara(nx, nf+nt); K = ym.gauss(ym.gauss(np.array(V).reshape(nf+nt+1, nx+1, 3), .8, 0), 1.0, 1).reshape(-1, 3); kaydet("carsaf", K, F2, LL, n=np.array([nx, nf+nt]))
def yastik():
    """ağız: iki dudak birbirine yaklaşır; iç yastık dudağın 2,2 cm içinde kabarık durur"""
    if not os.path.exists(SIM+"tur2_yastik.npz"): import shutil; shutil.copy(SIM+"yastik.npz", SIM+"tur2_yastik.npz")
    d = np.load(SIM+"tur2_yastik.npz"); V, L = d["V"].astype(float), d["L"].astype(float); F = [tuple(int(i) for i in f if i >= 0) for f in d["F"]]; nx, nz = 74, 48; ix = {}; k = 0
    for y in (0, 1):
        for j in range(nz+1):
            for i in range(nx+1):
                if y and (i == 0 or j in (0, nz)): ix[(y, i, j)] = ix[(0, i, j)]
                else: ix[(y, i, j)] = k; k += 1
    assert k == len(V), (k, len(V)); GG = [np.array([[ix[(y, i, j)] for i in range(nx+1)] for j in range(nz+1)]) for y in (0, 1)]; Y = V.copy(); n = 15
    for i in range(nx-n, nx+1):      # kılıfın ağzı: iç yastıktan sonra boş kalan pay yassılaşıp çarşafın üstüne yatar, ucu düz dikişli etek
        t = float(yum(nx-n, nx-3, i)); c = (V[GG[0][:, i]]+V[GG[1][:, i]])/2; c2 = c.copy()
        for _ in range(60): c2[1:-1] = (c2[:-2]+2*c2[1:-1]+c2[2:])/4
        jj = np.linspace(-1, 1, nz+1); hy = UST+.0050+.0035*(1+np.sin(jj*7.+1.3))*t*(1-abs(jj)**6); c2[:, 1] = c2[:, 1]*(1-t)+np.minimum(c2[:, 1], hy)*t; c2[:, 0] = c2[:, 0]*(1-t*.8)+(c2[nz//4:-nz//4, 0].mean()+.030*max(0., (i-nx+n)/n)+.004*np.sin(jj*3.+.5))*t*.8
        for y in (0, 1): yr = V[GG[y][:, i]]-c; ac = np.linalg.norm(yr, axis=1); e = .0022+.0014*np.sin(np.linspace(0, math.pi*2.4, nz+1))**2; kc = np.minimum(1., e/np.maximum(ac, 1e-6)); yr2 = np.stack([yr[:, 0]*0, np.sign(yr[:, 1]+1e-9)*np.minimum(ac, e), yr[:, 2]*kc], 1); Y[GG[y][:, i]] = V[GG[y][:, i]]*(1-t)+(c2+yr2)*t
    B = yumusat(Y, F, 5, .5); ue = .36-L[:, 0]; w = np.clip((.20-ue)/.08, 0, 1)[:, None]; Y = Y*(1-w)+B*w
    kaydet("yastik", Y, F, L)
    a, b = GG[0][:, nx-4], GG[1][:, nx-4]; uc = (Y[GG[0][:, nx]]+Y[GG[1][:, nx]])/2-(Y[a]+Y[b])/2; uc /= np.maximum(np.linalg.norm(uc, axis=1), 1e-6)[:, None]; m = 8; W, LW = [], []
    for j in range(nz+1):
        for q in range(m+1): t = q/m; p = Y[a[j]]*(1-t)+Y[b[j]]*t+uc[j]*(.012*math.sin(math.pi*t)); W.append(p); LW.append((q*.004, 0., j/nz*.5))
    FW = [(j*(m+1)+q, j*(m+1)+q+1, (j+1)*(m+1)+q+1, (j+1)*(m+1)+q) for j in range(nz) for q in range(m)]; N = np.zeros(3)
    for f in FW[len(FW)//2-4:len(FW)//2+4]: N += np.cross(W[f[2]]-W[f[0]], W[f[3]]-W[f[1]])
    if N.dot(uc[nz//2]) < 0: FW = [f[::-1] for f in FW]
    kaydet("yastik_ic", np.array(W), FW, LW); print("agiz acikligi mm", [round(float(np.linalg.norm(Y[GG[0][j, nx]]-Y[GG[1][j, nx]])*1000), 1) for j in (6, 16, 24, 32, 42)])
def bak(ek=""):
    par = lambda ad, r: (np.load(SIM+ad+".npz")["V"], [tuple(int(i) for i in f if i >= 0) for f in np.load(SIM+ad+".npz")["F"]], None, r, 0)
    d = np.load(SIM+"battaniye.npz"); mavi = lambda: None; P = [(*par("battaniye", (.05, .11, .28))[:2], np.load(SIM+"battaniye.npz")["L"], (.05, .11, .28), .150), par("carsaf", (.72, .70, .66)), par("yastik", (.62, .66, .74)), par("yastik_ic", (.8, .78, .72))]
    S = "/root/is/on/"; k = lambda x, y, z: (x+1.32, y, z+.72)
    for ad, p, h, fv in (("t1", k(-1.2, .8, -1.15), k(1.1, 1.15, .9), 62), ("t4", k(-.35, 1.62, -.3), k(-.55, .03, -.75), 75), ("t7", k(.6, 1.62, 1.35), k(-1.2, .6, -.9), 50), ("t2", k(-1.2, .8, -1.15), k(-.45, .55, -1.0), 62)): onizle(P, S+ad+".png", p, h, fv, 900, 16, isik=k(.3, 1.6, -1.7))
if __name__ == "__main__":
    for ad in sys.argv[1].split(","): globals()[ad]()
