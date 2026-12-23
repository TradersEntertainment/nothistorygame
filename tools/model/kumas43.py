#!/usr/bin/env python3
"""kumas43.py <poz klasörü> <çıktı klasörü> [--ad a,b] [--parca k/n]
KUMAŞ 43: giysinin içinden çıkan bacak, pantolon, astar (Urban'ın önlüğü, kaftanlar). Kök: giysi köşesi ile altındaki bacak ayrı
kemiklere bağlı (Tripo'nun bağlaması + g_deri.gd ETEK AĞIRLIĞI eteği leğene çekiyor); bacak öne gidince kumaş geride kalıyor.
Girdi: tests/_kumas43/poz_dok.gd dökümü (oyunun giydirdiği ağ, son ağırlıklar, oyunun kendi pozları).
Çözüm, delinen yerle sınırlı:
 1. BACAK ALANI: her kumaş köşesi için altındaki bacağın ağırlığı (yakında gerçek bacak yüzü, uzakta uyluk/baldır ekseni), kumaş ağında
    uyumlu yayılımla yumuşak (iki bacak arası, bel ve diz geçişi yırtılmaz).
 2. α ALANI: oyunun pozlarında delinen kumaş köşesinde artar, çevresine yumuşak iner; ağırlık = eski ile bacak alanı arasında α.
 3. ASTAR ve KAPAK (dinlenmede görünmeyen iç yüz) yanındaki dış yüzün ağırlığını alır: dış yüzle birlikte gider.
 4. Kumaşın altında görünmeyen bacak yüzü gerekirse eksenine doğru en çok birkaç cm çekilir (görünen yerde 0).
 5. Dinlenmede görünmeyen ve pozlarda ancak delerek görünen iç üçgen (astar kıvrımı, köprü, gizli bacak) atılır.
Görünen köşenin konumu, UV, renk, doku, siluet (dinlenme duruşu), yüz, el, ayak DEĞİŞMEZ. Çıktı: <ad>.kum (kumas43_paketle.py oyun verisine çevirir)."""
import os
import sys
import json
import time
import numpy as np
import scipy.sparse as sp
import scipy.sparse.linalg as sl
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tests/_kumas43"))
import olc


def ss(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


GERI, GERI_AYAK, GERI_GIZLI, GERI_ASTAR = 0.10, 0.025, 0.12, 0.10      # scripts/level/isik.gd KOSE ile aynı


PAY = (GERI, GERI_AYAK, GERI_GIZLI, GERI_ASTAR, 0.02, olc.GERI_KALKAN, olc.GERI_ORTULU)      # işaret 0..6 (köşe alfası 240 + işaret): isik.gd KOSE ile aynı
DUR_YITIK = 0.05     # durma duruşunda yüzün görünen alanının en çok bu kadarı payla örtülebilir


def isaret(m, A=None, kural="yeni", yitik=DUR_YITIK, butun=True):
    """düğüm başına derinlik işareti (-1 yok): 0 bacak ve ayak yüzü, 1 ayak (0 dururken görüntüyü bozuyorsa), 2 dinlenmede hiç görünmeyen bacak, 3 giysinin dış yüzü (yalnız kameraya
    sırtı dönükken; astar 0), 4 küçük pay. EMNİYET: durma ve konuşmada görüntüyü değiştiren pay küçülür, yine değiştiriyorsa kalkar (yanlışlıkla bacak
    sayılmış kuşak ucu, kürk şerit, etek astarına yakın paça önde kalır). 5: kapalı cüppede (bacak hiç görünmez, yalnız ayakkabı burnu) ayağın ve
    bacağın payı yükseldikçe büyür: kalkan topuk cüppeden çıkmaz. 6: aynısı, dinlenmede örtülü olanlar (baştan geride).
    kural "çift": çift katlı eteğin içe bakan katı bacakla birlikte, dış katı hiç; "eski": yalnız bacak (0-2) ve astar (3); "yok": pay yok. Hangisi: isaret_sec (model başına ölçülür)"""
    A = A or Ag(m)
    if hasattr(A, "_isr"):
        return A._isr
    # İÇERİDEN BAKIŞ: açık ceketin, yırtmaçlı kaftanın iç yüzü görünürken bacakla kumaşın gerçek sırası korunmalı (yalnız bacak geri alınırsa
    # arkadaki kumaş kotun içinden görünür). Astar bacakla aynı payı alır, dış kumaş yalnız arkası kameraya dönükken (sınıf 3).
    r = np.where(A.bacak, np.where(A.gizli_bacak & ~A.ayak, 2, 0), np.where(A.astar, 0, np.where(A.kumas, 3, -1)))
    if kural == "çift":
        # çift katlı etek: içe bakan kat bacakla aynı payı alır; içinde kat bulunan dış yüzün arkası zaten görünmez, kıvrımdaki eğik normal yüzünden geri itilmesin
        ku = A.kumas | A.astar; yn = (A.N * A.dis_yon).sum(1); ic_ = ku & ((yn < -0.2) | (A.N[:, 1] < -0.6)); r[ic_] = 0
        dk = np.nonzero(ku & ~ic_)[0]; ik = np.nonzero(ic_)[0]
        if len(dk) and len(ik):
            u, j = cKDTree(A.X[ik]).query(A.X[dk], k=min(6, len(ik))); u, j = u.reshape(len(dk), -1), j.reshape(len(dk), -1)
            r[dk[((u < IC_KAT) & ((A.N[ik[j]] * A.N[dk][:, None]).sum(2) < 0.0)).any(1)]] = -1
    elif kural != "yeni":
        r = np.where(A.bacak & (kural == "eski"), r, np.where(A.astar & (kural == "eski"), 3, -1))
    if kapali(m):
        r = np.where((r >= 0) & (r <= 2), 6, r)
    if kural != "yok":
        r[(A.pel > 0.5) & (A.kumas | A.astar) & (A.N[:, 0] > 0.0)] = 0      # pelerinin öne, bacağa bakan iç yüzü bacakla aynı payı alır: bacağın önüne geçmesin
    renk = m._haz[4]
    kar = [i for i, k in enumerate(m.kare) if k[0] in ("dur", "konus")][::4]
    F = A.F
    # ayağın payı bütündür: taban, çorap, terlik, toka aynı payı alır (yalnız taban geri alınırsa içteki çorap tabanın önüne geçer); sınıf ayak ayak düşer
    sag = A.X[:, 2] > (A.eksen["L_"][0][2] + A.eksen["R_"][0][2]) * 0.5
    ab = ayak_butun(A) if butun else A.ayak
    ayaklar = [ab & sag, ab & ~sag] if not A.yerde else []
    if ayaklar and butun and kural != "yok":
        r[ab] = 0
    onb = A.__dict__.setdefault("_ust_onb", {})          # paysız görüntü bütün kurallarda aynıdır
    for tur in range(5):
        g = pay_koy(r)[A.g]
        gor = np.zeros(len(F)); yit = np.zeros(len(F))
        for k in kar:
            P = olc.deri(m.V, m.J, m.W, m.MW[k]); N = olc.normal_kare(m, m.J, m.W, k)
            for eg in (0.0, 15.0, 35.0):
                for y in np.arange(12) * 30.0:
                    B = olc.bakis(y, eg); X = P @ B.T
                    x0, y0 = X[:, 0].min(), X[:, 1].min()
                    w = int(np.ptp(X[:, 0]) * 160) + 2; h = int(np.ptp(X[:, 1]) * 160) + 2
                    if (k, eg, y) not in onb:
                        onb[(k, eg, y)] = _ust(X, m.F, x0, y0, w, h)
                    a = onb[(k, eg, y)]
                    X[:, 2] += olc.geri_kare(g, P[:, 1], N, B)
                    b = _ust(X, m.F, x0, y0, w, h)
                    q = a >= 0
                    gor += np.bincount(a[q], minlength=len(F))
                    q &= a != b
                    q[q] = np.linalg.norm(renk[a[q]] - renk[b[q]], axis=1) > olc.RENK_ESIK
                    yit += np.bincount(a[q], minlength=len(F))
        d = np.zeros(A.n); t = np.zeros(A.n)
        for c in range(3):
            np.add.at(d, F[:, c], yit); np.add.at(t, F[:, c], gor)
        kot = (r >= 0) & (d > yitik * t) & (d > 120 * yitik)
        for q in ayaklar:
            if (q & (r >= 0)).any():
                kot[q] = (r[q] >= 0) & (d[q].sum() > yitik * t[q].sum()) & (d[q].sum() > 240 * yitik)
        if not kot.any():
            break
        r = np.where(kot, np.where(A.astar & (r == 0), 3, np.where((r == 3) | A.astar, -1, np.where(r == 6, 5, np.where(r == 5, 1, np.where((r == 0) & ab & (tur < 3), 1, np.where((r == 4) | (r == 1) | (tur >= 2), -1, 4)))))), r)
    if m.ad in KALKAN_MODEL and kural != "yok":
        r = kalkan(m, A, r)
    A._isr = r
    return r


KALKAN_MODEL = {"sipahi", "macar_elci", "baltaoglu", "sehzade2", "karaca_bey", "tolga2", "usta_mahmud", "vlad_cocuk", "tolga_fessiz", "evliya", "asker_yeniceri", "cemil",
                "marcopolo", "fesli_efendi", "galileo", "galata_ikiz", "biz_erkek", "urban", "tolga_kaftan"}      # etek kısa, topuk etek ucunun üstüne kalkıyor: kalkan bacak eteğin arkasında kalır


def kapali(m):
    """yere yakın kapalı cüppe: etek ucu bileğin çevresinde, ucun üstünde görünen bacak yok"""
    al = np.linalg.norm(np.cross(m._haz[0][m.F[:, 1]] - m._haz[0][m.F[:, 0]], m._haz[0][m.F[:, 2]] - m._haz[0][m.F[:, 0]]), axis=1)
    k = m.kumas & ~m.gizli & (np.abs(m._haz[1][:, 1]) < 0.7); y = m.orta0[:, 1]
    if m.dolu_oran < 0.6 or not k.any():
        return False
    uc = olc._agirlikli(y[k], al[k], 0.05)
    return uc < 0.25 and al[m.uzuv & ~m.gizli & (y > uc + 0.04)].sum() < 0.04 * al[k].sum()


KOPRU_YUZ, KOPRU_TOP = 1.5, 10.0     # durma karesinde atılan köprünün değiştirebileceği piksel (160 px/m, bakış başına): yüz başına, toplam (~4 cm²)


def kopru(m, A):
    """ayakkabıyı ya da paçayı etek ucuna diken üçgenler (bir köşesi bacakta, öbürü kumaşta): adım açılınca lastik gibi uzar, cüppenin üstünde
    ince şerit olarak görünür. Durma ve konuşmada atılması görüntüyü değiştirmeyenler atılır."""
    F = A.F
    b = A.bacak[F].sum(1)
    q = m.bolge & (b > 0) & (b < 3) & (m.orta0[:, 1] < A.uc + 0.15)
    if A.yerde:                  # cüppenin altını kapatan kapak: dinlenmede kıyısı azıcık görünse de köprü gibi sınanır
        q |= m.bolge & (b == 0) & (m._haz[1][:, 1] < -0.5) & (m.orta0[:, 1] < A.uc + 0.15)
    if not A.uzun or not q.any():
        return np.zeros(len(F), bool)
    renk = m._haz[4]; g = bacak_payi(m, A)
    kar = [i for i, k in enumerate(m.kare) if k[0] in ("dur", "konus")][::4]
    for tur in range(4):
        fark = np.zeros(len(F)); nb = 0
        Fk = np.where(q[:, None], 0, m.F)
        for k in kar:
            P = olc.deri(m.V, m.J, m.W, m.MW[k]); N = olc.normal_kare(m, m.J, m.W, k)
            for eg in (0.0, 15.0):
                for y in np.arange(12) * 30.0:
                    B = olc.bakis(y, eg); X = P @ B.T
                    x0, y0 = X[:, 0].min(), X[:, 1].min()
                    w = int(np.ptp(X[:, 0]) * 160) + 2; h = int(np.ptp(X[:, 1]) * 160) + 2
                    X[:, 2] += olc.geri_kare(g, P[:, 1], N, B)
                    a = _ust(X, m.F, x0, y0, w, h); c = _ust(X, Fk, x0, y0, w, h)
                    d = (a != c) & (a >= 0); d[d] = (c[d] < 0) | (np.linalg.norm(renk[a[d]] - renk[c[d]], axis=1) > olc.RENK_ESIK)
                    fark += np.bincount(a[d], minlength=len(F)); nb += 1
        fark /= max(nb, 1)
        kal = q & (fark > KOPRU_YUZ)
        kalan = np.nonzero(q & ~kal)[0]; kalan = kalan[np.argsort(fark[kalan])]
        kal[kalan[np.cumsum(fark[kalan]) > KOPRU_TOP]] = True
        if not kal.any():
            break
        q &= ~kal
    return q


KOPRU_UZAMA = 1.7


AYAK_GOR, AYAK_YAKIN = 0.5, 0.05


def ayak_ici(m, A):
    """yere uzanan cüppede dinlenmede hiç görünmeyen ayakkabı arkası ve kapak dili: içi boş (bilek üretilmemiş), ayak kalkınca açık halka gibi
    çıkar. Görünen ayakkabı yüzüne 5 cm'den uzak olanlar atılır; yakındakiler kalır (öne uzanan ayak yarım görünmesin)."""
    F = m.F; b = A.bacak[A.F].any(1) & m.bolge
    if not A.yerde or not b.any():
        return np.zeros(len(F), bool)
    say = np.zeros(len(F)); nb = 0; g = bacak_payi(m, A)
    for k in [i for i, q in enumerate(m.kare) if q[0] in ("dur", "konus")][::4]:
        P = olc.deri(m.V, m.J, m.W, m.MW[k]); N = olc.normal_kare(m, m.J, m.W, k)
        for eg in (0.0, 15.0):
            for y in np.arange(12) * 30.0:
                B = olc.bakis(y, eg); X = P @ B.T; x0, y0 = X[:, 0].min(), X[:, 1].min()
                X[:, 2] += olc.geri_kare(g, P[:, 1], N, B)
                a = _ust(X, F, x0, y0, int(np.ptp(X[:, 0]) * 160) + 2, int(np.ptp(X[:, 1]) * 160) + 2)
                say += np.bincount(a[a >= 0], minlength=len(F)); nb += 1
    gor = b & (say / nb > AYAK_GOR)
    if not gor.any():
        return b & (m.orta0[:, 1] < A.bilek + 0.10)
    return b & ~gor & (cKDTree(m.orta0[gor]).query(m.orta0)[0] > AYAK_YAKIN)


def uzama(m, c):
    """yüz başına en uzun kenarın yürürken ve koşarken dinlenmeye göre en çok uzaması (en az 4 cm'lik kenar)"""
    F = m.F; r = np.zeros(len(F))
    boy = lambda P: np.stack([np.linalg.norm(P[F[:, a]] - P[F[:, b]], axis=1) for a, b in ((0, 1), (1, 2), (2, 0))]).max(0)
    b0 = np.maximum(boy(c.A.V0), 0.01)
    for i in [i for i, k in enumerate(m.kare) if k[0] in ("yuru", "kos")][::2]:
        b = boy(olc.deri(c.V, c.J, c.W, m.MW[i])); r = np.maximum(r, np.where(b > 0.04, b / b0, 0))
    return r


def ayak_butun(A):
    """ayağın bütünü: ayak sınıfı ile bilekten aşağıdaki bacak yüzü"""
    return A.ayak | (A.bacak & (A.X[:, 1] < A.bilek + 0.03))


def ic_sira(m, A, e, r, kareler, s=135.0):
    """derinlik payının bacağın KENDİ içinde sırayı bozduğu alan (kare başına en kötü yön, silüetin %'si): içteki çorap tabanın önüne geçmesin"""
    g = pay_koy(r)[A.g]; renk = m._haz[4]; bc = A.bacak[A.F].sum(1) >= 2; F = m.F[~e["atik"]]; no = np.nonzero(~e["atik"])[0]; c = []
    for k in kareler:
        P = olc.deri(e["V"], e["J"], e["W"].astype(float), m.MW[k]); N = olc.normal_kare(m, e["J"], e["W"], k); en = 0.0
        for eg in (0.0, 15.0):
            for y in np.arange(8) * 45.0:
                B = olc.bakis(y, eg); X = P @ B.T; x0, y0 = X[:, 0].min(), X[:, 1].min()
                w = int(np.ptp(X[:, 0]) * s) + 2; h = int(np.ptp(X[:, 1]) * s) + 2
                a = _ust(X, F, x0, y0, w, h, s); X[:, 2] += olc.geri_kare(g, P[:, 1], N, B); b = _ust(X, F, x0, y0, w, h, s)
                q = (a >= 0) & (a != b); i, j = no[a[q]], no[b[q]]
                z = bc[i] & bc[j]; z[z] = np.linalg.norm(renk[i[z]] - renk[j[z]], axis=1) > olc.RENK_ESIK
                en = max(en, 100.0 * z.sum() / max((a >= 0).sum(), 1))
        c.append(en)
    return np.array(c)


def dur_fark(m, A, e, r, s=160.0):
    """durma ve konuşmada payın ve atılan yüzün değiştirdiği alan (aynı ağın paysız hâline göre; rengi ayrı yüz; 1 piksellik kenar oynaması sayılmaz), kare başına en kötü yönün ortalaması, %"""
    from scipy.ndimage import binary_opening
    g = pay_koy(r)[A.g]; renk = m._haz[4]; no = np.nonzero(~e["atik"])[0]; F = m.F[no]; c = []
    for k in [i for i, q in enumerate(m.kare) if q[0] in ("dur", "konus")][::5]:
        P = P0 = olc.deri(e["V"], e["J"], e["W"].astype(float), m.MW[k]); N = olc.normal_kare(m, e["J"], e["W"], k); en = 0.0
        for y in np.arange(8) * 45.0:
            B = olc.bakis(y, 12.0); X0 = P0 @ B.T; x0, y0 = X0[:, 0].min(), X0[:, 1].min(); w = int(np.ptp(X0[:, 0]) * s) + 2; h = int(np.ptp(X0[:, 1]) * s) + 2
            a = _ust(X0, m.F, x0, y0, w, h, s); X = P @ B.T; X[:, 2] += olc.geri_kare(g, P[:, 1], N, B); b = _ust(X, F, x0, y0, w, h, s); q = (a >= 0) | (b >= 0); i = np.maximum(b, 0)
            f = q & ((a < 0) | (b < 0)); z = (a >= 0) & (b >= 0) & (a != no[i]); f[z] = np.linalg.norm(renk[a[z]] - renk[no[i[z]]], axis=1) > olc.RENK_ESIK
            en = max(en, 100.0 * binary_opening(f.reshape(h, w), np.ones((2, 2))).sum() / max((a >= 0).sum(), 1))
        c.append(en)
    return float(np.mean(c))


def dur_ceza(m, A, e, r, p, t):
    """durma cezası: delinme sayısının artışı yerine görüntünün hamdan farkı (gözle fark edilmeyen ceza almasın)"""
    p["puan"] -= 2.0 * sum(max(p["har"].get(h, 0.0) - t["har"].get(h, 0.0) - 0.03, 0.0) for h in ("dur", "konus"))
    p["dur_fark"] = dur_fark(m, A, e, r); p["puan"] += 1.5 * max(p["dur_fark"] - 0.15, 0.0)


DIK = ("dur", "konus", "kalkis", "yuru", "yuru_hizli", "kos", "durus")


def yirtik(m, A, e, kareler, s=135.0):
    """atılan yüzlerin açtığı, görünen kenarlar (kare başına en kötü yön; 1 cm enli şerit gibi, silüetin %'si). Etek ucunun kendi çizgisi sayılmaz"""
    F = A.F; at = e["atik"]; r = np.zeros(len(kareler))
    if not at.any():
        return r
    k_ = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), axis=1); yuz = np.tile(np.arange(len(F)), 3)
    an = k_[:, 0].astype(np.int64) * A.n + k_[:, 1]; ac = np.unique(an[at[yuz]])
    dis = A.kumas[F].all(1) & (np.abs(m._haz[1][:, 1]) < 0.6) & ~m.gizli          # dış kumaşın kenarı: etek ucu
    q = ~at[yuz] & np.isin(an, ac) & ~dis[yuz]
    if not q.any():
        return r
    ilk = np.zeros(A.n, int); ilk[A.g[::-1]] = np.arange(len(A.g))[::-1]
    _, i = np.unique(an[q], return_index=True); a, b = ilk[k_[q][i]].T; Fk = m.F[~at]
    for j, k in enumerate(kareler):
        P = olc.deri(e["V"], e["J"], e["W"].astype(float), m.MW[k])
        for y in np.arange(8) * 45.0:
            X = P @ olc.bakis(y, 12.0).T; x0, y0 = X[:, 0].min(), X[:, 1].min(); w = int(np.ptp(X[:, 0]) * s) + 2; h = int(np.ptp(X[:, 1]) * s) + 2
            bas, fz, ft, fb = olc.katmanlar(X, Fk, x0, y0, s, w, h); z = np.full(w * h, 1e9); do = np.nonzero(np.diff(bas) > 0)[0]; z[do] = fz[bas[do]]
            say = 0.0
            for t in (0.2, 0.5, 0.8):
                O = X[a] * (1 - t) + X[b] * t; pk = ((O[:, 1] - y0) * s).astype(int) * w + ((O[:, 0] - x0) * s).astype(int)
                say += (np.hypot(*(X[a] - X[b])[:, :2].T) * (O[:, 2] < z[np.clip(pk, 0, w * h - 1)] + 0.012)).sum() / 3
            r[j] = max(r[j], 100.0 * say * 0.01 / max(len(do) / s ** 2, 1e-6))
    return r


def _ust(X, F, x0, y0, w, h, s=160.0):
    """piksel başına en yakın üçgen (-1 boş)"""
    bas, fz, ft, fb = olc.katmanlar(X, F, x0, y0, s, w, h)
    r = np.full(w * h, -1, np.int64); d = np.nonzero(np.diff(bas) > 0)[0]; r[d] = ft[bas[d]]
    return r


KALKAN = 7           # işaret 7-14: açık eteklinin görünen bacağı; durma yüksekliği (işaret - 7) x 10 cm. Kalkan baldır eteğin arkasında kalır


def pay_koy(r):
    """işaret -> [her zaman, yalnız sırtı dönükken, durma yüksekliği (kalkınca pay artar; 9: artmaz)] (m)"""
    p = np.array(PAY + (GERI,) * 8 + (0.0,))
    return np.stack([np.where(r == 3, 0.0, p[r]), np.where(r == 3, GERI_ASTAR, 0.0), np.where(r >= KALKAN, (r - KALKAN) * 0.1, 9.0)], 1)


def kalkan(m, A, r):
    """görünen bacağın (işaret 0 ve ayak) işaretini durma yüksekliğine göre 7-14 yapar"""
    ay = A.Y0[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1) > 0.3
    q = A.bacak & (r == 0) | ((r == 1) & A.ayak)
    return np.where(q, KALKAN + np.where(ay & A.bacak, 1, np.clip(np.round(A.X[:, 1] / 0.1), 1, 7)).astype(int), r)      # ayak bütün: tek yükseklik


def bacak_payi(m, A=None):
    """köşe başına derinlik payı (m), üç sütun: her zaman; yalnız yüzü kameradan öteye bakarken (astar); durma yüksekliği (kalkan bacak)"""
    A = A or Ag(m)
    return pay_koy(isaret(m, A))[A.g]


PEL_RAMPA = 0.34     # pelerin kemiğinin ağırlığı belden aşağı bu yolda 0'dan 1'e çıkar (m)
PEL_YUM = 12
PEL_PAY = 0.015      # bacakla pelerinin iç yüzü arasında kalan boşluk (m)


def pelerin_sec(m, A):
    """kumaş ve astar düğümünün pelerinden olma payı (0-1): gömleğin ön yüzünden 0, gömlek ucunun altında arkada sarkandan 1, arası ağ üstünde yayılır"""
    q = np.nonzero((A.kumas | A.astar) & (A.X[:, 1] < m.bel_y * m.olcek + 0.05))[0]
    yer = np.full(A.n, -1); yer[q] = np.arange(len(q)); P = A.X[q]
    xa, zc = [np.mean([A.eksen[y][0][k] for y in ("L_", "R_")]) for k in (0, 2)]
    on = (P[:, 0] > xa + 0.03) & (np.abs(P[:, 2] - zc) < 0.2) & ~A.astar[q]
    uc = np.percentile(P[on, 1], 4) if on.any() else m.bel_y * m.olcek - 0.2
    ar = (P[:, 1] < uc - 0.05) & (P[:, 0] < xa + 0.02) & (A.uzak[q] > 0.13)
    a, b = yer[A.E].T; s = (a >= 0) & (b >= 0); a, b, w = a[s], b[s], 0.01 / np.maximum(A.L[s], 0.004)
    K = sp.coo_matrix((np.r_[w, w], (np.r_[a, b], np.r_[b, a])), shape=(len(q),) * 2).tocsr()
    g = np.where(on | ar, 50.0, 1e-7)
    r = sl.spsolve((sp.diags(np.asarray(K.sum(1)).ravel() + g) - K).tocsc(), g * np.where(ar, 1.0, 0.0) + 1e-7 * 0.5 * ~(on | ar))
    # arkada sarkan parçası olmayan kopuk parça (çizme koncu, kuşak ucu) pelerin değildir
    from scipy.sparse.csgraph import connected_components
    nc, e = connected_components(K, directed=False); say = np.bincount(e, ar, nc)
    o = np.zeros(A.n); o[q] = ss((r - 0.3) / 0.3) * (say[e] > 5)
    return o, uc


def pelerin_kur(m, A):
    """pelerin düğümlerinin dinlenme ağırlığı PelerinEtek kemiğine geçer, kemiğin pozları (olc.pelerin_poz) hesaplanır"""
    p, uc = pelerin_sec(m, A); ko = m.olcek
    bel = m.bel_y * ko; X = A.X
    xa, zc = [np.mean([A.eksen[y][0][k] for y in ("L_", "R_")]) for k in (0, 2)]
    zl = np.minimum(*[np.abs(X[:, 2] - A.eksen[y][1][2]) for y in ("L_", "R_")])
    ic = (p > 0.9) & (zl < 0.08) & (X[:, 0] < xa)          # bacakların tam arkası (aradaki kıvrım sayılmaz)
    c = np.array([X[ic & (X[:, 1] > bel - 0.12)][:, 0].mean() if (ic & (X[:, 1] > bel - 0.12)).any() else xa - 0.12, bel, zc])
    d = X - c; ro = np.hypot(d[:, 0], d[:, 1]); fi = np.arctan2(-d[:, 0], -d[:, 1])
    L = float(np.percentile(ro[p > 0.7], 97)); r0 = 0.30; r_ = np.linspace(r0, L, 7); prof = []
    for r in r_:
        s = ic & (np.abs(ro - r) < 0.07); prof.append(float(np.percentile(fi[s], 25)) if s.sum() > 2 else np.nan)
    prof = np.array(prof); s = np.isfinite(prof); prof = np.interp(r_, r_[s], prof[s]) - PEL_PAY / r_
    # iten noktalar: çizmenin ve baldırın arka yüzü, gömleğin arka ucu (uyluğun yarısıyla gider)
    nk = []
    for y, yon in (("L_", 1), ("R_", -1)):
        h, k, f = A.eksen[y]; sag = (X[:, 2] - zc) * np.sign(h[2] - zc) > 0
        ay = np.nonzero((A.ayak | A.bacak & (X[:, 1] < f[1] + 0.02)) & sag & (p < 0.2))[0]
        for i in dict.fromkeys(int(ay[(X[ay][:, :2] @ np.array(v)).argmax()]) for v in ((-1, 0), (-1, -0.6), (0, -1), (1, -0.6), (-0.6, 0.6)) if len(ay)):
            nk.append((y + "Foot", X[i]))
        for t in (0.1, 0.35, 0.6, 0.85):
            e = k + (f - k) * t; s = np.nonzero(A.bacak & sag & (np.abs(X[:, 1] - e[1]) < 0.05))[0]
            nk.append((y + "Calf", X[s[X[s][:, 0].argmin()]] if len(s) else e - [0.06, 0, 0]))
        s = np.nonzero((p < 0.2) & A.kumas & sag & (X[:, 0] < xa) & (np.abs(X[:, 2] - h[2]) < 0.1) & (X[:, 1] < uc + 0.06))[0]
        if len(s):
            nk.append((y + "Thigh", X[s[X[s][:, 0].argmin()]]))
    m.pel_par = dict(c=(c / ko).tolist(), boy=L, r0=r0, prof=prof.tolist(), nokta=[[a, *(b / ko).tolist()] for a, b in nk])
    if getattr(m, "pel_yeni", False):
        # durma ve konuşmada pelerin yerinden oynamaz
        _, a = olc.pelerin_poz(m, m.pel_par); a = max([0.0] + [q for q, z in zip(a, m.kare) if z[0] in ("dur", "konus")])
        m.pel_par["prof"] = [q + a for q in m.pel_par["prof"]]
        S, m.pel_aci = olc.pelerin_poz(m, m.pel_par); m.MW[:, m.kemik.index(olc.PEL_KEMIK)] = S
    # ağırlık: kolla inen pay kalır; bacak payı kalçaya, belden aşağısı pelerin kemiğine
    ki = m.kemik.index; Y = A.Y0; pv = ki("Pelvis"); le = np.array([("Thigh" in q or "Calf" in q or "Foot" in q or "Toe" in q) for q in m.kemik])
    # kol ağırlığı komşudan komşuya sıçrıyorsa (Kolomb) salınınca diken olur: pelerin boyunca yumuşatılır
    a, b = A.E.T; w = 1 / np.maximum(A.L, 0.004); u = p > 0.5
    M = sp.csr_matrix((np.r_[w, w], (np.r_[a, b], np.r_[b, a])), (A.n, A.n)); M = sp.diags(1 / np.maximum(np.asarray(M.sum(1)).ravel(), 1e-9)) @ M
    Y = Y.copy()
    for _ in range(PEL_YUM):
        Y[u] = 0.5 * Y[u] + 0.5 * (M @ Y)[u]
    in_ = ss((bel + 0.05 - X[:, 1]) / 0.12)
    Z = Y.copy(); b_ = Z[:, le].sum(1) * in_; Z[:, le] *= (1 - in_)[:, None]; Z[:, pv] += b_
    w = ss((bel - X[:, 1]) / PEL_RAMPA)
    kl = Z[:, m.kol].sum(1); g = ~m.kol; Z[:, g] *= (1 - w)[:, None]; Z[:, ki(olc.PEL_KEMIK)] += w * (1 - kl)
    A.Y0 = A.Y0 * (1 - p[:, None]) + Z * p[:, None]
    A.pel = p


def pay_oku(m, A, d):
    """çözümün (npz) seçtiği işaretle derinlik payı"""
    if "isr" in d:
        A._isr = d["isr"]
    return bacak_payi(m, A)


KURALLAR = (("çift", 0.05, 1, 1), ("çift", 0.015, 0, 1), ("çift", 0.004, 0, 1), ("yeni", 0.05, 0, 1), ("eski", 0.05, 0, 1), ("yok", 0.0, 0, 1))      # (kural, durma sınırı, ham ağda da denensin, ayağın payı bütün)


def bacak_ham(m, A, d):
    """görünen bacak ve ayağın BÜTÜNÜ (taban, topuk içi: gizli olsa da) hiç değişmez; çözümden sonra bacak sayılan ada da ham hâline döner.
    Topuğun gizli düğümü etek kemiğine bağlı kalırsa ayak kalkınca taban iğne gibi uzar"""
    q = (A.bacak & (~A.gizli_bacak | ayak_butun(A)))[A.g]
    d["J"] = np.where(q[:, None], m.J, d["J"]); d["W"] = np.where(q[:, None], m.W, d["W"]).astype(np.float32); d["V"] = np.where(q[:, None], m.V, d["V"])
    return q


def isaret_sec(dz, ck, ad):
    """çözülmüş modelde (ck/<ad>.npz; yoksa ağ değişmemiştir) derinlik payı kurallarını ölçer, en iyi puanlıyı npz'ye yazar. Kötüleşme cezası HAM modele göredir"""
    m = olc.yukle(dz, ad); A = Ag(m); y = os.path.join(ck, ad + ".npz")
    d = dict(np.load(y)) if os.path.exists(y) else dict(J=m.J, W=m.W.astype(np.float32), V=m.V, atik=np.zeros(len(m.F), bool))
    ham = dict(J=m.J, W=m.W.astype(np.float32), V=m.V, atik=np.zeros(len(m.F), bool))
    d["atik"] = d["atik"] & ~taban_yuzu(m, A)
    q = bacak_ham(m, A, d)
    d["atik"] = d["atik"] & ~(m.uzuv & q[m.F].all(1))
    ks = range(1, len(m.kare), 3); t = puan(m, A, olc.olc(m, ks, s=135.0), m.J, m.W, m.V); en = None; dok = []; gorulen = set()
    for kural, yit, hm, bt in KURALLAR:
        if hasattr(A, "_isr"):
            del A._isr
        r = isaret(m, A, kural, yit, bool(bt))
        if r.tobytes() in gorulen:
            continue
        gorulen.add(r.tobytes())
        for ag, e in (("çözüm", d), ("ham", ham)):
            if ag == "ham" and (not hm or not os.path.exists(y) or m.ad in olc.PELERIN):
                continue
            o = olc.olc(m, ks, e["J"], e["W"], V=e["V"], atik=e["atik"], geri=pay_koy(r)[A.g], s=135.0)
            p = puan(m, A, o, e["J"], e["W"], e["V"], t); p["ic_sira"] = float(ic_sira(m, A, e, r, ks[::4]).mean()); p["puan"] += p["ic_sira"]; dur_ceza(m, A, e, r, p, t); dok.append(p)
            if en is None or p["puan"] < en[0] - 0.01:
                en = (p["puan"], r, kural + ("" if bt else "-taban"), yit, o, p, ag)
    # atılan iç yüz: çözümdeki gibi / etek kapağı yerinde / hiçbiri. Ağırlıklar düzelince çoğu modelde atmaya gerek kalmaz; oturuşta kapağın yeri boş kalmaz
    if en[6] == "çözüm" and d["atik"].any():
        dik = np.array([m.kare[k][0] in DIK for k in ks]); say = []
        for an, at in (("hepsi", d["atik"]), ("kapaklı", d["atik"] & ~A.kapak), ("atılan yok", np.zeros(len(m.F), bool))):
            e = dict(d, atik=at); o = olc.olc(m, ks, e["J"], e["W"], V=e["V"], atik=at, geri=pay_koy(en[1])[A.g], s=135.0); p = puan(m, A, o, e["J"], e["W"], e["V"], t)
            p["ic_sira"] = float(ic_sira(m, A, e, en[1], ks[::4]).mean()); ic = o["I"].mean(1) / o["S"] * 100
            p["yirtik"] = float(yirtik(m, A, e, ks[::2]).mean()); p["puan"] += p["ic_sira"] + 0.35 * float((p["w"] * dik) @ ic) + 1.5 * p["yirtik"]; dur_ceza(m, A, e, en[1], p, t); say.append((p["puan"], an, at, o, p))
        sec = say[-1]
        for q in say[1::-1]:
            if q[0] < sec[0] - 0.02:
                sec = q
        d["atik"] = sec[2]; en = (en[0], en[1], en[2] + " " + sec[1], en[3], sec[3], sec[4], en[6]); dok += [q[4] for q in say]
    if t["puan"] < en[0] + 0.01 and m.ad not in olc.PELERIN:
        if os.path.exists(y):
            os.remove(y)
        return "%-18s HAM puan %.3f (en iyi %s %s %.3f)" % (ad, t["puan"], en[6], en[2], en[0])
    d = dict(ham if en[6] == "ham" else d); d["isr"] = en[1]; d["kural"] = "%s %s %.3f" % (en[6], en[2], en[3]); np.savez_compressed(y, **d)
    json.dump(olc.ozet(m, en[4]), open(os.path.join(ck, ad + ".json"), "w"))
    return "%-18s %s %s %.3f puan ham %.3f > %.3f | %s | %s" % (ad, en[6], en[2], en[3], t["puan"], en[0], " ".join("%.2f(%.2f,%.2f,d%.2f%s)" % (p["puan"], p["geri"], p["ic_sira"], p["dur_fark"], ",y%.2f" % p["yirtik"] if "yirtik" in p else "") for p in dok),
        " ".join("%s=%.2f>%.2f" % (h, t["har"][h], v) for h, v in en[5]["har"].items() if max(v, t["har"][h]) > 0.05))


ICERI_ADIM, ICERI_EN, ICERI_TUR = 0.004, 0.03, 9        # m


def iceri_al(dz, ck, ad):
    """dinlenmede hiç görünmeyen iç kat (astar, eteğin altındaki paça, iç cep) harekette dış kumaşı deliyorsa düğümleri bacağa doğru birer adım içeri
    alınır: üçgen atılmaz, delik açılmaz, görünen bacak ve dış yüz kıpırdamaz. En iyi puanlı tur kalır; iyileşme yoksa model değişmez"""
    m = olc.yukle(dz, ad); A = Ag(m); y = os.path.join(ck, ad + ".npz"); var = os.path.exists(y); n = A.n
    d = dict(np.load(y)) if var else dict(J=m.J, W=m.W.astype(np.float32), V=m.V, atik=np.zeros(len(m.F), bool), isr=np.full(n, -1), kural="ham")
    bacak_ham(m, A, d)
    if A.ada.any():      # ayakkabı adası ayağın payını alır
        q = d["isr"][ayak_butun(A) & ~A.ada]; d["isr"] = np.where(A.ada, np.bincount(q + 1).argmax() - 1 if len(q) else -1, d["isr"])
    g = pay_koy(d["isr"])[A.g]; ks = range(1, len(m.kare), 3)
    gz = np.ones(n, bool)
    for k in range(3):
        np.logical_and.at(gz, A.F[:, k], m.gizli)          # bütün yüzleri dinlenmede gizli
    al = A.bol & gz & ~A.ayak & ~(A.bacak & ~A.gizli_bacak) & (A.pel < 0.5); hf = m.gizli & al[A.F].any(1)
    t = puan(m, A, olc.olc(m, ks, s=135.0), m.J, m.W, m.V); b = np.zeros(n); en = None; dok = []; kom = sp.csr_matrix((np.ones(2 * len(A.E)), (np.r_[A.E[:, 0], A.E[:, 1]], np.r_[A.E[:, 1], A.E[:, 0]])), (n, n))
    dur = [k for k in ks if m.kare[k][0] in ("dur", "konus")]
    # dururken ham modelde görünmeyen iç cep (dış kıvrımla aynı düğümü paylaştığı için içeri alınamaz): arkası hiç boş kalmıyorsa yalnız o birkaç yüz atılır
    at0 = d["atik"].copy(); ex = None; nat = 0
    for tur in range(4 if var else 0):
        o = olc.olc(m, ks, d["J"], d["W"], V=d["V"], atik=d["atik"], geri=g, s=135.0); p = puan(m, A, o, d["J"], d["W"], d["V"], t)
        yr = p["puan"] + 1.0 * float(yirtik(m, A, dict(d), list(ks)[::2]).mean())
        if ex is None or yr < ex[0] - 0.05:
            ex = (yr, d["atik"].copy(), p["puan"])
        if max(p["har"].get(h, 0.0) - t["har"].get(h, 0.0) for h in ("dur", "konus")) < 0.03:
            break
        od = olc.olc(m, dur, d["J"], d["W"], V=d["V"], atik=d["atik"], geri=g, s=200.0)
        ye = m.gizli & ~d["atik"] & ~A.kapak & (od["kotu"] > 2) & (o["bos"] == 0)
        if not ye.any() or ye.sum() + nat > 24:
            break
        d["atik"] = d["atik"] | ye; nat += int(ye.sum())
    if ex is not None:
        d["atik"] = ex[1]
    # yürürken ve koşarken göründüğünden çok DELEN gizli iç yüz (eteğin astarı dışarı taşar): arkası hiçbir karede boş kalmıyorsa atılır
    def dene(at):
        o = olc.olc(m, ks, d["J"], d["W"], V=d["V"], atik=at, geri=g, s=135.0); p = puan(m, A, o, d["J"], d["W"], d["V"], t)
        return p["puan"] + 0.5 * float(yirtik(m, A, dict(d, atik=at), list(ks)[::2]).mean()), o
    es, o = dene(d["atik"])
    for tur in range(3):
        ye = m.gizli & ~d["atik"] & (o["bos"] == 0) & (o["kotu"] > o["iyi"]) & (o["kotu"] > 20)
        if not ye.any() or ye.sum() > 40:
            break
        q, o = dene(d["atik"] | ye)
        if q > es - 0.02:
            break
        es = q; d["atik"] = d["atik"] | ye
    nat = int((d["atik"] & ~at0).sum())
    for tur in range(ICERI_TUR + 1):
        V = d["V"] - (b[:, None] * A.dis_yon)[A.g] / m.olcek
        o = olc.olc(m, ks, d["J"], d["W"], V=V, atik=d["atik"], geri=g, s=135.0); p = puan(m, A, o, d["J"], d["W"], V, t); dok.append(p["puan"])
        if en is None or p["puan"] < en[0] - 1e-3:
            en = (p["puan"], b.copy(), V, tur, o, p)
        kf = hf & ((o["kotu"] > 6) | (olc.olc(m, dur, d["J"], d["W"], V=V, atik=d["atik"], geri=g, s=200.0)["kotu"] > 2))
        if not kf.any() or tur - en[3] >= 4:
            break
        it = np.zeros(n, bool); it[A.F[kf].ravel()] = True; it &= al
        if not it.any():
            break
        ye = np.asarray((kom @ it.astype(float))).ravel() > 0
        b = np.where(it, b + ICERI_ADIM, np.where(ye & al, b + ICERI_ADIM * 0.5, b)); b = np.minimum(b, ICERI_EN)
    if var:
        np.savez_compressed(y, **d)
    if en[0] > dok[0] - 0.005:
        en = (dok[0], b * 0, d["V"], 0, en[4], en[5]) if en[3] else en
        if not nat:
            return "%-18s İÇERİ yok %.3f | %s" % (ad, dok[0], " ".join("%.3f" % q for q in dok))
        en = (en[0], en[1], en[2], 0, olc.olc(m, ks, d["J"], d["W"], V=d["V"], atik=d["atik"], geri=g, s=135.0), en[5])
    d["V"] = en[2]; np.savez_compressed(y, **d); json.dump(olc.ozet(m, en[4]), open(os.path.join(ck, ad + ".json"), "w"))
    return "%-18s İÇERİ atılan %d tur %d düğüm %d en çok %.1f cm puan %.3f > %.3f | %s | dur %.2f>%.2f" % (ad, nat, en[3], (en[1] > 0).sum(), en[1].max() * 100, dok[0], en[0], " ".join("%.3f" % q for q in dok), t["har"].get("dur", 0), en[5]["har"].get("dur", 0))


IC_KAT = 0.05        # iç kat ile dış kat arası en çok (m)


KAT_EN, KAT_YAN, KAT_HALKA, KAT_ARA = 0.12, 0.03, 2, 0.07      # m


def katlar(A):
    """iki kat etek (açık kaftanın altındaki entari): (iç, dış) düğümler. İç: dışa bakan, dinlenmede dışarı doğru 12 cm içinde başka kumaş bulunan düğüm ve iki
    halka komşusu; dış: onu örten"""
    ku = (A.kumas | A.astar) & (A.pel < 0.5); dy = ku & ((A.N * A.dis_yon).sum(1) > 0.2); d = np.nonzero(dy)[0]; ic = np.zeros(A.n, bool); ds = np.zeros(A.n, bool)
    if not len(d):
        return ic, ds
    for i, q in zip(d, cKDTree(A.X[d]).query_ball_point(A.X[d], KAT_EN + 0.01)):
        q = d[q]; v = A.X[q] - A.X[i]; u = v @ A.dis_yon[i]; z = (u > 0.012) & (u < KAT_EN) & (np.linalg.norm(v - u[:, None] * A.dis_yon[i], axis=1) < KAT_YAN)
        ic[i] = z.any(); ds[q[z]] = True
    a, b = np.r_[A.E, A.E[:, ::-1]].T; ds &= ~ic
    for _ in range(KAT_HALKA):
        k = np.zeros(A.n, bool); k[b[ic[a]]] = True; ic |= k & dy & ~ds
    return ic, ds


def kat_sizinti(m, A, e, r, ic, ds, ks, s=110.0):
    """iç katın dış katı deldiği alan: önde iç kat, hemen ardında (gerçek ara < 7 cm) aynı yöne bakan, rengi ayrı dış kat. Kare x yön, siluetin %'si"""
    t = np.nonzero(~e["atik"])[0]; F = m.F[t]; f = A.F[t]; ii = (ic[f].sum(1) > 1) & ~ds[f].any(1); dd = ds[f].sum(1) > 1; renk = m._haz[4]; W = e["W"].astype(float); o = np.zeros((len(ks), 8))
    g = None if r is None else pay_koy(r)[A.g]
    for a, k in enumerate(ks):
        P = olc.deri(e["V"], e["J"], W, m.MW[k]); N = olc.normal_kare(m, e["J"], W, k); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
        for b in range(8):
            B = olc.bakis(b * 45.0, 10.0); X = P @ B.T; pay = np.zeros(len(P)) if g is None else olc.geri_kare(g, P[:, 1], N, B); X[:, 2] += pay
            x0, y0 = X[:, 0].min(), X[:, 1].min(); w = int(np.ptp(X[:, 0]) * s) + 2; h = int(np.ptp(X[:, 1]) * s) + 2
            bas, fz, ft, fb = olc.katmanlar(X, F, x0, y0, s, w, h); n = np.diff(bas); q = np.nonzero(n > 1)[0]; i = bas[q]; t0 = ft[i]; ok = np.zeros(len(q), bool)
            pp = lambda j: np.einsum("nk,nk->n", np.stack([1 - fb[j].sum(1), fb[j][:, 0], fb[j][:, 1]], 1), pay[F[ft[j]]])
            for j in (1, 2, 3):
                jj = np.minimum(i + j, len(ft) - 1); t1 = ft[jj]; dz = fz[jj] - fz[i] - pp(jj) + pp(i)
                ok |= (n[q] > j) & ii[t0] & dd[t1] & (np.abs(dz) < KAT_ARA) & (np.sign(fn[t1] @ B[2]) == np.sign(fn[t0] @ B[2])) & (np.linalg.norm(renk[t[t0]] - renk[t[t1]], axis=1) > olc.RENK_ESIK)
            o[a, b] = 100.0 * ok.sum() / max((n > 0).sum(), 1)
    return o


def kat_al(dz, ck, ad):
    """iki kat etekte iç katın derinlik payı: yürürken entari, kaftanın kenarından taşmasın. Payı bacakla aynı (0) ya da küçük (4); duruş ve genel puan bozulmuyorsa"""
    m = olc.yukle(dz, ad); A = Ag(m); y = os.path.join(ck, ad + ".npz"); ic, ds = katlar(A)
    if not os.path.exists(y) or ic.sum() < 15 or ds.sum() < 15:
        return "%-18s KAT yok (iç %d dış %d%s)" % (ad, ic.sum(), ds.sum(), "" if os.path.exists(y) else ", ham")
    d = dict(np.load(y)); olc.hazirla(m); ks = range(1, len(m.kare), 3); kk = [k for k, q in enumerate(m.kare) if q[0] in DIK + ("comel", "otur")][::3]
    t = puan(m, A, olc.olc(m, ks, s=135.0), m.J, m.W, m.V); q = ic & np.isin(d["isr"], (-1, 3, 4)); L = []
    for n, r in (("aynı", d["isr"]), ("0", np.where(q, 0, d["isr"])), ("4", np.where(q, 4, d["isr"]))):
        z = kat_sizinti(m, A, d, r, ic, ds, kk)
        if n == "aynı" and z.max() < 0.05:
            return "%-18s KAT temiz ort %.3f en %.2f" % (ad, z.mean(), z.max())
        o = olc.olc(m, ks, d["J"], d["W"], V=d["V"], atik=d["atik"], geri=pay_koy(r)[A.g], s=135.0); p = puan(m, A, o, d["J"], d["W"], d["V"], t)
        p["puan"] += float(ic_sira(m, A, d, r, list(ks)[::4]).mean()); dur_ceza(m, A, d, r, p, t); L.append((p["puan"] + 4.0 * z.mean(), n, r, z, p, o))
    en = min(L, key=lambda e: e[0]); yaz = "%-18s KAT %s | %s" % (ad, en[1] if en[0] < L[0][0] - 0.02 else "değişmedi", " | ".join("%s puan %.3f sızıntı ort %.3f en %.2f dur %.2f" % (e[1], e[4]["puan"], e[3].mean(), e[3].max(), e[4]["dur_fark"]) for e in L))
    if en[0] < L[0][0] - 0.02:
        d["isr"] = en[2]; np.savez_compressed(y, **d); json.dump(olc.ozet(m, en[5]), open(os.path.join(ck, ad + ".json"), "w"))
    return yaz


def ayakkabi_adasi(m, A):
    """ayakkabının üstünde, rengi eteğe benzediği için kumaş sayılmış düğümler: dört yanı bacak olan küçük ada ile ayağa bağlı, komşularının çoğu
    ayakkabı olan düğüm. Etek kemiğine bağlanırsa adım atınca ayakkabıdan yassı dil uzar (Kanuni, Minotto)"""
    from scipy.sparse.csgraph import connected_components
    n = A.n; a, b = np.concatenate([A.E, A.E[:, ::-1]]).T; ust = max(A.bilek, 0.06); r = np.zeros(n, bool)
    fy = A.Y0[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)
    s = A.bol & ~A.bacak; k = s[a] & s[b]; _, l = connected_components(sp.csr_matrix((np.ones(k.sum()), (a[k], b[k])), (n, n)), directed=False)
    for i in np.unique(l[s & (A.X[:, 1] < 0.12)]):
        q = (l == i) & s; z = b[q[a] & ~s[b]]
        if A.X[q][:, 1].max() < ust + 0.12 and len(z) and A.bacak[z].mean() > 0.4:
            r |= q
    top = np.maximum(np.bincount(a, minlength=n), 1)
    for _ in range(4):
        c = np.bincount(a, (A.bacak | r)[b], n) / top
        y = s & ~r & (fy > 0.5) & (A.X[:, 1] < ust + 0.08) & (c >= 0.6)
        if not y.any():
            break
        r |= y
    return r


class Ag:
    """bölgenin düğüm (dikişsiz köşe) ağı ve sınıfları"""

    def __init__(self, m):
        self.m = m
        V0, N0, isa, snf, renk = olc.hazirla(m)
        self.V0, self.N0 = V0, N0
        g = olc.kaynak(m.V)
        self.g = g
        n = self.n = g.max() + 1
        self.X = np.zeros((n, 3)); self.X[g] = V0
        Y = m.yogun()
        self.Y0 = np.zeros((n, m.nb)); self.Y0[g] = Y
        F = self.F = g[m.F]
        al = np.linalg.norm(np.cross(V0[m.F[:, 1]] - V0[m.F[:, 0]], V0[m.F[:, 2]] - V0[m.F[:, 0]]), axis=1)
        nr = np.zeros((n, 3))
        for k in range(3):
            np.add.at(nr, F[:, k], N0 * al[:, None])
        self.N = nr / np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-12)

        def koy(mask, esik):
            a = np.zeros(n); t = np.zeros(n)
            for k in range(3):
                np.add.at(a, F[:, k], al * mask); np.add.at(t, F[:, k], al)
            return a > esik * np.maximum(t, 1e-12)
        kolp = self.Y0[:, m.kol].sum(1)
        pel = np.zeros(n, bool); pel[g[m.pelerin]] = True
        bol = koy(m.bolge, 0.5) & ((kolp < 0.3) | pel)
        uz = koy(m.uzuv | m.kalca, 0.5)
        giz = koy(m.gizli & m.bolge, 0.999)
        # Bacak ekseni
        self.eksen = {}
        for y in ("L_", "R_"):
            self.eksen[y] = [m.kem_yer[y + q] * m.olcek for q in ("Thigh", "Calf", "Foot")]
        ek, d = self.yakin_eksen(self.X)
        disa = ((self.X - ek) * self.N).sum(1) / np.maximum(d, 1e-9)
        ayak = self.Y0[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)
        ayak_y = max(self.eksen["L_"][2][1], self.eksen["R_"][2][1]) + 0.02
        self.ayak = (ayak > 0.5) & (self.X[:, 1] < ayak_y) & (d < 0.2) & ~(giz & (disa < 0.35)) & ~koy(m.kumas, 0.5)      # etek kapağı ve ayağa bağlanmış etek ucu ayak değildir
        # açık etekli modelde etek ucunun altında kalan ayak bütünüyle ayaktır (taban kemeri kumaş ya da kapak sanılmasın: topuk sivrilir, taban delinir)
        kf = m.kumas & (m.yogun()[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)[m.F].mean(1) < 0.3)
        etek = float(np.percentile(m.orta0[kf][:, 1], 2)) if kf.any() else 1.0
        self.ayak |= (ayak > 0.5) & (self.X[:, 1] < min(ayak_y, etek - 0.05))
        ayk = np.zeros(n, bool); ayk[g[m.ayk_kose]] = True
        ark = pel & (self.X[:, 0] < self.eksen["L_"][0][0] - 0.1) & (d > 0.13) if m.ad in olc.PELERIN else np.zeros(n, bool)      # arkada sarkan pelerin bacak sayılmaz
        bol |= ark & (self.X[:, 1] < m.bel_y * m.olcek + 0.12)
        self.bacak = bol & (uz | self.ayak | ayk | (giz & (disa > 0.35) & (d < 0.26) & ~ark))       # gerçek bacak yüzü (görünen ya da kumaşın altındaki)
        if m.ad in olc.PELERIN:      # yüzü bacağa dönük, bacaktan uzak, bacak kemiğine az bağlı: pelerinin iç kenarı (bacak sayılırsa pelerin salınınca kapı gibi açılır)
            le = self.Y0[:, [i for i, q in enumerate(m.kemik) if "Thigh" in q or "Calf" in q or "Foot" in q or "Toe" in q]].sum(1)
            self.bacak &= ~(~self.ayak & (disa < -0.4) & (d > 0.15) & (le < 0.5))
        self.astar = bol & giz & ~self.bacak
        self.gizli_bacak = self.bacak & giz & ~self.ayak
        # iki katlı giysinin önden görünen iç katı da astardır: yüzü bacağa dönük, hemen dışında dışa bakan kat var (dış katla birlikte gider)
        dk = np.nonzero(bol & ~self.bacak & ~giz & (disa > 0.3))[0]
        ik = np.nonzero(bol & ~self.bacak & ~giz & (disa < -0.3))[0]
        if len(dk) and len(ik):
            u, j = cKDTree(self.X[dk]).query(self.X[ik])
            r = ((self.X[dk[j]] - self.X[ik]) * self.N[ik]).sum(1)
            self.astar[ik[(u < IC_KAT) & (r < 0.004)]] = True
        self.dis_yon = (self.X - ek) / np.maximum(d, 1e-6)[:, None]; self.uzak = d
        bel = m.bel_y * m.olcek
        self.kumas = bol & ~self.bacak & ~self.astar & (self.X[:, 1] < bel + 0.02)
        self.dokum = bol & ~self.bacak & ~self.astar            # döküm benzetimi: kuşağın biraz üstünden asılı
        self.bol = bol; self.bilek = max(self.eksen["L_"][2][1], self.eksen["R_"][2][1])
        # ETEK KAPAĞI: eteğin altını kapatan, yalnız aşağıdan görünen yüz; adım açılınca bacak arasında hamak gibi sarkar
        self.uc = float(np.percentile(self.X[self.kumas][:, 1], 3)) if self.kumas.any() else 0.0
        o_ = V0[m.F].mean(1)
        self.kapak = m.gizli & m.bolge & (N0[:, 1] < -0.5) & (o_[:, 1] < self.uc + 0.15) & ~self.bacak[F].any(1)
        ky = [self.X[self.kumas & (np.abs(self.N[:, 1]) < 0.7)][:, 1]] if self.kumas.any() else [np.zeros(0)]
        self.yerde = kapali(m)
        self.uzun = len(ky[0]) > 0 and np.percentile(ky[0], 5) < (self.eksen["L_"][1][1] - 0.08)
        e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), axis=1)
        e = np.unique(e[e[:, 0] != e[:, 1]], axis=0)
        self.E = e
        self.L = np.linalg.norm(self.X[e[:, 0]] - self.X[e[:, 1]], axis=1)
        self.ada = z = ayakkabi_adasi(m, self)
        if z.any():
            self.bacak |= z; self.astar &= ~z; self.kumas &= ~z; self.dokum &= ~z; self.gizli_bacak = self.bacak & giz & ~self.ayak
        self.pel = np.zeros(n)
        if m.ad in olc.PELERIN:
            pelerin_kur(m, self)

    def yakin_eksen(self, P):
        en = np.full(len(P), 1e9); ek = np.zeros_like(P)
        for y in ("L_", "R_"):
            for a, b in ((0, 1), (1, 2)):
                p, q = self.eksen[y][a], self.eksen[y][b]
                d = q - p
                t = np.clip(((P - p) @ d) / (d @ d), 0, 1)
                c = p + t[:, None] * d
                u = np.linalg.norm(P - c, axis=1)
                s = u < en
                en[s] = u[s]; ek[s] = c[s]
        return ek, en

    def eksen_agirlik(self, P):
        """gerçek bacak yüzü uzaktaysa: uyluk/baldır ekseninden düzgün ağırlık"""
        m = self.m
        ki = m.kemik.index
        A = np.zeros((len(P), m.nb))
        zL, zR = self.eksen["L_"][0][2], self.eksen["R_"][0][2]
        s = ss((P[:, 2] - (zL + zR) * 0.5) / ((zL - zR) * 1.1) + 0.5)
        hy = (self.eksen["L_"][0][1] + self.eksen["R_"][0][1]) * 0.5
        dy = (self.eksen["L_"][1][1] + self.eksen["R_"][1][1]) * 0.5
        u = ss((hy + 0.06 - P[:, 1]) / 0.16)
        dz = ss((dy + 0.08 - P[:, 1]) / 0.16)
        A[:, ki("Pelvis")] = 1 - u
        for y, q in (("L_", s), ("R_", 1 - s)):
            A[:, ki(y + "Thigh")] = u * q * (1 - dz)
            A[:, ki(y + "Calf")] = u * q * dz
        return A

    def bacak_alani(self, sik=None):
        """her kumaş düğümüne altındaki bacağın ağırlığı (yumuşak). sik: düğüm başına sıkılık (1: ilk; delinmeye devam eden yerde artar)"""
        m = self.m
        ku = np.nonzero(self.kumas)[0]
        ba = np.nonzero(self.bacak & ~self.ayak)[0]
        W = np.zeros((self.n, m.nb))
        P = self.X[ku]
        A = self.eksen_agirlik(P)
        guven = np.full(len(ku), 0.03)
        if len(ba) >= 12:
            tr = cKDTree(self.X[ba])
            d, i = tr.query(P, k=12)
            w = np.exp(-((d - d[:, :1]) / 0.025) ** 2)
            w /= w.sum(1, keepdims=True)
            G = np.einsum("nk,nkb->nb", w, self.Y0[ba][i])
            y = np.exp(-(np.maximum(d[:, 0] - 0.03, 0) / 0.06) ** 2)[:, None]
            A = A * (1 - y) + G * y
            guven = 0.03 + 0.5 * y[:, 0]
        if sik is not None:
            guven = guven * sik[ku]
        # uyumlu yayılım
        yer = np.full(self.n, -1); yer[ku] = np.arange(len(ku))
        a, b = yer[self.E[:, 0]], yer[self.E[:, 1]]
        s = (a >= 0) & (b >= 0)
        a, b, w = a[s], b[s], 0.01 / np.maximum(self.L[s], 0.004)
        K = sp.coo_matrix((np.r_[w, w], (np.r_[a, b], np.r_[b, a])), shape=(len(ku),) * 2).tocsr()
        Lp = sp.diags(np.asarray(K.sum(1)).ravel()) - K
        bel = m.bel_y * m.olcek
        hy = (self.eksen["L_"][0][1] + self.eksen["R_"][0][1]) * 0.5
        ust = ss((P[:, 1] - hy) / max(bel - hy, 0.02)) * 3.0                 # belde eski ağırlık
        D = sp.diags(guven + ust)
        cz = sl.factorized((Lp + D).tocsc())
        sag = A * guven[:, None] + self.Y0[ku] * ust[:, None]
        R = np.zeros_like(A)
        for k in np.nonzero(sag.max(0) > 1e-6)[0]:
            R[:, k] = cz(sag[:, k])
        R = np.maximum(R, 0); R /= R.sum(1, keepdims=True)
        W[ku] = R
        return W

    def astar_isle(self, Y, sik=None):
        """astar/kapak düğümleri: yanındaki dış yüzün ağırlığı, ağda yayılımla"""
        ic = np.nonzero(self.astar & (self.pel < 0.5))[0]
        if not len(ic):
            return Y
        dis = np.nonzero(self.bol & ~self.astar & ~self.bacak & (self.pel < 0.5))[0]
        if len(dis) < 8:
            return Y
        d, i = cKDTree(self.X[dis]).query(self.X[ic], k=6)
        w = np.exp(-((d - d[:, :1]) / 0.012) ** 2); w /= w.sum(1, keepdims=True)
        G = np.einsum("nk,nkb->nb", w, Y[dis][i])
        guven = np.exp(-(np.maximum(d[:, 0] - 0.01, 0) / 0.03) ** 2) + 0.01
        if sik is not None:
            guven = guven * sik[ic]
        yer = np.full(self.n, -1); yer[ic] = np.arange(len(ic))
        a, b = yer[self.E[:, 0]], yer[self.E[:, 1]]
        w = 0.01 / np.maximum(self.L, 0.004)
        s = (a >= 0) & (b >= 0)
        K = sp.coo_matrix((np.r_[w[s], w[s]], (np.r_[a[s], b[s]], np.r_[b[s], a[s]])), shape=(len(ic),) * 2).tocsr()
        t = np.asarray(K.sum(1)).ravel() + guven
        sag = G * guven[:, None]
        # sınır: ağda komşu olduğu dış yüz ya da bacak düğümü
        for p, q, x in ((a, self.E[:, 1], b), (b, self.E[:, 0], a)):
            s = (p >= 0) & (x < 0)
            np.add.at(t, p[s], w[s])
            np.add.at(sag, p[s], Y[q[s]] * w[s][:, None])
        cz = sl.factorized((sp.diags(t) - K).tocsc())
        R = np.zeros_like(G)
        for k in np.nonzero(sag.max(0) > 1e-6)[0]:
            R[:, k] = cz(sag[:, k])
        R = np.maximum(R, 0); R /= R.sum(1, keepdims=True)
        Y = Y.copy(); Y[ic] = R
        return Y

    def sinir_uzak(self):
        """gizli bacak düğümünün, dinlenmede görünen bacağa/ayağa ağ üstünden uzaklığı (m)"""
        d = np.where(self.gizli_bacak, 9.0, 0.0)
        s = self.bacak[self.E].all(1); p, q, L = self.E[s, 0], self.E[s, 1], self.L[s]
        d[~self.bacak] = 9.0
        for _ in range(400):
            o = d.copy()
            np.minimum.at(d, q, o[p] + L); np.minimum.at(d, p, o[q] + L)
            if np.abs(d - o).max() < 1e-6:
                break
        return d

    def yay(self, a, R=0.14, mask=None):
        """α'yı ağda R (m) uzaklıkta sıfıra inecek biçimde yayar"""
        a = a.copy()
        p, q = self.E[:, 0], self.E[:, 1]
        if mask is not None:
            s = mask[p] & mask[q]; p, q, L = p[s], q[s], self.L[s]
        else:
            L = self.L
        for _ in range(40):
            o = a.copy()
            np.maximum.at(a, q, o[p] - L / R)
            np.maximum.at(a, p, o[q] - L / R)
            if np.abs(a - o).max() < 1e-4:
                break
        # yumuşat
        say = np.bincount(np.r_[p, q], minlength=self.n) + 1.0
        for _ in range(3):
            t = a.copy()
            np.add.at(t, q, a[p]); np.add.at(t, p, a[q])
            a = np.maximum(a * 0.999, t / say)
        return np.clip(a, 0, 1)

    def yumusat(self, Y, n):
        """kumaş düğümünün ağırlığı komşu kumaşın ortalamasına yaklaşır (bacak ve astar katılmaz; kuşak üstü sabittir)"""
        if not hasattr(self, "_yum"):
            le = self.bacak | self.astar
            s = ~(le[self.E[:, 0]] | le[self.E[:, 1]])
            a, b = self.E[s].T
            w = 1 / np.maximum(self.L[s], 0.004)
            t = np.zeros(self.n); np.add.at(t, a, w); np.add.at(t, b, w)
            import scipy.sparse as sp
            M = sp.csr_matrix((np.r_[w, w], (np.r_[a, b], np.r_[b, a])), (self.n, self.n))
            self._yum = (sp.diags(1 / np.maximum(t, 1e-9)) @ M, self.kumas & (t > 0))
        M, u = self._yum
        Y = Y.copy()
        for _ in range(n):
            Y[u] = 0.5 * Y[u] + 0.5 * (M @ Y)[u]
        return Y

    def dort(self, Y):
        """düğüm ağırlığı -> köşe başına en büyük 4"""
        s = np.argsort(-Y, axis=1)[:, :4]
        w = np.take_along_axis(Y, s, 1); w = np.where(w < 0.004, 0, w)
        w /= w.sum(1, keepdims=True)
        s = np.where(w > 0, s, 0)
        return s[self.g].astype(np.int32), w[self.g]


INCE_PAY = 0.72      # gizli bacak yüzü eksenine, uzaklığının en çok bu kesri kadar çekilir
INCE_EGIM = 0.55     # ve görünen bacağa ağ üstünden uzaklığının en çok bu kesri (sınırda sıfır: görünen paça ile süreklidir)


YUM = 3              # kumaş ağırlıkları ağ üstünde bu kadar tur yumuşatılır (kırık kenar, tırtıklı yırtmaç olmasın)


class Cozum:
    """al_en: α'nın tavanı; diz: kumaşın baldır ağırlığının ETEK BALDIRI kemiğine (olc.etek_kemik) aktarılan kesri
    (1: kumaş yürürken topukla kalkmaz, sarkar; otururken yine baldırla iner)"""

    def __init__(self, m, A=None, al_en=1.0, diz=0.0, yum=YUM):
        self.m = m; self.yum = yum
        A = self.A = Ag(m) if A is None else A
        self.al_en, self.diz = al_en, diz
        self.T = np.eye(m.nb)
        for y in ("L_", "R_"):
            th = m.kemik.index(y + "CalfEtek")
            for i, q in enumerate(m.kemik):
                if i != th and q.startswith(y) and ("Calf" in q or "Foot" in q or "Toe" in q):
                    self.T[i, i] = 1 - diz; self.T[i, th] = diz
        self.alan()
        self.al = np.zeros(A.n)
        self.be = np.zeros(A.n)
        self.sik = np.ones(A.n)
        self.atik = A.kapak.copy()
        self.be_en = np.where(A.gizli_bacak, np.minimum(A.uzak * INCE_PAY, A.sinir_uzak() * INCE_EGIM), 0.0)
        self.geri = bacak_payi(m, A)

    def alan(self):
        self.BA = self.A.bacak_alani(getattr(self, "sik", None)) @ self.T
        # pelerinin kolla inen payı kolda kalır (dinlenmede kollar açık: silinirse yanları kanat gibi açık kalır)
        ko = np.where(self.m.kol[None], self.A.Y0, 0.0)
        self.BA = ko + self.BA * (1 - ko.sum(1, keepdims=True))
        self.BA += (self.A.Y0 - self.BA) * self.A.pel[:, None]

    def kur(self):
        A, al = self.A, np.minimum(self.al, self.al_en)
        Y = A.Y0 @ self.T * (1 - al[:, None]) + self.BA * al[:, None]
        Y[~A.kumas] = A.Y0[~A.kumas]
        if al.any():
            Y = A.yumusat(Y, self.yum)
        self.Y = A.astar_isle(Y, self.sik)
        self.J, self.W = A.dort(self.Y)
        be = np.minimum(self.be, self.be_en)
        self.V = self.m.V - (be[:, None] * A.dis_yon)[A.g] / self.m.olcek
        self.bek = be
        return self

    def olc(self, kareler=None, **k):
        return olc.olc(self.m, kareler, self.J, self.W, V=self.V, atik=self.atik, geri=self.geri, **k)


def taban_yuzu(m, A):
    """açık eteklinin ayak kemiğine bağlı, bilekten aşağıdaki yüzleri: yerde görünmeyen taban, ayak kalkınca görünür (terlik delinmesin)"""
    if A.yerde:
        return np.zeros(len(m.F), bool)
    ay = m.yogun()[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)[m.F].mean(1)
    return ((ay > 0.5) | (A.uc > A.bilek + 0.08)) & (m.orta0[:, 1] < A.bilek + 0.03)       # etek ucu bilekten yukarıdaysa bilekten aşağısı hep ayaktır


def ele(m, c, kotu, iyi, bos):
    """atılacak iç yüzler. Dinlenmede hiçbir yönden görünmeyen üçgen; oyun pozlarında delerek göründüğü alan, atılınca açılacak zararı aşıyorsa
    atılır. Zarar: bacak yüzünde bacağın yerinde görünmesi (paça yarım boruya dönmesin), öbürlerinde (astar kıvrımı, giysiyle pantolonu
    bağlayan köprü, etek kapağı) arkasında hiçbir şey kalmaması. Malzeme iki yüzlü: atılanın yerinde kumaşın iç yüzü görünür."""
    snf = m._haz[3]
    g = m.gizli & m.bolge & ~c.A.ayak[c.A.F].any(1)
    g &= ~(c.A.bacak[c.A.F].all(1) & (m.orta0[:, 1] < c.A.bilek + 0.06))      # ayakkabı ve bilek bütün kalır: delinen topuk halka gibi görünür
    g &= ~taban_yuzu(m, c.A)
    bac = (snf & 64) > 0
    return g & (kotu > 0) & np.where(bac, kotu > 1.5 * iyi, kotu > 0.5 * bos)


EG_ALT, EG_UST = -15.0, 35.0


def duzelt(m, tur=12, A=None, al_en=1.0, diz=0.0, yum=YUM):
    c = Cozum(m, A, al_en, diz, yum)
    A = c.A
    say = np.zeros((3, len(m.F)))
    nf = len(m.kare)
    F = A.F
    kuv = A.kumas & (A.pel < 0.5)
    gecmis = []
    for it in range(tur):
        o = c.kur().olc(range((it * 5) % 6, nf, 6), cift=True, s=150.0)
        p = o["cift"]
        say = say * 0.8 + np.stack([o["kotu"], o["iyi"], o["bos"]])
        if it in (1, 3, 6, 9, 12):
            c.atik |= ele(m, c, *say)
        gecmis.append(o["T"].mean() / o["S"] * 100)
        fa, fb = p[:, 1], p[:, 2]
        ba = A.bacak[F[fa]].any(1)
        gb = A.gizli_bacak[F[fa]].any(1)
        gk = np.bincount(fa[gb], minlength=len(m.F)) >= 2
        # incelme payı kalan gizli bacak kumaşı oynatmaz: önce bacak içeri çekilir
        pay = (np.where(A.gizli_bacak, c.be_en - c.be, 0.0)[F]).max(1) > 0.004
        ku_ = ba & ~(gb & pay[fa])
        kot = np.bincount(fb[ku_], minlength=len(m.F)) >= 2
        if not kot.any() and not (gk & pay).any() and it >= 4:
            break
        h = np.zeros(A.n)
        for k in range(3):
            np.maximum.at(h, F[kot, k], c.al[F[kot, k]] + 0.35)
        # α dolmuş ama hâlâ delinen kumaş (ve dış yüzünü delen astar): alan sıkılaşır
        s_ = np.zeros(A.n)
        ak = np.bincount(p[A.astar[F[fa]].any(1), 1], minlength=len(m.F)) >= 3
        for k in range(3):
            q = F[kot, k]; np.maximum.at(s_, q[c.al[q] > 0.9], 1.0)
            np.maximum.at(s_, F[ak, k], 1.0)
        if s_.any():
            art = A.yay(s_, R=0.05)
            c.sik = np.minimum(c.sik * (1 + 2.0 * art), 60.0)
            c.alan()
        c.al = np.where(kuv, np.clip(np.maximum(c.al, A.yay(np.clip(np.where(kuv, h, 0), 0, 1.0), mask=kuv)), 0, 1), 0)
        if gk.any():
            h = np.zeros(A.n)
            for k in range(3):
                np.maximum.at(h, F[gk, k], c.be[F[gk, k]] + 0.02)
            h = np.where(A.gizli_bacak, h, 0) / 0.15
            c.be = np.where(A.gizli_bacak, np.maximum(c.be, A.yay(np.clip(h, 0, 1), R=0.27, mask=A.gizli_bacak) * 0.15), 0)
            c.be = np.minimum(c.be, c.be_en)
    c.kur()
    o = c.olc(range(0, nf, 2), s=170.0)
    c.atik |= ele(m, c, o["kotu"], o["iyi"], o["bos"])
    if A.kopru.any():
        yu = c.olc([i for i, k in enumerate(m.kare) if k[0] in ("kalkis", "yuru", "yuru_hizli", "kos")][::3], s=150.0)
        c.atik |= A.kopru & (yu["iyi"] + yu["kotu"] > 0) & (A.yerde | (uzama(m, c) > KOPRU_UZAMA))
    o = c.olc(range(1, nf, 2), s=170.0)
    c.o = o
    c.gecmis = gecmis
    return c


def bitir(m, c):
    """seçilen aday: bütün kareler, tam çözünürlük; aşağıdan ve yukarıdan bakışta da delen iç yüzler atılır"""
    nf = len(m.kare)
    o = c.olc()
    say = np.stack([o["kotu"], o["iyi"], o["bos"]]).astype(float)
    for eg in (EG_ALT, EG_UST):
        o2 = c.olc(range(0, nf, 3), egim=eg, s=170.0)
        say += np.stack([o2["kotu"], o2["iyi"], o2["bos"]]) * 5
    yeni = ele(m, c, *say) & ~c.atik
    if yeni.any():
        c.atik |= yeni
        o = c.olc()
    c.o = o
    return c


HAR = dict(dur=1.5, konus=1.5, kalkis=1.0, yuru=2.0, yuru_hizli=1.5, kos=1.0, otur=1.0, otur_konus=1.0)      # öbürleri 0,5


def burus(m, A, J, W, V, kareler):
    """kumaşın kırışması: komşu görünen kumaş yüzlerinin arasındaki açının dinlenmeye göre artışı (kare başına ortalama 1-cos)"""
    if not hasattr(A, "_kom"):
        K = olc._komsu(m._haz[0], m.F).tocoo()
        s = (K.row < K.col) & m.kumas[K.row] & m.kumas[K.col]
        A._kom = (K.row[s], K.col[s])
        A._ka = (m._haz[1][A._kom[0]] * m._haz[1][A._kom[1]]).sum(1)
    a, b = A._kom
    if not len(a):
        return np.zeros(len(kareler))
    r = []
    for k in kareler:
        P = olc.deri(V, J, W, m.MW[k])
        n = np.cross(P[m.F[:, 1]] - P[m.F[:, 0]], P[m.F[:, 2]] - P[m.F[:, 0]]) * m._haz[2][:, None]
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        r.append(np.maximum(A._ka - (n[a] * n[b]).sum(1), 0).mean())
    return np.array(r)


KALKIS_SERBEST = 0.06
KALK_K = (8.0, 1.0)      # yere uzanan kapalı cüppede asılı kalmak önemli; baldırda biten kaftanda delinmemek önce gelir


def etek_kalkisi(m, A, J, W, V):
    """yürürken ve koşarken BALDIRLA kalkan kumaş (m): etek ucu aynı köşenin baldır payı etek baldırına verilmiş hâlinden ne kadar yukarıda (gerçek kumaş
    topukla havaya dikilmez, aşağı sarkar). Kare başına en çok kalkan %4'lük kumaşın kalkışı, KALKIS_SERBEST'in üstü; karelerin ortalaması"""
    if not A.uzun:
        return 0.0
    if not hasattr(A, "_kk"):
        A._kk = [i for i, k in enumerate(m.kare) if k[0] in ("kalkis", "yuru", "yuru_hizli", "kos")][::2]
        ilk = np.full(A.n, -1); ilk[A.g[::-1]] = np.arange(len(A.g))[::-1]
        A._ki = ilk[np.nonzero(A.kumas)[0]]
    i = A._ki
    J2 = J[i].copy()
    for y in ("L_", "R_"):
        th = m.kemik.index(y + "CalfEtek")
        for b, q in enumerate(m.kemik):
            if b != th and q.startswith(y) and ("Calf" in q or "Foot" in q or "Toe" in q):
                J2[J2 == b] = th
    r = []
    for k in A._kk:
        d = olc.deri(V[i], J[i], W[i], m.MW[k])[:, 1] - olc.deri(V[i], J2, W[i], m.MW[k])[:, 1]
        r.append(max(np.percentile(d, 96) - KALKIS_SERBEST, 0))
    return float(np.mean(r))


def puan(m, A, o, J, W, V, taban=None):
    """aday seçimi: delinme (ortalama + en kötü yön) + iç yüzün ve kırışmanın tabana göre artışı"""
    say = {}
    for k in o["kareler"]:
        say[m.kare[k][0]] = say.get(m.kare[k][0], 0) + 1
    w = np.array([HAR.get(m.kare[k][0], 0.5) / say[m.kare[k][0]] for k in o["kareler"]]); w /= w.sum()
    T = o["T"] / o["S"] * 100; Y = o["Y"] / o["S"] * 100; Ks = o["K"] / o["px"] * 100; ic = o["I"].mean(1) / o["S"] * 100
    b = burus(m, A, J, W, V, o["kareler"])
    r = dict(del_ort=float(w @ T.mean(1)), del_en=float(w @ T.max(1)), yama=float(w @ (Y.mean(1) + Y.max(1))), kesik=float(w @ (Ks.mean(1) + 0.3 * Ks.max(1))), ic=ic, burus=b, w=w)
    t = taban if taban is not None else r
    r["puan"] = 1.5 * r["del_ort"] + 0.75 * r["del_en"] + r["yama"] + 0.12 * r["kesik"] + 0.15 * float(w @ np.maximum(ic - t["ic"], -0.5 * t["ic"])) + 4.0 * float(w @ (b - t["burus"]))
    r["kalk"] = etek_kalkisi(m, A, J, W, V)
    r["puan"] += KALK_K[0 if A.yerde else 1] * r["kalk"]
    # hiçbir hareket tabandan kötüye gitmesin: durma ve konuşma her an ekranda, en ağır ceza onlarda
    r["har"] = {}
    for i, k in enumerate(o["kareler"]):
        h = m.kare[k][0]; r["har"][h] = max(r["har"].get(h, 0.0), float(T[i].max()))
    r["geri"] = sum((2.0 if h in ("dur", "konus") else 0.25) * max(v - max(t["har"][h], t.get("har_isaret", {}).get(h, 0.0)) - (0.03 if h in ("dur", "konus") else 0.15), 0.0) for h, v in r["har"].items())
    r["puan"] += r["geri"]
    return r


YETER = 0.05        # taban zaten bu kadar temizse (en kötü kare, %) model değişmez
ADAYLAR = ((-1.0, 0.0), (0.0, 0.0), (0.0, 1.0), (1.0, 0.0), (1.0, 1.0))      # (α tavanı, baldır payının etek baldırına geçen kesri)


def coz(m, ilk=None):
    """adayları dener, en iyi puanlıyı döndürür (hiçbiri tabandan iyi değilse None). ilk: taban tablosu (varsa)"""
    if ilk is None:
        ilk = olc.ozet(m, olc.olc(m))
    if max(e["oran"] for e in ilk.values()) <= YETER:
        return None, ilk, []
    A = Ag(m)
    o0 = olc.olc(m, range(1, len(m.kare), 2), s=170.0)
    t = puan(m, A, o0, m.J, m.W, m.V)
    if A.kapak.any():            # yürürken görünen kapak atılır
        yu = olc.olc(m, [i for i, k in enumerate(m.kare) if k[0] in ("yuru", "kos")][::3], s=150.0)
        A.kapak &= yu["iyi"] + yu["kotu"] > 0
    A.kopru = kopru(m, A)
    A.kapak |= ayak_ici(m, A)
    en, ens = None, t["puan"]
    dok = [("taban", t)]
    # yalnız işaretli, ağı değişmemiş hâl: işaretler durma görüntüsünü bozmadığı sınanarak konur; kötüleşme cezası buna göre ölçülür
    c = Cozum(m, A).kur(); o = c.olc(range(1, len(m.kare), 2), s=170.0)
    t["har_isaret"] = {}
    for i, k in enumerate(o["kareler"]):
        h = m.kare[k][0]; t["har_isaret"][h] = max(t["har_isaret"].get(h, 0.0), float((o["T"][i] / o["S"]).max() * 100))
    for al_en, diz in ADAYLAR:
        if diz > 0 and not A.uzun or al_en < 1 and diz == 0 and A.yerde:
            continue             # etek dizin üstünde bitiyor: baldır payı yok
        c = duzelt(m, A=A, al_en=al_en, diz=diz) if al_en >= 0 else Cozum(m, A).kur()
        if al_en < 0:            # yalnız derinlik payı: ağ hiç değişmez
            c.o = c.olc(range(1, len(m.kare), 2), s=170.0)
        p = puan(m, A, c.o, c.J, c.W, c.V, t)
        c.p = p; c.ad_ = "α%.1f diz%.2f" % (al_en, diz)
        dok.append((c.ad_, p))
        if p["puan"] < ens - 1e-3:
            en, ens = c, p["puan"]
        if al_en <= 0 and p["del_en"] < 0.03 and p["yama"] < 0.01 and p["kesik"] < 0.15:
            break                # yeterince temiz: ağırlıklara dokunmadan bitti
    return (bitir(m, en) if en is not None else None), ilk, dok


if __name__ == "__main__":
    a = sys.argv[1:]
    dz, ck = a[0], a[1]
    ops = {a[i][2:]: a[i + 1] for i in range(2, len(a) - 1) if a[i].startswith("--")}
    os.makedirs(ck, exist_ok=True)
    adlar = ops["ad"].split(",") if "ad" in ops else sorted(f[:-5] for f in os.listdir(dz) if f.endswith(".json"))
    if "parca" in ops:
        k, n = map(int, ops["parca"].split("/")); adlar = adlar[k::n]
    if "isaret" in a:             # çözümlerin derinlik payı kuralı seçilir
        for ad in adlar:
            print(isaret_sec(dz, ck, ad), flush=True)
        sys.exit()
    if "iceri" in a:              # taşan iç kat içeri alınır (isaret'ten sonra)
        for ad in adlar:
            print(iceri_al(dz, ck, ad), flush=True)
        sys.exit()
    if "kat" in a:                # iki kat eteğin iç katı (iceri'den sonra)
        for ad in adlar:
            print(kat_al(dz, ck, ad), flush=True)
        sys.exit()
    if "aday" in ops:            # denemelik: tek aday (α tavanı,diz)
        ADAYLAR = (tuple(float(q) for q in ops["aday"].split(",")),)
    taban = {}
    for f in ops["taban"].split(",") if "taban" in ops else []:
        taban.update(json.load(open(f)))
    for ad in adlar:
        t0 = time.time()
        m = olc.yukle(dz, ad)
        c, ilk, dok = coz(m, taban.get(ad))
        for ad_, p in dok:
            print("   %-12s puan %.3f delinme ort %.3f en %.3f yama %.3f kesik %.2f iç %.3f kırış %.4f kalkış %.3f geri %.2f" % (ad_, p["puan"], p["del_ort"], p["del_en"], p["yama"], p["kesik"], p["w"] @ p["ic"], p["w"] @ p["burus"], p["kalk"], p["geri"]))
        e0 = max(ilk.items(), key=lambda e: e[1]["oran"])
        if c is None:
            print("%-16s DEĞİŞMEDİ en kötü %s %%%.3f  %.0fsn" % (ad, e0[0], e0[1]["oran"], time.time() - t0), flush=True)
            json.dump(ilk, open(os.path.join(ck, ad + ".json"), "w"))
            continue
        A = c.A
        r = olc.ozet(m, c.o)
        en = max(r.items(), key=lambda e: e[1]["oran"])
        print("%-16s %s en kötü %s %%%.3f > %s %%%.3f göz %%%.3f yama %%%.3f kesik %.0f cm (kare %d yön %d) α>0 %d/%d ince %d (en çok %.1f cm) atılan %d | %s  %.0fsn" % (ad, c.ad_, e0[0], e0[1]["oran"], en[0], en[1]["oran"],
              max(e["goz"] for e in r.values()), max(e["yama"] for e in r.values()), max(e["kesik"] for e in r.values()), en[1]["kare"], en[1]["yon"], (c.al > 0.02).sum(), A.kumas.sum(), (c.bek > 1e-4).sum(), c.bek.max() * 100, c.atik.sum(),
              " ".join("%s=%.2f>%.2f" % (h, ilk[h]["oran"], e["oran"]) for h, e in r.items() if max(e["oran"], ilk[h]["oran"]) > 0.05), time.time() - t0), flush=True)
        np.savez_compressed(os.path.join(ck, ad + ".npz"), J=c.J, W=c.W.astype(np.float32), V=c.V, atik=c.atik, al=c.al[A.g], degis=np.abs(c.Y - A.Y0).sum(1)[A.g] > 0.01)
        json.dump(r, open(os.path.join(ck, ad + ".json"), "w"))
