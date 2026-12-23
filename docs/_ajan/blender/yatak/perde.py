# perde.py : iki fon perdesi, pürüzsüz pile eğrisi + yay boyuna eşit sütun → sim/perde_*.npz (oda uzayı)
#   Sol perde başlığın ve yatağın sağından, komodinin arkasından iner; sağ perde denizliğin önünden geçer.
import numpy as np
SIM = "/root/is/blender/yatak/sim/"; TAU = 2*np.pi
def gur(r, k):      # yumuşak rastgele eğri
    a, f, p = r.normal(size=k), np.arange(1, k+1)*.55+r.uniform(-.2, .2, k), r.uniform(0, TAU, k)
    return lambda x: sum(a[i]*np.sin(f[i]*x*TAU+p[i]) for i in range(k))/np.sqrt(k)
def yum(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def perde(ad, pile, n, m, x0, x1, z0, y0, y1, gen, tohum, art=0.):
    """x0/x1/z0/gen: yükseklikten (y) sol uç, sağ uç, orta derinlik, pile derinliği"""
    r = np.random.default_rng(tohum); g = [gur(r, 4) for _ in range(6)]; V, L = [], []; q = np.linspace(0, 1, 4000)
    en = np.exp(.45*np.array([r.normal() for _ in range(pile)])); kn = np.concatenate([[0], np.cumsum(en)])/en.sum(); fz = np.interp(q, kn, np.arange(pile+1)); k = np.ones(161)/161; fz = np.convolve(np.pad(fz, 80, mode='edge'), k, 'valid')
    for j in range(m+1):
        y = y1+(y0-y1)*j/m; t = (y1-y)/(y1-y0); A = gen(y)*(1-art+2*art*q)*(1+.55*g[0](q*1.6+t*.25)*yum(0, .35, t)); fa = TAU*(fz+.10*g[1](q*1.3+t*.30)*yum(.05, .6, t))
        X = x0(y)+(x1(y)-x0(y))*q+.16*A*np.sin(2*fa)*yum(0, .2, t)+.006*g[2](q+t*.6)*t; Z = z0(y)+A*np.sin(fa)+.010*g[3](q*.9+t*.4)*yum(0, .4, t)
        s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X), np.diff(Z)))]); u = np.linspace(0, s[-1], n+1); yy = y-.012*yum(.93, 1, t)*g[4](q*1.2)
        V.append(np.stack([np.interp(u, s, X), np.interp(u, s, yy), np.interp(u, s, Z)], 1)); L.append(np.stack([np.linspace(0, 1, n+1)*pile*.115, np.full(n+1, y), np.zeros(n+1)], 1))
    V, L = np.concatenate(V), np.concatenate(L); w = n+1; F = np.array([(j*w+i, (j+1)*w+i, (j+1)*w+i+1, j*w+i+1) for j in range(m) for i in range(n)])
    np.savez(SIM+ad+".npz", V=V.astype(np.float32), F=F, L=L.astype(np.float32), n=np.array((n, m))); print(ad, V.min(0).round(3), V.max(0).round(3), len(F))
if __name__ == "__main__":
    # korniş duvardan 14 cm açıkta (z -1,66). Sol perde dar toplanır (pencere yastıktan açık görünür), komodinin arkasına hafifçe yaslanır;
    # sağ perde denizliğin burnuna kadar düz bir eğimle, oradan etek ucuna dimdik iner (eskiden yay gibi kıvrılıyordu), eteğe doğru açılır
    egim = lambda y, a, b: np.clip((a-y)/(a-b), 0, 1)
    perde("perde_sol", 4, 132, 30, lambda y: -.742, lambda y: -.505+.035*egim(y, 1.2, .1), lambda y: -1.660-.082*egim(y, 2.1, .60), .055, 2.165, lambda y: .036-.006*egim(y, 2.1, .60), 5)      # dört geniş pile: yedi dar pile 17 cm'ye sıkışınca yüzleri birbirini gölgeliyor, perde simsiyah kalıyordu
    perde("perde_sag", 6, 114, 30, lambda y: .785-.075*yum(1.0, .15, y), lambda y: .938, lambda y: -1.660+.042*egim(y, 2.165, 1.0), .055, 2.165, lambda y: .031, 8, .42)      # pile dolaba doğru derinleşir: yastıktan eğik bakınca yalnız ilk pilenin yüzü, düz bir şerit görünüyordu
