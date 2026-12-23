# sur18_pisir.py — 18B surunun dış yüzü: P1'in `sur18` duvarının dizim kuralı ve malzeme katmanları (mstrbought wip/ist3d-p1, arac/sahneler.py sur18(),
# arac/katman.py) tek, iki yönde yinelenen resme pişirilir: 20,0 × 9,62 m. Çıktı: renk (sRGB), kabart (R sağa, G yukarı eğim), orm (R örtme, G pürüz).
# KAT=<katman klasörü> python3 sur18_pisir.py <çıktı klasörü> [genişlik px]      (katmanlar: KAT=… python3 katman.py 0 1 2 3 5 6 7)
import sys, os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
KAT, CIK, GW = os.environ["KAT"], sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 4096
W, H = 20.0, 9.62; UST = 2; NX = GW * UST; NY = int(round(H / W * NX / 16)) * 16; MX, MY = NX / W, NY / H      # px/m (iki kat örnekle, sonra küçült)
r = np.random.default_rng(1453)
PAL = {0: (255, 255, 255), 1: (168, 160, 140), 3: (176, 168, 144), 5: (189, 174, 144), 8: (174, 159, 130), 13: (201, 191, 169)}
RENK = {k: np.asarray(Image.open(f"{KAT}/{k:02d}_renk.png").convert("RGB"), np.float32) / 255 for k in (0, 1, 2, 3, 5, 6, 7)}
YUK = {k: np.load(f"{KAT}/{k:02d}_h.npy").astype(np.float32) for k in RENK}


def gur(boy_x, boy_y, tohum, kat=3, sonum=0.5):
    """iki yönde yinelenen gürültü (−1…1 dolayı), en iri öbek boyu metre"""
    g = np.random.default_rng(tohum); o = np.zeros((NY, NX), np.float32); a = 1.0
    for k in range(kat):
        nx, ny = max(2, int(round(W / boy_x * 2 ** k))), max(2, int(round(H / boy_y * 2 ** k)))
        q = g.normal(size=(ny, nx)).astype(np.float32); q = np.pad(q, 3, mode="wrap")
        X = np.arange(NX, dtype=np.float32) * nx / NX + 3; Y = np.arange(NY, dtype=np.float32) * ny / NY + 3
        q = map_coordinates(q, np.stack(np.meshgrid(np.arange(q.shape[0], dtype=np.float32), X, indexing="ij")), order=3, mode="nearest")
        o += a * map_coordinates(q, np.stack(np.meshgrid(Y, np.arange(NX, dtype=np.float32), indexing="ij")), order=3, mode="nearest"); a *= sonum
    return o / o.std()


def oku(T, x, y, kx, ky):
    """2 m'lik katman karosu; kx, ky taşa göre kayma (0..1)"""
    n = T.shape[0]; u, v = ((x / 2 + kx) % 1) * n, ((y / 2 + ky) % 1) * n
    if T.ndim == 2: return map_coordinates(T, [v, u], order=1, mode="grid-wrap")
    return np.stack([map_coordinates(T[..., c], [v, u], order=1, mode="grid-wrap") for c in range(3)], -1)


ham, kiv, kiv2, surme, mak_r, mak_b = gur(.32, .32, 3, 4), gur(.12, .12, 4, 3), gur(.12, .12, 5, 3), gur(.6, .45, 6, 5, .62), gur(1.6, 1.1, 7, 4), gur(.55, .45, 8, 4, .6)
yy, xx = np.mgrid[0:NY, 0:NX].astype(np.float32); xx = (xx + .5) / MX; yy = (yy + .5) / MY      # y yukarı (yazarken çevrilir)
# --- harç: taş yüzünden 11 mm geride, yer yer kabaran ve oyulan, taneli
hy = -.011 + .0012 * np.clip((surme - .2) / .8, 0, 1) - .005 * np.clip((-surme - .6) / .7, 0, 1) + .0012 * kiv
h7 = oku(YUK[7], xx, yy, .13, .37); yuk = hy + h7 * .9; rnk = oku(RENK[7], xx, yy, .13, .37) * (.92 + .035 * mak_r + .03 * kiv2)[..., None]
puruz = np.full((NY, NX), .95, np.float32); tasm = np.zeros((NY, NX), np.float32)


ORT = np.array([.655, .583, .460], np.float32)


def tas(xa, xb, ya, yb, kt, tn, pl, yuv, one, egim, oyna, hamg, donme=0., cent=.45, yakin=0.):
    """bir taş ya da tuğla: köşesi yuvarlak, kenarı hafif oynak, yüzü dalgalı"""
    p = .05; i0, i1 = int((xa - p) * MX), int((xb + p) * MX) + 1; j0, j1 = int((ya - p) * MY), int((yb + p) * MY) + 1
    I, J = np.arange(i0, i1), np.arange(j0, j1); X, Y = np.meshgrid((I + .5) / MX, (J + .5) / MY); I %= NX; J %= NY; s = np.ix_(J, I)
    cx, cy, hx, hy_ = (xa + xb) / 2, (ya + yb) / 2, (xb - xa) / 2, (yb - ya) / 2
    lx, ly = X - cx, Y - cy; lx, ly = lx + donme * ly, ly - donme * lx
    lx = lx + oyna * kiv[s]; ly = ly + oyna * kiv2[s]; kose = yuv * r.uniform(.9, 1.5)
    ax, ay = np.abs(lx) - (hx - kose), np.abs(ly) - (hy_ - kose)
    d = kose - (np.hypot(np.maximum(ax, 0), np.maximum(ay, 0)) + np.minimum(np.maximum(ax, ay), 0))      # kenardan içeri uzaklık
    for sx in (-1, 1):      # köşe kırığı: eğik düz bir yüz
        for sy in (-1, 1):
            if r.random() < cent * .32: d = np.minimum(d, ((hx - sx * lx) * r.uniform(.5, 1.) + (hy_ - sy * ly) * r.uniform(.5, 1.) - r.uniform(.012, .034)) + .0022 * kiv[s])
    b = yuv; t = np.clip(d / b, 0, 1); pah = -.0125 * (1 - np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)))
    kx, ky = r.random(2); k = 1.0
    z = one + egim[0] * lx + egim[1] * ly + hamg * ham[s] * .55 + oku(YUK[kt], X, Y, kx, ky) * k + pah
    m = np.clip(d * MX * .5 + .5, 0, 1); ust = z > yuk[s]; m = m * ust
    c = oku(RENK[kt], X, Y, kx, ky) * (np.array(PAL[pl], np.float32) / 255 * .62 + .38) * (.84 + .32 * tn)      # koyu taş üçte bir açık: suya bakan gölgeli yüzde yama gibi öbekleniyordu
    c = c * (1 + yakin * (ORT / c.mean((0, 1)) - 1))      # taşlar arası fark kısılır: her biri ayrı tonda olunca duvar damalı okunuyordu, göz dinlenmiyordu
    c = c * (1 + .07 * np.exp(-((d - .5 * b) / (.35 * b)) ** 2))[..., None]      # aşınmış pah
    yuk[s] = np.where(m > 0, yuk[s] * (1 - m) + z * m, yuk[s]); rnk[s] = rnk[s] * (1 - m[..., None]) + c * m[..., None]
    puruz[s] = puruz[s] * (1 - m) + (.86 + .06 * r.random()) * m; tasm[s] = np.maximum(tasm[s], m)


def tasla(xa, xb, ya, yb, d):
    # koyu ve mavi-gri taş eşit serpilmez, birkaç bölgede toplanır (onarım, aynı ocaktan gelen yük)
    z_ = r.random(); g = np.clip(.42 + .55 * mak_b[int((ya + yb) / 2 * MY) % NY, int((xa + xb) / 2 * MX) % NX], 0, 1); p1 = .02 + .17 * g; p2 = p1 + .005 + .14 * g ** 1.5
    if z_ < p1: kt, tn, pl = int(r.choice([0, 1])), r.uniform(.45, .95), int(r.choice([3, 5, 8, 1]))
    elif z_ < p2: kt, tn, pl = 1, r.uniform(.2, .7), 0
    elif z_ < p2 + .05: kt, tn, pl = 3, r.uniform(.3, .8), 0
    else: kt, tn, pl = int(r.choice([0, 0, 2])), r.uniform(.35, 1.), int(r.choice([0, 0, 0, 13]))
    tas(xa + d / 2, xb - d / 2, ya + d / 2, yb - d / 2, kt, tn, pl, r.uniform(.009, .020), r.uniform(.001, .007), np.radians(r.uniform(-.4, .4, 2)), .0045 * .55, .0045, yakin=.42)


def bol(a, b, e0, e1):
    L = b - a; n = max(1, round(L / ((e0 + e1) / 2))); w = r.uniform(e0, e1, n); return np.concatenate([[a], a + np.cumsum(w) * L / w.sum()])


hb, dz = .046, .026; BN = [(2.55, 5), (7.34, 5)]; y = 0.0; bant = list(BN)
egri = lambda x, s: .011 * np.sin(2 * np.pi * round(.8 * W / 6.283) * x / W + s) + .006 * np.sin(2 * np.pi * round(2.3 * W / 6.283) * x / W + 2 * s)
while y < H - .02:
    if bant and bant[0][0] - y < .02:
        yb, n = bant.pop(0); s_ = r.uniform(0, 6)
        for q in range(n):
            X = bol(0, W, .24, .36) + (q % 2) * .14
            for u, v in zip(X, X[1:]):
                m = (u + v) / 2; a, b = u + r.uniform(.006, .011), v - r.uniform(.006, .011); yo = yb + dz + hb / 2 + q * (hb + dz) + egri(m, s_); h2 = hb / 2 + r.uniform(-.002, .002)
                tas(a, b, yo - h2, yo + h2, 5 if r.random() > .28 else 6, r.uniform(.0, 1.), 0, .007, r.uniform(-.004, .002), np.radians(r.uniform(-.5, .5, 2)), .0025 * .55, .003, np.radians(r.uniform(-.6, .6)) + (egri(m + .1, s_) - egri(m - .1, s_)) / .2, .7)
        y = yb + n * (hb + dz) + dz; continue
    ust = min([b[0] for b in bant] + [H]); h = r.uniform(.18, .38); h = ust - y if ust - y < .40 else min(h, ust - y - .18); x = bas = r.uniform(0, .5); son = bas + W
    while x < son - .01:
        w = float(np.clip(h * r.uniform(1.0, 2.4), .20, .85)); kal = son - x
        if kal - w < .20: w = kal if kal < .85 else kal / 2
        d = r.uniform(.012, .022)
        if h > .29 and r.random() < .20:
            c = y + h * r.uniform(.42, .58); tasla(x, x + w, y, c, d)
            if r.random() < .6: m = x + w * r.uniform(.38, .62); tasla(x, m, c, y + h, d); tasla(m, x + w, c, y + h, d)
            else: tasla(x, x + w, c, y + h, d)
        else: tasla(x, x + w, y, y + h, d)
        x += w
    y += h
# --- taş ailesinin ortak tonu: leke taş sınırını aşar (gölgelendiricideki makro çarpanı, 0,45)
tl = .55 * .17 * mak_r + .34 * .19 * mak_b; rnk *= (1 + .55 * tl)[..., None] * np.stack([1 + .10 * np.abs(tl), np.ones_like(tl), 1 - .32 * np.abs(tl)], -1)
sar = lambda a, s: gaussian_filter(a, s, mode="wrap")
ort = np.clip(1 - 34 * np.clip(sar(yuk, .012 * MX) - yuk, 0, 1) - 22 * np.clip(sar(yuk, .035 * MX) - yuk, 0, 1), .30, 1)
rnk *= (1 - .40 * (1 - ort) ** 1.2)[..., None]      # çukura oturan kir
kucul = lambda a: a.reshape(NY // UST, UST, NX // UST, UST, *a.shape[2:]).mean((1, 3))
yk, rk, ao, pz = kucul(yuk), kucul(rnk), kucul(ort), kucul(puruz); m1 = MX / UST * 1.35; m2 = MY / UST * 1.35      # eğim ×1,35: 15 m'den bakılır, küçülünce pah siliniyor
gx = (np.roll(yk, -1, 1) - np.roll(yk, 1, 1)) * m1 / 2; gy = (np.roll(yk, -1, 0) - np.roll(yk, 1, 0)) * m2 / 2
n = np.stack([-gx, -gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
sek = lambda a: Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + .5).astype(np.uint8))
os.makedirs(CIK, exist_ok=True)
sek(rk).save(f"{CIK}/dis_renk.png"); sek(n * .5 + .5).save(f"{CIK}/dis_kabart.png"); sek(np.stack([ao, pz, np.zeros_like(ao)], -1)).save(f"{CIK}/dis_orm.png")
print("boy", rk.shape, "renk ort", (rk.mean((0, 1)) * 255).round(1), "tas payi", tasm.mean().round(3), "egim rms", np.hypot(gx, gy).std().round(3))
