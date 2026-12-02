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
YUZ_KEMIK = ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L"]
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
    b = open(os.path.join(KOK, yol), "rb").read()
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
    m = dict(j=j, b=b, ad=ad, pr=pr)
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
    t = c["tid"][int(round(py)), int(round(px))]
    if t < 0:
        return None
    bb = c["bar"][int(round(py)), int(round(px))]
    I = m["I"][t]
    return bb[0] * m["UV"][I[0]] + bb[1] * m["UV"][I[1]] + bb[2] * m["UV"][I[2]]


# ----------------------------------------------------------------------------------------------------------------------
# G31b: renk (COLOR_0), ağız içi cebi, diş bandı, kavisli göz kapağı

# Köşe rengi etiketleri (COLOR_0 alfası; malzeme saydam değil, alfa görünmez): denetim (yuz_denetim.gd) sınıfı buradan okur
ETIKET = dict(normal=255, perde_kenar=254, perde_derin=253, dis=252, kapak=251, kirpik=250)
# Hedef renkler (sRGB): ağız içi kenar (dudağa geçiş) / derin, diş üst / alt, kirpik
IC_KENAR = (74, 26, 20)
IC_DERIN = (44, 13, 10)
IC_HEDEF = (58, 20, 16)            # #3a1410
DIS_UST = (216, 207, 192)          # #d8cfc0
DIS_ALT = (196, 186, 168)
KIRPIK = (42, 28, 24)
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
SAKAK = float(os.environ.get("YUZ_SAKAK", "0.82"))    # kapak şakak yanı genişlik çarpanı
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


def doku_filtre(tex):
    from scipy.ndimage import uniform_filter
    t = np.asarray(tex).astype(float)
    f = np.stack([uniform_filter(t[..., c], 9) for c in range(3)], -1)
    f2 = np.stack([uniform_filter(t[..., c] ** 2, 9) for c in range(3)], -1)
    sd = np.sqrt(np.maximum(f2 - f * f, 0)).max(-1)
    return f, sd


def doku_nokta(tex, F=None):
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


def bol_yol(m, kimlik, yol, temsil, en_az=EN_AZ_PARCA):
    """DÜZELTME 6: dudak yolu en az `en_az` parça olana dek en uzun yol kenarı ortadan bölünür (kenarın iki yanındaki
    üçgenler ikiye). Üçgen sırası korunur (bölünen üçgenin ilk yarısı yerinde, ikincisi sona)."""
    yol = list(yol)
    for _ in range(12):
        if len(yol) - 1 >= en_az:
            break
        P = m["P"]
        L = [np.linalg.norm(P[temsil[a]] - P[temsil[b]]) for a, b in zip(yol[:-1], yol[1:])]
        e = int(np.argmax(L)); ka, kb = yol[e], yol[e + 1]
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


def mercek(az, agiz_yar):
    """Alt dudağın çene payı: ortada tam, köşeye doğru elips biçiminde söner (yamuk değil)"""
    u = np.clip(np.asarray(az, float) / (agiz_yar * 1.02), 0, 1)
    return (1 - u * u) ** 0.6


def kur(m, s, s3, c, tex):
    m0 = dict(P=m["P"].copy(), I=m["I"].copy(), UV=m["UV"].copy())     # önden çizimin (c) üçgen kimlikleri bu ağa göre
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
    if len(yol) - 1 > AGIZ_SEG_EN * 2:
        return None, "dudak yolu çok uzun (%d)" % len(yol)
    yol_ilk = len(yol)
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
    def kopya(i):
        if i not in yeni_kose:
            yeni_kose[i] = nV + len(ek_P)
            ek_P.append(P[i].copy()); ek_N.append(m["N"][i].copy()); ek_UV.append(m["UV"][i].copy())
            ek_JW.append(("dup", i)); ek_C.append(np.array([1.0, 1, 1, 1]))
            alt_kaynak.setdefault(int(kimlik[i]), yeni_kose[i])
        return yeni_kose[i]
    alt_say = 0
    for k in ic_yol:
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
    lens = mercek(az, agiz_yar)
    near = 1 - smooth(0.0, 0.6 * burun_agiz, dy)
    alt = smooth(-0.02 * burun_agiz, 0.12 * burun_agiz, dy)
    arka = smooth(jaw_p[0] - 0.1 * ipd, jaw_p[0] + 0.25 * ipd, PP[:, 0])
    wj = alt * arka * lat_far * (near * lens + (1 - near))
    yol_raw = np.isin(kimlik, list(set(yol)))
    wj[:nV][yol_raw] = 0.0
    wj[nV:] = lens[nV:] * arka[nV:]
    wh_g = np.full(kimlik.max() + 1, 9.0)
    np.minimum.at(wh_g, kimlik, wh)
    wh_k = wh_g[kimlik]
    whT = np.concatenate([wh_k, np.array([wh_k[i] for _, i in ek_JW])]) if ek_JW else wh_k
    gecerli = whT >= 0.6
    pay["Jaw"] = wj * gecerli
    for kn, Ap in (("Agiz_R", A[0]), ("Agiz_L", A[2])):
        d = PP - Ap
        r = np.sqrt((d[:, 2] / (agiz_yar * 0.95)) ** 2 + (d[:, 1] / (burun_agiz * 0.75)) ** 2 + (d[:, 0] / (0.6 * ipd)) ** 2)
        pay[kn] = (1 - smooth(0.0, 1.0, r)) * gecerli * 0.9
    for kn, Kp, Gp in (("Kas_R", K[0], G[0]), ("Kas_L", K[1], G[1])):
        d = PP - Kp
        r = np.sqrt((d[:, 2] / (0.42 * ipd)) ** 2 + (d[:, 1] / (0.3 * ipd)) ** 2 + (d[:, 0] / (0.5 * ipd)) ** 2)
        ust = smooth(Gp[1] + 0.05 * ipd, Gp[1] + 0.2 * ipd, PP[:, 1])
        pay[kn] = (1 - smooth(0.0, 1.0, r)) * ust * gecerli
    # --- çene açısı (DÜZELTME 7): tam açık = min(çene ucu inişi boyun %1,5'i, dudak açıklığı 0,45 × dudak genişliği)
    wjv = pay["Jaw"]
    boy = float(P[:, 1].max())
    sec = np.nonzero(wjv[:nV] > 0.05)[0]
    dup_i = np.arange(nV, nT)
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
    t_dudak, tav2 = coz(lambda t: ini(t, dup_i), 0.45 * 2 * agiz_yar)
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
    # --- ağız içi cebi (DÜZELTME 1): 4 sıra. Kenar sıraları üst dudak yol köşesinin / alt dudak kopyasının J/W'sini AYNEN
    # kopyalar (Agiz dahil) ve D0 içe çekilir; derin sıralar da aynı ağırlıklarla D1 içe ve ortaya doğru daralır.
    # Dinlenmede (çene kapalı) üst ve alt kaynak aynı yerde: cep çöküktür (alan 0), dudak arkasında.
    tb0 = len(ek_tri)
    ust_kay = [temsil[k] for k in yol]
    alt_kay = [ust_kay[0]] + [alt_kaynak[k] for k in ic_yol] + [ust_kay[-1]]
    kolon = []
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
    for u_i, l_i in zip(ust_kay, alt_kay):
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
    alanlar["perde"] = (tb0, len(ek_tri))
    # --- diş bandı: üst dudağın hemen altında, ortada; üst sırayla aynı ağırlık (en yakın yol köşesi), DIS_D içe;
    # yüksekliği tam açıklığın 1/4'ü. Dinlenmede dudak/çene derisinin arkasında kalır (yüzeyden en az 0,02 ipd geride).
    tb0 = len(ek_tri)
    dis_var = dn["dis_uv"] is not None
    dis_ust = []; dis_alt = []
    if dis_var:
        h_d = 0.25 * acik_dudak
        vc_u = renk_carpan(DIS_UST, dn["dis_renk"]); vc_a = renk_carpan(DIS_ALT, dn["dis_renk"])
        yxs = np.array([PP[i][0] for i in ust_kay])
        ust_d = []; alt_d = []
        for f in np.linspace(-0.6, 0.6, 7):
            z = zc + f * agiz_yar
            y = float(yol_y(z))
            # cebin arka duvarının hemen önünde, köşe düzleminin gerisinde: profilde yanak örter, önden açıklıktan görünür
            x = min(float(np.interp(z, yz[sr], yxs[sr])) - DIS_D * ipd, x_duvar + 0.012 * ipd)
            src = ust_kay[int(np.argmin(np.abs(np.array([PP[i][2] for i in ust_kay]) - z)))]
            hb = h_d * (1 - 0.35 * f * f)
            # dinlenmede yüzeyin arkasında: alt kenar noktasında önden yüzey derinliği
            q = np.array([0, y - hb, z]) @ ON.T
            sp = BUL.geri(m0, c, *BUL.ekran(c, q[0], q[1]))
            xa = x if sp is None else min(x, sp[0] - 0.02 * ipd)
            dis_ust.append(len(ek_P)); dis_alt.append(len(ek_P) + 1)
            ust_d.append(yeni([min(x, xa + 0.01 * ipd), y + 0.004 * ipd, z], [1, 0, 0], dn["dis_uv"], ("kopya", src), vc_u, "dis"))
            alt_d.append(yeni([xa, y - hb, z], [1, 0, 0], dn["dis_uv"], ("kopya", src), vc_a, "dis"))
        for k in range(len(ust_d) - 1):
            ek_tri.append([ust_d[k], alt_d[k], ust_d[k + 1]]); ek_tri.append([ust_d[k + 1], alt_d[k], alt_d[k + 1]])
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
        q = kk["q0"] + np.array([kk["off"] * ipd, 0, 0])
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
    for yan, Gp, kn in ((0, G[0], "Kapak_R"), (1, G[1], "Kapak_L")):
        if kapak_yok:
            kapak.append(None); kapak_bilgi.append(dict(neden=str(kapak_yok))); continue
        r_ = 0.55 * ipd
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
        # UV: göz–kaş arası dar bant, önden izdüşüm (satır 0 göze yakın, son satır kaşa doğru)
        bant = min(0.16 * ipd, 0.45 * max(0.5 * (K[yan][1] - ust_y), 0.05 * ipd))
        SIRA = [(0.0, 0.0, 0.0), (0.5, 0.5, 0.045), (0.92, 1.0, 0.02), (1.0, 1.0, 0.02)]   # (ağırlık, bant payı, öne en az)
        uvs = []; renkler = []; ekr = []
        for (wr, sb, _) in SIRA:
            sat_uv = []
            for k in range(KAPAK_SEG + 1):
                q = np.array([0, T[k][1] + 0.06 * ipd + sb * bant, T[k][2]]) @ ON.T     # kırışık/kirpik gölgesinin üstü
                px = BUL.ekran(c, q[0], q[1])
                u = uv_nokta(m0, c, *px)
                sat_uv.append(u); ekr.append(px)
                if u is not None:
                    renkler.append(doku_renk(F[0], u))
            uvs.append(sat_uv)
        # başvuru ten: bandın hemen üstü ve gözün altı (yanak)
        ref = []
        for k in (1, 2, 3):
            for yy_ in (-2.0 * gh, -2.5 * gh):
                q = np.array([0, Gp[1] + yy_, T[k][2]]) @ ON.T
                u = uv_nokta(m0, c, *BUL.ekran(c, q[0], q[1]))
                if u is not None:
                    ref.append(doku_renk(F[0], u))
        tek_ton = None
        bant_r = np.array(renkler) if renkler else None
        # göz üstü deri: bant örneklerinin açık yarısı (kırışık gölgesi, kaş ve kirpik dışarıda)
        if bant_r is not None:
            Lb = lab(bant_r)[:, 0]
            komsu = np.median(bant_r, 0)
        else:
            komsu = np.median(np.array(ref), 0) if ref else None
        if any(u is None for su in uvs for u in su) or not renkler:
            tek_ton = "bant yüzeyde değil"
        else:
            L = lab(bant_r)
            med = np.median(L, 0)
            if np.linalg.norm(L - med, axis=1).max() > 18:
                tek_ton = "bant kaş/kirpik/çerçeveye değiyor"
            else:
                # aynı UV adası: komşu örneklerin UV uzaklığı ekran uzaklığıyla orantılı
                oran = []
                for su in uvs[:3]:
                    for k in range(KAPAK_SEG):
                        oran.append(np.linalg.norm(su[k + 1] - su[k]))
                oran = np.array(oran)
                if oran.max() > 4 * max(np.median(oran), 1e-6):
                    tek_ton = "bant UV adası bölünük"
        if tek_ton:
            # tek ton: göz üstü derinin (bant ortancası) rengine en yakın bant noktası; gölge köşe rengiyle
            uvt = None; en = 1e9
            if komsu is not None:
                kl = lab(komsu)
                for su in uvs[:3]:
                    for u in su:
                        if u is None:
                            continue
                        dd = np.linalg.norm(lab(doku_renk(F[0], u)) - kl)
                        if dd < en:
                            en = dd; uvt = u
            if uvt is None:
                kapak.append(None); kapak_bilgi.append(dict(neden="kapak rengi yok")); continue
            uvs = [[uvt] * (KAPAK_SEG + 1) for _ in SIRA]
        # sıralar (G31b): kapalı hâldeki HEDEF, göz yüzeyinin (önden izdüşüm) `on_min` önü — kapak göz küresine oturur,
        # orta sıra öne bombeli. Dinlenme konumu menteşe dönmesinden geri çözülür (p = M⁻¹(q − w(I−R)piv)); dinlenmede
        # derinin arkasında kalmayan köşe geri itilir (dinlenmede kapak görünmez).
        izgara = []
        orta_on = []
        alt_kenar = lambda f: Gp[1] - 1.1 * gh * (1 - 0.55 * f * f)
        for ri, (wr, sb, on_min) in enumerate(SIRA):
            sat = []
            for k in range(KAPAK_SEG + 1):
                f = -1 + 2 * k / KAPAK_SEG
                w = 1.0 if ri else 0.0
                n_ = T[k] - piv; n_ = n_ / np.linalg.norm(n_)
                if ri:
                    yb = alt_kenar(f)
                    yh = T[k][1] + (yb - T[k][1]) * (0.5 if ri == 1 else 1.0) - (0.025 * ipd if ri == 3 else 0.0)
                    qq = np.array([0, yh, T[k][2]]) @ ON.T
                    sp = BUL.geri(m0, c, *BUL.ekran(c, qq[0], qq[1]))
                    if sp is None:
                        sp = np.array([T[k][0], yh, T[k][2]])
                    off = on_min * KAPAK["bombe"] * float(np.interp(abs(f), [0, 0.34, 0.67, 1.0], [1.0, 0.95, 0.75, 0.25]))
                    kk = dict(i=None, q0=sp.copy(), off=off, w=w, piv=piv.copy(), Rk=Rk.copy(), T=T[k].copy())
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
                    gol = (1.0, 0.985, 0.96)[ri] if not tek_ton else (1.0, 0.97, 0.94)[ri]
                    col = lin(np.array([gol, gol, gol]) * 255); et = "kapak"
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
        kapak_bilgi.append(dict(tek_ton=tek_ton or "", dE=None if dE is None else round(dE, 1),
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
                for t in set(tt.tolist()):
                    kac.update(kt[t].tolist())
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
                    kk["off"] = max(kk["off"] - 0.012, -0.1); kapak_coz(kk); kk["sil"] = True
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
    return dict(jaw_aci=jaw_aci, dar=bool(dar), tavan=bool(tavan), acik_dudak=acik_dudak, acik_cene=acik_cene, boy=boy,
                I=I, ek_P=ek_P, ek_N=ek_N, ek_UV=ek_UV, ek_JW=ek_JW, ek_C=ek_C, ek_tri=ek_tri, pay=pay, jaw_p=jaw_p,
                G=G, K=K, A=A, N=N, ipd=ipd, zc=zc, agiz_yar=agiz_yar, burun_agiz=burun_agiz, kapak=kapak, kapak_bilgi=kapak_bilgi,
                yol=len(yol), yol_ilk=yol_ilk, koyu=dn["ic_V"], ic_yedek=dn["ic_yedek"], dis_var=dis_var, alanlar=alanlar,
                ust_kay=ust_kay, alt_kay=alt_kay, nV=nV, dis_ust=dis_ust, dis_alt=dis_alt, n_tri0=n_tri0, m_P=P), ""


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
    konum = {"Jaw": Y["jaw_p"], "Agiz_R": Y["A"][0], "Agiz_L": Y["A"][2], "Kas_R": Y["K"][0], "Kas_L": Y["K"][1]}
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
    C[nV:] = np.array(Y["ek_C"])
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
    ek_tri[ters] = ek_tri[ters][:, [0, 2, 1]]
    Nn = Nn.copy()
    dis_ = Nn[nV:, 0] > 0
    Nn[nV:][dis_] = -Nn[nV:][dis_]
    I = np.concatenate([Y["I"], ek_tri]).reshape(-1)
    from glb import ekle
    at = pr["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    at["NORMAL"] = ekle(j, b, Nn.astype(np.float32), "VEC3", 5126, 34962)
    at["TEXCOORD_0"] = ekle(j, b, UV.astype(np.float32), "VEC2", 5126, 34962)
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
                               tri0=int(Y["n_tri0"]),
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
    s["kapak_yok_elle"] = kay.get("kapak_yok_elle")
    ok, neden = denetle(s, s3, m)
    Y = None
    tasma = None; ayar = None
    if ok:
        Y, neden = kur(m, s, s3, c, tex)
        ok = Y is not None
    if ok and not kuru:
        # YUZTASMA (DÜZELTME 2) aracın içinde: yazılan GLB çizilip denetlenir; taşan perde/diş üçgenlerinin köşeleri içe
        # (ve dudağa doğru) çekilir, yetmezse perde biçimi kademeli değişir; kapak kendi silüet düzeltmesini kur()'da yapar,
        # yine de taşarsa kapak yok (kırpma kapalı: kötü kırpma hiç olmamasından kötü)
        import tasma_denetim as TD, copy
        gecici = os.path.join(KADRO, "." + ad + ".tasma.glb")
        def yaz_kopya(m_, Y_, yol_):
            m2 = dict(m_); m2["j"] = copy.deepcopy(m_["j"]); m2["b"] = bytearray(m_["b"])
            m2["pr"] = m2["j"]["meshes"][0]["primitives"][0]
            return yaz_glb(m2, Y_, yol_)
        en_iyi = None
        kapak_kapat = False
        for pi in range(len(PERDE_DENE)):
            PERDE.update(PERDE_DENE[pi]); KAPAK.update(KAPAK_DENE[0])
            s["kapak_yok_elle"] = kay.get("kapak_yok_elle") or ("taşma" if kapak_kapat else None)
            m = model(ad)
            Y, neden = kur(m, s, s3, c, tex)
            if Y is None:
                break
            nVy = len(m["P"])
            ekv = {i for i, (t_, _) in enumerate(Y["ek_JW"]) if t_ == "kopya"}
            secim = None
            for it in range(DUZ_IT):
                yaz_kopya(m, Y, gecici)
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
                    for eu, ea in zip(Y["dis_ust"], Y["dis_alt"]):
                        pu_, pa_ = Y["ek_P"][eu], Y["ek_P"][ea]
                        pa_[1] = pa_[1] + 0.2 * (pu_[1] - pa_[1])
                        for q_ in (pu_, pa_):
                            q_[2] = Y["zc"] + (q_[2] - Y["zc"]) * 0.92
                    oynat += 1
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
                 tasma_ayar=ayar, tasma_arac=None if tasma is None else list(tasma))
    if Y["tavan"]:
        print("YUZTOOL UYARI %s çene açısı 0,5 rad tavanında (hedef açıklığa ulaşılamadı)" % ad)
    if not kuru:
        r = yaz_glb(m, Y, os.path.join(KADRO, ad + ".glb"))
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
        for k in ("elle", "yuz_yok_elle", "kapak_yok_elle", "boyali", "dogrulandi"):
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
