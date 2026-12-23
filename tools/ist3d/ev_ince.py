# ev_ince.py — P4 evlerinin ağına yerleştirmede dört ince ayar (P6; ara 8 kör turu). P4 kendi parçasında düzeltince boşa düşer.
#  1 agir_normal: 24–80 köşeli taş blokta normal üçgen alanıyla ağırlanır. Eşit ortalama yüzünden pahlı denizlik ve söve "silindir / şişirilmiş kütük" gibi gölgeleniyordu.
#  2 kirik_kenar: sıva yüzüyle kopuk ağzının ortak çizgisi 5 cm'ye bölünür, düzlem içinde ±1,5 cm oynar. Uzun düz ve yumuşak dalgalı kenar "kesilmiş karton" okunuyordu.
#  3 dudak: kopuk ağzının kalınlığı (katman 12) kum ve tuğla kırıklı harç katmanına (7) geçer: kırık kesit, kumaş kıvrımı değil.
#  0 pah: denizlik ve sövenin 2,6 cm'lik pahı 0,8 cm'ye iner.
#  4 kose: köşe yuvarlağının orta çizgisi yer yer 0–4 cm içeri çekilir (aşınma, kopma).
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

kat = lambda a: a["O"].astype(int) & 31


def bag(P, adim=2000):                                                               # aynı yerdeki köşelerin numarası
    _, w = np.unique(np.round(P.astype(float) * adim).astype(np.int64), axis=0, return_inverse=True)
    return w.reshape(-1)


def parca(a, w):
    I = w[a["I"]]
    n = w.max() + 1
    g = coo_matrix((np.ones(len(I) * 2), (np.r_[I[:, 0], I[:, 1]], np.r_[I[:, 1], I[:, 2]])), (n, n))
    return connected_components(g, False)[1][w]


def gur3(P, f, t):                                                                   # yerin fonksiyonu: ortak köşeler ayrı ağlarda da aynı yere gider, yarık açılmaz
    r = np.random.default_rng(t)
    s = np.zeros((len(P), 3))
    for k in range(9):
        d = r.standard_normal(3); d /= np.linalg.norm(d)
        s += np.sin((P @ d)[:, None] * f * r.uniform(.6, 1.9) * 2 * np.pi + r.uniform(0, 6.283, 3))
    return s / 3 / np.sqrt(.5)


def agir_normal(a):
    w = bag(a["P"]); c = parca(a, w); k = kat(a)
    say = np.bincount(c); tas = np.ones(len(say), bool)
    np.logical_and.at(tas, c, k < 8)
    sec = tas[c] & (say[c] >= 16) & (say[c] <= 90)
    I = a["I"][sec[a["I"]].all(1)]
    f = np.cross(a["P"][I[:, 1]] - a["P"][I[:, 0]], a["P"][I[:, 2]] - a["P"][I[:, 0]]).astype(float)
    al = np.linalg.norm(f, axis=1, keepdims=True)
    N = np.zeros((len(a["P"]), 3))
    for j in range(3):
        np.add.at(N, I[:, j], f * al)                                                # alan²: büyük yüz kazanır, geçiş pahın içinde kalır
    u = np.linalg.norm(N, axis=1)
    s = sec & (u > 1e-12)
    isr = np.sign((N[s] * a["N"][s]).sum())                                          # sarım yönü
    Ny = a["N"].copy(); Ny[s] = (isr * N[s] / u[s, None]).astype(Ny.dtype)
    # aynı köşe iki büyük yüz arasında paylaşılıyorsa (sert kenar) eskisi kalır
    kos = (Ny * a["N"]).sum(1) < .55
    Ny[kos] = a["N"][kos]
    return {**a, "N": Ny}


def bol(a, kenar_say, uz):
    """kenar_say(a, E, w) doğru olan kenarları uz'dan kısa olana dek ikiye böler. Kenar ancak değdiği bütün üçgenlerin en uzunuysa bölünür: yarık (T birleşimi) kalmaz"""
    a = {k: (v.copy() if isinstance(v, np.ndarray) else v) for k, v in a.items()}
    for _ in range(60):
        w = bag(a["P"]); I = a["I"]; n = int(w.max()) + 1
        ilk = np.zeros(n, int); ilk[w[::-1]] = np.arange(len(w))[::-1]
        E = np.stack([I, np.roll(I, -1, 1)], -1)                                     # üçgen × 3 kenar × 2
        an = np.sort(w[E], -1); R = a["P"][ilk].astype(float)
        L = np.linalg.norm(R[an[..., 0]] - R[an[..., 1]], axis=-1); an = an[..., 0].astype(np.int64) * n + an[..., 1]
        s = kenar_say(a, E.reshape(-1, 2), w).reshape(-1, 3) & (L > uz)
        if not s.any():
            break
        Ls = np.where(s, L + (an % 9973) * 1e-9, 0)
        aday = s & (Ls >= Ls.max(1, keepdims=True))
        sec = aday & ~np.isin(an, np.unique(an[s & ~aday]))
        t, e = np.where(sec)
        p, q, o = I[t, e], I[t, (e + 1) % 3], I[t, (e + 2) % 3]
        n0 = len(a["P"])
        for k, v in a.items():
            if isinstance(v, np.ndarray) and k != "I" and len(v) == n0:
                y = v[p] if k == "O" else (v[p].astype(float) + v[q]) / 2
                a[k] = np.concatenate([v, (np.rint(y) if v.dtype == np.uint8 else y).astype(v.dtype)])
        m = n0 + np.arange(len(t))
        a["N"][m] /= np.maximum(np.linalg.norm(a["N"][m], axis=1, keepdims=True), 1e-9)
        I = I.copy(); I[t] = np.stack([p, m, o], 1)
        a["I"] = np.concatenate([I, np.stack([m, q, o], 1).astype(I.dtype)])
    return a


def agiz(a, w):                                                                      # sıva yüzü (10, 11) ile ağız kalınlığının (12) ortak köşeleri
    k = kat(a); n = w.max() + 1
    yuz = np.zeros(n, bool); yuz[w[np.isin(k, (10, 11))]] = True
    dud = np.zeros(n, bool); dud[w[k == 12]] = True
    return yuz & dud


def kirik_kenar(a, uz=.055, gen=.012):
    b = bol(a, lambda b, E, w: agiz(b, w)[w[E]].all(-1), uz)
    w = bag(b["P"]); r = agiz(b, w); k = kat(b)
    m = r[w]
    Nf = np.zeros((w.max() + 1, 3)); q = np.isin(k, (10, 11)) & m
    np.add.at(Nf, w[q], b["N"][q].astype(float)); Nf /= np.maximum(np.linalg.norm(Nf, axis=1, keepdims=True), 1e-9)
    P = b["P"][m].astype(float); n = Nf[w[m]]
    d = gen * (.85 * gur3(P, 2.6, 5) + .40 * gur3(P, 6.5, 6)); d = np.clip(d, -1.6 * gen, 1.6 * gen)
    d -= (d * n).sum(1, keepdims=True) * n
    Py = b["P"].copy(); Py[m] = (P + d).astype(Py.dtype)
    return {**b, "P": Py}


def dudak(a):
    k = kat(a); I = a["I"]
    t = (k[I] == 12).all(1)
    f = np.cross(a["P"][I[:, 1]] - a["P"][I[:, 0]], a["P"][I[:, 2]] - a["P"][I[:, 0]]); f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-12)
    if not t.any():
        return a
    J = I[t].reshape(-1); n0 = len(a["P"])
    b = {k_: (np.concatenate([v, v[J]]) if isinstance(v, np.ndarray) and k_ != "I" and len(v) == n0 else v) for k_, v in a.items()}
    I = I.copy(); I[t] = (n0 + np.arange(len(J))).reshape(-1, 3)
    O = b["O"].astype(int); O[n0:] = (O[n0:] & ~0xFFF) | 7                           # katman 7, palet 0
    C = b["C"].copy(); C[n0:, 2] = np.minimum(C[n0:, 2], 70); C[n0:, 3] = np.clip(C[n0:, 3], 130, 175)
    N = b["N"].copy(); N[n0:] = (.55 * N[n0:] + .45 * np.repeat(f[t], 3, 0) * np.sign((f[t] * a["N"][I_ := a["I"][t]].mean(1)).sum(1) + 1e-9).repeat(3)[:, None]).astype(N.dtype)      # kırık yüz: köşeler yarı sert
    N[n0:] /= np.maximum(np.linalg.norm(N[n0:], axis=1, keepdims=True), 1e-9)
    return {**b, "I": I, "O": O.astype(b["O"].dtype), "C": C, "N": N}


def kose(a, der=.036):
    w = bag(a["P"]); c = parca(a, w); k = kat(a); Py = a["P"].copy()
    for j in np.unique(c[np.isin(k, (10, 11))]):
        m = c == j
        if not 12 <= m.sum() <= 400:
            continue
        P = a["P"][m]; e = np.ptp(P, 0)
        if e[1] < 1.2 or max(e[0], e[2]) > .12:                                      # uzun, ince, düşey yuvarlak
            continue
        n = a["N"][m].mean(0); n[1] = 0; n /= max(np.linalg.norm(n), 1e-9)
        q = np.abs((a["N"][m] * n).sum(1)) > .93                                     # orta çizgi: normali açıortaya bakan
        x = P[q].astype(float); g = gur3(np.c_[0 * x[:, 1], x[:, 1], 0 * x[:, 1]] + x.mean(0) * [1, 0, 1], .9, 9)[:, 0]
        x -= np.clip(.35 + g, 0, 1.15)[:, None] * der * n
        i = np.where(m)[0][q]; Py[i] = x.astype(Py.dtype)
    return {**a, "P": Py}


def pah(a, oran=.32):
    """24 köşeli pahlı kutu (denizlik, söve): 2–3 cm pah 10 cm'lik taşı kütüğe çeviriyordu; pah oran kadar kalır"""
    w = bag(a["P"]); c = parca(a, w); k = kat(a); say = np.bincount(c); Py = a["P"].copy()
    en = np.full((len(say), 3), 9.); ek = -en
    np.minimum.at(en, c, a["P"]); np.maximum.at(ek, c, a["P"]); b = ek - en
    sec = (say == 24) & (b.min(1) > .06) & (b.min(1) < .16) & (b.max(1) > .4)
    np.logical_and.at(sec, c, k < 5)
    m = sec[c]
    alt, ust = Py[m] - en[c[m]], ek[c[m]] - Py[m]
    q = alt < .034; alt2 = np.where(q, alt * oran, alt)
    P = en[c[m]] + alt2; q = ust < .034; P = np.where(q, ek[c[m]] - ust * oran, P)
    Py[m] = P.astype(Py.dtype)
    return {**a, "P": Py}


def ince(a, k0=True):
    if k0:
        a = pah(a)
    a = agir_normal(a)
    if k0:
        a = dudak(kirik_kenar(kose(a)))
    return a
