# derz.py — taşla harcın kesişme çizgisi ve ters bakan köşe normali (P6; ara 12 kör turu: "taşın kenarı yırtık", kapı ağzında "yıldız biçimli leke").
#  kes : yontulmuş yüzün kıyısı harç yüzeyiyle birkaç milimetre içinde aynı düzleme düşünce sıyırma açısında ince dil dil yırtık çiziliyordu. Harcın 12 mm arkası ile 4 mm önü
#        arasında kalan taş köşesi kıyıdaysa 12 mm geriye oturur (kıyı harca dik girer, kesişme tek çizgi olur), yüzün içindeyse 6 mm öne alınır. Önde duran yüze dokunulmaz.
#  yon : köşe normali kendi üçgenlerinin baktığı yönün tersindeyse (dökük göbeğindeki yelpaze) üçgenlerin ortalamasına döner; yoksa orada kara yıldız okunuyor.
import numpy as np
from ev_ince import bag

TAS = (0, 1, 2, 3)


def kes(a, ad="", alt=-.012, ust=.004, dip=-.012, on=.006):
    from scipy.spatial import cKDTree
    P = a["P"].astype(float); I = np.asarray(a["I"]).reshape(-1, 3); k = a["O"].astype(int) & 31; N = a["N"].astype(float)
    ti = np.where(np.isin(k, TAS))[0]; H = I[(k[I] == 7).all(1)]
    if not len(ti) or not len(H):
        return a
    ag = cKDTree(P[ti]); d_ = np.full(len(P), np.nan); n_ = np.zeros((len(P), 3))
    for t in H:
        A = P[t]; e1, e2 = A[1] - A[0], A[2] - A[0]; n = np.cross(e1, e2); al = np.linalg.norm(n)
        if al < 1e-7:
            continue
        n /= al; n = n if n @ N[t].sum(0) > 0 else -n; m = A.mean(0)
        j = np.array(ag.query_ball_point(m, np.linalg.norm(A - m, axis=1).max() + .02), int)
        if not len(j):
            continue
        j = ti[j]; r = P[j] - A[0]; d = r @ n; j, r, d = (q[(d > alt) & (d < ust)] for q in (j, r, d))
        if not len(j):
            continue
        a11, a12, a22 = e1 @ e1, e1 @ e2, e2 @ e2; b1, b2 = r @ e1, r @ e2; dt = a11 * a22 - a12 * a12; b, c = (a22 * b1 - a12 * b2) / dt, (a11 * b2 - a12 * b1) / dt
        o = (b > -.01) & (c > -.01) & (b + c < 1.01) & (N[j] @ n > -.2) & np.isnan(d_[j]); d_[j[o]] = d[o]; n_[j[o]] = n
    if np.isnan(d_).all():
        return a
    w = bag(a["P"]); nw = w.max() + 1; m = np.isin(k, TAS); v = m & ~np.isnan(d_); dw = np.full(nw, np.nan); dw[w[v]] = d_[v]; nx = np.zeros((nw, 3)); nx[w[v]] = n_[v]; pw = np.zeros((nw, 3)); pw[w] = P
    T = w[I[m[I].all(1)]]; E = np.unique(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]], T[:, [1, 0]], T[:, [2, 1]], T[:, [0, 2]]]), axis=0); E = E[~np.isnan(dw[E[:, 0]])]
    ko = dw[E[:, 0]] + ((pw[E[:, 1]] - pw[E[:, 0]]) * nx[E[:, 0]]).sum(1); en = np.full(nw, 9.); np.minimum.at(en, E[:, 0], ko)
    K = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), axis=1); K, say = np.unique(K, axis=0, return_counts=True); acik = np.zeros(nw, bool); acik[K[say == 1].ravel()] = True      # taşın arkası açık: ağın bittiği halka
    dis = acik | (en < -.016)                                                                  # açık halka ya da yan yüzü geriye inen köşe: taşın dış kıyısı. Öbürü yüzün içindeki dökük: harcın önüne alınır, yoksa taştan ada kalıyordu
    b = ~np.isnan(dw); git = np.where(dis, np.minimum(dw, dip), np.maximum(dw, on)) - dw; ek = np.zeros((nw, 3)); ek[b] = nx[b] * git[b, None]
    Py = P.copy(); Py[m] += ek[w[m]]
    print("  derz %s: %d kıyı köşesi harcın arkasına oturdu, %d iç köşe önüne alındı" % (ad, (b & dis).sum(), (b & ~dis).sum()))
    return {**a, "P": Py.astype(a["P"].dtype)}


def yon(a, ad=""):
    P = a["P"].astype(float); I = np.asarray(a["I"]).reshape(-1, 3); N = a["N"].astype(float); k = a["O"].astype(int) & 31
    f = -np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); T = np.zeros_like(N)                # ön yüz: saat yönü
    for i in range(3):
        np.add.at(T, I[:, i], f)
    L = np.linalg.norm(T, axis=1); T /= np.maximum(L[:, None], 1e-12); m = np.isin(k, (0, 1, 2, 3, 4, 5, 6, 8, 9)) & (L > 1e-8) & ((T * N).sum(1) < -.15)
    if not m.any():
        return a
    N[m] = T[m]; print("  yön %s: %d köşenin normali döndü" % (ad, m.sum()))
    return {**a, "N": N.astype(a["N"].dtype)}
