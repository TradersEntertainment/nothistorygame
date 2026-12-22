# kravat_ust.py : kravat ceketin dış yüzünden ölçülerek serilir: yakanın altından çıkar, çıkıntılara değer, aralarda gergin sarkar;
#   dar uç altta, geniş uç üstte; yaka kravatın kalınlığı kadar kalkar. Yerel eksen: sandalye; dışarı = -z
import sys, os, shutil; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from benz import *
from mathutils.bvhtree import BVHTree
if not os.path.exists(SIM+"ham_yaka.npz") or "taze" in sys.argv: shutil.copy(SIM+"yaka.npz", SIM+"ham_yaka.npz")
yuz = lambda F: [tuple(int(i) for i in f if i >= 0) for f in F]
def agac(V, F): return BVHTree.FromPolygons([tuple(map(float, q)) for q in V], yuz(F))
def dis(x, y, ag):
    """dışarıdan bakınca ilk değen yüz: -z (m); yoksa None"""
    b = None
    for bv, pay in ag:
        r = bv.ray_cast(Vector((x, y, -.9)), Vector((0, 0, 1.)), 1.1)
        if r[0] is not None and r[0].z < -.10: q = -r[0].z+pay; b = q if b is None or q > b else b
    return b
def bulan(x, t):
    x = np.asarray(x, float)
    for _ in range(t): x = np.concatenate([x[:1], (x[:-2]+2*x[1:-1]+x[2:])/4, x[-1:]])
    return x
C = dict(np.load(SIM+"ceket.npz")); Y = dict(np.load(SIM+"ham_yaka.npz")); J = [(agac(C["V"], C["F"]), .0060)]; yb = agac(Y["V"], Y["F"])
def uc(ad, xf, y0, y1, gf, n=8, m=72):
    V, L = [], []; ys = np.linspace(y0, y1, m+1); k = np.linspace(-1, 1, n+1); O, S = [], []; son = None
    for y in ys:
        t = (y0-y)/(y0-y1); g = gf(0.9*min(t, .9)); xc = xf(t); X = xc+np.linspace(-1, 1, 13)*g*1.05; o = [dis(x, y, J) for x in X]; o = [q for q in o if q is not None]
        if len(o) < 13: O.append(son[0]); S.append(son[1]); continue
        o = np.array(o); s = np.clip(np.polyfit(X-xc, o, 1)[0], -.45, .45); son = (float((o-s*(X-xc)).max()), s); O.append(son[0]); S.append(s)
    O, S = np.array(O), bulan(S, 30)
    # ağırlık: iki değme noktası arasında düz iner (dış bükey örtü), sonra hafif yumuşatma
    i = [0]
    for j in range(1, m+1):
        while len(i) > 1 and (O[i[-1]]-O[i[-2]])*(j-i[-1]) <= (O[j]-O[i[-1]])*(i[-1]-i[-2]): i.pop()
        i.append(j)
    ort = np.interp(np.arange(m+1), i, O[i]); O = bulan(np.maximum(O, .45*O+.55*ort), 8)+.0008
    for j, y in enumerate(ys):
        t = (y0-y)/(y0-y1); xc = xf(t); g = gf(t)
        for q in k: yy = y; V.append((xc+q*g, yy, -(O[j]+S[j]*q*g+.0016*(1-q*q)))); L.append((q*g, y-y0, 0.))
    F = izgara(n, m); np.savez(SIM+ad+".npz", V=np.array(V, np.float32), F=np.array(F, np.int32), L=np.array(L, np.float32), n=n, m=m); J.append((agac(V, F), .0050)); print(ad, "y", y0, y1, "disari", O.min().round(3), O.max().round(3))
y_ust = max(y for y in np.arange(.70, 1.05, .002) if all(dis(x, y, J) is not None for x in np.linspace(-.075, 0., 9))); print("ceket ense y", round(y_ust, 3), "yaka y", [round(float(f(q[1] for q in Y["V"] if abs(q[0]+.04) < .03 and q[2] < -.2)), 3) for f in (min, max)])
sivri = lambda g0, g1, ts: (lambda t: (g0+(g1-g0)*min(1., t/ts)**1.2) if t < ts else max(.0009, g1*(1-(t-ts)/(1-ts))))
0 and uc("kravat2", lambda t: -.026+.022*t+.004*math.sin(t*5.), y_ust-.006, .585, sivri(.013, .021, .945))
uc("kravat", lambda t: -.055-.012*t+.006*math.sin(t*3.4+1.), y_ust-.004, .430, sivri(.022, .044, .915), n=10)
V = Y["V"].astype(float); F = yuz(Y["F"]); T = np.zeros(len(V))
for i, p in enumerate(V):      # yakanın dış kanadı kravatın üstünde kalsın
    if p[2] > -.10 or p[1] > y_ust+.004: continue
    o = dis(p[0], p[1], J[1:]); T[i] = max(0., o-(-p[2])) if o is not None and o-(-p[2]) < .03 else 0.
E = np.array([(f[i], f[(i+1) % len(f)]) for f in F for i in range(len(f))]); K = T.copy()
for _ in range(10): np.maximum.at(K, E[:, 0], T[E[:, 1]]*.90); np.maximum.at(K, E[:, 1], T[E[:, 0]]*.90); T = K.copy()
V[:, 2] -= T; d = dict(Y); d["V"] = V.astype(np.float32); np.savez(SIM+"yaka.npz", **d); print("yaka itme enb mm", round(T.max()*1000, 1), "kose", int((T > 1e-4).sum()))
ok = lambda a: (np.load(SIM+a+".npz")["V"], yuz(np.load(SIM+a+".npz")["F"]))
par = [(*ok("ceket"), None, (.05, .06, .10), 0)]+[(*ok(a), None, r, 0) for a, r in (("kravat", (.5, .04, .06)), ("yaka", (.06, .10, .2)), ("kol_sag", (.05, .06, .10)), ("kol_sol", (.05, .06, .10)))]
onizle(par, "/tmp/claude-0/s/798419598014/scratchpad/kr.png", (-.35, 1.25, -1.25), (-.03, .72, -.25), 42, 1000, 24, isik=(.4, 1.6, -1.2))
onizle(par, "/tmp/claude-0/s/798419598014/scratchpad/krb.png", (-.5, 1.62, -.75), (-.03, .85, -.25), 34, 1000, 24, isik=(.4, 1.6, -1.2))
