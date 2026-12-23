# kirisik.py : battaniyeye keskin küçük ve orta kırışık ekler (büyük katlar duruyor): bir yanı dik, öbür yanı yayvan. sim/duz_battaniye.npz'den başlar.
import sys; sys.path[0:0] = ["/root/is/blender/yatak"]
import numpy as np, math
from benz import oku, kaydet, yumusat, SIM
from parca import nrm
d = np.load(SIM+"duz_battaniye.npz"); V = d["V"].astype(float); F = [tuple(int(i) for i in f if i >= 0) for f in d["F"]]; L = d["L"]; nn = [int(q) for q in d["n"]]; import yumusak as ym; G = V.reshape(nn[1]+1, nn[0]+1, 3); G2 = ym.gauss(ym.gauss(G, 2.6, 0), 2.6, 1); ke_ = np.minimum(np.minimum(np.arange(nn[0]+1)[None, :], nn[0]-np.arange(nn[0]+1)[None, :]), np.minimum(np.arange(nn[1]+1)[:, None], nn[1]-np.arange(nn[1]+1)[:, None])); G = G+(G2-G)*np.clip(ke_/7., 0, 1)[..., None]; V = G.reshape(-1, 3)      # benzetimin sivri iç katı alçak ışıkta yırtık gibi siyah yarık bırakıyordu
N = nrm(V, F); N *= 1 if N[len(V)//2, 1] > 0 else -1
rn = np.random.default_rng(4); K = []
# (x0, z0, x1, z1, yükseklik, en, kavis): elin çektiği köşeden açılan yelpaze, dizlerin arasında enine kırık, ayak ucunda çapraz toplanma, yan etekte kısa buruşuk
for a, b, h in ((200, .34, .014), (186, .46, .012), (172, .38, .013), (158, .50, .011), (143, .42, .012), (126, .34, .010)): t = math.radians(a); K.append((.49, .02, .49+b*math.cos(t), .02+b*math.sin(t)*1.0, h, .034, rn.uniform(-.03, .03)))
for x, z, a, b, h in ((-.05, .38, 20, .26, .013), (.02, .44, -12, .22, .011), (-.10, .52, 35, .24, .010), (.12, .30, 65, .20, .010), (.26, .62, 50, .28, .012), (.33, .72, 72, .22, .010), (-.30, .58, -40, .26, .010), (-.36, .20, 15, .24, .009), (-.24, .84, 10, .30, .012), (.10, .90, -18, .28, .012), (.36, .92, 30, .20, .011), (-.44, .74, 60, .22, .009)):
    t = math.radians(a+rn.uniform(-6, 6)); K.append((x-math.cos(t)*b/2, z-math.sin(t)*b/2, x+math.cos(t)*b/2, z+math.sin(t)*b/2, h, .034+rn.uniform(-.004, .008), rn.uniform(-.035, .035)))
yum = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); E = np.zeros(len(V)); X, Z = L[:, 0], L[:, 2]
for x0, z0, x1, z1, h, en, kv in K:
    m = math.hypot(x1-x0, z1-z0); dx, dz = (x1-x0)/m, (z1-z0)/m; t = ((X-x0)*dx+(Z-z0)*dz)/m; q = -(X-x0)*dz+(Z-z0)*dx-kv*np.sin(math.pi*np.clip(t, 0, 1)); g = en*(.7+.7*np.clip(t, 0, 1)); o = yum(-.08, .22, t)*yum(1.10, .60, t); E += o*(h*np.exp(-(q/np.where(q > 0, g*.85, g*2.0))**2)-.45*h*np.exp(-((q-g*1.9)/(g*1.1))**2))
E *= .70      # keskin kırık, alçaktan gelen sokak lambasında yırtık gibi siyah gölge bırakıyordu
# yan ve ayak eteğinde kısa boyuna buruşuk
s = np.maximum(X-.50, 0)+np.maximum(Z-1.0, 0); b = np.where(X > .50, Z, X); E += .0060*np.sin(b*46.+3*np.sin(b*11.))*yum(.01, .06, s)*yum(.34, .16, s)*(.5+.5*np.sin(b*7.+1.))
E *= yum(.0, .05, Z-d["kenar"][2]-.24); V2 = V+N*E[:, None]; V2 = yumusat(V2, F, 4, .45); kaydet("battaniye", V2, F, L, kenar=d["kenar"], n=d["n"]); print("oynama mm", round(float(np.abs(E).mean()*1000), 1), round(float(np.abs(E).max()*1000), 1))
