#!/usr/bin/env python3
# isci.py — yakın işçilik dokusu (P6): kör turlarda en ağır kusur sıva ve taşın 1–40 cm ölçeğinde bomboş kalmasıydı (ara 8: kamera 3 5/5,5, kamera 4 6/6).
#   python3 tools/ist3d/isci.py [çıktı.png]      → 2048², 2 × 2 katman (2d_array_texture, BC7), hepsi kesintisiz döşenir
# 0 taş (1 m): murç/tarak izi, sığ pul kopuğu · 1 harç (0,5 m): kum, çakıl, tuğla kırığı (A = tuğla payı) · 2 sıva (1 m): mala yayı, saman izi, kılcal çatlak
# 3 sıva orta ölçek (4 m): A = badananın kalktığı yer, B leke ve akıntı, RG kalkan kabuğun kenarı ve büyük çatlak
# R,G: yüksekliğin +U, +V eğimi (0,5 düz, ±0,6 m/m) · B: parlaklık (0,5 nötr) · A: katmana özel pay
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
z = np.random.default_rng(1453)
Y, X = np.meshgrid(np.arange(N) / N, np.arange(N) / N, indexing="ij")               # satır = V (yukarı değil aşağı artar; +V eğimi satır yönündedir)
bul = lambda a, s: gaussian_filter(a, s, mode="wrap")


def gur(f, t, okt=4, zay=.5):                                                        # döşenen fBm: f çevrim/karo
    r = np.random.default_rng(t); a = np.zeros((N, N)); g = 1.0
    for o in range(okt):
        n = f * 2 ** o
        if n > N // 2:
            break
        k = r.standard_normal((n, n))
        a += g * map_coordinates(k, [Y * n, X * n], order=3, mode="grid-wrap"); g *= zay
    return a / a.std()


def egim(h, boy):                                                                    # h metre, karo boyu m → (dU, dV)
    d = boy / N
    return (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * d), (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * d)


def yaz(h, boy, b, a):
    u, v = egim(h, boy)
    return np.stack([np.clip(.5 + .5 * u / .6, 0, 1), np.clip(.5 + .5 * v / .6, 0, 1), np.clip(b, 0, 1), np.clip(a, 0, 1)], -1)


def damga(h, x, y, ac, L, W, d, kip=np.minimum):                                     # döşenen eğik yalak: boy L, en W (piksel), derinlik d
    R = int(L / 2 + W * 2) + 2
    i, j = np.arange(-R, R + 1), np.arange(-R, R + 1)
    J, I = np.meshgrid(j, i)
    c, s = np.cos(ac), np.sin(ac)
    p, q = J * c + I * s, -J * s + I * c
    uc = np.clip((L / 2 - np.abs(p)) / (L * .22), 0, 1)
    m = -d * np.exp(-(q / W) ** 2) * uc * (1 - .35 * np.clip(p / L * 2, -1, 1)) + .30 * d * np.exp(-((q - 1.9 * W) / (.9 * W)) ** 2) * uc
    yy, xx = (int(y) + i) % N, (int(x) + j) % N
    h[np.ix_(yy, xx)] += m


def tas():
    h = np.zeros((N, N))
    yon, guc = gur(2, 11, 2), gur(3, 12, 3)
    for _ in range(5200):
        x, y = z.integers(0, N, 2)
        if guc[y, x] < z.normal(-.15, .45):                                          # aşınmış yerlerde iz yok
            continue
        ac = 1.02 + .32 * yon[y, x] + z.normal(0, .07) + (np.pi / 2 * 1.1 if gur3[y, x] > 1.25 else 0)
        damga(h, x, y, ac, z.uniform(16, 42), z.uniform(1.7, 3.1), z.uniform(.35, .95) * 1e-3)
    # pul kopuğu: bir kenarı keskin, içi düz sığ çukur
    k = gur(5, 21, 4); e = np.clip((k - 1.55) * 9, 0, 1); h -= e * 1.3e-3 * (1 + .25 * gur(24, 22, 2))
    dal = gur(4, 23, 3) * 5e-4 + gur(18, 24, 3) * 1.6e-4 + gur(120, 25, 2) * 7e-5
    cuk = np.zeros((N, N))                                                           # küçük gözenek kümeleri: boyları ayrı, yalnız yer yer
    ky = gur(3, 26, 2)
    for _ in range(1500):
        x, y = z.integers(0, N, 2)
        if ky[y, x] < z.normal(.7, .3):
            continue
        r = z.uniform(1.2, 1.2 + 3.2 * z.random() ** 3); R = int(r * 3) + 1; i = np.arange(-R, R + 1); J, I = np.meshgrid(i, i)
        cuk[np.ix_((y + i) % N, (x + i) % N)] = np.maximum(cuk[np.ix_((y + i) % N, (x + i) % N)], np.exp(-((J * J + I * I * z.uniform(.7, 1.5)) / r ** 2) ** 1.5))
    # küfeki dokusu: kum tanesi (1–3 mm) ve küme küme biçimsiz kabuk oyuğu (3–8 mm). 0,5 m'den bakınca taş yüzü buna dayanır
    r_ = np.random.default_rng(29)
    kum = bul(r_.standard_normal((N, N)), .75); kum /= kum.std(); kum2 = bul(r_.standard_normal((N, N)), 1.7); kum2 /= kum2.std()
    kume = np.clip(.55 + .9 * gur(5, 30, 3), .06, 1.5)
    oy = np.clip((gur(120, 31, 2) - 2.45 + .75 * kume) * 3, 0, 1) + .8 * np.clip((gur(210, 32, 2) - 2.35 + .62 * kume) * 3, 0, 1)
    oy = bul(np.clip(oy, 0, 1), .55)
    t = h + dal - cuk * 1.2e-3 + (kum * .5 + kum2 * .9) * 5.5e-5 * (.5 + .5 * np.clip(kume, 0, 1)) - oy * 7e-4
    ince = t - bul(t, 7)
    b = .5 + 95 * (ince + oy * 5e-4) - .16 * cuk - .30 * oy + .034 * kum2 + .040 * kum + .045 * gur(3, 27, 3) + .035 * gur(60, 28, 3) + .05 * e
    return yaz(t, 1.0, b, np.ones((N, N)))                                              # A okunmaz: sabit kalırsa BC7 bloğu RGB'ye yeter (oyuk kare kare görünüyordu)


def harc():
    boy = .5; h = gur(10, 31, 4) * 5e-4 + gur(90, 32, 3) * 2.2e-4; b = .5 + .05 * gur(6, 33, 3) + .05 * gur(110, 34, 2); tug = np.zeros((N, N))
    P = np.stack([Y.ravel(), X.ravel()], 1)
    sek = (.16 * gur(14, 38, 2) + .10 * gur(48, 39, 2)).ravel()                      # tanelerin çevresi düzgün daire ve kare kalmasın
    for n, rlo, rhi, yk in ((70, .016, .036, 2.6e-3), (420, .006, .014, 1.3e-3), (2600, .0022, .005, .55e-3)):
        m = z.random((n, 2)); r = z.uniform(rlo, rhi, n) * (.6 + .4 * z.random(n)); t = z.random(n) < (.42 if rlo > .01 else .25); ton = z.normal(0, .10, n); oy = z.uniform(.55, 1., n); ac = z.random(n) * np.pi
        K = np.concatenate([m + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
        d, k = cKDTree(K).query(P + .003 * np.stack([gur(40, 35, 2).ravel(), gur(40, 36, 2).ravel()], 1)); v = P - K[k]; k = k % n
        p, q = v[:, 0] * np.cos(ac[k]) + v[:, 1] * np.sin(ac[k]), (-v[:, 0] * np.sin(ac[k]) + v[:, 1] * np.cos(ac[k])) / oy[k]
        u = np.where(t[k], np.maximum(np.maximum(np.abs(p), np.abs(q)) * 1.10, np.abs(p + .6 * q) * 1.05), np.hypot(p, q)) / r[k] * (1 + sek * (.5 + .5 * z.random(n)[k]))                      # tuğla kırığı köşeli, çakıl yuvarlak
        gom = np.clip((1 - u) * 2.4, 0, 1).reshape(N, N)
        h = np.maximum(h, -1e-4 + yk * gom ** .6 * (gom > 0)) * (gom > 0) + h * (gom <= 0) - 1.8e-4 * np.exp(-((u.reshape(N, N) - 1.05) / .12) ** 2)
        T = (gom > .02) & t[k].reshape(N, N); tug = np.where(gom > .02, np.where(T, 1., 0.), tug)
        b = np.where(gom > .02, .5 + ton[k].reshape(N, N) + .03 * gur(130, 37, 2), b) - .07 * np.exp(-((u.reshape(N, N) - 1.08) / .14) ** 2)
    return yaz(h, boy, b, bul(tug, .7))


def cizgi(m, n, uz, en, sap, dal=.0):                                                # rastgele yürüyen çatlak
    for _ in range(n):
        L = [(z.random() * N, z.random() * N, z.random() * 6.283, z.uniform(.5, 1.) * uz)]
        while L:
            x, y, a, l = L.pop(); t = 0.
            while t < l:
                a += z.normal(0, sap); x += np.cos(a); y += np.sin(a); t += 1
                w = en * (1 - (t / l) ** 2) * (.7 + .3 * np.sin(t * .13)); i0, j0 = int(np.floor(y)), int(np.floor(x)); R = 2
                for i in range(i0 - R, i0 + R + 1):
                    for j in range(j0 - R, j0 + R + 1):
                        g = np.exp(-((i - y) ** 2 + (j - x) ** 2) / max(w * w, .05)); m[i % N, j % N] = max(m[i % N, j % N], g)
                if z.random() < .02:
                    a += z.choice([-.7, .7])
                if dal and z.random() < dal / uz * 3 and len(L) < 3:
                    L.append((x, y, a + z.choice([-1.0, 1.0]) * z.uniform(.5, 1.1), l * .45))
    return m


def siva():
    h = gur(3, 41, 3) * 9e-4 + gur(70, 42, 3) * 9e-5
    # mala yayları: uzun sığ şerit, bir kenarında sırt
    for _ in range(150):
        x, y = z.integers(0, N, 2); r = z.uniform(260, 620); a0 = z.random() * 6.283; ac = z.uniform(.35, .8); w = z.uniform(26, 60); n = int(r * ac / 3)
        t = np.linspace(0, ac, n)
        for k in (0,):
            px, py = x + r * (np.cos(a0 + t) - np.cos(a0)), y + r * (np.sin(a0 + t) - np.sin(a0)); d = np.linspace(-w, w, int(w * 1.6)); u = np.clip(np.sin(np.pi * t / ac), 0, 1) ** .6
            D, U = np.meshgrid(d, u); XX = (px[:, None] + D * np.cos(a0 + t)[:, None]).astype(int) % N; YY = (py[:, None] + D * np.sin(a0 + t)[:, None]).astype(int) % N
            prof = np.exp(-((D - w * .82) / 3.2) ** 2) * .42e-3 - .22e-3 * np.clip(1 - np.abs(D) / w, 0, 1)
            e = np.zeros((N, N)); e[YY, XX] = prof * U; h += bul(e, 1.3)
    sam = np.zeros((N, N))                                                           # saman izi
    for _ in range(330):
        x, y = z.integers(0, N, 2); damga(sam, x, y, z.random() * np.pi, z.uniform(12, 34), z.uniform(.9, 1.5), 1.)
    cat = bul(cizgi(np.zeros((N, N)), 5, 620, .85, .06, .5), .5)
    r_ = np.random.default_rng(47)
    kum = bul(r_.standard_normal((N, N)), .8); kum /= kum.std(); kum2 = bul(r_.standard_normal((N, N)), 1.8); kum2 /= kum2.std()
    kume = np.clip(.45 + .9 * gur(4, 46, 3), 0, 1.4)
    cuk = np.clip((gur(150, 43, 1) - 2.95 + .60 * kume) * 3, 0, 1); cuk = np.maximum(cuk, np.clip((gur(80, 48, 2) - 2.85 + .60 * kume) * 3, 0, 1)); cuk = bul(cuk, .5)
    # kılcal ağ: kireç kabuğu kururken 3–7 cm'lik gözlere ayrılır, yalnız yer yer görünür
    m = r_.random((130, 2)); K = np.concatenate([m + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]); Q = np.stack([Y.ravel(), X.ravel()], 1) + .010 * np.stack([gur(9, 49, 4).ravel(), gur(9, 50, 4).ravel()], 1)
    dd = cKDTree(K).query(Q, 2)[0]; ag = np.exp(-(((dd[:, 1] - dd[:, 0]) * N / 1.5) ** 2)).reshape(N, N) * np.clip((gur(3, 51, 3) - .15) * 2.2, 0, 1) * np.clip(.65 + .5 * gur(14, 52, 2), 0, 1); ag = bul(ag, .5)
    # badana pulu: kabuğun döküldüğü 5–25 mm'lik keskin kenarlı yer
    k = gur(26, 53, 3) + .55 * gur(5, 54, 2); pul = np.clip((k - 1.75) * 12, 0, 1); pk = np.clip(pul - bul(pul, 2.2), 0, 1)
    t = h + sam * 2.6e-4 - cat * 7e-4 - cuk * 7e-4 - ag * 3e-4 - pul * 4.5e-4 + (kum * .5 + kum2 * .8) * 4.5e-5
    b = .5 + 60 * (t - bul(t, 9)) - .24 * cat - .19 * cuk - .15 * ag - .11 * pul + .10 * pk + .034 * kum + .030 * kum2 + .05 * gur(4, 44, 4) + .028 * gur(90, 45, 2) + .09 * np.minimum(sam, 0)
    return yaz(t, 1.0, b, cat)


def orta():
    # badana kalkığı: iki ölçekli gürültünün eşiği, kenarı köşeli; yalnız kümeler hâlinde
    P = np.stack([Y.ravel(), X.ravel()], 1) + .006 * np.stack([gur(30, 63, 3).ravel(), gur(30, 64, 3).ravel()], 1)
    def hucre(n):                                                                    # köşeli pul: hücre başına tek değer
        m = z.random((n, 2)); K = np.concatenate([m + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
        return z.standard_normal(n)[cKDTree(K).query(P)[1] % n].reshape(N, N)
    s = .75 * hucre(1500) + .55 * hucre(260) + .45 * gur(10, 52, 3) + 1.05 * gur(3, 53, 2)
    s = bul(s, .8)
    e = np.quantile(s, .905); kal = np.clip((s - e) * 16, 0, 1); hale = np.clip((s - e + .22) * 4, 0, 1) - kal     # hale: kabuğun kalkan kenarı, açık renk
    cat = bul(cizgi(np.zeros((N, N)), 7, 420, .85, .07, .55), .45)
    ak = gur(2, 55, 1); kol = map_coordinates(np.random.default_rng(56).standard_normal(256), [X * 256], order=3, mode="grid-wrap"); kol2 = map_coordinates(np.random.default_rng(57).standard_normal(64), [X * 64], order=3, mode="grid-wrap")
    akin = (.55 * kol + .8 * kol2) * np.clip(.35 + .5 * gur(2, 58, 2), 0, 1.2)                                                     # yağmur akıntısı: düşey, yer yer
    fir = map_coordinates(np.random.default_rng(59).standard_normal((12, 220)), [Y * 12 + .35 * gur(3, 60, 2), X * 220], order=3, mode="grid-wrap")      # badana fırçası
    h = -kal * 2.4e-3 - cat * 2.0e-3 + gur(6, 61, 3) * 1.6e-3
    b = .5 + .055 * gur(2, 62, 4) + .022 * akin + .012 * fir + .05 * hale - .26 * cat + .03 * ak
    return yaz(h, 4.0, b, kal)


gur3 = gur(2, 13, 2)


def uret(cik):
    L = [f() for f in (tas, harc, siva, orta)]
    for l in L:                                                                      # parlaklığın ortalaması nötr kalsın: sayfanın rengi değişmez
        l[..., 2] += .5 - l[..., 2].mean()
    im = np.concatenate([np.concatenate(L[:2], 1), np.concatenate(L[2:], 1)], 0)
    Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(cik, compress_level=6)
    print("ISCI", im.shape, "eğim sapması", [round(float(l[..., :2].std() * 1.2), 3) for l in L], "parlaklık", [round(float(l[..., 2].std()), 3) for l in L], "A", [round(float(l[..., 3].mean()), 3) for l in L])


if __name__ == "__main__":
    uret(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ist3d/doku/ist_isci.png"))
