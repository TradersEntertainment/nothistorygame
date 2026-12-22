# yumusak.py <iş,...> : benzetim çıktısının ağ düzeninde alçak geçiren süzgeci. Küçük enine kırışık söner (çizgi basamaklanmaz),
#   diz izi, çapraz çekme ve büyük katlar kalır. Ham çıktı sim/ham_<ad>.npz'de durur; betik her çalışmada hamdan başlar.
import sys, os, shutil; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from benz import *
def ham(ad):
    h = SIM+"ham_"+ad+".npz"
    if not os.path.exists(h) or "taze" in sys.argv: shutil.copy(SIM+ad+".npz", h)
    d = np.load(h); return d, d["V"].astype(float), [tuple(int(i) for i in f if i >= 0) for f in d["F"]], d["L"]
def gauss(A, s, eks):
    """A[j,i,3]; kenarda doğrusal uzatma (etek kısalmaz)"""
    r = int(math.ceil(3*s)); x = np.arange(-r, r+1); k = np.exp(-x*x/(2*s*s)); k /= k.sum(); A = np.moveaxis(A, eks, 0); n = len(A)
    on = 2*A[0]-A[1:r+1][::-1]; ar = 2*A[-1]-A[-r-1:-1][::-1]; B = np.concatenate([on, A, ar]); C = sum(k[q]*B[q:q+n] for q in range(2*r+1)); return np.moveaxis(C, 0, eks)
def battaniye():
    d, V, F, L = ham("battaniye"); nx, nz = [int(q) for q in d["n"]]; A = V.reshape(nz+1, nx+1, 3); h = 1.5
    ince = gauss(gauss(A, 4.6/h, 0), 3.0/h, 1); genis = gauss(gauss(A, 17./h, 0), 15./h, 1); u = L.reshape(nz+1, nx+1, 3)      # 4,6 cm boyuna, 3 cm enine: altındaki kırışık söner
    B = ince+.20*(A-ince); ic_ = np.clip((.53-abs(B[..., 0]))/.10, 0, 1)*np.clip((.93-B[..., 2])/.16, 0, 1); B[..., 1] += .9*(ince-genis)[..., 1]*ic_                              # büyük katlar belirginleşir
    # kapı yanındaki elin çektiği köşeden yatağın içine açılan üç yumuşak kat ve dizlerin bıraktığı kabarıklık
    for x0, z0, x1, z1, yk, en in ((.50, -.12, -.30, .34, .026, .040), (.52, .10, -.12, .74, .024, .046), (.16, -.20, -.44, .06, .018, .034)):
        dx, dz_ = x1-x0, z1-z0; m = math.hypot(dx, dz_); X, Z = B[..., 0]-x0, B[..., 2]-z0; t = (X*dx+Z*dz_)/m; kv = .035*np.sin(math.pi*np.clip(t/m, 0, 1)); y = (-X*dz_+Z*dx)/m-kv; g = 1/np.cosh(y/(en*(.75+.7*np.clip(t/m, 0, 1))))**2
        ol = np.clip(t/(.30*m), 0, 1)*np.clip((1.08*m-t)/(.55*m), 0, 1); ol = ol*ol*(3-2*ol); B[..., 1] += yk*g*ol*ic_
    for x0, z0, yk, sx, sz in ((-.16, .30, .022, .13, .20), (.17, .50, .018, .11, .22)): B[..., 1] += yk*np.exp(-((B[..., 0]-x0)/sx)**2-((B[..., 2]-z0)/sz)**2)*ic_
    # yatağın üstünde şiltenin içine girmesin
    ust = (abs(B[..., 0]) < .50) & (B[..., 2] < .985) & (B[..., 2] > -.99); B[..., 1] = np.where(ust, np.maximum(B[..., 1], .5335), B[..., 1])
    # ayak ucu tahtasının üstü ve yan kayıtların dışı
    aya = (abs(B[..., 2]-1.027) < .035) & (abs(B[..., 0]) < .58) & (B[..., 1] > .45); B[..., 1] = np.where(aya, np.maximum(B[..., 1], .5565), B[..., 1])
    B = B.reshape(-1, 3); B = yumusat(B, F, 2, .35); print("battaniye oynama cm ort", round(float(np.linalg.norm(B-V, axis=1).mean()*100), 2), "enb", round(float(np.linalg.norm(B-V, axis=1).max()*100), 2)); kaydet("battaniye", B, F, L, kenar=d["kenar"], n=d["n"])
def genel(ad, tur, k=.45):
    d, V, F, L = ham(ad); B = yumusat(V, F, tur, k); print(ad, "oynama cm", round(float(np.linalg.norm(B-V, axis=1).mean()*100), 2)); kaydet(ad, B, F, L, **{q: d[q] for q in d.files if q not in ("V", "F", "L")})
def carsaf():
    d, V, F, L = ham("carsaf"); w = np.clip((abs(L[:, 0])-.40)/.16, 0, 1)[:, None]; B = yumusat(V, F, 3, .45); C = yumusat(V, F, 16, .5); B = B*(1-w)+C*w
    # süzgeçten sonra battaniyeye girmesin: üst kanat dışında, alt kanat altında en az 1,1 cm kalır
    from mathutils.bvhtree import BVHTree
    VB, FB, _ = oku("battaniye"); bv = BVHTree.FromPolygons([tuple(q) for q in VB], [list(f) for f in FB]); v_ = L[:, 2]
    for tur in range(4):
        say = 0
        for i in np.nonzero((v_ > .13) | (v_ < .045))[0]:
            p, n, _, m = bv.find_nearest(Vector(B[i]))
            if p is None or m > .05: continue
            n = n if n.y > 0 else -n; yon = 1. if v_[i] > .13 else -1.; o = (Vector(B[i])-p).dot(n)*yon
            if o < .011: B[i] += np.array(n)*yon*(.011-o); say += 1
        B = yumusat(B, F, 1, .3) if tur < 3 else B
    print("carsaf itilen", say); kaydet("carsaf", B, F, L, n=d["n"])
def yastik():
    d, V, F, L = ham("yastik"); ue = .36-L[:, 0]; w = np.clip((.135-ue)/.05, 0, 1)[:, None]; B = yumusat(V, F, 14, .5); V = V*(1-w)+B*w; kaydet("yastik", V, F, L)
if __name__ == "__main__":
    for ad in sys.argv[1].split(","):
        if ad in globals(): globals()[ad]()
        else: a, t = ad.split(":"); genel(a, int(t))
