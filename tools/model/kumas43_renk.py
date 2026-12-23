#!/usr/bin/env python3
"""KUMAŞ 43, RENK ONARIMI (kumas43_paketle.py çağırır). Dinlenmede görünmeyen kumaş yüzünün dokusu hiç doğru pişmemiştir: g_deri.gd _etek_astar kara
köşeyi tek renkle doldurur, kalanı kara ya da başka kumaşın rengidir. Yürürken açılınca dişli yama, delik ya da yırtık gibi görünür. Burada her şüpheli
yüz, oyunun kendi pozlarında ve sekiz yönde GÖRÜNDÜĞÜ YERE bakılarak onarılır: küçük ve çevresinin çoğu tek bir kumaşla sarılı renk lekesi o kumaşın
rengini alır (leke). Geniş, açık astara ve aynı kumaşın gölgeli kıvrımına dokunulmaz. Yalnız MODEL'deki, önce/sonra gözle bakılıp iyileştiği görülen
modellere uygulanır; ağ ve doku dosyası değişmez, üçgen dokudaki hazır bir renk noktasını gösterir."""
import os
import sys
import numpy as np
import scipy.sparse as sp
from scipy.ndimage import distance_transform_edt
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tests/_kumas43")]
import olc
import kumas43 as K
import kumas43_paketle as PK
from cekirdek import katmanlar, bakis, deri

MODEL = {"kanuni", "zaganos", "baltaoglu", "firuz", "kleopatra", "radu", "biz_kadin2", "biz_kadin3", "asker_yeniceri", "giustiniani2", "imparator",
         "latin_kaptan_c", "minotto", "osm_ulema", "nasreddin", "hacli_sovalye", "urban", "lutfi", "dragan", "notaras", "saniye", "vezir2",
         "aksemseddin", "asker_yeniceri_mavi"}
CEVRE = {"biz_kadin3", "radu", "biz_kadin2", "nasreddin"}      # iç katın bütün gizli yüzü önce çevresindeki kumaşın rengine getirilir
KARA = {"urban", "firuz", "minotto", "dragan", "notaras", "saniye", "vezir2", "aksemseddin", "asker_yeniceri_mavi"}      # çevresinden çok koyu (KARA_ORAN) tek parça da lekedir: dinlenmede neredeyse hiç görünmediği için dokusu karanlıkta pişmiş yüz
KARA_ORAN = 0.62
AZ_GORUNEN = 1.0                           # dinlenmede sekiz yönde yüzün cm²'si başına bundan az piksel (açıktaki yüz ~4)
BACAK = {"zaganos": ((12.0, -1.0, -8.0), 0.42, 0.61)}      # şalvarın düz yüzleri: renk (Lab), yükseklik aralığı (m)
OLCEK = 130.0                              # piksel / m
ATLA = dict(dur=2, konus=3, kalkis=2, yuru=1, yuru_hizli=1, kos=1, otur=2, otur_konus=3, comel=2, egil=2)      # hareketin kaç karede biri
FARK = 6.0                                 # bundan yakın renk zaten aynı (Lab)
GOLGE = 8.0                                # dokulu yüz ancak hedef kumaşın gölgelisi değilse boyanır
EN_ALAN, SARIK, BUYUK = 250.0, 0.62, 1.5   # leke: en çok cm²; çevresinin tek kumaşla sarılı payı; o kumaşın lekeye göre en az büyüklüğü


def _alan(m, V0):
    F = m.F
    return np.linalg.norm(np.cross(V0[F[:, 1]] - V0[F[:, 0]], V0[F[:, 2]] - V0[F[:, 0]]), axis=1) / 2


def gorunen(m, d, g, k, y, t, Fk, eg=10.0):
    """kare k, yön y: piksel başına görünen üçgen (-1 boş ya da zemin)"""
    P = deri(d["V"], d["J"], d["W"].astype(float), m.MW[k]); B = bakis(y, eg); X = P @ B.T
    gz = olc.geri_kare(g, P[:, 1], olc.normal_kare(m, d["J"], d["W"].astype(float), k), B)
    X[:, 2] += gz; Y = P[:, 1] - gz * np.sin(np.radians(eg)); u = np.unique(Fk)
    x0, x1, y0, y1 = X[u, 0].min() - .05, X[u, 0].max() + .05, X[u, 1].min() - .05, X[u, 1].max() + .02
    W = int((x1 - x0) * OLCEK) + 1; H = int((y1 - y0) * OLCEK) + 1
    bas, fz, ft, fb = katmanlar(X, Fk, x0, y0, OLCEK, W, H)
    r = np.full(W * H, -1); do = np.nonzero(np.diff(bas) > 0)[0]; kk = bas[do].copy()
    while True:
        q = ft[kk]; b = fb[kk]; w = np.stack([1 - b.sum(1), b[:, 0], b[:, 1]], 1)
        al = (w * Y[Fk[q]]).sum(1) < 0; ile = al & (kk + 1 < bas[do + 1])
        if not ile.any():
            break
        kk[ile] += 1
    r[do] = np.where(al, -1, t[q])
    return r.reshape(H, W)


def kareler(m, A, d, su):
    """şüpheli yüzün göründüğü bütün görüntüler: (üçgen haritası, hareket)"""
    t = np.nonzero(~d["atik"])[0]; g = K.pay_koy(d["isr"])[A.g]; sr = {}; r = []
    for k, (h, _) in enumerate(m.kare):
        sr[h] = sr.get(h, -1) + 1
        if h not in ATLA or sr[h] % ATLA[h]:
            continue
        for y in range(0, 360, 45):
            G = gorunen(m, d, g, k, float(y), t, m.F[t])
            if su[G[G >= 0]].any():
                r.append((G, h))
    return r


def dinlenme(m, d, g, t):
    """üçgen başına dururken sekiz yönde görünen piksel (kare ortalaması)"""
    r = np.zeros(len(m.F)); ks = [k for k, (h, _) in enumerate(m.kare) if h == "dur"][::3]
    for k in ks:
        for y in range(0, 360, 45):
            G = gorunen(m, d, g, k, float(y), t, m.F[t]); r += np.bincount(G[G >= 0], minlength=len(m.F))
    return r / max(len(ks), 1)


def _dogrusal(L):
    fy = (L[..., 0] + 16) / 116; fx = fy + L[..., 1] / 500; fz = fy - L[..., 2] / 200
    f = lambda t: np.where(t > 6 / 29, t ** 3, 3 * (6 / 29) ** 2 * (t - 4 / 29))
    X = np.stack([f(fx) * .9505, f(fy), f(fz) * 1.089], -1)
    return np.clip(X @ np.linalg.inv(np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]])).T, 0, 1)


def rgb(L):
    """Lab -> 0-255 sRGB"""
    l = _dogrusal(L)
    return np.where(l > .0031308, 1.055 * l ** (1 / 2.4) - .055, 12.92 * l) * 255


def golge_farki(r, h):
    """r, hedef h'nin daha aydınlık ya da koyu hâllerinden birine ne kadar yakın (Lab)"""
    en = np.full(len(r), 1e9); X = _dogrusal(h)
    for f in np.geomspace(.01, 1.6, 22):
        l = np.clip(X * f, 0, 1)
        en = np.minimum(en, np.linalg.norm((PK.lab(np.where(l > .0031308, 1.055 * l ** (1 / 2.4) - .055, 12.92 * l)) - r) * [.8, 1, 1], axis=1))
    return en


def leke(L, S):
    """L: H,W,3 Lab (nan boş); S: şüpheli piksel. Döner: piksel başına oy (1 boya, 0 dokunma, -1 oy yok) ve hedef renk"""
    H, W = S.shape; no = np.arange(H * W).reshape(H, W); dl = np.isfinite(L[..., 0]); P = []; kt = []
    for a, b, la, lb, da, db in ((no[:, :-1], no[:, 1:], L[:, :-1], L[:, 1:], dl[:, :-1], dl[:, 1:]), (no[:-1], no[1:], L[:-1], L[1:], dl[:-1], dl[1:])):
        i = da & db; es = i & (np.linalg.norm(np.where(i[..., None], la - lb, 99), axis=2) < 7.0)
        P.append((a[es], b[es])); kt.append((a[~es & (da | db)], b[~es & (da | db)]))
    r = np.concatenate([p[0] for p in P]); c = np.concatenate([p[1] for p in P])
    n, e = connected_components(sp.csr_matrix((np.ones(len(r)), (r, c)), (H * W, H * W)), directed=False)
    d = dl.ravel(); al = np.bincount(e, d, n); Lr = np.where(d[:, None], L.reshape(-1, 3), 0)
    ort = np.stack([np.bincount(e, Lr[:, z], n) for z in range(3)], 1) / np.maximum(al, 1)[:, None]
    sf = np.bincount(e, S.ravel() & d, n) / np.maximum(al, 1)
    p = np.concatenate([k[0] for k in kt]); q = np.concatenate([k[1] for k in kt]); p, q = np.r_[p, q], np.r_[q, p]
    u = d[p]; p, q = p[u], q[u]; ep = e[p]; eq = np.where(d[q], e[q], n); u = ep != eq
    B = sp.csr_matrix((np.ones(u.sum()), (ep[u], eq[u])), (n, n + 1)); top = np.asarray(B.sum(1)).ravel()
    oy = np.full(n, -1); hd = np.zeros((n, 3)); oy[(sf >= .6) & (al > 0)] = 0
    for i in np.nonzero((sf >= .6) & (al >= 3) & (al * 1e4 / OLCEK ** 2 <= EN_ALAN))[0]:
        j = B.indices[B.indptr[i]:B.indptr[i + 1]]; v = B.data[B.indptr[i]:B.indptr[i + 1]]; ic = j < n; j, v = j[ic], v[ic]
        if not len(j):
            continue
        g = np.linalg.norm(ort[j] - ort[j[v.argmax()]], axis=1) < 10.0
        if v[g].sum() >= SARIK * top[i] and al[j[g]].sum() > BUYUK * al[i]:
            oy[i] = 1; hd[i] = (ort[j[g]] * v[g][:, None]).sum(0) / v[g].sum()
    return np.where(d, oy[e], -1).reshape(H, W), hd[e].reshape(H, W, 3)


class _Ag:
    def __init__(self, m, A, d):
        self.V0, self.N0, _, _, self.renk = olc.hazirla(m); F = m.F
        self.O = self.V0[F].mean(1); self.al = _alan(m, self.V0); self.duz = np.ptp(m.UV[F], axis=1).max(1) < 1e-6
        self.ba = A.bacak[A.F].sum(1) >= 2; self.ic = m.bolge & ~d["atik"] & ~A.ayak[A.F].any(1) & ~PK._ayak(m); self.kum = self.ic & ~self.ba
        self.dis = (self.N0 * olc._eksen_yon(m, self.O)).sum(1)
        q = olc._komsu(self.V0, F).tocoo(); self.a, self.b = q.row, q.col; self.nf = len(F)
        self.duzg = (self.N0[self.a] * self.N0[self.b]).sum(1) > 0.3

    def komsu(self, s, w=None):
        return sp.csr_matrix((np.ones(s.sum()) if w is None else w, (self.a[s], self.b[s])), (self.nf, self.nf))


def cevre(m, A, d, q):
    """iç katın dinlenmede görünmeyen yüzleri: göründüğü karelerde en yakınındaki ana kumaşın (açık önde kendi görünen yüzü) rengi, ağ üstünde yumuşatılmış"""
    renk, al = q.renk, q.al; M = q.komsu(q.kum[q.a] & q.kum[q.b], np.sqrt(al[q.b[q.kum[q.a] & q.kum[q.b]]])); M = M @ M
    kom = (M @ renk[:, 0]) / np.maximum(M @ np.ones(q.nf), 1e-12)
    kara = q.kum & ~q.duz & ~m.gizli & (renk[:, 0] < 11) & (kom > 19) & (al < .0025)
    su = q.ic & (q.duz | m.gizli) | kara; gv = q.ic & ~q.duz & ~m.gizli & ~kara & (renk[:, 0] > 5)
    lab = np.full(q.nf, -1); nl = 0; bac = []
    for s in (0, 1):
        g = np.nonzero(gv & (q.ba == bool(s)))[0]
        if len(g) < 10:
            continue
        mer, e = PK._obek(renk[g] * [.55, 1, 1], al[g], 12.0); pay = np.bincount(e, al[g], len(mer)) / al[g].sum()
        for z in range(len(mer)):
            if pay[z] >= (.09, .15)[s]:
                lab[g[e == z]] = nl; nl += 1; bac.append(s)
    bac = np.array(bac); h = np.full((q.nf, 3), np.nan); oy = np.zeros((q.nf, nl)); rt = np.zeros((q.nf, nl, 3)); say = np.zeros(q.nf)
    for G, _ in kareler(m, A, d, su):
        dl = G >= 0; sp_ = dl & su[G]; gp = dl & (np.where(dl, lab[G], -1) >= 0)
        if not gp.any():
            continue
        D, ix = distance_transform_edt(~gp, return_indices=True); u = sp_ & (D < 14); t = G[u]; k = G[ix[0][u], ix[1][u]]; w = 1 / (D[u] + 2)
        np.add.at(oy, (t, lab[k]), w); np.add.at(rt, (t, lab[k]), w[:, None] * renk[k]); np.add.at(say, t, 1)
    x = np.nonzero(su & (oy.sum(1) > 0))[0]; p = np.zeros_like(oy); p[x] = oy[x] / oy[x].sum(1, keepdims=True); gr = np.zeros(q.nf, bool); gr[x] = True
    s = gr[q.a] & gr[q.b] & q.duzg; w = np.linalg.norm(q.O[q.a[s]] - q.O[q.b[s]], axis=1) + 1e-5
    M = q.komsu(s, np.sqrt(al[q.b[s]] * np.minimum(say[q.b[s]], 400)) / np.maximum(w, .004)); M = sp.diags(1 / np.maximum(np.asarray(M.sum(1)).ravel(), 1e-12)) @ M; p0 = p.copy()
    for _ in range(25):
        p = .35 * p0 + .65 * (M @ p)
    l = p.argmax(1); c = rt.sum(0) / np.maximum(oy.sum(0), 1e-9)[:, None]
    h[x] = np.where(oy[..., None] > 0, rt / np.maximum(oy, 1e-9)[..., None], c[None])[x, l[x]]
    s = gr[q.a] & gr[q.b] & (l[q.a] == l[q.b]); M = q.komsu(s); n = np.asarray(M.sum(1)).ravel()
    for _ in range(12):
        hh = np.where(np.isfinite(h), h, 0); h[x] = ((M @ hh + hh) / (n + 1)[:, None])[x]
    h[su & q.ba & ~q.duz & (renk[:, 0] >= 9) & (p[:, bac == 0].sum(1) < .75)] = np.nan      # dokusu sağlam gizli bacak: ancak hep kumaşla çevriliyse
    h[~(np.linalg.norm((h - renk) * [.8, 1, 1], axis=1) > FARK)] = np.nan
    return h


def onar(m, A, d, boya):
    """boya: paketle'nin adıyla kurallarından sonra üçgenin rengi (0-255; boyanmayan -1). Döner: yeni hedef renk (Lab; nan: dokunulmaz)"""
    q = _Ag(m, A, d); r = np.where(boya[:, :1] >= 0, PK.lab(np.maximum(boya, 0) / 255.), q.renk); h = np.full((q.nf, 3), np.nan)
    if m.ad in PK.ASTAR_HEDEF:              # açık önün tek renk iç katı: arasında kalan işleme ve kara parça da aynı rengi alır
        ton = np.array(PK.ASTAR_HEDEF[m.ad], float); M = q.komsu(q.kum[q.a] & q.kum[q.b]); pay = (M @ (M @ (q.duz * q.al))) / np.maximum(M @ (M @ q.al), 1e-12)
        g = np.nonzero(q.kum & ~q.duz & ~m.gizli & (q.renk[:, 0] > 5))[0]; g = g[(PK._ton_farki(q.renk[g], ton[None]) < 12) & (np.hypot(q.renk[g, 1], q.renk[g, 2]) > 25)]
        h[q.kum & (q.duz | m.gizli | ((pay > .3) & (q.dis > 0)))] = np.median(q.renk[g[q.renk[g, 0] >= np.percentile(q.renk[g, 0], 50)]], axis=0)
    if m.ad in BACAK:
        c, y0, y1 = BACAK[m.ad]; h[q.ic & q.duz & (q.ba | (q.dis > 0)) & (q.O[:, 1] > y0) & (q.O[:, 1] < y1)] = c
    if m.ad in CEVRE:
        h = cevre(m, A, d, q)
    u = np.isfinite(h[:, 0]); r[u] = h[u]
    su = q.ic & (q.duz | m.gizli | ((q.renk[:, 0] < 11) & q.kum & (q.al < .0025)))
    if m.ad in KARA:
        t = np.nonzero(~d["atik"])[0]; su |= q.ic & (dinlenme(m, d, K.pay_koy(d["isr"])[A.g], t) < AZ_GORUNEN * q.al * 1e4)
    IM = kareler(m, A, d, su)
    for _ in range(2):
        bo = np.zeros(q.nf); ko = np.zeros(q.nf); rs = np.zeros((q.nf, 3))
        for G, hr in IM:
            dl = G >= 0; S = dl & su[G]; oy, hd = leke(np.where(dl[..., None], r[G], np.nan), S); w = 2.0 if hr == "dur" else 1.0
            u = S & (oy == 1); np.add.at(bo, G[u], w); np.add.at(rs, G[u], hd[u] * w); np.add.at(ko, G[S & (oy == 0)], w)
        # karar parça parça: düzgün süren, aynı renkteki şüpheli yüzler birlikte
        s = su[q.a] & su[q.b] & q.duzg & (np.linalg.norm(r[q.a] - r[q.b], axis=1) < 6)
        nc, par = connected_components(q.komsu(s), directed=False); B = np.bincount(par, bo, nc); KO = np.bincount(par, ko, nc)
        C = np.stack([np.bincount(par, rs[:, z], nc) for z in range(3)], 1) / np.maximum(B, 1e-9)[:, None]; cok = (B > KO)[par]
        x = su & (bo + ko > 0) & ((cok & (bo >= .5 * ko)) | (bo > 2.5 * ko)); y = np.where((cok & (B[par] > 0))[:, None], C[par], rs / np.maximum(bo, 1e-9)[:, None])
        x &= (np.linalg.norm(y - r, axis=1) > FARK) & (q.duz | (golge_farki(r, y) > GOLGE) | ((r[:, 0] < KARA_ORAN * y[:, 0]) & (m.ad in KARA)))
        if not x.any():
            break
        r[x] = y[x]; h[x] = y[x]
    return h
