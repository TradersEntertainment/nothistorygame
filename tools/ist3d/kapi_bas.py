# kapi_bas.py — kapı üstü dişlerinin taş başlığı (P3 kapandı, iş P6'nın; ATILIM_P6 md. 5). Dişler düz kesilmiş kutu gibi bitiyordu, kulelerinki başlıklı.
#  Her dişin tepesine çepeçevre 6 cm taşan, pahlı, iki yana hafif akıntılı bir taş oturur; k0 ve k1'de aynı.
import numpy as np
from ev_ince import bag, parca
from i3d import birlestir


def _baslik(x0, x1, z0, z1, y, pal, ton):
    T = .06; x0, x1, z0, z1 = x0 - T, x1 + T, z0 - T, z1 + T; zo = (z0 + z1) / 2
    K = lambda g, h: np.array([[x0 + g, h, z0 + g], [x1 - g, h, z0 + g], [x1 - g, h, z1 - g], [x0 + g, h, z1 - g]])
    H = [K(.022, y - .012), K(0, y + .012), K(0, y + .098), K(.022, y + .122)]; P, N, U, I = [], [], [], []

    def yuz(q):
        q = np.asarray(q, float); n = np.cross(q[1] - q[0], q[2] - q[0]); n /= np.linalg.norm(n); o = np.array([(x0 + x1) / 2, y + .05, zo]); b = len(P) and sum(len(p) for p in P)
        if n @ (q.mean(0) - o) < 0:
            q = q[::-1]; n = -n
        e = int(np.argmax(np.abs(n))); d = [i for i in range(3) if i != e]; P.append(q); N.append(np.tile(n, (len(q), 1))); U.append(q[:, d] * .8 + ton); I.extend((b, b + i + 1, b + i) for i in range(1, len(q) - 1))
    yuz(H[0])
    for a, b in zip(H[:-1], H[1:]):
        for i in range(4):
            yuz([a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]])
    s = H[3]; m0, m1 = np.array([s[0][0], y + .152, zo]), np.array([s[1][0], y + .152, zo])
    yuz([s[0], s[1], m1, m0]); yuz([s[3], s[2], m1, m0]); yuz([s[0], m0, s[3]]); yuz([s[1], s[2], m1])
    P, N, U = np.concatenate(P), np.concatenate(N), np.concatenate(U); alt = N[:, 1] < -.5
    C = np.stack([np.where(alt, 70, 225), np.where(alt, 120, 60), np.full(len(P), 40), np.full(len(P), 128 + 60 * (ton - .5))], 1)
    return {"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": U.astype("<f4"), "UV2": None, "C": C.astype(np.uint8), "O": np.full(len(P), 2 | (pal << 5), "<f4"), "I": np.array(I, "<i4")}


def ekle(a):
    P = a["P"]; c = parca(a, bag(P)); D = {}
    for j in np.unique(c[P[:, 1] > 13.6]):
        q = P[c == j]
        if np.ptp(q[:, 0]) > .8 and q[:, 1].max() < 14:
            k = (int((q[:, 0].mean() + 3.6) // 1.8), q[:, 2].mean() > 0); D.setdefault(k, []).append((q.min(0), q.max(0)))
    L = []
    for i, (k, v) in enumerate(sorted(D.items())):
        lo, hi = np.min([x[0] for x in v], 0), np.max([x[1] for x in v], 0); L.append(_baslik(lo[0], hi[0], lo[2], hi[2], hi[1], (52, 51, 49, 52, 48, 51, 52, 50)[i % 8], .2 + .37 * i % 1))
    print("  kapı üstü: %d dişe başlık" % len(L))
    if a.get("UV2") is not None:
        for q in L:
            q["UV2"] = np.zeros((len(q["P"]), 2), "<f4")
    return birlestir([a] + L) if L else a
