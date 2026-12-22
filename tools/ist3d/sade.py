# sade.py — yere serilen lekelerin (temas gölgesi, is, toz) ağını sadeleştirir. Leke bir yükseklik alanıdır (normali yukarı, UV'si düzlem):
# köşeler açgözlü eklenir, bırakılan HER eski köşede yükseklik ve örtme hatası eşiğin altına inince durulur. Yeni köşe üretilmez, taşınmaz.
#   ust: leke zeminin en çok bu kadar üstünden geçebilir (derzin üstünden atlar) · alt: altına en çok bu kadar girebilir · ort: örtme farkı (0–255)
import numpy as np
from scipy.spatial import Delaunay, cKDTree


def _ic(P, I, q, e=.012):
    """q noktaları eski ağın üstünde mi (1,2 cm'lik ızgarada): eski üçgenler örneklenir, yakın örnek varsa içeridedir"""
    T = P[I][:, :, [0, 2]]
    N = np.maximum(1, np.ceil(np.linalg.norm(T - np.roll(T, 1, 1), axis=2).max(1) / e)).astype(int)
    O = []
    for n in np.unique(N):
        u, v = np.meshgrid(np.arange(n + 1), np.arange(n + 1)); k = u + v <= n; w = np.stack([u[k], v[k], n - u[k] - v[k]], 1) / n
        O.append(np.einsum("kj,tjd->tkd", w, T[N == n]).reshape(-1, 2))
    return cKDTree(np.concatenate(O)).query(q, distance_upper_bound=e * 1.2)[0] < 1e9


def sade(a, ust=.012, alt=.0008, ort=9., tur=60, egik=False):
    if len(a["I"]) < 24 or not egik and np.percentile(a["N"][:, 1], 2) < .97:
        return a
    P, C, CO, UV = a["P"].astype(float), a["C"], a["O"], a["UV"].astype(float)
    grup = np.unique(np.c_[np.round(CO).astype(np.int64), C[:, :3].astype(np.int64)], axis=0, return_inverse=True)[1].ravel()
    sec, ucgen = [], []
    for g in np.unique(grup):
        V = np.nonzero(grup == g)[0]; I = a["I"][grup[a["I"][:, 0]] == g]
        # aynı (x, z)'de birden çok köşe: en üstteki kalır
        s = V[np.lexsort((-P[V, 1], np.round(P[V, 2], 4), np.round(P[V, 0], 4)))]; x = np.round(P[s][:, [0, 2]], 4)
        s = s[np.r_[True, (np.diff(x, axis=0) != 0).any(1)]]; x = P[s][:, [0, 2]]; m = x.mean(0); X = x - m
        h, o = P[s, 1], C[s, 3].astype(float)
        if len(s) < 8:
            sec.append(V); ucgen.append(I); continue
        G = np.c_[X, np.ones(len(X))]
        if np.abs(UV[s] - G @ np.linalg.lstsq(G, UV[s], rcond=None)[0]).max() > .01:            # UV düzlem değil: bu lekeye dokunma
            sec.append(V); ucgen.append(I); continue
        # başlangıç: kabuk + 40 cm'lik ızgaraya en yakın köşeler
        kab = np.unique(Delaunay(X).convex_hull); u, v = np.meshgrid(np.arange(X[:, 0].min(), X[:, 0].max() + .4, .4), np.arange(X[:, 1].min(), X[:, 1].max() + .4, .4))
        K = np.unique(np.r_[kab, cKDTree(X).query(np.c_[u.ravel(), v.ravel()])[1]])
        for _ in range(tur):
            D = Delaunay(X[K]); t = D.find_simplex(X, tol=1e-9); ok = t >= 0; B = D.transform[np.maximum(t, 0)]
            w = np.einsum("nij,nj->ni", B[:, :2], X - B[:, 2]); w = np.c_[w, 1 - w.sum(1)]; k = K[D.simplices[np.maximum(t, 0)]]
            dh, do = (w * h[k]).sum(1) - h, (w * o[k]).sum(1) - o
            gor = np.maximum(o, (w * o[k]).sum(1)) > 3                                          # görünmeyen kenarda yükseklik önemsiz
            e = np.maximum(np.where(dh > 0, dh / ust, -dh / alt) * gor, np.abs(do) / ort) * ok; e[K] = 0
            if e.max() <= 1: break
            f = np.lexsort((-e, t)); f = f[np.r_[True, np.diff(t[f]) != 0]]; K = np.r_[K, f[e[f] > 1]]   # üçgen başına en kötü köşe
        T = D.simplices; Q = X[K]; c = Q[T].mean(1); r = np.max([o[K][T[:, i]] for i in range(3)], 0) > 1                     # tümü saydam üçgen çizilmez
        r &= _ic(P, I, c + m); T = K[T[r]]
        n = np.cross(P[s][T[:, 2]] - P[s][T[:, 0]], P[s][T[:, 1]] - P[s][T[:, 0]])[:, 1]; ters = (n > 0) != (np.median(np.cross(P[I[:, 2]] - P[I[:, 0]], P[I[:, 1]] - P[I[:, 0]])[:, 1]) > 0); T[ters] = T[ters][:, ::-1]
        sec.append(s); ucgen.append(s[T])
    I = np.concatenate(ucgen); u, i = np.unique(I, return_inverse=True)
    return {**{k: (v[u] if isinstance(v, np.ndarray) and k != "I" else v) for k, v in a.items()}, "I": i.reshape(-1, 3).astype(a["I"].dtype)}
