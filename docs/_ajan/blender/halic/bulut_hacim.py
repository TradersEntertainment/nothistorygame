#!/usr/bin/env python3
"""Haliç göğünün küme bulutu şeridi (360° x -2..41,5°; gok_bulut.png R üst ışığı G örtü, gok_bulut_yan.png R sol G sağ ışığı).
Eski şerit tek tek asılı küre öbekleriydi (pamuk). Bu betik ufka yakın (tepesi en çok 18°) birkaç büyük kütleyi gerçek hacim olarak kurar: yoğunluk = kuleler
+ Perlin-Worley oyma; ışık üstten, soldan, sağdan hacmin içinden geçirilir; bakış yönünde toplanır. Tabanı düz, kenarı kendiliğinden yumuşak.
kullanım: python3 bulut_hacim.py <depo kökü> [ölçek=1] [önizleme.png]"""
import sys
import numpy as np
from PIL import Image
from scipy.signal import lfilter
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
KOK = sys.argv[1]; S = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0; ON = sys.argv[3] if len(sys.argv) > 3 else ""
W, H = int(5120 * S), int(624 * S); PX = W / 360.0; PY = H / 43.5
r = np.random.default_rng(39)
N = 96


def worley(k):      # döşenebilir, 1: hücre ortası (kabarık), 0: arası
    p = (np.stack(np.meshgrid(*[np.arange(k)] * 3, indexing="ij"), -1).reshape(-1, 3) + r.uniform(0.05, 0.95, (k ** 3, 3))) / k
    g = (np.stack(np.meshgrid(*[np.arange(N)] * 3, indexing="ij"), -1).reshape(-1, 3) + 0.5) / N
    d = cKDTree(p, boxsize=1.0).query(g, workers=2)[0] * k
    return np.clip(1.0 - d / 0.92, 0, 1).reshape(N, N, N).astype("f4")


def perlin(s):
    x = gaussian_filter(r.standard_normal((N, N, N)), s, mode="wrap"); x = (x - x.mean()) / x.std()
    return np.clip(0.5 + 0.22 * x, 0, 1).astype("f4")


KAB = 0.55 * worley(4) + 0.29 * worley(8) + 0.16 * worley(16)      # kabarık
KAB = np.clip((KAB - KAB.min()) / (np.percentile(KAB, 99.5) - KAB.min()), 0, 1)
PER = perlin(7) * 0.65 + perlin(3) * 0.35
# kütleler: [merkez u, yarı en °, tepe °, taban °, derinlik, kule sayısı]; u = yön/360 + KAYMA(0.318)
KUTLE = [(0.030, 24, 11.5, 3.0, 7, 6), (0.150, 15, 7.0, 2.6, 5, 5), (0.258, 29, 15.5, 3.4, 9, 7), (0.392, 21, 10.5, 2.9, 7, 6), (0.480, 13, 6.5, 2.4, 4, 5), (0.585, 27, 13.0, 3.3, 9, 7),
         (0.692, 27, 17.8, 3.6, 10, 7), (0.800, 17, 8.5, 2.6, 5, 5), (0.905, 30, 16.0, 3.4, 9, 7)]
ELL = []
for i in range(26):      # kütlelerin arasını dolduran uzak, alçak sıra
    u = (i + r.uniform(0.2, 0.8)) / 26; h = r.uniform(1.2, 3.4)
    ELL.append((u * 360, 2.3, 7.5, r.uniform(5, 11), h, 1.6))
for u, en, tepe, tab, der, n in KUTLE:
    bas = r.permutation(n)
    for i in range(n):      # kuleler: biri baskın, yanlara doğru alçalır
        t = (i + 0.5) / n * 2 - 1 + r.uniform(-0.10, 0.10); yuk = (tepe - tab) * (1.0 if bas[i] == 0 else r.uniform(0.42, 0.80)) * (1 - 0.55 * abs(t) ** 2.4)
        ELL.append((u * 360 + t * en * 0.86, tab, r.uniform(-0.45, 0.45) * der, en / n * r.uniform(1.35, 1.9), yuk, der * r.uniform(0.5, 0.75)))
    ELL.append((u * 360, tab, 0.0, en * 1.08, (tepe - tab) * 0.34, der * 0.7))      # ortak gövde
UST = 21.0; Y0 = int((41.5 - UST) * PY); NY = H - Y0; DZ = 2.0 / PX if S >= 0.99 else 1.0 / PX * 1.0
ZL = np.arange(-9.5, 9.5, max(DZ, 0.14)); NZ = len(ZL); dz = ZL[1] - ZL[0]
y = 41.5 - (np.arange(Y0, H) + 0.5) / PY


def orn(T, x, yy, z, boy, kay=(0, 0, 0)):      # boy: karo boyu °; x tarafı 360°'de döşenir
    c = [np.broadcast_to(a, (len(yy), len(x), len(z))) for a in [((yy / boy + kay[1]) * N)[:, None, None], ((x / boy + kay[0]) * N)[None, :, None], ((z / boy + kay[2]) * N)[None, None, :]]]
    return map_coordinates(T, np.array(c, dtype="f4"), order=1, mode="grid-wrap", output="f4")


R = np.zeros((4, NY, W), "f4"); K = max(8, int(round(8 * S))); en = W // K; pay = int(18 * PX)
for k in range(K):
    ix = np.arange(k * en - pay, (k + 1) * en + pay); x = (ix + 0.5) / PX
    F = np.zeros((NY, len(x), NZ), "f4")
    for cx, cy, cz, ax, ay, az in ELL:
        dx = (x - cx + 180) % 360 - 180
        if np.abs(dx).min() > ax * 1.6:
            continue
        e = (dx / ax)[None, :, None] ** 2 + (np.maximum(y - cy, 0) / ay)[:, None, None] ** 2 + ((ZL - cz) / az)[None, None, :] ** 2
        F = np.maximum(F, 1.25 * (1 - e)).astype("f4")
    if F.max() <= 0:
        continue
    p = orn(PER, x, y, ZL, 24.0); buk = (p - 0.5) * 1.1      # kaba bükülme
    n1 = orn(KAB, x, y, ZL, 12.0, (0, 0.2, 0.1)); n2 = orn(KAB, x, y, ZL, 4.0, (0, 0.6, 0.4)); n3 = orn(KAB, x, y, ZL, 1.5, (0, 0.3, 0.8))
    yuk = np.clip((y - 3.2) / 5.0, 0, 1)[:, None, None]      # altta tel tel, üstte kabarık
    n = 0.56 * n1 + 0.29 * n2 + 0.15 * (n3 * yuk + (1 - n3) * (1 - yuk))
    d = np.clip((np.clip(F + buk * np.clip(F * 3, 0, 1), 0, 1) - (1 - n) * 0.86) / 0.38, 0, 1)
    tb = 3.0 + 0.9 * (orn(PER, x, np.zeros(1), np.zeros(1), 45.0)[0, :, 0] - 0.5)      # düz taban
    d *= np.clip((y[:, None] - tb[None]) / 0.9, 0, 1)[:, :, None] ** 1.3
    d *= np.clip(0.55 + 0.45 * yuk + 0.3 * n1, 0, 1)
    d = d.astype("f4")

    def gec(t):
        return 0.52 * np.exp(-1.05 * t) + 0.32 * np.exp(-0.30 * t) + 0.16 * np.exp(-0.07 * t)
    ust = gec((np.cumsum(d, 0) - 0.5 * d) / PY * 1.35)
    sn = float(np.exp(-1 / (4.5 * PX))); yan = lambda q: lfilter(np.array([1.0], "f4"), np.array([1.0, -sn], "f4"), q, axis=1)      # yandan ışık: 4,5°'den uzaktaki kütle gölge düşürmez (parça eklerinde kesik olmasın)
    sol = gec((yan(d) - 0.5 * d) / PX * 1.20)
    sag = gec((yan(d[:, ::-1])[:, ::-1] - 0.5 * d) / PX * 1.20)
    ta = np.cumsum(d, 2) * dz * 3.4; T = np.exp(-(ta - d * dz * 3.4)); w = T * (1 - np.exp(-d * dz * 3.4))
    a = w.sum(2); s = slice(pay, pay + en)
    kab = 0.80 + 0.20 * n2      # oyuklar biraz koyu
    for j, L in enumerate([ust * kab, sol * kab, sag * kab]):
        R[j, :, k * en:(k + 1) * en] = ((w * L).sum(2))[:, s]
    R[3, :, k * en:(k + 1) * en] = a[:, s]
    print("parça", k, "örtü", round(float(a.mean()), 3), flush=True)
a = np.clip(R[3] * 1.02, 0, 1)
O = np.zeros((4, H, W), "f4"); O[3, Y0:] = a
for j in range(3):
    c = R[j]; m = R[3] + 1e-5
    d1 = c / m; g1 = gaussian_filter(c, (10 * S, 14 * S), mode=("nearest", "wrap")) / (gaussian_filter(R[3], (10 * S, 14 * S), mode=("nearest", "wrap")) + 1e-4)      # örtüsüz yere komşunun ışığı: kenarda koyu saçak olmasın
    q = np.clip(R[3] / 0.12, 0, 1); O[j, Y0:] = g1 * (1 - q) + d1 * q
mm = a > 0.8
for j, (lo, hi) in enumerate([(3, 99), (3, 99), (3, 99)]):
    p0, p1 = np.percentile(O[j, Y0:][mm], [lo, hi]); O[j] = np.clip(0.10 + 0.88 * (O[j] - p0) / (p1 - p0), 0, 1); print("ışık", j, p0, p1)
u8 = lambda q: (np.clip(q, 0, 1) * 255 + 0.5).astype("u1")
if S >= 0.99:
    D = KOK + "/assets/models/g/halic/gok/gok_bulut"
    Image.fromarray(np.dstack([u8(O[0]), u8(O[3]), u8(0 * O[0])])).save(D + ".png", optimize=True); Image.fromarray(np.dstack([u8(O[1]), u8(O[2]), u8(0 * O[0])])).resize((2560, 312), Image.BOX).save(D + "_yan.png", optimize=True)
    import base64, re      # sudaki bulut tablosu (64 yön x 4 yükseklik) aynı şeritten
    el = 41.5 - (np.arange(H) + 0.5) / PY; B = [int(np.clip(O[3][(el >= lo) & (el < hi)][:, i * W // 64:(i + 1) * W // 64].mean() * 255 + 0.5, 0, 255)) for i in range(64) for lo, hi in [(1, 7.5), (7.5, 15.5), (15.5, 28), (28, 41.5)]]
    f = KOK + "/assets/models/g/halic/gok/ist_gok.gd"; q = open(f, encoding="utf-8").read(); q = re.sub(r'const BULUT_YANSIMA := "[^"]*"', 'const BULUT_YANSIMA := "%s"' % base64.b64encode(bytes(B)).decode(), q); open(f, "w", encoding="utf-8").write(q)
if ON:
    gok = np.linspace(0, 1, H)[:, None, None] * np.array([0.20, 0.10, 0.02]) + np.array([0.52, 0.72, 0.88]); L = 0.55 * O[0] + 0.45 * O[1]
    col = L[..., None] * np.array([0.62, 0.55, 0.45]) + np.array([0.40, 0.46, 0.56]); im = gok * (1 - O[3][..., None]) + np.clip(col, 0, 1) * O[3][..., None]
    im = Image.fromarray(u8(im)); im = im.crop((0, int(H * 0.45), W, H)); w2 = im.width // 2; q = Image.new("RGB", (w2, im.height * 2 + 8)); q.paste(im.crop((0, 0, w2, im.height)), (0, 0)); q.paste(im.crop((w2, 0, W, im.height)), (0, im.height + 8)); q.save(ON)
