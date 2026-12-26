#!/usr/bin/env python3
"""G31 yüz aracı: kadro modeline yüz kemikleri (Jaw, dudak köşeleri, kaşlar, göz kapakları), dudak yarığı + koyu ağız içi
ve göz kapağı yaması ekler. GLB yerinde yazılır; kaynak HER ZAMAN tabandaki temiz git kopyasıdır (araç tekrar koşulabilir).

Kullanım:
  python3 tools/yuz/yuz.py [--kuru] [--kare] ad1 ad2 ...      (ad yoksa: bütün kadro)
  --kuru: GLB yazılmaz, yalnız ölçü ve kare (inceleme)
  --kanit=<kök>: nirengi kareleri <kök>/kare/nirengi/<ad>.png (varsayılan docs/_kanit_yuz31b)

Yöntem (KARARLARIM 1): kemik ağırlıklı. Head'in çocuğu 7 kemik:
  Jaw (çene menteşesi: kulak önü, burun–ağız arası yükseklik), Agiz_R/Agiz_L (dudak köşeleri),
  Kas_R/Kas_L (kaş ortası), Kapak_R/Kapak_L (göz kapağı: göz ortasının gerisinde döner).
Topoloji eki (DÜZELTME 11): dudak çizgisinde köşe ikileme (alt dudak çeneye gider) + çene açılınca görünen koyu iç perde
(dinlenmede çökük); göz başına dinlenmede çökük ten rengi kapak yaması (kapak kemiği döndükçe gözün üstüne iner).
Ölçüt: model başına ≤ +60 üçgen. Head ağırlığı < 0,5 köşelere yüz ağırlığı verilmez.
Ölçüler tools/yuz/olcu.json'a; elle nirengi düzeltmesi aynı dosyanın "elle" alanında (piksel, 512'lik önden çizim)."""
import os, sys, json, subprocess, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import KOK, KADRO, ON, kaynat, doku, agirlik, cizdoku, rot_y
from glb import acc, mat_trs, dunyalar
import bul as BUL

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
YUZ_KEMIK = ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L", "DudakUst", "DudakAlt"]
YUZ_KEMIK_G31 = YUZ_KEMIK[:7]
# G33c ağız geometrisi (tools/yuz/agiz3.py): "yerel" (modelin kesiği boyalı dudak çizgisine oturur, yoğunlaşır),
# "sablon" (ağız bölgesi kanonik dudak ağıyla yeniden örülür), "g31" (eski kesik + düz cep + diş bandı)
AGIZ3 = os.environ.get("YUZ_AGIZ", "yerel")
# G33c: göz kapağı geometrisi yalnız YUZ_KAPAK=1 ile (oyunda kırpma kapalı: g_deri_yuz.gd KIRPMA=false; ağız bütçesi)
KAPAK_KUR = os.environ.get("YUZ_KAPAK", "0") == "1"
KAPAK_SEG = 6       # göz başına kapak sütun aralığı (7 sütun; G31b: kavisli şerit göz küresine otursun diye)
AGIZ_SEG_EN = 9     # dudak yolunda en çok parça


def git_oku(ad):
    """Kaynak: dosyanın git geçmişindeki EN SON YÜZSÜZ sürümü (DÜZELTME 12: G31'in yazdığı yüzlü sürüm değil; G31'den
    sonra eklenen model de olur). Geçmişte yoksa (sığ klon) diskteki — yüzsüzse."""
    yol = "assets/models/g/kadro/%s.glb" % ad
    import struct
    def coz(b):
        jl = struct.unpack("<I", b[12:16])[0]
        j = json.loads(b[20:20 + jl])
        b0 = 20 + jl
        bl = struct.unpack("<I", b[b0:b0 + 4])[0]
        return j, bytearray(b[b0 + 8:b0 + 8 + bl])
    def yuzlu(j):
        return any(j["nodes"][x].get("name") in YUZ_KEMIK for x in j["skins"][0]["joints"])
    adaylar = []
    # G33c: YUZ_KAYNAK_DIZIN (yuzsuz.py'nin şimdiki yüzlü GLB'den geri kurduğu kaynak) ÖNCE: geçmişteki eski yüzsüz
    # sürüm, G31'den sonra gövdeye/ele yapılmış düzeltmeleri geri alırdı
    ek = os.environ.get("YUZ_KAYNAK_DIZIN", "")
    if ek and os.path.exists(os.path.join(ek, ad + ".glb")):
        adaylar.append(("yuzsuz", open(os.path.join(ek, ad + ".glb"), "rb").read()))
    b = open(os.path.join(KADRO, ad + ".glb"), "rb").read()      # YUZ_KADRO: modeller başka ağaçta olabilir
    adaylar.append(("disk", b))
    try:
        kayitlar = subprocess.run(["git", "log", "--format=%H", "--", yol], cwd=KOK, capture_output=True, check=True,
                                  text=True).stdout.split()
    except subprocess.CalledProcessError:
        kayitlar = []
    for h in kayitlar:
        try:
            adaylar.append((h[:9], subprocess.run(["git", "show", "%s:%s" % (h, yol)], cwd=KOK, capture_output=True,
                                                  check=True).stdout))
        except subprocess.CalledProcessError:
            continue
    # G33: sığ klonda geçmiş yok; yüzsüz kaynak (olcu.json "kaynak" kaydındaki sürüm) elle indirilmiş olabilir:
    # YUZ_KAYNAK_DIZIN=<dizin>/<ad>.glb
    ek = os.environ.get("YUZ_KAYNAK_DIZIN", "")
    if ek and os.path.exists(os.path.join(ek, ad + ".glb")):
        adaylar.append((olcu_oku().get(ad, {}).get("kaynak", "indirilen"), open(os.path.join(ek, ad + ".glb"), "rb").read()))
    for kay, b in adaylar:
        j, bb = coz(b)
        if not yuzlu(j):
            KAYNAK[ad] = kay
            return j, bb
    raise RuntimeError("kaynak zaten yüzlü (yüzsüz sürüm geçmişte yok): " + ad)


KAYNAK = {}


_KAYNAK_B = {}


def model(ad):
    import copy
    if ad not in _KAYNAK_B:
        _KAYNAK_B[ad] = git_oku(ad)
    j, b = _KAYNAK_B[ad]
    j = copy.deepcopy(j); b = bytearray(b)
    if any(j["nodes"][x].get("name") in YUZ_KEMIK for x in j["skins"][0]["joints"]):
        raise RuntimeError("kaynak zaten yüzlü: " + ad)
    pr = j["meshes"][0]["primitives"][0]
    m = dict(j=j, b=b, ad=ad, pr=pr, yol=os.path.join(KADRO, ad + ".glb"))
    for k, a in (("P", "POSITION"), ("N", "NORMAL"), ("UV", "TEXCOORD_0"), ("J", "JOINTS_0"), ("W", "WEIGHTS_0")):
        m[k] = acc(j, b, pr["attributes"][a]).astype(np.float64)
    m["J"] = m["J"].astype(np.int64)
    m["I"] = acc(j, b, pr["indices"]).reshape(-1, 3).astype(np.int64)
    m["P0"] = m["P"].copy()
    sk = j["skins"][0]
    m["adlar"] = [j["nodes"][x]["name"] for x in sk["joints"]]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    m["ibm"] = ibm
    m["bag"] = np.array([np.linalg.inv(x) for x in ibm])
    return m


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def olcu_oku():
    if os.path.exists(OLCU):
        return json.load(open(OLCU))
    return {}


# ----------------------------------------------------------------------------------------------------------------------
# Nirengi

def nirengi3(m, elle):
    s, c, r = BUL.nirengi(m)
    for k in ("burun2", "goz2", "kas2", "agiz2"):
        if k in elle:
            s[k] = elle[k]
    s["elle"] = bool(elle)
    g = lambda p: BUL.geri(m, c, p[0], p[1])
    N = g(s["burun2"])
    goz = [g(p) for p in s["goz2"]]
    kas = [g(p) for p in s["kas2"]]
    ag = [g(p) for p in s["agiz2"]]
    s3 = dict(N=N, goz=goz, kas=kas, agiz=ag)
    return s, s3, c


def denetle(s, s3, m):
    """Yüz geometrisi tutarlı mı: bütün nirengiler yüzeyde, sıralama ve simetri. Dönüş: (tamam, neden)"""
    if s3["N"] is None or any(p is None for p in s3["goz"] + s3["kas"] + s3["agiz"]):
        return False, "nirengi yüzeyde değil"
    N = s3["N"]; G = s3["goz"]; K = s3["kas"]; A = s3["agiz"]
    ipd = abs(G[0][2] - G[1][2])
    if not (0.012 < ipd < 0.08):
        return False, "göz arası %.3f" % ipd
    if not (K[0][1] > G[0][1] and K[1][1] > G[1][1] and G[0][1] > N[1] - 0.2 * ipd and A[1][1] < N[1]):
        return False, "sıra (kaş>göz>burun>ağız) bozuk"
    if abs(G[0][1] - G[1][1]) > 0.2 * ipd:
        return False, "göz yükseklik farkı"
    # gözler ve ağız önden görünür derinlikte (burnun çok gerisinde değil: miğfer/kask camı)
    for p in G + A:
        if N[0] - p[0] > 1.2 * ipd:
            return False, "nirengi burnun çok gerisinde"
    # ten: ağız çevresi ve göz çevresi doku rengi (robot, kask camı)
    wh = agirlik(m, "Head")
    near = np.linalg.norm(m["P"] - A[1], axis=1) < 0.3 * ipd
    if (wh[near] < 0.5).mean() > 0.5:
        return False, "ağız Head ağırlıklı değil"
    return True, ""


# ----------------------------------------------------------------------------------------------------------------------
# Yapım

def yol_bul(m, kimlik, bas, son, hedef_y, aday, koyuluk=None, olcek=0.003):
    """Kaynaşık köşe grafında bas → son en kısa yol; kenar bedeli uzunluk + hedef çizgiden sapma."""
    import heapq
    P = m["P"]
    kom = {}
    for t in m["I"]:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            ka, kb = kimlik[a], kimlik[b]
            if ka == kb or ka not in aday or kb not in aday:
                continue
            kom.setdefault(ka, set()).add(kb)
            kom.setdefault(kb, set()).add(ka)
    temsil = {}
    for i, k in enumerate(kimlik):
        if k in aday and k not in temsil:
            temsil[k] = i
    def sap(k):
        p = P[temsil[k]]
        return abs(p[1] - hedef_y(p[2]))
    dist = {bas: 0.0}; geri = {}
    q = [(0.0, bas)]
    while q:
        d, k = heapq.heappop(q)
        if k == son:
            break
        if d > dist.get(k, 1e9):
            continue
        for n in kom.get(k, ()):
            L = np.linalg.norm(P[temsil[n]] - P[temsil[k]])
            kv = koyuluk(temsil[n], temsil[k]) if koyuluk else 0.5
            e = L * (0.35 + kv) * (1.0 + (sap(n) / olcek) ** 2)
            if d + e < dist.get(n, 1e9):
                dist[n] = d + e; geri[n] = k
                heapq.heappush(q, (d + e, n))
    if son not in dist:
        return None, temsil
    yol = [son]
    while yol[-1] != bas:
        yol.append(geri[yol[-1]])
    return yol[::-1], temsil


def koyu_uv(tex):
    t = np.asarray(tex).astype(float)
    from scipy.ndimage import uniform_filter
    f = np.stack([uniform_filter(t[..., c], 9) for c in range(3)], -1)
    V = f.max(-1)
    # ağız içi: koyu kırmızımsı (V 0,12–0,35 × 255, R belirgin baskın) en düzgün bölge; yoksa en koyu
    kir = (f[..., 0] > f[..., 1] * 1.35) & (f[..., 0] > f[..., 2] * 1.25) & (V > 30) & (V < 90)
    if kir.any():
        skor = np.where(kir, V, 1e9)
        y, x = np.unravel_index(np.argmin(skor), skor.shape)
    else:
        y, x = np.unravel_index(np.argmin(V), V.shape)
    return np.array([(x + 0.5) / t.shape[1], (y + 0.5) / t.shape[0]]), float(V[y, x])


def uv_nokta(m, c, px, py):
    px = int(round(px)); py = int(round(py))
    if not (0 <= px < c["boy"] and 0 <= py < c["boy"]):
        return None
    t = c["tid"][py, px]
    if t < 0:
        return None
    bb = c["bar"][py, px]
    I = m["I"][t]
    return bb[0] * m["UV"][I[0]] + bb[1] * m["UV"][I[1]] + bb[2] * m["UV"][I[2]]


def normal_nokta(m, c, px, py):
    """G31c: piksel → deri yüzeyinin (köşe normallerinden) birim normali ya da None"""
    px = int(round(px)); py = int(round(py))
    if not (0 <= px < c["boy"] and 0 <= py < c["boy"]):
        return None
    t = c["tid"][py, px]
    if t < 0:
        return None
    bb = c["bar"][py, px]
    I = m["I"][t]
    n = bb[0] * m["N"][I[0]] + bb[1] * m["N"][I[1]] + bb[2] * m["N"][I[2]]
    return n / max(np.linalg.norm(n), 1e-9)


def ten_uv(m0, c, F, hedef, y0, y1, z0, z1, adim=2):
    """G31c (DÜZELTME 8): kapak tonu için doku noktası. Yüzün ten bölgesinde (önden çizimin y0..y1 × z0..z1 alanı) 9×9
    filtreli, düzgün (sd ≤ max(12, bölgenin %20'lik sd'si): dokusu gürültülü modelde de nokta bulunur), her kanalda HEDEFTEN
    AÇIK (köşe rengi yalnız koyultur) ve hedefe en yakın nokta (puan = ΔE + sd). Dönüş: (uv, doku rengi, açık mı)."""
    f, sd = F
    h, w = f.shape[:2]
    hl = lab(np.asarray(hedef, float))
    hlin = lin(hedef)
    p0 = BUL.ekran(c, -z1, y1); p1 = BUL.ekran(c, -z0, y0)
    ad = []
    for py in np.arange(min(p0[1], p1[1]), max(p0[1], p1[1]), adim):
        for px in np.arange(min(p0[0], p1[0]), max(p0[0], p1[0]), adim):
            u = uv_nokta(m0, c, px, py)
            if u is None:
                continue
            x = int(np.clip((u[0] % 1.0) * w, 0, w - 1)); y = int(np.clip((u[1] % 1.0) * h, 0, h - 1))
            ad.append((float(sd[y, x]), u.copy(), f[y, x].copy()))
    if not ad:
        return None, None, False
    esik = max(12.0, float(np.percentile([a[0] for a in ad], 20)))
    en = None
    for sdv, u, col in ad:
        if sdv > esik:
            continue
        acik = bool((lin(col) >= hlin * 0.995).all())
        k = (0 if acik else 1, float(np.linalg.norm(lab(col) - hl)) + sdv)
        if en is None or k < en[0]:
            en = (k, u, col)
    return en[1], en[2], en[0][0] == 0


# ----------------------------------------------------------------------------------------------------------------------
# G31b: renk (COLOR_0), ağız içi cebi, diş bandı, kavisli göz kapağı

# Köşe rengi etiketleri (COLOR_0 alfası; malzeme saydam değil, alfa görünmez): denetim (yuz_denetim.gd) sınıfı buradan okur
ETIKET = dict(normal=255, perde_kenar=254, perde_derin=253, dis=252, kapak=251, kirpik=250)
# Hedef renkler (sRGB): ağız içi kenar (dudağa geçiş) / derin, diş üst / alt, kirpik
IC_KENAR = (74, 26, 20)
IC_DERIN = (44, 13, 10)
IC_HEDEF = (58, 20, 16)            # #3a1410
DIS_UST = (216, 207, 192)          # #d8cfc0 (doku noktası seçimi için başvuru)
DIS_RENK = (207, 196, 176)         # G31c: diş en açık #cfc4b0 (kirli beyaz)
DUDAK_SINIR = 0.6                  # G31c: tam açık dudak açıklığı / dudak genişliği sınırı (G31b 0,45)
MASKE_YAN = 0.95   # G31c: kontur maskesinin yan sınırı (göz ortasından, ipd; bıyık uçları, yanak)
MASKE_ALT = 0.5    # G31c: alt sınır (alt dudağın altı, ipd)
ORTA_KONTUR = float(os.environ.get("YUZ_ORTA", "0"))   # G31c: yüz orta çizgisinde konturun kaldığı yarı genişlik (ipd)
DIS_YAR = 0.55                     # G31c: diş bandı yarı genişliği (dudak yarı genişliği; açıklığın ≤ %60'ı)
KIRPIK = (42, 28, 24)
KIRPIK_KAL = 0.008  # G31c: kirpik sırası kalınlığı (ipd; G31b 0,025 — sahip karesinde ≈ 5 px'lik koyu çizgiydi)
D0 = 0.015      # perde kenar sırası içe (ipd)
D1 = 0.10       # perde derin sırası içe (ipd)
DIS_D = 0.035   # diş bandı içe (ipd)
EN_AZ_PARCA = 6
# perde biçimi (ipd): kenar sırasının dudağa girişi, derin sıranın yukarı/aşağı kayması, köşe düzleminin gerisi, daralma
PERDE = dict(yuk0=0.02, yuk1=0.02, derin=0.12, dar=0.7)
# YUZTASMA ayarı (model başına, taşma 0 olana dek sırayla denenir): perde biçimi ve kapak (yarı genişlik ipd, bombe çarpanı)
PERDE_DENE = [dict(yuk0=0.02, yuk1=0.06, derin=0.15, dar=0.65), dict(yuk0=0.04, yuk1=0.12, derin=0.25, dar=0.55),
              dict(yuk0=0.05, yuk1=0.16, derin=0.32, dar=0.5), dict(yuk0=0.06, yuk1=0.2, derin=0.4, dar=0.45)]
KAPAK = dict(gw=0.27, bombe=1.0)
SAKAK = float(os.environ.get("YUZ_SAKAK", "0.92"))   # G31c: 0,82 → 0,92 (3/4 bakışta şakak ucu kısa kalmasın; silüete değen köşe ayrıca kısalır)    # kapak şakak yanı genişlik çarpanı
DUZ_IT = int(os.environ.get("YUZ_DUZ_IT", "12"))     # perde düzeltme döngüsü en çok yineleme
KAPAK_DENE = [dict(gw=0.27, bombe=1.0), dict(gw=0.25, bombe=0.9), dict(gw=0.23, bombe=0.8), dict(gw=0.21, bombe=0.75)]


def lin(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(l):
    l = np.clip(np.asarray(l, float), 0, 1)
    return 255.0 * np.where(l <= 0.0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - 0.055)


def lab(c):
    """sRGB (0–255) → CIE Lab (D65)"""
    l = lin(c)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    x = (l @ M.T) / np.array([0.95047, 1.0, 1.08883])
    f = np.where(x > 0.008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def renk_carpan(hedef, doku_rengi):
    """Köşe rengi (doğrusal) = hedef / doku (doğrusal uzayda çarpım: oyunda albedo = doku × köşe rengi)"""
    return np.clip(lin(hedef) / np.maximum(lin(doku_rengi), 1e-4), 0, 1)


_SUZ = {}       # son dokunun süzgeci (aynı doku kesim denemelerinde 15 kez süzülüyordu)


def doku_filtre(tex):
    if _SUZ.get("tex") is not tex:
        _SUZ.clear()
        _SUZ.update(tex=tex, f=_doku_filtre(tex))
    return _SUZ["f"]


def _doku_filtre(tex):
    from scipy.ndimage import uniform_filter
    t = np.asarray(tex).astype(float)
    f = np.stack([uniform_filter(t[..., c], 9) for c in range(3)], -1)
    f2 = np.stack([uniform_filter(t[..., c] ** 2, 9) for c in range(3)], -1)
    sd = np.sqrt(np.maximum(f2 - f * f, 0)).max(-1)
    return f, sd


def doku_nokta(tex, F=None):
    import copy
    if F is not None and F is not _SUZ.get("f"):
        return _doku_nokta(tex, F)
    F = doku_filtre(tex)
    if "nokta" not in _SUZ:
        _SUZ["nokta"] = _doku_nokta(tex, F)
    return copy.deepcopy(_SUZ["nokta"])


def _doku_nokta(tex, F=None):
    """Ağız içi ve diş için doku noktaları (9×9 düzgün bölge). Dönüş: dict(ic_uv, ic_renk, ic_V, ic_yedek, dis_uv, dis_renk)."""
    t = np.asarray(tex)
    f, sd = F if F is not None else doku_filtre(tex)
    h, w = f.shape[:2]
    V = f.max(-1)
    mn = f.min(-1)
    sat = np.where(V > 1, (V - mn) / np.maximum(V, 1), 0)
    kenar = np.zeros((h, w), bool); kenar[5:-5, 5:-5] = True
    uv = lambda y, x: np.array([(x + 0.5) / w, (y + 0.5) / h])
    out = {}
    # ağız içi: koyu kırmızı (V 45–70, R baskın), düzgün; hedefe en yakın
    kir = kenar & (f[..., 0] > f[..., 1] * 1.35) & (f[..., 0] > f[..., 2] * 1.25) & (V >= 45) & (V <= 70) & (sd < 8)
    d = np.linalg.norm(f - np.array(IC_HEDEF, float), axis=-1)
    if kir.any():
        y, x = np.unravel_index(np.argmin(np.where(kir, d, 1e9)), d.shape)
        out["ic_yedek"] = False
    else:
        # yedek: düzgün ve her kanalda kenar renginden açık (köşe rengiyle tam hedef), hedefe en yakın
        ok = kenar & (sd < 8) & (f[..., 0] >= IC_KENAR[0]) & (f[..., 1] >= IC_KENAR[1]) & (f[..., 2] >= IC_KENAR[2])
        if not ok.any():
            ok = kenar & (sd < 14)
        y, x = np.unravel_index(np.argmin(np.where(ok, d, 1e9)), d.shape)
        out["ic_yedek"] = True
    out["ic_uv"] = uv(y, x); out["ic_renk"] = f[y, x].copy(); out["ic_V"] = float(V[y, x])
    # diş: açık nötr (V ≥ 200, düşük doygunluk), düzgün
    ac = kenar & (V >= 200) & (sat < 0.18) & (sd < 6)
    if ac.any():
        dd = np.linalg.norm(f - np.array(DIS_UST, float), axis=-1)
        y, x = np.unravel_index(np.argmin(np.where(ac, dd, 1e9)), dd.shape)
        out["dis_uv"] = uv(y, x); out["dis_renk"] = f[y, x].copy()
    else:
        out["dis_uv"] = None; out["dis_renk"] = None
    return out


def kose_ekle(m, x, y):
    """x–y kenarının ortasına yeni köşe (konum, normal, UV ortası; ağırlıklar birleşik, en büyük 4)"""
    P = m["P"]
    p = 0.5 * (P[x] + P[y])
    n = m["N"][x] + m["N"][y]; n = n / max(np.linalg.norm(n), 1e-9)
    uv = 0.5 * (m["UV"][x] + m["UV"][y])
    d = {}
    for i in (x, y):
        for jj, ww in zip(m["J"][i], m["W"][i]):
            if ww > 0:
                d[int(jj)] = d.get(int(jj), 0.0) + 0.5 * float(ww)
    sr = sorted(d.items(), key=lambda t: -t[1])[:4]
    tw = sum(w for _, w in sr)
    J = [a for a, _ in sr] + [0] * (4 - len(sr)); W = [w / tw for _, w in sr] + [0.0] * (4 - len(sr))
    m["P"] = np.vstack([P, p]); m["N"] = np.vstack([m["N"], n]); m["UV"] = np.vstack([m["UV"], uv])
    m["J"] = np.vstack([m["J"], np.array(J, np.int64)]); m["W"] = np.vstack([m["W"], np.array(W, float)])
    return len(m["P"]) - 1


def kenar_bol(m, kimlik, ka, kb):
    """kimlikleri ka–kb olan kenarı (dikişteki bütün indeks çiftleri) ortadan böler; iki yanındaki üçgenler ikiye.
    Dönüş: yeni kimlik dizisi (yeni köşelerin kimliği ortak)"""
    I = m["I"].copy()
    TK = kimlik[I]
    tris = np.nonzero((TK == ka).any(1) & (TK == kb).any(1))[0]
    yeni_k = int(kimlik.max()) + 1
    orta = {}; ek = []
    for t in tris:
        v = I[t]
        for i in range(3):
            x, y, z = v[i], v[(i + 1) % 3], v[(i + 2) % 3]
            if {kimlik[x], kimlik[y]} == {ka, kb}:
                break
        else:
            continue
        key = (min(x, y), max(x, y))
        if key not in orta:
            orta[key] = kose_ekle(m, x, y)
        mm = orta[key]
        I[t] = [x, mm, z]
        ek.append([mm, y, z])
    if not orta:
        return kimlik
    m["I"] = np.concatenate([I, np.array(ek, np.int64)])
    return np.concatenate([kimlik, np.full(len(orta), yeni_k, np.int64)])


def bolge_incelt(m, kimlik, y_kes, zR, zL, zm, t_u, t_d, ipd, aday_f, en_cok=40, genis=1.0):
    """G33c A2: şablon bölgesine (kesik ± 1,3 dudak kalınlığı) giren BÜYÜK üçgenlerin (köşesi bandın 1,8 katından ötede:
    burun altı, bıyık, çene) en uzun kenarı ikiye bölünür (yüzey aynı kalır). Yoksa bölge burun deliğine/bıyığa dek
    uzanıyor, dolgu burnu düzleştiriyordu (hikmet: köşeli burun, kara çentik)."""
    yon = 1.0 if zR > zL else -1.0
    zmin, zmax = min(zR, zL), max(zR, zL)
    say = 0
    for _ in range(12):
        P = m["P"]; I = m["I"]
        aday = aday_f(m)
        zs = np.linspace(zm + 1.05 * (zR - zm), zm + 1.05 * (zL - zm), 50)
        Ys = []; Zs = []
        for f in (0.0, 0.35, 0.7, 1.05, 1.3 * genis, 1.6 * genis):
            for z in zs:
                zc_ = float(np.clip(z, zmin, zmax))
                Ys += [float(y_kes(zc_)) + f * t_u(zc_), float(y_kes(zc_)) - f * t_d(zc_)]; Zs += [z, z]
        import agiz3 as A3
        _, T, _ = A3.isin(P, I, aday, Ys, Zs)
        H = set(T[T >= 0].tolist())
        # 1 halka komşu (kenar paylaşan): onların uzun kenarı da bölge sınırı/zincir olur
        TKi = kimlik[I]
        ken_h = set()
        for t in H:
            a_, b_, c_ = TKi[t]
            for e in ((a_, b_), (b_, c_), (c_, a_)):
                ken_h.add((min(e), max(e)))
        komsu_ = set()
        for t in aday:
            if t in H:
                continue
            a_, b_, c_ = TKi[t]
            if any((min(e), max(e)) in ken_h for e in ((a_, b_), (b_, c_), (c_, a_))):
                komsu_.add(int(t))
        bol = set()
        for t in list(H) + list(komsu_):
            v = I[t]
            kotu = False
            for x in (v if t in H else ()):
                zc_ = float(np.clip(P[x][2], zmin, zmax))
                dy = P[x][1] - float(y_kes(zc_))
                lim = 1.8 * (t_u(zc_) if dy > 0 else t_d(zc_))
                if abs(dy) > lim or abs(P[x][2] - zm) > 1.45 * abs(zR - zm):
                    kotu = True
            L = [(np.linalg.norm(P[v[i]] - P[v[(i + 1) % 3]]), i) for i in range(3)]
            if max(L)[0] > UZUN_KENAR * ipd:
                kotu = True       # uzun üçgen: dolgu kirişi kavisli yüzeyin önüne çıkıp kanat yapıyordu (fatih)
            if not kotu:
                continue
            i = max(L)[1]
            a_, b_ = int(kimlik[v[i]]), int(kimlik[v[(i + 1) % 3]])
            if np.linalg.norm(P[v[i]] - P[v[(i + 1) % 3]]) < 0.06 * ipd:
                continue
            bol.add((min(a_, b_), max(a_, b_)))
        if not bol:
            break
        for ka, kb in bol:
            kimlik = kenar_bol(m, kimlik, ka, kb)
            say += 1
            if say >= en_cok:
                return kimlik, say
    return kimlik, say


def bol_yol(m, kimlik, yol, temsil, en_az=EN_AZ_PARCA, zorla=None):
    """DÜZELTME 6: dudak yolu en az `en_az` parça olana dek en uzun yol kenarı ortadan bölünür (kenarın iki yanındaki
    üçgenler ikiye). Üçgen sırası korunur (bölünen üçgenin ilk yarısı yerinde, ikincisi sona)."""
    yol = list(yol)
    zq = list(zorla or [])
    for _ in range(24 + len(zq)):
        if len(yol) - 1 >= en_az and not zq:
            break
        P = m["P"]
        L = [np.linalg.norm(P[temsil[a]] - P[temsil[b]]) for a, b in zip(yol[:-1], yol[1:])]
        if len(yol) - 1 >= en_az:
            e = zq.pop(0)
            e = e if e >= 0 else len(yol) - 1 + e     # G33c: köşe parçaları (0, -1) ek bölünür
        else:
            e = int(np.argmax(L))
        ka, kb = yol[e], yol[e + 1]
        I = m["I"]
        TK = kimlik[I]
        tris = np.nonzero((TK == ka).any(1) & (TK == kb).any(1))[0]
        yeni_k = int(kimlik.max()) + 1
        orta = {}; ek = []
        I = I.copy()
        for t in tris:
            v = I[t]
            for i in range(3):
                x, y, z = v[i], v[(i + 1) % 3], v[(i + 2) % 3]
                if {kimlik[x], kimlik[y]} == {ka, kb}:
                    break
            else:
                continue
            key = (min(x, y), max(x, y))
            if key not in orta:
                orta[key] = kose_ekle(m, x, y)
            mm = orta[key]
            I[t] = [x, mm, z]
            ek.append([mm, y, z])
        if not orta:
            break
        m["I"] = np.concatenate([I, np.array(ek, np.int64)]) if ek else I
        kimlik = np.concatenate([kimlik, np.full(len(orta), yeni_k, np.int64)])
        temsil[yeni_k] = min(orta.values())
        yol.insert(e + 1, yeni_k)
    return yol, temsil, kimlik


def kas_pay(PP, Kp, Gp, ipd, gecerli):
    """G31c (madde 6): kaş kemiği payı. Elipsoit (yan 0,55, dikey 0,34, derinlik 0,55 ipd) — seyrek ağda kaş noktasına en
    yakın köşe bile uzak kalıyordu (imparator: en yakın r = 0,6 → pay en çok 0,14, kaş oynamıyordu): uzaklık en yakın
    geçerli köşeye göre kaydırılır (en yakın köşe r ≈ 0,2). Alt sınır göz ile kaş arasının %60'ı (kaş nirengisi göze yakın
    modelde kaş da tam pay alır); geçiş yumuşak (çentik olmasın)."""
    d = PP - Kp
    r = np.sqrt((d[:, 2] / (0.55 * ipd)) ** 2 + (d[:, 1] / (0.34 * ipd)) ** 2 + (d[:, 0] / (0.55 * ipd)) ** 2)
    g = np.asarray(gecerli, bool)
    rmin = float(r[g].min()) if g.any() else 0.0
    r = np.maximum(r - max(rmin - 0.2, 0.0), 0.0)
    ust = smooth(Gp[1] + 0.02 * ipd, Gp[1] + max(0.6 * (Kp[1] - Gp[1]), 0.08 * ipd), PP[:, 1])
    return (1 - smooth(0.0, 1.0, r)) * ust * g


def mercek(az, agiz_yar):
    """Alt dudağın çene payı: ortada tam, köşeye doğru elips biçiminde söner (yamuk değil)"""
    u = np.clip(np.asarray(az, float) / (agiz_yar * 1.02), 0, 1)
    return (1 - u * u) ** 0.6


def kur(m, s, s3, c, tex):
    m0 = dict(P=m["P"].copy(), I=m["I"].copy(), UV=m["UV"].copy(), N=m["N"].copy())     # önden çizimin (c) üçgen kimlikleri bu ağa göre
    n_tri0 = len(m["I"])
    P = m["P"]; nV = len(P)
    adl = m["adlar"]
    hi = adl.index("Head")
    wh = agirlik(m, "Head")
    Hb = m["bag"][hi]
    N = s3["N"]; G = s3["goz"]; K = s3["kas"]; A = s3["agiz"]
    ipd = abs(G[0][2] - G[1][2])
    zc = 0.5 * (G[0][2] + G[1][2])
    if G[0][2] < G[1][2]:
        G = G[::-1]; K = K[::-1]
    if A[0][2] < A[2][2]:
        A = [A[2], A[1], A[0]]
    mc = A[1]
    agiz_yar = 0.5 * abs(A[0][2] - A[2][2])
    burun_agiz = max(N[1] - mc[1], 0.15 * ipd)
    kimlik = kaynat(P, 1e-6)
    jaw_p = np.array([Hb[0, 3] + 0.15 * (N[0] - Hb[0, 3]), mc[1] + 0.6 * burun_agiz, zc])
    yuz = (wh >= 0.5)
    def hedef_y(z):
        t = (z - zc) / max(agiz_yar, 1e-6)
        yk = 0.5 * (A[0][1] + A[2][1])
        return mc[1] + (yk - mc[1]) * t * t
    texa = np.asarray(tex).astype(float) / 255.0
    th, tw = texa.shape[:2]
    def koyuluk(i, j):
        uv = 0.5 * (m["UV"][i] + m["UV"][j])
        x = int(np.clip((uv[0] % 1.0) * tw, 0, tw - 1)); y = int(np.clip((uv[1] % 1.0) * th, 0, th - 1))
        return float(texa[y, x].max())
    bolge = yuz & (np.abs(P[:, 2] - zc) < agiz_yar * 1.35 + 0.12 * ipd) & (np.abs(P[:, 1] - mc[1]) < burun_agiz * 0.9) & \
        (P[:, 0] > mc[0] - 0.6 * ipd)
    aday = set(kimlik[bolge].tolist())
    def en_yakin(p):
        ids = np.nonzero(bolge)[0]
        k = ids[np.argmin(np.linalg.norm(P[ids] - p, axis=1))]
        return kimlik[k]
    yol, temsil = yol_bul(m, kimlik, en_yakin(A[0]), en_yakin(A[2]), hedef_y, aday, koyuluk, 0.08 * ipd)
    if yol is None or len(yol) < 3:
        return None, "dudak yolu yok"
    if len(yol) - 1 > int(os.environ.get("YUZ_YOL_EN", AGIZ_SEG_EN * 2)):      # sık örgülü yüzde sınır elle açılır
        return None, "dudak yolu çok uzun (%d)" % len(yol)
    yol_ilk = len(yol)
    dc = None
    if AGIZ3 != "g31":
        import agiz3 as A3
        zm = 0.5 * (A[0][2] + A[2][2])
        wh0 = agirlik(m, "Head")
        tm = m0["P"][m0["I"]].mean(1)
        aday_tri = np.nonzero((np.abs(tm[:, 2] - zm) < 1.7 * agiz_yar + 0.1 * ipd) & (np.abs(tm[:, 1] - mc[1]) < 0.8 * ipd)
                              & (wh0[m0["I"]].min(1) >= 0.3))[0]
        dc = A3.dudak_cizgi(m0, aday_tri, doku_filtre(tex), A, zm, agiz_yar, ipd, hedef_y)
        def oturt(yol_):
            """G33c: kesik yolunun iç köşeleri boyalı dudak çizgisine (dikey) oturur; komşu köşeyi geçmez (katlanma yok),
            sonra önden ışınla yüzeye (x)"""
            Pm = m["P"]
            komsu = {}
            TKk = kimlik[m["I"]]
            ys = set(yol_)
            for t_ in TKk:
                for a_, b_ in ((t_[0], t_[1]), (t_[1], t_[2]), (t_[2], t_[0])):
                    if a_ in ys and b_ not in ys:
                        komsu.setdefault(a_, set()).add(b_)
                    if b_ in ys and a_ not in ys:
                        komsu.setdefault(b_, set()).add(a_)
            for k_ in yol_[1:-1]:
                ids = np.nonzero(kimlik == k_)[0]
                p0 = Pm[ids[0]]
                hy = float(dc["y_kes"](p0[2]))
                d_ = hy - p0[1]
                if abs(d_) < 1e-9:
                    continue
                sn = np.sign(d_)
                lim = abs(d_)
                for o in komsu.get(k_, ()):
                    q = Pm[temsil[o]] if o in temsil else Pm[np.nonzero(kimlik == o)[0][0]]
                    if (q[1] - p0[1]) * sn > 0 and abs(q[2] - p0[2]) < 0.6 * abs(q[1] - p0[1]) + 0.03 * ipd:
                        lim = min(lim, 0.5 * abs(q[1] - p0[1]))
                yn = p0[1] + sn * lim
                X, T_, _ = A3.isin(m0["P"], m0["I"], aday_tri, [yn], [p0[2]])
                for i_ in ids:
                    Pm[i_, 1] = yn
                    if T_[0] >= 0:
                        Pm[i_, 0] = X[0]
    yeniden = None
    yerlesti = False
    if dc is not None and AGIZ3 == "yerel":
        # YEREL (ii): boyalı çizgi ağa kenar olarak yerleştirilir (üçgenler çizgi boyunca bölünür)
        ky, neden_ = A3.kesik_yerlestir(m, kimlik, aday_tri, dc["y_kes"], A[0][2], A[2][2], ipd)
        if ky is None:
            print("YUZTOOL YEDEK %s %s → oturtma" % (m["ad"], neden_))
        else:
            kimlik = ky["kimlik"]; yol = ky["yol"]; temsil = ky["temsil"]
            # yoğunlaştırma (köşelerde sık): en az 9 parça, kısa yolda köşe parçaları bir kez daha
            yol, temsil, kimlik = bol_yol(m, kimlik, yol, temsil, en_az=YEREL_PARCA)
            oturt(yol)
            yerlesti = True
    if dc is not None and AGIZ3 == "sablon":
        sab = None
        if AGIZ3 == "sablon":
            # boyalı kırmızı kalınlığı (yoksa ortalama dudak: üst 0,10, alt 0,13 ipd), köşeye doğru incelir
            us_ = dc["u"]
            tu = np.where(np.isfinite(dc["y_ust"]), dc["y_ust"] - dc["y_k"], np.nan)
            td = np.where(np.isfinite(dc["y_alt"]), dc["y_k"] - dc["y_alt"], np.nan)
            tu0 = float(np.nanmedian(tu[np.abs(us_) < 0.5])) if dc["kirmizi"] and np.isfinite(tu).any() else 0.11 * ipd
            td0 = float(np.nanmedian(td[np.abs(us_) < 0.5])) if dc["kirmizi"] and np.isfinite(td).any() else 0.14 * ipd
            tu0 = float(np.clip(tu0, 0.05 * ipd, 0.2 * ipd)); td0 = float(np.clip(td0, 0.06 * ipd, 0.24 * ipd))
            # A2: üst dudak bandı burun altına uzanmasın (bölge burun deliğinin altına girince önden izdüşümde zincir
            # kendini kesiyor, dolgu tutmuyordu: hikmet)
            tu0 = min(tu0, float(os.environ.get("YUZ_UST_ORAN", "0.28")) * burun_agiz)
            if os.environ.get("YUZ_DBG"):
                print("SABLONDBG tu=%.3f td=%.3f burun_agiz=%.3f ipd" % (tu0 / ipd, td0 / ipd, burun_agiz / ipd))
            zm_ = 0.5 * (A[0][2] + A[2][2])
            ince = lambda z: 0.15 + 0.85 * float(np.sqrt(max(0.0, 1 - min(abs(z - zm_) / agiz_yar, 1.0) ** 2)))
            sab = dict(t_u=lambda z: tu0 * ince(z), t_d=lambda z: td0 * ince(z), satir=SABLON_SATIR)
        # A2: bölgeye giren büyük üçgenler önce bölünür (burun/bıyık dolguya girmesin)
        def aday_f(m_):
            whm = agirlik(m_, "Head")
            tm2 = m_["P"][m_["I"]].mean(1)
            return np.nonzero((np.abs(tm2[:, 2] - zm) < 1.7 * agiz_yar + 0.1 * ipd) & (np.abs(tm2[:, 1] - mc[1]) < 0.8 * ipd)
                              & (whm[m_["I"]].min(1) >= 0.3))[0]
        import copy as _cp
        m_yedek = {k_: _cp.deepcopy(m[k_]) for k_ in ("P", "N", "UV", "J", "W", "I")}
        kimlik0 = kimlik.copy()
        for buyut in range(int(os.environ.get("YUZ_BUYUT", "1"))):
            for k_ in m_yedek:
                m[k_] = _cp.deepcopy(m_yedek[k_])
            # büyüyen bölgenin halkası da önce inceltilir (genis: incelten ışın bandı)
            kimlik, n_bol = bolge_incelt(m, kimlik0.copy(), dc["y_kes"], A[0][2], A[2][2], zm, sab["t_u"], sab["t_d"], ipd,
                                         aday_f, en_cok=int(os.environ.get("YUZ_INCELT", "60")), genis=1.0 + 0.6 * buyut)
            if os.environ.get("YUZ_DBG"):
                print("INCELTDBG buyut=%d bolunen=%d" % (buyut, n_bol))
            aday_m = aday_f(m)       # SON ağın üçgenleri (m0'a göre olan aday_tri ornek/dudak_cizgi içindir)
            sab["buyut"] = buyut
            yeniden, neden_ = A3.yeniden_or(m, kimlik, aday_m, dc["y_kes"], A[0][2], A[2][2], zm, agiz_yar, ipd,
                                            K=int(os.environ.get("YUZ_K", "17")), sablon=sab)
            if yeniden is not None:
                break
        if yeniden is None:
            # yeniden örme tutmadı (bölge tek halka değil ya da dolgu kapanmadı): yedek = kesik yolu boyalı çizgiye
            # oturtulur ve yoğunlaşır (aynı ağız içi)
            print("YUZTOOL YEDEK %s %s → oturtma" % (m["ad"], neden_))
            yeniden_yedek = neden_
            # inceltilmemiş ağa dönülür (yerel yedek özgün üçgen indeksleriyle çalışır)
            for k_ in m_yedek:
                m[k_] = _cp.deepcopy(m_yedek[k_])
            kimlik = kimlik0
        else:
            kimlik = yeniden["kimlik"]
            yol = [int(kimlik[c]) for c in yeniden["ust"]]
            temsil = {int(kimlik[c]): c for c in yeniden["ust"]}
            # G33c A2: dudak dolgunluğu, normal ve dudak boyası (yanak teni başvuru: ağız köşelerinin yanı)
            Ff_ = doku_filtre(tex)[0]
            yan_ = []
            for zz_ in (zm + 1.45 * agiz_yar, zm - 1.45 * agiz_yar):
                for dy_ in (0.05, 0.12, 0.20):
                    X_, T_, B_ = A3.isin(m0["P"], m0["I"], aday_tri, [float(dc["y_kes"](float(np.clip(zz_, min(A[0][2], A[2][2]), max(A[0][2], A[2][2]))))) + dy_ * ipd], [zz_])
                    if T_[0] >= 0:
                        yan_.append(A3.doku_bilin(Ff_, (B_[0] @ m0["UV"][m0["I"][T_[0]]])[None])[0])
            ten_ref = np.median(np.array(yan_), 0) if yan_ else np.asarray(dc["dudak_renk"], float)
            m["Crgb"], n_b = A3.dudak_bicim(m, yeniden, SABLON_SATIR, ipd, zm, agiz_yar, lab(ten_ref)[None][0],
                                            A3.DUDAK_TON, lab, Ff_, bool(dc["kirmizi"]))
    if dc is not None and AGIZ3 == "sablon" and yeniden is None:
        # G33c A2 MELEZ: şablon tutmazsa YEREL (boyalı çizgi ağa kenar), o da tutmazsa oturtma
        ky, neden_ = A3.kesik_yerlestir(m, kimlik, aday_tri, dc["y_kes"], A[0][2], A[2][2], ipd)
        if ky is not None:
            kimlik = ky["kimlik"]; yol = ky["yol"]; temsil = ky["temsil"]
            yol, temsil, kimlik = bol_yol(m, kimlik, yol, temsil, en_az=YEREL_PARCA)
            oturt(yol)
            yerlesti = True
            print("YUZTOOL MELEZ %s şablon tutmadı → yerel" % m["ad"])
    if dc is not None and yeniden is None and not yerlesti:
        oturt(yol)
        # DÜZELTME 6 + G33c: en az 10 parça; köşe parçaları iki kez daha bölünür (açık ağızda köşe sivri değil)
        # (YUZTEST üçgen eki ≤ 160: kesik en çok 10 parça; köşe ek bölmesi yalnız yol kısaysa)
        yol, temsil, kimlik = bol_yol(m, kimlik, yol, temsil, en_az=YEREL_PARCA)
        oturt(yol)
    elif dc is None:
        # DÜZELTME 6: kısa yol bölünür (en az 6 parça) → açıklık köşeli yamuk değil
        yol, temsil, kimlik = bol_yol(m, kimlik, yol, temsil)
    P = m["P"]; nV = len(P)
    wh = agirlik(m, "Head")
    ic_yol = yol[1:-1]
    yz = np.array([P[temsil[k]][2] for k in yol]); yy = np.array([P[temsil[k]][1] for k in yol])
    sr = np.argsort(yz)
    def yol_y(z):
        return np.interp(z, yz[sr], yy[sr])
    yol_ken = set()
    for a_, b_ in zip(yol[:-1], yol[1:]):
        yol_ken.add((min(a_, b_), max(a_, b_)))
    I = m["I"].copy()
    TK = kimlik[I]
    yeni_kose = {}
    ek_P = []; ek_N = []; ek_UV = []; ek_JW = []; ek_C = []
    alt_kaynak = {}
    if yeniden is not None:
        for k_, c_ in zip(yeniden["ust"][1:-1], yeniden["alt"][1:-1]):
            alt_kaynak[int(kimlik[k_])] = c_
    def kopya(i):
        if i not in yeni_kose:
            yeni_kose[i] = nV + len(ek_P)
            ek_P.append(P[i].copy()); ek_N.append(m["N"][i].copy()); ek_UV.append(m["UV"][i].copy())
            ek_JW.append(("dup", i))
            ek_C.append(np.array([1.0, 1, 1, 1]) if "Crgb" not in m else np.r_[m["Crgb"][i], 1.0])
            alt_kaynak.setdefault(int(kimlik[i]), yeni_kose[i])
        return yeni_kose[i]
    alt_say = 0 if yeniden is None else 1
    for k in (ic_yol if yeniden is None else ()):
        ts = np.nonzero((TK == k).any(1))[0]
        kom = {t: [] for t in ts}
        ken = {}
        for t in ts:
            for cc in range(3):
                o = TK[t, cc]
                if o == k:
                    continue
                e = (min(k, o), max(k, o))
                if e in yol_ken:
                    continue
                ken.setdefault(e, []).append(t)
        for e, tl in ken.items():
            for x in tl:
                for y_ in tl:
                    if x != y_:
                        kom[x].append(y_)
        parca = []; gor = set()
        for t in ts:
            if t in gor:
                continue
            st = [t]; p_ = []
            gor.add(t)
            while st:
                u = st.pop(); p_.append(u)
                for v in kom[u]:
                    if v not in gor:
                        gor.add(v); st.append(v)
            parca.append(p_)
        def alt_mu(p_):
            ce = P[m["I"][p_]].mean(1)
            return float(np.mean(ce[:, 1] - yol_y(ce[:, 2])))
        if len(parca) >= 2:
            parca.sort(key=alt_mu)
            altlar = parca[0] if len(parca) == 2 else [t for p_ in parca if alt_mu(p_) < 0 for t in p_]
        else:
            altlar = [t for t in ts if P[m["I"][t]].mean(0)[1] < yol_y(P[m["I"][t]].mean(0)[2])]
        for t in altlar:
            alt_say += 1
            for cc in range(3):
                if TK[t, cc] == k:
                    I[t, cc] = kopya(I[t, cc])
    if alt_say == 0:
        return None, "dudak altı üçgen yok"
    if any(k not in alt_kaynak for k in ic_yol):
        return None, "dudak yolunda alt kopyası olmayan köşe"
    # --- ağırlık payları (Head ağırlığından)
    nT = nV + len(ek_P)
    PP = np.concatenate([P, np.array(ek_P)]) if ek_P else P
    pay = {k: np.zeros(nT) for k in YUZ_KEMIK}
    az = np.abs(PP[:, 2] - zc)
    dy = yol_y(PP[:, 2]) - PP[:, 1]
    lat_far = 1 - smooth(agiz_yar * 1.1, agiz_yar * 2.2, az)
    lens = mercek(az, agiz_yar) if dc is None else A3.cene_profil(az / agiz_yar)
    if dc is not None:
        # A2: çene dönmesinde iniş menteşeden öne uzaklıkla orantılı; dudak yayı yanlarda geriye kaçtığı için orta daha çok
        # iniyordu (büyük çene açısında alt kenar V: giustiniani2). Pay, ağız ortasının öne uzaklığına oranla düzeltilir
        x_orta = float(np.max(PP[:, 0][(az < 0.15 * agiz_yar) & (np.abs(PP[:, 1] - mc[1]) < 0.3 * ipd)])) \
            if np.any((az < 0.15 * agiz_yar) & (np.abs(PP[:, 1] - mc[1]) < 0.3 * ipd)) else float(mc[0])
        oran_ = np.clip((x_orta - jaw_p[0]) / np.maximum(PP[:, 0] - jaw_p[0], 1e-6), 1.0, 1.3)
        # köşeye yakın (pay küçük) düzeltme az: yan kenarlar dikleşip açıklık yamuk olmasın
        lens = np.minimum(lens * oran_ ** (lens ** 2 * float(os.environ.get("YUZ_ORAN", "0"))), 1.0)
    near = 1 - smooth(0.0, 0.6 * burun_agiz, dy)
    alt = smooth(-0.02 * burun_agiz, 0.12 * burun_agiz, dy) if dc is None else \
        smooth(-0.01 * burun_agiz, 0.015 * burun_agiz, dy)      # G33c: kesik açık; alt dudak derisi kenarla iner
    if dc is not None:
        # G33c: kesik çizgisine çok yakın (|dy| < 0,02 ipd) ama kesikte olmayan köşe (yola girmeyen kesim köşesi, modelin
        # kendi dudak çizgisi köşesi): yanı, çevresindeki üçgenlerin çoğunluğuyla (alttaysa tam alt, üstteyse üst).
        # Yarım çene alan böyle bir köşe açılınca açıklığın içine sarkan deri dikeni yapıyordu (fatih)
        yak = np.nonzero((np.abs(dy[:nV]) < 0.02 * ipd) & ~np.isin(kimlik[:nV], list(set(yol))))[0]
        if len(yak):
            cen = PP[I].mean(1)
            alt_t = cen[:, 1] < yol_y(cen[:, 2])
            say_a = np.zeros(nV); say_t = np.zeros(nV)
            for cc in range(3):
                np.add.at(say_t, I[:, cc][I[:, cc] < nV], 1)
                np.add.at(say_a, I[:, cc][I[:, cc] < nV], alt_t[I[:, cc] < nV])
            # G33c: dikişte aynı yerdeki köşeler (farklı UV) aynı yanı alır (sayım konum kimliğiyle; YUZTEST dikis)
            ka_ = np.zeros(kimlik.max() + 1); kt_ = np.zeros(kimlik.max() + 1)
            np.add.at(ka_, kimlik[:nV], say_a); np.add.at(kt_, kimlik[:nV], say_t)
            alt[yak] = np.where(ka_[kimlik[yak]] >= 0.5 * np.maximum(kt_[kimlik[yak]], 1), 1.0, 0.0)
    if yeniden is not None:
        # yeniden örülen bölgenin alt zinciri (alt kesik köşelerine bağlı deri) tam alt, üst zinciri tam üst: kesik
        # çizgisine çok yakın kalan zincir köşesi yarım çene alıp deriyi açıklığın önüne katlıyordu (hikmet)
        kz = kimlik if len(kimlik) == len(alt) else np.concatenate([kimlik, kimlik[[i for _, i in ek_JW]]])
        alt = np.where(np.isin(kz, yeniden["alt_zincir"][1:-1]), 1.0, alt)
        alt = np.where(np.isin(kz, yeniden["ust_zincir"]), 0.0, alt)
    arka = smooth(jaw_p[0] - 0.1 * ipd, jaw_p[0] + 0.25 * ipd, PP[:, 0])
    wj = alt * arka * lat_far * (near * lens + (1 - near))
    yol_raw = np.isin(kimlik, list(set(yol)))
    wj[:nV][yol_raw] = 0.0
    wj[nV:] = lens[nV:] * arka[nV:]
    if yeniden is not None:
        ak_ = np.array(yeniden["alt_kesik"], int)
        wj[ak_] = lens[ak_] * arka[ak_]
    wh_g = np.full(kimlik.max() + 1, 9.0)
    np.minimum.at(wh_g, kimlik, wh)
    wh_k = wh_g[kimlik]
    whT = np.concatenate([wh_k, np.array([wh_k[i] for _, i in ek_JW])]) if ek_JW else wh_k
    gecerli = whT >= 0.6
    pay["Jaw"] = wj * gecerli
    for kn, Ap in (("Agiz_R", A[0]), ("Agiz_L", A[2])):
        d = PP - Ap
        # (G31c denendi: köşe payını genişletmek ağız kapalı ifadede cep/diş sızıntısını büyüttü — YUZTASMA; G31b payı kaldı)
        r = np.sqrt((d[:, 2] / (agiz_yar * 0.95)) ** 2 + (d[:, 1] / (burun_agiz * 0.75)) ** 2 + (d[:, 0] / (0.6 * ipd)) ** 2)
        pay[kn] = (1 - smooth(0.0, 1.0, r)) * gecerli * 0.9
    for kn, Kp, Gp in (("Kas_R", K[0], G[0]), ("Kas_L", K[1], G[1])):
        pay[kn] = kas_pay(PP, Kp, Gp, ipd, gecerli)
    dudak_u = dudak_d = None
    if dc is not None:
        # G33c dudak halkası: üst ve alt dudak ortası kemikleri (O/U'da öne, E/I'de üst dudak kalkar, F'de alt dudak dişe)
        alt_yan = (dy > 0.004 * ipd)
        alt_yan[nV:] = True
        if yeniden is not None:
            alt_yan[np.array(yeniden["alt_kesik"], int)] = True
        orta_u = [temsil[k] for k in yol[len(yol) // 2 - 1:len(yol) // 2 + 2]]
        dudak_u = np.mean([PP[i] for i in orta_u], 0) + np.array([0, 0.06 * ipd, 0])
        dudak_d = np.mean([PP[alt_kaynak[k]] for k in ic_yol[len(ic_yol) // 2 - 1:len(ic_yol) // 2 + 2]], 0) - np.array([0, 0.07 * ipd, 0])
        for kn, mp, yan_m in (("DudakUst", dudak_u, ~alt_yan), ("DudakAlt", dudak_d, alt_yan)):
            d = PP - mp
            r = np.sqrt((d[:, 2] / (agiz_yar * 1.05)) ** 2 + (d[:, 1] / (0.24 * ipd)) ** 2 + (d[:, 0] / (0.5 * ipd)) ** 2)
            pay[kn] = (1 - smooth(0.0, 1.0, r)) * gecerli * yan_m * 0.85 * (1 - 0.6 * smooth(0.6, 1.0, az / agiz_yar))
        # G33c: kesik köşeleri ve alt kopyaları köşeye yakın (çene payı < 0,03) dudak ortası payı almaz: üst köşe ile alt
        # kopyası aynı yerde, çenesiz; biri DudakUst alırsa O/E'de ayrılıp dikiş açıyordu (YUZTEST dikis)
        kes_ = np.zeros(nT, bool)
        kes_[:nV] = np.isin(kimlik[:nV], list(set(yol)))
        kes_[nV:] = True
        sondur_ = np.where(kes_, smooth(0.0, 0.03, lens * arka), 1.0)
        pay["DudakUst"] = pay["DudakUst"] * sondur_
        pay["DudakAlt"] = pay["DudakAlt"] * sondur_
        # DudakAlt çeneyle döner: çene + DudakAlt payı toplamı çene payı kadar (açıklık biçimi değişmez; köşe badem ucu)
        pay["DudakAlt"] = np.minimum(pay["DudakAlt"], pay["Jaw"])
        pay["Jaw"] = pay["Jaw"] - pay["DudakAlt"]
        # köşe payları çene/dudak payının ARTANINA sığar (yaz_glb toplamı 1'e ölçekleyince çene payı köşeye yakın alt
        # dudakta küçülüyordu: açıklığın altı V biçimi)
        once = pay["Jaw"] + pay["DudakAlt"] + pay["DudakUst"]
        s_ag = pay["Agiz_R"] + pay["Agiz_L"]
        f_ = np.where(s_ag > 1e-9, np.clip((1.0 - once) / np.maximum(s_ag, 1e-9), 0, 1), 1.0)
        pay["Agiz_R"] = pay["Agiz_R"] * f_; pay["Agiz_L"] = pay["Agiz_L"] * f_
    # --- çene açısı (DÜZELTME 7): tam açık = min(çene ucu inişi boyun %1,5'i, dudak açıklığı 0,45 × dudak genişliği)
    wjv = pay["Jaw"]
    boy = float(P[:, 1].max())
    sec = np.nonzero(wjv[:nV] > 0.05)[0]
    dup_i = np.arange(nV, nT) if yeniden is None else np.array(yeniden["alt_kesik"], int)
    def ini(t, idx):
        d = PP[idx] - jaw_p
        return float((wjv[idx] * (d[:, 0] * np.sin(t) + d[:, 1] * (1 - np.cos(t)))).max()) if len(idx) else 0.0
    def coz(f, hedef):
        lo, hi_ = 0.0, 0.5
        if f(hi_) < hedef:
            return hi_, True
        for _ in range(40):
            mid = 0.5 * (lo + hi_)
            if f(mid) < hedef:
                lo = mid
            else:
                hi_ = mid
        return 0.5 * (lo + hi_), False
    t_cene, tav1 = coz(lambda t: ini(t, sec), 0.015 * boy)
    # G31c (madde 5, DÜZELTME 6): dudak sınırı 0,45 → 0,6 (olcu.json "dudak_sinir" ile model başına; tutmayan modelde 0,45)
    t_dudak, tav2 = coz(lambda t: ini(t, dup_i), float(s.get("dudak_sinir") or DUDAK_SINIR) * 2 * agiz_yar)
    jaw_aci = min(t_cene, t_dudak)
    dar = t_dudak < t_cene
    tavan = (tav1 and tav2) or jaw_aci >= 0.4999
    acik_dudak = ini(jaw_aci, dup_i)
    acik_cene = ini(jaw_aci, sec)
    # --- doku noktaları
    F = doku_filtre(tex)
    dn = doku_nokta(tex, F)
    ic_uv = dn["ic_uv"]
    vc_kenar = renk_carpan(IC_KENAR, dn["ic_renk"])
    vc_derin = renk_carpan(IC_DERIN, dn["ic_renk"])
    ek_tri = []
    alanlar = {}
    def yeni(p, n, uv, jw, col, et):
        ek_P.append(np.asarray(p, float).copy()); ek_N.append(np.asarray(n, float)); ek_UV.append(np.asarray(uv, float).copy())
        ek_JW.append(jw); ek_C.append(np.array([col[0], col[1], col[2], ETIKET[et] / 255.0]))
        return nV + len(ek_P) - 1
    if dc is not None:
        tb0 = len(ek_tri)
        ust_kay = [temsil[k] for k in yol]
        alt_kay = [ust_kay[0]] + [alt_kaynak[k] for k in ic_yol] + [ust_kay[-1]]
        x_kose = min(PP[ust_kay[0]][0], PP[ust_kay[-1]][0])
        # G33c: arkada = SON ağın (oturtulmuş kesik, alt kopyalar) önden ışını; özgün ağın 512'lik önden çiziminden değil
        # (köşede diş yayı ucu dinlenmede deriden görünüyordu). Bir nokta çevresindeki 5 ışının en önü (ince kenar)
        tm_ = PP[I].mean(1)
        yak_ = np.nonzero((np.abs(tm_[:, 2] - zm) < 1.8 * agiz_yar + 0.2 * ipd) & (np.abs(tm_[:, 1] - mc[1]) < 0.9 * ipd))[0]
        def arkada(p, pay_=0.03):
            # A2: 9 ışının EN GERİSİ (çukur yüzeyde — dudak altı, bıyık altı — en önü almak noktayı derinin önünde
            # bırakıyordu: hamal / venedik_denizci dinlenmede diş ve cep görünüyordu)
            o_ = 0.015 * ipd
            ys_ = [p[1]]; zs_ = [p[2]]
            for r_ in (o_, 2 * o_):
                ys_ += [p[1] + r_, p[1] - r_, p[1], p[1]]; zs_ += [p[2], p[2], p[2] + r_, p[2] - r_]
            X_, T_, _ = A3.isin(PP, I, yak_, ys_, zs_)
            X_ = X_[T_ >= 0]
            if len(X_):
                p = p.copy(); p[0] = min(p[0], float(X_.min()) - pay_ * ipd)
            return p
        UVP = np.concatenate([m["UV"], np.array(ek_UV)]) if ek_UV else m["UV"]
        Ff = doku_filtre(tex)[0]
        def ornek(y_, z_):
            X_, T_, B_ = A3.isin(m0["P"], m0["I"], aday_tri, [y_], [z_])
            if T_[0] < 0:
                return None
            I_ = m0["I"][T_[0]]
            uv_ = B_[0] @ m0["UV"][I_]
            return uv_, A3.doku_bilin(Ff, uv_[None])[0]
        # YUZTEST üçgen eki ≤ 160 (deri bölmeleri dahil): sığmazsa ağız içi seviye seviye seyrelir
        uz0 = (len(ek_P), len(ek_N), len(ek_UV), len(ek_JW), len(ek_C), len(ek_tri))
        for sev in range(3):
            r3 = A3.ic_kur(PP, UVP, ust_kay, alt_kay, 0.5 * (A[0][2] + A[2][2]), agiz_yar, ipd, yeni, ek_tri, arkada, dc,
                           dn, ic_uv, dn["ic_renk"], ornek, seviye=sev, crgb=m.get("Crgb"),
                           ust_kal=min(0.28 * burun_agiz, 0.11 * ipd))
            ucg = len(I) - n_tri0 + len(ek_tri)
            if ucg <= UCGEN_EN or sev == 2:
                break
            del ek_P[uz0[0]:]; del ek_N[uz0[1]:]; del ek_UV[uz0[2]:]; del ek_JW[uz0[3]:]; del ek_C[uz0[4]:]
            del ek_tri[uz0[5]:]
        r3["seviye"] = sev
        alanlar.update(r3["alanlar"])
        # ek_P göreli indeks (YUZTASMA döngüsü Y["ek_P"][e] ile okur)
        dis_ust, dis_orta, dis_alt = ([x - nV for x in r3[k_]] for k_ in ("dis_ust", "dis_orta", "dis_alt"))
        dis_var = True
    # --- ağız içi cebi (DÜZELTME 1): 4 sıra. Kenar sıraları üst dudak yol köşesinin / alt dudak kopyasının J/W'sini AYNEN
    # kopyalar (Agiz dahil) ve D0 içe çekilir; derin sıralar da aynı ağırlıklarla D1 içe ve ortaya doğru daralır.
    # Dinlenmede (çene kapalı) üst ve alt kaynak aynı yerde: cep çöküktür (alan 0), dudak arkasında.
    tb0 = len(ek_tri)
    ust_kay = [temsil[k] for k in yol]
    alt_kay = [ust_kay[0]] + [alt_kaynak[k] for k in ic_yol] + [ust_kay[-1]]
    kolon = []
    g31_ic = dc is None
    geri_x = np.array([-1.0, 0, 0])
    # derin sıra ve diş, ağız köşelerinin düzleminin gerisinde: profilde yanak örter (silüete taşmaz)
    x_kose = min(PP[ust_kay[0]][0], PP[ust_kay[-1]][0])
    y_ust = float(np.max([PP[i][1] for i in ust_kay])); y_alt = float(np.min([PP[i][1] for i in ust_kay]))
    x_duvar = x_kose - PERDE["derin"] * ipd
    yukari = np.array([0, 1.0, 0])
    def arkada(p, pay_=0.03):
        """nokta, önden aynı yerdeki deri yüzeyinin en az pay_ ipd gerisinde (dudak kenarı üstü/altı geriye kaçar)"""
        q = p @ ON.T
        sp = BUL.geri(m0, c, *BUL.ekran(c, q[0], q[1]))
        if sp is not None:
            p = p.copy(); p[0] = min(p[0], sp[0] - pay_ * ipd)
        return p
    for u_i, l_i in (zip(ust_kay, alt_kay) if g31_ic else ()):
        pu = PP[u_i]; pl = PP[l_i]
        # dikey paylar açıklıkla orantılı: köşede yarık kapalı (pay 0), ortada tam
        kf = float(mercek(abs(pu[2] - zc), agiz_yar)) ** 0.5
        yukari = np.array([0, kf, 0])
        def derin(p):
            q = p + geri_x * D1 * ipd
            q[0] = min(q[0], x_kose - PERDE["derin"] * ipd)
            q[2] = zc + (q[2] - zc) * PERDE["dar"]
            return q
        # kenar sıraları dudağın içine (üst dudakta yukarı, altta aşağı): önden dudak örter, profilde dudak derisi örter
        def daralt(p, o=0.12):
            q = p.copy(); q[2] = zc + (q[2] - zc) * (1 - o * (1 - kf)); return q
        pu = daralt(pu); pl = daralt(pl)
        U0 = yeni(arkada(pu + geri_x * D0 * ipd + yukari * PERDE["yuk0"] * ipd), [1, 0, 0], ic_uv, ("kopya", u_i), vc_kenar, "perde_kenar")
        # tavan/taban derin sırası düz (gülümseyen/somurtan ağızda köşe sütunları dişin önünden geçmesin)
        def duz(q, y):
            q = q.copy(); q[1] = y; return q
        U1 = yeni(arkada(duz(derin(pu), y_ust + PERDE["yuk1"] * ipd)), [1, 0, 0], ic_uv, ("kopya", u_i), vc_derin, "perde_derin")
        L1 = yeni(arkada(duz(derin(pl), y_alt - PERDE["yuk1"] * ipd)), [1, 0, 0], ic_uv, ("kopya", l_i), vc_derin, "perde_derin")
        L0 = yeni(arkada(pl + geri_x * D0 * ipd - yukari * PERDE["yuk0"] * ipd), [1, 0, 0], ic_uv, ("kopya", l_i), vc_kenar, "perde_kenar")
        kolon.append((U0, U1, L1, L0))
    for a_ in range(len(kolon) - 1):
        ca, cb = kolon[a_], kolon[a_ + 1]
        for r in range(3):
            ek_tri.append([ca[r], ca[r + 1], cb[r]]); ek_tri.append([cb[r], ca[r + 1], cb[r + 1]])
    if g31_ic:
        alanlar["perde"] = (tb0, len(ek_tri))
    # --- diş bandı: üst dudağın hemen altında, ortada; üst sırayla aynı ağırlık (en yakın yol köşesi), DIS_D içe;
    # yüksekliği tam açıklığın 1/4'ü. Dinlenmede dudak/çene derisinin arkasında kalır (yüzeyden en az 0,02 ipd geride).
    tb0 = len(ek_tri)
    if g31_ic:
        dis_var = dn["dis_uv"] is not None
        dis_ust = []; dis_alt = []; dis_orta = []
    if dis_var and g31_ic:
        # G31c (madde 3; KUTU YASAĞI): kirli beyaz (en çok #cfc4b0), uçlara doğru %40 koyulaşır, üst sırada dudak gölgesi;
        # 9 sütun (8 parça) — alt kenar kavisli, uçlar elips biçiminde yuvarlak; genişlik açıklığın %55'i (≤ %60)
        h_d = 0.25 * acik_dudak
        yxs = np.array([PP[i][0] for i in ust_kay])
        ust_d = []; orta_d = []; alt_d = []
        FU = DIS_YAR
        for f in np.linspace(-FU, FU, 9):
            z = zc + f * agiz_yar
            y = float(yol_y(z))
            # cebin arka duvarının hemen önünde, köşe düzleminin gerisinde: profilde yanak örter, önden açıklıktan görünür
            x = min(float(np.interp(z, yz[sr], yxs[sr])) - DIS_D * ipd, x_duvar + 0.012 * ipd)
            src = ust_kay[int(np.argmin(np.abs(np.array([PP[i][2] for i in ust_kay]) - z)))]
            e = float(np.sqrt(max(0.0, 1.0 - (f / (FU * 1.06)) ** 2)))     # uçta yuvarlak (elips)
            hb = h_d * (0.25 + 0.75 * e)
            y_ust = y + 0.004 * ipd - 0.2 * h_d * (1 - e)
            # dinlenmede yüzeyin arkasında: HER sıranın kendi noktasında önden yüzey derinliğinin en az 0,02 ipd gerisi
            def arkasi(yy, x_):
                q = np.array([0, yy, z]) @ ON.T
                sp = BUL.geri(m0, c, *BUL.ekran(c, q[0], q[1]))
                return x_ if sp is None else min(x_, sp[0] - 0.02 * ipd)
            xa = arkasi(y_ust - hb, x)
            kf = 1.0 - 0.4 * (abs(f) / FU) ** 1.5
            renk = np.array(DIS_RENK, float) * kf
            vc_u = renk_carpan(renk * 0.55, dn["dis_renk"])        # üst: dudak gölgesi
            vc_o = renk_carpan(renk, dn["dis_renk"])
            vc_a = renk_carpan(renk * 0.93, dn["dis_renk"])
            dis_ust.append(len(ek_P)); dis_orta.append(len(ek_P) + 1); dis_alt.append(len(ek_P) + 2)
            ust_d.append(yeni([arkasi(y_ust, min(x, xa + 0.01 * ipd)), y_ust, z], [1, 0, 0], dn["dis_uv"], ("kopya", src), vc_u, "dis"))
            orta_d.append(yeni([arkasi(y_ust - 0.3 * hb, min(x, xa + 0.007 * ipd)), y_ust - 0.3 * hb, z], [1, 0, 0], dn["dis_uv"], ("kopya", src), vc_o, "dis"))
            alt_d.append(yeni([xa, y_ust - hb, z], [1, 0, 0], dn["dis_uv"], ("kopya", src), vc_a, "dis"))
        for A_, B_ in ((ust_d, orta_d), (orta_d, alt_d)):
            for k in range(len(A_) - 1):
                ek_tri.append([A_[k], B_[k], A_[k + 1]]); ek_tri.append([A_[k + 1], B_[k], B_[k + 1]])
    if g31_ic:
        alanlar["dis"] = (tb0, len(ek_tri))
    # --- göz kapakları (DÜZELTME 11): 5 sütun × 3 sıra + kirpik sırası, kavisli
    kapak = []; kapak_bilgi = []
    kapak_kose = []
    tb0 = len(ek_tri)
    kapak_yok = s.get("kapak_yok_elle")
    # ±45° ve ±90° görünümlerde (YUZTASMA ile aynı çerçeve) silüet bandı: kapak köşesi oraya düşüp derinin önündeyse silüete
    # taşar (düz yüzlü modelde 3/4 bakışta uzak gözün dış köşesi silüettedir)
    from scipy.ndimage import binary_dilation
    gor = []
    mcx = 0.5 * (PP[ust_kay[0]] + PP[ust_kay[-1]])
    for aci_ in (45, -45, 90, -90):
        R_ = ON @ rot_y(aci_).T
        q_ = mcx @ R_.T
        _, tid_, _, zb_ = cizdoku(m0["P"], m0["I"], m0["UV"], np.zeros((2, 2, 3), np.uint8), R_, (q_[0], q_[1] + 0.3 * ipd),
                                  1.5 * ipd, boy=256, isik=False, zdon=True)
        bant_ = binary_dilation(tid_ < 0, iterations=3) & (tid_ >= 0)
        gor.append((R_, q_, zb_, bant_))
    def kapak_coz(kk):
        """kapalı hedef q = q0 + off·ipd·x̂ → dinlenme konumu (menteşe LBS'inin tersi); dinlenmede görünürse geri itilir"""
        q0 = kk["q0"]
        if kk.get("dz", 0.0) > 0:
            # G31c: silüete değen şakak ucu önce göz ortasına doğru kısalır (geri itilmez: örtü korunur); yeni yerde göz
            # yüzeyi önden yeniden okunur
            z = q0[2] - np.sign(q0[2] - kk["gz"]) * kk["dz"] * ipd
            qz = np.array([0, q0[1], z]) @ ON.T
            sz = BUL.geri(m0, c, *BUL.ekran(c, qz[0], qz[1]))
            q0 = sz if sz is not None else np.array([q0[0], q0[1], z])
        q = q0 + np.array([kk["off"] * ipd, 0, 0])
        w = kk["w"]; Rk_ = kk["Rk"]; pv = kk["piv"]
        M = (1 - w) * np.eye(3) + w * Rk_
        p = np.linalg.solve(M, q - w * (pv - Rk_ @ pv))
        qq = p @ ON.T
        sp = BUL.geri(m0, c, *BUL.ekran(c, qq[0], qq[1]))
        if sp is not None and p[0] > sp[0] - 0.02 * ipd:
            p = p.copy(); p[0] = sp[0] - 0.02 * ipd
        kk["p"] = p
        return p

    def silue(p):
        for R_, q_, zb_, bant_ in gor:
            Q = p @ R_.T
            x = int((Q[0] - q_[0]) / (1.5 * ipd) * 128 + 128); y = int(128 - (Q[1] - q_[1] - 0.3 * ipd) / (1.5 * ipd) * 128)
            if 0 <= x < 256 and 0 <= y < 256 and bant_[y, x] and Q[2] > zb_[y, x] - 0.01 * ipd:
                return True
        return False
    y_alt_yuz = N[1] - 0.25 * burun_agiz
    y_ust_yuz = max(K[0][1], K[1][1]) + 0.25 * ipd
    for yan, Gp, kn in ((0, G[0], "Kapak_R"), (1, G[1], "Kapak_L")):
        if kapak_yok:
            kapak.append(None); kapak_bilgi.append(dict(neden=str(kapak_yok))); continue
        r_ = float(s.get("kapak_r") or 0.55) * ipd      # G31c: menteşe yarıçapı model başına (niko2: dinlenme konumu)
        piv = np.array([Gp[0] - r_, Gp[1], Gp[2]])
        gw = KAPAK["gw"] * ipd; gh = 0.12 * ipd
        T = []
        ok = True
        # şakak yanı biraz dar (0,82 gw): 3/4 bakışta uzak gözün dış köşesi silüete değmesin
        sakak = 1.0 if Gp[2] > zc else -1.0
        for k in range(KAPAK_SEG + 1):
            f = -1 + 2 * k / KAPAK_SEG
            q = np.array([0, Gp[1] + gh * (1 - 0.55 * f * f), Gp[2] + f * gw * (SAKAK if f * sakak > 0 else 1.0)]) @ ON.T
            p = BUL.geri(m0, c, *BUL.ekran(c, q[0], q[1]))
            if p is None:
                ok = False; break
            T.append(p - np.array([0.01 * ipd, 0, 0]))       # üst kenar derinin hemen arkasında: dinlenmede kapak görünmez
        if not ok:
            kapak.append(None); kapak_bilgi.append(dict(neden="kapak üst kenarı yüzeyde değil")); continue
        ust_y = np.mean([p[1] for p in T]); alt_y = Gp[1] - gh * 1.1
        aci = float(np.arcsin(np.clip((ust_y - Gp[1]) / r_, -1, 1)) - np.arcsin(np.clip((alt_y - Gp[1]) / r_, -1, 1)))
        ca, sa = np.cos(aci), np.sin(aci)
        Rk = np.array([[ca, sa, 0], [-sa, ca, 0], [0, 0, 1]])        # rotz(−aci)
        def kapali(p, w):
            return p + w * ((Rk @ (p - piv) + piv) - p)
        # G31c (madde 1, DÜZELTME 8): kapak rengi göz çukurundan/boyalı kapak gölgesinden DEĞİL; hedef = kaş altı–üst kapak
        # derisi (kapağın ≈ 1 cm = 0,16 ipd üstü) ile elmacık teninin ortalaması. Doku noktası yüzün ten bölgesinden, 9×9
        # düzgün ve hedeften açık seçilir; köşe rengi (COLOR_0, yalnız koyultur) tam hedefe indirir.
        def ornek(y, z):
            q = np.array([0, y, z]) @ ON.T
            u = uv_nokta(m0, c, *BUL.ekran(c, q[0], q[1]))
            return None if u is None else doku_renk(F[0], u)
        dis_yon = 1.0 if Gp[2] > zc else -1.0
        yan_r = []; yan_p = []
        for dy in (-0.36, -0.42, -0.48):
            for dz in (-0.05, 0.0, 0.05, 0.1):
                r = ornek(Gp[1] + dy * ipd, Gp[2] + dz * ipd * dis_yon)
                if r is not None:
                    yan_r.append(r); yan_p.append((Gp[1] + dy * ipd, Gp[2] + dz * ipd * dis_yon))
        if not yan_r:
            kapak.append(None); kapak_bilgi.append(dict(neden="başvuru teni yüzeyde değil")); continue
        def acik_yari(R):
            R = np.array(R); L = lab(R)[:, 0]
            return np.median(R[L >= np.median(L)], 0)      # açık yarı: kırışık gölgesi, kaş kılı, kirpik dışarıda
        ref_yan = acik_yari(yan_r)
        # kapak üstü: kapağın üst kenarından (0,12 ipd) yukarı, kapağa EN YAKIN ten (elmacık L'sinden en çok 15 koyu; çoğu
        # modelde kaş altı derisi; kaş altı dokuda boyalı gölgeyse kaş kemiği/alın derisi) — boyalı gölge başvuru olmaz
        Ly = lab(ref_yan)[0]
        ref_ust = None; ust_y = None
        for dy in np.arange(0.14, 0.75, 0.02):
            rr = []
            for dz in (-0.08, -0.04, 0.0, 0.04, 0.08):
                r = ornek(Gp[1] + dy * ipd, Gp[2] + dz * ipd)
                if r is not None and lab(r)[0] >= Ly - 15:
                    rr.append(r)
            if len(rr) >= 3:
                ref_ust = np.median(np.array(rr), 0); ust_y = float(dy); break
        if ref_ust is None:
            ref_ust = ref_yan; ust_y = None
        hedef_ten = srgb(0.5 * (lin(ref_ust) + lin(ref_yan)))
        uvt, tc_t, acik_ok = ten_uv(m0, c, F, srgb(np.maximum(lin(hedef_ten), lin(ref_yan))), y_alt_yuz, y_ust_yuz, zc - 0.9 * ipd, zc + 0.9 * ipd)
        if uvt is None:
            kapak.append(None); kapak_bilgi.append(dict(neden="kapak rengi yok")); continue
        vc_ten = renk_carpan(hedef_ten, tc_t)
        # kapağın içi (orta ve alt sıra) elmacık tenine yakın: motor içi karede kapak, ışıklı elmacıktan 30–45 L koyu
        # kalıyordu ("oyuk" görünüş); kenarlar çevreye karışır (aşağıda)
        ic_ten = srgb(0.25 * lin(ref_ust) + 0.75 * lin(ref_yan))
        tek_ton = None
        SIRA = [(0.0, 0.0, 0.0), (0.5, 0.5, 0.045), (0.92, 1.0, 0.02), (1.0, 1.0, 0.02)]   # (ağırlık, bant payı, öne en az)
        uvs = [[uvt] * (KAPAK_SEG + 1) for _ in SIRA]
        komsu = hedef_ten
        # G31c: kapak normali kapağın hemen üstündeki derinin normaliyle karışık (kapalıyken üst deriyle aynı ışığı alır;
        # menteşe dönmesi geri çözülür: n_dinlenme = Rkᵀ·n_kapalı)
        n_ust = []
        for k in range(KAPAK_SEG + 1):
            q = np.array([0, T[k][1] + 0.06 * ipd, T[k][2]]) @ ON.T
            nn = normal_nokta(m0, c, *BUL.ekran(c, q[0], q[1]))
            n_ust.append(nn if nn is not None else np.array([1.0, 0, 0]))
        # sıralar (G31b): kapalı hâldeki HEDEF, göz yüzeyinin (önden izdüşüm) `on_min` önü — kapak göz küresine oturur,
        # orta sıra öne bombeli. Dinlenme konumu menteşe dönmesinden geri çözülür (p = M⁻¹(q − w(I−R)piv)); dinlenmede
        # derinin arkasında kalmayan köşe geri itilir (dinlenmede kapak görünmez).
        izgara = []
        orta_on = []
        cevre_ust = {}
        alt_kenar = lambda f: Gp[1] - 1.1 * gh * (1 - 0.55 * f * f)
        for ri, (wr, sb, on_min) in enumerate(SIRA):
            sat = []
            for k in range(KAPAK_SEG + 1):
                f = -1 + 2 * k / KAPAK_SEG
                w = 1.0 if ri else 0.0
                n_ = T[k] - piv; n_ = n_ / np.linalg.norm(n_)
                if ri:
                    yb = alt_kenar(f)
                    yh = T[k][1] + (yb - T[k][1]) * (0.5 if ri == 1 else 1.0) - (KIRPIK_KAL * ipd if ri == 3 else 0.0)
                    # kapalıyken normal = altındaki göz/deri yüzeyinin normali (açık göz nasıl ışık alıyorsa kapak da;
                    # toon ışığında kapak gölge tarafına düşüp "oyuk" görünmesin) + üst derinin normaliyle karışım
                    qn = np.array([0, yh, T[k][2]]) @ ON.T
                    n_alt = normal_nokta(m0, c, *BUL.ekran(c, qn[0], qn[1]))
                    nk = (0.6 * n_alt if n_alt is not None else 0.6 * n_ust[k]) + 0.4 * n_ust[k]
                    n_ = Rk.T @ (nk / np.linalg.norm(nk))
                    qq = np.array([0, yh, T[k][2]]) @ ON.T
                    sp = BUL.geri(m0, c, *BUL.ekran(c, qq[0], qq[1]))
                    if sp is None:
                        sp = np.array([T[k][0], yh, T[k][2]])
                    off = on_min * KAPAK["bombe"] * float(np.interp(abs(f), [0, 0.34, 0.67, 1.0], [1.0, 0.95, 0.75, 0.25]))
                    kk = dict(i=None, q0=sp.copy(), off=off, w=w, piv=piv.copy(), Rk=Rk.copy(), T=T[k].copy(), gz=float(Gp[2]), kol=k)
                    p = kapak_coz(kk)
                    if ri == 1 and k == KAPAK_SEG // 2:
                        orta_on.append(round(off, 3))
                else:
                    p = T[k]
                u = uvs[ri][k]
                tc = doku_renk(F[0], u)
                if ri == 3:
                    col = renk_carpan(KIRPIK, tc); et = "kirpik"
                else:
                    # G31c: kenar köşeleri (üst sıra, iki uç sütun) kapağın hemen dışındaki dokunun rengini alır (kenar
                    # çevreye karışır: "oyulmuş göz"/"yama" kenarı yok); orta sıra %35 çevre + %65 ten; alt sıra ten (×0,96)
                    kenar_k = ri == 0 or k in (0, KAPAK_SEG)
                    if kenar_k:
                        if ri == 0:
                            cv = ornek(T[k][1] + 0.04 * ipd, T[k][2])
                        else:
                            cv = ornek(yh, T[k][2] + np.sign(f) * 0.05 * ipd)
                        hedef_k = cv if cv is not None else hedef_ten
                        if ri == 0:
                            cevre_ust[k] = hedef_k
                    elif ri == 1:
                        cu = cevre_ust.get(k)
                        hedef_k = srgb(0.25 * lin(cu) + 0.75 * lin(ic_ten)) if cu is not None else ic_ten
                    else:
                        hedef_k = np.asarray(ic_ten, float) * 0.97
                    col = renk_carpan(hedef_k, tc); et = "kapak"
                jw = ("kapk", (kn, w, None)) if ri else ("kapk", (kn, 0.0, None))
                sat.append(yeni(p, n_, u, jw, col, et))
                if ri:
                    kk["i"] = sat[-1] - nV
                    kapak_kose.append(kk)
            izgara.append(sat)
        for ri in range(len(SIRA) - 1):
            for k in range(KAPAK_SEG):
                a0, a1, b0, b1 = izgara[ri][k], izgara[ri][k + 1], izgara[ri + 1][k], izgara[ri + 1][k + 1]
                ek_tri.append([a0, b0, a1]); ek_tri.append([a1, b0, b1])
        # renk farkı: kapak ortalaması ↔ komşu göz üstü deri (ΔE)
        kap_r = []
        for ri in range(3):
            for k in range(KAPAK_SEG + 1):
                ci = izgara[ri][k] - nV
                tc = doku_renk(F[0], uvs[ri][k])
                kap_r.append(srgb(lin(tc) * ek_C[ci][:3]))
        dE = float(np.linalg.norm(lab(np.mean(kap_r, 0)) - lab(komsu))) if komsu is not None else None
        kapak.append(dict(piv=piv, aci=aci))
        kapak_bilgi.append(dict(tek_ton=tek_ton or "", dE=None if dE is None else round(dE, 1), acik_nokta=bool(acik_ok),
                                dE_ust=round(float(np.linalg.norm(lab(hedef_ten) - lab(ref_ust))), 1),
                                dE_yan=round(float(np.linalg.norm(lab(hedef_ten) - lab(ref_yan))), 1),
                                ref_ust_dy=ust_y, ref_ust=[round(float(x)) for x in ref_ust], ref_yan=[round(float(x)) for x in ref_yan],
                                goz=[round(float(x), 5) for x in Gp], piv=[round(float(x), 5) for x in piv],
                                orta_on=orta_on[0] if orta_on else None, sira=[izgara[1], izgara[2], izgara[3]]))
    alanlar["kapak"] = (tb0, len(ek_tri))
    # silüet düzeltmesi: kapalı kapak ±45°/±90° görünümde arka plana değiyorsa değen üçgenlerin köşeleri içe çekilir
    if kapak_kose and len(ek_tri) > tb0:
        kt = np.array(ek_tri[tb0:]) - nV
        nE = len(ek_P)
        for it_k in range(20):
            Q = np.array([e_ - 0 for e_ in ek_P])
            for kk in kapak_kose:
                p = kk["p"]
                Q[kk["i"]] = p + kk["w"] * ((kk["Rk"] @ (p - kk["piv"]) + kk["piv"]) - p)
            PA = np.concatenate([m0["P"], Q])
            n0 = len(m0["P"])
            TA = np.concatenate([m0["I"], kt + n0])
            kac = set()
            for R_, q_, _, _ in gor:
                _, tid_, _ = cizdoku(PA, TA, np.zeros((len(PA), 2)), np.zeros((2, 2, 3), np.uint8), R_, (q_[0], q_[1] + 0.3 * ipd),
                                     1.5 * ipd, boy=256, isik=False)
                bos = tid_ < 0
                kom = np.zeros_like(bos)
                kom[1:, :] |= bos[:-1, :]; kom[:-1, :] |= bos[1:, :]; kom[:, 1:] |= bos[:, :-1]; kom[:, :-1] |= bos[:, 1:]
                tt = tid_[kom & (tid_ >= len(m0["I"]))] - len(m0["I"])
                if os.environ.get("KAPAK_AYRINTI"):
                    print("KAPAKSIL it=%d aci=%s piksel=%d" % (it_k, R_[2].round(2).tolist(), len(tt)))
                ks = set()
                for t in set(tt.tolist()):
                    ks.update(kt[t].tolist())
                kac.update(ks)
            # örtü (kapak_denetim ölçütü): önden göz kutusu (±0,2 ipd × ±0,08 ipd) kapakla örtülü olmalı; göz yüzeyinin
            # içinden göründüğü piksellerin altındaki kapak üçgenlerinin köşeleri öne
            ileri = set()
            for Gp in G:
                if Gp is None:
                    continue
                qg = Gp @ ON.T
                olg = 0.3 * ipd
                _, tidf, _ = cizdoku(PA, TA, np.zeros((len(PA), 2)), np.zeros((2, 2, 3), np.uint8), ON, (qg[0], qg[1]), olg, boy=96, isik=False)
                _, tidk, _ = cizdoku(PA, kt + n0, np.zeros((len(PA), 2)), np.zeros((2, 2, 3), np.uint8), ON, (qg[0], qg[1]), olg, boy=96, isik=False)
                px = lambda v: int(v / olg * 48 + 48)
                x0_, x1_ = px(-0.2 * ipd), px(0.2 * ipd); y0_, y1_ = px(-0.08 * ipd), px(0.08 * ipd)
                kf_ = tidf[y0_:y1_, x0_:x1_]; kk_ = tidk[y0_:y1_, x0_:x1_]
                acik_ = (kf_ < len(m0["I"])) & (kk_ >= 0)
                ortu_ = 1.0 - (kf_ < len(m0["I"])).mean() if kf_.size else 1.0
                if ortu_ < 0.76:          # ölçüt ≥ 0,70 (küçük pay); kapatılamayan (burun yanı deri) zorlanmaz
                    for t in set(kk_[acik_].tolist()):
                        ileri.update(kt[t].tolist())
            if os.environ.get("KAPAK_AYRINTI"):
                print("KAPAKDONGU it=%d sil=%d ileri=%d" % (it_k, len(kac), len(ileri)))
            if not kac and not (ileri - {kk["i"] for kk in kapak_kose if kk.get("sil")}):
                break
            for kk in kapak_kose:
                if kk["i"] in kac:
                    # G31c (madde 1, DÜZELTME 9): silüete değen DIŞ SÜTUN köşesi önce göz ortasına doğru kısalır (en çok 0,1 ipd; iç köşeler kısalmaz: örtü), sonra geri
                    dz_en = 0.1 if kk.get("kol") in (0, KAPAK_SEG) else 0.0     # yalnız dış sütun (örtü kutusu ±0,2 ipd)
                    if kk.get("dz", 0.0) < dz_en - 1e-9:
                        kk["dz"] = kk.get("dz", 0.0) + 0.02       # kısalan köşe örtü için yine öne itilebilir
                    else:
                        kk["off"] = max(kk["off"] - 0.012, -0.1); kk["sil"] = True
                    kapak_coz(kk)
                elif kk["i"] in ileri and not kk.get("sil"):
                    kk["off"] = min(kk["off"] + 0.01, 0.12); kapak_coz(kk)
        for kk in kapak_kose:
            ek_P[kk["i"]] = kk["p"]
    # kapak satırlarının kaynak ağırlığı: üst kenar noktasına en yakın özgün köşe (kaş kalkınca kapak kökü deriyle gider)
    for e, (tur, x) in enumerate(ek_JW):
        if tur == "kapk":
            p = ek_P[e]
            idx = np.nonzero(agirlik(m, "Head") >= 0.5)[0]
            src = int(idx[np.argmin(np.linalg.norm(P[idx] - p, axis=1))])
            ek_JW[e] = ("kapk", (x[0], x[1], src))
    fV = F[0].max(-1)
    hh, ww_ = fV.shape
    kk_ = np.full_like(fV, 1e9); kk_[5:-5, 5:-5] = np.where(F[1][5:-5, 5:-5] < 8, fV[5:-5, 5:-5], 1e9)
    yk, xk = np.unravel_index(np.argmin(kk_), kk_.shape)
    uv2_koyu = np.array([(xk + 0.5) / ww_, (yk + 0.5) / hh])
    return dict(uv2_ic=np.asarray(dn["ic_uv"], float), uv2_koyu=uv2_koyu, jaw_aci=jaw_aci, dar=bool(dar), tavan=bool(tavan), acik_dudak=acik_dudak, acik_cene=acik_cene, boy=boy,
                I=I, ek_P=ek_P, ek_N=ek_N, ek_UV=ek_UV, ek_JW=ek_JW, ek_C=ek_C, ek_tri=ek_tri, pay=pay, jaw_p=jaw_p,
                G=G, K=K, A=A, N=N, ipd=ipd, zc=zc, agiz_yar=agiz_yar, burun_agiz=burun_agiz, kapak=kapak, kapak_bilgi=kapak_bilgi,
                yol=len(yol), yol_ilk=yol_ilk, koyu=dn["ic_V"], ic_yedek=dn["ic_yedek"], dis_var=dis_var, alanlar=alanlar,
                ust_kay=ust_kay, alt_kay=alt_kay, nV=nV, dis_ust=dis_ust, dis_alt=dis_alt, dis_orta=dis_orta, n_tri0=n_tri0, m_P=P,
                g33c=dc is not None, n_sabit=(r3["n_sabit"] if dc is not None else []), istenen=(r3["istenen"] if dc is not None else {}),
                dudak_u=dudak_u, dudak_d=dudak_d,
                dudak=(None if dc is None else dict(kirmizi=dc["kirmizi"], ten=dc["ten"], guven=round(dc["guven"], 3)))), ""


def doku_renk(f, uv):
    h, w = f.shape[:2]
    x = int(np.clip((uv[0] % 1.0) * w, 0, w - 1)); y = int(np.clip((uv[1] % 1.0) * h, 0, h - 1))
    return f[y, x]



def lat_degeri(p, zc, agiz_yar):
    return float(1 - smooth(agiz_yar * 1.1, agiz_yar * 2.2, abs(p[2] - zc)))


def yaz_glb(m, Y, cikti):
    j, b = m["j"], m["b"]
    pr = m["pr"]
    sk = j["skins"][0]
    adl = m["adlar"]
    hi = adl.index("Head")
    hnode = sk["joints"][hi]
    Hb = m["bag"][hi]
    nV = Y["nV"]
    n_eski = len(sk["joints"])
    kemik_i = {k: n_eski + n for n, k in enumerate(YUZ_KEMIK)}
    # bağ matrisleri: Head yönelimi, yeni konum
    konum = {"Jaw": Y["jaw_p"], "Agiz_R": Y["A"][0], "Agiz_L": Y["A"][2], "Kas_R": Y["K"][0], "Kas_L": Y["K"][1],
             "DudakUst": Y["dudak_u"] if Y.get("dudak_u") is not None else Y["A"][1],
             "DudakAlt": Y["dudak_d"] if Y.get("dudak_d") is not None else Y["A"][1]}
    for yan, kn in ((0, "Kapak_R"), (1, "Kapak_L")):
        kp = Y["kapak"][yan]
        konum[kn] = kp["piv"] if kp else Y["G"][yan]
    bag = {}
    taban = len(j["nodes"])
    for n, k in enumerate(YUZ_KEMIK):
        B = Hb.copy(); B[:3, 3] = konum[k]
        bag[k] = B
        L = np.linalg.inv(Hb) @ B
        tr, q, sc = mat_trs(L)
        j["nodes"].append({"name": k, "translation": [float(x) for x in tr], "rotation": [0.0, 0.0, 0.0, 1.0]})
        j["nodes"][hnode].setdefault("children", []).append(taban + n)
    # köşe dizileri
    P = np.concatenate([m["P"], np.array(Y["ek_P"])])
    Nn = np.concatenate([m["N"], np.array(Y["ek_N"])])
    UV = np.concatenate([m["UV"], np.array(Y["ek_UV"])])
    J = np.zeros((len(P), 4), np.int64); W = np.zeros((len(P), 4))
    J[:nV] = m["J"]; W[:nV] = m["W"]
    for e, (tur, x) in enumerate(Y["ek_JW"]):
        i = nV + e
        if tur == "dup":
            J[i] = m["J"][x]; W[i] = m["W"][x]
        elif tur == "bas":
            J[i] = [hi, 0, 0, 0]; W[i] = [1, 0, 0, 0]
        elif tur == "jaw":
            J[i] = [kemik_i["Jaw"], hi, 0, 0]; W[i] = [x, 1 - x, 0, 0]
        elif tur == "kap":
            J[i] = [kemik_i[x[0]], hi, 0, 0]; W[i] = [x[1], 1 - x[1], 0, 0]
    # paylar: Head ağırlığından aktarılır (ek perde/kapak köşeleri hariç: onlar elle)
    perde_bas = nV + sum(1 for t, _ in Y["ek_JW"] if t == "dup")
    pay = Y["pay"]
    top = sum(pay[k][:perde_bas] for k in YUZ_KEMIK)
    olc = np.where(top > 1, 1 / np.maximum(top, 1e-9), 1.0)
    maks_kayip = 0.0
    for i in range(perde_bas):
        if top[i] <= 1e-4:
            continue
        hk = np.nonzero((J[i] == hi) & (W[i] > 0))[0]
        if len(hk) == 0:
            continue
        hw = W[i, hk].sum()
        d = {}
        for jj, ww in zip(J[i], W[i]):
            if ww > 0 and jj != hi:
                d[jj] = d.get(jj, 0) + ww
        kalan = hw
        for k in YUZ_KEMIK:
            v = pay[k][i] * olc[i] * hw
            if v > 1e-4:
                d[kemik_i[k]] = d.get(kemik_i[k], 0) + v
                kalan -= v
        if kalan > 1e-5:
            d[hi] = d.get(hi, 0) + kalan
        sr = sorted(d.items(), key=lambda x: -x[1])
        if len(sr) > 4:
            maks_kayip = max(maks_kayip, sum(w for _, w in sr[4:]))
        sr = sr[:4]
        tw = sum(w for _, w in sr)
        J[i] = [x for x, _ in sr] + [0] * (4 - len(sr))
        W[i] = [w / tw for _, w in sr] + [0.0] * (4 - len(sr))
    # G31b: kopya ağırlıklar (perde, diş: kaynak dudak köşesinin SON J/W'si, Agiz dahil) ve kapak (Kapak payı + kaynak)
    for e, (tur, x) in enumerate(Y["ek_JW"]):
        i = nV + e
        if tur == "kopya":
            J[i] = J[x]; W[i] = W[x]
        elif tur == "karisim":
            # G33c: iki kaynağın (üst ve alt dudak kenarı) son ağırlıklarının karışımı (cep derin sırası)
            su, sl, f_ = x
            d = {}
            for src, ff in ((su, 1 - f_), (sl, f_)):
                for jj, ww in zip(J[src], W[src]):
                    if ww > 0:
                        d[int(jj)] = d.get(int(jj), 0.0) + ff * ww
            sr = sorted(d.items(), key=lambda t: -t[1])[:4]
            tw = sum(v for _, v in sr)
            J[i] = [a for a, _ in sr] + [0] * (4 - len(sr))
            W[i] = [v / tw for _, v in sr] + [0.0] * (4 - len(sr))
        elif tur == "kapk":
            kn, w, src = x
            d = {kemik_i[kn]: w} if w > 0 else {}
            for jj, ww in zip(J[src], W[src]):
                if ww > 0:
                    d[int(jj)] = d.get(int(jj), 0.0) + (1 - w) * ww
            sr = sorted(d.items(), key=lambda t: -t[1])[:4]
            tw = sum(v for _, v in sr)
            J[i] = [a for a, _ in sr] + [0] * (4 - len(sr))
            W[i] = [v / tw for _, v in sr] + [0.0] * (4 - len(sr))
    C = np.ones((len(P), 4))
    if "Crgb" in m:
        C[:nV, :3] = m["Crgb"][:nV]       # G33c A2: şablon dudak boyası
    C[nV:] = np.array(Y["ek_C"])
    # G31c (madde 4, DÜZELTME 1–3): kontur genişlik maskesi COLOR_0 alfasında. 0–200 = kontur genişlik oranı (alfa/200),
    # 250–254 = ek sınıf etiketi (kontur 0), 255 = tam kontur. Ön yüz bölgesi (kaş–alt dudak altı, elmacık içi, Head
    # ağırlıklı, ön yarı) 0; kenarda 2–3 köşe sırası (≈ 0,25 ipd) yumuşak geçiş. Saç/şapka/kulak/çene silüeti tam kalır.
    etiket = np.zeros(len(P), bool)
    etiket[nV:] = np.round(np.array(Y["ek_C"])[:, 3] * 255) < 255
    wh_t = agirlik(m, "Head")
    whT = np.concatenate([wh_t, np.array([wh_t[x] if t_ == "dup" else 1.0 for t_, x in Y["ek_JW"]])])
    km = kontur_maske(P, whT, Y)
    Y["kontur_maske"] = km
    tam = (km > 0.995) & ~etiket
    C[~etiket & ~tam, 3] = np.round(np.clip(km[~etiket & ~tam], 0, 1) * 200) / 255.0
    C[tam, 3] = 1.0
    # G31c (madde 7, DÜZELTME 5): gece emisyonu TEXCOORD_1'den (g_deri.gd emission_on_uv2). Deri ve kapak = UV; ağız içi
    # cebi ve diş bandı = ağız içi doku noktası (koyu kırmızı-kahve: gecede ışımaz ama kapkara da değil); kirpik = dokunun
    # en koyu noktası.
    UV2 = UV.copy()
    for e in range(len(Y["ek_C"])):
        et = round(Y["ek_C"][e][3] * 255)
        if et in (ETIKET["perde_kenar"], ETIKET["perde_derin"], ETIKET["dis"]):
            UV2[nV + e] = Y["uv2_ic"]
        elif et == ETIKET["kirpik"]:
            UV2[nV + e] = Y["uv2_koyu"]
    # Sarım ve normal: ek üçgenler GÖRÜNDÜKLERİ hâlde (kapak kapalı, cep açık) bakana ARKA yüz, köşe normali içe (sarim.py).
    ek_tri = np.array(Y["ek_tri"], np.int64).copy()
    G_ = np.array(P, float).copy()
    for e, (tur, x) in enumerate(Y["ek_JW"]):
        i = nV + e
        et = round(Y["ek_C"][e][3] * 255)
        if tur == "kapk" and x[1] > 0:
            yan = 0 if x[0] == "Kapak_R" else 1
            kp = Y["kapak"][yan]
            if kp:
                a = kp["aci"]; ca, sa = np.cos(a), np.sin(a)
                R_ = np.array([[ca, sa, 0], [-sa, ca, 0], [0, 0, 1]])
                G_[i] = P[i] + x[1] * ((R_ @ (P[i] - kp["piv"]) + kp["piv"]) - P[i])
        elif tur == "kopya" and et in (ETIKET["perde_kenar"], ETIKET["perde_derin"]) and x not in Y["ust_kay"]:
            G_[i] = P[i] - np.array([0, 0.3 * Y["ipd"], 0])
    nr = np.cross(G_[ek_tri[:, 1]] - G_[ek_tri[:, 0]], G_[ek_tri[:, 2]] - G_[ek_tri[:, 0]])
    ters = nr[:, 0] > 0          # görünür hâlde ARKA yüz + içe normal (gerekçe: sarim.py)
    sabit_t = np.zeros(len(ek_tri), bool)
    if Y.get("g33c"):
        # G33c: ağız içi üçgenleri İSTENEN (ışık) normaline göre arka yüz (agiz3.py); dinlenme konumunda yozlaşmazlar
        ist = Y["istenen"]
        for nm in ("rulo", "perde", "dis", "dil"):
            if nm in Y["alanlar"]:
                a_, b_ = Y["alanlar"][nm]
                sabit_t[a_:b_] = True
        for t in np.nonzero(sabit_t)[0]:
            a_, b_, c_ = ek_tri[t]
            n_ = np.cross(P[b_] - P[a_], P[c_] - P[a_])
            ni = sum(ist[v] if v in ist else Nn[v] for v in (a_, b_, c_))
            ters[t] = float(np.dot(n_, ni)) > 0
    ek_tri[ters] = ek_tri[ters][:, [0, 2, 1]]
    Nn = Nn.copy()
    dis_ = Nn[nV:, 0] > 0
    if Y.get("g33c"):
        # G33c: normal agiz3.py'de kesinleşti; alt dudak kopyaları (deri) çevrilmez (G31'de geriye dönüyordu)
        dis_[np.array([e - nV for e in Y["n_sabit"]], int)] = False
        dis_ &= np.round(np.array(Y["ek_C"])[:, 3] * 255) < 255
    Nn[nV:][dis_] = -Nn[nV:][dis_]
    I = np.concatenate([Y["I"], ek_tri]).reshape(-1)
    from glb import ekle
    at = pr["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    at["NORMAL"] = ekle(j, b, Nn.astype(np.float32), "VEC3", 5126, 34962)
    at["TEXCOORD_0"] = ekle(j, b, UV.astype(np.float32), "VEC2", 5126, 34962)
    at["TEXCOORD_1"] = ekle(j, b, UV2.astype(np.float32), "VEC2", 5126, 34962)
    njt = n_eski + len(YUZ_KEMIK)
    jt = 5121 if njt < 256 else 5123
    at["JOINTS_0"] = ekle(j, b, J.astype(np.uint8 if jt == 5121 else np.uint16), "VEC4", jt, 34962)
    at["WEIGHTS_0"] = ekle(j, b, W.astype(np.float32), "VEC4", 5126, 34962)
    at["COLOR_0"] = ekle(j, b, np.round(np.clip(C, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962)
    j["accessors"][at["COLOR_0"]]["normalized"] = True
    ict = 5125 if len(P) > 65535 else 5123
    pr["indices"] = ekle(j, b, I.astype(np.uint32 if ict == 5125 else np.uint16), "SCALAR", ict, 34963)
    yeni_ibm = np.concatenate([m["ibm"], np.array([np.linalg.inv(bag[k]) for k in YUZ_KEMIK])], 0)
    sk["inverseBindMatrices"] = ekle(j, b, yeni_ibm.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), "MAT4", 5126)
    sk["joints"] = sk["joints"] + list(range(taban, taban + len(YUZ_KEMIK)))
    j.setdefault("extras", {})["g31_yuz"] = 1
    t0 = len(Y["I"])
    j["extras"]["g31b"] = dict({k + "_tri": [t0 + a, t0 + b_] for k, (a, b_) in Y["alanlar"].items()},
                               dudak_ust=[int(x) for x in Y["ust_kay"]], dudak_alt=[int(x) for x in Y["alt_kay"]],
                               tri0=int(Y["n_tri0"]), g33c=int(bool(Y.get("g33c"))),
                               kapak_orta=[int(kb["sira"][0][len(kb["sira"][0]) // 2]) if kb.get("sira") else -1 for kb in Y["kapak_bilgi"]])
    j2, b2 = sikistir(j, b)
    from glb import yaz
    yaz(cikti, j2, b2)
    # öz denetim: yazılan dosya okunur, doku çözülür, köşe/üçgen sayıları tutar
    from ortak import yukle as _yukle, doku as _doku
    m3 = _yukle(m["ad"], cikti)
    _doku(m3)
    assert len(m3["P"]) == len(P) and len(m3["I"]) * 3 == len(I) and len(m3["C"]) == len(P), "GLB öz denetimi"
    return dict(kose_ek=len(P) - len(m["P0"]), ucgen_ek=len(I) // 3 - Y["n_tri0"], dort_kayip=float(maks_kayip))


def kontur_maske(P, wh, Y):
    """G31c: köşe başına kontur genişlik oranı (1 tam, 0 yok). Ön yüz bölgesi (nirengiyle sınırlı) 0, kenarda yumuşak."""
    ipd = Y["ipd"]; zc = Y["zc"]; G = Y["G"]; K = Y["K"]; A = Y["A"]
    bant = 0.25 * ipd
    y_ust = max(K[0][1], K[1][1]) + 0.2 * ipd
    y_alt = A[1][1] - MASKE_ALT * ipd
    zl = MASKE_YAN * ipd
    x_on = 0.5 * (G[0][0] + G[1][0]) - 0.45 * ipd
    s1 = smooth(y_alt - bant, y_alt, P[:, 1]) * (1 - smooth(y_ust, y_ust + bant, P[:, 1]))
    s2 = 1 - smooth(zl, zl + bant, np.abs(P[:, 2] - zc))
    s3 = smooth(x_on - bant, x_on, P[:, 0])
    # orta çizgi (burun sırtı, burun ucu, dudak ortası): 3/4 ve profilde yüzün silüetidir; orada kontur kalır
    # (denendi: ORTA_KONTUR > 0 burun altı çizgisini geri getirdi; varsayılan kapalı)
    orta = smooth(ORTA_KONTUR * ipd, (ORTA_KONTUR + 0.1) * ipd, np.abs(P[:, 2] - zc)) if ORTA_KONTUR > 0 else 1.0
    ic = s1 * s2 * s3 * smooth(0.35, 0.6, wh) * orta
    return 1.0 - ic


def sikistir(j, b):
    """Kullanılmayan accessor ve bufferView'ları atar (eski köşe dizileri dosyada kalmasın)."""
    ref = set()
    for me in j["meshes"]:
        for pr in me["primitives"]:
            ref.update(pr["attributes"].values())
            if "indices" in pr:
                ref.add(pr["indices"])
            for t in pr.get("targets", []):
                ref.update(t.values())
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk:
            ref.add(sk["inverseBindMatrices"])
    for an in j.get("animations", []):
        for sm in an["samplers"]:
            ref.add(sm["input"]); ref.add(sm["output"])
    aes = {}; yeni_acc = []
    for i, a in enumerate(j["accessors"]):
        if i in ref:
            aes[i] = len(yeni_acc); yeni_acc.append(a)
    j["accessors"] = yeni_acc
    for me in j["meshes"]:
        for pr in me["primitives"]:
            pr["attributes"] = {k: aes[v] for k, v in pr["attributes"].items()}
            if "indices" in pr:
                pr["indices"] = aes[pr["indices"]]
            for t in pr.get("targets", []):
                for k in list(t):
                    t[k] = aes[t[k]]
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk:
            sk["inverseBindMatrices"] = aes[sk["inverseBindMatrices"]]
    for an in j.get("animations", []):
        for sm in an["samplers"]:
            sm["input"] = aes[sm["input"]]; sm["output"] = aes[sm["output"]]
    kul = set()
    for a in j["accessors"]:
        if "bufferView" in a:
            kul.add(a["bufferView"])
        if "sparse" in a:
            kul.add(a["sparse"]["indices"]["bufferView"]); kul.add(a["sparse"]["values"]["bufferView"])
    for im in j.get("images", []):
        if "bufferView" in im:
            kul.add(im["bufferView"])
    yeni = bytearray(); es = {}; bvs = []
    for i, bv in enumerate(j["bufferViews"]):
        if i not in kul:
            continue
        while len(yeni) % 4:
            yeni.append(0)
        o = bv.get("byteOffset", 0)
        veri = b[o:o + bv["byteLength"]]
        nb = dict(bv); nb["byteOffset"] = len(yeni)
        yeni.extend(veri)
        es[i] = len(bvs); bvs.append(nb)
    j["bufferViews"] = bvs
    for a in j["accessors"]:
        if "bufferView" in a:
            a["bufferView"] = es[a["bufferView"]]
        if "sparse" in a:
            a["sparse"]["indices"]["bufferView"] = es[a["sparse"]["indices"]["bufferView"]]
            a["sparse"]["values"]["bufferView"] = es[a["sparse"]["values"]["bufferView"]]
    for im in j.get("images", []):
        if "bufferView" in im:
            im["bufferView"] = es[im["bufferView"]]
    return j, yeni


def nirengi_kare(ad, s, c, Y, yol, neden=""):
    from PIL import Image, ImageDraw
    im = Image.fromarray(c["img"]); d = ImageDraw.Draw(im)
    def nok(p, col, r=3):
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], outline=col)
    nok(s["burun2"], (0, 255, 0))
    for p in s["goz2"]:
        nok(p, (0, 200, 255))
    for p in s["kas2"]:
        nok(p, (255, 255, 0))
    a = s["agiz2"]
    d.line([tuple(a[0]), tuple(a[1]), tuple(a[2])], fill=(255, 0, 0))
    if Y is not None:
        jp = BUL.piksel(c, Y["jaw_p"]); nok(jp, (255, 0, 255), 4)
    d.text((5, 5), "%s %s%s %s" % (ad, "ELLE" if s.get("elle") else ("OTO" if s["oto_guven"] else "ORAN"), " dis" if s["dis"] else "", neden),
           fill=(255, 255, 255))
    im.save(yol)


KANIT = os.path.join(KOK, "docs", "_kanit_yuz31b")      # DÜZELTME 16: --kanit=<kök> ile değişir
# G33c: deneme çıktısı (YUZ_CIKTI=<dizin>: GLB kadroya değil oraya; karşılaştırma ve önizleme için)
CIKTI = os.environ.get("YUZ_CIKTI") or KADRO
# G33c A2: şablon dudak sıraları (kesikten dudak sınırına kalınlık oranı)
SABLON_SATIR = (0.3, 0.66, 1.0)
# G33c A2: model başına üçgen eki üst sınırı (YUZTEST tests/_yuz31/yuz_denetim.gd ile aynı; G31 tasarım sınırı 160 → 600)
UCGEN_EN = 600
# G33c A2: yerel / oturtma kesiği en az bu kadar parça (eski 8–10 parça açıklığı düz kenarlı yamuk yapıyordu)
YEREL_PARCA = 16
# A2: şablon bölgesinde en uzun kenar (ipd); daha uzun üçgen önce bölünür
UZUN_KENAR = 0.24


def isle(ad, kuru=False, kare=True):
    olc = olcu_oku()
    kay = olc.get(ad, {})
    elle = kay.get("elle", {})
    m = model(ad)
    from ortak import doku as _doku
    tex = _doku(m)
    if kay.get("yuz_yok_elle"):
        return dict(ad=ad, yuz=False, neden=kay["yuz_yok_elle"])
    s, s3, c = nirengi3(m, elle)
    if AGIZ3 != "g31" and kay.get("agiz3") and kay.get("goz3") and os.environ.get("YUZ_KAYNAK_DIZIN"):
        # G33c: kaynak yüzsüz geri kurulum (yuzsuz.py); nirengi G31/G33b'nin 3B nirengisi (olcu.json) ve eski Jaw
        # menteşesi (yüzlü GLB'deki Jaw kemiği) — yeniden otomatik nirengi geri kurulumda kayıyordu
        s3 = dict(agiz=[np.array(p, float) for p in kay["agiz3"]], goz=[np.array(p, float) for p in kay["goz3"]],
                  kas=[np.array(p, float) for p in kay["kas3"]])
        mc_ = s3["agiz"][1]
        zc_ = 0.5 * (s3["goz"][0][2] + s3["goz"][1][2])
        try:
            from ortak import yukle as _yk
            mo = _yk(ad)
            hi_ = mo["adlar"].index("Head")
            jp = mo["bag"][mo["adlar"].index("Jaw")][:3, 3]
            nx = mo["bag"][hi_][0, 3] + (jp[0] - mo["bag"][hi_][0, 3]) / 0.15
        except (ValueError, KeyError):
            nx = mc_[0]
        s3["N"] = np.array([nx, mc_[1] + float(kay.get("burun_agiz") or 0.0), zc_])
    s["kapak_yok_elle"] = kay.get("kapak_yok_elle")
    if AGIZ3 != "g31" and not KAPAK_KUR and not s["kapak_yok_elle"]:
        s["kapak_yok_elle"] = "G33c: oyunda kırpma kapalı (KIRPMA=false); kapak geometrisi kurulmaz (YUZ_KAPAK=1 kurar)"
    s["kapak_r"] = kay.get("kapak_r")
    s["dudak_sinir"] = kay.get("dudak_sinir")
    ok, neden = denetle(s, s3, m)
    Y = None
    tasma = None; ayar = None
    if ok:
        Y, neden = kur(m, s, s3, c, tex)
        ok = Y is not None
    if ok and not kuru and not os.environ.get("YUZ_TASMA0"):
        # YUZTASMA (DÜZELTME 2) aracın içinde: yazılan GLB çizilip denetlenir; taşan perde/diş üçgenlerinin köşeleri içe
        # (ve dudağa doğru) çekilir, yetmezse perde biçimi kademeli değişir; kapak kendi silüet düzeltmesini kur()'da yapar,
        # yine de taşarsa kapak yok (kırpma kapalı: kötü kırpma hiç olmamasından kötü)
        import tasma_denetim as TD, copy
        gecici = os.path.join(CIKTI, "." + ad + ".tasma.glb")
        def yaz_kopya(m_, Y_, yol_):
            m2 = dict(m_); m2["j"] = copy.deepcopy(m_["j"]); m2["b"] = bytearray(m_["b"])
            m2["pr"] = m2["j"]["meshes"][0]["primitives"][0]
            return yaz_glb(m2, Y_, yol_)
        en_iyi = None
        kapak_kapat = False
        for pi in range(len(PERDE_DENE)):
            PERDE.update(PERDE_DENE[pi]); KAPAK.update(KAPAK_DENE[0])
            if AGIZ3 != "g31":
                import agiz3 as A3k
                A3k.KD.update(A3k.KADEME[pi])
            s["kapak_yok_elle"] = kay.get("kapak_yok_elle") or ("taşma" if kapak_kapat else None) or \
                (None if (AGIZ3 == "g31" or KAPAK_KUR) else "G33c: oyunda kırpma kapalı (KIRPMA=false)")
            m = model(ad)
            Y, neden = kur(m, s, s3, c, tex)
            if Y is None:
                break
            nVy = len(m["P"])
            ekv = {i for i, (t_, _) in enumerate(Y["ek_JW"]) if t_ == "kopya"}
            secim = None
            for it in range(DUZ_IT):
                yaz_kopya(m, Y, gecici)
                if it == 0:
                    # G31c: denetlenen çene açısı = oyundaki açı (cene_ayar.py, yazılmış derinin gerçek ölçüsü); aracın kendi
                    # kestirimi ~%10 küçük kalıyordu, dudak sınırı 0,6'yla büyük açıda perde taşıyordu
                    import cene_ayar as CA
                    from ortak import yukle as _yk
                    ay_ = CA.ayarla(_yk(ad, gecici), dict(ad=ad, ipd=Y["ipd"], agiz_yar=Y["agiz_yar"],
                                                          dudak_sinir=s.get("dudak_sinir")))
                    # G33c: dar / açıklık da ayarlanan açıdan (YUZTEST çene alt sınırı dar ağızda 0,6)
                    Y["jaw_aci"] = ay_[0]; Y["dar"] = bool(ay_[1]); Y["tavan"] = bool(ay_[3])
                    Y["acik_cene"] = float(ay_[4]); Y["acik_dudak"] = float(ay_[5])
                o_ = dict(ipd=Y["ipd"], jaw_aci=Y["jaw_aci"], kapak=[None if k is None else k["aci"] for k in Y["kapak"]])
                su = {}
                kotu = set()
                ta, tbm, tbk = TD.denetle(ad, o_, yol=gecici, ayrinti=True, suclu=su, secim=secim, kotu=kotu)
                if secim is not None and ta + tbm + tbk == 0:
                    # seçili pozlar temiz: bütün pozlarla son denetim
                    kotu = set(); su = {}
                    ta, tbm, tbk = TD.denetle(ad, o_, yol=gecici, ayrinti=True, suclu=su, kotu=kotu)
                secim = kotu or None
                top_ = ta + tbm + tbk
                if en_iyi is None or top_ < en_iyi[0]:
                    en_iyi = (top_, pi, kapak_kapat, copy.deepcopy(Y), (ta, tbm, tbk), it, m)
                if top_ == 0:
                    break
                if tbk > 0 and ta + tbm == 0:
                    break
                oynat = 0
                dis_suclu = False
                for v, tur in su.items():
                    e = v - nVy
                    if e in ekv:
                        p = Y["ek_P"][e]
                        et = round(Y["ek_C"][e][3] * 255)
                        if et == ETIKET["dis"]:
                            dis_suclu = True       # diş bandı bütün olarak kısalır/daralır (köşe köşe değil: biçim bozulmaz)
                            continue
                        if et == ETIKET["perde_kenar"]:
                            # kenar köşesi kaynağından en çok 0,06 ipd uzaklaşır (YUZTEST perde kayması ≤ 0,08 ipd)
                            kay_ = Y["ek_JW"][e][1]
                            kp_ = m["P"][kay_] if kay_ < len(m["P"]) else Y["ek_P"][kay_ - len(m["P"])]
                            if np.linalg.norm(p - kp_) > 0.06 * Y["ipd"]:
                                continue
                        p[0] -= 0.02 * Y["ipd"]
                        if et in (ETIKET["perde_kenar"], ETIKET["perde_derin"]):
                            # dudağın içine: üst sıra yukarı, alt sıra aşağı (sıra kimliği: kaynak üst mü alt mı)
                            src = Y["ek_JW"][e][1]
                            p[1] += (0.012 if src in Y["ust_kay"] else -0.012) * Y["ipd"]
                        oynat += 1
                if dis_suclu and Y["dis_ust"]:
                    for eu, eo, ea in zip(Y["dis_ust"], Y["dis_orta"], Y["dis_alt"]):
                        pu_, po_, pa_ = Y["ek_P"][eu], Y["ek_P"][eo], Y["ek_P"][ea]
                        pa_[1] = pa_[1] + 0.2 * (pu_[1] - pa_[1])
                        po_[1] = pu_[1] + 0.3 * (pa_[1] - pu_[1])
                        for q_ in (pu_, po_, pa_):
                            q_[2] = Y["zc"] + (q_[2] - Y["zc"]) * 0.92
                    oynat += 1
                if os.environ.get("YUZ_DBG"):
                    print("TASMADBG pi=%d it=%d t=%s su=%d oynat=%d dis=%s" % (pi, it, (ta, tbm, tbk), len(su), oynat, dis_suclu))
                if oynat == 0:
                    break
            if en_iyi[0] == 0:
                break
            if en_iyi[4][2] > 0 and not kapak_kapat and pi == len(PERDE_DENE) - 1:
                kapak_kapat = True
        _, pi, kapak_kapat, Y, tasma, it, m = en_iyi
        if tasma[2] > 0 and not kay.get("kapak_yok_elle"):
            # kapak taşıyor: kapaksız yeniden (en iyi perde ayarıyla)
            PERDE.update(PERDE_DENE[pi]); s["kapak_yok_elle"] = "taşma"
            if AGIZ3 != "g31":
                import agiz3 as A3k
                A3k.KD.update(A3k.KADEME[pi])
            m = model(ad)
            Y2, _ = kur(m, s, s3, c, tex)
            if Y2 is not None:
                Y = Y2; kapak_kapat = True
                yaz_kopya(m, Y, gecici)
                o_ = dict(ipd=Y["ipd"], jaw_aci=Y["jaw_aci"], kapak=[None, None])
                tasma = TD.denetle(ad, o_, yol=gecici, ayrinti=True)
        ayar = dict(perde=pi, kapak_kapali=kapak_kapat, duzeltme=it)
        if os.path.exists(gecici):
            os.remove(gecici)
        ok = Y is not None
    if kare:
        d = os.path.join(KANIT, "kare", "nirengi")
        os.makedirs(d, exist_ok=True)
        nirengi_kare(ad, s, c, Y, os.path.join(d, ad + ".png"), "" if ok else "YUZ YOK: " + neden)
    sonuc = dict(ad=ad, yuz=bool(ok), neden=neden, yontem="kemik", elle_var=bool(elle),
                 oto=bool(s["oto_guven"]), dis=bool(s["dis"]), kaynak=KAYNAK.get(ad, ""))
    if not ok:
        return sonuc
    boy = Y["boy"]
    sonuc.update(jaw_aci=round(float(Y["jaw_aci"]), 4), ipd=round(float(Y["ipd"]), 5), agiz_yar=round(float(Y["agiz_yar"]), 5),
                 burun_agiz=round(float(Y["burun_agiz"]), 5),
                 kapak=[None if k is None else round(k["aci"], 4) for k in Y["kapak"]], dudak_yol=Y["yol"], dudak_yol_ilk=Y["yol_ilk"],
                 koyu=round(Y["koyu"], 1), ic_yedek=Y["ic_yedek"], dis_bandi=Y["dis_var"], dar=Y["dar"], tavan=Y["tavan"],
                 acik_cene_yuzde=round(100 * Y["acik_cene"] / boy, 3), acik_dudak_yuzde=round(100 * Y["acik_dudak"] / boy, 3),
                 acik_oran=round(Y["acik_dudak"] / (2 * Y["agiz_yar"]), 3),
                 kapak_bilgi=[{k: v for k, v in kb.items() if k != "sira"} for kb in Y["kapak_bilgi"]],
                 tasma_ayar=ayar, tasma_arac=None if tasma is None else list(tasma),
                 goz3=[[round(float(x), 5) for x in g] for g in Y["G"]], agiz3=[[round(float(x), 5) for x in a] for a in Y["A"]],
                 kas3=[[round(float(x), 5) for x in k] for k in Y["K"]],
                 g33c=bool(Y.get("g33c")), agiz_yontem=AGIZ3, dudak=Y.get("dudak"))
    if Y["tavan"]:
        print("YUZTOOL UYARI %s çene açısı 0,5 rad tavanında (hedef açıklığa ulaşılamadı)" % ad)
    if not kuru:
        r = yaz_glb(m, Y, os.path.join(CIKTI, ad + ".glb"))
        sonuc.update(r)
    else:
        sonuc.update(ucgen_ek=len(Y["I"]) - Y["n_tri0"] + len(Y["ek_tri"]))
    return sonuc


def main(argv):
    global KANIT
    kuru = "--kuru" in argv
    parca = None
    for a in argv:
        if a.startswith("--kanit="):
            KANIT = os.path.abspath(a[8:])
        elif a.startswith("--parca="):
            parca = a[8:]       # sonuç yalnız bu dosyaya (paralel koşu; sonra birleştirilir)
    adlar = [a for a in argv if not a.startswith("--")]
    if not adlar:
        adlar = sorted(f[:-4] for f in os.listdir(KADRO) if f.endswith(".glb") and not f.startswith("."))
    olc = olcu_oku()
    for ad in adlar:
        try:
            r = isle(ad, kuru)
        except Exception as e:
            import traceback; traceback.print_exc()
            r = dict(ad=ad, yuz=False, neden="hata: %s" % e)
        kay = olc.get(ad, {})
        for k in ("elle", "yuz_yok_elle", "kapak_yok_elle", "boyali", "dogrulandi", "kapak_r", "konusma_carpan", "dudak_sinir"):
            if k in kay:
                r[k] = kay[k]
        olc[ad] = r
        print("YUZTOOL %s yuz=%s %s ucgen_ek=%s kapak=%s" % (ad, r["yuz"], r.get("neden", ""), r.get("ucgen_ek"), r.get("kapak")))
    if parca:
        json.dump({a: olc[a] for a in adlar}, open(parca, "w"), ensure_ascii=False, indent=1, sort_keys=True)
    else:
        json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)


if __name__ == "__main__":
    main(sys.argv[1:])
