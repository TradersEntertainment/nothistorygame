"""G35 ağız parçaları: diş yayları (diş etiyle), dil. Hepsi ızgara: (satır, sütun, 3) yerel (s, t, x)."""
import numpy as np
from sekil import smooth

DIS_GEN = [0.88, 0.70, 0.76, 0.74, 0.74, 0.90]        # orta kesiciden arkaya diş genişliği (yan cm)
DIS_GEN_ALT = [0.60, 0.62, 0.70, 0.72, 0.74, 0.90]
DIS_KOL = [0.0, 0.10, 0.28, 0.5, 0.72, 0.90]          # diş içi sütunlar (0 = aralık)
# diş satırları: (yükseklik 0 kesici ucu … 1 diş eti çizgisi … 1,6 diş eti üstü, öne pay)
DIS_SATIR = [(0.10, -0.42), (0.0, -0.16), (0.10, -0.03), (0.45, 0.0), (0.85, -0.02), (1.0, -0.07), (1.12, 0.05), (1.75, -0.12)]


def dis_yayi(A, ust=True):
    """→ izgara (R, C, 3), U (sütun başına 0..1), dis (sütun başına diş içi konum 0..1), kol diş sırası"""
    ay = A.ay
    olc = ay.get("dis_olc", 1.0)
    if not ust:                             # alt yay dar: arka uçları o'da aşağı inince çenenin yanından dışarı taşıyordu (kara benek)
        olc *= ay.get("dis_alt_olc", 0.80)
    H, V, X = A.H * olc, A.V, A.X
    gen = np.array(DIS_GEN if ust else DIS_GEN_ALT) * H
    # genişlikleri de ±%6 düzensiz (sağ ve sol ayrı değil: yay ortada kalır)
    gen = gen * (1 + ay.get("dis_cesit", 0.55) * np.random.default_rng(41 if ust else 42).uniform(-0.06, 0.06, len(gen)))
    yari = []
    p = 0.0
    for i, g in enumerate(gen):
        for q in DIS_KOL:
            yari.append((p + q * g, q, i, g))
        p += g
    yari.append((p, 0.0, len(gen) - 1, gen[-1]))
    kol = [(-a, (1 - q) % 1.0 if q else 0.0, i, g) for a, q, i, g in yari[:0:-1]] + yari
    s = np.array([k[0] for k in kol]); q = np.array([k[1] for k in kol]); no = np.array([k[2] for k in kol])
    ara = np.minimum(q, 1 - q)              # 0 aralık, 0,5 diş ortası
    ara = np.where(q == 0, 0.0, ara)
    b0 = A.B(np.zeros(1), np.zeros(1))[0]
    ger = ay.get("dis_geri", 0.86) * X + (0.0 if ust else 0.30 * X)
    # yay: ortada düz, yanlara doğru geriye (yay boyu boyunca eğri)
    yay = ay.get("dis_yay", 0.78)
    R = 3.4 * H
    s2 = R * np.sin(np.clip(s / R, -1.45, 1.45)) * 1.02
    don = X * 3.0 * yay * (1 - np.cos(np.clip(s / R, -1.45, 1.45)))
    xe = b0 - ger - don
    # yanakta/köşede taban yüzeyinin gerisinde kal
    xs = A.B(np.clip(s2, -A.hw * 1.2, A.hw * 1.2), np.zeros(len(s))) - 0.95 * X
    xe = np.minimum(xe, xs)
    uc = ay.get("dis_uc", 0.24) if ust else ay.get("dis_uc_alt", 0.10)           # kesici ucu: temas çizgisinin altında (üst), (alt)
    boy = (ay.get("dis_boy", 1.0) if ust else ay.get("dis_boy_alt", 0.80)) * np.array([1.0, 0.92, 1.0, 0.9, 0.85, 0.8])[no]
    # dişler tıpatıp aynı olmasın ("takma diş"): boyu, öne duruşu, hafif dönüklüğü dişten dişe değişir (sabit tohum)
    ces = ay.get("dis_cesit", 0.55)
    rng = np.random.default_rng(35 if ust else 36)
    nd = 2 * len(gen); sag = (s > 0) | ((s == 0))
    sira = np.where(sag, no, no + len(gen))
    cb, cx, cd = rng.uniform(-1, 1, (3, nd)) * ces * np.array([[0.07], [0.09], [0.10]]) * (1.0 if ust else 0.85)
    boy = boy * (1 + cb[sira])
    don_y = (cx[sira] + cd[sira] * (q - 0.5) * 2) * np.clip(ara / 0.12, 0, 1) * X
    xe = xe + don_y
    out = np.zeros((len(DIS_SATIR), len(kol), 3))
    # kesici uçlar tek çizgide değil: yan kesici kısa, köpek dişi uzun, arkaya doğru yükselir (gülüş yayı) + küçük düzensizlik
    kes = 0.6 * np.array([0.0, 0.085, 0.01, 0.09, 0.13, 0.17] if ust else [0.02, 0.0, 0.03, 0.05, 0.07, 0.09])[no] + 0.028 * ces * rng.uniform(-1, 1, nd)[sira]
    kab = 0.17 * X * np.power(np.clip(ara / 0.5, 0, 1), 0.55)          # diş yüzünün kabarıklığı (aralıkta çukur)
    for r, (h, o) in enumerate(DIS_SATIR):
        # uç köşeleri yuvarlak; diş eti çizgisi dişin ortasında yukarı kavisli
        ek = 0.0
        if r in (0, 1, 2):
            ek = 0.11 * (1 - np.clip(ara / 0.24, 0, 1)) ** 1.5         # .17 yakında testere gibi okunuyordu
        if r in (4, 5, 6):
            ek = -0.16 * (1 - np.clip(ara / 0.5, 0, 1)) ** 1.6
        hh = h * boy + ek
        t = (-uc + kes + hh) * V if ust else (-uc - kes - hh) * V
        if not ust:                         # alt yay yanlarda alçalır (3/4 bakışta uzak yanda dişler basamak gibi yükselmesin)
            t = t - 0.32 * V * np.clip((np.abs(s2) / H - 0.9) / 1.6, 0, 1) ** 1.5
        k = 1.0 if 1 <= r <= 5 else (0.35 if r >= 6 else 0.6)
        out[r] = np.stack([s2, t, xe + o * X + kab * k], 1)
    U = (s - s[0]) / (s[-1] - s[0])
    return out, U, q, no


def dil(A, nc=11, nr=8):
    """Dil: önde alt dişlerin ardında uç, ortada tümsek; (R, C, 3)"""
    H, V, X = A.H, A.V, A.X
    b0 = A.B(np.zeros(1), np.zeros(1))[0]
    out = np.zeros((nr, nc, 3))
    for i in range(nr):
        u = i / (nr - 1)            # 0 uç … 1 kök
        gen = 1.98 * H * np.power(np.clip(1 - (1 - min(u / 0.45, 1.0)) ** 2.2, 0, 1), 0.5) + 0.15 * H
        for k in range(nc):
            a = -1 + 2 * k / (nc - 1)
            s = gen * np.sin(a * np.pi / 2)
            tum = np.cos(a * np.pi / 2) ** 0.5
            t = (-0.56 + 0.62 * np.sin(np.clip(u * 1.15, 0, 1) * np.pi * 0.62)) * V - (1 - tum) * 0.55 * V
            t -= 0.10 * V * np.exp(-(a / 0.16) ** 2) * (0.3 + 0.7 * u)            # orta oluk
            if i == 0:
                t -= 0.22 * V
            x = b0 - (1.75 + 2.9 * u) * X - 0.25 * X * a * a * (1 - u)
            out[i, k] = (s, t, x)
    return out
