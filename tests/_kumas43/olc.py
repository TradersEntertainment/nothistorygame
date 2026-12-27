#!/usr/bin/env python3
"""olc.py <poz klasörü> [--ad a,b] [--parca k/n] [--cikti tablo.json]
KUMAŞ 43 ÖLÇÜSÜ. Oyunun kendi pozlarında (poz_dok.gd) her kare, 8 yön: ışının ilk deldiği (görünen) yüz A, arkasındaki yüzler B.
Sınıflar dinlenme (T) duruşundaki ışınlardan: UZUV (bacak/paça/çizme borusu: içeri ışın 4-20 cm sonra öbür yanından çıkar),
KUMAŞ (levha ya da dolu etek: önlük, kaftan, etek), GİZLİ (dinlenmede hiçbir yönden görünmeyen: pantolonun önlük altı, astar, kapak).
A (GİZLİ ya da UZUV) kumaşı iki yoldan delmiş sayılır:
 1. TERS SIRA: B kameraya bakan KUMAŞ, A'nın en çok 12 cm arkasında; dinlenmede ise A onun içinde (normaline göre arkasında, 7 cm yakınında).
 2. İÇİNDE: A UZUV; ışın uzvun borusundan çıkmadan kameraya bakan ve dinlenmede A ile aynı yöne bakan KUMAŞ yüzüne rastlıyor
    (bacağı o yandan örten kumaş bacağın içinde kalmış).
Ayrıca İÇ YÜZ: kumaşın dinlenmede görünmeyen kara iç yüzünün (astar, etek kapağı) görünen alanı (delme değil; kötüleşmesin diye).
Astar/kapak/pli (bacak olmayan gizli yüz) yalnız rengi örttüğü kumaştan ayrıysa (Lab ≥ 9) sayılır; bacak her renkte sayılır.
Kol zinciri dışarıda. Bölge: kuşaktan (Waist kemiği) aşağı. Dinlenmede de böyle duran yüzler (modelin kendi iç içe parçası) sayılmaz.
YAMA: delinen piksellerin, görünen bacakla birleşmeyen (kumaşın ortasında kopuk duran) ve rengi kumaştan ayrı olanları: gözün "giysiden
geçiyor" dediği budur. Etek ucunun altından ya da yırtmaçtan görünen bacağa bitişik kalan ORAN'a girer, YAMA'ya girmez.
ZEMİN: yerde duran kişinin zeminin altında kalan yüzü sayılmaz.
KESİK: görünen kesişme çizgisinin uzunluğu (cm): kumaş bitmeden bacağın içine giriyor (dinlenme sınıfından bağımsız).
Alan = delinen piksellerin alanı (cm²) ve kişinin o yöndeki boy görüntüsüne oranı (%)."""
import os
import sys
import json
import time
import numpy as np
from numba import njit, prange
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cekirdek import Model, deri, bakis, katmanlar

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
S = 250.0            # piksel / m (4 mm)
YON = np.arange(8) * 45.0
EGIM = 10.0
BOSLUK = 0.12        # 1: A ile B arası en çok (m)
RENK_ESIK = 9.0      # Lab uzaklığı: göze çarpan renk farkı
BORU = 0.60          # 2: uzvun içinde kumaş aranan derinlik (m; oturanın uyluğu boyunca)
ORTU = 0.18          # 2: kumaş bu derinlikten uzaktaysa, dinlenmede A'nın en çok bu kadar yakınında olmalı (onu örten kumaş; öbür yandaki etek değil)
YAN = 0.07           # dinlenmede A ile B'nin yanal uzaklığı en çok (m)
IC = 0.0008          # dinlenmede en az bu kadar içeride (m)
ON = 0.0005          # karede en az bu kadar önde (m)


@njit(cache=True, fastmath=True, inline="always")
def _fark(renk, a, b):
    return ((renk[a, 0] - renk[b, 0]) ** 2 + (renk[a, 1] - renk[b, 1]) ** 2 + (renk[a, 2] - renk[b, 2]) ** 2) ** 0.5


@njit(cache=True, fastmath=True, inline="always")
def _on(X, F, isa, b):
    """yüz kameraya bakıyor mu: (sağ, yukarı, içeri) uzayında dışa dönük yüzün ekran alanı pozitif"""
    p, q, r = F[b]
    ux = X[q, 0] - X[p, 0]; uy = X[q, 1] - X[p, 1]
    vx = X[r, 0] - X[p, 0]; vy = X[r, 1] - X[p, 1]
    return (ux * vy - uy * vx) * isa[b]


@njit(cache=True, fastmath=True)
def _pik(p, bas, fz, ft, fb, X, F, V0, N0, snf, renk, isa):
    """pikselde görünen A yüzü bir B yüzünü delmişse o B'nin parça sırası, yoksa -1"""
    k0 = bas[p]; k1 = bas[p + 1]
    a = ft[k0]
    if not snf[a] & 1:
        return -1
    w1 = fb[k0, 0]; w2 = fb[k0, 1]; w0 = 1 - w1 - w2
    A = F[a]
    px = w0 * V0[A[0], 0] + w1 * V0[A[1], 0] + w2 * V0[A[2], 0]
    py = w0 * V0[A[0], 1] + w1 * V0[A[1], 1] + w2 * V0[A[2], 1]
    pz = w0 * V0[A[0], 2] + w1 * V0[A[1], 2] + w2 * V0[A[2], 2]
    ic = 0
    if snf[a] & 4 and _on(X, F, isa, a) > 0:
        ic = 1
    for k in range(k0 + 1, k1):
        dz = fz[k] - fz[k0]
        if dz > BOSLUK and (ic <= 0 or dz > BORU):
            break
        b = ft[k]
        yon = _on(X, F, isa, b)
        if snf[b] & 4 and ic > 0:
            ic += 1 if yon > 0 else -1
            continue
        if yon <= 0 or dz < ON or not snf[b] & 18:
            continue
        if (snf[b] & 16 or not snf[a] & 4 and not snf[a] & 64) and _fark(renk, a, b) < RENK_ESIK:
            continue            # aynı renkte pli kıvrımı / astar ya da sınıfsız dolu yüz: göze görünmez, delme sayılmaz
        B = F[b]
        w1 = fb[k, 0]; w2 = fb[k, 1]; w0 = 1 - w1 - w2
        dx = px - (w0 * V0[B[0], 0] + w1 * V0[B[1], 0] + w2 * V0[B[2], 0])
        dy = py - (w0 * V0[B[0], 1] + w1 * V0[B[1], 1] + w2 * V0[B[2], 1])
        dd = pz - (w0 * V0[B[0], 2] + w1 * V0[B[1], 2] + w2 * V0[B[2], 2])
        if ic > 0 and not snf[b] & 8 and N0[a, 0] * N0[b, 0] + N0[a, 1] * N0[b, 1] + N0[a, 2] * N0[b, 2] > 0.2 and (
                dz <= BOSLUK or dx * dx + dy * dy + dd * dd < ORTU * ORTU):
            return k            # kumaş dinlenmede uzvun BU yüzünü örten yandaydı (baldırın önünden görünen bacakta arka etek sayılmaz)
        if dz > BOSLUK:
            continue
        d0 = dx * N0[b, 0] + dy * N0[b, 1] + dd * N0[b, 2]
        if d0 > -IC:
            continue
        if dx * dx + dy * dy + dd * dd - d0 * d0 > YAN * YAN:
            continue
        return k
    return -1


@njit(cache=True)
def _yama(L, W, H):
    """L: 0 yok, 1 görünen bacak, 2 delinen (renkli), 3 delinen (kumaş renginde). Çoğu delinen piksel olan bağlı parçaların renkli alanı"""
    yig = np.empty(W * H, np.int64)
    top = 0
    for p0 in range(W * H):
        if L[p0] == 0:
            continue
        n = 1; yig[0] = p0; tum = 0; kir = 0; ren = 0
        k = L[p0]; L[p0] = 0
        tum += 1; kir += k >= 2; ren += k == 2
        while n:
            n -= 1; p = yig[n]; x = p % W
            for q, iyi in ((p - 1, x > 0), (p + 1, x < W - 1), (p - W, p >= W), (p + W, p < W * (H - 1))):
                if iyi and L[q]:
                    k = L[q]; L[q] = 0
                    tum += 1; kir += k >= 2; ren += k == 2
                    yig[n] = q; n += 1
        if kir * 2 >= tum:
            top += ren
    return top


KESIK_Z = 0.012       # görünen kesişme: komşu piksellerde bacakla kumaşın derinlik farkı en çok (m)


@njit(cache=True, fastmath=True)
def _kesik(bas, fz, ft, fb, X, F, V0, N0, snf, isa, renk, Y, W, H, cift_a, cift_b, cift_n):
    """GÖRÜNEN KESİŞME ÇİZGİSİ (piksel): bacağın göründüğü piksel ile yanındaki kumaş pikseli aynı derinlikte ve kumaş bacağın
    hemen altında sürüyor: kumaş orada bitmiyor, bacağın içine giriyor. Etek ucundan ya da yırtmaçtan çıkan bacakta kumaş biter: sayılmaz."""
    n = 0
    for p in range(W * H):
        k0 = bas[p]
        if bas[p + 1] == k0:
            continue
        a = ft[k0]
        if not (snf[a] & 4 or snf[a] & 64):
            continue
        w1 = fb[k0, 0]; w2 = fb[k0, 1]
        if (1 - w1 - w2) * Y[F[a, 0]] + w1 * Y[F[a, 1]] + w2 * Y[F[a, 2]] < 0:
            continue
        x = p % W
        var = False
        for q, iyi in ((p - 1, x > 0), (p + 1, x < W - 1), (p - W, p >= W), (p + W, p < W * (H - 1))):
            if var or not iyi or bas[q + 1] == bas[q]:
                continue
            c0 = bas[q]; c = ft[c0]
            if not snf[c] & 2 or _on(X, F, isa, c) <= 0 or abs(fz[c0] - fz[k0]) > KESIK_Z or _fark(renk, a, c) < RENK_ESIK:
                continue
            for k in range(k0 + 1, bas[p + 1]):
                if fz[k] - fz[k0] > KESIK_Z:
                    break
                b = ft[k]
                if snf[b] & 2 and _on(X, F, isa, b) > 0 and abs(fz[k] - fz[c0]) < KESIK_Z:
                    d = 0.0; e = 0.0
                    for i in range(3):
                        d += ((V0[F[b, 0], i] + V0[F[b, 1], i] + V0[F[b, 2], i] - V0[F[c, 0], i] - V0[F[c, 1], i] - V0[F[c, 2], i]) / 3) ** 2
                        e += N0[b, i] * N0[c, i]
                    if b == c or d < 0.0064 and e > 0.3:
                        var = True
                        for _ in range(3):          # çözücü: çizgi alandan az piksel tutar
                            if cift_n[0] < cift_a.shape[0]:
                                cift_a[cift_n[0]] = a; cift_b[cift_n[0]] = b; cift_n[0] += 1
                        break
        if var:
            n += 1
    return n


@njit(cache=True, fastmath=True)
def _tara(X, Y, F, V0, N0, snf, renk, isa, x0, y0, s, W, H, kotu, ust, iyi, bos, derin, cift_a, cift_b, cift_n):
    """bir görüntü: delinen piksel sayısı, siluet"""
    bas, fz, ft, fb = katmanlar(X, F, x0, y0, s, W, H)
    L = np.zeros(W * H, np.uint8)
    top = 0
    sil = 0
    gz = 0
    iy = 0
    for p in range(W * H):
        k0 = bas[p]; k1 = bas[p + 1]
        if k1 == k0:
            continue
        a = ft[k0]
        w1 = fb[k0, 0]; w2 = fb[k0, 1]
        if (1 - w1 - w2) * Y[F[a, 0]] + w1 * Y[F[a, 1]] + w2 * Y[F[a, 2]] < 0:
            continue            # zeminin altında: oyunda yer örter
        sil += 1
        if not snf[a] & 1:
            continue
        k = _pik(p, bas, fz, ft, fb, X, F, V0, N0, snf, renk, isa)
        delik = k >= 0
        L[p] = 1 if snf[a] & 4 or snf[a] & 64 else 0
        if delik:
            b = ft[k]
            ust[b] += 1
            derin[a] = max(derin[a], fz[k] - fz[k0])
            if cift_n[0] < cift_a.shape[0]:
                cift_a[cift_n[0]] = a; cift_b[cift_n[0]] = b; cift_n[0] += 1
        if delik:
            top += 1
            kotu[a] += 1
            L[p] = 3
            if _fark(renk, a, b) >= RENK_ESIK:
                gz += 1
                L[p] = 2
        else:
            iyi[a] += 1
            if snf[a] & 32:
                iy += 1
            if k1 == k0 + 1 or fz[k0 + 1] - fz[k0] > 0.35:
                bos[a] += 1
    return top, iy, gz, _yama(L, W, H), _kesik(bas, fz, ft, fb, X, F, V0, N0, snf, isa, renk, Y, W, H, cift_a, cift_b, cift_n)


@njit(cache=True, fastmath=True)
def _maske(X, Y, F, V0, N0, snf, renk, isa, x0, y0, s, W, H):
    """piksel başına: 0 yok, 1 var, 2 delinmiş, 3 zeminin altında (goster.py boyaması)"""
    bas, fz, ft, fb = katmanlar(X, F, x0, y0, s, W, H)
    M = np.zeros(W * H, np.uint8)
    for p in range(W * H):
        if bas[p + 1] == bas[p]:
            continue
        M[p] = 1
        a = ft[bas[p]]; w1 = fb[bas[p], 0]; w2 = fb[bas[p], 1]
        if (1 - w1 - w2) * Y[F[a, 0]] + w1 * Y[F[a, 1]] + w2 * Y[F[a, 2]] < 0:
            M[p] = 3
            continue
        if _pik(p, bas, fz, ft, fb, X, F, V0, N0, snf, renk, isa) >= 0:
            M[p] = 2
    return M


@njit(parallel=True, cache=True)
def _hepsi(XX, Y, F, V0, N0, snf, renk, isa, cer, s, kotu, ust, iyi, bos, derin, ca, cb, cn):
    n = XX.shape[0]
    top = np.zeros(n, np.int64); sil = np.zeros(n, np.int64); gz = np.zeros(n, np.int64); ym = np.zeros(n, np.int64); ks = np.zeros(n, np.int64)
    for i in prange(n):
        top[i], sil[i], gz[i], ym[i], ks[i] = _tara(XX[i], Y, F, V0, N0, snf, renk, isa, cer[i, 0], cer[i, 1], s, int(cer[i, 2]), int(cer[i, 3]),
                               kotu[i], ust[i], iyi[i], bos[i], derin[i], ca[i], cb[i], cn[i])
    return top, sil, gz, ym, ks


@njit(parallel=True, cache=True, fastmath=True)
def _isin(O, D, V, F, isa, N, en):
    """O noktalarından D yönüne: ilk 4 kesişim [uzaklık, işaret (+1: yüz ışına karşı/ön, -1: arkadan çıkış), üçgen]"""
    n = O.shape[0]
    R = np.full((n, 4, 3), 1e9)
    for i in prange(n):
        ox, oy, oz = O[i]; dx, dy, dz = D[i]
        for t in range(F.shape[0]):
            a, b, c = F[t]
            e1x = V[b, 0] - V[a, 0]; e1y = V[b, 1] - V[a, 1]; e1z = V[b, 2] - V[a, 2]
            e2x = V[c, 0] - V[a, 0]; e2y = V[c, 1] - V[a, 1]; e2z = V[c, 2] - V[a, 2]
            hx = dy * e2z - dz * e2y; hy = dz * e2x - dx * e2z; hz = dx * e2y - dy * e2x
            det = e1x * hx + e1y * hy + e1z * hz
            if abs(det) < 1e-14:
                continue
            sx = ox - V[a, 0]; sy = oy - V[a, 1]; sz = oz - V[a, 2]
            u = (sx * hx + sy * hy + sz * hz) / det
            if u < 0 or u > 1:
                continue
            qx = sy * e1z - sz * e1y; qy = sz * e1x - sx * e1z; qz = sx * e1y - sy * e1x
            v = (dx * qx + dy * qy + dz * qz) / det
            if v < 0 or u + v > 1:
                continue
            r = (e2x * qx + e2y * qy + e2z * qz) / det
            if r < 0.0003 or r > en:
                continue
            k = 3
            if r >= R[i, 3, 0]:
                continue
            while k > 0 and R[i, k - 1, 0] > r:
                R[i, k] = R[i, k - 1]; k -= 1
            R[i, k, 0] = r
            R[i, k, 1] = -1.0 if (dx * N[t, 0] + dy * N[t, 1] + dz * N[t, 2]) > 0 else 1.0
            R[i, k, 2] = t
    return R


GIZLI_EGIM = (0.0, 10.0, 30.0)
LEVHA = 0.04         # içeri ışın bundan kısa sürede çıkıyorsa levha (m)
UZUV_EN = 0.34       # uzuv borusunun en çok kalınlığı (m; iri kişinin uyluğu eğik ışınla)


def hazirla(m):
    """bölge, dinlenme yüzleri ve sınıflar: bit 1 A olabilir, 2 KUMAŞ (B olabilir), 4 UZUV, 8 dinlenmede de uzvun içinde"""
    if hasattr(m, "_haz"):
        return m._haz
    V0 = m.V * m.olcek
    F = m.F
    n = np.cross(V0[F[:, 1]] - V0[F[:, 0]], V0[F[:, 2]] - V0[F[:, 0]])
    al = np.linalg.norm(n, axis=1)
    n /= np.maximum(al[:, None], 1e-12)
    isa = np.sign((n * m.N[F].sum(1)).sum(1)); isa[isa == 0] = 1
    n *= isa[:, None]
    kw = m.yogun()[:, m.kol].sum(1)
    bel = m.bel_y * m.olcek
    orta = V0[F].mean(1)
    kol = kw[F].max(1) > 0.3
    # Pelerin, şal: kol kemiğine bağlı ama koldan uzakta (dinlenmede kollar açık) ve belin altında: giysidir
    ke = np.full(len(V0), 9.0)
    for y in ("L_", "R_"):
        for a, b in (("Upperarm", "Forearm"), ("Forearm", "Hand")):
            p, q = m.kem_yer[y + a] * m.olcek, m.kem_yer[y + b] * m.olcek; d = q - p
            u = np.clip(((V0 - p) @ d) / (d @ d), 0, 1); ke = np.minimum(ke, np.linalg.norm(V0 - p - u[:, None] * d, axis=1))
    m.pelerin = (ke > 0.25) & (V0[:, 1] < bel + 0.12)
    kol &= ~m.pelerin[F].all(1)
    bolge = (~kol) & (orta[:, 1] < bel + 0.12)
    ix = np.nonzero(bolge)[0]
    # Dinlenme görünürlüğü (kollar açık: gövde ve etek açıkta)
    gor = np.zeros(len(F), np.int64)
    # iskelet uzayı: model +X'e bakar; yönler çevrede eşit aralıklı olduğundan bakış farkı önemsiz
    for eg in GIZLI_EGIM:
        for y in np.arange(16) * 22.5:
            X = V0 @ bakis(y, eg).T
            x0, y0 = X[:, 0].min(), X[:, 1].min()
            w = int((X[:, 0].max() - x0) * S) + 1; h = int((X[:, 1].max() - y0) * S) + 1
            bas, fz, ft, fb = katmanlar(X, F, x0, y0, S, w, h)
            d = np.nonzero(np.diff(bas) > 0)[0]
            gor += np.bincount(ft[bas[d]], minlength=len(F))
    gizli = gor == 0
    ic = _isin(orta[ix] - n[ix] * 0.0005, -n[ix], V0, F, isa, n, 0.6)
    t1 = np.full(len(F), 9.0); y1 = np.zeros(len(F)); t1[ix] = ic[:, 0, 0]; y1[ix] = ic[:, 0, 1]
    # Uzuv (tek bacağın borusu: paça, çizme, çıplak bacak): yüzden içeri girince borunun ortasından ORTA DÜZLEME doğru giden ışın,
    # orta düzleme varmadan borudan çıkar. Dolu etekte ve kalçada varır. Yanal eksen: iki uyluğun doğrultusu (ağ uzayında Z).
    en = np.full(len(F), 9.0)
    for y in ("L_", "R_"):
        for a, b in (("Thigh", "Calf"), ("Calf", "Foot"), ("Foot", "ToeBase")):
            p, q = m.kem_yer[y + a] * m.olcek, m.kem_yer[y + b] * m.olcek
            d = q - p
            t = np.clip(((orta - p) @ d) / (d @ d), 0, 1)
            en = np.minimum(en, np.linalg.norm(orta - p - t[:, None] * d, axis=1))
    zm = (m.kem_yer["L_Thigh"][2] + m.kem_yer["R_Thigh"][2]) * 0.5 * m.olcek
    ici = orta - n * np.minimum(t1, 0.24)[:, None] * 0.5
    yone = np.zeros((len(ix), 3)); yone[:, 2] = -np.sign(ici[ix, 2] - zm)
    og = _isin(ici[ix], yone, V0, F, isa, n, 0.6)
    tek = np.zeros(len(F), bool)
    tek[ix] = (og[:, 0, 1] < 0) & (og[:, 0, 0] < np.abs(ici[ix, 2] - zm) + 0.004)
    aday = bolge & (y1 < 0) & (t1 > LEVHA)
    ayak_pay = m.yogun()[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)[F].mean(1)
    uzuv = _cogunluk(V0, F, aday & tek & (t1 < UZUV_EN) & (en < 0.2), bolge)
    # Dolu (iki bacağı birden saran) yüz ancak model dolu etekliyse kumaş: pantolonun kalçası kumaş değildir
    renk = ucgen_renk(m)
    yk = m.kem_yer["L_Calf"][1] * m.olcek; yu = m.kem_yer["L_Thigh"][1] * m.olcek
    ust_y = orta[:, 1] > yk + (yu - yk) * 0.5       # yalnız uyluğun üst yarısı: dizdeki etek ucu bacaktan sürmez
    kalca = _surdur(V0, F, n, renk, uzuv & ust_y, aday & ~tek & (en < 0.2) & ~gizli & ust_y)
    dolu = aday & ~tek & ~kalca
    ara = bolge & ~gizli & ~kalca & (orta[:, 1] > yk) & (orta[:, 1] < yk + (yu - yk) * 0.55)
    m.dolu_oran = float((al * (ara & dolu)).sum() / max((al * ara).sum(), 1e-9))
    levha = bolge & (y1 < 0) & (t1 <= LEVHA)
    # Levha gibi görünen uzuv kenarı (boruda teğet ışın) kumaş değildir: arkasında 35 cm içinde dışa dönük başka yüz olmalı
    ikinci = np.zeros(len(F), bool)
    ikinci[ix] = (ic[:, 1, 1] > 0) & (ic[:, 1, 0] < 0.35)
    levha &= ikinci
    kumas = levha | (bolge & (y1 > 0))
    if m.dolu_oran > 0.35:
        kumas |= dolu
    kumas = _cogunluk(V0, F, kumas & ~uzuv & ~kalca, bolge) & ~uzuv & ~kalca & (orta[:, 1] < bel) & ~gizli
    # Paça kıvrımı, çizme koncu, diz bağı: uzvun üstünde küçük ada (çevresinin çoğu uzuv) kumaş değil, uzuvdur
    gor_dis = bolge & ~gizli & (orta[:, 1] < bel)
    for _ in range(2):
        uzuv |= _adalar(V0, F, gor_dis & ~uzuv, uzuv, al * 0.5)
    # Bacak olmayan boru (kemerdeki tomar kutusu, kese, kılıç): dizin altına inmeyen bağlı parça uzuv değildir, sınıfsız kalır
    from scipy.sparse.csgraph import connected_components
    K_ = _komsu(V0, F)
    ux = np.nonzero(uzuv)[0]
    esya = np.zeros(len(F), bool)
    if len(ux):
        nc, ec = connected_components(K_[ux][:, ux], directed=False)
        alt = np.full(nc, 1e9); np.minimum.at(alt, ec, orta[ux, 1])
        ala = np.bincount(ec, al[ux] * 0.5, nc)
        kot = (alt > yk - 0.02) | ((ala < 0.02) & (alt > 0.10))
        esya[ux[kot[ec]]] = True
        uzuv &= ~esya
    kumas &= ~uzuv & ~esya
    # Tersi: kumaşın içinde kalmış uzuv/kalça adası (kaftanın yan kanadı teğet ışınla boru sanılmış) kumaştır
    for q in (uzuv, kalca):
        ada = _adalar(V0, F, q & ~gizli, kumas, al * 0.5, en_alan=0.09, pay=0.6)
        kumas |= ada; uzuv &= ~ada; kalca &= ~ada
    # Kumaşın DIŞINDA sarkan uzuv parçası (kuşak ucu, püskül): içeri ışın parçadan çıkıp giysinin dışa bakan yüzüne varıyor
    ek0 = _eksen_yon(m, orta)
    disa = (n * ek0).sum(1) > 0.2
    ustte = np.zeros(len(F), bool)
    for k in (1, 2):
        t = np.minimum(ic[:, k, 2], len(F) - 1).astype(int)
        ustte[ix] |= (ic[:, k, 1] > 0) & (ic[:, k, 0] < 1e8) & (ic[:, k, 0] - ic[:, k - 1, 0] < 0.15) & (ic[:, k - 1, 1] < 0) & bolge[t] & ~uzuv[t] & disa[t]
    eski = uzuv.copy()
    ux = np.nonzero(uzuv)[0]
    if len(ux):
        # parça: kıvrımla ve renkle ayrılan yüz öbeği (kürk şerit pantolondan ayrılsın)
        KU = K_[ux][:, ux].tocoo()
        g = (np.linalg.norm(renk[ux[KU.row]] - renk[ux[KU.col]], axis=1) < 14) & ((n[ux[KU.row]] * n[ux[KU.col]]).sum(1) > 0.2)
        import scipy.sparse as sp
        ince = np.zeros(len(F), bool); ince[ix] = ic[:, 0, 0] < 0.10
        oy = ustte & ince & disa & (orta[:, 1] > 0.18)
        g2 = oy[ux[KU.row]] & oy[ux[KU.col]]          # üstte olduğu kanıtlı yüzlerin kendi öbeği (pantolonla kaynaşmış kenar şeridi)
        for KP in (K_[ux][:, ux], sp.csr_matrix((np.ones(g.sum()), (KU.row[g], KU.col[g])), KU.shape), sp.csr_matrix((np.ones(g2.sum()), (KU.row[g2], KU.col[g2])), KU.shape)):
            nc, ec = connected_components(KP, directed=False)
            dy = np.bincount(ec, al[ux] * disa[ux], nc)          # yalnız dışa bakan yüzleri oy verir
            q = (np.bincount(ec, al[ux] * (ustte & ince & disa)[ux], nc) > 0.4 * dy) & (dy > 0)
            y_ = np.full(nc, 1e9); np.minimum.at(y_, ec, orta[ux, 1])
            q &= (y_ > 0.14) & (np.bincount(ec, al[ux] * 0.5, nc) > 0.0015)          # ayakkabı değil; en az 15 cm²
            kumas[ux[q[ec]]] = True; uzuv[ux[q[ec]]] = False
        for _ in range(3):          # kalan yan ve iç yüzler: komşularının çoğu artık kumaş
            ada = _adalar(V0, F, uzuv, kumas, al * 0.5, en_alan=0.02, pay=0.6)
            kumas |= ada; uzuv &= ~ada
    # Etek ucu: ayağın yanındaki bordür boru sanılmış olabilir. Kumaşa yakın (≤ 4 yüz) uzuv yüzleri, ağ üstünde renk ve kıvrım farkının en az
    # biriktiği yana verilir: kumaş mı, uzvun içi (kumaştan uzak yüzler ve ayakkabı burnu) mı
    if m.dolu_oran > 0.35 and uzuv.any() and kumas.any():
        from scipy.sparse.csgraph import dijkstra
        import scipy.sparse as sp
        yakin = kumas.copy()
        for _ in range(4):
            yakin |= (K_ @ yakin.astype(float)) > 0
        cek = uzuv & ~yakin & (orta[:, 1] > 0.14)
        ayag = m.yogun()[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)[F].mean(1)
        # ayakkabı: taban (yerde, aşağı bakan) ile ona değen yüzler
        taban = bolge & ~kumas & (n[:, 1] < -0.7) & (orta[:, 1] < 0.012)
        cek |= uzuv & (((K_ @ taban.astype(float)) > 0) | taban) & (orta[:, 1] < 0.06)
        E = K_.tocoo()
        g = (uzuv | kumas)[E.row] & (uzuv | kumas)[E.col]
        c = np.linalg.norm(renk[E.row[g]] - renk[E.col[g]], axis=1) / 10 + 1.5 * (1 - (n[E.row[g]] * n[E.col[g]]).sum(1)) + 0.05
        C = sp.csr_matrix((c, (E.row[g], E.col[g])), K_.shape)
        if cek.any():
            dk_, dc_ = (dijkstra(C, indices=np.nonzero(q)[0], min_only=True) for q in (kumas, cek))
            uc = uzuv & ~cek & (dk_ < dc_) & (orta[:, 1] < yk)
            # rengi yakındaki kumaşta var, ayakkabıda yoksa bordürdür (15 cm, ΔE 12)
            from scipy.spatial import cKDTree
            ax = np.nonzero(bolge & ~gizli & ~kumas & ~cek & ~uc & (orta[:, 1] < 0.14))[0]

            def esi(q):
                q = np.nonzero(q)[0]
                d, i = cKDTree(orta[q]).query(orta[ax], k=min(24, len(q)), distance_upper_bound=0.15)
                r = np.vstack([renk[q], [1e3] * 3])[i.reshape(len(ax), -1)]
                return (np.linalg.norm(r - renk[ax][:, None], axis=2) < 12).any(1)
            if len(ax):
                e_ = esi(kumas) & ~esi(cek) & (~np.isfinite(dk_[ax]) | (dk_[ax] < 1.2 * dc_[ax]))
                uc[ax[e_]] = True
            uc &= ayag < 0.9           # ayak kemiğine bağlı yüz ayakkabıdır
            kumas |= uc; uzuv &= ~uc
        ters = kumas & (ayag > 0.9) & (orta[:, 1] < 0.12)
        kumas &= ~ters; uzuv |= ters
    kumas, uzuv = _yaninda(m, V0, F, K_, n, renk, orta, al, gizli, kumas, uzuv)
    if m.ad in SALVAR:
        sal = _salvar(m, V0, F, K_, n, renk, orta, gor_dis & ~esya, kumas, uzuv, en)
        kumas &= ~sal; uzuv |= sal
    m.ayk_kose = np.zeros(len(V0), bool)        # uzun cüppede ayakkabının köşeleri (kumas43.Ag)
    # Taban kemeri: ayakkabının altındaki ince yüz (ayak kemiğine bağlı, ayak bileğinin altında) etek ucu değildir
    if m.dolu_oran <= 0.6 or orta[kumas, 1].min(initial=1.0) > 0.14:
        tab = kumas & (ayak_pay > 0.5) & (orta[:, 1] < 0.12)
        kumas &= ~tab; uzuv |= tab
    else:
        # Uzun cüppe: ayakkabı ayağın çevresinde (en) ve o yöndeki etek ucunun altında kalan yüzdür; yere değen cüppede tabanın aşağı bakan yüzü
        aci = np.arctan2(orta[:, 2] - zm, orta[:, 0] - np.median(orta[kumas, 0]))
        dl = ((aci + np.pi) / (2 * np.pi) * 24).astype(int) % 24
        yv = V0[F][:, :, 1]
        uclar = np.full(24, 9.0); dg = kumas & (en > 0.10) & ~gizli
        np.minimum.at(uclar, dl[dg], yv[dg].min(1))
        uclar = np.min([np.roll(uclar, s) for s in (-2, -1, 0, 1, 2)], 0)
        tab = kumas & (en < 0.10) & (yv.max(1) < np.where(uclar < 1, uclar, 0)[dl] - 0.005)
        tab |= kumas & (ayak_pay > 0.5) & (n[:, 1] < -0.6) & (yv.max(1) < 0.035) & (en < 0.075)
        kumas &= ~tab; uzuv |= tab
        kur = uzuv & (en > 0.12) & (orta[:, 1] < yk) & (uclar[dl] > 0.05) & (yv.min(1) > uclar[dl] - 0.02)      # yere değmeyen etekte, bacaktan uzakta, etek ucu yüksekliğinde: kürk kenar, bordür
        uzuv &= ~kur; kumas |= kur
        ek_ = np.full(len(V0), 9.0)
        for y in ("L_", "R_"):
            for a, b in (("Calf", "Foot"), ("Foot", "ToeBase")):
                p, q = m.kem_yer[y + a] * m.olcek, m.kem_yer[y + b] * m.olcek
                d = q - p; s_ = np.clip(((V0 - p) @ d) / (d @ d), 0, 1)
                ek_ = np.minimum(ek_, np.linalg.norm(V0 - p - s_[:, None] * d, axis=1))
        dk_ = ((np.arctan2(V0[:, 2] - zm, V0[:, 0] - np.median(orta[kumas, 0])) + np.pi) / (2 * np.pi) * 24).astype(int) % 24
        ay_ = m.yogun()[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)
        m.ayk_kose = (V0[:, 1] < yk) & (((ek_ < 0.11) & (V0[:, 1] < np.where(uclar < 1, uclar, 0)[dk_] - 0.005)) | ((ek_ < 0.06) & (ay_ > 0.9)))
        m.ayk_kose[F[tab]] = True
    # Tek bacağı saran kopuk halka (çizme koncu, dizlik): bacaktır
    hx = np.nonzero(kumas & (orta[:, 1] < yu))[0]
    if len(hx):
        nh, eh = connected_components(K_[hx][:, hx], directed=False)
        ucu = np.zeros(nh); np.maximum.at(ucu, eh, np.where(en[hx] < 0.15, 0.0, 1.0))
        sol = np.bincount(eh, orta[hx, 2] < zm, nh); say_ = np.bincount(eh, minlength=nh)
        ust_ = np.zeros(nh); np.maximum.at(ust_, eh, orta[hx, 1])
        hal = hx[((ucu == 0) & ((sol == 0) | (sol == say_)) & (ust_ < yk + 0.12))[eh]]
        kumas[hal] = False; uzuv[hal] = True
    # Diz altında, bacağa bitişik küçük ada (çizme koncunun sınıfı ayrışmış yarısı, tabanın kemeri): bacaktır, etekle gitmez
    hx = np.nonzero(bolge & ~uzuv & ~kalca)[0]
    if len(hx):
        nh, eh = connected_components(K_[hx][:, hx], directed=False); g_ = kaynak(m.V)[F]
        ust_ = np.zeros(nh); np.maximum.at(ust_, eh, V0[F[hx]][:, :, 1].max(1)); ucu = np.zeros(nh); np.maximum.at(ucu, eh, en[hx])
        say_ = np.bincount(eh, minlength=nh); uk = np.zeros(g_.max() + 1, bool); uk[g_[uzuv]] = True
        komsu_ = np.bincount(eh, uk[g_[hx]].mean(1), nh) / say_
        diz_ = max(m.kem_yer[y + "Calf"][1] for y in ("L_", "R_")) * m.olcek
        ada = (ust_ < diz_ + 0.06) & (ucu < 0.15) & (komsu_ > 0.4) & (say_ < 0.25 * say_.max())
        kumas[hx[ada[eh]]] = False; uzuv[hx[ada[eh]]] = True
    m.duzelen = eski & ~uzuv
    # Sınıfsız dolu yüzler (önlüğün üstü ya da pantolonun kalçası): sınırı daha çok bacakla ortaksa pantolondur, kumaş sayılmaz
    dolu_yuz = gor_dis & ~uzuv & ~kumas & ~esya & ~kalca
    dx = np.nonzero(dolu_yuz)[0]
    if len(dx):
        nc, ec = connected_components(K_[dx][:, dx], directed=False)
        bu = np.bincount(ec, np.asarray(K_[dx] @ uzuv.astype(float)).ravel(), nc)
        bk = np.bincount(ec, np.asarray(K_[dx] @ kumas.astype(float)).ravel(), nc)
        dolu_yuz[dx[(bu >= bk)[ec]]] = False
    snf = np.zeros(len(F), np.int64)
    snf[bolge & (gizli | uzuv)] |= 1
    # kumaşın DIŞ yüzü: açık paltonun arka panelinin önden görünen iç yüzü (bacağa bakan) önünde duran bacak kusur değildir
    orta_ek = np.stack([m.kem_yer[y + "Thigh"] * m.olcek for y in ("L_", "R_")]).mean(0)
    dm = (orta - orta_ek) * [1.0, 0.0, 1.0]; dm /= np.maximum(np.linalg.norm(dm, axis=1, keepdims=True), 1e-6)
    ice = np.minimum((n * ek0).sum(1), (n * dm).sum(1)) < -0.25
    snf[kumas & ~ice] |= 2
    # giysinin önden görünen iç katı (bacağa bakan) da dış kattan dışarı taşamaz
    snf[kumas & ((n * ek0).sum(1) < -0.3)] |= 1
    snf[uzuv] |= 4
    ayk = m.yogun()[:, [i for i, q in enumerate(m.kemik) if 'Foot' in q or 'Toe' in q]].sum(1)[F].max(1) > 0.5
    snf[bolge & gizli & ~uzuv & ~(ayk & (en < 0.12))] |= 32
    snf[dolu_yuz & ~ice] |= 16
    # gizli bacak yüzü (önlük altındaki pantolon): normali bacak ekseninden dışa
    snf[bolge & gizli & ((n * ek0).sum(1) > 0.35) & (en < 0.26)] |= 64
    if m.ad in PELERIN:
        # arkada sarkan pelerinin kendi kıvrımı ve iç yüzü yandan görünür: delme değildir (pelerinden geçen bacak yine sayılır)
        snf[m.pelerin[F].all(1) & (orta[:, 0] < orta_ek[0] - 0.08) & (en > 0.13) & ~uzuv] &= ~97
    m.kalca = kalca; m.gizli = gizli; m.uzuv = uzuv; m.kumas = kumas; m.orta0 = orta; m.bolge = bolge; m.gor0 = gor
    # Dinlenmede de uzvun içinde duran kumaş yüzleri (kemere gömük kese gibi)
    ny = 8
    for y in np.arange(ny) * 45.0:
        X = V0 @ bakis(y, EGIM).T
        x0, y0 = X[:, 0].min(), X[:, 1].min()
        w = int((X[:, 0].max() - x0) * S) + 1; h = int((X[:, 1].max() - y0) * S) + 1
        ust = np.zeros(len(F), np.int64); z = np.zeros(len(F), np.int64)
        _tara(X, np.ones(len(V0)), F, V0, n, snf, renk, isa, x0, y0, S, w, h, z.copy(), ust, z.copy(), z.copy(), np.zeros(len(F)), np.zeros(1, np.int32), np.zeros(1, np.int32), np.zeros(1, np.int64))
        snf[ust > 0] |= 8
    m._haz = (V0, n, isa, snf, renk)
    return m._haz


# Eteğin altında şalvar giyenler (kadro karelerinde gözle ayrıldı): şalvar kumaş değil bacaktır, etekten dışarı çıkmamalı.
# Kesin şalvar bandı (alt, üst m, orta düzlemden en çok uzaklık m; 0 = çepeçevre, değilse yalnız öne bakan yüzler) ve kesin etek bandı
# (alt, üst, önden en az açı); arasını ağ üstünde renk ve kıvrım ayırır
SALVAR = {
    "asker_yeniceri": ((.32, .55, .21), (.42, .85, 110)), "asker_yeniceri_mavi": ((.30, .52, .21), (.42, .85, 110)),
    "asker_yeniceri_yesil": ((.32, .52, .19), (.38, .85, 110)), "zaganos": ((.36, .60, .20), (.25, .85, 100)),
    "cavus": ((.33, .50, 0), (.62, .85, 0)), "evliya": ((.14, .60, .09), (.28, .85, 80)), "hasan": ((.24, .45, 0), (.56, .85, 80)),
    "deveci": ((.24, .45, 0), (.56, .85, 100)), "osm_kalpak": ((.40, .52, 0), (.72, .88, 0)), "topcubasi": ((.28, .42, 0), (.52, .85, 0)),
    "kadri": ((.18, .28, 0), (.40, .85, 0)), "osm_sarikli_er": ((.28, .40, 0), (.52, .85, 80)), "galata_ikiz": ((.20, .36, 0), (.48, .85, 60)),
    "ulak": ((.38, .47, 0), (.62, .88, 60)), "usta_mahmud": ((.18, .30, 0), (.50, .85, 0)), "kasim": ((.32, .44, .16), (.52, .85, 100)),
    "leon": ((.34, .55, 0), (.68, .88, 0)), "biz_mizrakci": ((.36, .55, 0), (.68, .88, 0)), "osm_sarikli_sivil": ((.10, .55, .07), (.25, .85, 80)),
    "marcopolo": ((.14, .58, .14), (.25, .85, 80)), "urban": ((.28, .38, 0), (.50, .85, 0)), "osm_cocuk": ((.22, .36, 0), (.48, .80, 0)),
}


def _salvar(m, V0, F, K_, n, renk, orta, gz, kumas, uzuv, en):
    """şalvar yüzleri: iki bandın hangisine, renk ve kıvrım farkının en az biriktiği yoldan daha yakınsa onundur"""
    from scipy.sparse.csgraph import dijkstra
    import scipy.sparse as sp
    (a0, a1, aa), (e0, e1, ea) = SALVAR[m.ad]
    mer = np.stack([m.kem_yer[y + "Thigh"] * m.olcek for y in ("L_", "R_")]).mean(0)
    aci = np.degrees(np.arctan2(np.abs(orta[:, 2] - mer[2]), orta[:, 0] - mer[0]))
    y = orta[:, 1]
    ts = gz & (y > a0) & (y < a1) & (en < 0.24)
    if aa:
        ts &= (np.abs(orta[:, 2] - mer[2]) < aa) & (n[:, 0] > 0.2) & (orta[:, 0] > mer[0] - 0.02)
    te = gz & ~uzuv & (y > e0) & (y < e1) & (aci >= ea) & ~ts
    if not ts.any() or not te.any():
        return np.zeros(len(F), bool)
    E = K_.tocoo()
    c = np.linalg.norm(renk[E.row] - renk[E.col], axis=1) / 6 + 2.5 * (1 - (n[E.row] * n[E.col]).sum(1)) + 0.02
    izin = gz | uzuv
    g = izin[E.row] & izin[E.col]
    C = sp.csr_matrix((c[g], (E.row[g], E.col[g])), K_.shape)
    a, b = (dijkstra(C, indices=np.nonzero(q)[0], min_only=True) for q in (ts, te))
    r = gz & (ts | (a < b)) & (en < 0.30) & ~te
    return _cogunluk(V0, F, r | uzuv, izin) & gz & ~te


def _yaninda(m, V0, F, K_, n, renk, orta, al, gizli, kumas, uzuv):
    """Bacağa yapışık kaftan yanı ve ön kenar şeridi boru sanılabilir. Etek ucunun üstünde görünen uzuv yüzü ağ üstünde iki kaynağa göre
    ölçülür: kesin bacak (etek ucunun altında görünen) ve kumaş; bedel renk ve kıvrım farkı. Kumaşa belirgin yakınsa kumaştır."""
    from scipy.sparse.csgraph import connected_components, dijkstra
    import scipy.sparse as sp
    dik = kumas & ~gizli & (np.abs(n[:, 1]) < 0.7)
    if al[dik].sum() < 0.04 or not uzuv.any():
        return kumas, uzuv
    uc = _agirlikli(orta[dik, 1], al[dik], 0.05)
    pay = 0.06 if uc > 0.2 else 0.03
    alt = uzuv & ~gizli & (orta[:, 1] < uc - pay)
    aday = uzuv & ~gizli & (orta[:, 1] > uc - pay)
    if not alt.any() or not aday.any():
        return kumas, uzuv
    E = K_.tocoo(); g = ~gizli[E.row] & ~gizli[E.col]
    c = np.maximum(np.linalg.norm(renk[E.row[g]] - renk[E.col[g]], axis=1) - 4, 0) / 8 + 1.5 * (1 - (n[E.row[g]] * n[E.col[g]]).sum(1)) + 0.02
    C = sp.csr_matrix((c, (E.row[g], E.col[g])), K_.shape)
    dk, dc = (dijkstra(C, indices=np.nonzero(q)[0], min_only=True) for q in (kumas & ~gizli, alt))
    yeni = aday & (dk < 0.5 * dc)
    ix = np.nonzero(yeni)[0]
    if not len(ix):
        return kumas, uzuv
    nc, ec = connected_components(K_[ix][:, ix], directed=False)
    yeni[ix[(np.bincount(ec, al[ix] * 0.5, nc) < 0.002)[ec]]] = False       # 20 cm² altı oynamaz
    return kumas | yeni, uzuv & ~yeni


def _agirlikli(x, w, p):
    i = np.argsort(x); c = np.cumsum(w[i]); return float(x[i][np.searchsorted(c, p * c[-1])])


def _eksen_yon(m, P):
    """en yakın bacak ekseni noktasından P'ye birim yön"""
    enu = np.full(len(P), 1e9); yon = np.zeros_like(P)
    for y in ("L_", "R_"):
        for a, b in (("Thigh", "Calf"), ("Calf", "Foot")):
            p, q = m.kem_yer[y + a] * m.olcek, m.kem_yer[y + b] * m.olcek
            d = q - p
            t = np.clip(((P - p) @ d) / (d @ d), 0, 1)
            v = P - p - t[:, None] * d
            u = np.linalg.norm(v, axis=1); s = u < enu
            enu[s] = u[s]; yon[s] = v[s] / np.maximum(u[s], 1e-9)[:, None]
    return yon


def ucgen_renk(m):
    """üçgen başına ortalama doku rengi (Lab), köşe rengiyle"""
    from cekirdek import doku_oku
    dk = doku_oku(KOK, m.ad)
    h, w = dk.shape[:2]
    F = m.F
    top = np.zeros((len(F), 3))
    A = np.array([(1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4), (2, 2, 0), (2, 0, 2), (0, 2, 2)], float); A /= A.sum(1, keepdims=True)
    for k in A:
        uv = (m.UV[F] * k[None, :, None]).sum(1); c = (m.C[F][:, :, :3] * k[None, :, None]).sum(1)
        p = dk[(np.mod(uv[:, 1], 1) * (h - 1)).astype(int), (np.mod(uv[:, 0], 1) * (w - 1)).astype(int)] / 255.0 * np.clip(c, 0, 1)
        top += np.where(p > 0.04045, ((p + 0.055) / 1.055) ** 2.4, p / 12.92)
    top /= len(A)
    X = top @ np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]]).T / np.array([.9505, 1, 1.089])
    f = np.where(X > 0.008856, np.cbrt(X), 7.787 * X + 16 / 116)
    return np.stack([116 * f[:, 1] - 16, 500 * (f[:, 0] - f[:, 1]), 200 * (f[:, 1] - f[:, 2])], 1)


def kaynak(V):
    """aynı konumdaki köşeler (UV dikişi) tek düğüm"""
    _, g = np.unique(np.round(V, 5), axis=0, return_inverse=True)
    return g.ravel()


def _komsu(V0, F):
    """üçgen komşuluk ağı (ortak kenar; dikişsiz)"""
    import scipy.sparse as sp
    g = kaynak(V0)[F]
    e = np.sort(np.concatenate([g[:, [0, 1]], g[:, [1, 2]], g[:, [2, 0]]]), axis=1)
    t = np.tile(np.arange(len(F)), 3)
    _, ei = np.unique(e[:, 0].astype(np.int64) * (g.max() + 1) + e[:, 1], return_inverse=True)
    A = sp.csr_matrix((np.ones(len(t)), (t, ei)))
    K = (A @ A.T).tocsr(); K.setdiag(0); K.eliminate_zeros(); K.data[:] = 1
    return K


def _surdur(V0, F, n, renk, tohum, izin, aci=0.8, renk_en=9.0):
    """tohum yüzlerinden komşuya, yüzey düzgün (cos ≥ aci) ve renk yakın kaldıkça ilerler; yalnız izin verilen yüzlerde"""
    K = _komsu(V0, F).tocoo()
    s = ((n[K.row] * n[K.col]).sum(1) > aci) & (np.linalg.norm(renk[K.row] - renk[K.col], axis=1) < renk_en) & izin[K.col] & (izin | tohum)[K.row]
    a, b = K.row[s], K.col[s]
    r = tohum.copy()
    for _ in range(200):
        y = b[r[a] & ~r[b]]
        if not len(y):
            break
        r[y] = True
    return r & ~tohum


def _adalar(V0, F, s, uzuv, alan, en_alan=0.045, pay=0.5):
    """s kümesinin bağlı parçalarından küçük (alan m²) ve sınırının çoğu uzuv olanlar"""
    from scipy.sparse.csgraph import connected_components
    K = _komsu(V0, F)
    ix = np.nonzero(s)[0]
    if not len(ix):
        return np.zeros(len(F), bool)
    n, e = connected_components(K[ix][:, ix], directed=False)
    a = np.bincount(e, alan[ix], n)
    dis = np.asarray(K[ix].sum(1)).ravel() - np.asarray(K[ix][:, ix].sum(1)).ravel()
    uz = np.asarray(K[ix] @ uzuv.astype(float)).ravel()
    d = np.bincount(e, dis, n); u = np.bincount(e, uz, n)
    r = np.zeros(len(F), bool)
    r[ix[((a < en_alan) & (u > pay * np.maximum(d, 1e-9)) & (u > 0))[e]]] = True
    return r


def _cogunluk(V0, F, s, bolge, tur=3):
    K = _komsu(V0, F)
    n = np.maximum(np.asarray(K.sum(1)).ravel(), 1)
    s = s.copy()
    for _ in range(tur):
        r = (K @ s.astype(float)) / n
        s = np.where(r > 0.6, True, np.where(r < 0.4, False, s)) & bolge
    return s


def olc(m, kareler=None, J=None, W=None, V=None, atik=None, yon=YON, cift=False, egim=EGIM, s=S, geri=None):
    """Döner: sözlük (kare × yön delik pikselleri, üçgen toplamları). J, W, V: denenen ağırlık/köşe; atik: çizilmeyen üçgenler (maske).
    geri: köşe başına derinlik payı (m): oyunun gölgelendiricisi bacağı bakış doğrultusunda bu kadar geride sınar (isik.gd KOSE); ekrandaki
    yeri değişmez. Görünen yüz bu derinlikle seçilir: tablo ekranda görüleni ölçer.
    Yalnız bölge üçgenleri çizilir (kollar ve baş örtmez: ölçü kolun arkasını da sayar)."""
    V0, N0, isa, snf, renk = hazirla(m)
    J = m.J if J is None else J
    W = m.W if W is None else W
    V = m.V if V is None else V
    kareler = range(len(m.kare)) if kareler is None else kareler
    ny = len(yon)
    B = [bakis(y, egim) for y in yon]
    sec = m.bolge if atik is None else m.bolge & ~atik
    ix = np.nonzero(sec)[0]
    kd, F_ = np.unique(m.F[ix], return_inverse=True)
    F_ = F_.reshape(-1, 3).astype(np.int32)
    nf = len(ix)
    T = np.zeros((len(kareler), ny), np.int64); G = np.zeros_like(T); IY = np.zeros_like(T); YM = np.zeros_like(T); KS = np.zeros_like(T)
    kotu = np.zeros((ny, nf), np.int64); ust = np.zeros((ny, nf), np.int64); iyi = np.zeros((ny, nf), np.int64); bos = np.zeros((ny, nf), np.int64)
    derin = np.zeros((ny, nf))
    cak = []
    Vk, Jk, Wk, V0k = V[kd], J[kd], W[kd], V0[kd]
    N0k, isk, snk, rnk = N0[ix], isa[ix], snf[ix], renk[ix]
    for q, k in enumerate(kareler):
        P = deri(Vk, Jk, Wk, m.MW[k])
        XX = np.stack([P @ b.T for b in B])
        Y = P[:, 1].copy() if zemin(m.kare[k][0]) else np.ones(len(P))
        if geri is not None:
            Nn = normal_kare(m, Jk, Wk, k, kd) if geri.ndim == 2 else None
            for i, b in enumerate(B):
                XX[i, :, 2] += geri_kare(geri[kd], P[:, 1], Nn, b)
            Y -= geri_kare(geri[kd] if geri.ndim == 1 else geri[kd] * [1, 0, 1][:geri.shape[1]], P[:, 1], np.zeros_like(P), B[0]) * np.sin(np.radians(egim))
        cer = np.empty((ny, 4))
        for i in range(ny):
            cer[i, 0] = XX[i, :, 0].min() - .01; cer[i, 1] = XX[i, :, 1].min() - .01
            cer[i, 2] = min(1200, int((XX[i, :, 0].max() + .01 - cer[i, 0]) * s) + 1)
            cer[i, 3] = min(1200, int((XX[i, :, 1].max() + .01 - cer[i, 1]) * s) + 1)
        ca = np.zeros((ny, 60000 if cift else 1), np.int32); cb = np.zeros_like(ca); cn = np.zeros((ny, 1), np.int64)
        T[q], IY[q], G[q], YM[q], KS[q] = _hepsi(XX, Y, F_, V0k, N0k, snk, rnk, isk, cer, s, kotu, ust, iyi, bos, derin, ca, cb, cn)
        if cift:
            for i in range(ny):
                cak.append(np.stack([np.full(cn[i, 0], k), ix[ca[i, :cn[i, 0]]], ix[cb[i, :cn[i, 0]]]], 1))
    def ger(d, ilk=0):
        r = np.zeros(len(m.F), d.dtype); r[ix] = d; return r
    o = dict(T=T, G=G, I=IY, Y=YM, K=KS, S=siluet(m) * (s / S) ** 2, px=s, kotu=ger(kotu.sum(0)), ust=ger(ust.sum(0)), iyi=ger(iyi.sum(0)), bos=ger(bos.sum(0)), derin=ger(derin.max(0)), kareler=list(kareler))
    if cift:
        o["cift"] = np.concatenate(cak) if cak else np.zeros((0, 3), int)
    return o


def zemin(hareket):
    """kişi yerde mi (kökü zeminde): ata binen ve tırmanan dışında hep"""
    return hareket not in ("bin", "tirman")


GERI_KALKAN = 0.35      # uzun cüppenin ayağı ve bacağı: yerdeyken pay yok (durma görüntüsü değişmez), kalktıkça artar; kalkan topuk cüppenin arkasında kalır
GERI_ORTULU = 0.34      # aynısının dinlenmede bütünüyle örtülü yüzü: yerdeyken de geride


KALK_EGIM, KALK_EN, KALK_ES = 1.6, 0.35, 0.10     # açık eteklinin kalkan bacağı (işaret 7-14): köşe durma yüksekliğini KALK_ES'ten çok aşınca pay artar


def geri_kare(geri, y, N, bak):
    """derinlik payı bakış doğrultusunda zemine kalan yolun 0,7'sini aşmaz, yere 3 cm'den yakın köşede yoktur: yürüyenin çizmesi zeminin altına girmez (isik.gd KOSE ile aynı).
    geri iki sütunluysa ikincisi astarın payıdır: yalnız yüzü kameradan öteye bakarken (N: kare normali, bak: bakış matrisi);
    üçüncüsü köşenin durma yüksekliği: bunu aşan bacak kalkmış sayılır"""
    a = geri if geri.ndim == 1 else geri[:, 0]
    y = np.maximum(y, 0)
    kal = np.where(a >= GERI_ORTULU, np.clip(2.5 * (y - 0.12), 0, GERI_KALKAN), 0.0)
    a = np.where(a >= GERI_KALKAN, 0.025, a)
    if geri.ndim == 2 and geri.shape[1] > 2:
        kal = np.maximum(kal, np.clip(KALK_EGIM * (y - geri[:, 2] - KALK_ES), 0, KALK_EN))
    if geri.ndim == 2:
        t = np.clip((N @ bak[2]) / 0.3, 0, 1)
        a = a + geri[:, 1] * t * t * (3 - 2 * t)
    return np.minimum(np.maximum(a, kal), np.maximum(y - 0.03, 0) * 0.7 / max(-bak[2][1], 0.15))


def normal_kare(m, J, W, k, kd=None):
    """köşe normalleri (kişi uzayı) k. karede; kd: yalnız bu köşeler (J, W onlara göre)"""
    N = m.N if kd is None else m.N[kd]
    R = np.zeros_like(N)
    for b in range(J.shape[1]):
        R += np.einsum("nij,nj->ni", m.MW[k][J[:, b], :, :3], N) * W[:, b:b + 1]
    return R / np.maximum(np.linalg.norm(R, axis=1, keepdims=True), 1e-12)


def siluet(m):
    """boşta duran kişinin 8 yöndeki ortalama boy görüntüsü (piksel): oranların paydası"""
    if not hasattr(m, "_sil"):
        P = deri(m.V, m.J, m.W, m.MW[0])
        t = 0
        for y in YON:
            X = P @ bakis(y, EGIM).T
            x0, y0 = X[:, 0].min(), X[:, 1].min()
            w = int((X[:, 0].max() - x0) * S) + 1; h = int((X[:, 1].max() - y0) * S) + 1
            t += int((np.diff(katmanlar(X, m.F, x0, y0, S, w, h)[0]) > 0).sum())
        m._sil = t / len(YON)
    return m._sil


def ozet(m, o):
    """hareket başına: en kötü kare-yön oranı (%), en kötü alan cm², ortalama alan"""
    r = {}
    or_ = o["T"] / o["S"] * 100
    al = o["T"] / o["px"] ** 2 * 1e4
    for q, k in enumerate(o["kareler"]):
        h = m.kare[k][0]
        i = int(or_[q].argmax())
        e = r.setdefault(h, dict(oran=0.0, alan=0.0, goz=0.0, yama=0.0, kesik=0.0, ic=0.0, ort=0.0, n=0, kare=k, yon=0.0))
        e["ort"] += float(al[q].mean()); e["n"] += 1
        e["goz"] = max(e["goz"], float((o["G"][q] / o["S"] * 100).max()))
        e["yama"] = max(e["yama"], float((o["Y"][q] / o["S"] * 100).max()))
        e["kesik"] = max(e["kesik"], float(o["K"][q].max() / o["px"] * 100))
        e["ic"] += float(o["I"][q].mean() / o["S"] * 100)
        if or_[q, i] >= e["oran"]:
            e.update(oran=float(or_[q, i]), alan=float(al[q, i]), kare=int(k), yon=float(YON[i]))
    for e in r.values():
        n = e.pop("n"); e["ort"] /= n; e["ic"] /= n
    return r


def yukle(dizin, ad):
    m = Model(dizin, ad)
    # Bel: Waist bağının ters bağ konumu (GLB'den)
    from glb import oku, acc
    kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
    j, b = oku(os.path.join(kok, "assets/models/g/kadro", ad + ".glb"))
    sk = j["skins"][0]
    ib = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    adl = [j["nodes"][i]["name"] for i in sk["joints"]]
    m.kem_yer = {n: np.linalg.inv(ib[i])[:3, 3] for i, n in enumerate(adl)}
    m.bel_y = m.kem_yer["Waist"][1]
    etek_kemik(m)
    if ad in PELERIN and PEL_KEMIK not in m.kemik:
        p = m.kemik.index("Pelvis")
        m.MW = np.concatenate([m.MW, m.MW[:, p:p + 1]], axis=1); m.M = np.concatenate([m.M, np.zeros((len(m.kare), 1, 3, 4))], axis=1)
        m.kemik = list(m.kemik) + [PEL_KEMIK]; m.nb += 1; m.bacak = np.append(m.bacak, False); m.kol = np.append(m.kol, False)
        m.pel_yeni = True
    return m


# PELERİN: gömlekten ayrı, arkada sarkan pelerin tek uyluğa bağlanmaz (kırışır, bacak içinden geçer); kalçada asılı tek kemikle bütün hâlde salınır.
# Kemik kalçayla katı gider; en geride kalan bacak noktası pelerinin iç yüzünü geçecekse o kadar arkaya döner. Oyunda aynı hesap: g_deri_kumas.gd
PELERIN = ("imparator", "giustiniani2", "macar_elci", "biz_erkek3", "yakovos", "biz_erkek2", "novo_madenci", "latin_kaptan_v", "kolomb")
PEL_KEMIK = "PelerinEtek"
PEL_YOK = 0.08       # etek ucunu bu kadar aşan nokta (m) itmez
PEL_EN = np.radians(80.0)


def pelerin_poz(m, par):
    """her karede PelerinEtek'in deri matrisi. par: c dönme merkezi (ağ uzayı), boy (m), prof (iç yüzün açısı, eşit aralıklı r0..boy), r0, nokta [kemik, x, y, z]"""
    p = m.kemik.index("Pelvis"); c = np.array(par["c"]); o = m.olcek
    KN = [m.kemik.index(q[0]) for q in par["nokta"]]; X = np.array([q[1:4] for q in par["nokta"]], float)
    prof = np.array(par["prof"]); r0, L = par["r0"], par["boy"]; S = np.zeros((len(m.kare), 3, 4)); aci = np.zeros(len(m.kare))
    for f in range(len(m.kare)):
        P = m.MW[f, p]; Mi = np.linalg.inv(P[:, :3])
        W = np.einsum("nij,nj->ni", m.MW[f, KN][:, :, :3], X) + m.MW[f, KN][:, :, 3]
        q = ((W - P[:, 3]) @ Mi.T - c) * o
        ro = np.hypot(q[:, 0], q[:, 1]); fi = np.arctan2(-q[:, 0], -q[:, 1])
        u = np.clip((ro - r0) / (L - r0), 0, 1) * (len(prof) - 1); i = np.minimum(u.astype(int), len(prof) - 2)
        ic = prof[i] + (prof[i + 1] - prof[i]) * (u - i)
        k = np.clip((L + PEL_YOK - ro) / PEL_YOK, 0, 1); k = k * k * (3 - 2 * k)
        a = float(np.clip(((fi - ic) * k * (ro > r0)).max(), 0, PEL_EN)); aci[f] = a
        # geriye dönüş: aşağıdaki nokta -x'e gider
        R = np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1.0]])
        S[f, :, :3] = P[:, :3] @ R; S[f, :, 3] = P[:, :3] @ (c - R @ c) + P[:, 3]
    return S, aci


ETEK_KEMIK = ("L_CalfEtek", "R_CalfEtek")
ETEK_ITME = np.radians(35.0)
ETEK_BOY = 0.85      # etek ucu bileğin bu kadar yukarısında sayılır (dizden bileğe boyun kesri)


def etek_kemik(m):
    """ETEK BALDIRI: diz ekleminde, eteğin diz altını taşıyan iki kemik (oyunda g_deri_kumas.gd etek_guncelle, aynı hesap). Dönüşü uylukla katı gitmek ile
    gerçek baldır arasında, düşeye en yakın yerdedir: yürürken kumaş topukla havaya kalkmaz, sarkar; otururken ve çömelirken baldırla iner.
    Ucu zemini geçecekse baldıra doğru kalkar (diz çökme, yerde oturma). Döküm kemiği zaten taşıyorsa dokunulmaz."""
    if ETEK_KEMIK[0] in m.kemik:
        return
    ek = []
    for y in ("L_", "R_"):
        th, ca = m.kemik.index(y + "Thigh"), m.kemik.index(y + "Calf")
        k0, a0 = m.kem_yer[y + "Calf"], m.kem_yer[y + "Foot"]
        ek.append(np.stack([_etek_poz(m.MW[f, th], m.MW[f, ca], k0, a0) for f in range(len(m.kare))]))
    m.MW = np.concatenate([m.MW] + [e[:, None] for e in ek], axis=1)
    m.M = np.concatenate([m.M, np.zeros((len(m.kare), 2, 3, 4))], axis=1)
    m.kemik = list(m.kemik) + list(ETEK_KEMIK)
    m.nb += 2
    m.bacak = np.append(m.bacak, [True, True]); m.kol = np.append(m.kol, [False, False])


def _etek_poz(T, C, k0, a0):
    olcek = np.cbrt(np.linalg.det(C[:, :3]))
    q, r = np.linalg.qr(T[:, :3]); Rt = q * np.sign(np.diag(r))
    q, r = np.linalg.qr(C[:, :3]); Rc = q * np.sign(np.diag(r))
    K = C[:, :3] @ k0 + C[:, 3]
    d0 = a0 - k0; L = np.linalg.norm(d0) * olcek; d0 = d0 / np.linalg.norm(d0)
    R = Rc @ Rt.T
    ac = np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1))
    if ac < 1e-2:
        x, ek = 0.0, np.array([0.0, 1.0, 0.0])
    else:
        ek = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]); ek /= max(np.linalg.norm(ek), 1e-9)
        u = Rt @ d0
        # asagi . d(x) = c0 + c1 cos x + c2 sin x (kişi uzayında aşağı = -y)
        c0 = -(ek @ u) * ek[1]; c1 = -u[1] - c0; c2 = -np.cross(ek, u)[1]
        rr = np.hypot(c1, c2); xt = np.arctan2(c2, c1)
        f = lambda x: c0 + c1 * np.cos(x) + c2 * np.sin(x)
        x = xt if 0 <= xt <= ac else (0.0 if f(0.0) >= f(ac) else ac)
        lim = np.clip(K[1] / max(ETEK_BOY * L, 1e-6), -1, 1)
        if f(x) > lim and rr > 1e-6:
            x = min(max(x, xt + np.arccos(np.clip((lim - c0) / rr, -1, 1))), ac)
    x = max(x, ac - ETEK_ITME)          # baldır kumaşı arkadan iter: koşarken topuk çok kalkınca kumaş da kalkar
    kx = np.array([[0, -ek[2], ek[1]], [ek[2], 0, -ek[0]], [-ek[1], ek[0], 0]])
    Re = (np.eye(3) + np.sin(x) * kx + (1 - np.cos(x)) * kx @ kx) @ Rt * olcek
    return np.concatenate([Re, (K - Re @ k0)[:, None]], axis=1)


sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tools/model"))

if __name__ == "__main__":
    a = sys.argv[1:]
    dizin = a[0]
    ops = {a[i][2:]: a[i + 1] for i in range(1, len(a) - 1) if a[i].startswith("--")}
    adlar = ops["ad"].split(",") if "ad" in ops else sorted(f[:-5] for f in os.listdir(dizin) if f.endswith(".json"))
    if "parca" in ops:
        k, n = map(int, ops["parca"].split("/")); adlar = adlar[k::n]
    tablo = {}
    for ad in adlar:
        t0 = time.time()
        m = yukle(dizin, ad)
        r = ozet(m, olc(m))
        tablo[ad] = r
        en = max(r.items(), key=lambda e: e[1]["oran"])
        print("%-18s en kötü %-12s %%%.3f göz %%%.3f yama %%%.3f %.1f cm² (kare %d yön %d) | %s  %.1fsn" % (ad, en[0], en[1]["oran"], max(e["goz"] for e in r.values()), max(e["yama"] for e in r.values()), en[1]["alan"], en[1]["kare"], en[1]["yon"],
              " ".join("%s=%.2f" % (h, e["oran"]) for h, e in r.items()), time.time() - t0), flush=True)
    if "cikti" in ops:
        json.dump(tablo, open(ops["cikti"], "w"), ensure_ascii=False, indent=0)
