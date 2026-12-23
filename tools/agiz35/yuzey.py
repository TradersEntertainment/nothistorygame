"""G35 ağız yaması, yüz ağı işleri: eski yüzün ağız çevresini düzgün bir eğri boyunca keser (yalnız DİZİN değişir; eski
köşeler bit bit aynı kalır, kesim köşeleri sona eklenir), kesim halkasını sıralar ve ağız bölgesinin düzgün taban
yüzeyini (dudaksız, bıyıksız 'maske') kurar.
Model uzayı: x ön, y yukarı, z yan (sağ +). Yerel: s = z − z0, t = y − y0."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
from ortak import yukle, doku, kaynat, KOK, KADRO  # noqa: E402,F401


def deri_ucgen(m):
    """G31–G33c'nin eklediği ağız içi üçgenleri (perde, rulo, diş, dil, kapak) dışındaki üçgenler: maske"""
    ex = m["g31b"]
    at = np.zeros(len(m["I"]), bool)
    for k in ("perde_tri", "dis_tri", "kapak_tri", "rulo_tri", "dil_tri"):
        if k in ex:
            at[ex[k][0]:ex[k][1]] = True
    return ~at


def yaricap(phi, kontrol):
    """Kesim eğrisi: açı (derece; 0 sağ köşe, 90 burun, 180 sol, 270 çene) → yarıçap; Catmull-Rom benzeri (periyodik
    kübik) ara değer"""
    from scipy.interpolate import CubicSpline
    k = sorted((float(a), float(r)) for a, r in kontrol)
    a = np.array([x[0] for x in k] + [k[0][0] + 360.0])
    r = np.array([x[1] for x in k] + [k[0][1]])
    cs = CubicSpline(a, r, bc_type="periodic")
    ph = np.degrees(phi) % 360.0
    ph = np.where(ph < a[0], ph + 360.0, ph)
    return cs(ph)


class Kesim:
    """F < 0 içeride. F = ρ / R(φ) − 1; burun ucu gibi öndeki parçalar 'burun' sınırıyla dışarıda."""

    def __init__(self, ay):
        self.ay = ay
        self.z0, self.y0 = ay["z0"], ay["y0"]
        self.kontrol = ay["kesim"]
        self.burun = ay.get("burun")

    def __call__(self, P):
        s = P[..., 2] - self.z0
        t = P[..., 1] - self.y0
        ph = np.arctan2(t, s)
        F = np.hypot(s, t) / yaricap(ph, self.kontrol) - 1.0
        if self.burun:
            bx, by, bg = self.burun       # x > bx ve t > by: burun
            G = np.minimum((P[..., 0] - bx) / bg, (t - by) / bg)
            F = np.maximum(F, G)
        F = np.maximum(F, (self.ay.get("x_arka", 0.03) - P[..., 0]) / 0.01)     # başın arka yüzü dışarıda
        return F


def kes(m, ay):
    """Döndürür: dict(I_dis: yeni dizin (eski köşeler + yeni köşeler), yeni: [(a, b, u)] kesim köşeleri (a + u(b−a)),
    ic: çıkarılan eski üçgenlerin maskesi, halka: kesim köşelerinin sıralı dizini (yeni köşe indeksi, konumla kaynatılmış))"""
    P, I = m["P"], m["I"]
    deri = deri_ucgen(m)
    kay = kaynat(P, 1e-6)
    F = Kesim(ay)(P)
    # kaynaşık köşelerde aynı F (konum aynı olduğundan zaten aynı)
    # ağız ortasından başlayarak F<0'a değen üçgenler arasında yayıl (arka/iç yüzler, dişler dışarıda kalsın)
    neg = F < 0
    dok = neg[I].any(1) & deri
    # komşuluk (kaynaşık köşe üzerinden, köşesi içeride olanlar)
    from collections import defaultdict
    k2t = defaultdict(list)
    for t in np.nonzero(dok)[0]:
        for v in I[t]:
            if neg[v]:
                k2t[kay[v]].append(t)
    c = np.array([ay["x_on"], ay["y0"], ay["z0"]])
    icv = np.nonzero(neg)[0]
    icv = icv[np.isin(icv, np.unique(I[deri]))]
    bas = icv[np.argmin(np.linalg.norm(P[icv] - c, axis=1))]
    gez, yig = set(), [kay[bas]]
    gt = set()
    while yig:
        k = yig.pop()
        if k in gez:
            continue
        gez.add(k)
        for t in k2t[k]:
            if t in gt:
                continue
            gt.add(t)
            for v in I[t]:
                if neg[v] and kay[v] not in gez:
                    yig.append(kay[v])
    sec = np.zeros(len(I), bool)
    sec[list(gt)] = True
    # eski ağız içi üçgenleri tamamen atılır
    yeni, yidx = [], {}
    nP = len(P)
    I_dis = [tuple(t) for t in I[(~sec) & deri]]
    kenar = []       # kesim parçaları (yeni köşe, yeni köşe)

    def kes_kose(a, b):
        # a dışarıda, b içeride (F işareti); kök kenar boyunca ikiye bölmeyle
        key = (a, b)
        if key in yidx:
            return yidx[key]
        lo, hi = 0.0, 1.0
        f = Kesim(ay)
        for _ in range(40):
            mi = 0.5 * (lo + hi)
            if f(P[a] + mi * (P[b] - P[a])) > 0:
                lo = mi
            else:
                hi = mi
        u = min(max(0.5 * (lo + hi), 0.02), 0.98)
        yeni.append((a, b, u))
        yidx[key] = nP + len(yeni) - 1
        return yidx[key]

    for t in sorted(gt):
        v = [int(x) for x in I[t]]
        ng = [bool(neg[x]) for x in v]
        n = sum(ng)
        if n == 3:
            continue
        if n == 1:
            k = ng.index(True)
            a, b, c_ = v[k], v[(k + 1) % 3], v[(k + 2) % 3]     # a içeride
            ab, ac = kes_kose(b, a), kes_kose(c_, a)
            I_dis += [(ab, b, c_), (ab, c_, ac)]
            kenar.append((ac, ab))
        else:
            k = ng.index(False)
            a, b, c_ = v[k], v[(k + 1) % 3], v[(k + 2) % 3]     # a dışarıda
            ab, ac = kes_kose(a, b), kes_kose(a, c_)
            I_dis += [(a, ab, ac)]
            kenar.append((ab, ac))
    I_dis = np.array(I_dis, np.int64)
    I_dis, kenar = adacik_at(P, I_dis, yeni, kenar, ay)
    return dict(I_dis=I_dis, yeni=yeni, sec=sec, kenar=kenar)


def adacik_at(P, I_dis, yeni, kenar, ay):
    """Eski modelin ağzının içinde, yüze bağlı olmayan gizli parçalar (Fatih: 4 adacık) yeni ağzın içinden görünür: atılır.
    Ölçüt: bağlı parçanın bütün köşeleri kesim eğrisinin içinde (en çok %30 taşar) ve yüz yüzeyinin > 4 mm arkasında."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    PY = np.concatenate([P, np.array([P[a] * (1 - u) + P[b] * u for a, b, u in yeni])]) if yeni else P
    q = kaynat(PY, 1e-6)
    e = q[I_dis]
    G = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 2]])), shape=(len(PY),) * 2)
    et = connected_components(G, False)[1]
    F = Kesim(ay)(PY)
    at = np.zeros(len(I_dis), bool)
    lab = et[e[:, 0]]
    for c in np.unique(lab):
        t = lab == c
        v = np.unique(I_dis[t])
        if len(v) < 400 and F[v].max() < 0.30 and PY[v, 0].max() < ay["x_on"] - 0.004:
            at |= t
    ko = np.unique(et[q[np.unique(I_dis[at])]]) if at.any() else np.array([], int)
    kenar = [k for k in kenar if et[q[k[0]]] not in ko]
    return I_dis[~at], kenar


def kose_uret(m, yeni):
    """Kesim köşelerinin nitelikleri (doğrusal ara değer; ağırlık en büyük 4)"""
    a = np.array([y[0] for y in yeni]); b = np.array([y[1] for y in yeni]); u = np.array([y[2] for y in yeni])[:, None]
    P = m["P"][a] * (1 - u) + m["P"][b] * u
    N = m["N"][a] * (1 - u) + m["N"][b] * u
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    UV = m["UV"][a] * (1 - u) + m["UV"][b] * u
    C = m["C"][a] * (1 - u) + m["C"][b] * u
    AG = []
    for x, y, w in zip(a, b, u[:, 0]):
        d = {}
        for q, p in ((x, 1 - w), (y, w)):
            for jj, ww in zip(m["J"][q], m["W"][q]):
                if ww > 0:
                    d[int(jj)] = d.get(int(jj), 0.0) + ww * p
        AG.append(d)
    return P, N, UV, C, AG


def dizi_agirlik(AG):
    J = np.zeros((len(AG), 4), np.int64); W = np.zeros((len(AG), 4))
    for i, d in enumerate(AG):
        sr = sorted(d.items(), key=lambda x: -x[1])[:4]
        tw = sum(x for _, x in sr)
        for k, (jj, ww) in enumerate(sr):
            J[i, k] = jj; W[i, k] = ww / tw
    return J, W


def halka(P2, kenar):
    """Kesim parçalarını konumla kaynatıp tek kapalı halkaya dizer → sıralı köşe dizini (açıya göre artan)"""
    from collections import defaultdict
    q = np.round(P2 / 2e-7).astype(np.int64)
    ilk = {}
    es = []
    for i, x in enumerate(map(tuple, q)):
        es.append(ilk.setdefault(x, i))
    kom = defaultdict(set)
    for a, b in kenar:
        a, b = es[a], es[b]
        if a != b:
            kom[a].add(b); kom[b].add(a)
    kot = [k for k, v in kom.items() if len(v) != 2]
    gez, loops = set(), []
    for k in kom:
        if k in gez or len(kom[k]) != 2:
            continue
        l, c, o = [], k, None
        while c is not None and c not in gez:
            gez.add(c); l.append(c)
            nx = [x for x in kom[c] if x != o and x not in gez]
            o = c
            c = nx[0] if nx else None
        loops.append(l)
    loops.sort(key=len, reverse=True)
    return loops, kot


class Yuzey:
    """Önden (x yönünde) ışın: (s, t) → en öndeki vuruş (x, üçgen, bary). Blender BVH ile."""

    def __init__(self, m, ucgen, ay):
        import bpy  # noqa: F401  (mathutils'ten önce)
        from mathutils.bvhtree import BVHTree
        self.m = m
        self.I = ucgen
        self.z0, self.y0 = ay["z0"], ay["y0"]
        self.bv = BVHTree.FromPolygons([tuple(p) for p in m["P"]], [tuple(int(v) for v in t) for t in ucgen])

    def x(self, s, t, ust=1.0):
        from mathutils import Vector
        s = np.atleast_1d(s); t = np.atleast_1d(t)
        X = np.full(len(s), np.nan); T = np.full(len(s), -1); B = np.zeros((len(s), 3))
        for i, (a, b) in enumerate(zip(s, t)):
            r = self.bv.ray_cast(Vector((ust, b + self.y0, a + self.z0)), Vector((-1, 0, 0)))
            if r[0] is not None:
                X[i] = r[0][0]; T[i] = r[2]
                p = np.array(r[0]); a_, b_, c_ = self.m["P"][self.I[r[2]]]
                v0, v1, v2 = b_ - a_, c_ - a_, p - a_
                d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1
                den = d00 * d11 - d01 * d01 + 1e-20
                v = (d11 * d20 - d01 * d21) / den; w = (d00 * d21 - d01 * d20) / den
                B[i] = (1 - v - w, v, w)
        return X, T, B


class Taban:
    """Dudaksız düzgün taban yüzeyi x = B(s, t): kesim halkası + halka dışındaki yakın köşeler + ayardaki ek noktalardan
    ince levha (thin plate) ara değeri."""

    def __init__(self, noktalar, yumusat=0.0):
        from scipy.interpolate import RBFInterpolator
        q = np.asarray(noktalar)
        _, ix = np.unique(np.round(q[:, :2] / 3e-4), axis=0, return_index=True)
        q = q[ix]
        self.olc = 0.02
        self.f = RBFInterpolator(q[:, :2] / self.olc, q[:, 2], kernel="thin_plate_spline", smoothing=yumusat, degree=1)

    def __call__(self, s, t):
        s = np.asarray(s, float); t = np.asarray(t, float)
        sh = np.broadcast(s, t).shape
        q = np.stack([np.broadcast_to(s, sh).ravel(), np.broadcast_to(t, sh).ravel()], 1)
        return self.f(q / self.olc).reshape(sh)
