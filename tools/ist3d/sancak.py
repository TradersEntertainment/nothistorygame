# sancak.py — P6: ev sancaklarının bezi. P4'ün kalıbında bez direkten yatayda savruluyordu (iki tur kör eleştirmen ve GOZ_ARA6 §1: "yıldız/kelebek
# biçimli sert levha, direğin üstüne kalkmış"). Burada bez aynı köşeler, renk ve yanık uçla direkten AŞAĞI sarkar: üst kenarı halkalarda, düşey kıvrımlı,
# ucu rüzgârda; her sancak kendi sayılarıyla (yedi sancak, yedi biçim). Yalnız P4'ün bilinen kalıbına uygulanır (KALIP); P4 değiştirirse kendiliğinden düşer.
import hashlib
import numpy as np

KALIP = {"af9f0f56a1d8b3a0d362eafd47bd650b", "cd29e330b7a4fc0d239112f924cab5d4"}
D = np.array([0, np.cos(np.radians(55)), np.sin(np.radians(55))])                    # direk yönü (duvardan dışa ve yukarı)
O = np.array([-0.45, -0.55, -0.80])
UST, ALT, EN = O + D * 1.02, O + D * 0.28, 0.36                                       # EN: UV.y'nin direk boyundaki aralığı


def tanir(yol):
    return hashlib.md5(open(yol, "rb").read()).hexdigest() in KALIP


def _parca(a):
    """bağlı bileşen numarası (aynı yerdeki köşeler birleşik)"""
    _, w = np.unique(np.round(a["P"], 4), axis=0, return_inverse=True)
    w = w.reshape(-1)
    p = np.arange(w.max() + 1)

    def kok(x):
        while p[x] != x:
            p[x] = p[p[x]]
            x = p[x]
        return x
    for t in a["I"]:
        for i in (1, 2):
            p[kok(w[t[i]])] = kok(w[t[0]])
    return np.array([kok(x) for x in w])


def _normal(P, I):
    n = np.zeros_like(P)
    f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]])
    for k in range(3):
        np.add.at(n, I[:, k], f)
    return n


def sark(a, no, yon):
    """a: sancak ağı (yerel) · no: sancağın numarası (biçimi) · yon: rüzgârın yerel z işareti (duman ve öteki bezlerle aynı yön). Dönen: yeni ağ"""
    z = np.random.default_rng(1453 + 17 * no)
    P, UV, I = a["P"].astype(float), a["UV"].astype(float), a["I"]
    b = _parca(a)
    say = {k: (b == k).sum() for k in np.unique(b)}
    bez = b == max(say, key=say.get)
    s, t = UV[bez, 0] * 2, UV[bez, 1] / EN                                             # s: direkten uzaklık (m), t: direk ucundan (0) dibine (1)
    kat, faz, savrul, dal = z.uniform(2.3, 3.2), z.uniform(0, 6.28), z.uniform(0.10, 0.30) * z.choice([-1, 1]), z.uniform(0.042, 0.060)
    # bez boyunca eğim: dipte kumaş rüzgâra az karşı koyar, uçta hafifçe kalkar
    S = np.linspace(0, 1.05, 43)
    aci = np.radians(z.uniform(58, 66)) + np.radians(26) * np.minimum(S / 0.45, 1) - np.radians(z.uniform(10, 26)) * np.clip((S - 0.6) / 0.45, 0, 1) ** 1.5
    X = np.concatenate([[0], np.cumsum(np.cos((aci[1:] + aci[:-1]) / 2)) * (S[1] - S[0])])
    Y = np.concatenate([[0], np.cumsum(np.sin((aci[1:] + aci[:-1]) / 2)) * (S[1] - S[0])])
    x_, y_ = np.interp(s, S, X), np.interp(s, S, Y)
    isr = np.sign(savrul)
    kiv = np.clip(s / 0.35, 0, 1) ** 0.8
    f1, f2 = np.sin(6.283 * kat * t + faz + 1.1 * s), np.sin(6.283 * kat * 1.9 * t + 2.3 * faz + 2.0 * s)
    f1 = np.sign(f1) * np.abs(f1) ** .75                                                # sırt geniş, geçiş dik: sarkan bez sinüs çizmez
    halka = np.min(np.abs(t[:, None] - np.array([0.06, 0.36, 0.66, 0.94])), 1) / 0.15        # halkalar arasında üst kenar 2–3 cm düşer
    Q = UST + (ALT - UST) * (t[:, None] * (1 - 0.10 * s[:, None]) + 0.05 * s[:, None])
    Q[:, 0] += isr * x_ * (0.45 + abs(savrul)) + (dal * f1 + 0.4 * dal * f2) * kiv
    Q[:, 1] -= y_ + 0.026 * np.clip(halka, 0, 1) * np.exp(-s / 0.12)
    Q[:, 2] += yon * 0.16 * (s / 1.02) ** 1.6 + 0.030 * np.cos(6.283 * kat * t + faz + 1.1 * s) * kiv
    Ib = I[bez[I].all(1)]
    ters = np.full(len(P), -1); ters[bez] = np.arange(bez.sum())
    Ib = ters[Ib]
    P0, N0 = P[bez], a["N"][bez].astype(float)
    e0, e1 = _normal(P0, Ib), _normal(Q, Ib)
    isaret = np.sign((e0 * N0).sum())                                                  # üçgen sarımının normal işareti
    n0 = e0 / np.maximum(np.linalg.norm(e0, axis=1, keepdims=True), 1e-12) * isaret
    n1 = e1 / np.maximum(np.linalg.norm(e1, axis=1, keepdims=True), 1e-12) * isaret

    def cerceve(M, n):
        """köşe başına çerçeve: n, bezin s yönündeki teğeti, ikisine dik"""
        k = np.argsort(((s[:, None] - s - 0.05) ** 2 + (3 * (t[:, None] - t)) ** 2), 1)[:, 0]
        g = np.argsort(((s[:, None] - s + 0.05) ** 2 + (3 * (t[:, None] - t)) ** 2), 1)[:, 0]
        u = M[k] - M[g]
        u -= (u * n).sum(1, keepdims=True) * n
        u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-9)
        return np.stack([u, np.cross(n, u), n], 1)
    C0, C1 = cerceve(P0, n0), cerceve(Q, n1)
    yeni, N = P.copy(), a["N"].astype(float).copy()
    yeni[bez], N[bez] = Q, n1
    C = a["C"].astype(float)                                                           # kıvrım dibine az gök ışığı; uçta ve kenarda is, bezde solma
    dip = np.clip(-f1 * 1.2, 0, 1) * kiv
    C[bez, :2] *= (1 - .42 * dip)[:, None]
    lek = .5 + .5 * np.sin(5.1 * s + 7.3 * t + faz) * np.sin(9.7 * t - 3.1 * s + 2 * faz)
    C[bez, 2] = np.clip(18 + 34 * lek + 150 * np.clip((s - .45 - .25 * lek) / .55, 0, 1) ** 1.3 + 26 * dip, 0, 210)
    C[bez, 3] = np.clip(C[bez, 3] - 14 + 34 * (lek - .5), 0, 255)
    for k, m in say.items():                                                           # dikiş ve yanık uç: bezin en yakın köşesine göre taşınır; halkalar yerinde
        w = b == k
        if (w & bez).any():
            continue
        q = P[w]
        u = ((q[:, None] - P0[None]) ** 2).sum(2)
        j = u.argmin(1)
        dd = np.ptp(q, 0)
        if dd.max() < 0.08:                                                            # halka
            continue
        r = np.einsum("nij,nj->ni", C0[j], q - P0[j])
        yeni[w] = Q[j] + np.einsum("nij,ni->nj", C1[j], r)
        N[w] = np.einsum("nij,ni->nj", C1[j], np.einsum("nij,nj->ni", C0[j], a["N"][w].astype(float)))
    return {**a, "C": np.rint(C).astype(np.uint8), "P": yeni.astype("<f4"), "N": (N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)).astype("<f4")}


def ayna(a):
    """bez direğin öbür yanına savrulur (yerel x, direk düzleminde ayna; sarım çevrilir). P4'ün yeni bezi her evde yerel +x'e savruluyor: karşılıklı evlerde rüzgâr ters yönde
    esiyordu ve yeşil sancak sokaktan kenarından, "buruşuk şerit" görünüyordu (ara 12); sol sıradaki bezler çevrilince rüzgâr tek yön olur."""
    P, N = a["P"].copy(), a["N"].copy(); P[:, 0] = 2 * O[0] - P[:, 0]; N[:, 0] = -N[:, 0]
    return {**a, "P": P, "N": N, "I": np.asarray(a["I"]).reshape(-1, 3)[:, ::-1].copy()}


def govde(a):
    """yalnız bez (gölge gövdesi)"""
    b = _parca(a)
    k, n = np.unique(b, return_counts=True)
    m = b == k[n.argmax()]
    y = np.full(len(m), -1); y[m] = np.arange(m.sum())
    return {q: (a[q][m] if a[q] is not None else None) for q in ("P", "N", "UV", "UV2", "C", "O")} | {"I": y[a["I"][m[a["I"]].all(1)]].astype("<i4")}
