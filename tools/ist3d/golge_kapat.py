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
    t = sorted(ters); print("  gölge kapatma: ters yüz %d, yama %d" % (len(t), say))
    b = 0; PP, II = [T0[t].reshape(-1, 3)], [np.arange(3 * len(t)).reshape(-1, 3)[:, ::-1]]; b = 3 * len(t)
    for p, i in zip(YP, YI):
        PP.append(p); II.append(np.asarray(i) + b); b += 4
    return np.concatenate(PP).astype("<f4"), np.concatenate(II).astype("<u4")
