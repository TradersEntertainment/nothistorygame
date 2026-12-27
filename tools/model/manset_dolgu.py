#!/usr/bin/env python3
"""manset_dolgu.py <girdi.glb> <cikti.glb> [--yan L_] [--aci -25,50] [--t -0.016,0.022] [--kuru] [--rapor <dosya.npz>]
Bir bilekte modellenmiş bir nesneyi (nihat2 L_: kol saati) bileğin kendi temiz komşularından DOLDURARAK siler.
TOPOLOJİ AYNI KALIR: köşe sayısı/sırası, indeksler, UV, TEXCOORD_1, COLOR_0 (g_deri_yuz_veri nihat2 'ucgen_ek' 144 ve alfa
işareti), kemikler ve animasyonlar değişmez; yalnız konum, normal, bölgedeki ağırlıklar ve dokunun saat bölgesi.
Nihat2 (inceleme15 10a/12/17 yakın kareleri, "bilekte beyaz manşet/saat tırtığı"): L_ bileğin sırtında gümüş kayış + kabarık
kadran (kesit merkezli açılımda açı -15..+40°, bilekten t -0,013..+0,016 birim); manşetin geri kalanı temiz. Önceki yollar:
doku/ağırlık/Taubin (w16) yetmedi; R_ manşetinin aynasına taşıma (w17 manset_ayna) L yeni R'den 1-1,5 cm kısa olduğu için
(etek L t≈-0,010, R t≈+0,002) bandı yırtık/püsküllü yaptı, bükülünce aradan ten göründü (w17 d2v bp_*, 17 1on34).
  1. Çerçeve: bilek eklemi kökenli, ön kol ekseni (Forearm -> Hand), dünya yukarısının eksene dik bileşeni, yan; eksen
     KESİT MERKEZİNE kaydırılır (bilek eklem ekseni nihat2'de kesitin kenarından geçer: eklem çevresi ışın yarım çevrede
     yüze teğet kalıyordu, w17 cizgi). Silindirik (t, açı, r).
  2. Bölgenin iki yan sütunu (açı A ve B; saatin dışında, temiz manşet) eksenden dışa ışınla örneklenir: en dış yüz yarıçapı
     ve rengi t boyunca. Her sütunda iki işaret bulunur: yen eteği (yarıçapın en büyük düşüşü) ve manşet sonu (beyazdan tene).
     Bölgedeki (t, açı) noktası için iki sütun, işaretleri açıya göre doğrusal kayan parçalı doğrusal t eşlemesiyle
     okunup açıya göre karıştırılır (etek ve manşet sonu çift kenar vermez).
  3. Düğüm (dikiş kopyaları birlikte) YALNIZ eksenden dışa doğrultuda taşınır (t ve açı sabit: kayma/katlanma yok).
     Örtülü olmayan düğüm hedef dış yarıçapa gelir; örtülü iç kat (kadranın altındaki manşet/ten) yeni dış yüzün IC_IT
     altına iner, zaten altındaysa yerinde kalır. Bölge kenarında smoothstep rampası.
  4. Ağırlık: düğümler aynı (t, açı) yerinde kalır; parmak dışı pay iki sütunun ağırlığına karışır (kadran köşeleri ön kola
     bağlıydı, el bükülünce kanat gibi kalkıyordu). Parmak payı aynen kalır; parmağa 0,2'den çok bağlı köşe dokunulmaz.
     Yüz yönü dönen (kadranın düzleşen yan duvarı) üçgenin köşelerinde taşıma payı adım adım geri alınır.
  5. Doku: bölge üçgenlerinin her texel'i yeni konumundan aynı karıştırılmış sütun rengini alır (rampada eski renge
     karışır), ada dışı boşluğa 3 px taşırılır; JPEG özgün niceleme tabloları ve alt örneklemesiyle yazılır.
Çıktı denetimi: köşe/üçgen sayısı, indeks, UV, UV2, COLOR_0 birebir; ağırlık toplamı 1; yeniden okunan konum eşit."""
import sys, os, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, JpegImagePlugin
from glb import oku, acc, yaz
from el_onar import yerinde

# Bölge açısı (derece, kesit merkezli; 0 = kolun üstü, + = yan ekseni): nihat2 L kadran -12..+22, kayış +22..+38 ve
# -15'e dek (w17 d2 ac_saat açılımı); yan sütunlar 10° payla temiz manşette.
ACI = (-25.0, 50.0)
# Bölge t aralığı (bilekten ön kol ekseni boyunca, model birimi): kadranın üst kenarı -0,013 (yen eteğinin hemen altı),
# alt kenarı +0,016 (el sırtı teni); 3 mm payla
TBOL = (-0.016, 0.022)
# Kenar rampası: t'de 6 mm (yen kumaşı / el sırtı teni), açıda 5° (sütun değeri zaten özgün yüz)
RAMPA_T = 0.006
RAMPA_ACI = 5.0
# İç kat yeni dış yüzün bu kadar altına iner (model birimi, ~2,8 mm): w17 manset_ayna m7'de 0,001 iç katı dışa deldiriyordu
IC_IT = 0.0015
# Kesit merkezi: bilekten bu t aralığındaki kol köşelerinin sınır kutusu ortası (yen ve manşet; el dışarıda)
MERKEZ_T = (-0.07, 0.012)
KOL_ESIK = 0.2
# Katman: eksenden dışa ışın bandın başka bir yüzüne bu uzaklık içinde çarpıyorsa düğüm ÖRTÜLÜ (w17 manset_ayna ORTU_UZAK)
ORTU_UZAK = 0.1
# Katlanma onarımı: yüz yönü dönen üçgenin köşelerinde alfa bu oranla küçülür, en çok bu kadar tur (w17 d2 n3: kadran
# duvarlarında 3 sıfır alanlı üçgen dönüyordu)
KATLAMA_ADIM = 0.8
KATLAMA_TUR = 30
# Sütun örnekleme adımı (model birimi; texel ~0,4 mm)
SUTUN_ADIM = 0.00025
# İşaret arama aralıkları (t): etek = en büyük yarıçap düşüşü; manşet sonu = etekten 4-22 mm sonra beyazlığın yarıya indiği yer
ETEK_ARA = (-0.02, -0.004)
SON_ARA = (0.004, 0.022)
PARMAK = ["Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc"]
# Parmak payı bundan büyük köşenin ağırlığı değişmez (başparmak kökü; Kavrama.el_bilgi parmak ölçüleri)
PARMAK_ESIK = 0.2


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def cerceve(Bm, ki, y):
    h = Bm[ki[y + "Hand"]][:3, 3].copy(); f = Bm[ki[y + "Forearm"]][:3, 3].copy()
    ax = (h - f) / np.linalg.norm(h - f)
    up = np.array([0.0, 1.0, 0.0]); up -= ax * (up @ ax); up /= np.linalg.norm(up)
    return h, np.array([ax, up, np.cross(ax, up)])


class Yuzey:
    """Kol üçgenleri (yerel çerçeve) ve eksenden dışa ışın sorgusu."""

    def __init__(self, Q, T):
        self.T = T
        self.A, self.B, self.C = Q[T[:, 0]], Q[T[:, 1]], Q[T[:, 2]]

    def isin(self, P, parca=256, haric=None):
        """P'den eksene dik dışa ışın: tüm kesişimlerin (n, m) uzaklık matrisi (kesişmeyen -1) parça parça üretilir."""
        e1 = self.B - self.A; e2 = self.C - self.A
        for s in range(0, len(P), parca):
            p = P[s:s + parca]
            O = p.copy(); O[:, 1:] = 0.0
            d = p - O
            d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]
            pv = np.cross(d[:, None], e2[None])
            det = (e1[None] * pv).sum(2)
            with np.errstate(divide="ignore", invalid="ignore"):
                inv = 1.0 / det
                tv = O[:, None] - self.A[None]
                u = (tv * pv).sum(2) * inv
                qv = np.cross(tv, e1[None])
                v = (d[:, None] * qv).sum(2) * inv
                uz = (e2[None] * qv).sum(2) * inv
            vur = (np.abs(det) > 1e-12) & (u >= 0) & (v >= 0) & (u + v <= 1) & (uz > 0)
            yield s, np.where(vur, uz, -1.0), u, v

    def en_dis(self, P):
        n = len(P); ti = np.full(n, -1); bc = np.zeros((n, 3)); rr = np.zeros(n)
        for s, uz, u, v in self.isin(P):
            m = np.argmax(uz, 1); r = np.arange(len(m))
            ok = uz[r, m] > 0
            ti[s:s + len(m)] = np.where(ok, m, -1)
            bc[s:s + len(m)] = np.c_[1 - u[r, m] - v[r, m], u[r, m], v[r, m]]
            rr[s:s + len(m)] = uz[r, m]
        return ti, bc, rr

    def ortulu(self, P, grp_T, kendi):
        """Nokta dışa ışınla (kendi düğümlerini taşımayan) bir yüze ORTU_UZAK içinde, kendi yarıçapının üstünde çarpıyor mu."""
        out = np.zeros(len(P), bool)
        r0 = np.linalg.norm(P[:, 1:], axis=1)
        for s, uz, u, v in self.isin(P):
            for k in range(uz.shape[0]):
                i = s + k
                kom = np.isin(grp_T, kendi[i]).any(1)
                out[i] = ((uz[k] > r0[i] + 2e-4) & (uz[k] < r0[i] + ORTU_UZAK) & ~kom).any()
        return out


def ornek(px, uv):
    """çift doğrusal örnek (uv: n,2; glTF: v aşağı)"""
    h, w = px.shape[:2]
    x = uv[:, 0] * w - 0.5; y = uv[:, 1] * h - 0.5
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int)
    fx = (x - x0)[:, None]; fy = (y - y0)[:, None]
    def g(yy, xx):
        return px[np.clip(yy, 0, h - 1), np.clip(xx, 0, w - 1)]
    return (g(y0, x0) * (1 - fx) * (1 - fy) + g(y0, x0 + 1) * fx * (1 - fy) + g(y0 + 1, x0) * (1 - fx) * fy
            + g(y0 + 1, x0 + 1) * fx * fy)


def sutun(Y, UV, px, IX, aci, ts, Wd):
    """Açı sütunu: t boyunca en dış yüz yarıçapı, rengi ve (kemik başına yoğun) ağırlığı; kesişimsiz t'ler komşudan
    doldurulur."""
    a = np.radians(aci)
    P = np.stack([ts, np.full_like(ts, np.cos(a)), np.full_like(ts, np.sin(a))], 1) * np.array([1.0, 1e-3, 1e-3])
    ti, bc, rr = Y.en_dis(P)
    ok = ti >= 0
    T = Y.T[np.maximum(ti, 0)]
    c = ornek(px, (bc[:, :, None] * UV[T]).sum(1))
    i = np.arange(len(ts))
    w = (bc[:, :, None] * Wd[T]).sum(1)
    rr = np.interp(i, i[ok], rr[ok]); c = np.stack([np.interp(i, i[ok], c[ok, k]) for k in range(3)], 1)
    w = np.stack([np.interp(i, i[ok], w[ok, k]) for k in range(w.shape[1])], 1)
    return rr, c, w


def isaretler(ts, rr, c):
    """Yen eteği (en büyük yarıçap düşüşü) ve manşet sonu (etekten sonra beyazlığın manşetle ten ortasına indiği t)."""
    dr = np.gradient(rr, ts)
    m = (ts >= ETEK_ARA[0]) & (ts <= ETEK_ARA[1])
    etek = ts[m][np.argmin(dr[m])]
    bey = c.min(1)
    mb = (ts > etek + 0.001) & (ts < etek + 0.004)
    mt = (ts > etek + 0.024) & (ts < etek + 0.030)
    esik = (np.median(bey[mb]) + np.median(bey[mt])) / 2
    ara = (ts >= etek + SON_ARA[0]) & (ts <= etek + SON_ARA[1]) & (bey < esik)
    son = ts[ara][0] if ara.any() else etek + 0.012
    return float(etek), float(son)


def tesle(t, kA, kB):
    """Parçalı doğrusal t eşlemesi: k düğümleri (t_alt, etek, son, t_ust) hedef -> kaynak."""
    return np.interp(t, kA, kB)


def hesapla(j, b, yan="L_", aci=ACI, tbol=TBOL, dokuyu=True):
    pr = j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    V = acc(j, b, at["POSITION"]).astype(float)
    N = acc(j, b, at["NORMAL"]).astype(float)
    UV = acc(j, b, at["TEXCOORD_0"]).astype(float)
    IX = acc(j, b, pr["indices"]).astype(int).reshape(-1, 3)
    J = acc(j, b, at["JOINTS_0"]).astype(int)
    W = acc(j, b, at["WEIGHTS_0"]).astype(float)
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ki = {a: k for k, a in enumerate(ad)}
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    Bm = np.array([np.linalg.inv(m) for m in ibm])
    kem = [ki[a] for a in ad if a.startswith(yan) and ("Forearm" in a or a == yan + "Hand" or any(a.startswith(yan + p) for p in PARMAK))]
    kw = (np.isin(J, kem) * W).sum(1)
    h0, Rm = cerceve(Bm, ki, yan)
    Q = (V - h0) @ Rm.T
    m = (kw > KOL_ESIK) & (Q[:, 0] > MERKEZ_T[0]) & (Q[:, 0] < MERKEZ_T[1])
    c = (Q[m, 1:].min(0) + Q[m, 1:].max(0)) / 2.0
    Q[:, 1:] -= c
    tc = Q[IX].mean(1)[:, 0]
    T = IX[(kw[IX].min(1) > KOL_ESIK) & (tc > -0.1) & (tc < 0.07)]
    Y = Yuzey(Q, T)
    im, _ = doku_oku(j, b)
    px = np.array(im.convert("RGB")).astype(float)
    # yan sütunlar ve işaretler
    ts = np.arange(tbol[0] - RAMPA_T - 0.01, tbol[1] + RAMPA_T + 0.012, SUTUN_ADIM)
    # yoğun ağırlık (köşe x kemik); sütunda parmak payı ele katılır (bilek bandı parmakla bükülmesin)
    nb = len(ad)
    Wd = np.zeros((len(V), nb))
    for k in range(J.shape[1]):
        np.add.at(Wd, (np.arange(len(V)), J[:, k]), W[:, k])
    parmak = [ki[a] for a in ad if a.startswith(yan) and any(a.startswith(yan + p) for p in PARMAK)]
    Wk = Wd.copy()
    Wk[:, ki[yan + "Hand"]] += Wk[:, parmak].sum(1); Wk[:, parmak] = 0.0
    rA, cA, wA = sutun(Y, UV, px, IX, aci[0], ts, Wk)
    rB, cB, wB = sutun(Y, UV, px, IX, aci[1], ts, Wk)
    iA = isaretler(ts, rA, cA); iB = isaretler(ts, rB, cB)
    t_lo, t_hi = ts[0], ts[-1]

    def oku_sutun(t, th, agirlik=False):
        """(t, açı) için iki sütundan işaret hizalı karışım: yarıçap, renk (ve istenirse yoğun ağırlık)"""
        w = np.clip((th - aci[0]) / (aci[1] - aci[0]), 0.0, 1.0)
        et = (1 - w) * iA[0] + w * iB[0]; so = (1 - w) * iA[1] + w * iB[1]
        r = np.zeros(len(t)); cc = np.zeros((len(t), 3)); wd = np.zeros((len(t), nb))
        for (ia, rs, cs, ws, ww) in ((iA, rA, cA, wA, 1 - w), (iB, rB, cB, wB, w)):
            tk = np.empty(len(t))
            for k in range(len(t)):
                tk[k] = np.interp(t[k], [t_lo, et[k], so[k], t_hi], [t_lo, ia[0], ia[1], t_hi])
            r += ww * np.interp(tk, ts, rs)
            cc += ww[:, None] * np.stack([np.interp(tk, ts, cs[:, q]) for q in range(3)], 1)
            if agirlik:
                wd += ww[:, None] * np.stack([np.interp(tk, ts, ws[:, q]) for q in range(nb)], 1)
        return (r, cc, wd) if agirlik else (r, cc)

    def alfa(t, th, rt=RAMPA_T, ra=RAMPA_ACI):
        a_t = np.minimum(smooth((t - (tbol[0] - rt)) / rt), smooth(((tbol[1] + rt) - t) / rt))
        a_a = np.minimum(smooth((th - aci[0]) / ra), smooth((aci[1] - th) / ra))
        return a_t * a_a

    # düğümler (dikiş kopyaları birlikte)
    _, grp = np.unique(np.round(V, 6), axis=0, return_inverse=True)
    grp = grp.ravel(); ng = grp.max() + 1
    Qg = np.zeros((ng, 3)); Qg[grp] = Q
    kwg = np.zeros(ng); np.maximum.at(kwg, grp, kw)
    thg = np.degrees(np.arctan2(Qg[:, 2], Qg[:, 1]))
    a = np.where(kwg > KOL_ESIK, alfa(Qg[:, 0], thg), 0.0)
    gi = np.nonzero(a > 0)[0]
    kendi = [np.array([g]) for g in gi]
    kat = Y.ortulu(Qg[gi], grp[T], kendi)
    r0 = np.linalg.norm(Qg[gi, 1:], axis=1)
    rh, _, wh = oku_sutun(Qg[gi, 0], thg[gi], agirlik=True)
    ag = a[gi].copy()
    # kadranın yan duvarları (radyal, birkaç mm) düzleşince sıfır alanlı kalır; yüz yönü dönen üçgenin köşelerinde taşıma
    # payı adım adım geri alınır (KATLAMA_ADIM); yönler özgünle aynı olunca durur
    gpos0 = np.full(ng, -1); gpos0[gi] = np.arange(len(gi))
    TG = grp[IX[(gpos0[grp[IX]] >= 0).any(1)]]
    f_once = np.cross(Qg[TG[:, 1]] - Qg[TG[:, 0]], Qg[TG[:, 2]] - Qg[TG[:, 0]])
    for _ in range(KATLAMA_TUR):
        r_dis = (1 - ag) * r0 + ag * rh
        r1 = np.where(kat, np.minimum(r0, (1 - ag) * r0 + ag * (rh - IC_IT)), r_dis)
        Qn_g = Qg.copy()
        Qn_g[gi, 1:] *= (r1 / np.maximum(r0, 1e-9))[:, None]
        f_son = np.cross(Qn_g[TG[:, 1]] - Qn_g[TG[:, 0]], Qn_g[TG[:, 2]] - Qn_g[TG[:, 0]])
        don = (f_once * f_son).sum(1) < 0
        if not don.any():
            break
        k = gpos0[np.unique(TG[don])]
        ag[k[k >= 0]] *= KATLAMA_ADIM
    Qn = Qn_g[grp]
    # normal: dış kat düğümünde doldurulmuş yüzeyin normali (yarıçapın t eğiminden: n ∝ (-dr/dt, cos, sin); açıdaki eğim
    # sütun karışımında küçük), örtülü katta özgün normal; alfa ile karışık. Yüz normali ortalaması kadran plakasının ince çift
    # yüzlü katlarında yön değiştiriyordu (köşe normali yüzle ters: 1 -> 3 üçgen).
    Nl = N @ Rm.T
    dt = 0.0005
    rp, _ = oku_sutun(Qg[gi, 0] + dt, thg[gi]); rm_, _ = oku_sutun(Qg[gi, 0] - dt, thg[gi])
    th_r = np.radians(thg[gi])
    nd = np.stack([-(rp - rm_) / (2 * dt), np.cos(th_r), np.sin(th_r)], 1)
    nd /= np.linalg.norm(nd, axis=1, keepdims=True)
    gpos = np.full(ng, -1); gpos[gi] = np.arange(len(gi))
    av = a[grp]
    vi = np.nonzero(av > 0)[0]
    pv_ = gpos[grp[vi]]
    hedef_n = np.where(kat[pv_][:, None], Nl[vi], nd[pv_])
    nn = (1 - av[vi, None]) * Nl[vi] + av[vi, None] * hedef_n
    nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12
    Nn = N.copy(); Nn[vi] = nn @ Rm
    # ağırlık: kayış/kadran köşeleri ön kola bağlıydı (kadranın el sırtına inen ucu ForearmTwist02 0,63-0,70; çevresindeki
    # ten Hand 0,86): el bükülünce kanat gibi kalkıyordu (w17 d2 bp x-40). Bölgede parmak dışı pay sütun ağırlığına karışır;
    # parmak payı aynen kalır, PARMAK_ESIK'i aşan köşe (başparmak kökü) hiç değişmez.
    Jn, Wn = J.copy(), W.copy()
    wdeg = 0
    for i in vi:
        p_ = gpos[grp[i]]
        if Wd[i, parmak].sum() > PARMAK_ESIK:
            continue
        # parmak payı aynen kalır; kalan pay özgün ile sütun (parmaksız) dağılımı arasında karışır
        fp = Wd[i, parmak].sum()
        x = (1 - a[gi][p_]) * Wd[i] + a[gi][p_] * wh[p_] / max(wh[p_].sum(), 1e-9) * (1 - fp)
        x[parmak] = Wd[i, parmak]
        en = np.argsort(-x)[:J.shape[1]]
        ww = x[en]; ww = np.where(ww > 1e-6, ww, 0.0); ww /= ww.sum()
        Jn[i] = np.where(ww > 0, en, 0); Wn[i] = ww
        wdeg += 1
    Qx = Qn.copy(); Qx[:, 1:] += c
    Vn = Qx @ Rm + h0
    # ters üçgen sayımı (bölge üçgenleri): yüz normali köşe normalleriyle ters
    TB = IX[(av[IX] > 0).any(1)]
    def ters(Qa, Na):
        f = np.cross(Qa[TB[:, 1]] - Qa[TB[:, 0]], Qa[TB[:, 2]] - Qa[TB[:, 0]])
        return int(((f * Na[TB].sum(1)).sum(1) < 0).sum())
    rapor = dict(gi=gi, a=ag, kat=kat, dd=r1 - r0, isaret=np.array([iA, iB]), merkez=c,
                 ters=(ters(Q, Nl), ters(Qn, Nn @ Rm.T)), vi=vi)
    rapor["wdeg"] = wdeg
    sonuc = dict(V=Vn, N=Nn, J=Jn, W=Wn, rapor=rapor)
    if dokuyu:
        sonuc["doku"] = doku_doldur(im, px, IX, UV, Qn, av, oku_sutun, alfa)
    return sonuc


def doku_doldur(im, px, IX, UV, Qn, av, oku_sutun, alfa, tasma=3):
    h, w = px.shape[:2]
    kim, bary = kaplama(IX, UV, h, w)
    bolge = av[IX].max(1) > 0
    m = (kim >= 0) & bolge[np.maximum(kim, 0)]
    yy, xx = np.nonzero(m)
    tri = IX[kim[yy, xx]]
    l = bary[yy, xx]
    P = (l[:, :, None] * Qn[tri]).sum(1)
    th = np.degrees(np.arctan2(P[:, 2], P[:, 1]))
    a = alfa(P[:, 0], th)
    sec = a > 0
    _, cc = oku_sutun(P[sec, 0], th[sec])
    yeni = px.copy()
    ys, xs = yy[sec], xx[sec]
    yeni[ys, xs] = (1 - a[sec, None]) * px[ys, xs] + a[sec, None] * cc
    yazili = m.copy()
    for _ in range(tasma):
        bos = (kim < 0) & ~yazili
        top = np.zeros_like(yeni); say = np.zeros((h, w))
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            ky = np.roll(yazili, (dy, dx), (0, 1)); kc = np.roll(yeni, (dy, dx), (0, 1))
            top += kc * ky[..., None]; say += ky
        ek = bos & (say > 0)
        yeni[ek] = top[ek] / say[ek][:, None]
        yazili |= ek
    return dict(px=yeni, texel=int(m.sum()), dolan=int(sec.sum()), tasma=int((yazili & ~m).sum()))


def doku_oku(j, b):
    im = j["images"][j["textures"][j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
    bv = j["bufferViews"][im["bufferView"]]
    o = bv.get("byteOffset", 0)
    return Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]]))), im["bufferView"]


def kaplama(IX, UV, h, w):
    """Her texel'in üçgen kimliği (-1: ada dışı boşluk) ve barisentriği; texel ortası üçgen içindeyse."""
    kim = np.full((h, w), -1, int)
    bary = np.zeros((h, w, 3))
    X = UV[:, 0] * w; Y = UV[:, 1] * h
    for ti, (p, q, r) in enumerate(IX):
        xs = np.array([X[p], X[q], X[r]]); ys = np.array([Y[p], Y[q], Y[r]])
        x0, x1 = int(max(np.floor(xs.min() - 0.5), 0)), int(min(np.ceil(xs.max() + 0.5), w - 1))
        y0, y1 = int(max(np.floor(ys.min() - 0.5), 0)), int(min(np.ceil(ys.max() + 0.5), h - 1))
        if x1 < x0 or y1 < y0:
            continue
        d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
        if abs(d) < 1e-12:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        l0 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / d
        l1 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / d
        l2 = 1 - l0 - l1
        m = (l0 >= -1e-9) & (l1 >= -1e-9) & (l2 >= -1e-9)
        if not m.any():
            continue
        kim[y0:y1 + 1, x0:x1 + 1][m] = ti
        bary[y0:y1 + 1, x0:x1 + 1][m] = np.stack([l0[m], l1[m], l2[m]], 1)
    return kim, bary


def bv_degistir(j, b, bvi, veri):
    """bufferView'ın baytlarını değiştirir; BIN yeniden dizilir (4 bayt hizalı), öbür görünümler aynen taşınır."""
    sira = sorted(range(len(j["bufferViews"])), key=lambda k: j["bufferViews"][k].get("byteOffset", 0))
    yeni = bytearray()
    for k in sira:
        bv = j["bufferViews"][k]
        o = bv.get("byteOffset", 0)
        parca = bytes(veri) if k == bvi else bytes(b[o:o + bv["byteLength"]])
        while len(yeni) % 4:
            yeni.append(0)
        bv["byteOffset"] = len(yeni)
        bv["byteLength"] = len(parca)
        yeni.extend(parca)
    return yeni


def main(argv):
    girdi, cikti = argv[0], argv[1]
    def arg(ad, v):
        return argv[argv.index(ad) + 1] if ad in argv else v
    yan = arg("--yan", "L_")
    aci = tuple(float(x) for x in arg("--aci", "%g,%g" % ACI).split(","))
    tb = tuple(float(x) for x in arg("--t", "%g,%g" % TBOL).split(","))
    kuru = "--kuru" in argv
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    once = {k: acc(j, b, v).copy() for k, v in at.items()}
    once["IX"] = acc(j, b, pr["indices"]).copy()
    s = hesapla(j, b, yan, aci, tb, dokuyu=not kuru)
    r = s["rapor"]
    print("MANSETDOLGU %s dugum=%d tam=%d ortulu=%d kose=%d agirlik_degisen=%d katlanan=%d->%d dr_min=%.4f dr_max=%.4f etek/son A=%.4f/%.4f B=%.4f/%.4f" % (
        yan, len(r["gi"]), int((r["a"] > 0.999).sum()), int(r["kat"].sum()), len(r["vi"]), r["wdeg"], r["ters"][0], r["ters"][1],
        r["dd"].min(), r["dd"].max(), r["isaret"][0, 0], r["isaret"][0, 1], r["isaret"][1, 0], r["isaret"][1, 1]))
    if "--rapor" in argv:
        np.savez(arg("--rapor", ""), **{k: v for k, v in r.items() if k != "ters"}, V=s["V"])
    if kuru:
        return 0
    d = s["doku"]
    print("MANSETDOLGU doku texel=%d dolan=%d tasma=%d" % (d["texel"], d["dolan"], d["tasma"]))
    yerinde(j, b, at["POSITION"], s["V"].astype(np.float32))
    yerinde(j, b, at["NORMAL"], s["N"].astype(np.float32))
    jt = j["accessors"][at["JOINTS_0"]]["componentType"]
    assert j["accessors"][at["WEIGHTS_0"]]["componentType"] == 5126
    yerinde(j, b, at["JOINTS_0"], s["J"].astype(np.uint16 if jt == 5123 else np.uint8))
    yerinde(j, b, at["WEIGHTS_0"], s["W"].astype(np.float32))
    pa = j["accessors"][at["POSITION"]]
    pa["min"] = [float(x) for x in s["V"].min(0)]
    pa["max"] = [float(x) for x in s["V"].max(0)]
    im, bvi = doku_oku(j, b)
    jpg_once = j["bufferViews"][bvi]["byteLength"]
    tampon = io.BytesIO()
    Image.fromarray(np.clip(np.round(d["px"]), 0, 255).astype(np.uint8)).save(
        tampon, "JPEG", qtables=im.quantization, subsampling=JpegImagePlugin.get_sampling(im))
    b = bv_degistir(j, b, bvi, tampon.getvalue())
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    j2, b2 = oku(gecici)
    p2 = j2["meshes"][0]["primitives"][0]
    hata = []
    for k in at:
        x = acc(j2, b2, p2["attributes"][k])
        if k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"):
            if len(x) != len(once[k]):
                hata.append(k + " sayi")
        elif not np.array_equal(x, once[k]):
            hata.append(k + " degisti")
    if not np.array_equal(acc(j2, b2, p2["indices"]), once["IX"]):
        hata.append("indeks")
    if np.abs(acc(j2, b2, p2["attributes"]["POSITION"]).astype(float) - s["V"]).max() > 1e-6:
        hata.append("konum")
    W2 = acc(j2, b2, p2["attributes"]["WEIGHTS_0"]).astype(float)
    if np.abs(W2.sum(1) - 1).max() > 1e-4 or not np.isfinite(W2).all():
        hata.append("agirlik")
    if hata:
        os.remove(gecici)
        print("MANSETDOLGU HATA", hata, "yazilmadi")
        return 2
    os.replace(gecici, cikti)
    print("MANSETDOLGU TAMAM jpg=%d bayt (once %d)" % (len(tampon.getvalue()), jpg_once))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
