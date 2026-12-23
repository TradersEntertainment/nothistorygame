# (a) SUR KESİMİ: kara surunun iç yüzünden doğuya bakan tek ağ (v2 koordinatı)
import sys, math, numpy as np
import veri, parca, gor
from yigin import *
IS = gor.IS; v = veri.oku(IS); r = np.random.default_rng(1453); Y = Yigin()
ks = v['kesim']['mesoteikhion']; Bz = np.array(ks['b']).reshape(3, 3); O = np.array(ks['o'])          # satırlar: x, y, z ekseni
def v2(l): return np.asarray(l, float) @ Bz + O
def yerel(p): return (np.asarray(p, float) - O) @ Bz.T
genis = np.fromfile(IS + 'genis.f32', '<f4').reshape(155, 169)
def h2(x, z): return veri.ornek(v['h'], v['r'], v['adim'], x, z)
SET = O[1]                                                          # setin iç zemin levhasının üstü (olc.gd; w 10 … 96)
def zem(x, z):
    """yumuşatılmış yer: setin levhasının altında düz, ardında v2 arazisine iner"""
    l = yerel(np.stack([x, np.zeros_like(x), z], -1)); w = -l[..., 2]; u = np.abs(l[..., 0])
    a = np.clip((w - 98) / 95, 0, 1); a = a * a * (3 - 2 * a); a = np.maximum(a, np.clip((u - 420) / 60, 0, 1)); h = h2(x, z)
    s = np.clip((w - 260) / 560, 0, 1); s = s * s * (3 - 2 * s); h = h * (1 + .95 * s * np.clip(h / 6, 0, 1))      # tepe hissi: gerçekte surdan karşı tepeler ufkun ~1° üstünde kalır, v2'nin yassı arazisinde altında kalıyordu
    return np.maximum(SET * (1 - a) + h * a, -.25)
# ---- arazi ızgarası (yerel u, w)
def dizi(bas, son, ad0, buyume, en):
    o = [bas]; a = ad0
    while o[-1] < son: o.append(o[-1] + a); a = min(a * buyume, en)
    return np.array(o)
Wd = np.r_[10., 40., 72., dizi(97., 1990., 14., 1.085, 74.)]; up = dizi(0., 1100., 20., 1.07, 74.); Ud = np.r_[-up[:0:-1], up]          # 97'ye dek setin düz levhasının 5 cm üstünde (grup 3: isteyen bölüm bırakır)
UU, WW = np.meshgrid(Ud, Wd); g = v2(np.stack([UU, np.zeros_like(UU), -WW], -1)); GX, GZ = g[..., 0], g[..., 2]; GY = zem(GX, GZ)
# yakında küçük tümsekler
GY = GY + np.where((WW > 100) & (WW < 700), .55 * np.sin(GX * .071 + 1) * np.sin(GZ * .063), 0) * (GY > 2) + .06 * (WW < 98)
def yer(x, z):
    """ızgara üçgeninin üstündeki yükseklik (ev havada kalmasın)"""
    l = yerel(np.array([x, 0, z])); i = int(np.clip(np.searchsorted(Ud, l[0]) - 1, 0, len(Ud) - 2)); j = int(np.clip(np.searchsorted(Wd, -l[2]) - 1, 0, len(Wd) - 2))
    a = np.clip((l[0] - Ud[i]) / (Ud[i + 1] - Ud[i]), 0, 1); b = np.clip((-l[2] - Wd[j]) / (Wd[j + 1] - Wd[j]), 0, 1); p, q, s, t = GY[j, i], GY[j, i + 1], GY[j + 1, i], GY[j + 1, i + 1]
    return p + (q - p) * a + (t - q) * b if a > b else p + (s - p) * b + (t - s) * a
EV = [e for e in v['ev'] if e[1] > -1260 and not (e[0] > -400 and e[1] < -430)]                       # Galata ayrı
P = np.array([[e[0], e[1]] for e in EV])
mah = v['mah']; sehir = lambda x, z: bool(mah[int(np.clip((z - v['r'][1]) / v['adim'], 0, v['nz'] - 1)), int(np.clip((x - v['r'][0]) / v['adim'], 0, v['nx'] - 1))] & 64)
# ---- batıda seyreklik: ev sıraları topluca düşer (bostan, bağ kalır)
sira = {}
for e in EV: sira.setdefault(e[6], []).append(e)
kalan, bos = [], []
for s, L in sira.items():
    x = np.mean([e[0] for e in L]); z = np.mean([e[1] for e in L]); p = np.interp(x, [-1620, -1350, -1050, -850, -600], [.62, .55, .34, .12, .03])
    ly = math.exp(-((z + 230 + (x + 1700) * -.1) / 150) ** 2) * (x < -1050) * .2; q = np.random.default_rng(s + 7).random()
    if yerel([x, 0, z])[2] > -104: continue
    if any(math.hypot(x - a, z - b) < c for a, b, c in ((-1240, -296, 62),)): continue
    (bos if q < p + ly else kalan).append(L)
print('sıra kalan', len(kalan), 'boş', len(bos), 'ev', sum(map(len, kalan)))
# ---- arazi rengi
yog = np.zeros(v['h'].shape); PK = np.array([[e[0], e[1]] for L in kalan for e in L]); ix = ((PK - [v['r'][0], v['r'][1]]) / v['adim']).astype(int); np.add.at(yog, (ix[:, 1], ix[:, 0]), 1)
from scipy.ndimage import gaussian_filter; yog = gaussian_filter(yog, 4.0) * 100
CAY, KURU, TOP, YOL_, BAH = (lin(q) for q in ('77894a', '929758', '94805f', 'b0a07c', '6f8448'))
def yerrengi(x, z, h):
    d = veri.ornek(yog, v['r'], v['adim'], x, z); k = np.clip((d - 2.5) / 11, 0, 1)[..., None]; n = (.5 + .5 * np.sin(x * .031 + 1.7 * np.sin(z * .017)) * np.sin(z * .027 + 2.1))[..., None]
    return (CAY * (1 - n) + KURU * n) * (1 - k) + (TOP * .9) * k, 1 - k[..., 0]
C, TAR = yerrengi(GX, GZ, GY); y_ = GY; E = 4.0
N = np.stack([-(h2(GX + E, GZ) - h2(GX - E, GZ)) / (2 * E) * 1.6, np.ones_like(GX), -(h2(GX, GZ + E) - h2(GX, GZ - E)) / (2 * E) * 1.6], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
Pn = np.stack([GX, GY, GZ], -1); UVn = np.stack([GX, GZ], -1); Y.grup = 1
for j in range(len(Wd) - 1):
    for i in range(len(Ud) - 1):
        for T in (((j, i), (j, i + 1), (j + 1, i + 1)), ((j, i), (j + 1, i + 1), (j + 1, i))):
            q = tuple(zip(*T)); q = (list(q[0]), list(q[1])); y = GY[q]
            if (y < 0).all(): continue
            Y.grup = 3 if j < 3 else 1
            Y.ekle([Pn[q]], [N[q]], [C[q]], ZEMIN, [np.clip(TAR[q], 0, 1)], [UVn[q]])
# ---- deniz: düz levha, ufka dek
Y.grup = 2; su = lin('4a7f92')
for (x0, z0, x1, z1) in ((-1900, 200, 700, 1500), (-1900, 1500, 1900, 3300), (150, -1000, 1900, 1500), (-1150, -1300, 150, -240)):
    A = [(x0, -.1, z0), (x0, -.1, z1), (x1, -.1, z1), (x1, -.1, z0)]; koy(Y, [(A, su, SU, 1, [(a[0], a[2]) for a in A])], 0, 0, 0, 0)
# ---- evler
Y.grup = 9
for L in kalan:
    for e in L:
        Y.grup += 1; q = np.random.default_rng(int(abs(e[0] * 131 + e[1] * 977)) & 0xffffff); koy(Y, ev(e[7].split('~')[0], e[3], e[4], e[5], q), e[0], yer(e[0], e[1]), e[1], e[2])
GEV = Y.grup
# ---- anıtlar
def kilise_sade(b, r):
    """uzak küçük kilise: beşik damlı gövde, apsis, kasnak ve basık kubbe (44 üçgen); b boy ölçeği, ön yüz -x"""
    du = lin(['b08a72', 'a8917a', 'b39a80'][r.integers(3)]); da = lin('a65f48'); kur = lin('8d9296'); P = []; u, g, h = 9.5 * b, 6.2 * b, 7.6 * b; o = (.7, .7, .95, .95)
    for a, c in (((-u, g), (u, g)), ((u, -g), (-u, -g))): P.append(([(a[0], -4, a[1]), (c[0], -4, c[1]), (c[0], h, c[1]), (a[0], h, a[1])], du, DUVAR, o, [(0, 44), (2 * u, 44), (2 * u, 32), (0, 32)]))
    for s in (1, -1): q = [(s * u, -4, s * g), (s * u, -4, -s * g), (s * u, h, -s * g), (s * u, h + g * .42, 0), (s * u, h, s * g)]; P.append((q, du, DUVAR, .85, [(0, 44), (2 * g, 44), (2 * g, 32), (g, 30.5), (0, 32)])); P.append(([(-s * u, h - .2, s * (g + .4)), (s * u, h - .2, s * (g + .4)), (s * u, h + g * .42, 0), (-s * u, h + g * .42, 0)], da, DAM, .95, [(0, 6), (2 * u, 6), (2 * u, 0), (0, 0)]))
    R = 3.5 * b; hl = [(R, h + .5), (R, h + g * .42 + 3.0 * b), (R * .74, h + g * .42 + 4.6 * b), (.02, h + g * .42 + 5.5 * b)]
    for k in range(3):
        for i in range(6):
            f = lambda q, m: (math.sin(1.0472 * q) * m[0], m[1], math.cos(1.0472 * q) * m[0]); P.append(([f(i, hl[k]), f(i + 1, hl[k]), f(i + 1, hl[k + 1]), f(i, hl[k + 1])] if k < 2 else [f(i, hl[k]), f(i + 1, hl[k]), f(i, hl[k + 1])], du * 1.05 if k == 0 else kur, DUVAR if k == 0 else DUZ, .95, [(0, 35), (3.3, 35), (3.3, 31), (0, 31)]))
    return P
BUYUK = ('ayasofya', 'aya_irini', 'havariyun', 'pantokrator', 'khora', 'pammakaristos', 'studios', 'tekfur', 'blakherna', 'altin_kapi', 'konstantin', 'tauri', 'arkadius', 'markianos', 'augustaion', 'andreas')
for id, ad, s in (('ayasofya', 'ayasofya', 2.1), ('aya_irini', 'ayairini', .95), ('havariyun', 'havariyun', 1.25), ('pantokrator', 'pantokrator', 1.0), ('khora', 'khora', .95), ('pammakaristos', 'pammakaristos', .9), ('studios', 'studios', .85), ('tekfur', 'tekfur', 1.3), ('blakherna', 'blakherna', 1.0),
                  ('polyeuktos', 'polyeuktos', 1.0), ('altin_kapi', 'altin_kapi', .95), ('konstantin', 'konstantin_sutunu', 1.0), ('tauri', 'theodosius_sutunu', 1.0), ('arkadius', 'theodosius_sutunu', 1.05), ('markianos', 'marcianus_sutunu', 1.0), ('augustaion', 'iustinianos_sutunu', .85),
                  ('lips', 'pammakaristos', .8), ('kalenderhane', 'khora', .95), ('vefa', 'kilise_hac', 1.5), ('pantepoptes', 'kilise_hac', 1.7), ('gul', 'khora', 1.0), ('myrelaion', 'kilise_hac', 1.7), ('andreas', 'khora', .9), ('peribleptos', 'pammakaristos', .9), ('petra', 'kilise_hac', 1.5), ('diomedes', 'kilise_hac', 1.3),
                  ('blakhernai_kilise', 'studios', .55), ('sergios', 'khora', 1.05), ('nea', 'pammakaristos', .95)):
    e = next(q for q in v['eser'] if q[0] == id); Y.grup += 1
    if id not in BUYUK: koy(Y, kilise_sade(1.25 if id not in ('lips', 'polyeuktos', 'sergios', 'nea') else 1.7, r), e[1], yer(e[1], e[3]) - .2, e[3], e[4]); continue
    V, N_, C_, H = parca.oku(ad)
    kur = np.isin(H, list('c')) & (C_.max(1) - C_.min(1) < .10); T = np.where(np.isin(H, list('fg')), DUVAR, DUZ)
    U = np.stack([V[..., 0] + V[..., 2], np.full(V.shape[:2], 60.) - V[..., 1]], -1); C_ = C_ * 1.25
    yy = yer(e[1], e[3]); s = s * (1.2 if id not in ('tekfur', 'blakherna', 'altin_kapi') else 1); koy(Y, (V, N_, np.repeat(C_[:, None], 3, 1), T, np.clip(.72 + .28 * N_[..., 1], .5, 1), U), e[1], yy - .2, e[3], e[4], s)
e = next(q for q in v['eser'] if q[0] == 'galata_kulesi'); Y.grup += 1; H0 = 66 * 1.4; hal = [(0, 12.4), (H0 * .70, 11.6), (H0 * .71, 12.9), (H0 * .78, 12.9), (H0, .05)]; tasg = lin('a89a80'); P = []          # Galata Kulesi: 1,6 km ötede sekiz kenarlı gövde, şerefe, külah
for k in range(4):
    (y0, r0), (y1, r1) = hal[k:k + 2]
    for i in range(8):
        a, b = (math.pi * (i + q) / 4 for q in (0, 1)); f = lambda an, ra, yy: (math.sin(an) * ra, yy, math.cos(an) * ra)
        P.append(([f(a, r0, y0), f(b, r0, y0), f(b, r1, y1), f(a, r1, y1)], lin('8f5a47') if k == 3 else tasg, DUVAR, .95, [(0, 90)] * 4))
koy(Y, P, e[1], yer(e[1], e[3]) - .2, e[3], 0)
for q in v['doku']:
    ad = {'kilise_kucuk': 'kilise_hac', 'sapel': 'kilise_tek', 'harap_kilise': 'kilise_yikik'}.get(q[0])
    if ad and yerel([q[1], 0, q[2]])[2] < -112:
        Y.grup += 1
        if yerel([q[1], 0, q[2]])[2] < -420 and ad != 'kilise_yikik': koy(Y, kilise_sade(.9 if ad == 'kilise_tek' else 1.05, r), q[1], yer(q[1], q[2]) - .1, q[2], -math.pi / 2); continue
        V, N_, C_, H = parca.oku(ad); s = 1.25; T = np.where(np.isin(H, list('fgab')), DUVAR, DUZ); U = np.stack([V[..., 0] + V[..., 2], np.full(V.shape[:2], 60.) - V[..., 1]], -1)
        koy(Y, (V, N_, np.repeat(C_[:, None] * 1.2, 3, 1), T, np.clip(.72 + .28 * N_[..., 1], .5, 1), U), q[1], yer(q[1], q[2]) - .1, q[2], -math.pi / 2, s)
# ---- Bozdoğan Kemeri: iki katlı kemer dizisi, tepesi düz
Y.grup += 1; hat = np.array(v['hat']['bozdogan']); se = np.r_[0, np.cumsum(np.hypot(*np.diff(hat, axis=0).T))]; L = se[-1]; nb = int(L / 8.5); tt = np.linspace(0, L, nb + 1); X = np.interp(tt, se, hat[:, 0]); Z = np.interp(tt, se, hat[:, 1])
yz = np.array([yer(a, b) for a, b in zip(X, Z)]); tepe = min(yz.max() + 7.5, yz.min() + 21); tas = lin('b5a283')
for k in range(0, nb, 4):          # surdan 900 m ötede: 34 m'lik düz yüzler, iki kat kemer gölgelendiricide (uv 3,3 × 4,6 = 8,5 × 7,2 m göz)
    m = min(k + 4, nb); gy = [yz[k] - 1, yz[m] - 1]; c = tas * r.uniform(.94, 1.05); tp = tepe - (4 if k + 4 >= nb else 0); n_ = np.array([-(Z[m] - Z[k]), X[m] - X[k]]); n_ = n_ / np.linalg.norm(n_) * 1.8
    for s in (1, -1):
        A = [(X[k] + n_[0] * s, gy[0], Z[k] + n_[1] * s), (X[m] + n_[0] * s, gy[1], Z[m] + n_[1] * s), (X[m] + n_[0] * s, tp, Z[m] + n_[1] * s), (X[k] + n_[0] * s, tp, Z[k] + n_[1] * s)]; uv = [(a_ * 3.3, 32.2 + (tp - y_) / 7.2 * 4.6) for a_, y_ in ((k, gy[0]), (m, gy[1]), (m, tp), (k, tp))]
        koy(Y, [(A if s > 0 else [A[1], A[0], A[3], A[2]], c, DUVAR, (.7, .7, 1, 1), uv if s > 0 else [uv[1], uv[0], uv[3], uv[2]])], 0, 0, 0, 0)
    koy(Y, [([(X[k] + n_[0], tp, Z[k] + n_[1]), (X[m] + n_[0], tp, Z[m] + n_[1]), (X[m] - n_[0], tp, Z[m] - n_[1]), (X[k] - n_[0], tp, Z[k] - n_[1])], c * .8, DUZ, 1, [(0, 0)] * 4)], 0, 0, 0, 0)
# ---- deniz surları: şehrin uzak kenarı; P16 Marmara diliyle aynı boy (12 m), taş tonu ve tuğla kuşağı (uv.y ≥ 100: gölgelendiricide kuşaklı sur)
stas = lin('9c8f78')
for hat in ('marmara_suru', 'halic_suru'):
    H_ = np.array(v['hat'][hat]); se = np.r_[0, np.cumsum(np.hypot(*np.diff(H_, axis=0).T))]; n = int(se[-1] / 32); tt = np.linspace(0, se[-1], n + 1); X = np.interp(tt, se, H_[:, 0]); Z = np.interp(tt, se, H_[:, 1])
    for k in range(n):
        m_ = yerel([(X[k] + X[k + 1]) / 2, 0, (Z[k] + Z[k + 1]) / 2])
        if m_[2] > -140 or X[k] > 30: continue
        a, b = max(yer(X[k], Z[k]), 0), max(yer(X[k + 1], Z[k + 1]), 0); c = stas * r.uniform(.92, 1.06); L = math.hypot(X[k + 1] - X[k], Z[k + 1] - Z[k]); Y.grup += 1
        W_ = [(X[k], a - 1, Z[k]), (X[k + 1], b - 1, Z[k + 1]), (X[k + 1], b + 12.6, Z[k + 1]), (X[k], a + 12.6, Z[k])]; uv = [(0, 113.6), (L, 113.6), (L, 100), (0, 100)]
        koy(Y, [(W_, c, DUVAR, (.7, .7, .95, .95), uv), ([W_[1], W_[0], W_[3], W_[2]], c, DUVAR, (.7, .7, .95, .95), uv)], 0, 0, 0, 0)
        if k % 2 == 0:
            q = 4.6; ku = [([(x0, -1, z0), (x1, -1, z1), (x1, 17.5, z1), (x0, 17.5, z0)], c * 1.03, DUVAR, (.7, .7, .95, .95), [(0, 118.5), (9, 118.5), (9, 100), (0, 100)]) for x0, z0, x1, z1 in ((-q, q, q, q), (q, -q, -q, -q), (q, q, q, -q), (-q, -q, -q, q))] + [([(-q, 17.5, q), (q, 17.5, q), (q, 17.5, -q), (-q, 17.5, -q)], c * .8, DUZ, .85, [(0, 0)] * 4)]
            koy(Y, ku, X[k], a, Z[k], math.atan2(-(Z[k + 1] - Z[k]), X[k + 1] - X[k]))
# ---- ağaçlar: boş kalan sıraların yeri, bahçe yamaları, sırt çizgisi, manastır servileri
AG = []
for L in bos:
    for e in L:
        q = np.random.default_rng(int(abs(e[0] * 31 + e[1] * 77)) & 0xffffff); u = q.random()
        if u < .30: AG.append((e[0] + q.uniform(-3, 3), e[1] + q.uniform(-3, 3), q.choice(['meyve', 'zeytin', 'dut', 'meyve', 'cinar']), q.uniform(4.5, 8)))
        elif u < .34: AG.append((e[0], e[1], 'servi', q.uniform(9, 15)))
for q in v['doku']:
    if q[0] in ('bahce', 'bostan', 'agaclik', 'bag', 'harap_kilise', 'kilise_kucuk'):
        for k in range(7 if q[0] == 'agaclik' else 3): AG.append((q[1] + r.uniform(-.5, .5) * q[3], q[2] + r.uniform(-.5, .5) * q[4], r.choice(['cinar', 'mese', 'dut', 'zeytin', 'servi']), r.uniform(6, 11)))
for L in kalan:
    e = L[0]; q = np.random.default_rng(int(abs(e[0] * 17 + e[1] * 39)) & 0xffffff)
    if q.random() < .30: a = e[2]; AG.append((e[0] - math.sin(a) * (e[5] * .5 + 4), e[1] - math.cos(a) * (e[5] * .5 + 4), q.choice(['dut', 'cinar', 'meyve', 'servi', 'meyve']), q.uniform(6, 10)))
for id, n, R0 in (('havariyun', 9, 36), ('khora', 9, 30), ('andreas', 10, 26), ('mokios', 14, 60), ('arkadius', 5, 16), ('lips', 7, 24), ('pantokrator', 7, 34), ('studios', 8, 32), ('ayasofya', 6, 62), ('hub_saray', 16, 52), ('polyeuktos', 6, 22)):
    e = next(q for q in v['eser'] if q[0] == id)
    for k in range(n): a = r.uniform(0, 6.28); AG.append((e[1] + math.cos(a) * R0 * r.uniform(.8, 1.2), e[3] + math.sin(a) * R0 * r.uniform(.8, 1.2), r.choice(['servi', 'servi', 'cinar', 'mese']), r.uniform(10, 16)))
# surun hemen ardı: bostan kenarı ağaçları, küçük korular
for k in range(26):
    u, w = r.uniform(-420, 420), r.uniform(104, 330); tur = r.choice(['meyve', 'zeytin', 'dut', 'cinar']); c = v2([u, 0, -w])
    for t in range(r.integers(2, 6)): AG.append((c[0] + r.uniform(-16, 16), c[2] + r.uniform(-16, 16), tur, r.uniform(4.5, 8.5)))
for x, z, tur, boy in AG:
    l = yerel([x, 0, z]); w = -l[2]
    if w < 98 or not sehir(x, z): continue
    tur = str(tur); boy = float(boy) * (1.5 if tur == 'servi' and boy < 9 else 1); Y.grup += 1; yy = yer(x, z) - .2
    if w > 640: yelpaze_agac(Y, tur, x, yy, z, boy, r, (O[0], O[2]))
    else: agac(Y, tur, x, yy, z, boy, r, govde=True, lob=3 if w < 210 and tur != 'servi' else (2 if w < 340 else 1))
# ---- yollar ve bahçe duvarları (yalnız yakın)
YK = [(sk, np.array(a[:2], float) + (np.array(b[:2], float) - np.array(a[:2], float)) * k / 8, min(en, 4.5) * .5) for sk, (_, en, pl) in enumerate(v['sokak']) for a, b in zip(pl[:-1], pl[1:]) for k in range(9)]
YK = [q for q in YK if 80 < -yerel([q[1][0], 0, q[1][1]])[2] < 420]; YKs, YKp, YKg = np.array([q[0] for q in YK]), np.array([q[1] for q in YK]), np.array([q[2] for q in YK])      # duvar başka yolun ağzını kapatmasın
for sk, (tur, en, pl) in enumerate(v['sokak']):
    pl = [np.array(q[:2], float) for q in pl]; hp = [yerel([q[0], 0, q[1]]) for q in pl]
    if not any(9 < -h[2] < 400 and abs(h[0]) < 520 for h in hp): continue
    N_ = [pl[0]]
    for a, b in zip(pl[:-1], pl[1:]):
        n = max(1, int(np.hypot(*(b - a)) / 9)); N_ += [a + (b - a) * k / n for k in range(1, n + 1)]
    N_ = np.array(N_); tg = np.gradient(N_, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True) + 1e-9; nn = np.stack([-tg[:, 1], tg[:, 0]], -1); g_ = min(en, 4.5) * .5
    yan = [s for s in (-1, 1) if r.random() < .42]; hd = r.uniform(1.1, 1.8); c = TAS[r.integers(4)] * r.uniform(.85, 1.05)
    for k in range(len(N_) - 1):
        m = yerel([(N_[k] + N_[k + 1])[0] / 2, 0, (N_[k] + N_[k + 1])[1] / 2])
        if not (13 < -m[2] < 400) or abs(m[0]) > 520: continue
        A = [N_[k] - nn[k] * g_, N_[k + 1] - nn[k + 1] * g_, N_[k + 1] + nn[k + 1] * g_, N_[k] + nn[k] * g_]; ym = [max(yer(*N_[k + q]), yer(*A[w_])) + .3 for q, w_ in ((0, 0), (1, 1), (1, 2), (0, 3))]; A = [(q[0], h, q[1]) for q, h in zip(A, ym)]
        if np.cross(np.subtract(A[1], A[0]), np.subtract(A[2], A[0]))[1] < 0: A = A[::-1]
        Y.grup += 1; gr_ = Y.grup; Y.grup = 3 if -m[2] < 97 else gr_; koy(Y, [(A, YOL_, ZEMIN, 0, [(s[0], s[2]) for s in A])], 0, 0, 0, 0)
        Y.grup = gr_
        if -m[2] < 112: continue          # duvar yok: çarpışması olmaz
        for s in yan:
            if r.random() < .10: continue
            p2, q2 = N_[k] + nn[k] * s * (g_ + .8), N_[k + 1] + nn[k + 1] * s * (g_ + .8)
            if min((np.hypot(*(YKp - m_).T) - YKg)[YKs != sk].min() for m_ in (p2, (p2 + q2) / 2, q2)) < 1.6: continue
            yp, yq = yer(*p2), yer(*q2); W_ = [(p2[0], yp - .5, p2[1]), (q2[0], yq - .5, q2[1]), (q2[0], yq + hd, q2[1]), (p2[0], yp + hd, p2[1])]
            for F in (W_, [W_[1], W_[0], W_[3], W_[2]]): koy(Y, [(F, c, DUVAR, (.6, .6, .95, .95), [(0, 90), (9, 90), (9, 88), (0, 88)])], 0, 0, 0, 0)
# ---- ufuk: gerçek arazinin yön başına en yüksek sırtı, üç bant + Adalar; 4 km'lik görüş menziline sıkıştırılmış
G0 = v2([0, 15, 0]); az0 = math.degrees(math.atan2(-Bz[2][2], -Bz[2][0]))
def sik(d): return 2250 + (d - 1900) * .34
for (r0, r1, renk, pus) in ((1930, 2700, '7d8a5e', .50), (2700, 3700, '7a8a72', .66), (3700, 5900, '7f8f8c', .78)):
    az = np.radians(np.arange(-104, 105, 1.6) + az0); rr = np.arange(r0, r1, 30.); Q = []
    for a in az:
        x = G0[0] + np.cos(a) * rr; z = G0[2] + np.sin(a) * rr; m = (abs(x) < 4190) & (abs(z) < 3840); h = np.where(m, genis[np.clip(((z + 3850) / 50).round().astype(int), 0, 154), np.clip(((x + 4200) / 50).round().astype(int), 0, 168)], -5)
        h = np.maximum(h, 0) + np.where(h > 4, 2.5 + 1.2 * math.sin(a * 91) + 1.0 * math.sin(a * 233 + 1), 0); k = np.argmax((h - G0[1]) / rr); Q.append((rr[k], h[k]))
    Y.grup += 1; c = lin(renk)
    for k in range(len(az) - 1):
        (d0, e0), (d1, e1) = Q[k], Q[k + 1]
        if max(e0, e1) < 6: continue
        pt = lambda a, d, h: (G0[0] + math.cos(a) * sik(d), G0[1] + (h - G0[1]) * sik(d) / d, G0[2] + math.sin(a) * sik(d)); d0 = d1 = (r0 + r1) / 2
        A = [pt(az[k], d0, -2), pt(az[k + 1], d1, -2), pt(az[k + 1], d1, max(e1, 0)), pt(az[k], d0, max(e0, 0))]; koy(Y, [(A, c, UFUK, (min(pus + .16, .95), min(pus + .16, .95), pus, pus), [(0, 0)] * 4)], 0, 0, 0, 0)
# ---- kandiller: seyrek pencere ışığı (gündüz gölgelendirici çizmez)
def kandil(x, y, z): Y.grup += 1; koy(Y, [([(x, y, z)] * 3, np.array([1, .6, .25]), KANDIL, 1, [(-.5, 0), (1.5, 0), (.5, 1.75)])], 0, 0, 0, 0)          # tek üçgen; hangisi görünür: sec.py
EVL = [e for L in kalan for e in L if e[7] in ('sira', 'dukkan', 'teras', 'konak', 'han')]; pk = np.array([1 / (120 + math.hypot(e[0] - O[0], e[1] - O[2])) for e in EVL])
for i in r.choice(len(EVL), 1100, replace=False, p=pk / pk.sum()):
    e = EVL[i]; c = np.array([O[0] - e[0], O[2] - e[1]]); c /= np.linalg.norm(c); g = max(e[4] * 0 + e[5], 5) * .5 + 1.2; kandil(e[0] + c[0] * g, yer(e[0], e[1]) + e[4] * r.choice([.36, .72]), e[1] + c[1] * g)
for id, n, h in (('havariyun', 3, 9), ('khora', 2, 6), ('pantokrator', 2, 8), ('studios', 1, 6), ('andreas', 2, 5), ('lips', 1, 5), ('ayasofya', 4, 40), ('tekfur', 3, 12), ('blakherna', 3, 10)):
    e = next(q for q in v['eser'] if q[0] == id)
    for k in range(n): c = np.array([O[0] - e[1], O[2] - e[3]]); c /= np.linalg.norm(c); s = r.uniform(-14, 14); kandil(e[1] + c[0] * 30 - c[1] * s, yer(e[1], e[3]) + h * r.uniform(.7, 1.2), e[3] + c[1] * 30 + c[0] * s)
Y.bitir(); print('ham üçgen', len(Y.V))
np.savez(IS + 'sur_ham.npz', **{k: getattr(Y, k) for k in 'VNCTOUG'})
