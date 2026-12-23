# golge_kapat.py — gölge ağının sızıntısı (P6; ara 11: "taşın üstünden geçen parlak dikey şerit", kaynağı görünmeyen ışık çizgileri).
# Motor gölge haritasına yalnız güneşe önü dönük yüzü çizer. Duvarın dış levhasında kıl payı aralık, iç levhanın sırtı güneşe dönükse ışık ikisinden birden geçer; süzgeç o çizgiyi 10 cm'ye yayar.
# Üç saatin güneş yönünden 6 mm'lik bakış çizilir (çizici kenarı bir piksel şişirir: 1,5 cm'de 2 cm'lik yarık kapalı görünüyordu): (1) yalnız sırtı dönük yüzle kapanan yerin üçgeni ters yüzüyle bir daha eklenir, (2) 6 cm'den dar aralığa levhanın düzleminde yama konur.
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd


def _yon(x, y):
    x, y = np.radians([x, y]); return np.array([np.cos(x) * np.sin(y), -np.sin(x), np.cos(x) * np.cos(y)])                # ışığın geldiği yön (Godot: −Z ileri, YXZ)


def _bak(T, n, f, sec, u, v, D, lo, W, h):
    """en öndeki (güneşe en yakın) üçgenin numarası (−1 boş) ve güneş yönündeki kotu"""
    im = Image.new("I", tuple(W), 0); d = ImageDraw.Draw(im); A = np.stack([T @ u, T @ v], -1); de = (T @ D).max(1); J = np.where(sec)[0]
    for i in J[de[J].argsort()]:
        d.polygon([tuple(p) for p in (A[i] - lo) / h], fill=int(i) + 1)
    m = np.array(im) - 1; z = np.full(m.shape, -99., np.float32); yy, xx = np.where(m >= 0); t = m[yy, xx]
    O = (lo[0] + (xx + .5) * h)[:, None] * u + (lo[1] + (yy + .5) * h)[:, None] * v; q = ((T[t, 0] - O) * n[t]).sum(1) / f[t]
    z[yy, xx] = np.clip(q, (T @ D).min(1)[t], de[t]); return m, z


def _vuran(X, A, Z, b=.4):
    """X (n, 2) noktalarını güneş yönünden örten üçgenler → (nokta no, kot) çiftleri; A (m, 3, 2) izdüşüm, Z (m, 3) kot. b: arama gözünün eni"""
    lo, hi = A.min(1), A.max(1); goz = {}; N_, Z_ = [], []
    for i, (p, q) in enumerate(zip(np.floor(lo / b).astype(int), np.floor(hi / b).astype(int))):
        for gx in range(p[0], q[0] + 1):
            for gy in range(p[1], q[1] + 1):
                goz.setdefault((gx, gy), []).append(i)
    G = np.floor(X / b).astype(int); u_, t_ = np.unique(G, axis=0, return_inverse=True); sira = np.argsort(t_.ravel(), kind="stable"); sinir = np.searchsorted(t_.ravel()[sira], np.arange(len(u_) + 1))
    for j, g in enumerate(u_):
        L = goz.get(tuple(g)); k = sira[sinir[j]:sinir[j + 1]]
        if L is None:
            continue
        p = X[k][:, None]; a, c, e = A[L, 0], A[L, 1], A[L, 2]; d = (c[:, 0] - a[:, 0]) * (e[:, 1] - a[:, 1]) - (e[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]); d = np.where(abs(d) < 1e-12, 1e-12, d)
        w1 = ((p[..., 0] - a[:, 0]) * (e[:, 1] - a[:, 1]) - (e[:, 0] - a[:, 0]) * (p[..., 1] - a[:, 1])) / d; w2 = ((c[:, 0] - a[:, 0]) * (p[..., 1] - a[:, 1]) - (p[..., 0] - a[:, 0]) * (c[:, 1] - a[:, 1])) / d
        q, t = np.where((w1 >= -1e-5) & (w2 >= -1e-5) & (w1 + w2 <= 1.00001)); z = Z[L]; N_.append(k[q]); Z_.append(z[t, 0] + w1[q, t] * (z[t, 1] - z[t, 0]) + w2[q, t] * (z[t, 2] - z[t, 0]))
    return (np.concatenate(N_), np.concatenate(Z_)) if N_ else (np.zeros(0, int), np.zeros(0))


def _serit(T, D, u, v, yari, EN=(.004, .008, .014, .022, .032, .045)):
    """kıl payı yarık (3,5 mm'lik aralık süzgeçte 3 cm'lik ışık şeridi oluyordu; tarama 6 mm'den ince yarığı görmez): öne bakan yüzün açık kenarının 1,5 mm dışı boş, 4,5 cm içinde yine
    aynı kotta yüz varsa kenara, güneşe dik bir şerit eklenir (yari: yarığın önce bir yanı, kapanmayan kalırsa öbür yanı). Dolu gövdenin dış hattında (öte yanı boş) eklenmez."""
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); T = T[(n @ D) < -1e-7]; A = np.stack([T @ u, T @ v], -1); Z = T @ D
    w = np.unique(np.round(T.reshape(-1, 3) / 5e-4).astype(int), axis=0, return_inverse=True)[1].reshape(-1, 3); K = np.concatenate([w[:, [0, 1]], w[:, [1, 2]], w[:, [2, 0]]]); m = len(T)
    _, ters, say = np.unique(np.sort(K, 1), axis=0, return_inverse=True, return_counts=True); e = np.where(say[ters.ravel()] == 1)[0]; t, k = e % m, e // m
    a, b, c = A[t, k], A[t, (k + 1) % 3], A[t, (k + 2) % 3]; za, zb = Z[t, k], Z[t, (k + 1) % 3]; d = b - a; L = np.linalg.norm(d, axis=1); s = L > .05
    a, b, c, za, zb, d = a[s], b[s], c[s], za[s], zb[s], d[s] / L[s][:, None]; dis = np.c_[d[:, 1], -d[:, 0]]; dis *= -np.sign(((c - a) * dis).sum(1))[:, None]
    s = (dis @ np.array([.96, .28])) * yari > 0; a, b, c, za, zb, d, dis = a[s], b[s], c[s], za[s], zb[s], d[s], dis[s]; R = (.12, .37, .63, .88); en = (.0015,) + EN; X = np.stack([np.stack([a + (b - a) * r + dis * q for q in en], 1) for r in R], 1); zk = np.stack([za + (zb - za) * r for r in R], 1)      # kenar, dört yer, yedi uzaklık
    no, z = _vuran(X.reshape(-1, 2), A, Z); fark = z - np.repeat(zk.ravel(), len(en))[no]
    ortulu = np.zeros(X.shape[:3], bool); yakin = ortulu.copy(); ortulu.reshape(-1)[no[fark > -.15]] = True; yakin.reshape(-1)[no[abs(fark) < .25]] = True
    acik = ~ortulu[:, :, 0] & yakin[:, :, 1:].any(2); gen = np.where(acik, np.array(EN)[yakin[:, :, 1:].argmax(2)], 0).max(1); j = np.where(acik.any(1))[0]; Q = []
    for i in j:
        o = dis[i] * (gen[i] + .006); uz = d[i] * .004; q = np.array([a[i] - uz - dis[i] * .004, b[i] + uz - dis[i] * .004, b[i] + uz + o, a[i] - uz + o]); zq = np.array([za[i], zb[i], zb[i], za[i]]) - .008; q = q[:, :1] * u + q[:, 1:] * v + zq[:, None] * D
        Q.append(q if np.cross(q[1] - q[0], q[2] - q[0]) @ D < 0 else q[::-1])
    return Q


def kapat(P, I, yonler, h=.006, dar=.05):
    """dönen: eklenecek köşeler (P) ve üçgenler; hepsi ağın kendi sarım yönünde (önü güneşe)"""
    YP, YI, say = [], [], 0; ters = set(); T0 = P[I].astype(float)
    for y in yonler:
        D = _yon(*y); u = np.cross(D, [0, 1, 0]); u /= np.linalg.norm(u); v = np.cross(u, D)
        T = np.concatenate([T0, T0[sorted(ters)][:, ::-1]] + [np.asarray(p)[np.asarray(i)] for p, i in zip(YP, YI)]) if ters or YP else T0
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); f = n @ D; A = np.stack([T @ u, T @ v], -1); lo = A.min((0, 1)) - 4 * h; W = ((A.max((0, 1)) - lo) / h).astype(int) + 6
        on, zo = _bak(T, n, f, f < -1e-9, u, v, D, lo, W, h); iki, zi = _bak(T, n, f, f > 1e-9, u, v, D, lo, W, h)
        siz = zi > zo + .30                                                              # kapalı gövdede güneş önce öne bakan yüze değer: sırt ondan yakınsa ışık içeri geçiyor
        no, al = np.unique(iki[siz], return_counts=True); ters |= {int(i) for i, a in zip(no, al) if a >= 40 and i < len(T0)}
        z = np.maximum(zo, zi); m_ = nd.grey_closing(z, size=(int(dar / h),) * 2) - z > .8; L, k = nd.label(m_, np.ones((3, 3)))      # iki yandaki levhadan 80 cm geriye düşen dar yarık
        for j, s in enumerate(nd.find_objects(L), 1):
            if max(s[0].stop - s[0].start, s[1].stop - s[1].start) * h < .15:
                continue
            s = tuple(slice(max(q.start - 6, 0), q.stop + 6) for q in s); m = L[s] == j; hal = nd.binary_dilation(m, iterations=5) & ~nd.binary_dilation(m, iterations=1); q = z[s][hal]
            if not len(q):
                continue
            ic = np.median(z[s][m]); yy, xx = np.where(hal); o = q > ic + .4            # yarığın kıyısındaki levha
            if o.sum() < 20:
                continue
            my, mx = np.where(m); X = np.c_[lo[0] + (mx + s[1].start + .5) * h, lo[1] + (my + s[0].start + .5) * h]; O_ = X.mean(0); w, V = np.linalg.eigh(np.cov((X - O_).T) + 1e-12 * np.eye(2)); r = (X - O_) @ V
            a0, a1 = r.min(0) - 2 * h, r.max(0) + 2 * h
            if a1[0] - a0[0] > 2 * dar:                                                   # eğri, dallı yarık: kutusu geniş, ışığı yanlış yerde keserdi
                continue
            K = O_ + np.array([[a0[0], a0[1]], [a1[0], a0[1]], [a1[0], a1[1]], [a0[0], a1[1]]]) @ V.T
            B = np.c_[lo[0] + (xx + s[1].start + .5) * h, lo[1] + (yy + s[0].start + .5) * h, np.ones(len(xx))][o]; B[:, :2] -= O_; k_ = np.linalg.lstsq(B, q[o], rcond=1e-2)[0]
            dk = np.clip(np.c_[K - O_, np.ones(4)] @ k_, q[o].min(), q[o].max()) - .01
            Q = K[:, :1] * u + K[:, 1:] * v + dk[:, None] * D; F = np.array([[0, 1, 2], [0, 2, 3]]); g = np.cross(Q[1] - Q[0], Q[2] - Q[0]) @ D
            YP.append(Q); YI.append(F if g < 0 else F[:, ::-1]); say += 1
    ser = 0
    for y in yonler:
        D = _yon(*y); u = np.cross(D, [0, 1, 0]); u /= np.linalg.norm(u); v = np.cross(u, D)
        for yari in (1, -1):
            for q in _serit(np.concatenate([T0, T0[sorted(ters)][:, ::-1]] + [np.asarray(p)[np.asarray(i)] for p, i in zip(YP, YI)]), D, u, v, yari):
                YP.append(q); YI.append(np.array([[0, 1, 2], [0, 2, 3]])); ser += 1
    t = sorted(ters); print("  gölge kapatma: ters yüz %d, yama %d, şerit %d" % (len(t), say, ser))
    b = 0; PP, II = [T0[t].reshape(-1, 3)], [np.arange(3 * len(t)).reshape(-1, 3)[:, ::-1]]; b = 3 * len(t)
    for p, i in zip(YP, YI):
        PP.append(p); II.append(np.asarray(i) + b); b += 4
    return np.concatenate(PP).astype("<f4"), np.concatenate(II).astype("<u4")
