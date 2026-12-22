# perde.py : iki fon perdesi, pürüzsüz pile eğrisi + yay boyuna eşit sütun → sim/perde_*.npz (oda uzayı)
#   Sol perde başlığın ve yatağın sağından, komodinin arkasından iner; sağ perde denizliğin önünden geçer.
import numpy as np
SIM = "/root/is/blender/yatak/sim/"; TAU = 2*np.pi
def gur(r, k):      # yumuşak rastgele eğri
    a, f, p = r.normal(size=k), np.arange(1, k+1)*.55+r.uniform(-.2, .2, k), r.uniform(0, TAU, k)
    return lambda x: sum(a[i]*np.sin(f[i]*x*TAU+p[i]) for i in range(k))/np.sqrt(k)
def yum(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def perde(ad, pile, n, m, x0, x1, z0, y0, y1, gen, tohum):
    """x0/x1/z0/gen: yükseklikten (y) sol uç, sağ uç, orta derinlik, pile derinliği"""
    r = np.random.default_rng(tohum); g = [gur(r, 4) for _ in range(6)]; V, L = [], []; q = np.linspace(0, 1, 4000)
    en = np.exp(.32*np.array([r.normal() for _ in range(pile)])); kn = np.concatenate([[0], np.cumsum(en)])/en.sum(); fz = np.interp(q, kn, np.arange(pile+1)); k = np.ones(161)/161; fz = np.convolve(np.pad(fz, 80, mode='edge'), k, 'valid')
    for j in range(m+1):
        y = y1+(y0-y1)*j/m; t = (y1-y)/(y1-y0); A = gen(y)*(1+.42*g[0](q*1.6+t*.25)*yum(0, .35, t)); fa = TAU*(fz+.10*g[1](q*1.3+t*.30)*yum(.05, .6, t))
        X = x0(y)+(x1(y)-x0(y))*q+.16*A*np.sin(2*fa)*yum(0, .2, t)+.006*g[2](q+t*.6)*t; Z = z0(y)+A*np.sin(fa)+.010*g[3](q*.9+t*.4)*yum(0, .4, t)
        s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X), np.diff(Z)))]); u = np.linspace(0, s[-1], n+1); yy = y-.012*yum(.93, 1, t)*g[4](q*1.2)
        V.append(np.stack([np.interp(u, s, X), np.interp(u, s, yy), np.interp(u, s, Z)], 1)); L.append(np.stack([np.linspace(0, 1, n+1)*pile*.115, np.full(n+1, y), np.zeros(n+1)], 1))
    V, L = np.concatenate(V), np.concatenate(L); w = n+1; F = np.array([(j*w+i, (j+1)*w+i, (j+1)*w+i+1, j*w+i+1) for j in range(m) for i in range(n)])
    np.savez(SIM+ad+".npz", V=V.astype(np.float32), F=F, L=L.astype(np.float32), n=np.array((n, m))); print(ad, V.min(0).round(3), V.max(0).round(3), len(F))
if __name__ == "__main__":
    perde("perde_sol", 7, 154, 30, lambda y: -.742-.118*yum(1.02, 1.45, y), lambda y: -.395+.015*yum(.9, 1.9, y), lambda y: -1.742+.042*yum(.62, 1.7, y), .055, 2.165, lambda y: .030+.004*yum(.6, 1.8, y), 5)
    perde("perde_sag", 5, 110, 30, lambda y: .765, lambda y: .935, lambda y: -1.598-.102*yum(1.05, 1.9, y), .055, 2.165, lambda y: .026+.006*yum(.9, 1.8, y), 8)
    # kravat: benzetimde enine akordeon olan şerit düz, hafif bombeli kumaşa çevrilir (en dış noktası neredeyse oraya kadar kalkar, cekete girmez)
    for ad in ("kravat", "kravat2"):
        d = dict(np.load(SIM+ad+".npz")); n, m = int(d["n"]), int(d["m"]); G = d["V"].reshape(m+1, n+1, 3).astype(float); k = np.linspace(-1, 1, n+1)[:, None]; c = G.mean(1); a = (G*k[None]).sum(1)/(k*k).sum()
        def yumusat(x, t=6):
            for _ in range(t): x = np.concatenate([x[:1], (x[:-2]+2*x[1:-1]+x[2:])/4, x[-1:]])
            return x
        l = np.linalg.norm(d["L"].reshape(m+1, n+1, 3)[:, -1, :2]-d["L"].reshape(m+1, n+1, 3)[:, 0, :2], axis=1)/2; a = yumusat(a); a = a/np.linalg.norm(a, axis=1)[:, None]*l[:, None]*.985
        t = np.gradient(yumusat(c), axis=0); N = np.cross(a, t); N /= np.linalg.norm(N, axis=1)[:, None]; N *= np.sign((N*np.array((0, .25, -1.))).sum(1))[:, None]
        D = c[:, None]+a[:, None]*k[None]; dis = np.maximum(0, ((G-D)*N[:, None]).sum(2).max(1)); dis = yumusat(dis, 3); d["V"] = (D+N[:, None]*(dis[:, None, None]+.0016*(1-k[None]**2))).reshape(-1, 3).astype(np.float32); np.savez(SIM+ad+".npz", **d); print(ad, "bombe", dis.max().round(4))
