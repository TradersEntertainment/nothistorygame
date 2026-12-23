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
 5. Dinlenmede ve hiçbir pozda görünmeyen, ama yine de delen iç üçgen atılır.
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
        bol = koy(m.bolge, 0.5) & (kolp < 0.3)
        uz = koy(m.uzuv, 0.5)
        giz = koy(m.gizli & m.bolge, 0.999)
        # Bacak ekseni
        self.eksen = {}
        for y in ("L_", "R_"):
            self.eksen[y] = [m.kem_yer[y + q] * m.olcek for q in ("Thigh", "Calf", "Foot")]
        ek, d = self.yakin_eksen(self.X)
        disa = ((self.X - ek) * self.N).sum(1) / np.maximum(d, 1e-9)
        ayak = self.Y0[:, [i for i, q in enumerate(m.kemik) if "Foot" in q or "Toe" in q]].sum(1)
        ayak_y = max(self.eksen["L_"][2][1], self.eksen["R_"][2][1]) + 0.02
        self.ayak = (ayak > 0.5) & (self.X[:, 1] < ayak_y) & (d < 0.2)
        self.bacak = bol & (uz | self.ayak | (giz & (disa > 0.35) & (d < 0.26)))       # gerçek bacak yüzü (görünen ya da kumaşın altındaki)
        self.astar = bol & giz & ~self.bacak
        self.gizli_bacak = self.bacak & giz & ~self.ayak
        self.dis_yon = (self.X - ek) / np.maximum(d, 1e-6)[:, None]; self.uzak = d
        bel = m.bel_y * m.olcek
        self.kumas = bol & ~self.bacak & ~self.astar & (self.X[:, 1] < bel + 0.02)
        self.bol = bol
        e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), axis=1)
        e = np.unique(e[e[:, 0] != e[:, 1]], axis=0)
        self.E = e
        self.L = np.linalg.norm(self.X[e[:, 0]] - self.X[e[:, 1]], axis=1)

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
        ic = np.nonzero(self.astar)[0]
        if not len(ic):
            return Y
        dis = np.nonzero(self.bol & ~self.astar & ~self.bacak)[0]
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

    def dort(self, Y):
        """düğüm ağırlığı -> köşe başına en büyük 4"""
        s = np.argsort(-Y, axis=1)[:, :4]
        w = np.take_along_axis(Y, s, 1); w = np.where(w < 0.004, 0, w)
        w /= w.sum(1, keepdims=True)
        s = np.where(w > 0, s, 0)
        return s[self.g].astype(np.int32), w[self.g]


INCE_EN = 0.045      # gizli bacak yüzü eksenine en çok bu kadar çekilir (m)
INCE_PAY = 0.45      # ve eksene uzaklığının en çok bu kesri


class Cozum:
    def __init__(self, m):
        self.m = m
        A = self.A = Ag(m)
        self.BA = A.bacak_alani()
        self.al = np.zeros(A.n)
        self.be = np.zeros(A.n)
        self.sik = np.ones(A.n)
        self.atik = np.zeros(len(m.F), bool)

    def kur(self):
        A, al = self.A, self.al
        Y = A.Y0 * (1 - al[:, None]) + self.BA * al[:, None]
        Y[~A.kumas] = A.Y0[~A.kumas]
        self.Y = A.astar_isle(Y, self.sik)
        self.J, self.W = A.dort(self.Y)
        be = np.minimum(self.be, np.minimum(INCE_EN, A.uzak * INCE_PAY))
        self.V = self.m.V - (be[:, None] * A.dis_yon)[A.g] / self.m.olcek
        self.bek = be
        return self

    def olc(self, kareler=None, **k):
        return olc.olc(self.m, kareler, self.J, self.W, V=self.V, atik=self.atik, **k)


def duzelt(m, tur=14):
    c = Cozum(m)
    A = c.A
    nf = len(m.kare)
    F = A.F
    kuv = A.kumas
    gecmis = []
    for it in range(tur):
        o = c.kur().olc(range(it % 4, nf, 4), cift=True, s=170.0)
        p = o["cift"]
        gecmis.append(o["T"].mean() / o["S"] * 100)
        ba = A.bacak[F[p[:, 1]]].any(1)
        # bacağın deldiği kumaş: α artar
        kot = np.bincount(p[ba, 2], minlength=len(m.F)) >= 3
        gb = A.gizli_bacak[F[p[:, 1]]].any(1)
        gk = np.bincount(p[gb, 1], minlength=len(m.F)) >= 3
        if not kot.any() and it >= 4:
            break
        h = np.zeros(A.n)
        for k in range(3):
            np.maximum.at(h, F[kot, k], c.al[F[kot, k]] + 0.35)
        # α dolmuş ama hâlâ delinen kumaş (ve dış yüzünü delen astar): alan sıkılaşır
        s_ = np.zeros(A.n)
        ak = np.bincount(p[A.astar[F[p[:, 1]]].any(1), 1], minlength=len(m.F)) >= 3
        for k in range(3):
            q = F[kot, k]; np.maximum.at(s_, q[c.al[q] > 0.9], 1.0)
            np.maximum.at(s_, F[ak, k], 1.0)
        if s_.any():
            art = A.yay(s_, R=0.05)
            c.sik = np.minimum(c.sik * (1 + 2.0 * art), 60.0)
            c.BA = A.bacak_alani(c.sik)
        c.al = np.where(kuv, np.clip(np.maximum(c.al, A.yay(np.clip(np.where(kuv, h, 0), 0, 1.0), mask=kuv)), 0, 1), 0)
        if it >= 2 and gk.any():      # önce ağırlık; yetmediği yerde gizli bacak içeri
            h = np.zeros(A.n)
            for k in range(3):
                np.maximum.at(h, F[gk, k], c.be[F[gk, k]] + 0.012)
            h = np.where(A.gizli_bacak, h, 0) / INCE_EN
            c.be = np.where(A.gizli_bacak, np.maximum(c.be, A.yay(np.clip(h, 0, 1), R=0.11, mask=A.gizli_bacak) * INCE_EN), 0)
    o = c.kur().olc()
    # hiç görünmeyen ama delen iç yüzler
    aday = m.gizli & m.bolge & (o["kotu"] > 0) & (o["iyi"] == 0)
    if aday.any():
        for eg in (-20.0, 35.0):
            o2 = c.olc(range(0, nf, 2), egim=eg)
            aday &= o2["iyi"] == 0
        c.atik |= aday
        o = c.olc()
    c.o = o
    c.gecmis = gecmis
    c.ilk = olc.ozet(m, olc.olc(m, range(0, nf, 2), s=170.0))
    return c


if __name__ == "__main__":
    a = sys.argv[1:]
    dz, ck = a[0], a[1]
    ops = {a[i][2:]: a[i + 1] for i in range(2, len(a) - 1) if a[i].startswith("--")}
    os.makedirs(ck, exist_ok=True)
    adlar = ops["ad"].split(",") if "ad" in ops else sorted(f[:-5] for f in os.listdir(dz) if f.endswith(".json"))
    if "parca" in ops:
        k, n = map(int, ops["parca"].split("/")); adlar = adlar[k::n]
    for ad in adlar:
        t0 = time.time()
        m = olc.yukle(dz, ad)
        c = duzelt(m)
        A = c.A
        r = olc.ozet(m, c.o)
        en = max(r.items(), key=lambda e: e[1]["oran"])
        print("%-16s en kötü %-10s %%%.3f göz %%%.3f (kare %d yön %d) α>0 %d/%d ince %d (en çok %.1f cm) atılan %d | %s | %s  %.0fsn" % (ad, en[0], en[1]["oran"],
              max(e["goz"] for e in r.values()), en[1]["kare"], en[1]["yon"], (c.al > 0.02).sum(), A.kumas.sum(), (c.bek > 1e-4).sum(), c.bek.max() * 100, c.atik.sum(),
              " ".join("%s=%.2f" % (h, e["oran"]) for h, e in r.items()), " ".join("%.3f" % g for g in c.gecmis), time.time() - t0), flush=True)
        print("    iç yüz ort %%: önce %.3f sonra %.3f | %s" % (np.mean([e["ic"] for e in c.ilk.values()]), np.mean([e["ic"] for e in r.values()]),
              " ".join("%s=%.2f>%.2f" % (h, c.ilk[h]["ic"], e["ic"]) for h, e in r.items() if max(e["ic"], c.ilk[h]["ic"]) > 0.3)), flush=True)
        np.savez_compressed(os.path.join(ck, ad + ".npz"), J=c.J, W=c.W.astype(np.float32), V=c.V, atik=c.atik, al=c.al[A.g], degis=np.abs(c.Y - A.Y0).sum(1)[A.g] > 0.01)
        json.dump(r, open(os.path.join(ck, ad + ".json"), "w"))
