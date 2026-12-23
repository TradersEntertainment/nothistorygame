# catlak.py — taş yüzünde kılcal çatlak (KARAR 6: Haliç taşının yakın dili). Göz hizasındaki iri taşların yaklaşık altıda birinde, kenardan başlayıp yüzde sönen,
# bir iki dal veren 2–4 mm'lik koyu yarık. Şerit taşın kendi yüzüne oturur (üçgenine izdüşürülür), 0,8 mm önündedir. Yalnız k0.
import numpy as np
from i3d import birlestir


def _oturt(P, T, u, v, n, q):
    """q (m,2) düzlem noktaları → taş yüzündeki dünya noktası (yüzün dışına düşen: nan)"""
    A = np.stack([P[T] @ u, P[T] @ v], -1); d = P[T] @ n; o = np.full(len(q), np.nan)
    e1, e2 = A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]; al = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]; ok = np.abs(al) > 1e-9
    for i, p in enumerate(q):
        r = p - A[:, 0]
        with np.errstate(divide="ignore", invalid="ignore"):
            b, c = (r[:, 0] * e2[:, 1] - r[:, 1] * e2[:, 0]) / al, (e1[:, 0] * r[:, 1] - e1[:, 1] * r[:, 0]) / al
        m = ok & (b >= -1e-4) & (c >= -1e-4) & (b + c <= 1.0001)
        if m.any():
            o[i] = (d[m, 0] + b[m] * (d[m, 1] - d[m, 0]) + c[m] * (d[m, 2] - d[m, 0])).max()
    return q[:, :1] * u + q[:, 1:] * v + o[:, None] * n


def _yol(z, p0, yon, boy, adim=.022):
    p, L, w = np.array(p0, float), [np.array(p0, float)], 0.
    for i in range(max(2, int(boy / adim))):
        w = .55 * w + z.normal(0, .42); a = yon + w
        p = p + adim * z.uniform(.6, 1.4) * np.array([np.cos(a), np.sin(a)]); L.append(p.copy())
    return np.array(L)


def _serit(P, T, u, v, n, yol, en, uc0, renk, C0):
    W = _oturt(P, T, u, v, n, yol); iyi = np.isfinite(W[:, 0])
    k = len(yol) if iyi.all() else int(np.argmin(iyi))                                 # yüzün dışına çıkınca biter
    if k < 4:
        return None
    yol, W = yol[:k], W[:k]; t = np.gradient(yol, axis=0); t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    s = np.linspace(0, 1, k); e = en * (uc0 + (1 - uc0) * np.minimum(s * 6, 1)) * (1 - s) ** .55 * (1 + .45 * np.sin(yol[:, 0] * 173 + yol[:, 1] * 91)) + 2e-4
    y = (-t[:, 1:] * u + t[:, :1] * v) * e[:, None] / 2
    V = np.stack([W + y, W - y], 1).reshape(-1, 3) + n * .0008; i = np.arange(k - 1)[:, None] * 2
    F = np.concatenate([i + [0, 1, 2], i + [2, 1, 3]])
    if np.dot(np.cross(V[F[0, 1]] - V[F[0, 0]], V[F[0, 2]] - V[F[0, 0]]), n) > 0:
        F = F[:, ::-1]                                                                 # motor: saat yönü ön yüz
    m = len(V)
    return {"P": V.astype("<f4"), "N": np.tile(n, (m, 1)).astype("<f4"), "UV": np.stack([V @ u, V @ v], -1).astype("<f4"), "UV2": None,
            "C": np.tile(np.array([C0[0] * .55, C0[1] * .55, 235, 60], np.uint8), (m, 1)), "O": np.full(m, renk, "<f4"), "I": F.astype(np.uint32)}


def ekle(a, c, rast, ust=4.2, pay=.17):
    """c: köşe başına taş numarası (−1: taş değil)"""
    P = a["P"].astype(float); I = a["I"]; ci = c[I]; I = I[(ci[:, 0] >= 0) & (ci[:, 0] == ci[:, 1]) & (ci[:, 1] == ci[:, 2])]; no = c[I[:, 0]]
    sira = np.argsort(no, kind="stable"); I, no = I[sira], no[sira]; L = []; say = 0
    for q in np.split(np.arange(len(no)), np.where(np.diff(no))[0] + 1):
        if len(q) < 2:
            continue
        T = I[q]; M = P[np.unique(T)].mean(0)
        if M[1] > ust or rast(M[None], 127)[0] > pay:
            continue
        y = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * -1
        yan = max((np.array(e, float) for e in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1))), key=lambda e: np.clip(y @ e, 0, None).sum())
        n = yan; on = (y @ n) > .6 * np.linalg.norm(y, axis=1)
        if not on.any():
            continue
        T = T[on]; u, v = np.cross([0, 1., 0], n), np.array([0, 1., 0]); A = np.stack([P[T] @ u, P[T] @ v], -1).reshape(-1, 2); lo, hi = A.min(0), A.max(0); b = hi - lo
        if b[0] < .34 or b[1] < .22:
            continue
        z = np.random.default_rng(int(abs(M[0] * 131 + M[1] * 977 + M[2] * 389) * 10)); C0 = a["C"][T.ravel()].astype(float).mean(0)
        ust_mu = z.random() < .6; x0 = lo[0] + b[0] * z.uniform(.2, .8); g = .012
        p0 = [x0, hi[1] - g] if ust_mu else [x0, lo[1] + g]; yon = (-1 if ust_mu else 1) * np.pi / 2 + z.uniform(-.7, .7); boy = b[1] * z.uniform(.55, 1.25)
        ana = _yol(z, p0, yon, boy); s = [_serit(P, T, u, v, n, ana, z.uniform(.0022, .0040), 1., 16, C0)]
        for _ in range(z.integers(0, 3)):
            j = z.integers(2, max(3, len(ana) - 2)); s.append(_serit(P, T, u, v, n, _yol(z, ana[j], yon + z.choice([-1, 1]) * z.uniform(.5, 1.1), boy * z.uniform(.2, .5)), .0018, 1., 16, C0))
        s = [x for x in s if x is not None]; L += s; say += bool(s)
    if L:
        a = birlestir([{**a, "UV2": a["UV2"]}] + L)
    print("  çatlak: %d taş, %d üçgen" % (say, sum(len(x["I"]) for x in L)))
    return a
