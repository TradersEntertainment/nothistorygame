# ev_ince.py — P4 evlerinin ağına yerleştirmede dört ince ayar (P6; ara 8 kör turu). P4 kendi parçasında düzeltince boşa düşer.
#  1 agir_normal: 24–80 köşeli taş blokta normal üçgen alanıyla ağırlanır. Eşit ortalama yüzünden pahlı denizlik ve söve "silindir / şişirilmiş kütük" gibi gölgeleniyordu.
#  2 kirik_kenar: sıva yüzüyle kopuk ağzının ortak çizgisi 5 cm'ye bölünür, düzlem içinde ±1,5 cm oynar. Uzun düz ve yumuşak dalgalı kenar "kesilmiş karton" okunuyordu.
#  3 dudak: kopuk ağzının kalınlığı (katman 12) kum ve tuğla kırıklı harç katmanına (7) geçer: kırık kesit, kumaş kıvrımı değil.
#  0 pah: denizlik ve sövenin 2,6 cm'lik pahı 0,8 cm'ye iner.
#  4 kose: köşe yuvarlağının orta çizgisi yer yer 0–4 cm içeri çekilir (aşınma, kopma).
import os
import numpy as np

P4_EGRI = os.environ.get("P4_EGRI", "1") == "1"      # P4 3adf4b03: ev kendi eğriliğiyle gelir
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


def ara_o(x, y):
    """iki köşenin ortasındaki paket: katman ve palet x'ten, nem ve gevşeklik ortalama (yoksa yosun üçgen üçgen çıkar)"""
    x, y = np.rint(x).astype(int), np.rint(y).astype(int)
    return (x & 0xFFF) | ((((x >> 12) & 63) + ((y >> 12) & 63) + 1) // 2 << 12) | ((((x >> 18) & 63) + ((y >> 18) & 63) + 1) // 2 << 18)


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
                y = ara_o(v[p], v[q]) if k == "O" else (v[p].astype(float) + v[q]) / 2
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


def kirik_kenar(a, uz=.040, gen=.012, gb=.075):
    b = bol(a, lambda b, E, w: agiz(b, w)[w[E]].all(-1), uz)
    w = bag(b["P"]); r = agiz(b, w); k = kat(b)
    m = r[w]
    Nf = np.zeros((w.max() + 1, 3)); q = np.isin(k, (10, 11)) & m
    np.add.at(Nf, w[q], b["N"][q].astype(float)); Nf /= np.maximum(np.linalg.norm(Nf, axis=1, keepdims=True), 1e-9)
    P = b["P"][m].astype(float); n = Nf[w[m]]
    d = gen * (.85 * gur3(P, 2.6, 5) + .40 * gur3(P, 6.5, 6)); d = np.clip(d, -1.6 * gen, 1.6 * gen)
    # büyük kırık: mercek ya da yaprak biçimli düzgün delik "kesilmiş kalıp" okunuyordu (ara 9, kamera 1): 25–40 cm'lik köşeli girinti ±gb, yüz düzleminde. Köşe yuvarlağında yalnız düşey
    uc = lambda g: 2 / np.pi * np.arcsin(np.clip(np.sin(g * 1.15), -1, 1))
    d = d + gb * uc(gur3(P, 1.55, 15)) + .30 * gb * uc(gur3(P, 5.2, 16)) + .007 * gur3(P, 10.5, 17)
    d -= (d * n).sum(1, keepdims=True) * n
    say = np.bincount(w[q], minlength=len(Nf)); yk = np.zeros(len(Nf)); np.add.at(yk, w[q], (b["N"][q] * Nf[w[q]]).sum(1)); duz = (yk / np.maximum(say, 1))[w[m]] > .995
    eks = np.abs(n).max(1) > .995; d[~(duz & eks)] *= [0, 1, 0]
    # hiçbir sıva üçgeni ters dönmez, incecik kalmaz: dönen üçgenin köşeleri geri alınır
    I = b["I"][np.isin(k[b["I"]], (10, 11)).all(1)]; alan = lambda Q: np.cross(Q[I[:, 1]] - Q[I[:, 0]], Q[I[:, 2]] - Q[I[:, 0]]); P0 = b["P"].astype(float); A0 = alan(P0); D = np.zeros_like(P0); D[m] = d
    for _ in range(14):
        A1 = alan(P0 + D); kotu = (A1 * A0).sum(1) < .12 * (A0 * A0).sum(1)
        if not kotu.any():
            break
        z = np.zeros(w.max() + 1, bool); z[w[I[kotu].ravel()]] = True; D[z[w]] *= .6
    else:
        z = np.zeros(w.max() + 1, bool); z[w[I[kotu].ravel()]] = True; D[z[w]] = 0
    return {**b, "P": (P0 + D).astype(b["P"].dtype)}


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
    # kesitin dokusu yeniden: üçgenin baktığı eksene göre düz izdüşüm (eskisi şerit boyunca uzuyor, yırtık karton gibi çizgileniyordu; ara 10)
    Pj = b["P"][n0:].astype(float); ek = np.abs(np.repeat(f[t], 3, 0)); dn = ek.argmax(1); U = b["UV"].copy(); yu = np.where(dn == 0, Pj[:, 2], Pj[:, 0]); yv = np.where(dn == 1, Pj[:, 2], -Pj[:, 1]); U[n0:] = np.stack([yu, yv], 1) / 2
    return {**b, "I": I, "O": O.astype(b["O"].dtype), "C": C, "N": N, "UV": U.astype(b["UV"].dtype)}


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


def mentese(a):
    """üst kat kepenklerine demir menteşe: kuşak tahtasının (12 köşeli kısa yatay tahta) üstünden pencere yanına uzanan lama + mil. Kepenk duvara iliştirilmiş gibi duruyordu (ara 10, kamera 2)"""
    P = a["P"].astype(float); k = kat(a); w = bag(a["P"]); c = parca(a, w); T = []
    for j in np.unique(c[(k == 14) & (P[:, 1] > 3.3) & (P[:, 1] < 6)]):
        q = P[c == j]; e = np.ptp(q, 0)
        if len(q) == 12 and .15 < max(e[0], e[2]) < .60 and e[1] < .30:
            T.append((j, q.mean(0), q, 2 if e[2] > e[0] else 0))
    D = [P[c == j].mean(0) for j in np.unique(c[(k < 5) & (P[:, 1] > 3.6) & (P[:, 1] < 3.95) & (np.abs(P[:, 0]) < 4.75)]) if .6 < np.ptp(P[c == j, 2]) < 1.3]
    L = []
    for j, m, q, yn in T:
        es = [d for d in D if np.sign(d[0]) == np.sign(m[0]) and abs(d[yn] - m[yn]) < 1.3]      # kendi penceresinin denizliği
        if not es or yn != 2:
            continue
        ort = min(es, key=lambda d: abs(d[yn] - m[yn]))[yn]; u = np.linalg.svd(q - m)[2][0]; u *= np.sign((ort - m[yn]) * u[yn]); bo = np.abs((q - m) @ u).max()
        dis = np.zeros(3); dis[2 - yn if yn == 2 else 2] = 1; dis = np.array([-np.sign(m[0]), 0, 0]) if yn == 2 else dis; n = dis - (dis @ u) * u; n /= np.linalg.norm(n); v = np.cross(n, u)
        kal = ((q - m) @ n).max()
        for x0, x1, h, d0, d1 in ((-bo * .85, bo + .055, .017, kal - .002, kal + .007), (bo + .040, bo + .072, .040, kal - .045, kal + .013)):      # lama, mil
            K = np.array([[x, y, z] for x in (x0, x1) for y in (-h, h) for z in (d0, d1)]); V = m + K[:, :1] * u + K[:, 1:2] * v + K[:, 2:] * n
            for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3), (0, 2, 6, 4)):
                L.append(V[list(f)])
    if not L:
        return a
    F = np.array(L); nn = len(F); Q = F.reshape(-1, 3); N = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); N /= np.linalg.norm(N, axis=1, keepdims=True); mer = F.reshape(-1, 6, 4, 3).mean((1, 2)).repeat(6, 0)
    N *= np.sign(((F.mean(1) - mer) * N).sum(1))[:, None]; N = N.repeat(4, 0); i = np.arange(nn)[:, None] * 4; I = np.concatenate([i + [0, 1, 2], i + [0, 2, 3]])
    A0 = a["I"][:4000]; s0 = np.sign((np.cross(P[A0[:, 1]] - P[A0[:, 0]], P[A0[:, 2]] - P[A0[:, 0]]) * a["N"][A0[:, 0]]).sum()); f = np.cross(Q[I[:, 1]] - Q[I[:, 0]], Q[I[:, 2]] - Q[I[:, 0]]); t = np.sign((f * N[I[:, 0]]).sum(1)) != s0; I[t] = I[t][:, ::-1]
    r = (.5 + .45 * N[:, 1]) * 150; C = np.clip(np.stack([r, 150 - r, np.full(len(Q), 110), np.full(len(Q), 120)], 1), 0, 255).astype(np.uint8)
    y = {"P": Q, "N": N, "UV": np.stack([Q[:, 0] + Q[:, 2], -Q[:, 1]], 1) / 2, "C": C, "O": np.full(len(Q), 21.), "I": I + len(P)}; n0 = len(P)
    return {k_: (np.concatenate([v, y[k_].astype(v.dtype)]) if k_ in y else np.concatenate([v, np.zeros((len(Q),) + v.shape[1:], v.dtype)]) if isinstance(v, np.ndarray) and len(v) == n0 else v) for k_, v in a.items()}


def egri(P):
    """elle örülmüş evin eğriliği: yerin yavaş değişen fonksiyonu (3–10 m dalga, ±2–3 cm; yerde 0, yukarıda çok). Evin bütün parçaları birlikte gider, ek yeri açılmaz; oyuncunun
    değdiği kutular aynı. Jilet gibi köşe ve düz saçak evi kutu gösteriyordu (ara 10, kamera 1, 5, 7)"""
    s = np.clip(P[:, 1] / 2.4, 0, 1)[:, None]
    D = s * (.021 * gur3(P, .16, 31) + .010 * gur3(P, .42, 32)) * [1, .55, 1]
    D[:, 1] -= .040 * np.clip((P[:, 1] - 5.2) / 1.2, 0, 1) * (.5 + .5 * np.clip(gur3(P * [1, 0, 1], .30, 33)[:, 0], -1, 1))      # saçak iki dayak arasında sarkar
    return D


def egrilt(a, uz=1.7):
    """uz'dan uzun kenarlar bölünür (düz kiriş, köşe, sıva yüzü eğriyi izlesin), sonra ağ eğrilir"""
    if P4_EGRI:                                                                       # P4'ün evi kendi eğriliğiyle geliyor (egri.py): ikinci kez bükülmez
        return a
    if uz:
        a = bol(a, lambda b, E, w: np.ones(len(E), bool), uz)
    return {**a, "P": (a["P"].astype(float) + egri(a["P"].astype(float))).astype(a["P"].dtype)}


def yeni(a):
    """P4'ün 5921ed5d'den sonraki evi: geniş sıva katman 12'dir (eskide 12 yalnız kırık kalınlığıydı), kırık ağzı ve köşesi kendi içinde yontulmuş"""
    k = kat(a); return (k == 12).sum() > (np.isin(k, (10, 11))).sum()


def ince(a, k0=True):
    y = yeni(a)
    if k0:
        a = pah(a)
    a = agir_normal(a)
    if k0 and not y:
        a = dudak(kirik_kenar(kose(a)))
    return a
