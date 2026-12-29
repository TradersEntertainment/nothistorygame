"""YIKINTI DOKUSU: harç tozu içinde kırık taş ve tuğla (kenarları birleşen kare resim) → doku/yikinti.jpg. Moloz yığınının yüzü bununla kaplanır.
Kullanım: python alet/yikinti_doku.py [boy=512] [tohum=5]"""
import sys, os, numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
B = int(sys.argv[1]) if len(sys.argv) > 1 else 512; r = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 5)
def gur(s): return (lambda g: (g - g.mean()) / g.std())(gaussian_filter(r.normal(size=(B, B)), s, mode='wrap'))
def kat(n, en_az):      # Voronoi hücreleri: en yakın iki çekirdeğin farkı = kenara uzaklık
    p = [r.random(2)]
    while len(p) < n:
        q = r.random((24, 2)); a = np.array(p); d = np.abs(q[:, None] - a[None]); d = np.minimum(d, 1 - d); p.append(q[np.argmax((d ** 2).sum(-1).min(1))] if r.random() < en_az else q[0])
    p = np.array(p); t = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[0:B, 0:B] / B; x = x + gur(7) * 0.006; y = y + gur(7) * 0.006
    d, i = cKDTree(t).query(np.stack([y, x], -1).reshape(-1, 2), k=2)
    return ((d[:, 1] - d[:, 0]) * 0.5).reshape(B, B), (i[:, 0] % n).reshape(B, B), n
TAS = np.array([[.600, .545, .450], [.545, .500, .420], [.640, .590, .490], [.500, .465, .400], [.575, .510, .405], [.670, .625, .530]]); TUG = np.array([[.50, .345, .270], [.445, .310, .245], [.54, .385, .300]])
k = np.ones((B, B, 3)) * [.485, .435, .350] * (1 + gur(2.0) * .05 + gur(14) * .07)[..., None]; yuk = gur(3) * .10
for n, e, pay in ((900, .5, .62), (210, .8, .60)):      # önce ufak kırık, üstüne iri taş
    kn, no, m = kat(n, e); var = r.random(m) < pay; tg = r.random(m) < .13; renk = np.where(tg[:, None], TUG[r.integers(0, 3, m)], TAS[r.integers(0, 6, m)]) * r.uniform(.88, 1.08, (m, 1))
    kal = 1.0 / np.sqrt(n); s = np.clip((kn - kal * .07) / (kal * .10), 0, 1) * var[no]; s = s * s * (3 - 2 * s)
    eg = r.normal(size=(m, 2)) * .5; y, x = np.mgrid[0:B, 0:B] / B; yy = np.clip(kn / kal, 0, .33) * 3 + r.random(m)[no] * .6 + gur(1.6) * .06      # her taşın kabarıklığı
    yuk = yuk * (1 - s) + (yy + .4) * s; k = k * (1 - s[..., None]) + (renk[no] * (1 + gur(1.2) * .05 + gur(5) * .05)[..., None]) * s[..., None]
gy = np.roll(yuk, 1, 0) - np.roll(yuk, -1, 0); gx = np.roll(yuk, 1, 1) - np.roll(yuk, -1, 1)
oy = yuk - gaussian_filter(yuk, B / 60, mode='wrap')      # taş araları koyu
k = k * np.clip(1 - gy * .42 - gx * .24, .62, 1.22)[..., None] * np.clip(.93 + oy * .22, .66, 1.08)[..., None]
os.chdir(os.path.dirname(os.path.abspath(__file__)) + '/..'); Image.fromarray((np.clip(k, 0, 1) * 255).astype('u1')).save('doku/yikinti.jpg', quality=88); print('YIKINTI', os.path.getsize('doku/yikinti.jpg'), k.mean((0, 1)))
