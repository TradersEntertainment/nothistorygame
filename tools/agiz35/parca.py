"""G35 ağız parçaları: diş yayları (diş etiyle), dil, bıyık. Hepsi ızgara: (satır, sütun, 3) yerel (s, t, x)."""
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
    H, V, X = A.H * olc, A.V, A.X
    gen = np.array(DIS_GEN if ust else DIS_GEN_ALT) * H
    # genişlikleri de ±%6 düzensiz (sağ ve sol ayrı değil: yay ortada kalır)
    gen = gen * (1 + ay.get("dis_cesit", 1.0) * np.random.default_rng(41 if ust else 42).uniform(-0.06, 0.06, len(gen)))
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
    yay = ay.get("dis_yay", 1.0)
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
    ces = ay.get("dis_cesit", 1.0)
    rng = np.random.default_rng(35 if ust else 36)
    nd = 2 * len(gen); sag = (s > 0) | ((s == 0))
    sira = np.where(sag, no, no + len(gen))
    cb, cx, cd = rng.uniform(-1, 1, (3, nd)) * ces * np.array([[0.07], [0.09], [0.10]]) * (1.0 if ust else 0.85)
    boy = boy * (1 + cb[sira])
    don_y = (cx[sira] + cd[sira] * (q - 0.5) * 2) * np.clip(ara / 0.12, 0, 1) * X
    xe = xe + don_y
    out = np.zeros((len(DIS_SATIR), len(kol), 3))
    kab = 0.17 * X * np.power(np.clip(ara / 0.5, 0, 1), 0.55)          # diş yüzünün kabarıklığı (aralıkta çukur)
    for r, (h, o) in enumerate(DIS_SATIR):
        # uç köşeleri yuvarlak; diş eti çizgisi dişin ortasında yukarı kavisli
        ek = 0.0
        if r in (0, 1, 2):
            ek = 0.13 * (1 - np.clip(ara / 0.22, 0, 1)) ** 1.5
        if r in (4, 5, 6):
            ek = -0.16 * (1 - np.clip(ara / 0.5, 0, 1)) ** 1.6
        hh = h * boy + ek
        t = (-uc + hh) * V if ust else (-uc - hh) * V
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


def biyik(A, bi, xust):
    """Bıyık hacmi: üst kenarı burun altına/yanağa oturan, alt kenarı üst dudağın önüne sarkan kütle.
    bi: {"yar": yarı genişlik, "ust": [[s, t], ...] sağ yarı üst kenar, "alt": [[s, t], ...] alt kenar, "kal": kalınlık X}
    → izgara (R, C, 3) kapalı kabuk (ön + alt + arka), U (0..1), satır payı"""
    from scipy.interpolate import PchipInterpolator
    nc = bi.get("kol", 61)
    yar = bi["yar"]
    m = np.linspace(-1, 1, nc)
    s = yar * np.sign(m) * np.abs(m) ** 0.92
    ku = np.array(bi["ust"]); ka = np.array(bi["alt"])
    fu = PchipInterpolator(ku[:, 0], ku[:, 1]); fa = PchipInterpolator(ka[:, 0], ka[:, 1])
    asl = np.abs(s)
    tu = fu(np.clip(asl, ku[0, 0], ku[-1, 0])); ta = fa(np.clip(asl, ka[0, 0], ka[-1, 0]))
    rng = np.random.default_rng(bi.get("tohum", 7))
    # alt kenar tutamları: düzensiz uçlar
    # (dalga boyu en az 5 sütun: daha sıkı dalga sütunlar arasında örneklenemez, kenar testere dişi okunur)
    f = m * nc / 2
    from scipy.ndimage import gaussian_filter1d
    gz = gaussian_filter1d(rng.uniform(-1, 1, nc + 8), 1.5)[4:-4]
    tut = 0.45 * np.sin(f * 0.62 + 0.7) + 0.30 * np.sin(f * 1.17 + 2.0) + 0.75 * gz
    env = np.power(np.clip(1 - np.abs(m) ** 3.0, 0, 1), 0.65)
    kal = bi.get("kal", 0.62) * A.X * (0.25 + 0.75 * env)
    # sakala karışan kol: uca doğru yassılır (yapıştırma şerit gibi durmasın)
    kal = kal * (1 - bi.get("uc_ince", 0.0) * smooth(0.35, 0.95, np.abs(m)))
    # üst dudağın kırmızısı açıkta: alt kenar dudağın üst sınırında, dudak çizgisinin en az 3 mm (1,7e-3 model) üstünde biter;
    # köşenin dışında kollar serbest
    ke = A.rest["dudak"][0][A.ust]; o_ = np.argsort(ke[:, 0])
    tk = np.interp(s, ke[o_, 0], ke[o_, 1])
    enaz = np.maximum(tk - bi.get("ortme", 0.10) * A.hu * A.V, 0.0019 + A.egri * A.V)
    ta = ta + np.clip(enaz - ta, 0, None) * (1 - smooth(1.0, 1.0 + bi.get("kol_gec", 0.30), asl / A.hw))
    tu = np.maximum(tu, ta + bi.get("en_az", 0.42) * A.V * (1 - smooth(1.0, 1.3, asl / A.hw)))
    ta = ta + tut * bi.get("tutam", 0.10) * A.V * env
    satir = [(0.0, -0.25), (0.10, 0.30), (0.26, 0.66), (0.46, 0.92), (0.66, 1.02), (0.84, 0.94), (0.95, 0.72), (1.0, 0.40), (0.97, 0.10),
             (0.86, -0.08)]
    # uçta kabuk tek noktada kapanır (yandan açık çentik kalmasın)
    son = np.sqrt(np.clip(1 - np.clip((np.abs(m) - 0.90) / 0.10, 0, 1) ** 2, 0, 1))
    to = 0.45 * tu + 0.55 * ta
    tu = to + (tu - to) * son; ta = to + (ta - to) * son
    kal = kal * (0.12 + 0.88 * son)
    ol = 0.10 * np.sin(f * 1.35 + 1.0) + 0.08 * np.sin(f * 2.3 + 0.3)          # tel öbekleri: hafif oluk
    out = np.zeros((len(satir), nc, 3))
    orta = 1 - bi.get("orta_oluk", 0.22) * np.exp(-(s / (0.16 * yar)) ** 2)     # burun altında orta oluk
    for r, (h, o) in enumerate(satir):
        t = tu + (ta - tu) * h
        k = kal * o * (orta if o > 0 else 1.0)
        if 1 <= r <= 7:
            k = k * (1 + ol)
        # tel yönü: aşağı doğru yanlara açılır
        ss = s * (1 + 0.035 * h)
        x = np.maximum(A.B(ss, t), 0 if xust is None else xust(ss, t))
        # uç yüze gömülür (yandan yüzle arasında ışık kalmasın)
        out[r] = np.stack([ss, t, x + k - 0.16 * A.X * (1 - son)], 1)
    return out, (m + 1) / 2, np.array([h for h, _ in satir])
