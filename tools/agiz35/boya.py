"""G35 ağız dokusu: ten eski yüz dokusundan akar (eski boyalı dudak/bıyık maskelenip çevreden doldurulur), dudak tenden
türer, ağız içi sıcak kahve-gül, diş kırık beyaz, bıyık teli. Tek atlas 1024 × 512, sRGB."""
import numpy as np
from sekil import N, KD, ND, BOSLUK, smooth

AW, AH = 1024, 512
# atlas bölgeleri: (x0, y0, x1, y1) texel
B_AGIZ = (6, 4, 506, 508)
B_BIYIK = (522, 6, 1016, 214)
B_DISU = (522, 230, 1016, 316)
B_DISA = (522, 332, 1016, 408)
B_DIL = (522, 424, 760, 504)
# ağız satırlarının V konumu (0..1): kesim halkası, deri, dudak kesiti, boşluk
_v = [0.0] + list(np.linspace(0, 0.40, KD + 1)[1:])                       # halka + KD deri satırı
_v += list(0.40 + 0.34 * np.linspace(0, 1, 6)[1:])                       # KESIT 1..5 (kenar = 0.40'taki son deri satırıyla ayrı)
SATIR_V = None


def satir_v():
    """[halka, deri 0..KD-1, dudak 0..ND-1, boşluk 0..BOSLUK-1, gırtlak] → V"""
    v = [0.0]
    v += [0.42 * (i + 0.7) / (KD + 0.2) for i in range(KD)]
    v += [0.42 + 0.34 * x for x in (0.0, 0.16, 0.38, 0.62, 0.84, 1.0)]
    v += [0.79, 0.825, 0.86]
    v += [0.86 + 0.13 * (i + 1) / BOSLUK for i in range(BOSLUK)]
    v += [1.0]
    return np.array(v)


def lin(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255.0


def doldur(im, gec):
    """gec=False yerleri çevreden yumuşak doldurur (it-çek piramidi + Laplace gevşetme). im doğrusal (H,W,3)"""
    from scipy.ndimage import gaussian_filter, zoom
    h, w = gec.shape
    a = np.where(gec[..., None], im, 0.0); g = gec.astype(float)
    kat = [(a, g)]
    while min(kat[-1][1].shape) > 8:
        a, g = kat[-1]
        H2, W2 = a.shape[0] // 2 * 2, a.shape[1] // 2 * 2
        a4 = a[:H2, :W2].reshape(H2 // 2, 2, W2 // 2, 2, 3).sum((1, 3)); g4 = g[:H2, :W2].reshape(H2 // 2, 2, W2 // 2, 2).sum((1, 3))
        o = np.minimum(g4, 1.0) / np.maximum(g4, 1e-9)
        kat.append((a4 * o[..., None], np.minimum(g4, 1.0)))
    a, g = kat[-1]
    d = a / np.maximum(g, 1e-6)[..., None]
    d[g < 1e-6] = (a.sum((0, 1)) / max(g.sum(), 1e-9))
    for a, g in kat[-2::-1]:
        up = np.stack([zoom(d[..., k], (a.shape[0] / d.shape[0], a.shape[1] / d.shape[1]), order=1) for k in range(3)], -1)
        d = a + up * (1 - np.clip(g, 0, 1))[..., None]
    for sg in (12, 8, 5, 3, 2):
        for _ in range(6):
            b = np.stack([gaussian_filter(d[..., k], sg) for k in range(3)], -1)
            d = np.where(gec[..., None], im, b)
    return d


def onden(yz, UV, tex, yari=0.05, n=512):
    """Eski yüzün önden dik renk görüntüsü (doğrusal, (n,n,3)); satır t artan"""
    t = np.asarray(tex).astype(float)
    th, tw = t.shape[:2]
    T = lin(t)
    g = (np.arange(n) + 0.5) / n * 2 * yari - yari
    S, Tt = np.meshgrid(g, g)
    X, tri, bar = yz.x(S.ravel(), Tt.ravel())
    ok = tri >= 0
    uv = np.zeros((n * n, 2))
    I = yz.I[tri[ok]]
    uv[ok] = (UV[I] * bar[ok][:, :, None]).sum(1)
    u = (uv[:, 0] % 1.0) * tw - 0.5; v = (uv[:, 1] % 1.0) * th - 0.5
    x0 = np.floor(u).astype(int); y0 = np.floor(v).astype(int); fx = (u - x0)[:, None]; fy = (v - y0)[:, None]
    q = lambda y, x: T[np.clip(y, 0, th - 1), np.clip(x, 0, tw - 1)]
    c = (q(y0, x0) * (1 - fx) + q(y0, x0 + 1) * fx) * (1 - fy) + (q(y0 + 1, x0) * (1 - fx) + q(y0 + 1, x0 + 1) * fx) * fy
    return c.reshape(n, n, 3), ok.reshape(n, n), S, Tt


def sakal(ay, alan, S, T, yari, F):
    """Bıyık kolu ve ağız köşesi çevresindeki boyalı kıl (ayar "sakal": [{"kose": [[s, t], ...] sağ yarı, "renk", "yum" metre,
    "pay"}]): bıyık hacmi ile eski sakal arasında çıplak ten kalmasın, bıyık sakala karışsın"""
    from PIL import Image, ImageDraw
    from scipy.ndimage import gaussian_filter
    n = S.shape[0]
    for k in ay.get("sakal", []):
        im = Image.new("L", (n, n), 0); d = ImageDraw.Draw(im)
        for sg in (1, -1):
            d.polygon([((sg * a + yari) / (2 * yari) * n, (b + yari) / (2 * yari) * n) for a, b in k["kose"]], fill=255)
        m = np.asarray(im) / 255.0
        g = gaussian_filter(m, k.get("yum", 0.0012) / (2 * yari) * n)
        # tel: aşağı-dışa akan ince çizgi, kenarda tek tek kıl gibi dağılır
        x = gurultu((n, n), (5.0, 0.9), 31) * 0.55 + gurultu((n, n), (9.0, 2.2), 32) * 0.45
        g = np.clip(smooth(0.12, 0.88, g + 0.10 * x * (g * (1 - g) * 4)), 0, 1) * k.get("pay", 0.92)
        g = g * smooth(0.0, k.get("sonus", 0.24), -F)             # kesim sınırında eski dokuya döner (sert kenar olmasın)
        r = lin(k["renk"]) * (1 + 0.22 * x)[..., None]
        alan = alan * (1 - g)[..., None] + np.clip(r, 0, 1) * g[..., None]
    return alan


def ornekle(alan, yari, s, t):
    n = alan.shape[0]
    from scipy.ndimage import map_coordinates
    c = (s + yari) / (2 * yari) * n - 0.5; r = (t + yari) / (2 * yari) * n - 0.5
    return np.stack([map_coordinates(alan[..., k], [r, c], order=1, mode="nearest") for k in range(3)], -1)


def gurultu(sek, olcek, tohum):
    from scipy.ndimage import gaussian_filter
    r = np.random.default_rng(tohum).standard_normal(sek)
    g = gaussian_filter(r, olcek, mode="wrap")
    return g / (g.std() + 1e-9)


def bolge(b):
    x0, y0, x1, y1 = b
    return np.meshgrid((np.arange(x0 - 6, x1 + 6) + 0.5 - x0) / (x1 - x0), (np.arange(y0 - 4, y1 + 4) + 0.5 - y0) / (y1 - y0))


def uv(b, u, v):
    x0, y0, x1, y1 = b
    return np.stack([(x0 + u * (x1 - x0)) / AW, (y0 + v * (y1 - y0)) / AH], -1)


def yaz_bolge(A, b, c):
    x0, y0, x1, y1 = b
    A[max(y0 - 4, 0):y1 + 4, max(x0 - 6, 0):x1 + 6] = c[(0 if y0 >= 4 else 4 - y0):, (0 if x0 >= 6 else 6 - x0):][: min(y1 + 4, AH) - max(y0 - 4, 0), : min(x1 + 6, AW) - max(x0 - 6, 0)]


def yumusak_ara(v, dug, renk):
    """v'ye göre düğümler arası yumuşak renk"""
    out = np.zeros(v.shape + (3,))
    r = np.array(renk, float)
    for k in range(3):
        out[..., k] = np.interp(v, dug, r[:, k])
    return out


def agiz_dokusu(ay, grid_s, grid_t, alan, yari, bilgi):
    """grid_*: (satır, N+1) dinlenme (s,t) (halka … dudak kenarı … gırtlak). → doğrusal renk (H,W,3)"""
    sv = satir_v()
    U, Vv = bolge(B_AGIZ)
    u = np.clip(U, 0, 1); v = np.clip(Vv, 0, 1)
    from scipy.ndimage import map_coordinates
    ri = np.interp(v, sv, np.arange(len(sv))); ci = u * N
    s = map_coordinates(grid_s, [ri, ci], order=1, mode="nearest"); t = map_coordinates(grid_t, [ri, ci], order=1, mode="nearest")
    ten = ornekle(alan, yari, s, t)
    # eski dokunun üçgen lekeleri dudağın çevresinde yumuşar; halkaya doğru özgün dokuya döner (sınırda ton farkı yok)
    from scipy.ndimage import gaussian_filter
    n_ = alan.shape[0]; sg = ay.get("ten_yumusat", 0.0028) / (2 * yari) * n_
    yum = np.stack([gaussian_filter(alan[..., k], sg, mode="nearest") for k in range(3)], -1)
    ky = smooth(sv[1] * 0.3, sv[1 + KD] * 0.75, v)[..., None]
    ten = ten * (1 - ky) + ornekle(yum, yari, s, t) * ky
    # dudak kırmızısı: tenden türer (yerel tenin % payı + dudak tonu)
    vk = sv[1 + KD]; vt = sv[1 + KD + 5]                # kenar, temas
    p = (v - vk) / (vt - vk)                              # 0 kenar … 1 temas
    ph = u * 2 * np.pi
    ust = np.sin(ph) >= 0
    ten_ort = bilgi["ten"]
    dud = lin(ay.get("dudak", [142, 68, 61]))
    # kenar yumuşak geçer (yapıştırılmış halka gibi keskin çizgi değil)
    pay = ay.get("dudak_pay", 0.88) * smooth(-0.12, 0.34, p) * (0.85 + 0.15 * smooth(0.3, 1.0, p))
    # köşede dudak rengi söner
    kos = 1 - 0.18 * np.exp(-((np.abs(np.cos(ph)) - 1.0) / 0.05) ** 2)
    # kırmızı köşeye doğru incelip tene karışır (halka gibi tek ton değil)
    pay = pay * kos * (1 - 0.14 * smooth(0.60, 1.0, np.abs(np.cos(ph))))
    d = ten * (1 - pay[..., None]) + (dud * (0.55 + 0.45 * ten / np.maximum(ten_ort, 1e-4))) * pay[..., None]
    # dudak çizgileri (dikey ince) ve hafif ışık payı
    ciz = gurultu((8, u.shape[1]), (0.1, 1.6), 3)[2][None, :]
    ciz2 = gurultu((8, u.shape[1]), (0.1, 4.0), 4)[2][None, :]
    kir = smooth(0.0, 0.3, p) * (1 - smooth(1.0, 1.15, p))
    d *= (1 + 0.035 * kir * ciz + 0.03 * kir * ciz2)[..., None]
    kk = smooth(0.05, 0.60, np.abs(np.sin(ph)))         # köşede üst ve alt aynı tona gelir (basamak olmasın)
    isik = np.where(ust, 1 - 0.16 * kk, 1.0 + 0.20 * np.exp(-((p - 0.42) / 0.24) ** 2) * np.exp(-(np.cos(ph) / 0.55) ** 2))
    d *= (1 + (isik - 1) * kir)[..., None]
    # temas çizgisine doğru ıslak koyulaşma
    d *= (1 - 0.30 * smooth(0.72, 1.05, p))[..., None]
    # kenarın hemen altında (alt dudak altı) yumuşak gölge
    alt_g = (1 - ust) * np.exp(-((p + 0.20) / 0.16) ** 2) * np.exp(-(np.cos(ph) / 0.65) ** 2)
    d *= (1 - ay.get("alt_golge", 0.32) * alt_g)[..., None]
    # bıyığın dudak üstüne düşürdüğü gölge (bıyık ile dudak arasındaki ince deri uzaktan açık renk nokta gibi parlamasın)
    if ay.get("biyik"):
        bg = ust * smooth(-0.75, -0.30, p) * (1 - smooth(-0.02, 0.30, p)) * (1 - smooth(0.80, 0.98, np.abs(np.cos(ph))))
        g_ = ay.get("biyik_golge", 0.30)
        # bıyığın örttüğü deri kıl dibi rengindedir: ağız çok açılıp deri kıvrılınca bıyığın ortasından açık ten görünmez
        bi = ay["biyik"]; ku = np.array(bi["ust"]); sa = np.abs(s)
        ort = lin(np.mean(bi["renk"], 0)) * 0.55
        ic_ = ust * (1 - smooth(-0.22, -0.06, p)) * (1 - smooth(-0.0012, 0.0, t - np.interp(sa, ku[:, 0], ku[:, 1]) + 0.0012)) * (1 - smooth(0.45, 0.85, sa / ay["hw"]))
        d = d * (1 - 0.88 * ic_[..., None]) + ort * 0.88 * ic_[..., None]
        d *= 1 - bg[..., None] * g_ * np.array([0.92, 1.0, 1.05])
    if ay.get("biyik"):
        # bıyığın kenarında yumuşak kıl gölgesi: hacim yüze yapıştırılmış gibi kesik durmaz
        bi = ay["biyik"]; ku = np.array(bi["ust"]); ka = np.array(bi["alt"]); sa = np.abs(s)
        du_ = t - np.interp(sa, ku[:, 0], ku[:, 1]); da_ = np.interp(sa, ka[:, 0], ka[:, 1]) - t; ds_ = (sa - bi["yar"]) * 1.2
        uz_ = np.maximum(np.maximum(du_, da_), np.maximum(ds_, 0))
        go_ = np.exp(-np.clip(uz_, 0, None) / ay.get("biyik_ao", 0.0019)) * ust * (1 - smooth(-0.15, 0.02, p)) * smooth(0.02, 0.22, v / vk)
        ko_ = lin(np.mean(bi["renk"], 0)) / np.maximum(ten_ort, 1e-4)
        d = d * (1 - (0.42 * go_)[..., None] * (1 - np.clip(ko_, 0, 1)))
    # iç: ıslak yüz → cep → boşluk → gırtlak
    dug = [sv[1 + KD + 5], sv[1 + KD + 6], sv[1 + KD + 8], sv[1 + KD + ND], sv[1 + KD + ND + 2], 1.0]
    renk = [lin(x) for x in bilgi["ic"]]
    ic = yumusak_ara(v, dug, renk)
    # yanağın iç duvarı (köşeler) boğazdan açık: 3/4 bakışta uzak köşe koyu üçgen okunmasın
    ic = ic * (1 + 0.95 * smooth(0.55, 0.95, np.abs(np.cos(ph))) * smooth(sv[1 + KD + 6], sv[1 + KD + ND], v) * (1 - smooth(sv[1 + KD + ND], 1.0, v)))[..., None]
    # ağız tabanı dil rengine yakın: o'da 3/4'ten dilin yanı koyu boşlukta kesik bitmesin
    tb = (1 - ust) * (1 - smooth(0.55, 0.98, np.abs(np.cos(ph)))) * smooth(sv[1 + KD + 6], sv[1 + KD + 8], v) * (1 - smooth(sv[1 + KD + ND], sv[1 + KD + ND + 2], v)) * 0.62
    ic = ic * (1 - tb[..., None]) + lin([176, 78, 70]) * tb[..., None]
    k = smooth(sv[1 + KD + 4] * 0.4 + sv[1 + KD + 5] * 0.6, sv[1 + KD + 6], v)[..., None]
    out = d * (1 - k) + ic * k
    gr = gurultu(u.shape, 5, 11) * 0.012 + gurultu(u.shape, 1.6, 12) * 0.008
    out *= (1 + gr * smooth(0.0, 0.08, v))[..., None]
    return out


def dis_dokusu(ay, b, no, Us, ust, bilgi):
    U, Vv = bolge(b)
    u = np.clip(U, 0, 1); v = np.clip(Vv, 0, 1)
    # sütun ara değeri: diş içi konum
    q = np.interp(u, Us, np.arange(len(Us)))
    i = np.clip(np.floor(q).astype(int), 0, len(Us) - 2)
    from parca import DIS_KOL
    nk = len(DIS_KOL)
    # her diş nk sütun; aralık sütunları: |i − orta| nk'nın katı
    orta = (len(Us) - 1) // 2
    ara_k = np.arange(orta % nk, len(Us), nk)
    uz = np.min(np.abs(u[..., None] - Us[ara_k][None, None, :]), -1)
    dg = np.interp(u, 0.5 * (Us[ara_k][1:] + Us[ara_k][:-1]), np.diff(Us[ara_k]))
    ara = np.clip(uz / (0.5 * dg), 0, 1)                    # 0 aralık … 1 diş ortası
    rad = np.abs(u - 0.5) * 2
    # satır: V = satır sırası / (R−1); diş eti çizgisi 5. satır
    from parca import DIS_SATIR
    R = len(DIS_SATIR)
    h = np.interp(v * (R - 1), np.arange(R), [0.0, 0.0, 0.10, 0.45, 0.85, 1.0, 1.12, 1.75])
    dis = lin(ay.get("dis_renk", [232, 213, 184]))
    boyun = lin(ay.get("dis_boyun", [214, 182, 138])); etl = lin([168, 92, 82]); etk = lin([120, 62, 55])
    # sarımsı dipten açık uca; kesici ucu hafif saydam-gri
    c = dis * (1 - smooth(0.22, 1.0, h)[..., None]) + boyun * smooth(0.22, 1.0, h)[..., None]
    c = c * (1 - 0.07 * (1 - smooth(0.0, 0.16, h)))[..., None]
    c = c * (0.93 + 0.07 * ara)[..., None]
    # dişten dişe hafif ton farkı (köpek dişi daha koyu-sarı), sabit tohum
    di = np.clip(np.searchsorted(Us[ara_k], u, side="right") - 1, 0, len(ara_k) - 2)
    rng = np.random.default_rng(37 if ust else 38)
    ton = 1 + rng.uniform(-0.09, 0.03, len(ara_k)); sar = rng.uniform(0.0, 0.08, len(ara_k))
    uzk = np.abs(np.arange(len(ara_k)) + 0.5 - (len(ara_k) - 1) / 2)
    sar = sar + np.where((uzk > 2) & (uzk < 3), 0.07, 0.0); ton = ton * (1 - 0.055 * np.clip(uzk - 0.5, 0, 5))
    c = c * ton[di][..., None] * np.stack([np.ones_like(u), 1 - 0.4 * sar[di], 1 - sar[di]], -1)
    # aralık çizgisi: sıcak kahve, yumuşak
    ac = np.exp(-(ara / 0.17) ** 2)
    c = c * (1 - 0.62 * ac)[..., None] + lin([128, 88, 66]) * (0.62 * ac)[..., None]
    # diş eti: dişin üstünde kavisli
    eg = smooth(0.965, 1.02, h + 0.0 * ara)
    et = etl * (1 - smooth(1.05, 1.7, h)[..., None]) + etk * smooth(1.05, 1.7, h)[..., None]
    c = c * (1 - eg)[..., None] + et * eg[..., None]
    # yanlara doğru gölge (yanak)
    c *= (1 - 0.62 * smooth(0.34, 0.95, rad))[..., None]
    if not ust:
        c *= 0.86
    return c


def dil_dokusu(ay, bilgi):
    U, Vv = bolge(B_DIL)
    u = np.clip(U, 0, 1); v = np.clip(Vv, 0, 1)
    c = lin([206, 118, 106])[None, None] * (1 - smooth(0.2, 1.0, v)[..., None]) + lin([122, 66, 58]) * smooth(0.2, 1.0, v)[..., None]
    a = np.abs(u - 0.5) * 2
    c = c * (1 - 0.35 * smooth(0.55, 1.0, a))[..., None]
    c = c * (1 - 0.16 * np.exp(-(a / 0.10) ** 2))[..., None]
    # sırtta loş ıslak parlaklık: oluğun iki yanında yumuşak bant, arkaya doğru söner
    par = np.exp(-((a - 0.30) / 0.16) ** 2) * smooth(0.02, 0.16, v) * (1 - smooth(0.30, 0.66, v))
    c = c * (1 + 0.24 * par)[..., None] + 0.030 * par[..., None]
    c = c * (1 - 0.45 * smooth(0.35, 1.0, v))[..., None]
    c = c * (1 + 0.03 * gurultu(u.shape, 1.4, 21))[..., None]
    return c


def biyik_dokusu(ay, bi, Sg, Tg, satir):
    """Sg, Tg: (R, C) yerel konum; tel yönü ortada aşağı, uçta yana"""
    U, Vv = bolge(B_BIYIK)
    u = np.clip(U, 0, 1); v = np.clip(Vv, 0, 1)
    from scipy.ndimage import map_coordinates
    R, C = Sg.shape
    ri = v * (R - 1); ci = u * (C - 1)
    s = map_coordinates(Sg, [ri, ci], order=1, mode="nearest"); t = map_coordinates(Tg, [ri, ci], order=1, mode="nearest")
    m = np.clip(s / bi["yar"], -1, 1)
    h = ri / (R - 1)
    # tel çizgisi işlevi (düzey eğrileri tel): ortada aşağı, uca doğru dışa akan teller
    am = np.abs(m)
    psi = am - 0.30 * am * am - (bi.get("ak0", 0.06) + bi.get("ak1", 0.22) * am) * h
    p = psi * bi["yar"]
    q = (h + np.where(m < 0, 3.7, 0.0)) * 0.012
    # 1B gürültü tellerini p boyunca, q boyunca yavaş değişen
    def tel(dalga, tohum, boy):
        rng = np.random.default_rng(tohum)
        n = 512
        g = rng.standard_normal((64, n))
        from scipy.ndimage import gaussian_filter
        g = gaussian_filter(g, (1.0, 0.8), mode="wrap"); g /= g.std()
        return map_coordinates(g, [(q / boy) % 64, (p / dalga + np.where(m < 0, 200.3, 0.0)) % n], order=1, mode="grid-wrap")
    x = 0.60 * tel(0.00060, 5, 0.006) + 0.60 * tel(0.00026, 6, 0.004) + 0.35 * tel(0.0019, 8, 0.012)
    koyu, orta, acik = [lin(k) for k in bi["renk"]]
    k = np.clip(0.52 + bi.get("tel_guc", 0.34) * x, 0, 1)[..., None]
    c = np.where(k < 0.5, koyu + (orta - koyu) * (k / 0.5), orta + (acik - orta) * ((k - 0.5) / 0.5))
    # kök gölgesi (üst kenar) ve alt/arka gölge
    c = c * (1 - 0.20 * (1 - smooth(0.0, 0.16, h)))[..., None]
    c = c * (1 - 0.50 * smooth(0.52, 0.90, h))[..., None]
    return c
