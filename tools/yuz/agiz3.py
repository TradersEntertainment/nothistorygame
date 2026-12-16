#!/usr/bin/env python3
"""G33c AĞIZ GEOMETRİSİ (yuz.py kur() bunu çağırır). G31'in ağız içi (kalınlıksız kesik + düz cep + düz diş bandı) yerine:

  - BOYALI DUDAK ÇİZGİSİ (dudak_cizgi): ağız çevresi önden ışın atılarak dokudan okunur (sütun başına renk profili). Kesik
    çizgisi dudaklar arasındaki koyu çizgiye ve boyalı kırmızı alanın ortasına (üst dudak kırmızısı üstte, alt altta)
    oturur. Bıyık/sakal dudağı örtüyorsa kırmızı bulunamaz: kesik koyu çizgide, dudak rengi tenden koyulaştırılmış kırmızı.
  - DUDAK RULOSU (iç yüz): kesik kenarının her sütununda 2 sıra; üst dudakta aşağı-geri, altta yukarı-geri kıvrılır,
    dudak renginde (dudak doku noktası, köşe rengi ile içe doğru koyulaşır), normali kıvrımla döner (yuvarlak okunur).
    Kenar köşesinin ağırlığını aynen kopyalar (dudakla birlikte gider; YUZTEST perde kenarı 254).
  - CEP: rulonun arkasında koyu kırmızıdan çok koyu kahveye yumuşak geçen iki derin sıra ve arka duvar; köşeye doğru
    (1 − |u|^p)^(1/p) ile incelir ve köşede ortak köşelerle kapanır (sivri üçgen yok, badem ucu).
  - DİŞ YAYI: üst diş yayı (önden bakınca kenarlara doğru geriye kaçan, 3 sıra: üst dudak gölgesi, kesici, kesici ucu),
    dişler arası hafif ayrım (sütunlar dönüşümlü), yana doğru koyulaşır; Head'e bağlı. Alt diş yayı (çeneye bağlı) alt
    dudağın arkasında, yalnız geniş açıklıkta görünür. DİL: alt yayın arkasında koyu pembe yumuşak tümsek (çeneye bağlı).
  - Bütün ek köşelerin normali ve üçgen sarımı burada kesinleşir (n_sabit): görünürken bakana ARKA yüz, saklanan normal
    istenen ışık normalinin tersi (oyunda cull kapalı, arka yüzde normal çevrilir; sarim.py gerekçesi).
Birim: ipd (göz arası). Model uzayı: x ön, y yukarı, z yan."""
import os
import numpy as np


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- biçim (ipd)
# G33c A2: rulo 3 sıra ve görünür kalınlıkta (açık ağızda dudağın iç yüzü ≈ 0,03–0,04 ipd şerit: kesik değil dudak)
RULO = [(-0.018, -0.030, 0.60), (-0.048, -0.042, 0.0), (-0.080, -0.026, -0.45)]   # (x, y (üstte; altta ters), normal x)
CEP_DERIN = 0.20          # derin sıranın rulo 2'nin gerisi (ortada)
CEP_YUK = 0.03            # derin sıra dudağın içine (üstte yukarı, altta aşağı)
CEP_DAR = 0.80            # derin sıra yanda daralır (ağız ortasına doğru)
# YUZTASMA kademesi (yuz.py PERDE_DENE sırası): cep derinliği / yan genişliği ve diş yayının geriye kaçışı çarpanı (düz ve
# sığ yüzlerde derin cep 3/4 ve profilde yanaktan / silüetten taşıyordu)
KADEME = [dict(derin=1.0, dar=1.0), dict(derin=0.7, dar=0.85), dict(derin=0.5, dar=0.72), dict(derin=0.35, dar=0.6)]
KD = dict(KADEME[0])
RULO0_GERI = 0.012         # rulonun 0. sırası (kenar kopyası) derinin bu kadar gerisinde (ipd): dinlenmede z çakışması yok
KOSE_P = 2.6              # köşe incelmesi üssü (1 − |u|^p)^(1/p) (rulo/cep boyutu)
# G33c A2: çene payının yan profili (alt dudak kenarının inişi): (1 − u²)^q. q = 0,5 elips (küt uç), 1 kama (sivri);
# 0,62 badem. (KOSE_P = 2,6 süper-elips profili köşenin hemen yanında payı 0,58'e çıkarıyordu: açıklık dik kenarlı kutu)
# A2 (2): p = 3 (ortası düz: dar ağızda alt kenar V/ters üçgen olmasın), q = 0,6 (köşe badem)
CENE_P = 3.0
CENE_Q = 0.6
DIS_YAR = 0.50            # üst diş yayı yarı genişliği (ağız yarı genişliği)
DIS_ON = 0.085            # üst kesicilerin önü: kesik kenarının gerisi
DIS_YAY = 0.30            # yay yanlarda bu kadar geriye kaçar (s = ±1)
DIS_UST = 0.10            # diş üstü (üst dudak altında, gizli)
DIS_UC = 0.095            # kesici ucu kesik çizgisinin altında (açılınca üst dişler görünür; kapalıda alt dudak örter)
ALT_YAR = 0.58
ALT_UC = 0.020            # alt kesici ucu kesiğin altında
ALT_DIP = 0.09
ALT_ON = 0.16
DIL_Y = 0.07
DIL_ON = 0.15

# --- renk (doğrusal çarpan; doku noktası üstüne)
RULO_RENK = [(0.72, 0.56, 0.56), (0.44, 0.26, 0.25), (0.22, 0.11, 0.10)]       # dudak rengi × (sıra 1, 2, 3)
# C (oyun içi çekim): toon ışıkta ağız içi düz siyah delik okunuyordu (çarpan 0,03 → doğrusal ≈ 0,01). Ağız içi köşe
# rengi çarpanı üsle açılır (0,03 → 0,12; 0,3 → 0,49; 0,7 → 0,81): sıra/derinlik sırası korunur, koyu kırmızı-kahve
IC_GAMA = 0.6
# dudak görünmüyorsa (bıyık/sakal ya da boyasız ten) dudak rengi = ten × DUDAK_TON (doğrusal)
DUDAK_TON = (0.80, 0.52, 0.50)
CEP_ON = (0.26, 0.085, 0.075)                             # cep doku noktası (koyu kırmızı) × : derin sıra önü
CEP_DIP = (0.030, 0.012, 0.010)                           # arka duvar: çok koyu kahve
DIS_SRGB = (212, 202, 182)                                # kesici (kirli beyaz)
DIL_RENK = (0.55, 0.26, 0.28)                             # dudak noktası × : koyu pembe


def cene_profil(u):
    """G33c A2: alt dudak kenarı / çene payının yan profili (u = yan konum / ağız yarı genişliği)"""
    u = np.clip(np.abs(np.asarray(u, float)) / 1.02, 0, 1)
    return (1 - u ** CENE_P) ** CENE_Q


def lin(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# ------------------------------------------------------------------------------------------------- ışın (önden, -x)

def isin(P, I, tris, Y, Z):
    """(y, z) sorguları için önden (+x'ten bakan) EN ÖNDEKİ kesişim. Dönüş: x, üçgen (−1 yok), barisentrik (n, 3)."""
    Y = np.asarray(Y, float).ravel(); Z = np.asarray(Z, float).ravel()
    T = I[tris]
    a = P[T[:, 0]]; b = P[T[:, 1]]; c = P[T[:, 2]]
    n = len(Y)
    X = np.full(n, -np.inf); TT = np.full(n, -1, np.int64); BB = np.zeros((n, 3))
    # 2B (y, z)
    ay, az = a[:, 1], a[:, 2]; by_, bz = b[:, 1], b[:, 2]; cy, cz = c[:, 1], c[:, 2]
    den = (by_ - cy) * (az - cz) + (cz - bz) * (ay - cy)
    ok = np.abs(den) > 1e-14
    for s in range(0, n, 256):
        yy = Y[s:s + 256, None]; zz = Z[s:s + 256, None]
        l0 = ((by_ - cy) * (zz - cz) + (cz - bz) * (yy - cy)) / np.where(ok, den, 1)
        l1 = ((cy - ay) * (zz - cz) + (az - cz) * (yy - cy)) / np.where(ok, den, 1)
        l2 = 1 - l0 - l1
        ins = ok & (l0 >= -1e-6) & (l1 >= -1e-6) & (l2 >= -1e-6)
        xx = np.where(ins, l0 * a[:, 0] + l1 * b[:, 0] + l2 * c[:, 0], -np.inf)
        j = np.argmax(xx, 1)
        r = np.arange(len(j))
        v = xx[r, j]
        X[s:s + 256] = v
        hit = np.isfinite(v)
        TT[s:s + 256] = np.where(hit, tris[j], -1)
        BB[s:s + 256] = np.stack([l0[r, j], l1[r, j], l2[r, j]], 1)
    return X, TT, BB


def doku_bilin(f, uv):
    """filtreli doku (H, W, 3), uv (n, 2) → renk (n, 3) çift doğrusal"""
    h, w = f.shape[:2]
    x = (np.asarray(uv)[:, 0] % 1.0) * w - 0.5; y = (np.asarray(uv)[:, 1] % 1.0) * h - 0.5
    x0 = np.clip(np.floor(x).astype(int), 0, w - 1); y0 = np.clip(np.floor(y).astype(int), 0, h - 1)
    x1 = np.clip(x0 + 1, 0, w - 1); y1 = np.clip(y0 + 1, 0, h - 1)
    fx = np.clip(x - x0, 0, 1)[:, None]; fy = np.clip(y - y0, 0, 1)[:, None]
    return (f[y0, x0] * (1 - fx) * (1 - fy) + f[y0, x1] * fx * (1 - fy) + f[y1, x0] * (1 - fx) * fy + f[y1, x1] * fx * fy)


# ------------------------------------------------------------------------------------------------- boyalı dudak çizgisi

def dudak_cizgi(m0, aday_tri, F, A, zm, W, ipd, hedef_y):
    """Dokudan dudak çizgisi. Dönüş dict:
      u (sütunlar), y_kes(u) (kesik), y_ust / y_alt (boyalı kırmızı alanın üst/alt sınırı, yoksa nan), kirmizi (bool),
      dudak_uv, dudak_renk (dudak doku noktası; yoksa ten noktası ve ten=True), guven (koyu çizgi karşıtlığı)."""
    f, sd = F
    us = np.linspace(-0.92, 0.92, 23)
    dy = np.arange(-0.42, 0.36, 0.0075) * ipd
    UU, DY = np.meshgrid(us, dy)                      # (ny, nu)
    ZZ = zm + UU * W
    Y0 = np.array([hedef_y(z) for z in ZZ[0]])[None, :]
    YY = Y0 + DY
    X, T, B = isin(m0["P"], m0["I"], aday_tri, YY.ravel(), ZZ.ravel())
    hit = T >= 0
    I = m0["I"][np.maximum(T, 0)]
    uv = (m0["UV"][I[:, 0]] * B[:, :1] + m0["UV"][I[:, 1]] * B[:, 1:2] + m0["UV"][I[:, 2]] * B[:, 2:3])
    col = doku_bilin(f, uv)
    col[~hit] = np.nan
    col = col.reshape(YY.shape + (3,))
    uvg = uv.reshape(YY.shape + (2,))
    L = 0.3 * col[..., 0] + 0.59 * col[..., 1] + 0.11 * col[..., 2]
    rho = col[..., 0] / (0.5 * (col[..., 1] + col[..., 2]) + 8.0)
    from scipy.ndimage import gaussian_filter1d
    Ls = gaussian_filter1d(np.nan_to_num(L, nan=np.nanmedian(L)), 1.5, axis=0)
    # koyu çizgi: hedef çizgiden ±(0,10 + 0,05 (1 − |u|)) ipd penceresinde en koyu
    y_k = np.zeros(len(us)); guv = np.zeros(len(us))
    # yerel en koyu (dudaklar arası çizgi): pencerede yerel minimumlar; puan = belirginlik − uzaklık cezası (nirengi
    # çizgisinden; burun/bıyık gölgesinin kenarı gibi tek yönlü koyulaşma seçilmesin). Minimum yoksa nirengi çizgisi.
    for j, u in enumerate(us):
        pen = np.abs(dy) <= (0.10 + 0.04 * (1 - abs(u))) * ipd
        idx = np.nonzero(pen)[0]
        en = (0.0, None)
        for i in idx[2:-2]:
            if Ls[i, j] <= Ls[i - 1, j] and Ls[i, j] <= Ls[i + 1, j]:
                pr = min(Ls[max(i - 6, 0):i, j].max(), Ls[i + 1:i + 7, j].max()) - Ls[i, j]
                pu = pr - 120.0 * abs(dy[i]) / ipd
                if pr > 1.5 and (en[1] is None or pu > en[0]):
                    en = (pu, i)
        if en[1] is None:
            y_k[j] = 0.0; guv[j] = 0.0
        else:
            i = en[1]
            y_k[j] = dy[i]
            med = np.median(Ls[idx, j])
            guv[j] = max(med - Ls[i, j], 0.0) / max(med, 1.0) + 0.02
    # sütunlar arası pürüzsüz: δ(u) = (1 − u²)(c0 + c1 u + c2 u²), ağırlık = karşıtlık (köşeler nirengide sabit)
    w_ = np.clip(guv, 0.02, 0.5)
    # biçim (1 − u²)(c0 + c1 u): kabarma ve eğim; M/W biçimi yok (bıyık gölgesi çizgiyi bıyığın içine çekiyordu: Fatih)
    Mx = np.stack([(1 - us ** 2), (1 - us ** 2) * us, 0 * us], 1)
    cf = np.linalg.lstsq(Mx[:, :2] * w_[:, None], y_k * w_, rcond=None)[0]
    cf = np.array([np.clip(cf[0], -0.05 * ipd, 0.05 * ipd), np.clip(cf[1], -0.04 * ipd, 0.04 * ipd), 0.0])
    # boyalı kırmızı: deri (çizgiden > 0,28 ipd) ortancasından belirgin kırmızı
    uzak = np.abs(dy) > 0.28 * ipd
    rho_ten = np.nanmedian(rho[uzak]) if np.isfinite(rho[uzak]).any() else np.nanmedian(rho)
    # sütun başına: kesik çevresindeki (±0,2 ipd) en kırmızı ile deri arasının yarısından kırmızı; fark ≥ 0,025
    kir = np.zeros_like(rho, bool)
    for j in range(len(us)):
        yak = np.abs(dy - (Mx[j] @ cf)) < 0.2 * ipd
        r_ = np.where(yak & np.isfinite(rho[:, j]), rho[:, j], -1)
        tepe = r_.max()
        if tepe - rho_ten >= 0.025:
            kir[:, j] = np.isfinite(rho[:, j]) & (rho[:, j] >= rho_ten + 0.5 * (tepe - rho_ten))
    y_ust = np.full(len(us), np.nan); y_alt = np.full(len(us), np.nan)
    for j in range(len(us)):
        i0 = int(np.argmin(np.abs(dy - (Mx[j] @ cf))))
        a_ = i0
        while a_ + 1 < len(dy) and (kir[a_ + 1, j] or kir[min(a_ + 2, len(dy) - 1), j]):
            a_ += 1
        b_ = i0
        while b_ - 1 >= 0 and (kir[b_ - 1, j] or kir[max(b_ - 2, 0), j]):
            b_ -= 1
        if a_ > i0 or b_ < i0:
            y_ust[j] = dy[a_]; y_alt[j] = dy[b_]
    orta = np.abs(us) < 0.6
    kal_u = y_ust - Mx @ cf; kal_a = Mx @ cf - y_alt
    kirmizi = bool(np.sum(np.isfinite(y_ust[orta]) & (kal_u[orta] > 0.03 * ipd) & (kal_a[orta] > 0.03 * ipd)
                          & (y_ust[orta] - y_alt[orta] < 0.5 * ipd)) >= 0.6 * orta.sum())
    # kesik: koyu çizgi; boyalı kırmızı varsa kırmızı alanın orta %40'ına kırpılır (üst kırmızı üstte, alt altta kalır)
    yk = Mx @ cf
    if kirmizi:
        ok = np.isfinite(y_ust) & np.isfinite(y_alt)
        lo = y_alt + 0.30 * (y_ust - y_alt); hi = y_alt + 0.70 * (y_ust - y_alt)
        hedef = np.where(ok, np.clip(yk, lo, hi), yk)
        cf2 = np.linalg.lstsq(Mx[:, :2], hedef, rcond=None)[0]
        cf = np.array([np.clip(cf2[0], -0.07 * ipd, 0.07 * ipd), np.clip(cf2[1], -0.05 * ipd, 0.05 * ipd), 0.0])
        yk = Mx @ cf
    def sd_at(uv_):
        h_, w_ = sd.shape
        return float(sd[int(np.clip((uv_[1] % 1) * h_, 0, h_ - 1)), int(np.clip((uv_[0] % 1) * w_, 0, w_ - 1))])
    # dudak doku noktası: alt dudak kırmızısının ortası (orta sütunlar), düzgün (sd küçük), en tipik renk
    sec = []
    for j in np.nonzero(np.abs(us) < 0.45)[0]:
        for i in range(len(dy)):
            if kir[i, j] and dy[i] < yk[j] - 0.02 * ipd and dy[i] > (y_alt[j] if np.isfinite(y_alt[j]) else -1) + 0.01 * ipd:
                sec.append((i, j))
    ten = False
    if kirmizi and sec:
        cs = np.array([col[i, j] for i, j in sec])
        med = np.median(cs, 0)
        k = int(np.argmin(np.linalg.norm(cs - med, axis=1) + 3.0 * np.array([sd_at(uvg[i, j]) for i, j in sec])))
        i, j = sec[k]
        d_uv = uvg[i, j]; d_renk = col[i, j]
    else:
        # ten: kesiğin 0,3 ipd altı ve yanı (yanak/çene), en parlak düzgün nokta yerine ortanca
        ten = True
        sec = [(i, j) for j in range(len(us)) for i in range(len(dy)) if dy[i] < yk[j] - 0.25 * ipd and np.isfinite(L[i, j])]
        cs = np.array([col[i, j] for i, j in sec]) if sec else np.array([[180.0, 140.0, 120.0]])
        med = np.median(cs, 0)
        k = int(np.argmin(np.linalg.norm(cs - med, axis=1) + (3.0 * np.array([sd_at(uvg[i, j]) for i, j in sec]) if sec else 0)))
        i, j = sec[k] if sec else (0, 0)
        d_uv = uvg[i, j]; d_renk = col[i, j]
    def y_kes(z):
        u = np.clip((np.asarray(z, float) - zm) / W, -1, 1)
        M_ = np.stack([(1 - u ** 2), (1 - u ** 2) * u, (1 - u ** 2) * u ** 2], -1)
        return np.asarray([hedef_y(zz) for zz in np.atleast_1d(z)]).reshape(np.shape(z)) + M_ @ cf
    return dict(u=us, dy=dy, y_k=yk, y_ust=y_ust, y_alt=y_alt, kirmizi=kirmizi, dudak_uv=np.asarray(d_uv, float),
                dudak_renk=np.asarray(d_renk, float), ten=ten, guven=float(np.median(guv)), y_kes=y_kes, cf=cf,
                hedef_y=hedef_y, kol=col, Y0=Y0)


# ------------------------------------------------------------------------------------------------- ağız içi

def ic_kur(PP, UVP, ust_kay, alt_kay, zm, W, ipd, yeni, ek_tri, arkada, dc, dn, ic_uv, ic_renk, ornek, seviye=0, crgb=None,
           ust_kal=None):
    """PP/NN: taban ağ (kesik ve alt kopyalar dahil). ust_kay / alt_kay: kesik kenarı (aynı sıra, uçlar ortak köşe).
    yeni(p, n_saklanan, uv, jw, renk, etiket) → ek köşe indeksi. ek_tri: ek üçgen listesi (yerinde). arkada(p, pay).
    dc: dudak_cizgi sonucu (dudak doku noktası). dn: doku_nokta (diş noktası). carpan(hedef_srgb_lin, doku): köşe rengi.
    Dönüş: dict(alanlar (rulo, perde, dis, dil), n_sabit (ek köşe listesi), sira bilgisi)."""
    K = len(ust_kay)
    zs = np.array([PP[i][2] for i in ust_kay])
    us = np.clip((zs - zm) / W, -1, 1)
    # A2: rulo/cep köşeye doğru çene payıyla aynı profilde incelir (süper-elips köşede rulo/cebi dudağın dışına taşırıyordu)
    g = cene_profil(us)
    d_uv = dc["dudak_uv"]; d_renk = dc["dudak_renk"]
    d_lin = lin(d_renk)
    if dc["ten"]:
        # dudak görünmüyor (bıyık/sakal): ten rengi koyulaştırılmış kırmızıya
        hedef = d_lin * np.array(DUDAK_TON)
    else:
        hedef = d_lin
    def renk_c(hedef_lin, doku_srgb):
        return np.clip(hedef_lin / np.maximum(lin(doku_srgb), 1e-4), 0, 1)
    rulo_c = [renk_c(hedef * np.array(r), d_renk) for r in RULO_RENK]
    ic_lin = lin(ic_renk)
    cep_dip = np.clip(np.array(CEP_DIP) / np.maximum(ic_lin, 1e-4), 0, 1)
    out = dict(n_sabit=[], sira={})
    istenen = {}      # ek köşe → istenen (ışık) normal

    def ekle(p, n_ist, uv, jw, renk, et):
        n_ist = np.asarray(n_ist, float); n_ist = n_ist / max(np.linalg.norm(n_ist), 1e-9)
        if et in ("perde_kenar", "perde_derin"):
            renk = np.clip(np.asarray(renk, float), 0, 1) ** IC_GAMA
        k = yeni(p, -n_ist, uv, jw, renk, et)
        istenen[k] = n_ist
        out["n_sabit"].append(k)
        return k

    def serit(A_, B_, liste):
        """iki sıra arası üçgenler (uzunluklar farklıysa fermuar); yozlaşan atlanır. Sarım sonra (sarim_duzelt)."""
        na, nb = len(A_), len(B_)
        if na == nb:
            for k in range(na - 1):
                for tri in ((A_[k], B_[k], A_[k + 1]), (A_[k + 1], B_[k], B_[k + 1])):
                    if len(set(tri)) == 3:
                        liste.append(list(tri))
            return
        i = j = 0
        while i < na - 1 or j < nb - 1:
            if j >= nb - 1 or (i < na - 1 and (i + 1) / (na - 1) <= (j + 1) / (nb - 1)):
                tri = (A_[i], B_[j], A_[i + 1]); i += 1
            else:
                tri = (A_[i], B_[j], B_[j + 1]); j += 1
            if len(set(tri)) == 3:
                liste.append(list(tri))

    # --- UV: ağız içinin BÜTÜN köşeleri tek dudak doku noktasında (d_uv), renk köşe rengiyle (hedefe çarpan). Kesik
    # çizgisi Tripo dokusunda çoğu modelde UV adası sınırı (hikmet: kenar köşeleri 7 ayrı adada); sütun başına doku
    # noktası komşu sütunlar arasında atlas boyunca "zebra" çizgileri çiziyordu. Rulonun 0. sırası kenar köşesinin
    # kopyasıdır (aynı yer ve ağırlık; UV d_uv): deri ile rulo arasında doku dikişi değil dudak kenarı.
    def hc(h):
        return np.clip(np.asarray(h, float) / np.maximum(d_lin, 1e-4), 0, 1)
    # A2: sütun başına dudak rengi: kenarın hemen dudak içindeki doku rengi × şablon boyası, en çok `hedef` (dokuda koyu
    # dudak (nihat) varsa rulo da koyu: açık somon rulo dudakla "üst üste iki halka" okunuyordu; bıyık/ak kıl hedefle sınırlı)
    taban_ = {}
    def taban(i, isaret):
        if (i, isaret) in taban_:
            return taban_[(i, isaret)]
        b = hedef
        r_ = ornek(float(PP[i][1] + isaret * 0.025 * ipd), float(PP[i][2])) if ornek else None
        if r_ is not None:
            c_ = lin(r_[1])
            if crgb is not None and i < len(crgb):
                c_ = c_ * crgb[i]
            b = np.minimum(c_ * 1.05, hedef)
        taban_[(i, isaret)] = b
        return b
    satir = {}
    kose = {}
    for uc in (0, K - 1):
        src = ust_kay[uc]
        p0 = PP[src]
        kose[(uc, -1)] = ekle(p0 - np.array([RULO0_GERI * ipd, 0, 0]), (1, 0, 0), d_uv, ("kopya", src), hc(hedef * 0.9), "perde_kenar")
        for r, (dx, dy_, nx) in enumerate(RULO):
            p = arkada(p0 + np.array([dx * 0.45 * ipd, 0, 0]), 0.012)
            kose[(uc, r)] = ekle(p, (1, 0, 0), d_uv, ("kopya", src), hc(hedef * np.array(RULO_RENK[r]) * 0.8), "perde_kenar")
    # rulo 1–2 sütunları: kesik yoğunsa (K > 11) 11 sütuna seyreltilir (köşelerde sık); 0. sıra kesiğin tamamı (fermuar)
    # seviye (YUZTEST üçgen bütçesi ≤ 160; yuz.py artırır): 0 → 11 rulo sütunu, 1 → 9, 2 → 7
    ksut = (11, 9, 7)[min(seviye, 2)]
    if K > ksut:
        hedef_u = np.cos(np.linspace(0, np.pi, ksut)) * np.sign(us[0] - us[-1] if us[0] != us[-1] else 1)
        sut = sorted(set([0, K - 1] + [int(np.argmin(np.abs(us - h))) for h in hedef_u]))
    else:
        sut = list(range(K))
    for yan, kay, isaret in (("u", ust_kay, 1.0), ("l", alt_kay, -1.0)):
        s0 = [kose[(0, -1)]]
        for k in range(1, K - 1):
            s0.append(ekle(PP[kay[k]] - np.array([RULO0_GERI * ipd, 0, 0]), (0.8, -0.6 * isaret, 0.0), d_uv, ("kopya", kay[k]), hc(taban(kay[k], isaret)), "perde_kenar"))
        s0.append(kose[(K - 1, -1)])
        sira = [s0]
        for r, (dx, dy_, nx) in enumerate(RULO):
            s_ = [kose[(0, r)]]
            for k in sut[1:-1]:
                src = kay[k]
                e = PP[src]
                gk = 0.35 + 0.65 * g[k]
                p = e + np.array([dx * gk * ipd, isaret * dy_ * g[k] * ipd, 0])
                p = arkada(p, 0.012 + 0.008 * r)
                n_ist = np.array([nx, -isaret, 0.0])
                s_.append(ekle(p, n_ist, d_uv, ("kopya", src), hc(taban(src, isaret) * np.array(RULO_RENK[r])), "perde_kenar"))
            s_.append(kose[(K - 1, r)])
            sira.append(s_)
        satir[yan] = sira
    # --- cep: üst ve alt rulo 2 ortak bir DERİN sıraya iner (ağırlık üst/alt yarı yarıya: açılınca V biçimli derin
    # boşluk, önden koyu kırmızıdan çok koyu kahveye). Sütun sayısı azaltılır (fermuar), uçlar köşe ortak köşesi.
    # UV: o sütunun üst ve alt rulo UV'lerinin ortası (dudak çizgisi); renk çok koyu kahve
    nd = max(4 if seviye >= 2 else 5, (min(K, ksut) + 1) // 2)
    nr_ = len(RULO) - 1
    derin = [kose[(0, nr_)]]
    for i_, s in enumerate(np.linspace(-1, 1, nd)[1:-1]):
        z = zm + s * W * CEP_DAR * KD["dar"]
        k = int(np.argmin(np.abs(us - s)))
        e_u = PP[ust_kay[k]]; e_l = PP[alt_kay[k]]
        gk = float(cene_profil(s))
        p = 0.5 * (e_u + e_l) + np.array([(RULO[-1][0] - CEP_DERIN * KD["derin"] * gk) * ipd, 0, 0])
        p[2] = z
        p = arkada(p, 0.04)
        derin.append(ekle(p, (1, 0, 0), d_uv, ("karisim", (ust_kay[k], alt_kay[k], 0.5)),
                          hc(np.array(CEP_DIP) * (1.0 + 0.8 * (1 - gk))), "perde_derin"))
    derin.append(kose[(K - 1, nr_)])
    t_rulo0 = len(ek_tri)
    for yan in ("u", "l"):
        sr = satir[yan]
        for a_, b_ in zip(sr[:-1], sr[1:]):
            serit(a_, b_, ek_tri)
    t_rulo1 = len(ek_tri)
    for yan in ("u", "l"):
        serit(satir[yan][-1], derin, ek_tri)
    t_cep1 = len(ek_tri)
    # --- dil (Jaw): alt yayın arkasında yumuşak tümsek, 4 sütun × 2 sıra
    t_dil0 = len(ek_tri)
    x_on_a = float(np.max([PP[i][0] for i in alt_kay[K // 2 - 1:K // 2 + 2]])) - ALT_ON * ipd
    y_kes = dc["y_kes"]
    dil_on = []; dil_arka = []
    dil_c = hc(hedef * np.array(DIL_RENK))
    for s in np.linspace(-1, 1, 4 if seviye < 2 else 3):
        z = zm + s * 0.45 * W
        yk = float(y_kes(z))
        h = (1 - s * s) ** 0.5
        p1 = arkada(np.array([x_on_a - 0.05 * ipd - 0.05 * s * s * ipd, yk - (DIL_Y + 0.03 * (1 - h)) * ipd, z]), 0.04)
        p2 = arkada(np.array([x_on_a - DIL_ON * ipd, yk - (DIL_Y - 0.02 * h) * ipd, z]), 0.04)
        dil_on.append(ekle(p1, (0.5, 1.0, 0.3 * s), d_uv, ("jaw", 1.0), dil_c * (0.75 + 0.25 * h), "perde_derin"))
        dil_arka.append(ekle(p2, (0.2, 1.0, 0.3 * s), d_uv, ("jaw", 1.0), dil_c * 0.55, "perde_derin"))
    serit(dil_on, dil_arka, ek_tri)
    t_dil1 = len(ek_tri)
    # --- üst diş yayı (Head), 7 sütun × 3 sıra: üst (dudak gölgesi), kesici, kesici ucu
    t_dis0 = len(ek_tri)
    y_kes = dc["y_kes"]
    ust_d = []; uc_d = []
    x_on = float(np.max([PP[i][0] for i in ust_kay[K // 2 - 1:K // 2 + 2]])) - DIS_ON * ipd
    dis_uv = dn.get("dis_uv")
    dis_renk = dn.get("dis_renk")
    if dis_uv is None:
        dis_uv = d_uv; dis_renk = d_renk
    dis_lin = lin(DIS_SRGB)
    # A2: 11 sütun × 3 sıra (üst: dudak gölgesi, orta, kesici ucu); dişler arası hafif (0,72) ayrım; yana koyulaşır
    nsd = 11 if seviye < 2 else 7
    orta_d = []
    for i_, s in enumerate(np.linspace(-1, 1, nsd)):
        z = zm + s * DIS_YAR * W
        yk = float(y_kes(z))
        x = x_on - DIS_YAY * KD["derin"] * s * s * ipd
        ara = (i_ % 2 == 1)
        ayrim = 0.72 if ara else 1.0
        yan_k = 1.0 - 0.65 * s * s
        n_ist = np.array([1.0, -0.1, 0.9 * s])
        uc_y = yk - DIS_UC * ipd * (1 - 0.35 * s * s) + (0.010 * ipd if ara else 0.0)
        # diş üstü üst dudağın içinde kalır (burnu ağza yakın modelde 0,10 ipd burun altına çıkıp görünüyordu)
        ust_y = yk + (DIS_UST * ipd if ust_kal is None else min(DIS_UST * ipd, 0.6 * ust_kal))
        for sira_, (yy, kk) in enumerate(((ust_y, 0.22), (0.5 * (yk + uc_y), 0.72), (uc_y, 0.92))):
            p = arkada(np.array([x - (0.015 * ipd if sira_ == 0 else 0), yy, z]), 0.03)
            c_ = np.clip(dis_lin * kk * ayrim * yan_k / np.maximum(lin(dis_renk), 1e-4), 0, 1)
            k_ = ekle(p, n_ist, dis_uv, ("bas", 0), c_, "dis")
            (ust_d, orta_d, uc_d)[sira_].append(k_)
    serit(ust_d, orta_d, ek_tri)
    serit(orta_d, uc_d, ek_tri)
    # --- alt diş yayı (Jaw), 5 sütun × 2 sıra
    alt_ust = []; alt_dip = []
    x_on_a = float(np.max([PP[i][0] for i in alt_kay[K // 2 - 1:K // 2 + 2]])) - ALT_ON * ipd
    for i_, s in enumerate(np.linspace(-1, 1, 5 if seviye < 2 else 4)):
        z = zm + s * ALT_YAR * W
        yk = float(y_kes(z))
        x = x_on_a - DIS_YAY * KD["derin"] * 0.9 * s * s * ipd
        ayrim = 0.80 if (i_ % 2 == 1) else 1.0
        yan_k = 1.0 - 0.6 * s * s
        n_ist = np.array([1.0, 0.25, 0.9 * s])
        for sira_, (yy, kk) in enumerate(((yk - ALT_UC * ipd, 0.78), (yk - ALT_DIP * ipd, 0.28))):
            p = arkada(np.array([x, yy, z]), 0.03)
            c_ = np.clip(dis_lin * kk * ayrim * yan_k / np.maximum(lin(dis_renk), 1e-4), 0, 1)
            k_ = ekle(p, n_ist, dis_uv, ("jaw", float(cene_profil(s * ALT_YAR))), c_, "dis")
            (alt_ust, alt_dip)[sira_].append(k_)
    serit(alt_ust, alt_dip, ek_tri)
    t_dis1 = len(ek_tri)
    out["alanlar"] = dict(rulo=(t_rulo0, t_rulo1), perde=(t_rulo0, t_dil1), dis=(t_dis0, t_dis1), dil=(t_dil0, t_dil1))
    out["istenen"] = istenen
    out["satir"] = satir
    out["dis_ust"] = ust_d; out["dis_orta"] = orta_d; out["dis_alt"] = uc_d
    return out


def sarim_duzelt(P, ek_tri, nV, istenen, PP_base_n, t0, t1):
    """ek üçgenleri (t0..t1) istenen normale göre ARKA yüz yapacak biçimde çevirir (yerinde)."""
    for t in range(t0, t1):
        a, b, c = ek_tri[t]
        pa, pb, pc = P[a], P[b], P[c]
        nr = np.cross(pb - pa, pc - pa)
        ni = np.zeros(3)
        for v in (a, b, c):
            if v in istenen:
                ni += istenen[v]
            elif v < len(PP_base_n):
                ni += PP_base_n[v]
        if np.dot(nr, ni) > 0:
            ek_tri[t] = [a, c, b]


# ------------------------------------------------------------------------------------------------- yeniden örme

def adalar(I, nV):
    """üçgen başına UV adası (köşe indeksleriyle bağlı bileşen: Tripo GLB'de ada sınırında köşeler ikilenir)"""
    par = np.arange(nV)
    def bul(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for a, b, c in I:
        ra, rb, rc = bul(a), bul(b), bul(c)
        if ra != rb:
            par[rb] = ra
        rc = bul(c); ra = bul(a)
        if ra != rc:
            par[rc] = ra
    kok = np.array([bul(x) for x in range(nV)])
    return kok[I[:, 0]], kok


def bary2(p, q):
    """p: (3, 3) üçgen; q: (y, z) → barisentrik (önden izdüşüm, sınırsız)"""
    a, b, c = p[0, 1:], p[1, 1:], p[2, 1:]
    v0 = b - a; v1 = c - a; v2 = np.asarray(q, float) - a
    d00 = v0 @ v0; d01 = v0 @ v1; d11 = v1 @ v1; d20 = v2 @ v0; d21 = v2 @ v1
    den = d00 * d11 - d01 * d01
    if abs(den) < 1e-18:
        return np.array([1.0, 0, 0])
    v = (d11 * d20 - d01 * d21) / den; w = (d00 * d21 - d01 * d20) / den
    return np.array([1 - v - w, v, w])


def yeniden_or(m, kimlik, aday_tri, y_kes, zR, zL, zm, W, ipd, K=11, sablon=None):
    """Kesik çizgisi boyunca ağı yeniden örer (yerinde: m["P","N","UV","J","W","I"], dönüşte yeni kimlik).
    sablon None: YEREL (ii) — çizginin geçtiği üçgenler (ince şerit) kaldırılır; kesik çizgisi K köşeyle (köşelerde sık)
      boyalı çizginin tam üstüne konur, şerit kenarına fermuarla örülür.
    sablon dict(t_u, t_d) (z → üst/alt dudak kırmızı kalınlığı): ŞABLON (i) — bütün dudak bölgesi kaldırılır, yerine
      kanonik dudak halkası (kesik, dudak ortası ve dudak sınırı sıraları; K sütun) konup bölge kenarına örülür.
    UV: her yeni üçgenin adası ağırlık merkezinin altındaki özgün üçgenin adası; başka adadaki köşe o ada için kopyalanır
    (aynı yer ve ağırlık, UV o üçgenin afin eşlemesinden). Dönüş dict(ust, alt, alt_ids, kimlik, kaldirilan, eklenen)."""
    P = m["P"]; I = m["I"]
    nV0 = len(P)
    isl_t, _ = adalar(I, nV0)
    v_ada = np.full(nV0, -1, np.int64)
    v_ada[I[:, 0]] = isl_t; v_ada[I[:, 1]] = isl_t; v_ada[I[:, 2]] = isl_t
    def yk(z):
        z = np.clip(z, min(zL, zR), max(zL, zR))
        return float(y_kes(z))
    # 1. kaldırılacak bölge
    zs = np.linspace(zm + 1.1 * (zR - zm), zm + 1.1 * (zL - zm), 90)
    Ys = [yk(z) for z in zs]; Zs = list(zs)
    if sablon is not None:
        fm = max(sablon.get("satir", (0.5, 1.0)))
        for f in (0.35 * fm, 0.7 * fm, 1.05 * fm, 1.3 * fm):
            for z in zs:
                Ys.append(yk(z) + f * sablon["t_u"](z)); Zs.append(z)
                Ys.append(yk(z) - f * sablon["t_d"](z)); Zs.append(z)
    X, T, _ = isin(P, I, aday_tri, Ys, Zs)
    H = set(T[T >= 0].tolist())
    if not H:
        return None, "yeniden: çizgi yüzeyde değil"
    TK = kimlik[I]
    # A2: bölge sınırındaki köşe şablon bandının (dış sıra 1,0 kalınlık) İÇİNDE kalmasın (zincir dış sıranın içine
    # düşünce kulak kırpma tutmuyordu): bandın 1,12'si içindeki köşelerin üçgenleri de bölgeye
    if sablon is not None:
        v_t0 = {}
        for t in aday_tri:
            for k_ in TK[t]:
                v_t0.setdefault(int(k_), []).append(int(t))
        temsil0 = {}
        for i, k in enumerate(kimlik):
            temsil0.setdefault(int(k), i)
        zlo, zhi = min(zL, zR), max(zL, zR)
        def icerde(k_):
            p_ = P[temsil0[k_]]
            if not (zlo - 0.02 * ipd <= p_[2] <= zhi + 0.02 * ipd):
                return False
            z_ = float(np.clip(p_[2], zlo, zhi)); dy_ = p_[1] - yk(z_)
            return -1.12 * fm * sablon["t_d"](z_) < dy_ < 1.12 * fm * sablon["t_u"](z_)
        for _ in range(6):
            ken_ = {}
            for t in H:
                a, b, c = TK[t]
                for e in ((a, b), (b, c), (c, a)):
                    k = (min(e), max(e)); ken_[k] = ken_.get(k, 0) + 1
            snr = {int(x) for k, v in ken_.items() if v == 1 for x in k}
            ek_ = set()
            for k_ in snr:
                if icerde(k_):
                    ek_.update(v_t0.get(k_, []))
            ek_ -= H
            if not ek_:
                break
            H |= ek_
    # A2: dolgu tutmazsa (kulak kırpma: zincir önden izdüşümde kendini kesiyor) bölge halka halka büyür (çağıran yineler)
    aday_s = set(int(t) for t in aday_tri)
    for _ in range(int(sablon.get("buyut", 0)) if sablon else 0):
        kk_ = set(int(k) for t in H for k in TK[t])
        H |= {int(t) for t in aday_s if t not in H and any(int(k) in kk_ for k in TK[t])}
    def sinir(H):
        ken = {}
        for t in H:
            a, b, c = TK[t]
            for e in ((a, b), (b, c), (c, a)):
                k = (min(e), max(e))
                ken[k] = ken.get(k, 0) + 1
        sn = [k for k, v in ken.items() if v == 1]
        kom = {}
        for a, b in sn:
            kom.setdefault(a, []).append(b); kom.setdefault(b, []).append(a)
        if any(len(v) != 2 for v in kom.values()):
            return None
        bas = sn[0][0]; dongu = [bas]; onceki = None; cur = bas
        while True:
            nx = [x for x in kom[cur] if x != onceki]
            nxt = nx[0]
            if nxt == bas:
                break
            dongu.append(nxt); onceki, cur = cur, nxt
            if len(dongu) > len(kom):
                return None
        return dongu if len(dongu) == len(kom) else None
    # kenar komşuluğu (büyütme)
    ken_t = {}
    for t in range(len(I)):
        a, b, c = TK[t]
        for e in ((a, b), (b, c), (c, a)):
            ken_t.setdefault((min(e), max(e)), []).append(t)
    temsil = {}
    for i, k in enumerate(kimlik):
        temsil.setdefault(k, i)
    # bölge tek halkalı bir disk olana dek büyür: sınır derecesi 2 olmayan (sıkışma) köşelerin ve küçük iç halkaların
    # (bölge içinde kalmış üçgen adacıkları) çevresindeki üçgenler eklenir
    v_t = {}
    for t in range(len(I)):
        for k_ in TK[t]:
            v_t.setdefault(int(k_), []).append(t)
    dongu = None
    for _ in range(10):
        ken = {}
        for t in H:
            a, b, c = TK[t]
            for e in ((a, b), (b, c), (c, a)):
                k = (min(e), max(e))
                ken[k] = ken.get(k, 0) + 1
        sn = [k for k, v in ken.items() if v == 1]
        der = {}
        for a, b in sn:
            der[a] = der.get(a, 0) + 1; der[b] = der.get(b, 0) + 1
        kotu = [v for v, d in der.items() if d != 2]
        if kotu:
            for v in kotu:
                H.update(v_t.get(int(v), []))
            continue
        # halkalar
        kom = {}
        for a, b in sn:
            kom.setdefault(a, []).append(b); kom.setdefault(b, []).append(a)
        gor = set(); halkalar = []
        for v0 in kom:
            if v0 in gor:
                continue
            h_ = [v0]; gor.add(v0); onceki = None; cur = v0
            while True:
                nx = [x for x in kom[cur] if x != onceki][0]
                if nx == v0:
                    break
                h_.append(nx); gor.add(nx); onceki, cur = cur, nx
            halkalar.append(h_)
        if len(halkalar) == 1:
            dongu = halkalar[0]
            break
        halkalar.sort(key=len)
        for h_ in halkalar[:-1]:
            for v in h_:
                H.update(v_t.get(int(v), []))
    if dongu is None:
        return None, "yeniden: bölge sınırı tek halka değil"
    # 2. zincirler: halkanın en sağ (z büyük, zR yanı) ve en sol ucu; üst / alt zincir
    yon = 1.0 if zR > zL else -1.0
    zd = np.array([P[temsil[k]][2] for k in dongu]) * yon
    iR = int(np.argmax(zd)); iL = int(np.argmin(zd))
    n = len(dongu)
    c1 = [dongu[(iR + i) % n] for i in range(((iL - iR) % n) + 1)]
    c2 = [dongu[(iR - i) % n] for i in range(((iR - iL) % n) + 1)]
    y1 = np.mean([P[temsil[k]][1] - yk(P[temsil[k]][2]) for k in c1[1:-1]]) if len(c1) > 2 else 0
    y2 = np.mean([P[temsil[k]][1] - yk(P[temsil[k]][2]) for k in c2[1:-1]]) if len(c2) > 2 else 0
    ust_z, alt_z = (c1, c2) if y1 > y2 else (c2, c1)
    # zincir köşeleri: özgün indeks (bölge dışında kalan bir üçgenin köşesi tercih: adası belli)
    kalan = np.ones(len(I), bool); kalan[list(H)] = False
    kul = {}
    for t in np.nonzero(kalan)[0]:
        for v in I[t]:
            kul.setdefault(kimlik[v], []).append(v)
    def zincir_ind(z):
        return [kul.get(k, [temsil[k]]) for k in z]       # aday indeksler (ada seçimi üçgende)
    U_ = zincir_ind(ust_z); L_ = zincir_ind(alt_z)
    # 3. yeni köşeler
    Pn = []; Nn = []; UVn = []; Jn = []; Wn = []; adan = []; kimn = []
    kim_son = [int(kimlik.max()) + 1]
    Iorj = I.copy()
    def yeni_kose(y, z, kim=None):
        X_, T_, B_ = isin(P, Iorj, aday_tri, [y], [z])
        if T_[0] < 0:
            X_, T_, B_ = isin(P, Iorj, np.arange(len(Iorj)), [y], [z])
            if T_[0] < 0:
                raise RuntimeError("yeniden: yüzey yok")
        t = int(T_[0]); b = np.clip(B_[0], 0, None); b = b / b.sum()
        v = Iorj[t]
        p = np.array([X_[0], y, z])
        nn = b @ m["N"][v]; nn = nn / max(np.linalg.norm(nn), 1e-9)
        uv = b @ m["UV"][v]
        d = {}
        for vi, bb in zip(v, b):
            for jj, ww in zip(m["J"][vi], m["W"][vi]):
                if ww > 0:
                    d[int(jj)] = d.get(int(jj), 0.0) + bb * ww
        sr = sorted(d.items(), key=lambda q: -q[1])[:4]
        tw = sum(q[1] for q in sr)
        Pn.append(p); Nn.append(nn); UVn.append(uv)
        Jn.append([q[0] for q in sr] + [0] * (4 - len(sr))); Wn.append([q[1] / tw for q in sr] + [0.0] * (4 - len(sr)))
        adan.append(int(isl_t[t]))
        if kim is None:
            kim = kim_son[0]; kim_son[0] += 1
        kimn.append(kim)
        return nV0 + len(Pn) - 1
    us = np.cos(np.linspace(0, np.pi, K))         # +1 (zR köşesi) → −1 (zL köşesi); köşelerde sık
    zk = zm + us * (zR - zm) * np.where(us >= 0, 1.0, 1.0)
    zk = np.where(us >= 0, zm + us * (zR - zm), zm - us * (zL - zm))
    C = [yeni_kose(yk(z), z) for z in zk]
    # alt kopyalar (uçlar ortak): yer ve ağırlık aynı, UV alt dudak tarafının adasından
    Cl = [C[0]]
    for k in range(1, K - 1):
        z = zk[k]
        i0 = C[k] - nV0
        tmp = yeni_kose(yk(z) - 0.004 * ipd, z, kim=kimn[i0])
        j0 = tmp - nV0
        Pn[j0] = Pn[i0].copy(); Nn[j0] = Nn[i0].copy(); Jn[j0] = list(Jn[i0]); Wn[j0] = list(Wn[i0])
        Cl.append(tmp)
    Cl.append(C[-1])
    sira_u = [C]; sira_l = [Cl]
    if sablon is not None:
        # G33c A2: dudak sıraları (kesikten dudak sınırına kalınlık oranı); yoğun sütun (K) ile açıklık kenarı eğri okunur
        for f in sablon.get("satir", (0.5, 1.0)):
            sira_u.append([C[0]] + [yeni_kose(yk(zk[k]) + f * sablon["t_u"](zk[k]), zk[k]) for k in range(1, K - 1)] + [C[-1]])
            sira_l.append([C[0]] + [yeni_kose(yk(zk[k]) - f * sablon["t_d"](zk[k]), zk[k]) for k in range(1, K - 1)] + [C[-1]])
    # 4. üçgenler (köşe başvurusu: int = tek indeks; list = aday indeksler (zincir))
    yeni_t = []
    def serit(A_, B_):
        for k in range(len(A_) - 1):
            for tri in ((A_[k], B_[k], A_[k + 1]), (A_[k + 1], B_[k], B_[k + 1])):
                yeni_t.append(tri)
    def fermuar(A_, Z_):
        """A_: köşe indeksleri (z sırasıyla), Z_: zincir (aday listeleri); ikisi de zR → zL"""
        zA = [Pn[a - nV0][2] * yon if a >= nV0 else P[a][2] * yon for a in A_]
        zZ = [P[z[0]][2] * yon for z in Z_]
        i = j = 0
        while i < len(A_) - 1 or j < len(Z_) - 1:
            if j >= len(Z_) - 1 or (i < len(A_) - 1 and zA[i + 1] >= zZ[j + 1]):
                yeni_t.append((A_[i], Z_[j], A_[i + 1])); i += 1
            else:
                yeni_t.append((A_[i], Z_[j], Z_[j + 1])); j += 1
    def P_(v):
        return Pn[v - nV0] if v >= nV0 else P[v]

    def kulak(A_, Z_):
        """dış sıra (A_, zR → zL) ile zincir (Z_, zR → zL) arasındaki çokgen önden (z, y) izdüşümünde kulak kırpmayla
        üçgenlenir (zincir z'de tekdüze olmayabilir: fermuar orada boşluk/üst üste üçgen bırakıyordu)"""
        pol = list(A_) + list(Z_[::-1])
        def xy(r):
            p_ = P_(r[0]) if isinstance(r, list) else P_(r)
            return np.array([p_[2] * yon, p_[1]])
        Q = [xy(r) for r in pol]
        # yinelenen uçlar (A_ uçları zincir uçlarıyla aynı yerde olabilir) — aynı köşe iki kez olmasın
        alan = 0.0
        for i in range(len(Q)):
            j = (i + 1) % len(Q)
            alan += Q[i][0] * Q[j][1] - Q[j][0] * Q[i][1]
        sgn = 1.0 if alan > 0 else -1.0
        idx = list(range(len(pol)))
        def cap(o, a, b):
            return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
        guv = 0
        while len(idx) > 3 and guv < 4 * len(pol) * len(pol):
            guv += 1
            n_ = len(idx)
            bul_ = False
            en = None
            for ii in range(n_):
                i0, i1, i2 = idx[ii - 1], idx[ii], idx[(ii + 1) % n_]
                a, b, c = Q[i0], Q[i1], Q[i2]
                cr = cap(a, b, c) * sgn
                if cr <= 1e-14:
                    continue
                ic = False
                for jj in idx:
                    if jj in (i0, i1, i2):
                        continue
                    p_ = Q[jj]
                    if cap(a, b, p_) * sgn >= 0 and cap(b, c, p_) * sgn >= 0 and cap(c, a, p_) * sgn >= 0:
                        ic = True; break
                if ic:
                    continue
                # en iyi kulak: en küçük en-boy bozukluğu (ince üçgen yerine dolgun)
                L_ = max(np.linalg.norm(a - b), np.linalg.norm(b - c), np.linalg.norm(c - a))
                q_ = cr / max(L_ * L_, 1e-18)
                if en is None or q_ > en[0]:
                    en = (q_, ii)
            if en is None:
                return False
            ii = en[1]
            i0, i1, i2 = idx[ii - 1], idx[ii], idx[(ii + 1) % n_]
            yeni_t.append((pol[i0], pol[i1], pol[i2]))
            idx.pop(ii)
        if len(idx) == 3:
            yeni_t.append(tuple(pol[i] for i in idx))
        return True
    for sr in (sira_u, sira_l):
        for a_, b_ in zip(sr[:-1], sr[1:]):
            serit(a_, b_)
    # dış sıra → bölge kenarı: kulak kırpma
    ku_ = kulak(sira_u[-1], U_); kl_ = kulak(sira_l[-1], L_)
    if os.environ.get("YUZ_DBG"):
        print("KULAKDBG ust=%s alt=%s Uz=%s Lz=%s" % (ku_, kl_, [round(float(P_(r[0])[2] / ipd), 3) for r in U_],
                                                    [round(float(P_(r[0])[2] / ipd), 3) for r in L_]))
    if not (ku_ and kl_):
        return None, "yeniden: dolgu üçgenlenemedi"
    # 5. ada düzeltmesi ve sarım
    kopya = {}
    def P_(v):
        return Pn[v - nV0] if v >= nV0 else P[v]
    def ada(v):
        return adan[v - nV0] if v >= nV0 else int(v_ada[v])
    def ada_kopya(v, a_, t_ref):
        key = (v, a_)
        if key in kopya:
            return kopya[key]
        p = P_(v)
        tv = Iorj[t_ref]
        b = bary2(P[tv], p[1:])
        if b.min() < -2.0:
            # A2: ada dışına taşan doğrusal uzatma dokunun başka bölgesine kayıyordu (fatih: yeşil/sarı üçgenler). O ADANIN
            # (önden) en çok içinde kalan yakın üçgeni; barisentrik kırpılır (doku adanın içinde kalır)
            cand = np.nonzero(isl_t == a_)[0]
            cm = P[Iorj[cand]].mean(1)
            yak = cand[np.argsort(np.linalg.norm(cm[:, 1:] - p[1:], axis=1))[:24]]
            en_ = None
            for t2 in yak:
                b2 = bary2(P[Iorj[t2]], p[1:])
                if en_ is None or b2.min() > en_[0]:
                    en_ = (b2.min(), int(t2), b2)
            tv = Iorj[en_[1]]; b = np.clip(en_[2], 0, None); b = b / max(b.sum(), 1e-12)
        uv = b @ m["UV"][tv]
        # A2: doğrusal uzatma adanın UV kutusunda kalır (fatih: atlas kenarında u > 1 sarıp dokunun öbür ucunu çiziyordu)
        if a_ not in ada_kutu:
            uvs_ = m["UV"][Iorj[isl_t == a_]].reshape(-1, 2)
            ada_kutu[a_] = (uvs_.min(0), uvs_.max(0))
        uv = np.clip(uv, ada_kutu[a_][0], ada_kutu[a_][1])
        src = v - nV0
        if v >= nV0:
            Pn.append(Pn[src].copy()); Nn.append(Nn[src].copy()); Jn.append(list(Jn[src])); Wn.append(list(Wn[src])); kimn.append(kimn[src])
        else:
            Pn.append(P[v].copy()); Nn.append(m["N"][v].copy()); Jn.append(list(m["J"][v])); Wn.append(list(m["W"][v])); kimn.append(int(kimlik[v]))
        UVn.append(uv); adan.append(a_)
        kopya[key] = nV0 + len(Pn) - 1
        return kopya[key]
    ada_kutu = {}
    son_t = []
    for tri in yeni_t:
        pts = []
        for r in tri:
            pts.append(P_(r[0]) if isinstance(r, list) else P_(r))
        pts = np.array(pts)
        cen = pts.mean(0)
        X_, T_, _ = isin(P, Iorj, aday_tri, [cen[1]], [cen[2]])
        a_ = int(isl_t[T_[0]]) if T_[0] >= 0 else None
        out = []
        for r in tri:
            if isinstance(r, list):
                v = next((x for x in r if a_ is None or v_ada[x] == a_), None)
                if v is None:
                    v = ada_kopya(r[0], a_, int(T_[0]))
            else:
                v = r if (a_ is None or ada(r) == a_) else ada_kopya(r, a_, int(T_[0]))
            out.append(v)
        if len(set(out)) < 3:
            continue
        # sarım: özgün yüzey normaliyle aynı yön (ön yüz)
        p3 = np.array([P_(v) for v in out])
        nr = np.cross(p3[1] - p3[0], p3[2] - p3[0])
        nref = sum((Nn[v - nV0] if v >= nV0 else m["N"][v]) for v in out)
        if np.dot(nr, nref) < 0:
            out = [out[0], out[2], out[1]]
        son_t.append(out)
    # 6. denetim: bölge kapanmış olmalı (kesik dışında açık kenar yok); yoksa yöntem tutmadı (çağıran yedeğe düşer)
    kal = np.ones(len(I), bool); kal[list(H)] = False
    kim_t = np.concatenate([kimlik, np.array(kimn, np.int64)])
    ken = {}
    for t_ in list(I[kal]) + son_t:
        a_, b_, c_ = (int(kim_t[x]) for x in t_)
        for e in ((a_, b_), (b_, c_), (c_, a_)):
            k_ = (min(e), max(e))
            ken[k_] = ken.get(k_, 0) + 1
    kesik_k = set()
    ck = [int(kim_t[c]) for c in C]
    for a_, b_ in zip(ck[:-1], ck[1:]):
        kesik_k.add((min(a_, b_), max(a_, b_)))
    sinir_k = set(int(k) for k in dongu)
    acik = [k for k, v in ken.items() if v == 1 and k not in kesik_k and (k[0] in sinir_k or k[1] in sinir_k or k[0] >= kim_son[0] - len(Pn) - 1)]
    acik = [k for k in acik if (k[0] in sinir_k or k[0] in set(ck) or k[0] > int(kimlik.max())) and
            (k[1] in sinir_k or k[1] in set(ck) or k[1] > int(kimlik.max()))]
    yeni_k = lambda k: k > int(kimlik.max()) or k in sinir_k
    fazla = [k for k, v in ken.items() if v > 2 and (yeni_k(k[0]) or yeni_k(k[1]))]
    if acik or fazla:
        return None, "yeniden: dolgu kapanmadı (açık %d, fazla %d)" % (len(acik), len(fazla))
    m["P"] = np.vstack([P, np.array(Pn)]); m["N"] = np.vstack([m["N"], np.array(Nn)])
    m["UV"] = np.vstack([m["UV"], np.array(UVn)])
    m["J"] = np.vstack([m["J"], np.array(Jn, np.int64)]); m["W"] = np.vstack([m["W"], np.array(Wn, float)])
    m["I"] = np.concatenate([I[kal], np.array(son_t, np.int64)])
    kim2 = np.concatenate([kimlik, np.array(kimn, np.int64)])
    # alt kesik köşeleri (çeneye bağlanacak): alt kopyalar ve onların ada kopyaları
    alt_kesik = list(Cl[1:-1]) + [v for (src, _), v in kopya.items() if src in set(Cl[1:-1])]
    return dict(ust=C, alt=Cl, kimlik=kim2, kaldirilan=len(H), eklenen=len(son_t), sira_u=sira_u, sira_l=sira_l,
                kopya=kopya, nV0=nV0, alt_kesik=alt_kesik, ust_zincir=[int(k) for k in ust_z],
                alt_zincir=[int(k) for k in alt_z]), ""


# ------------------------------------------------------------------------------------------------- çizgi yerleştirme

def kesik_yerlestir(m, kimlik, aday_tri, y_kes, zR, zL, ipd):
    """YEREL (ii): boyalı dudak çizgisi ağa KENAR olarak yerleştirilir. Çizginin geçtiği her (önden görünen) üçgen
    çizgiyle kesişen kenarlarından bölünür (kenar başına bir yeni köşe; UV/normal/ağırlık kenar boyunca aradeğerli; doku
    dikişindeki kenarda iki indeks iki köşe = aynı yer, iki UV). Köşe noktaları (ağız uçları) içinde bulundukları üçgene
    eklenir. Komşu üçgen yalnız paylaşılan kenarından bölünür (uyumlu ağ). Dönüş: (yol kimlikleri zR→zL, kimlik, temsil)
    ya da (None, neden)."""
    P = m["P"].copy(); I = m["I"]
    zmin, zmax = min(zR, zL), max(zR, zL)
    yon = 1.0 if zR > zL else -1.0
    def f(p):
        z = float(np.clip(p[2], zmin, zmax))
        return p[1] - float(y_kes(z))
    # önden görünen ve çizginin geçtiği üçgenler (ışın örnekleri)
    zs = np.linspace(zR, zL, 160)
    X, T, _ = isin(P, I, aday_tri, [float(y_kes(z)) for z in zs], list(zs))
    H = sorted(set(T[T >= 0].tolist()))
    if not H:
        return None, "çizgi yüzeyde değil"
    # köşe noktaları
    def nokta(z):
        X_, T_, B_ = isin(P, I, aday_tri, [float(y_kes(z))], [z])
        return int(T_[0]), np.clip(B_[0], 0, None)
    tR, bR = nokta(zR); tL, bL = nokta(zL)
    if tR < 0 or tL < 0:
        return None, "köşe yüzeyde değil"
    Pn = []; Nn = []; UVn = []; Jn = []; Wn = []
    nV0 = len(P)
    def ara(i, j, t):
        p = (1 - t) * P[i] + t * P[j]
        n = (1 - t) * m["N"][i] + t * m["N"][j]; n = n / max(np.linalg.norm(n), 1e-9)
        uv = (1 - t) * m["UV"][i] + t * m["UV"][j]
        d = {}
        for vi, ww_ in ((i, 1 - t), (j, t)):
            for jj, ww in zip(m["J"][vi], m["W"][vi]):
                if ww > 0:
                    d[int(jj)] = d.get(int(jj), 0.0) + ww_ * ww
        sr = sorted(d.items(), key=lambda q: -q[1])[:4]
        tw = sum(q[1] for q in sr)
        Pn.append(p); Nn.append(n); UVn.append(uv)
        Jn.append([q[0] for q in sr] + [0] * (4 - len(sr))); Wn.append([q[1] / tw for q in sr] + [0.0] * (4 - len(sr)))
        return nV0 + len(Pn) - 1
    def ic_nokta(t, b):
        v = I[t]
        p = b @ P[v]
        n = b @ m["N"][v]; n = n / max(np.linalg.norm(n), 1e-9)
        uv = b @ m["UV"][v]
        d = {}
        for vi, ww_ in zip(v, b):
            for jj, ww in zip(m["J"][vi], m["W"][vi]):
                if ww > 0:
                    d[int(jj)] = d.get(int(jj), 0.0) + ww_ * ww
        sr = sorted(d.items(), key=lambda q: -q[1])[:4]
        tw = sum(q[1] for q in sr)
        Pn.append(p); Nn.append(n); UVn.append(uv)
        Jn.append([q[0] for q in sr] + [0] * (4 - len(sr))); Wn.append([q[1] / tw for q in sr] + [0.0] * (4 - len(sr)))
        return nV0 + len(Pn) - 1
    # kesişen kenarlar (yalnız H üçgenlerinin kenarları; kenar anahtarı indeks çifti)
    kes = {}
    f_ov = {}
    def kenar_kes(i, j):
        key = (min(i, j), max(i, j))
        if key in kes:
            return kes[key]
        fi, fj = f_ov.get(int(i), f(P[i])), f_ov.get(int(j), f(P[j]))
        r = None
        if fi * fj < 0:
            # kenar boyunca kök (sekant + düzeltme)
            a, b_ = 0.0, 1.0; fa, fb = fi, fj
            for _ in range(20):
                t = a - fa * (b_ - a) / (fb - fa)
                ft = f((1 - t) * P[i] + t * P[j])
                if int(i) in f_ov or int(j) in f_ov:
                    t = float(np.clip(t, 0.2, 0.8)); break
                if abs(ft) < 1e-9:
                    break
                if fa * ft < 0:
                    b_, fb = t, ft
                else:
                    a, fa = t, ft
            pz = (1 - t) * P[i][2] + t * P[j][2]
            if zmin - 1e-9 <= pz <= zmax + 1e-9:
                r = ara(key[0], key[1], t if key[0] == i else 1 - t)
        kes[key] = r
        return r
    Hs = set(H)
    # çizginin ÜSTÜNDEKİ köşeler (|f| < 0,012 ipd; ör. modelin kendi dudak çizgisi köşe sırası): bölünmez, yola girer
    # (yoksa çizgiye çok yakın kenarlar sıfıra yakın parçalara bölünüyor, alt dudak köşeleri yarım çene alıyordu)
    eps = 0.012 * ipd
    ustunde = set()
    for t in H:
        for v in I[t]:
            if abs(f(P[v])) < eps and zmin - 1e-9 <= P[v][2] <= zmax + 1e-9:
                ustunde.add(int(v))
    # üstündeki köşe yalnız iki yanında da (üstte ve altta) komşusu varsa yola girer; tek yanlıysa öteki yana sayılır
    komsu = {}
    for t in H:
        for e in range(3):
            komsu.setdefault(int(I[t][e]), set()).update(int(x) for x in I[t] if x != I[t][e])
    f_ov = {}
    for v in list(ustunde):
        fs = [f(P[o]) for o in komsu.get(v, ())]
        ust_ = any(x > eps for x in fs); alt_ = any(x < -eps for x in fs)
        if not (ust_ and alt_):
            ustunde.discard(v)
            f_ov[v] = -eps if ust_ else eps
    for v in ustunde:
        P[v, 1] = float(y_kes(float(np.clip(P[v][2], zmin, zmax))))
    for t in H:
        a, b, c = I[t]
        for i, j in ((a, b), (b, c), (c, a)):
            if i in ustunde or j in ustunde:
                kes[(min(i, j), max(i, j))] = None
                continue
            kenar_kes(i, j)
    # aynı geometrik kenarı paylaşan H dışı üçgenler (uyum): kimlik çiftine göre bulunur
    TK = kimlik[I]
    kim_ken = {}
    for (i, j), r in kes.items():
        if r is not None:
            kim_ken[(min(kimlik[i], kimlik[j]), max(kimlik[i], kimlik[j]))] = True
    ek_ucg = set()
    for t in range(len(I)):
        if t in Hs:
            continue
        a, b, c = TK[t]
        for e in ((a, b), (b, c), (c, a)):
            if (min(e), max(e)) in kim_ken:
                ek_ucg.add(t); break
    for t in ek_ucg:
        a, b, c = I[t]
        for i, j in ((a, b), (b, c), (c, a)):
            ki, kj = kimlik[i], kimlik[j]
            if (min(ki, kj), max(ki, kj)) in kim_ken and i not in ustunde and j not in ustunde:
                # aynı geometrik kenar (dikişte başka indekslerle): o indekslerle bölünür (aynı yer, kendi UV'si)
                kenar_kes(i, j)
    # köşe köşeleri
    cR = ic_nokta(tR, bR / bR.sum()); cL = ic_nokta(tL, bL / bL.sum())
    # üçgenleri böl
    yeni_I = []
    sil = set()
    uc_t = {tR: cR, tL: cL} if tR != tL else None
    if uc_t is None:
        return None, "iki köşe aynı üçgende"
    def bol(t, kc=None):
        """üçgeni kesik kenar köşeleriyle (ve içindeki köşe noktasıyla) böl"""
        v = list(I[t])
        # kenar başına kesim
        kk = []
        for e in range(3):
            i, j = v[e], v[(e + 1) % 3]
            kk.append(kes.get((min(i, j), max(i, j))))
        poly = []
        for e in range(3):
            poly.append(v[e])
            if kk[e] is not None:
                poly.append(kk[e])
        out = []
        if kc is None:
            n_k = sum(1 for x in kk if x is not None)
            if n_k == 0:
                return None
            if n_k == 1:
                e = [x is not None for x in kk].index(True)
                m_ = kk[e]; i, j, o = v[e], v[(e + 1) % 3], v[(e + 2) % 3]
                return [[i, m_, o], [m_, j, o]]
            # iki kesim: tek kalan köşe (iki kesim kenarı arasındaki) üçgen, kalan dörtgen ikiye
            e1, e2 = [e for e in range(3) if kk[e] is not None]
            # ortak köşe: e1 ve e2 kenarlarının paylaştığı köşe
            ortak = v[e2] if (e1 + 1) % 3 == e2 else v[e1]
            ia = v.index(ortak)
            p0 = v[ia]; p1 = v[(ia + 1) % 3]; p2 = v[(ia + 2) % 3]
            m01 = kes.get((min(p0, p1), max(p0, p1))); m20 = kes.get((min(p2, p0), max(p2, p0)))
            out = [[p0, m01, m20], [m01, p1, p2], [m01, p2, m20]]
            if len(set(np.concatenate(out))) < 5 or m01 is None or m20 is None:
                return None
            return out
        # köşe noktası içeride: çokgen (köşeler + kesimler) kc'den yelpaze
        for k in range(len(poly)):
            out.append([kc, poly[k], poly[(k + 1) % len(poly)]])
        return out
    def nrm(tri, Pall):
        p = Pall[tri]
        return np.cross(p[1] - p[0], p[2] - p[0])
    Pall = np.vstack([P, np.array(Pn)]) if Pn else P
    yeni2 = []
    for t in sorted(Hs | ek_ucg | {tR, tL}):
        r = bol(t, uc_t.get(t))
        if r is None:
            continue
        sil.add(t)
        n0 = nrm(I[t], Pall)
        for tri in r:
            # sarım: özgün üçgenle aynı yön
            if np.dot(nrm(np.array(tri), Pall), n0) < 0:
                tri = [tri[0], tri[2], tri[1]]
            yeni2.append(tri)
    kal = np.ones(len(I), bool); kal[list(sil)] = False
    N2 = np.vstack([m["N"], np.array(Nn)]); UV2 = np.vstack([m["UV"], np.array(UVn)])
    J2 = np.vstack([m["J"], np.array(Jn, np.int64)]); W2 = np.vstack([m["W"], np.array(Wn, float)])
    I2 = np.concatenate([I[kal], np.array(yeni2, np.int64)])
    # kimlik (konum) yeniden
    from ortak import kaynat
    kim2 = kaynat(Pall, 1e-6)
    # yol: kesim köşeleri + çizgi üstündeki köşeler kümesinde, köşe R'den köşe L'ye ağ kenarlarıyla en kısa yol
    S_ = set(int(kim2[r]) for r in kes.values() if r is not None) | set(int(kim2[v]) for v in ustunde) | \
        {int(kim2[cR]), int(kim2[cL])}
    temsil = {}
    for i, k in enumerate(kim2):
        temsil.setdefault(int(k), i)
    TK2 = kim2[I2]
    kom = {}
    for a_, b_, c_ in TK2:
        for x, y in ((a_, b_), (b_, c_), (c_, a_)):
            if x in S_ and y in S_ and x != y:
                kom.setdefault(int(x), set()).add(int(y)); kom.setdefault(int(y), set()).add(int(x))
    import heapq
    bas, son = int(kim2[cR]), int(kim2[cL])
    dist = {bas: 0.0}; geri = {}; q = [(0.0, bas)]
    while q:
        d, k = heapq.heappop(q)
        if k == son:
            break
        if d > dist.get(k, 1e9):
            continue
        for n_ in kom.get(k, ()):
            e = d + float(np.linalg.norm(Pall[temsil[n_]] - Pall[temsil[k]]))
            if e < dist.get(n_, 1e9):
                dist[n_] = e; geri[n_] = k; heapq.heappush(q, (e, n_))
    if son not in dist:
        return None, "yol kenarı ağda yok"
    yol = [son]
    while yol[-1] != bas:
        yol.append(geri[yol[-1]])
    yol = yol[::-1]
    m["P"] = Pall; m["N"] = N2; m["UV"] = UV2; m["J"] = J2; m["W"] = W2; m["I"] = I2
    return dict(yol=yol, kimlik=kim2, temsil=temsil, eklenen=len(Pn)), ""


# ------------------------------------------------------------------------------------------------- dudak biçimi (şablon)

BOMBE = 0.025             # dudak dolgunluğu (ipd): sıra f'de öne çıkma = BOMBE · sin(π f^0,7) · köşe incelmesi
TON_SATIR = ((0.0, 1.0), (0.66, 0.9), (1.0, 0.3))     # dudak boyası (f → oran); sınır dışı (zincir) 0


def dudak_bicim(m, yen, satir, ipd, zm, W, ten_lab, dudak_carpan, lab_f, Ff, boyali):
    """G33c A2 ŞABLON: kanonik dudak halkasının sıraları (yen: yeniden_or sonucu; satir: sıra kalınlık oranları) öne
    bombelenir (kesik çizgisi iki dolgun dudağın arasındaki kıvrımda kalır), normaller yeni yüzeyden yeniden kurulur
    (ışık iki yuvarlak dudak gösterir) ve dudak boyası (köşe rengi, doğrusal çarpan) verilir: doku boyalı dudak
    göstermiyorsa (Tripo yüzlerinin çoğu) dudak, ten rengiyle aynı tonda olan noktalarda ten × DUDAK_TON olur; bıyık/sakal
    (tenden uzak renk) boyanmaz. Dönüş: Crgb (taban köşe sayısı × 3)."""
    P = m["P"]; N = m["N"]; I = m["I"]
    kim = yen["kimlik"]
    nV = len(P)
    Crgb = np.ones((nV, 3))
    fr = [0.0] + list(satir)
    dx = {}; ton = {}
    for rows in (yen["sira_u"], yen["sira_l"]):
        for f, row in zip(fr, rows):
            for v in row[1:-1]:
                g = float(cene_profil((P[v][2] - zm) / W)) ** 0.5
                k = int(kim[v])
                dx[k] = BOMBE * ipd * float(np.sin(np.pi * min(f, 1.0) ** 0.7)) * g
                t = float(np.interp(f, [a for a, _ in TON_SATIR], [b for _, b in TON_SATIR]))
                ton[k] = t * (0.4 + 0.6 * g)
    # köşeler (sıranın uçları) dahil komşu köşeler: kenar halkasına doğru boya yumuşak (köşede 0,4)
    sec = np.nonzero(np.isin(kim, list(dx.keys())))[0]
    for i in sec:
        P[i, 0] += dx[int(kim[i])]
    # normal: bombeli yüzeyden (alan ağırlıklı; aynı yerdeki köşeler ortak)
    tri = I[np.isin(I, sec).any(1)]
    fn = np.cross(P[tri[:, 1]] - P[tri[:, 0]], P[tri[:, 2]] - P[tri[:, 0]])
    acc_ = {}
    for t_, n_ in zip(tri, fn):
        for v in t_:
            k = int(kim[v])
            acc_[k] = acc_.get(k, 0) + n_
    for i in sec:
        n_ = acc_.get(int(kim[i]))
        if n_ is None:
            continue
        n_ = n_ / max(np.linalg.norm(n_), 1e-12)
        if np.dot(n_, N[i]) < 0:
            n_ = -n_
        N[i] = n_
    # boya: doku tenle aynı tondaysa (Lab uzaklığı < 12 tam, > 30 yok)
    uv = m["UV"][sec]
    col = doku_bilin(Ff, uv)
    dE = np.linalg.norm(lab_f(col) - np.asarray(ten_lab)[None], axis=1)
    benz = np.clip(1 - (dE - 12.0) / 18.0, 0, 1)
    for i, b in zip(sec, benz):
        t = ton[int(kim[i])] * b * (0.35 if boyali else 1.0)
        Crgb[i] = 1 - t * (1 - np.asarray(dudak_carpan))
    return Crgb, len(sec)
