"""G35 ağız dokusu: ten eski yüz dokusundan akar (eski boyalı dudak/bıyık maskelenip çevreden doldurulur), dudak tenden
türer, ağız içi sıcak kahve-gül, diş kırık beyaz. Bıyık ayrı bir parça değil: eski yüzün KENDİ boyalı bıyığı deri satırlarının
kabartmasına oturur (biyik_boya). Tek atlas 1024 × 512, sRGB."""
import numpy as np
from sekil import N, KD, ND, BOSLUK, smooth

AW, AH = 1024, 512
# atlas bölgeleri: (x0, y0, x1, y1) texel
B_AGIZ = (6, 4, 646, 508)
B_DISU = (664, 10, 1016, 126)
B_DISA = (664, 146, 1016, 246)
B_DIL = (664, 266, 900, 376)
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


def doku_oku(tex, uv):
    """Dokunun UV'deki rengi (doğrusal, çift doğrusal örnek)"""
    from scipy.ndimage import map_coordinates
    T = lin(np.asarray(tex).astype(float)); th, tw = T.shape[:2]
    return np.stack([map_coordinates(T[..., k], [uv[:, 1] % 1.0 * th - 0.5, uv[:, 0] % 1.0 * tw - 0.5], order=1, mode="nearest") for k in range(3)], -1)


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


def egri(k, x):
    """Ayardaki [[s, t], …] eğrisi (sağ yarı) → t(|s|), yumuşak"""
    from scipy.interpolate import PchipInterpolator
    q = np.array(k, float)
    return PchipInterpolator(q[:, 0], q[:, 1])(np.clip(np.abs(x), q[0, 0], q[-1, 0]))


def dalga(x, boy, tohum):
    """1B düzensiz dalga (ortalama 0, sapma 1): x metre-model, boy dalga boyu"""
    r = np.random.default_rng(tohum).uniform(-1, 1, 4096)
    q = np.asarray(x) / boy * 2 + 2048.0
    i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f)
    return (r[i % 4096] * (1 - f) + r[(i + 1) % 4096] * f) * 1.7


def kil_yonu(bi, S, T):
    """Kılın boyunca sabit kalan koordinat: ortada kıl aşağı, uca doğru dışa yatar; iki yarı ayrı"""
    m = np.clip(np.abs(S) / bi["yar"], 0, 1)
    return np.abs(S) + (0.25 + 1.3 * m) * (T - egri(bi["alt"], S)) + np.where(S < 0, 0.31, 0.0)


def biyik_alfa(ay, S, T, tutam=True, yum=1.0):
    """Bıyığın yeri 0 … 1: üst kenar tene yumuşak karışır, alt kenar kıl yönünde seyrelen düzensiz tutamlarla biter (testere
    dişi değil), kollar uca doğru söner. ayar biyik: ust / alt [[s, t], …] (eski boyadan ölçülen kenarlar), yar (kol ucu),
    ust_yum, alt_yum (geçiş), tut (tutam boyu; metre-model)"""
    bi = ay["biyik"]
    egim = lambda k: np.sqrt(1 + ((egri(k, np.abs(S) + 4e-4) - egri(k, np.abs(S) - 4e-4)) / 8e-4) ** 2)
    du = (egri(bi["ust"], S) - T) / egim(bi["ust"]); da = (T - egri(bi["alt"], S)) / egim(bi["alt"])          # kenara dik uzaklık
    yu, ya = bi.get("ust_yum", 0.0020) * yum, bi.get("alt_yum", 0.0016) * yum
    if tutam:
        p = kil_yonu(bi, S, T)
        a = bi.get("tut", 0.0008) * (1 - 0.8 * np.exp(-((np.abs(S) / ay["hw"] - 1.1) / 0.35) ** 2))      # ağız köşesinde düzgün: ayrık tutam kalmasın
        a = a * (1 - bi.get("orta_duz", 0.0) * np.exp(-(S / 0.0035) ** 2))                                # burun altında tutam arasından ten dikeni görünmesin
        d1, d2, d3 = dalga(p, 0.0052, 51), dalga(p, 0.0023, 52), dalga(p, 0.0011, 53)
        da = da + a * (0.75 * d1 + 0.50 * d2 + 0.35 * d3)
        du = du + a * (0.50 * d1 + 0.28 * d2 + 0.16 * d3)
    g = smooth(-0.5, 0.5, du / yu) * smooth(-0.5, 0.5, da / ya)
    return g * (1 - smooth(bi.get("uc_bas", 0.86), 1.0, np.abs(S) / bi["yar"]))


def biyik_boya(ay, im, ok, alan, S, T, yari, ten, mas):
    """Eski yüzün boyalı bıyığı: rengi ve açıklık dağılımı eski dokunun kendi bıyık piksellerinden (dudağa bitişik yırtık
    üçgenler elenir, boşluk komşu kıldan dolar), kenarı düzensiz tutam. Maske dışındaki özgün boya aynen kalır."""
    from scipy.ndimage import gaussian_filter
    bi = ay["biyik"]; n = S.shape[0]; mm = 0.00056 / (2 * yari) * n                  # 1 mm kaç piksel
    lum = lambda c: c @ np.array([0.2126, 0.7152, 0.0722])
    L = gaussian_filter(lum(im), 0.6 * mm); Lt = float(lum(ten))
    doy = (im.max(-1) - im.min(-1)) / np.maximum(im.max(-1), 1e-4)
    if bi.get("kil", "koyu") == "ak":
        kil = (L > bi.get("ak_pay", 0.95) * Lt) & (gaussian_filter(doy, 0.6 * mm) < bi.get("doy", 0.38))
    else:
        kil = L < bi.get("koyu", 0.42) * Lt
    ic = biyik_alfa(ay, S, T, False, 0.6) > 0.6
    if bi.get("kil", "koyu") != "ak":                                                      # eski dudağın koyu kırmızısı kıl sayılmaz
        kg = im[..., 0] / np.maximum(im[..., 1], 1e-4)
        kil &= gaussian_filter(kg, 0.6 * mm) < bi.get("kizil", 1.35) * np.median(kg[kil & ic & ok])
    for a, b in bi.get("disla", []):                                                       # eski dudak bandı: kaynak değil
        ic &= ~((np.abs(S) < a) & (T < b))
    kay = kil & ic & ok
    if kay.sum() < 200:
        q_ = ic & ok; raise SystemExit("AGIZ35 HATA: eski bıyık pikseli az (%d) alan=%d ic=%d L/Lt=%s doy=%s" % (kay.sum(), q_.sum(), ic.sum(), np.percentile(L[q_] / Lt, [10, 50, 90]).round(2) if q_.any() else "-", np.percentile(doy[q_], [10, 50, 90]).round(2) if q_.any() else "-"))
    B = doldur(im, kay)
    yu = np.stack([gaussian_filter(B[..., k], 0.9 * mm) for k in range(3)], -1)
    B = 0.35 * B + 0.65 * yu                                                               # doku üçgenlerinin kesik kenarı yumuşar
    # geniş, düşük karşıtlıklı tel: ortada aşağı, uca doğru dışa
    p = kil_yonu(bi, S, T)
    tel = 0.6 * dalga(p, 0.0026, 71) + 0.4 * dalga(p + 0.12 * T, 0.0011, 72)
    kr = bi.get("tel", 0.10)
    B = B * (1 + kr * tel)[..., None]
    if bi.get("orta_koyu"):                                                                # [yarı en, pay]: eski dokuda burun altı ten rengi parçaydı; bıyık ortada kopuk durmasın
        w = (bi["orta_koyu"][1] * np.exp(-(S / bi["orta_koyu"][0]) ** 4))[..., None]
        B = B * (1 - w) + np.median(im[kay], 0) * (1 + 0.8 * kr * tel)[..., None] * w
    # hacim: ortası biraz açık, alt kenarı koyu (kabartmanın gölgesi)
    h = (T - egri(bi["alt"], S)) / np.maximum(egri(bi["ust"], S) - egri(bi["alt"], S), 1e-4)
    B = B * (1 - bi.get("dip", 0.22) * (1 - smooth(0.0, 0.42, h)) + 0.06 * np.exp(-((h - 0.62) / 0.25) ** 2))[..., None]
    g = biyik_alfa(ay, S, T) * bi.get("pay", 1.0)
    if bi.get("sakalli"):                                                                  # bıyık sakala bağlı: yalnız silinen yer dolar
        g = g * np.clip(gaussian_filter(mas.astype(float), 0.8 * mm) * 1.6, 0, 1)
    else:                                                                                  # altta yüze düşen yumuşak koyuluk
        da = T - egri(bi["alt"], S)
        yan = 1 - smooth(0.75, 1.0, np.abs(S) / bi["yar"])
        # gölge yalnız bıyığın altında ve içinde: üstündeki yanak kararmaz (halkada sert kenarlı koyu yama kalıyordu)
        yan = yan * (1 - smooth(0.25, 0.75, (T - egri(bi["alt"], S)) / np.maximum(egri(bi["ust"], S) - egri(bi["alt"], S), 1e-4)))
        alan = alan * (1 - (bi.get("golge", 0.26) * yan * np.exp(-(np.minimum(da, 0) / 0.0026) ** 2))[..., None] * np.array([0.90, 1.0, 1.06]))
    return alan * (1 - g)[..., None] + np.clip(B, 0, 1) * g[..., None]


def sakal_boya(ay, im, ok, a, S, T, yari, ten):
    """Alt dudağın altı: eski gülümsemenin ten lekeleri silinir, sakal dudağın altına dek kendi rengiyle sürer; üst kenarı düz
    çizgi değil, kıl kıl biter. Renk eski dokunun kendi sakal pikselinden, tel ağzın üstünden yelpaze gibi açılır; kesim
    halkasında özgün doku aynen durur. ayar sakal_alt: ust [[s, t], …], koyu (tenin aydınlık payı), yum, tut, tel"""
    from scipy.ndimage import gaussian_filter
    from yuzey import yaricap
    q = ay["sakal_alt"]; n = S.shape[0]; mm = 0.00056 / (2 * yari) * n; k_ = egri(q["ust"], S)
    L = im @ np.array([0.2126, 0.7152, 0.0722]); Lt = float(ten @ np.array([0.2126, 0.7152, 0.0722]))
    doy = (im.max(-1) - im.min(-1)) / np.maximum(im.max(-1), 1e-4)
    halka = np.hypot(S, T) / yaricap(np.arctan2(T, S), ay["kesim"]) - 1.0                       # 0 kesim halkası, − içi
    kay = ok & (T < k_ - 0.0005) & (L < q.get("koyu", 0.4) * Lt) & (doy < q.get("doy", 0.6)) & (halka < 0.9)
    if kay.sum() < 200:
        raise SystemExit("AGIZ35 HATA: sakal pikseli az (%d)" % kay.sum())
    B = doldur(im, kay); B = 0.4 * B + 0.6 * np.stack([gaussian_filter(B[..., i], 1.3 * mm) for i in range(3)], -1)
    p = np.arctan2(S, 0.030 - T) * 0.040
    tel = 0.55 * dalga(p, 0.0040, 81) + 0.45 * dalga(p + 0.10 * T, 0.0015, 82)
    ic = 1 - smooth(-0.16, -0.02, halka)
    B = B * (1 + q.get("tel", 0.2) * tel * ic)[..., None]
    da = k_ - T + q.get("tut", 0.0012) * (1.0 * dalga(p, 0.0075, 91) + 0.45 * dalga(p, 0.0031, 92) + 0.16 * dalga(p + 0.3 * T, 0.0012, 93))
    g = (smooth(-0.5, 0.5, da / q.get("yum", 0.0042)) * q.get("pay", 1.0) * (1 - smooth(-0.03, 0.02, halka)))[..., None]
    return a * (1 - g) + np.clip(B, 0, 1) * g


def tras_boya(ay, a, S, T, yari):
    """İnce bıyık gölgesi (tıraşlı üst dudak): özgün yüzdeki kesintisiz yumuşak koyuluk. Yamada yalnız iki ucu kalmış, ağzın iki
    yanında is lekesi gibi duruyordu. ayar tras: ust / alt [[s, t], …], yar, pay, renk (doğrusal çarpan), yum"""
    q = ay["tras"]; y = q.get("yum", 0.0032)
    g = smooth(-0.5, 0.5, (egri(q["ust"], S) - T) / y) * smooth(-0.5, 0.5, (T - egri(q["alt"], S)) / y) * (1 - smooth(0.62, 1.0, np.abs(S) / q["yar"]))
    g = np.clip(g * q["pay"] * (1 + 0.22 * gurultu(S.shape, 1.1, 7) + 0.10 * gurultu(S.shape, 3.5, 8)), 0, 1)[..., None]
    return a * (1 - g * (1 - np.array(q["renk"])))


def ten_alani(ay, im, ok, mas, S, T, yari, ten):
    """Ağız çevresinin ten rengi → (özgün, yumuşak): eski boyalı dudak (maske) çevreden dolar, bıyık yerine boyanır. Yumuşak
    olanı eski dokunun kesik üçgenlerini ortanca süzgeçle siler: lekeler gider, boyalı bıyık ve sakalın kenarı durur."""
    from scipy.ndimage import gaussian_filter, median_filter
    n = S.shape[0]; mm = 0.00056 / (2 * yari) * n
    al = doldur(im, ok & ~mas)
    bi = ay.get("biyik") or {}
    if bi.get("ust_ten"):                                  # burnun arkasındaki dolgu bıyığın koyusunu almasın (yandan bakışta köşeli koyu yama)
        w = (smooth(0.0, 0.003, T - egri(bi["ust"], S)) * bi["ust_ten"] * mas)[..., None]
        al = al * (1 - w) + ten * 0.86 * w
    if ay.get("dolgu_ten"):                                # kır sakalın griliği dudağın çevresine yayılmasın: dolgu tene çekilir
        w = ay["dolgu_ten"] * np.clip(gaussian_filter(mas.astype(float), 1.5 * mm) * 1.3, 0, 1)[..., None]
        al = al * (1 - w) + ten * w
    k = int(2 * round(ay.get("leke", 1.6) * mm) + 1)
    yu = np.stack([median_filter(al[..., i], k, mode="nearest") for i in range(3)], -1)
    yu = np.stack([gaussian_filter(yu[..., i], ay.get("leke_yum", 0.8) * mm) for i in range(3)], -1)
    if ay.get("filtrum"):                                  # burun altındaki zeytin lekesi: [yarı en, pay, tenin aydınlık payı]; halkada özgün doku kalır
        s_, p_, k_ = ay["filtrum"]
        w = p_ * np.exp(-(S / s_) ** 4)[..., None]
        yu = yu * (1 - w) + ten * k_ * w
    gr = (0.035 * gurultu(mas.shape, 6, 1) + 0.02 * gurultu(mas.shape, 2.5, 2)) * mas      # doldurulan yere hafif boya dokusu
    out = []
    for a in (al, yu):
        if ay.get("sakal_alt"):
            a = sakal_boya(ay, im, ok, a, S, T, yari, ten)
        if ay.get("tras"):
            a = tras_boya(ay, a, S, T, yari)
        if ay.get("biyik"):
            a = biyik_boya(ay, im, ok, a, S, T, yari, ten, mas)
        if ay.get("burun_golge"):                          # [yarı en, alt t, pay]: burnun altına düşen yumuşak gölge (gölgesiz iç mekân lambası burnun altını da aydınlatıyor)
            g_ = ay["burun_golge"]
            a = a * (1 - g_[2] * np.exp(-(S / g_[0]) ** 4) * smooth(g_[1] - 0.003, g_[1] + 0.003, T))[..., None]
        out.append(a * (1 + gr)[..., None])
    return out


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
    # halka satırı kesimin GERÇEK köşelerinden (hu, konum): 64 sütunluk yaklaşık eğri, rengin dik değiştiği yanakta kesim boyunca
    # ton basamağı bırakıyordu (Theodoros, Fatih)
    hu, hp = bilgi["halka"]
    w0 = np.clip(1.0 - ri, 0, 1)
    e = [np.interp(u, hu, hp[:, k]) - np.interp(ci, np.arange(N + 1), g[0]) for k, g in ((0, grid_s), (1, grid_t))]
    s = map_coordinates(grid_s, [ri, ci], order=1, mode="nearest") + w0 * e[0]; t = map_coordinates(grid_t, [ri, ci], order=1, mode="nearest") + w0 * e[1]
    ten = ornekle(alan[0], yari, s, t)
    # eski dokunun üçgen lekeleri dudağın çevresinde yumuşar; halkaya doğru özgün dokuya döner (sınırda ton farkı yok)
    ky = smooth(0.0, sv[1 + KD] * 0.45, v)[..., None]
    ten = ten * (1 - ky) + ornekle(alan[1], yari, s, t) * ky
    if ay.get("halka_esle"):
        # [satır payı, burun yarı eni, açı aralığı]: önden izdüşüm burun kanadı ile yanağın kıvrımında yanlış noktayı okuyor, halka gövdeden koyu
        # ya da açık kalıp köşeli bir yama kenarı veriyordu. Halka gövdenin gerçek rengini alır, fark içeriye söner (burnun arkasında uygulanmaz)
        from scipy.ndimage import gaussian_filter1d
        h_, b_ = ay["halka_esle"][:2]; uh, rh = bilgi["halka_renk"]
        i0 = int(np.argmin(np.abs(v[:, 0])))
        fk = np.stack([np.interp(u[i0], uh, rh[:, k]) for k in range(3)], -1) - ten[i0]
        fk = gaussian_filter1d(fk, 1.2, axis=0, mode="wrap")
        if b_ > 0:
            fk = fk * np.where(t[i0] > 0, smooth(b_ * 0.85, b_ * 1.15, np.abs(s[i0])), 1.0)[:, None]
        if len(ay["halka_esle"]) > 2:                     # [başı, sonu] derece: gövdenin doku adası kenarı dolgu rengi taşıyorsa orası dışarıda kalır
            a0, a1 = ay["halka_esle"][2]; ac = np.degrees(np.arctan2(t[i0], s[i0])) % 360
            fk = fk * (smooth(a0 - 8, a0 + 8, ac) * (1 - smooth(a1 - 8, a1 + 8, ac)))[:, None]
        ten = np.clip(ten + fk[None] * ((1 - smooth(0.0, sv[1 + KD] * h_, v)) ** 1.5)[..., None], 0, 1)
    if ay.get("orta_sil"):                                # [yarı en, v0, v1] (u payı): eski bıyıktan kalan dar koyu çizgi üst dudağın ortasında çentik okunuyordu;
        h_, v0, v1 = ay["orta_sil"]                       # orta sütunlar iki yanındaki renge eşitlenir
        yak = [ten[:, int(np.argmin(np.abs(u[0] - (0.25 + k * h_ * 1.6))))][:, None] for k in (-1, 1)]
        o_ = np.clip((u - 0.25) / (3.2 * h_) + 0.5, 0, 1)[..., None]
        w = (np.exp(-((u - 0.25) / (1.25 * h_)) ** 6) * smooth(v0 - 0.05, v0 + 0.05, v) * (1 - smooth(v1, v1 + 0.05, v)))[..., None]
        ten = ten * (1 - w) + (yak[0] * (1 - o_) + yak[1] * o_) * w
    # dudak kırmızısı: tenden türer (yerel tenin % payı + dudak tonu)
    vk = sv[1 + KD]; vt = sv[1 + KD + 5]                # kenar, temas
    p = (v - vk) / (vt - vk)                              # 0 kenar … 1 temas
    ph = u * 2 * np.pi
    ust = np.sin(ph) >= 0
    ten_ort = bilgi["ten"]
    dud = lin(ay.get("dudak", [142, 68, 61]))
    # kenar yumuşak geçer (yapıştırılmış halka gibi keskin çizgi değil)
    pay = ay.get("dudak_pay", 0.88) * smooth(-0.12 - ay.get("dudak_yum", 0.10), 0.34 + ay.get("dudak_yum", 0.10), p) * (0.85 + 0.15 * smooth(0.3, 1.0, p))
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
    d *= (1 - ay.get("temas", 0.38) * smooth(0.70, 1.02, p))[..., None]
    if ay.get("temas_ton"):                               # soğuk gök ışığı alan sahnede temas çizgisi mor okunmasın
        d *= 1 + (np.array(ay["temas_ton"]) - 1) * smooth(0.55, 1.0, p)[..., None]
    # kenarın hemen altında (alt dudak altı) yumuşak gölge
    alt_g = (1 - ust) * np.exp(-((p + 0.20) / 0.16) ** 2) * np.exp(-(np.cos(ph) / 0.65) ** 2)
    d *= (1 - ay.get("alt_golge", 0.32) * alt_g)[..., None]
    if ay.get("biyik"):
        # bıyığın üst dudağa düşürdüğü yumuşak gölge (kenarı tutamlı: kırmızının üst kıyısında kıl uçları)
        g_ = ay.get("biyik_golge", 0.30) * ust * (1 - smooth(-0.05, 0.62, p + 0.045 * dalga(s, 0.0026, 81) + 0.02 * dalga(s, 0.0011, 82))) \
            * smooth(-0.45, -0.05, p) * (1 - smooth(0.80, 1.0, np.abs(np.cos(ph))))
        d *= 1 - g_[..., None] * np.array([0.92, 1.0, 1.05])
    if ay.get("biyik_ort"):
        # bıyık telleri üst dudağın üst kısmını örter: dudak bıyığı kesen temiz kenarlı bir halka gibi durmaz
        kil = ten[int(np.argmin(np.abs(p[:, 0] + 0.30)))][None]
        uz_ = ay["biyik_ort"] * (1 + 0.16 * dalga(s, 0.0030, 83) + 0.05 * dalga(s, 0.0012, 84))
        a_ = 0.92 * ust * (1 - smooth(uz_ - 0.34, uz_ + 0.24, p)) * smooth(-0.40, -0.10, p) * (1 - smooth(0.86, 1.0, np.abs(np.cos(ph))))
        d = d * (1 - a_[..., None]) + kil * a_[..., None]
        # sarkan bıyık ağız köşesini de örter: köşede dudak rengi bir halka bıyığın üstüne binmez
        k_ = ay.get("biyik_kose", 0.0) * smooth(0.70, 0.96, np.abs(np.cos(ph))) * smooth(-0.40, -0.10, p) * (1 - 0.45 * smooth(0.62, 1.0, p))
        d = d * (1 - k_[..., None]) + kil * k_[..., None]
    # iç: ıslak yüz → cep → boşluk → gırtlak
    dug = [sv[1 + KD + 5], sv[1 + KD + 6], sv[1 + KD + 8], sv[1 + KD + ND], sv[1 + KD + ND + 2], 1.0]
    renk = [lin(x) * k_ for x, k_ in zip(bilgi["ic"], (1.0, 1.0, 0.88, 0.60, 0.40, 0.28))]      # boğaza doğru koyulur: o/u'da ağız içi düz kahverengi duvar okunmasın
    ic = yumusak_ara(v, dug, renk)
    # yanağın iç duvarı (köşeler) boğazdan açık: 3/4 bakışta uzak köşe koyu üçgen okunmasın
    ic = ic * (1 + 0.20 * smooth(0.50, 0.98, np.abs(np.cos(ph))) * smooth(sv[1 + KD + 6], sv[1 + KD + ND], v) * (1 - smooth(sv[1 + KD + ND], 1.0, v)))[..., None]
    # köşede yanağın iç yüzü: üst dişle dudak arasındaki dar aralık siyah boşluk okunuyordu
    yn = ay.get("kose_ic", 0.78) * smooth(0.48, 0.88, np.abs(np.cos(ph))) * smooth(sv[1 + KD + 5], sv[1 + KD + 7], v) * (1 - smooth(sv[1 + KD + ND + 1], sv[1 + KD + ND + 3], v))
    ic = ic * (1 - yn[..., None]) + lin(ay.get("kose_renk", [118, 52, 45])) * yn[..., None]
    # ağız tabanı dil rengine yakın: o'da 3/4'ten dilin yanı koyu boşlukta kesik bitmesin
    tb = (1 - ust) * (1 - smooth(0.55, 0.98, np.abs(np.cos(ph)))) * smooth(sv[1 + KD + 6], sv[1 + KD + 8], v) * (1 - smooth(sv[1 + KD + ND], sv[1 + KD + ND + 2], v)) * 0.62
    ic = ic * (1 - tb[..., None]) + lin([146, 62, 55]) * tb[..., None]
    if ay.get("taban_dil"):
        # taban gırtlağa dek sürer: o/ö/u/ü'de dar açıklıktan yalnız son satırlar görünür, orası düz siyah delik okunuyordu.
        # Altta geride duran dilin sırtı (loş kırmızı), üstte koyu boşluk; ikisinin arası yumuşak
        tb = smooth(0.04, 0.80, -np.sin(ph) * (1 - ust)) * smooth(sv[1 + KD + ND - 1], sv[1 + KD + ND + 1], v) * (1 - 0.50 * smooth(sv[1 + KD + ND + 2], 1.0, v)) * ay["taban_dil"]
        ic = ic * (1 - tb[..., None]) + lin(ay.get("taban_renk", [172, 84, 76])) * np.array(ay.get("dil_ton", [1.0, 1.0, 1.0])) * tb[..., None]
    # boğazın kapağı tek düz renk disk okunmasın (o/ö'de dilin arkası): ortasına doğru koyulur
    ic = ic * (1 - ay.get("bogaz", 0.62) * smooth(sv[1 + KD + ND + BOSLUK - 1] - 0.004, 1.0, v))[..., None]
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
    dis = lin(ay.get("dis_renk", [234, 222, 202]))
    boyun = lin(ay.get("dis_boyun", [218, 196, 162]))
    # diş, aynı ışıkta yanaktan parlak olmasın (ağızda gölge yok, kendi rengi gölgeyi taşır): gölgelendiricinin ağız içi payı
    # (0,72) ile birlikte en açık diş ≈ dis_tavan × tenin parlaklığı
    pl = np.array([0.2126, 0.7152, 0.0722])
    kis = min(1.0, ay.get("dis_tavan", 1.12) * float(bilgi["ten"] @ pl) / (0.72 * float(dis @ pl)))
    dis, boyun = dis * kis * np.array([1.03, 0.985, 0.95]), boyun * kis * np.array([1.03, 0.985, 0.95])      # kısılınca zeytine kaçmasın
    etl = lin([168, 92, 82]); etk = lin([120, 62, 55])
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
    c = lin(ay.get("dil_renk", [170, 84, 79]))[None, None] * (1 - smooth(0.2, 1.0, v)[..., None]) + lin([122, 66, 58]) * smooth(0.2, 1.0, v)[..., None]
    a = np.abs(u - 0.5) * 2
    c = c * (1 - 0.35 * smooth(0.55, 1.0, a))[..., None]
    c = c * (1 - 0.16 * np.exp(-(a / 0.10) ** 2))[..., None]
    # sırtta loş ıslak parlaklık: oluğun iki yanında yumuşak bant, arkaya doğru söner
    par = np.exp(-((a - 0.30) / 0.16) ** 2) * smooth(0.02, 0.16, v) * (1 - smooth(0.30, 0.66, v))
    c = c * (1 + 0.24 * par)[..., None] + 0.030 * par[..., None]
    c = c * (1 - 0.45 * smooth(0.35, 1.0, v))[..., None]
    c = c * (1 + 0.03 * gurultu(u.shape, 1.4, 21))[..., None]
    return c * np.array(ay.get("dil_ton", [1.0, 1.0, 1.0]))              # sahnenin soğuk ışığında dil mora dönmesin
