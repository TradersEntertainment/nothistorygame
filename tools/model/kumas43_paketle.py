#!/usr/bin/env python3
"""kumas43_paketle.py <poz klasörü> <çözüm klasörü> [--ad a,b] [--parca k/n] [--cikti klasör] [--goster png]
KUMAŞ 43: kumas43.py çözümünü (köşe ağırlığı, gizli bacağın çekilmesi, atılan iç üçgen) ve astar rengini oyunun okuyacağı veriye çevirir:
assets/models/g/kadro/kumas/<ad>.json (scripts/npc/g_deri_kumas.gd). Köşe kimliği konumdur (0,1 mm). --katalog: bütün dosyaların özeti.
ASTAR RENGİ (GOZ_K43_1): g_deri.gd'nin etek astarı adımı koyu gölgeli yüzleri tek renge boyarken komşusu başka giysi olan yamalar bırakıyor
(Fatih'in yeşil entarisinde köşeli kahverengi parçalar) ve kimi iç yüzü kara bırakıyor (Theodoros'un etek içi). Tek renk yama, yüzeyi
süren komşusunun rengini alır; kara iç yüz, üstündeki kumaşın renginin koyusunu alır."""
import os
import sys
import json
import zlib
import base64
import hashlib
import numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tests/_kumas43"))
import olc
import kumas43 as K
from cekirdek import doku_oku

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
KAT, KAY = 1e4, 1e5
SURUM = 5
TON_KARA = 0.5


def lab(rgb):
    """0-1 sRGB -> Lab"""
    p = np.clip(rgb, 0, 1)
    l = np.where(p > 0.04045, ((p + 0.055) / 1.055) ** 2.4, p / 12.92)
    X = l @ np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]]).T / np.array([.9505, 1, 1.089])
    f = np.where(X > 0.008856, np.cbrt(X), 7.787 * X + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def _ayak(m):
    y = m.yogun()[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)
    return y[m.F].max(1) > 0.5


def _obek(R, w, en=14.0, cok=8):
    """renkleri (Lab) ağırlıklı öbekler: merkezler, etiket"""
    mer = [np.average(R, axis=0, weights=w)] if not len(R) else [R[w.argmax()]]
    while len(mer) < cok:
        d = np.linalg.norm(R[:, None] - np.array(mer)[None], axis=2).min(1)
        i = (d * np.sqrt(w)).argmax()
        if d[i] < en:
            break
        mer.append(R[i])
    mer = np.array(mer)
    for _ in range(12):
        e = np.linalg.norm(R[:, None] - mer[None], axis=2).argmin(1)
        mer = np.array([np.average(R[e == i], axis=0, weights=w[e == i]) if (e == i).any() else mer[i] for i in range(len(mer))])
    return mer, np.linalg.norm(R[:, None] - mer[None], axis=2).argmin(1)


TON_MODEL = {"fatih"}      # ton yaması bulunan 4 modele gözle bakıldı: yalnız Fatih'inki kusur (lutfi: mavi astar doğru, senatör ve imparator önemsiz)
TON_ACI = 50.0       # yama ancak TONU ayrıysa boyanır (kahverengi yama yeşil etekte); aynı tonun koyusu doğal astardır


def _ton_farki(p, q):
    """iki Lab renginin ton açısı farkı (derece); soluk renkte 0"""
    a = np.degrees(np.arctan2(p[:, 2], p[:, 1]) - np.arctan2(q[:, 2], q[:, 1]))
    a = np.abs((a + 180) % 360 - 180)
    return np.where((np.hypot(p[:, 1], p[:, 2]) > 10) & (np.hypot(q[:, 1], q[:, 2]) > 10), a, 0.0)


ANA_PAY = 0.10       # giysinin ana rengi: görünen kumaşın en az bu kadarı (biye, kuşak ana renk değildir)
CEVRE = 0.5          # yamanın düzgün süren sınırının en az bu kadarı hedef renkte olmalı


YAMA_FARK = 13.0     # bacak yüzündeki yama ancak renginin tonu komşusundan bu kadar ayrıysa boyanır (Lab a, b)
YAMA_YOL = 0.16      # en yakın dokulu komşuya yüzey boyunca en çok (m)
# Yama bulunan 26 modele gözle bakıldı: bunlarda kusur, kapanıyor (değer: yüzey yolu, renk sayısı). Ötekiler ya önemsiz ya da komşusu beyaz çorap,
# nakış, püskül olduğundan boya bozuyor (mozart, minotto, kanuni): dokunulmaz
KARA_ACIK = {"hacli_sovalye"}
ASTAR_HEDEF = {"kanuni": (25.0, 40.0, 25.0)}      # açık önün astarı bu tona en yakın görünen kumaşın rengini alır (Lab)
YAMA_MODEL = {"asker_yeniceri": (YAMA_YOL, 6), "zaganos": (YAMA_YOL, 6), "leonardo": (YAMA_YOL, 6), "firuz": (YAMA_YOL, 6), "tolga_kaftan": (YAMA_YOL, 6)}


def bacak_yamasi(m, duz, atik, K, N0, V0, renk, yol=YAMA_YOL):
    """Bacağın KENDİ yüzünde kalmış astar (şalvarın kıvrımı, çizmenin ağzı): g_deri.gd _etek_astar kara köşeyi astar rengine boyar, bacağın
    gölgeli kıvrımı da kara olduğundan mavi şalvarın üstünde kırmızı dişler kalır (GOZ_K43_3 yeniçeri). Yüzü bacak ekseninden dışarı bakan tek
    renk üçgen, yüzeyi süren en yakın dokulu üçgenlerin rengini alır. Döner: hedef renk (Lab, nan: dokunulmaz)"""
    from scipy.sparse.csgraph import dijkstra
    import scipy.sparse as sp
    F = m.F; O = V0[F].mean(1)
    dis = (N0 * olc._eksen_yon(m, O)).sum(1)
    ada = duz & (dis > 0.2)
    kay = m.bolge & ~duz & ~atik & ~m.gizli & (renk[:, 0] > 6)
    h = np.full((len(F), 3), np.nan)
    if not ada.any() or not kay.any():
        return h
    a, b = K.row, K.col
    s = (N0[a] * N0[b]).sum(1) > 0.3
    s &= (duz | kay)[a] & (duz | kay)[b] if m.ad in olc.SALVAR else (ada | kay)[a] & (ada | kay)[b]
    G = sp.csr_matrix((np.linalg.norm(O[a[s]] - O[b[s]], axis=1) + 1e-5, (a[s], b[s])), (len(F), len(F)))
    # şalvarı etekten ayrılmış modelde şalvar ve çizme yüzü rengini yalnız şalvar/çizmeden alır (etekten değil); yüzeyi süren yoksa en yakındakinden
    uz = m.uzuv if m.ad in olc.SALVAR else np.zeros(len(F), bool)
    ek = duz & uz & ~ada
    for sec, kk in ((ada & ~uz, kay), (ada & uz | ek, kay & uz)):
        ix = np.nonzero(sec)[0]; kx = np.nonzero(kk)[0]
        if not len(ix) or not len(kx):
            continue
        D = dijkstra(G, directed=False, indices=ix, limit=yol)[:, kx]
        q = min(7, len(kx))
        en = np.argpartition(D, q - 1, axis=1)[:, :q]; d = np.take_along_axis(D, en, 1)
        if uz.any() and sec[ix[0]] and uz[ix[0]]:
            de, ee = cKDTree(O[kx]).query(O[ix], k=q, distance_upper_bound=0.3)
            de, ee = de.reshape(len(ix), q), ee.reshape(len(ix), q)
            yok = ~np.isfinite(d).any(1)
            en[yok], d[yok] = ee[yok], de[yok]
        for i, t in enumerate(ix):
            u = np.isfinite(d[i])
            if u.any():
                r = np.median(renk[kx[en[i][u]]], axis=0)
                if np.linalg.norm(r[1:] - renk[t, 1:]) > YAMA_FARK:
                    h[t] = r
    return h


def astar_renk(m, atik, coz=None):
    """coz: çözüm (npz); verilirse oyunda leke görünen yüzler de onarılır. yeniden boyanan üçgenler: (üçgen sırası, palet sırası), palet [u, v, ton]"""
    from scipy.sparse.csgraph import connected_components
    import scipy.sparse as sp
    V0, N0, isa, snf, renk = olc.hazirla(m)
    F = m.F
    dk = doku_oku(KOK, m.ad)
    h, w = dk.shape[:2]
    uv = m.UV[F]
    alan = np.linalg.norm(np.cross(V0[F[:, 1]] - V0[F[:, 0]], V0[F[:, 2]] - V0[F[:, 0]]), axis=1) / 2
    duz = (np.ptp(uv, axis=1).max(1) < 1e-6) & (m.C[F][:, :, :3].max((1, 2)) < 0.995) & m.bolge & ~atik
    K = olc._komsu(V0, F).tocoo()
    puru = (N0[K.row] * N0[K.col]).sum(1) > 0.3
    a, b = K.row[puru], K.col[puru]
    hedef = np.full(len(F), -1)
    pal = []                                   # Lab hedef, ton
    # 1) tek renk yama: düzgün süren sınırının çoğu giysinin başka bir ana rengiyse o rengi alır
    ku = m.bolge & ~duz & ~atik & ((snf & 4) == 0) & ((snf & 64) == 0) & ~_ayak(m) & (renk[:, 0] > 8)
    gk = np.nonzero(ku & ~m.gizli)[0]
    if m.ad in TON_MODEL and duz.any() and len(gk) > 20:
        RK = renk * np.array([0.5, 1, 1])          # gölge aynı kumaştır: açıklık yarı ağırlıkta
        mer, e = _obek(RK[gk], alan[gk], 13.0)
        pay = np.bincount(e, alan[gk], len(mer)) / alan[gk].sum()
        et = np.linalg.norm(RK[:, None] - mer[None], axis=2)
        lbl = np.where(ku & (et.min(1) < 20), et.argmin(1), -1)
        # oy: ana renk değilse en yakın ana renk (aynı kumaşın solgun ya da gölgeli yeri), o da uzaksa yok sayılır
        ea = np.where(pay[None] >= ANA_PAY, et, 1e9)
        oyr = np.where(ku & (ea.min(1) < 22), ea.argmin(1), len(mer))
        s = duz[a] & duz[b] & (np.linalg.norm(renk[a] - renk[b], axis=1) < 8)
        nc, par = connected_components(sp.csr_matrix((np.ones(s.sum()), (a[s], b[s])), (len(F), len(F))), directed=False)
        for _ in range(6):
            oy = np.zeros((nc, len(mer) + 1))
            s = duz[a] & (par[a] != par[b]) & ~atik[b] & m.bolge[b] & (duz[b] | ku[b])       # bacak ve çizme sınırı oy vermez
            q = np.where(duz[b], np.where(hedef[b] >= 0, hedef[b], len(mer)), oyr[b])
            np.add.at(oy, (par[a[s]], q[s]), np.sqrt(np.minimum(alan[a[s]], alan[b[s]])))
            top = oy.sum(1)
            oy[:, :-1][:, pay < ANA_PAY] = 0
            en = oy[:, :-1].argmax(1); ok = oy[np.arange(nc), en] > CEVRE * np.maximum(top, 1e-12)
            t = np.nonzero(duz & ok[par] & (hedef < 0))[0]
            t = t[_ton_farki(renk[t], mer[en[par[t]]]) > TON_ACI]
            if not len(t):
                break
            hedef[t] = en[par[t]]
        # hedef renk: o kumaşın aydınlık yerinin rengi (iç yüz zaten gölgede kalır; koyu renk delik gibi görünür)
        for i in range(len(mer)):
            g = gk[e == i]
            if not len(g):
                pal.append((renk[gk].mean(0), 1.0)); continue
            u = g[renk[g, 0] >= np.percentile(renk[g, 0], 60)]
            pal.append((np.median(renk[u], axis=0), 1.0))
    # 1b) astarı kaftanın renginde kalmış açık ön: bütün tek renk yüzler, açıklıkta görünen entarinin rengini alır
    if m.ad in ASTAR_HEDEF and duz.any():
        g = gk[(_ton_farki(renk[gk], np.array(ASTAR_HEDEF[m.ad], float)[None]) < 12.0) & (np.hypot(renk[gk, 1], renk[gk, 2]) > 25)]; hedef[np.nonzero(duz)[0]] = len(pal)
        pal.append((np.median(renk[g[renk[g, 0] >= np.percentile(renk[g, 0], 50)]], axis=0), 1.0))
    # 2) kara iç yüz: üstündeki kumaşın koyusu. Açık renkli kumaşın (L > 55) İÇE bakan yüzünde koyu gri parça da delik gibi görünür (haçlının önlüğü)
    ac = np.zeros(len(F), bool); dx = np.nonzero(m.kumas & ~m.gizli & ~atik)[0]
    if m.ad in KARA_ACIK and len(dx) > 20 and ((N0[dx] * olc._eksen_yon(m, V0[F[dx]].mean(1))).sum(1) > 0.3).sum() > 20:
        O_ = V0[F].mean(1); dx = dx[(N0[dx] * olc._eksen_yon(m, O_[dx])).sum(1) > 0.3]; e_, i_ = cKDTree(O_[dx]).query(O_, k=12); l_ = np.median(renk[dx][i_][:, :, 0], axis=1)
        ac = m.bolge & ~atik & (hedef < 0) & ((snf & (4 | 64)) == 0) & ((N0 * olc._eksen_yon(m, O_)).sum(1) < 0.1) & (l_ > 55) & (renk[:, 0] < 0.6 * l_) & (e_[:, 0] < 0.15)
        if ac.any():
            hedef[ac] = len(pal); pal.append((np.median(renk[dx][i_[ac]].reshape(-1, 3), axis=0), 0.85))
    kara = m.gizli & m.bolge & ~atik & (hedef < 0) & (renk[:, 0] < 9) & ((snf & 32) > 0) & ((snf & 64) == 0)
    dis = np.nonzero(m.kumas & ~m.gizli & ~atik)[0]
    if kara.any() and len(dis) > 20:
        kx = np.nonzero(kara)[0]
        O = V0[F].mean(1)
        d, i = cKDTree(O[dis]).query(O[kx], k=min(12, len(dis)))
        r = np.median(renk[dis][i], axis=1)
        t = (d[:, 0] < 0.12) & (r[:, 0] > 28)
        if t.any():
            kx, r = kx[t], r[t]
            mer = [r[0]]
            for q in r:
                if min(np.linalg.norm(q - z) for z in mer) > 14 and len(mer) < 5:
                    mer.append(q)
            mer = np.array(mer); e = np.linalg.norm(r[:, None] - mer[None], axis=2).argmin(1)
            for z in range(len(mer)):
                hedef[kx[e == z]] = len(pal); pal.append((np.median(r[e == z], axis=0), TON_KARA))
    # 3) bacağın kendi yüzünde kalmış astar yaması
    R = bacak_yamasi(m, duz & (hedef < 0), atik, K, N0, V0, renk, YAMA_MODEL[m.ad][0]) if m.ad in YAMA_MODEL else np.full((1, 3), np.nan)
    ix = np.nonzero(np.isfinite(R[:, 0]))[0]
    if len(ix):
        mer, e = _obek(R[ix], alan[ix], 9.0, YAMA_MODEL[m.ad][1])
        for i in range(len(mer)):
            hedef[ix[e == i]] = len(pal); pal.append((mer[i], 1.0))
    # 4) oyunda küçük leke gibi görünen iç yüz: çevresini saran kumaşın rengi (kumas43_renk.py)
    import kumas43_renk as RK
    if coz is not None and "isr" in coz and m.ad in RK.MODEL:
        P = _dokuda(m, dk, uv, duz, pal); bo = np.full((len(F), 3), -1.0)
        for i, (u, v, ton) in enumerate(P):
            bo[hedef == i] = dk[int(v * (h - 1)), int(u * (w - 1))].astype(float) * ton
        R = RK.onar(m, RK.K.Ag(m), coz, bo); ix = np.nonzero(np.isfinite(R[:, 0]))[0]
        if len(ix):
            mer, e = _obek(R[ix], alan[ix], 5.0, 24)
            for i in range(len(mer)):
                if (e == i).any():
                    hedef[ix[e == i]] = len(pal); pal.append((mer[i], 1.0))
    P = _dokuda(m, dk, uv, duz, pal)
    ix = np.nonzero(hedef >= 0)[0]
    kul = np.unique(hedef[ix])                 # yalnız kullanılan renkler
    return ix, np.searchsorted(kul, hedef[ix]), [P[i] for i in kul]


def _dokuda(m, dk, uv, duz, pal):
    """palet -> dokuda o renge en yakın nokta (üçgen ağırlık merkezleri): [u, v, ton]"""
    h, w = dk.shape[:2]
    gor = np.nonzero(m.bolge & ~m.gizli & ~duz)[0]
    c = uv[gor].mean(1)
    T = lab(dk[(np.mod(c[:, 1], 1) * (h - 1)).astype(int), (np.mod(c[:, 0], 1) * (w - 1)).astype(int)] / 255.0)
    P = []
    for r, ton in pal:
        i = np.linalg.norm(T - r, axis=1).argmin()
        u = (np.floor(np.mod(c[i], 1) * (np.array([w, h]) - 1)) + 0.5) / np.array([w, h])
        P.append([round(float(u[0]), 6), round(float(u[1]), 6), ton])
    return P


def paketle(m, coz, cikti):
    d = np.load(os.path.join(coz, m.ad + ".npz")) if os.path.exists(os.path.join(coz, m.ad + ".npz")) else None
    J, W, V, atik = (d["J"], d["W"].astype(float), d["V"], d["atik"]) if d is not None else (m.J, m.W, m.V, np.zeros(len(m.F), bool))
    bx, bp, pal = astar_renk(m, atik, d)
    q = np.round(m.V * KAT).astype(np.int64)
    # değişen köşeler
    Y0 = m.yogun(); Y1 = np.zeros_like(Y0)
    for k in range(4):
        np.add.at(Y1, (np.arange(len(V)), J[:, k]), W[:, k])
    ag = np.abs(Y1 - Y0).sum(1) > 0.01
    kay = np.abs(V - m.V).max(1) > 1e-5
    ucg = np.zeros(len(m.F), bool); ucg[atik] = True; ucg[bx] = True
    # yalnız atılan/boyanan üçgenin köşesi de düğüm olur
    k_ = ag | kay
    k_[m.F[ucg].ravel()] = True
    # derinlik payı işareti: 0 bacak, 1 ayak, 2 dinlenmede görünmeyen bacak, 3 astar, 4 küçük pay; düğüm 12 bit
    A = K.Ag(m)
    isr = (np.full(A.n, -1) if d is None else d["isr"] if "isr" in d else K.isaret(m, A))[A.g]          # çözümü olmayan modelde ham hâl en iyisidir (isaret_sec)
    kul = np.zeros(len(V), bool); kul[m.F.ravel()] = True
    isr[~kul | (m.C[:, 3] < 0.999)] = -1
    k_ |= isr >= 0
    if not k_.any():
        return None
    # aynı anahtar aynı üçlüyü verdiğinden, anahtarı düğümlerden biriyle çakışan bütün köşeler düğümdür
    dk_, ters = np.unique(q[k_], axis=0, return_inverse=True)
    n = len(dk_)
    assert np.abs(dk_).max() < 32000 and n < 4096, (m.ad, n)
    ilk = np.full(n, -1); ki = np.nonzero(k_)[0]; ilk[ters.ravel()[::-1]] = ki[::-1]
    dug = np.full(len(V), -1); dug[ki] = ters.ravel()
    agn = np.zeros(n, bool); np.logical_or.at(agn, dug[ki], ag[ki])
    kyn = np.zeros(n, bool); np.logical_or.at(kyn, dug[ki], kay[ki])
    # değişen köşeyi temsil eden köşe
    for x, tem in ((ag, None), (kay, None)):
        i = np.nonzero(x)[0]; ilk[dug[i]] = i
    ham = dk_.astype("<i2").tobytes()
    kem = sorted(set(J[ilk[agn]][W[ilk[agn]] > 0].ravel().tolist())); ks = {b: i for i, b in enumerate(kem)}
    nw = 0; par = []
    for i in np.nonzero(agn)[0]:
        k = ilk[i]; w = np.round(W[k] / W[k].sum() * 255).astype(int); w[w.argmax()] += 255 - w.sum()
        par.append(np.uint16(i).tobytes() + bytes(ks[int(b)] if x > 0 else 0 for b, x in zip(J[k], w)) + bytes(int(x) for x in w)); nw += 1
    ham += b"".join(par)
    par = []; 
    for i in np.nonzero(kyn)[0]:
        k = ilk[i]; dv = np.round((V[k] - m.V[k]) * KAY).astype(np.int64)
        assert np.abs(dv).max() < 32000, (m.ad, dv)
        par.append(np.uint16(i).tobytes() + dv.astype("<i2").tobytes())
    ham += b"".join(par); nd = len(par)
    gi = np.unique(dug[isr >= 0] | (isr[isr >= 0] << 12)); ham += gi.astype("<u2").tobytes()
    # Godot sırası: poz dökümü yüzleri ters çevirerek okur (cekirdek.Model): oyun üçlüsü [::-1]
    U = dug[m.F[atik]][:, ::-1]
    ham += U.astype("<u2").tobytes()
    B = dug[m.F[bx]][:, ::-1]
    ham += np.c_[B, bp[:, None]].astype("<u2").tobytes() if len(bx) else b""
    c = zlib.compress(ham, 9)
    j = dict(surum=SURUM, n=n, nw=nw, nd=nd, ng=len(gi), na=int(atik.sum()), nb=len(bx), boy=len(ham), kemik=[m.kemik[b] for b in kem], renk=pal, veri=base64.b64encode(c).decode())
    if hasattr(m, "pel_par"):          # uzunluklar ağ uzayında
        q = m.pel_par; j["pelerin"] = dict(c=[round(x, 5) for x in q["c"]], boy=round(q["boy"] / m.olcek, 5), r0=round(q["r0"] / m.olcek, 5), yok=round(olc.PEL_YOK / m.olcek, 5),
                                           prof=[round(x, 5) for x in q["prof"]], nokta=[[a, *(round(x, 5) for x in b)] for a, *b in q["nokta"]])
    os.makedirs(cikti, exist_ok=True)
    s = json.dumps(j, ensure_ascii=False, separators=(",", ":"))
    open(os.path.join(cikti, m.ad + ".json"), "w").write(s)
    return dict(n=n, nw=nw, nd=nd, ng=len(gi), na=int(atik.sum()), nb=len(bx), bayt=len(s))


def katalog(cikti):
    k = {}
    for f in sorted(os.listdir(cikti)):
        if f.endswith(".json") and f != "kumas_katalog.json":
            d = open(os.path.join(cikti, f), "rb").read()
            k[f[:-5]] = ("P" if b'"pelerin"' in d else "E" if b"CalfEtek" in d else "K") + hashlib.md5(d).hexdigest()[:12]      # E: etek kemikleri ister, P: pelerin kemiği de (g_deri_kumas.gd etek_iskelet)
    json.dump(k, open(os.path.join(cikti, "kumas_katalog.json"), "w"), indent=0, sort_keys=True)
    return k


if __name__ == "__main__":
    a = sys.argv[1:]
    dz, coz = a[0], a[1]
    ops = {a[i][2:]: a[i + 1] for i in range(2, len(a) - 1) if a[i].startswith("--")}
    cikti = ops.get("cikti", os.path.join(KOK, "assets/models/g/kadro/kumas"))
    adlar = ops["ad"].split(",") if "ad" in ops else sorted(f[:-5] for f in os.listdir(dz) if f.endswith(".json"))
    if "parca" in ops:
        k, n = map(int, ops["parca"].split("/")); adlar = adlar[k::n]
    for ad in adlar:
        print(ad, paketle(olc.yukle(dz, ad), coz, cikti), flush=True)
    print("katalog", len(katalog(cikti)))
