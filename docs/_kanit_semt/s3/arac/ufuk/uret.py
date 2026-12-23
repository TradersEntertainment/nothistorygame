#!/usr/bin/env python3
"""UFUK (S3): v2'nin veri sınırı ötesindeki kara, Adalar, güneyin solgun dağları → ham ağ (ufuk_ham.bin), yaz.gd bunu ufuk.res yapar.
  python uret.py ARAZI100.bin CIKTI.bin        (ARAZI100: dok.gd'nin 100 m'lik gerçek ızgarası)
Bütün ölçüler gerçek metre, merkez Ayasofya (e doğu, n kuzey); çıktı v2 metresi (× 0,35). Kaynaklar KAYNAK.md'de.
Ağ iki yüzey: 0 opak kara (köşe rengi: rgb = örtü, a = orman payı 0..1), 1 saydam şerit (ağaç çizgisi ve duman; a = tür)."""
import sys, struct, math
import numpy as np

S = 0.35
KX, KY, LON0, LAT0 = 84006.1, 111132.0, 28.9802, 41.0086
def ll(lat, lon): return ((lon - LON0) * KX, (lat - LAT0) * KY)

# ---------------------------------------------------------------- arazi ızgarası (dikiş için)
A = np.fromfile(sys.argv[1], '<f4').reshape(229, 269)
def h_veri(e, n):
    fe = np.clip((np.clip(e, -12000, 12000) + 13400) / 100, 0, 267.999); fn = np.clip((12400 - np.clip(n, -9000, 11000)) / 100, 0, 227.999)
    i = fe.astype(int); j = fn.astype(int); u = fe - i; v = fn - j
    return (A[j, i] * (1 - u) + A[j, i + 1] * u) * (1 - v) + (A[j + 1, i] * (1 - u) + A[j + 1, i + 1] * u) * v
# dunya.gd _dis_halka dikdörtgeni (v2 m → gerçek)
XA, XB, ZA, ZB = -4736 / S, 4736 / S, 4416 / S, -3712 / S

# ---------------------------------------------------------------- kıyılar (enlem/boylam kestirimi; uç noktaları veri kıyısına bağlı)
AVRUPA = [(-12000, -5600), (-13400, -5650), (-14500, -4900), (-16800, -4300), (-19500, -3600), (-22500, -3300), (-25500, -4300), (-27000, -5200), (-30500, -4000),
    (-34500, -500), (-36500, 0), (-42000, 2800), (-52000, 5200), (-61500, 7200), (-75000, 0), (-90000, -4000), (-140000, -4000), (-140000, 60000),
    (-60000, 48000), (-25200, 37400), (-15100, 30200), (-900, 27400), (4200, 26900), (11000, 25200), (10900, 22700), (9300, 20800), (8000, 19000), (6500, 17600),
    (5400, 16700), (5900, 15200), (6500, 14300), (7600, 12500), (6700, 11700), (6500, 11000), (6500, 9000), (3000, 0), (-9000, -3000)]
ANADOLU = [(8700, 9000), (8700, 11000), (9500, 12000), (9600, 14000), (8400, 15300), (8800, 16700), (9100, 18400), (10700, 20500), (12600, 21900), (14700, 23300),
    (20000, 23600), (32000, 21500), (52000, 18800), (140000, 18000), (140000, -27000), (78700, -27000), (53000, -25800), (38000, -27200), (34000, -28600), (29500, -24500),
    (26900, -21800), (24500, -17500), (21300, -14900), (17300, -13500), (15200, -12200), (13900, -11000), (12600, -9950), (11750, -9050), (11400, -8900), (10500, -7000), (12000, 0)]
GUNEY = [(-16300, -53200), (-8000, -47000), (2000, -42500), (11800, -40500), (24300, -39200), (36000, -36500), (44500, -32000), (47500, -36000), (56000, -35500), (70500, -32000),
    (78700, -29500), (140000, -30000), (140000, -140000), (-30000, -140000), (-16500, -58000)]

def imzali(P, e, n):
    """Çokgene işaretli uzaklık (+ içeride)"""
    P = np.array(P, float); e = np.asarray(e, float); n = np.asarray(n, float)
    d2 = np.full(e.shape, 1e18); ic = np.zeros(e.shape, bool)
    for k in range(len(P)):
        a, b = P[k], P[(k + 1) % len(P)]; ab = b - a
        t = np.clip(((e - a[0]) * ab[0] + (n - a[1]) * ab[1]) / (ab @ ab), 0, 1)
        d2 = np.minimum(d2, (e - a[0] - t * ab[0]) ** 2 + (n - a[1] - t * ab[1]) ** 2)
        c = ((a[1] > n) != (b[1] > n)) & (e < (b[0] - a[0]) * (n - a[1]) / ((b[1] - a[1]) if b[1] != a[1] else 1e-9) + a[0]); ic ^= c
    return np.where(ic, 1, -1) * np.sqrt(d2)

# ---------------------------------------------------------------- gürültü
_r = np.random.default_rng(1453); _G = _r.random((256, 256))
def gur(x, y):
    i = np.floor(x).astype(int); j = np.floor(y).astype(int); u = x - i; v = y - j
    u = u * u * u * (u * (u * 6 - 15) + 10); v = v * v * v * (v * (v * 6 - 15) + 10); g = lambda a, b: _G[a & 255, b & 255]
    return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v
def sirt(x, y, n=4):
    """Sırtlı gürültü 0..1 (vadi açılmış yayla)"""
    t = 0; a = 1; s = 0
    for k in range(n):
        t = t + a * (1 - np.abs(2 * gur(x * 2 ** k + 17.3 * k, y * 2 ** k + 5.1 * k) - 1)); s += a; a *= .5
    return t / s
def yumus(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- doruklar: (e, n, yükseklik, yarı en, yarı boy, dönüş°)
DORUK = [
    (*ll(40.97083, 29.16417), 438, 1700, 2300, 20),     # Kayışdağı
    (*ll(40.93167, 29.25472), 537, 2300, 3600, 60),     # Aydos
    (*ll(40.905, 29.235), 340, 1500, 2300, 70),         # Yakacık sırtı (Aydos'un eteği; yükseklik kestirim)
    (*ll(41.045, 29.225), 442, 2600, 4200, -30),        # Alemdağ (yeri kestirim)
    (*ll(40.9040, 29.1530), 118, 520, 620, 0),          # Dragos (kestirim)
    (*ll(41.1664, 29.0900), 198, 900, 1300, -40),       # Yuşa
    (*ll(41.120, 29.145), 245, 1900, 2800, -30),        # Beykoz sırtı (kestirim)
    (*ll(41.175, 29.165), 235, 1900, 2600, 20),
    (*ll(41.155, 29.010), 215, 1700, 2600, 30),         # Maslak–Büyükdere sırtı (kestirim)
    (*ll(41.200, 28.970), 230, 3000, 4200, 60),         # Belgrad ormanı
    (*ll(41.190, 28.820), 200, 4000, 5000, 10),
    (*ll(41.110, 28.780), 165, 3500, 4500, 40),
    (*ll(41.230, 28.500), 260, 7000, 9000, 40),         # Çatalca sırtı (kestirim)
    (*ll(41.020, 28.660), 175, 3500, 5000, 0),
    (*ll(41.110, 28.350), 240, 7000, 9000, 20),
    (*ll(41.060, 29.420), 330, 5000, 8000, -60),
    (*ll(40.930, 29.420), 380, 4000, 7000, 70),
    (*ll(40.860, 29.480), 420, 5000, 9000, 80),         # Gebze gerisi
    # güney kıyı: Samanlı
    (*ll(40.553, 28.960), 922, 5200, 7000, 80),         # Taz Dağı
    (*ll(40.560, 29.130), 860, 4200, 6500, 80),
    (*ll(40.575, 29.300), 870, 4800, 7500, 85),         # Dumanlı
    (*ll(40.590, 29.480), 760, 5000, 7000, 85),
    (*ll(40.640, 29.700), 1000, 6000, 9000, 85),
    (*ll(40.610, 29.880), 1330, 6500, 9000, 80),        # Naldöken
    (*ll(40.650, 30.060), 1640, 7000, 9000, 70),        # Kartepe / Keltepe
]
def doruklar(e, n):
    m = np.zeros(np.shape(e))
    for (pe, pn, h, rx, ry, a) in DORUK:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); x = (e - pe) * c - (n - pn) * s; y = (e - pe) * s + (n - pn) * c
        q = np.sqrt((x / rx) ** 2 + (y / ry) ** 2)
        m = np.maximum(m, h / (1 + (q * .92) ** 2.6) ** 1.0) if h > 300 else np.maximum(m, h * np.exp(-.5 * (q * 1.1) ** 2))
    return m

DK = 1.55       # doruk, ada ve güney dağlarının düşey abartısı
def H(e, n, s=0.0, gun=True):
    """Kara yüksekliği (gerçek m, deniz < 0). s: veri sınırından uzaklık; adsız yaylanın abartısı uzakta artar (katlar birbirinin ardından
    görünsün), adı ve yüksekliği bilinen doruklarınki her yerde DK'dir."""
    e = np.asarray(e, float); n = np.asarray(n, float)
    dA = imzali(AVRUPA, e, n); dB = imzali(ANADOLU, e, n); dG = imzali(GUNEY, e, n) if gun else np.full(e.shape, -1e6)      # güney kıyıyı yalnız guney() çizer
    d = np.maximum(np.maximum(dA, dB), dG); guney = dG > np.maximum(dA, dB)
    r1 = sirt(e / 5200 + 3.1, n / 5200 + 8.7); r2 = sirt(e / 2100 + 1.7, n / 2100 + 4.2, 3)
    yayla = np.where(guney, 330, np.where(dB > dA, 150, 105))
    t = yayla * (.45 + .75 * r1) * (.78 + .36 * r2)
    s = np.asarray(s, float); ya = np.interp(s, [0, 2500, 7000, 15000, 40000], [1., 1.4, 2.2, 3.2, 4.4]); dk = 1 + (DK - 1) * yumus(0, 3500, s)
    t = np.where(guney, t * dk, t * ya); dr = doruklar(e, n) * (.86 + .26 * r2) * dk
    h = np.maximum(t, dr) + .25 * np.minimum(t, dr)
    kiyi = 1 - np.exp(-np.maximum(d, 0) / np.where(guney, 2600, 900)); kiyi = kiyi * (.75 + .25 * yumus(0, 260, d))
    return np.where(d > 0, h * kiyi + np.minimum(d, 60) * .25, np.maximum(d * .05, -30))

EGRI = .87 / (2 * 6371000)

# ---------------------------------------------------------------- toplayıcı
V, N, C, I = [], [], [], []
def ekle(P, Nn, Cc, T):
    b = sum(len(x) for x in V); V.append(np.asarray(P, float)); N.append(np.asarray(Nn, float)); C.append(np.asarray(Cc, float)); I.append(np.asarray(T, int) + b)
V2, C2, U2, I2 = [], [], [], []
def ekle2(P, Cc, U, T):
    b = sum(len(x) for x in V2); V2.append(np.asarray(P, float)); C2.append(np.asarray(Cc, float)); U2.append(np.asarray(U, float)); I2.append(np.asarray(T, int) + b)
def hx(s): return np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])
ORMAN, KORU, OT, EKIN, TOPRAK, KAYA, KIZIL, KUM = hx('46552f'), hx('5e6b3c'), hx('858a52'), hx('a89a5c'), hx('8a7350'), hx('8d8574'), hx('94664c'), hx('b8a684')
KAR = hx('eef0f0')

def izgara_ucgen(nr, nc, sakla):
    T = []
    for i in range(nr - 1):
        for j in range(nc - 1):
            if not sakla[i, j]: continue
            a, b, c, d = i * nc + j, i * nc + j + 1, (i + 1) * nc + j, (i + 1) * nc + j + 1
            T += [(a, c, b), (b, c, d)] if (i + j) % 2 else [(a, c, d), (a, d, b)]
    return T

# ---------------------------------------------------------------- 1. kara halkası (Trakya → Boğaz → Anadolu)
def r_kenar(az):
    s, c = np.sin(az), np.cos(az)
    with np.errstate(divide='ignore'):
        rx = np.where(s > 0, XB / s, np.where(s < 0, XA / s, 1e12)); rn = np.where(c > 0, ZA / c, np.where(c < 0, ZB / c, 1e12))
    return np.minimum(np.abs(rx), np.abs(rn))

def kara(az0, az1, nk, bantlar, goz_h=170.0, tohum=0):
    az = np.radians(np.linspace(az0, az1, nk)); sn, cs = np.sin(az), np.cos(az); rk = r_kenar(az)
    sutun = [rk - 420.0, rk]; satir_tur = ['ic', 'kenar']
    secilen = []
    for (b0, b1) in bantlar:
        ks = np.linspace(b0, b1, 26); R = rk[:, None] + ks[None, :]
        e = sn[:, None] * R; n = cs[:, None] * R
        h = H(e, n, ks[None, :], False) - R ** 2 * EGRI
        aci = (h - goz_h) / R * 1000                                   # binde
        # Viterbi: en yüksek görünen sırt, sütundan sütuna yumuşak
        nks = len(ks); puan = aci[0].copy(); geri = np.zeros((nk, nks), int); cez = .05 * (np.abs(np.arange(nks)[:, None] - np.arange(nks)[None, :]) ** 1.6)
        for k in range(1, nk):
            t = puan[None, :] - cez; geri[k] = np.argmax(t, 1); puan = t[np.arange(nks), geri[k]] + aci[k]
        j = np.zeros(nk, int); j[-1] = np.argmax(puan)
        for k in range(nk - 1, 0, -1): j[k - 1] = geri[k, j[k]]
        rr = rk + ks[j]; w = np.array([1, 2, 3, 2, 1]) / 9; rr = np.convolve(np.pad(rr, 2, 'edge'), w, 'valid'); secilen.append(rr)
    for k, rr in enumerate(secilen):
        onceki = rk if k == 0 else secilen[k - 1]
        if k > 0:                                                        # iki sırt arası: görünmeyen dip
            f = np.linspace(.25, .8, 8); R = onceki[:, None] + (rr - onceki)[:, None] * f[None, :]
            h = H(sn[:, None] * R, cs[:, None] * R, R - rk[:, None], False); sutun.append(R[np.arange(nk), np.argmin(h / R, 1)]); satir_tur.append('dip')
        else: sutun.append(onceki + (rr - onceki) * .5); satir_tur.append('orta')
        sutun.append(rr); satir_tur.append('sirt%d' % k)
    R = np.array(sutun); nr = len(sutun); e = sn[None, :] * R; n = cs[None, :] * R; s = R - rk[None, :]
    def yuk(e, n, s, R):
        h = H(e, n, np.maximum(s, 0), False); hv = h_veri(e, n); w = yumus(0, 1700, s); hv = np.where(hv > 0, hv, np.where(h > 0, np.minimum(h, 4), hv))
        g = np.where(s <= 0, hv, hv * (1 - w) + h * w); return g - np.maximum(R ** 2 - rk[None, :] ** 2, 0) * EGRI
    h = yuk(e, n, s, R); h[0] -= 26.0; h[1] -= 1.0
    D = 260.0
    def yy(de, dn): e2, n2 = e + de, n + dn; R2 = np.hypot(e2, n2); return yuk(e2, n2, np.maximum(R2 - rk[None, :], 0) , R2)
    ge = (yy(D, 0) - yy(-D, 0)) / (2 * D); gn = (yy(0, D) - yy(0, -D)) / (2 * D)
    nn = np.stack([-ge * 2.4, np.ones_like(ge), gn * 2.4], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    # örtü: yakın katta tarla, ötede orman; kuzey (Belgrad ormanı, Beykoz) ve doruklar ormanlık
    q = sirt(e / 3300 + 40, n / 3300 + 11, 3); kuzey = yumus(6000, 20000, n); dik = np.clip(np.hypot(ge, gn) * 5, 0, 1)
    orman = np.clip(.18 + .75 * kuzey + .55 * dik + 1.5 * (q - .62) + .45 * yumus(170, 330, h), 0, .92) * np.where(e < -9000, .75, 1)
    ton = gur(e / 900, n / 900)[..., None]; acik = OT * (1 - ton) + EKIN * ton; acik = acik * .75 + TOPRAK * .25
    c = acik * (1 - orman[..., None]) + (ORMAN * .6 + KORU * .4) * orman[..., None]
    ky = (1 - yumus(2, 14, h))[..., None]; c = c * (1 - ky) + KUM * ky
    P = np.stack([e * S, h * S, -n * S], -1)
    kara_ = h > 0
    sak = np.zeros((nr - 1, nk - 1), bool)
    for i in range(nr - 1):
        for j in range(nk - 1): sak[i, j] = kara_[i:i + 2, j:j + 2].any()
    T = izgara_ucgen(nr, nk, sak); kul = np.unique(np.array(T)); yeni = -np.ones(nr * nk, int); yeni[kul] = np.arange(len(kul))
    ekle(P.reshape(-1, 3)[kul], nn.reshape(-1, 3)[kul], np.concatenate([c, orman[..., None]], -1).reshape(-1, 4)[kul], yeni[np.array(T)])
    print('kara', len(T), 'ucgen', satir_tur)
    return az, R, h, orman, satir_tur, kara_

BANT = [(700, 3600), (4300, 9000), (10500, 21000), (25000, 52000)]
az, R, h, orm, tur, kr = kara(234.5, 360 + 137.0, 440, BANT)

# ---------------------------------------------------------------- 2. güney: Samanlı sırası, ardında karlı Uludağ (Bitinya Olimpos'u)
def guney():
    a = np.radians(np.linspace(108, 199.5, 146)); sn, cs = np.sin(a), np.cos(a); K = 150
    t = np.linspace(33000, 72000, K); e = sn[:, None] * t; n = cs[:, None] * t; dG = imzali(GUNEY, e, n); h = H(e, n, 9e3) - (t ** 2) * EGRI
    h = np.where(dG > 0, h, -50); sol = yumus(108, 122, np.degrees(a)); h = np.where(h > 0, h * sol[:, None], h)      # doğu ucu Anadolu'nun ardında alçalarak biter
    ic = np.argmax(dG > 0, 1); var = (dG > 0).any(1)
    aci = h / t; j = np.argmax(aci, 1); rk = t[ic]; rs = np.convolve(np.pad(t[j], 3, 'edge'), np.ones(7) / 7, 'valid')
    rows = np.array([rk - 500, rk + 900, rk + (rs - rk) * .5, rs]); e = sn * rows; n = cs * rows; hh = (H(e, n, 9e3) - rows ** 2 * EGRI) * sol; hh[0] = -40
    hh = np.where(var[None, :], hh, -40); hh[3] = np.maximum(hh[3], np.where(var, h.max(1) * .97, -40))
    D = 700.; ge = (H(e + D, n) - H(e - D, n)) / (2 * D); gn = (H(e, n + D) - H(e, n - D)) / (2 * D)
    nn = np.stack([-ge * 2, np.ones_like(ge), gn * 2], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    c = np.broadcast_to(ORMAN * .7 + KAYA * .3, (4, len(a), 3)); P = np.stack([e * S, hh * S, -n * S], -1); nk = len(a)
    sak = np.array([[(hh[i:i + 2, j:j + 2] > 0).any() for j in range(nk - 1)] for i in range(3)])
    ekle(P.reshape(-1, 3), nn.reshape(-1, 3), np.concatenate([c, np.full((4, nk, 1), .92)], -1).reshape(-1, 4), izgara_ucgen(4, nk, sak)); say = int(sak.sum() * 2)
    # Uludağ: 106 km ötede; deniz düzlemi 68 km'de bittiği için aynı açıyla 66 km'ye çekilir. Doruk açısı = (h·abartı − eğrilik)/uzaklık
    DU = 2.0; a = np.radians(np.linspace(158.5, 180.0, 44)); x = np.degrees(a)
    prof = [(158.5, 500), (161, 1050), (163.5, 1500), (165.3, 1900), (167.0, 2230), (168.0, 2486), (168.7, 2440), (169.3, 2543), (170.3, 2380), (171.5, 2180), (173, 1850), (175, 1450), (177.5, 1000), (180, 500)]
    hp = np.interp(x, [p[0] for p in prof], [p[1] for p in prof]); g = sirt(x / 1.7, x * 0 + 3.3, 3); hp = hp * (.93 + .12 * g)
    rg, dg = 66000., 106200.; tepe = (hp * DU - dg ** 2 * EGRI) / dg * rg; kar = (1700 * DU - dg ** 2 * EGRI) / dg * rg
    rows = np.array([np.full(len(a), 0.), np.minimum(np.full(len(a), kar) * (.90 + .2 * gur(x * .9, x * 0 + 9)), tepe * .97), tepe]); e = np.sin(a) * rg; n = np.cos(a) * rg
    P = np.stack([np.broadcast_to(e * S, rows.shape), rows * S, np.broadcast_to(-n * S, rows.shape)], -1); nk = len(a)
    egim = np.gradient(tepe, x) / 900; nn = np.stack([-np.clip(egim, -1, 1), np.ones(nk) * .8, -np.ones(nk) * .9], -1); nn = np.broadcast_to(nn / np.linalg.norm(nn, axis=-1, keepdims=True), (3, nk, 3))
    karli = yumus(1550, 2000, hp)[:, None]; c = np.broadcast_to(KAYA * .8, (3, nk, 3))      # kar gölgelendiricide (yüksekliğe göre)
    al = np.full((3, nk, 1), .945)      # im: gölgelendirici Uludağ'ı (kar) bundan tanır; Samanlı .92
    ekle(P.reshape(-1, 3), nn.reshape(-1, 3), np.concatenate([c, np.maximum(al, .0)], -1).reshape(-1, 4), izgara_ucgen(3, nk, np.ones((2, nk - 1), bool)))
    print('guney', say, 'uludag', 4 * (nk - 1))
guney()

# ---------------------------------------------------------------- 3. Adalar
# ad, (enlem, boylam) orta, boy, en (m), eksen kerterizi, doruklar [(boy, en ekseninde ofset m, yükseklik, yarı boy, yarı en)], çıplaklık, sütun, satır, manastırlar [(boy, en, ölçek)]
ADA = [
    ('buyukada', (40.8578, 29.1200), 4250, 1500, 8, [(-1050, 0, 203, 640, 520), (900, 60, 164, 600, 480), (-1750, 60, 84, 420, 400), (1650, 0, 46, 460, 420), (-80, -60, 50, 700, 520)], .0, 40, 6, [(-1050, 0, 1.5), (900, 60, 1.2)]),
    ('heybeliada', (40.8765, 29.0915), 2650, 1150, 12, [(250, -60, 136, 420, 400), (-620, 60, 128, 430, 420), (-150, -330, 98, 330, 300), (1000, 60, 85, 330, 320)], .05, 32, 6, [(1000, 60, 1.4), (-150, -330, .9)]),
    ('burgazada', (40.8800, 29.0650), 1500, 1350, 30, [(-160, -60, 173, 520, 500), (380, 260, 60, 420, 380)], .1, 26, 6, [(-160, -60, 1.3)]),
    ('kinaliada', (40.9095, 29.0500), 1500, 1050, 20, [(-280, -60, 115, 400, 360), (180, 60, 104, 380, 330), (470, -40, 93, 270, 260)], .75, 26, 6, [(470, -40, 1.2)]),
    ('sivriada', (40.87556, 28.97167), 420, 260, 60, [(0, 0, 90, 105, 85), (90, 10, 40, 100, 80)], .8, 16, 5, [(-120, -40, .6)]),
    ('yassiada', (40.86444, 28.99333), 740, 260, 50, [(0, 0, 34, 420, 170), (-160, 0, 36, 200, 130)], .55, 14, 5, [(40, 0, .9)]),
    ('sedefadasi', (40.8510, 29.1440), 1150, 420, 10, [(0, 0, 55, 420, 260)], .2, 12, 4, []),
    ('kasikadasi', (40.8765, 29.0800), 420, 170, 10, [(0, 0, 18, 200, 90)], .3, 8, 4, []),
]
AB = 1.9        # ada abartısı (kıyıdan 14–20 km: abartısız 0,3–0,6°)
def ada(ad, yer, boy, en, eks, tepe, ciplak, ns, nr, man, r):
    e0, n0 = ll(*yer); ux, uy = math.sin(math.radians(eks)), math.cos(math.radians(eks)); vx, vy = uy, -ux
    f = np.linspace(0, 2 * math.pi, ns, endpoint=False)
    # kıyı: girintili üstün elips
    k = 1 + .10 * np.sin(3 * f + r * 1.7) + .07 * np.sin(5 * f + r * 2.9) + .05 * np.sin(9 * f + r); us, uc = np.sin(f), np.cos(f)
    p = 2.3; rr = (np.abs(uc) ** p + np.abs(us) ** p) ** (-1 / p); L = boy / 2 * uc * rr * k; M = en / 2 * us * rr * k
    hal = [1.0, .975, .84, .62, .36, .0] if nr == 6 else [1.0, .95, .72, .38, .0] if nr == 5 else [1.0, .93, .5, .0]
    def yuk(l, m, q):
        h = np.zeros(np.shape(l))
        for (a, b, y, sl, sm) in tepe: h = np.maximum(h, y * np.exp(-.5 * (((l - a) / sl) ** 2 + ((m - b) / sm) ** 2) * 1.25))
        h = h * (.94 + .12 * sirt((e0 + l) / 420, (n0 + m) / 420, 2))
        yar = min(15., .2 * max(t_[2] for t_ in tepe)) * (.35 + .9 * gur((e0 + l) / 330 + r * 3, (n0 + m) / 330)); h = h * (1 - .82 * yumus(.60, 1.0, q)); return np.hypot(h, yar)
    ort = (tepe[0][0] * .5, tepe[0][1])                                   # halkalar ana doruğa yakın toplanır, belde kopmaz
    hepsi = []; hh = []; cc = []; oo = []; qq = []
    for i, q in enumerate(hal):
        if i == len(hal) - 1: break
        l = L * q + ort[0] * (1 - q); m = M * q + ort[1] * (1 - q)
        if q <= .62:                                                       # iç halkalar: ada boyunca uzayan omurga (çift kambur böyle okunur)
            l = L * (.35 + .65 * q / .62) if q < .5 else L * .80; m = M * (q * .55)
        y = yuk(l, m, q) if i > 0 else np.full(ns, -4.); qq.append(np.full(ns, q))
        hepsi.append((l, m)); hh.append(y)
        if i == 0: c = np.broadcast_to(KIZIL * .75, (ns, 3)); o = np.full(ns, 1.)
        elif i == 1: c = KIZIL * (.85 + .3 * _r.random((ns, 1))); o = np.full(ns, 1.)
        else:
            z = gur((e0 + l) / 260, (n0 + m) / 260)[:, None] * .6 + ciplak * .75; z = np.clip(z * (.55 + .45 * ciplak), 0, 1); c = ORMAN * .78 * (1 - z) + (OT * .45 + TOPRAK * .25 + KIZIL * .3) * z; o = np.full(ns, 1.)
        cc.append(c); oo.append(o)
    # omurga: ana eksen boyunca doruktan doruğa çizgi (son halka çizgiye iner)
    l = L * .72; bm = np.zeros(ns); w = np.zeros(ns)
    for (a, b, y, sl, sm) in tepe: g = np.exp(-.5 * ((l - a) / (sl * .7)) ** 2) * y; bm += g * b; w += g
    m = bm / np.maximum(w, 1e-6); hepsi.append((l, m)); hh.append(yuk(l, m, 0.)); qq.append(np.zeros(ns)); z = gur((e0 + l) / 300, (n0 + m) / 300)[:, None] * .4 + ciplak * .6; z = z * (.55 + .45 * ciplak); cc.append(ORMAN * .8 * (1 - z) + (OT * .5 + KAYA * .25 + KIZIL * .25) * z); oo.append(np.full(ns, 1.))
    QQ = np.array(qq); LL = np.array([x[0] for x in hepsi]); MM = np.array([x[1] for x in hepsi]); hh = np.array(hh); nr_ = len(hepsi)
    e = e0 + LL * ux + MM * vx; n = n0 + LL * uy + MM * vy; d2 = e0 ** 2 + n0 ** 2; y = hh * AB - (d2 * EGRI if d2 > 0 else 0) * (hh > 0)
    y = np.where(hh > 0, np.maximum(hh * AB - 6, 2), -8)                    # eğrilik adada yalnız 6 m kadar
    D = 40.; gl = (yuk(LL + D, MM, QQ) - yuk(LL - D, MM, QQ)) / (2 * D); gm = (yuk(LL, MM + D, QQ) - yuk(LL, MM - D, QQ)) / (2 * D)
    ge = gl * ux + gm * vx; gn = gl * uy + gm * vy; dis_e = (LL * ux + MM * vx); dis_n = (LL * uy + MM * vy); dd = np.hypot(dis_e, dis_n) + 1e-6
    ge[:2] = -dis_e[:2] / dd[:2] * 1.6; gn[:2] = -dis_n[:2] / dd[:2] * 1.6
    nn = np.stack([-ge * 1.3, np.ones_like(ge), gn * 1.3], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    P = np.stack([e * S, y * S, -n * S], -1); T = []
    for i in range(nr_ - 1):
        for j in range(ns):
            a, b = i * ns + j, i * ns + (j + 1) % ns; c_, d = a + ns, b + ns; T += [(a, c_, b), (b, c_, d)]
    # omurgayı kapat (karşılıklı köşeler)
    son = (nr_ - 1) * ns
    for j in range(1, ns // 2): T += [(son + j, son + (ns - j) % ns, son + j - 1)] + ([(son + (ns - j) % ns, son + (ns - j + 1) % ns, son + j - 1)] if j > 1 else [])
    ekle(P.reshape(-1, 3), nn.reshape(-1, 3), np.concatenate([np.array(cc), np.array(oo)[..., None]], -1).reshape(-1, 4), T); say = len(T)
    for (a, b, o) in man:                                                   # manastır: kırma damlı gövde + kubbe kasnağı, gerçeğin ~1,6 katı
        me, mn = e0 + a * ux + b * vx, n0 + a * uy + b * vy; my = (float(yuk(np.array([a]), np.array([b]), 0.)[0]) * AB - 6 - 5) * S; say += manastir(me * S, my, -mn * S, o, r + a)
    print('ada', ad, say); return say
def manastir(x, y, z, o, r):
    g, d, k = 17 * o, 9 * o, 7.5 * o; a = r * .7; ca, sa = math.cos(a), math.sin(a); tas, dam = hx('d8c8a8'), hx('a8674a')
    def nok(u, v, w): return (x + u * ca - w * sa, y + v, z + u * sa + w * ca)
    q = [nok(-g / 2, 0, -d / 2), nok(g / 2, 0, -d / 2), nok(g / 2, 0, d / 2), nok(-g / 2, 0, d / 2), nok(-g / 2, k, -d / 2), nok(g / 2, k, -d / 2), nok(g / 2, k, d / 2), nok(-g / 2, k, d / 2)]
    P, Nn, Cc, T = [], [], [], []
    def yuz(ps, c):
        ps = np.array(ps); nr = np.cross(ps[1] - ps[0], ps[2] - ps[0]); nr = nr / (np.linalg.norm(nr) + 1e-9); mer = np.array([x, y + k * .5, z])
        if nr @ (ps.mean(0) - mer) < 0: ps = ps[::-1]; nr = -nr
        b = len(P); P.extend(ps); Nn.extend([nr] * len(ps)); Cc.extend([(*c, 1.)] * len(ps)); T.extend([(b, b + i + 1, b + i) for i in range(1, len(ps) - 1)])
    for i in range(4): yuz([q[i], q[(i + 1) % 4], q[(i + 1) % 4 + 4], q[i + 4]], tas)
    s1, s2 = nok(-g * .2, k * 1.55, 0), nok(g * .5, k * 1.55, 0)
    yuz([q[4], q[5], s2, s1], dam); yuz([q[6], q[7], s1, s2], dam); yuz([q[7], q[4], s1], dam); yuz([q[5], q[6], s2], dam)
    m = 6; h0, h1, h2 = k * .9, k * 2.1, k * 2.75; rk = d * .36; ku = -g * .22
    ring = lambda yy, rr: [nok(ku + rr * math.cos(2 * math.pi * i / m), yy, rr * math.sin(2 * math.pi * i / m)) for i in range(m)]
    a0, a1 = ring(h0, rk), ring(h1, rk); tp = nok(ku, h2, 0)
    for i in range(m): yuz([a0[i], a0[(i + 1) % m], a1[(i + 1) % m], a1[i]], tas); yuz([a1[i], a1[(i + 1) % m], tp], dam)
    ekle(P, Nn, Cc, T); return len(T)
top = 0
for i, a in enumerate(ADA): top += ada(*a, i + 1)
print('adalar', top)

# ---------------------------------------------------------------- 4. saydam yüzey: ağaç çizgisi (yakın iki sırt) ve duman
def agac(k, boy, esik, bas):
    r = R[tur.index('sirt%d' % k)]; hh = h[tur.index('sirt%d' % k)]; o = orm[tur.index('sirt%d' % k)]; e, n = np.sin(az) * r, np.cos(az) * r
    P, Cc, U, T = [], [], [], []; yol = np.concatenate([[0], np.cumsum(np.hypot(np.diff(e), np.diff(n)))]) * S; son = -9
    for j in range(len(az)):
        g = float(np.clip((o[j] - esik) / .25, 0, 1))
        P += [(e[j] * S, hh[j] * S - 2.0, -n[j] * S), (e[j] * S, hh[j] * S + boy, -n[j] * S)]; c = ORMAN * .8; Cc += [(*c, .25 + .25 * g * bas)] * 2; U += [(yol[j], 0), (yol[j], 1)]
        if j and hh[j] > 12 and hh[j - 1] > 12 and (o[j] > esik or o[j - 1] > esik): T += [(2 * j - 2, 2 * j - 1, 2 * j), (2 * j, 2 * j - 1, 2 * j + 1)]
    kul = np.unique(np.array(T)); y = -np.ones(len(P), int); y[kul] = np.arange(len(kul)); ekle2(np.array(P)[kul], np.array(Cc)[kul], np.array(U)[kul], y[np.array(T)]); print('agac', k, len(T))
agac(0, 7.5, .22, 1.0)
def cit(ic, boy, tohum, nk=300):
    """Veri sınırının iç halkasında (dunya.gd'nin ağaçsız kuşağı, KARSI_E/N ötesi) kopuk kopuk koru ve çit çizgileri: ova ufka çıplak varmaz"""
    a = np.radians(np.linspace(236, 360 + 128, nk)); d = r_kenar(a) - ic - 900 * (gur(np.degrees(a) / 9 + tohum, a * 0 + tohum) - .5) - 500 * (gur(np.degrees(a) / 2.3 + tohum, a * 0 + 3) - .5)
    e, n = np.sin(a) * d, np.cos(a) * d; hh = h_veri(e, n); dis = (e < -8300) | (e > 9100) | (n > 9700); kiyi = np.minimum(h_veri(e + 300, n), np.minimum(h_veri(e - 300, n), np.minimum(h_veri(e, n + 300), h_veri(e, n - 300))))
    var = dis & (hh > 25) & (kiyi > 15) & (gur(np.degrees(a) / 3.1 + tohum * 2.3, a * 0 + 5.5) > .36); yol = np.concatenate([[0], np.cumsum(np.hypot(np.diff(e), np.diff(n)))]) * S; P, Cc, U, T = [], [], [], []
    for j in range(nk):
        P += [(e[j] * S, hh[j] * S - 1.2, -n[j] * S), (e[j] * S, hh[j] * S + boy, -n[j] * S)]; Cc += [(*(ORMAN * .5 + KORU * .5), .25 + .25 * float(var[j]))] * 2; U += [(yol[j], 0), (yol[j], 1)]
        if j and var[j] and var[j - 1]: T += [(2 * j - 2, 2 * j - 1, 2 * j), (2 * j, 2 * j - 1, 2 * j + 1)]
    kul = np.unique(np.array(T)); y = -np.ones(len(P), int); y[kul] = np.arange(len(kul)); ekle2(np.array(P)[kul], np.array(Cc)[kul], np.array(U)[kul], y[np.array(T)]); print('cit', ic, len(T))
cit(500, 5.5, 1); cit(1700, 5.0, 2); cit(3000, 4.6, 3)
def duman(lat_e, lat_n, en, boy, r):
    e, n = lat_e, lat_n; y = float(H(np.array([e]), np.array([n]))[0]) * S; t = np.array([-n, -0., e]) if 0 else np.array([n, 0, e]); t = t / np.linalg.norm(t); P, U = [], []
    kat = 5
    for i in range(kat):
        f = i / (kat - 1); w = en * (.18 + .82 * f ** .8); kay = boy * .55 * f ** 1.6; mer = np.array([e * S, y - 6 + boy * f, -n * S]) + t * kay
        P += [mer - t * w, mer + t * w]; U += [(-1 + r, f), (1 + r, f)]
    T = []
    for i in range(kat - 1): a = 2 * i; T += [(a, a + 1, a + 2), (a + 2, a + 1, a + 3)]
    ekle2(P, [(.56, .54, .52, 1.)] * len(P), U, T)
duman(-15800, 6200, 75, 330, 10); duman(-9500, 15500, 60, 260, 20); duman(17500, 5200, 65, 280, 30)

# ---------------------------------------------------------------- yaz
def yaz(f, V, N, C, U, I):
    v = np.concatenate(V); c = np.concatenate(C); i = np.concatenate(I)
    f.write(struct.pack('<II', len(v), i.size)); f.write(v.astype('<f4').tobytes()); f.write((np.concatenate(N) if N else np.tile([0, 1., 0], (len(v), 1))).astype('<f4').tobytes())
    f.write(np.clip(np.rint(c * 255), 0, 255).astype('u1').tobytes()); f.write((np.concatenate(U) if U else np.zeros((len(v), 2))).astype('<f4').tobytes()); f.write(i.astype('<i4').tobytes()); print('yuzey kose', len(v), 'ucgen', i.size // 3)
# uzaktan yakına sıra: şeffafta doğru, opakta zararsız
with open(sys.argv[2], 'wb') as f: f.write(b'UFUK'); yaz(f, V, N, C, None, I); yaz(f, V2, None, C2, U2, I2)
