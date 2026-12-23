# sade.py — yere serilen lekelerin (temas gölgesi, is, toz) ağını sadeleştirir. Köşe üretilmez, taşınmaz; ağın kendi kıyısı ve parça araları korunur.
# İlk sürüm köşeleri baştan üçgenliyordu (Delaunay): parçalar arasındaki boşluğu dolduruyor, ince çatlağı kıymığa çeviriyordu (edb034ad ve be8cce53
# teslimlerinde örtme %15–220 bozuldu). Şimdi her sonuç örtme ızgarasında denetlenir; %2,5'ten çok bozulan parça daha ince toleransa, o da olmazsa ilk hâline döner.
import heapq
import numpy as np


def azalt(P, A, D, tol=.0012, w=.026):
    """P5'in arac/azalt.py'sinden: (x, y, z, w·saydamlık) uzayında karesel hata (Garland–Heckbert), yarım kenar çökertme; köşe yalnız komşu
    köşeye taşınır, ağın kıyısı korunur, üstten görünüşte üçgen ters dönmez. P (n,3), A (n,) 0–1, D (m,3) → D (aynı köşe numaraları).
    tol: metre; 0,0012 ≈ 1,2 mm kot ya da 0,046 saydamlık"""
    n = len(P); V = np.c_[P, A*w]; D = np.asarray(D); a, b, c = V[D[:, 0]], V[D[:, 1]], V[D[:, 2]]; e1 = b-a; l1 = np.linalg.norm(e1, axis=1); ok = l1 > 1e-9; D, a, b, c, e1, l1 = D[ok], a[ok], b[ok], c[ok], e1[ok], l1[ok]; e1 = e1/l1[:, None]; f = c-a; e2 = f-(f*e1).sum(1)[:, None]*e1; l2 = np.linalg.norm(e2, axis=1); ok = l2 > 1e-9; D, a, e1, e2 = D[ok], a[ok], e1[ok], e2[ok]/l2[ok][:, None]
    M = np.eye(4)[None]-e1[:, :, None]*e1[:, None]-e2[:, :, None]*e2[:, None]; bb = (a*e1).sum(1)[:, None]*e1+(a*e2).sum(1)[:, None]*e2-a; cc = (a*a).sum(1)-(a*e1).sum(1)**2-(a*e2).sum(1)**2
    QM, Qb, Qc = np.zeros((n, 4, 4)), np.zeros((n, 4)), np.zeros(n)
    for k in range(3): np.add.at(QM, D[:, k], M); np.add.at(Qb, D[:, k], bb); np.add.at(Qc, D[:, k], cc)
    E = np.sort(np.concatenate([D[:, [0, 1]], D[:, [1, 2]], D[:, [2, 0]]]), 1); U, say = np.unique(E, axis=0, return_counts=True)
    for i, j in U[say == 1]:                                                     # kıyı kenarı: dışa dik düzlem (saydamlığı sıfır olan kıyı yarı ağırlıkta)
        t = V[j]-V[i]; t[3] = 0; l = np.linalg.norm(t)
        if l < 1e-9: continue
        t /= l; nn = np.array([t[2], 0, -t[0], 0]); k_ = np.linalg.norm(nn)
        if k_ < 1e-6: continue
        nn /= k_; h = nn@V[i]; g = .12 if max(A[i], A[j]) < .05 else 1.
        for q in (i, j): QM[q] += g*np.outer(nn, nn); Qb[q] -= g*h*nn; Qc[q] += g*h*h
    T = [list(map(int, t)) for t in D]; yas = [True]*len(T); kom = [set() for _ in range(n)]
    for k, t in enumerate(T):
        for q in t: kom[q].add(k)
    X, Z = P[:, 0].tolist(), P[:, 2].tolist(); alan = lambda t: (X[t[1]]-X[t[0]])*(Z[t[2]]-Z[t[0]])-(X[t[2]]-X[t[0]])*(Z[t[1]]-Z[t[0]]); isr = [alan(t) for t in T]; surum = [0]*n; canli = [True]*n
    def hata(i, j): v = V[j]; M_ = QM[i]+QM[j]; b_ = Qb[i]+Qb[j]; return max(float(v@M_@v+2*b_@v+Qc[i]+Qc[j]), 0.)
    H = [];
    for i, j in U.tolist(): H.append((hata(i, j), i, j, 0, 0)); H.append((hata(j, i), j, i, 0, 0))
    heapq.heapify(H); esik = tol*tol
    while H:
        h, i, j, si, sj = heapq.heappop(H)
        if h > esik: break
        if not canli[i] or not canli[j] or surum[i] != si or surum[j] != sj: continue
        ortak = [k for k in kom[i] if j in T[k]]
        if not ortak or len(ortak) > 2: continue
        ki = {q for k in kom[i] for q in T[k]}-{i}; kj = {q for k in kom[j] for q in T[k]}-{j}
        if len((ki & kj)-{i, j}) != len(ortak): continue                         # tek katlı kalsın
        iyi = True
        for k in kom[i]:
            if j in T[k]: continue
            t = [j if q == i else q for q in T[k]]; s = alan(t)
            if s*isr[k] <= 0 or abs(s) < 2e-7: iyi = False; break
            L = max((X[t[a_]]-X[t[a_-1]])**2+(Z[t[a_]]-Z[t[a_-1]])**2 for a_ in range(3))
            if abs(s) < .035*L and abs(s) < abs(isr[k]): iyi = False; break       # iğne üçgen yok
        if not iyi: continue
        for k in ortak: yas[k] = False; [kom[q].discard(k) for q in T[k]]
        for k in list(kom[i]): T[k] = [j if q == i else q for q in T[k]]; isr[k] = alan(T[k]); kom[j].add(k)
        kom[i] = set(); canli[i] = False; QM[j] += QM[i]; Qb[j] += Qb[i]; Qc[j] += Qc[i]; surum[j] += 1
        for q in {q for k in kom[j] for q in T[k]}-{j}: heapq.heappush(H, (hata(q, j), q, j, surum[q], surum[j])); heapq.heappush(H, (hata(j, q), j, q, surum[j], surum[q]))
    return np.array([t for t, y in zip(T, yas) if y], dtype=np.int64).reshape(-1, 3)      # grup bütünüyle çökebilir: tür sabit


def sade(a, TOL=(.0100, .0070, .0050, .0032, .0024, .0018), en_cok=.045, egik=False):
    """a: .i3d sözlüğü → sadeleşmiş sözlük: örtmesi en_cok'tan az bozulan en kaba tolerans. Yatay olmayan (kumaş tozu, duvar dili) ağ olduğu gibi döner; egik: eğimli yığın"""
    if len(a["I"]) < 24 or not egik and np.percentile(a["N"][:, 1], 2) < .97:
        return a
    P, C = a["P"].astype(float), a["C"]
    # aynı yerdeki eş köşeler kaynar (katman, palet, renk ve saydamlık aynıysa)
    A = np.c_[np.round(P, 5), np.round(a["O"]), C]
    _, ilk, no = np.unique(A, axis=0, return_index=True, return_inverse=True)
    D = ilk[no.ravel()[a["I"]]]
    D = D[(D[:, 0] != D[:, 1]) & (D[:, 1] != D[:, 2]) & (D[:, 2] != D[:, 0])]
    grup = np.unique(np.c_[np.round(a["O"]).astype(np.int64), C[:, :3].astype(np.int64)], axis=0, return_inverse=True)[1].ravel()
    for tol in TOL:
        I = np.concatenate([azalt(P, C[:, 3] / 255., D[grup[D[:, 0]] == g], tol) for g in np.unique(grup[D[:, 0]])])
        if not len(I):
            continue
        u, i = np.unique(I, return_inverse=True)
        b = {**{k: (v[u] if isinstance(v, np.ndarray) and k != "I" else v) for k, v in a.items()}, "I": i.reshape(-1, 3).astype(a["I"].dtype)}
        if len(b["I"]) < len(a["I"]) and bozulma(a, b) <= en_cok:
            return b
    return a


def ortme(a, kutu, e=.006):
    """Lekenin örtmesi (0–255) e m'lik ızgarada; üst üste binen üçgenlerde en büyüğü"""
    x0, z0, x1, z1 = kutu; W, H = int((x1 - x0) / e) + 2, int((z1 - z0) / e) + 2; R = np.zeros((H, W), np.float32)
    T = a["P"][a["I"]][:, :, [0, 2]].astype(float); T = (T - [x0, z0]) / e; A = a["C"][:, 3][a["I"]].astype(float)
    for t, al in zip(T, A):
        u0, v0 = np.floor(t.min(0)).astype(int); u1, v1 = np.ceil(t.max(0)).astype(int); d = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
        if abs(d) < 1e-9: continue
        U, V = np.meshgrid(np.arange(u0, u1 + 1), np.arange(v0, v1 + 1)); b = ((U - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (V - t[0, 1])) / d; c = ((t[1, 0] - t[0, 0]) * (V - t[0, 1]) - (U - t[0, 0]) * (t[1, 1] - t[0, 1])) / d
        k = (b >= -1e-6) & (c >= -1e-6) & (b + c <= 1 + 1e-6)
        if k.any():
            f = (al[0] + b * (al[1] - al[0]) + c * (al[2] - al[0]))[k]; q = (V[k], U[k]); R[q] = np.maximum(R[q], f)
    return R


def bozulma(a, b):
    """İki ağın örtme farkının toplamı / ilk ağın örtme toplamı"""
    P = a["P"]; k = (P[:, 0].min(), P[:, 2].min(), P[:, 0].max(), P[:, 2].max()); x, y = ortme(a, k), ortme(b, k)
    return float(np.abs(x - y).sum() / max(x.sum(), 1))


# küçük parça seyreltme: ad başı → (bu boydan küçük parçalar (m), atılan pay). Çakılın yarısı 1 cm'den küçük ve tanesi 10 üçgen; 2 m'den uzakta tek piksel
SEYREK = {"yol_cakil31": (.023, .80), "yol_derz31": (.036, .70), "esya_cakil": (.020, .60), "esya_ot_": (9., .42), "esya_komur": (.035, .60), "yol_kul31": (.012, .80), "yol_is31": (.014, .80), "esya_tozu_komur": (.030, .50), "yol_catlak31": (.045, .45)}


def seyrelt(a, ad):
    k = next((v for q, v in SEYREK.items() if ad.startswith(q)), None)
    if k is None:
        return a
    from ev_ince import bag, parca
    P = a["P"].astype(float); c = parca(a, bag(a["P"])); n = c.max() + 1; en = np.full((n, 3), 9e9); ek = -en
    np.minimum.at(en, c, P); np.maximum.at(ek, c, P); M = (en + ek) / 2
    r = np.modf(np.abs(np.sin(M[:, 0] * 127.1 + M[:, 1] * 74.7 + M[:, 2] * 311.7) * 43758.5453))[0]
    at = ((ek - en).max(1) < k[0]) & (r < k[1]); I = a["I"][~at[c[a["I"][:, 0]]]]; u, i = np.unique(I, return_inverse=True)
    return {**{q: (v[u] if isinstance(v, np.ndarray) and q != "I" else v) for q, v in a.items()}, "I": i.reshape(-1, 3).astype(a["I"].dtype)}
