# cuval.py — ağzı iple bağlı, yere yatmış çuval (P6). P5'in boş ağızlı yığın çuvalı her uzaklıktan "hamur" gibi okunuyordu (GOZ/kör tur notları); hedef resimdeki bağlı
# çuvalın biçimi: armut gövde, boğazda pile, iki tur ip, açılan ağız. Yerleri, dönüşleri, tozu P5'in dizimindendir. Birim m; y 0 = yer; boğaz +z'ye bakar.
import numpy as np

KAT, YAMA_, IP = 22.0 + 32 * 63, 22.0 + 32 * 62, 22.0 + 32 * 43                                             # kumaş katmanı × palet (bez: kerpic_1, ip: kumas_3)
# (yarıçap, eksen boyu): dip → boğaz → ağız
YAN = np.array([(0, 0), (.115, .004), (.190, .024), (.225, .075), (.236, .16), (.238, .27), (.236, .38), (.222, .47), (.180, .545), (.120, .595), (.070, .625), (.050, .647), (.051, .663), (.080, .692), (.112, .720), (.130, .742)], float)
BOG = .647                                                                           # ipin yeri


def _egri(n):
    t = np.linspace(0, len(YAN) - 1, n)
    i = np.clip(t.astype(int), 0, len(YAN) - 2)
    f = (t - i)[:, None]
    p = lambda k: YAN[np.clip(k, 0, len(YAN) - 1)]
    a, b, c, d = p(i - 1), p(i), p(i + 1), p(i + 2)
    return np.maximum(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3), 0)


def _normal(P, I):
    f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]])
    N = np.zeros_like(P)
    for k in range(3):
        np.add.at(N, I[:, k], f)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def _kafes(P, kapali=True):
    """P: (halka, dilim + 1, 3); son sütun ilkinin üstünde (UV dikişi)"""
    h, d = P.shape[:2]
    i = np.arange(h * d).reshape(h, d)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    return np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, e], 1)])


def _kapat(N, h, d):                                                               # dikişte normal iki yandan ortalanır
    N = N.reshape(h, d, 3).copy()
    m = N[:, 0] + N[:, -1]
    m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    N[:, 0] = N[:, -1] = m
    return N.reshape(-1, 3)


def _yatir(P, boy, egim):
    """dik çuval → yatık; altı yere oturur, yanlara yayılır. boy: ölçek"""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    q = np.stack([x, -z, y - 0.36], -1)                                             # eksen +z
    s, c = np.sin(egim), np.cos(egim)
    q = np.stack([q[..., 0], q[..., 1] * c - q[..., 2] * s, q[..., 1] * s + q[..., 2] * c], -1)      # boğaz yere doğru
    q[..., 1] *= 0.80                                                                # dolgu kendi ağırlığıyla basık
    yk = q[..., 1] + 0.125                                                           # gövdenin alt çeyreği yerin altında kalırdı: ezilir
    e = 0.055
    alt = np.where(yk < e, e * np.exp(np.clip((yk - e) / e, -30, 0)), yk) - 0.012
    yay = 1.0 + 0.20 * np.clip(1.0 - yk / 0.16, 0, 1.4)
    return np.stack([q[..., 0] * yay, alt, q[..., 2] * (1 + 0.05 * (yay - 1))], -1) * boy


def cuval(tohum, boy=1.0, egim=0.16, kaba=False):
    z = np.random.default_rng(tohum)
    nh, nd = (8, 10) if kaba else (34, 46)
    pr = _egri(nh)
    t = np.linspace(0, 2 * np.pi, nd + 1)
    f = z.random(8) * 6.283
    R = np.repeat(pr[:, :1], nd + 1, 1)
    Y = np.repeat(pr[:, 1:], nd + 1, 1)
    bog = np.exp(-((Y - BOG) / .13) ** 2) * (Y > .3)                               # pile boğazda en derin
    pil = 0.55 * np.cos(9 * t + f[0]) + 0.45 * np.cos(14 * t + f[1]) + 0.25 * np.cos(5 * t + f[2])
    dol = np.sin(2 * t + f[3] + Y * 7) * .042 + np.sin(3 * t + f[4] - Y * 11) * .030 + np.sin(5 * t + f[5] + Y * 23) * .016      # dolgunun yumruları
    kir_ = np.sin(Y * 46 + 1.2 * np.sin(t + f[6]) + f[7]) * .022 * np.exp(-((Y - .36) / .20) ** 2)      # enine kırışık
    dik = np.exp(-((np.angle(np.exp(1j * (t - 1.9)))) / .05) ** 2) * .035 * (Y < .60)    # yan dikişin sırtı
    kose = np.abs(np.cos(t - 1.9)) ** 14 * .34 * np.exp(-((Y - .035) / .045) ** 2)      # dikişli dibin iki köşesi
    # gövdede boğazdan dibe inen gevşek kumaş katları, yatınca çöken yan (ara 10: "pürüzsüz balon, kil gibi")
    kat_ = sum(g_ * np.exp(-((np.angle(np.exp(1j * (t - a_ - b_ * (Y - .3))))) / e_) ** 2) for a_, b_, e_, g_ in zip(z.uniform(0, 6.283, 9), z.uniform(-1.6, 1.6, 9), z.uniform(.09, .20, 9), z.choice([-1, 1], 9) * z.uniform(.030, .062, 9))) * np.clip((Y - .06) / .12, 0, 1)
    cok = -.075 * np.exp(-((np.angle(np.exp(1j * (t - f[4])))) / .55) ** 2 - ((Y - .30) / .10) ** 2) - .06 * np.exp(-((np.angle(np.exp(1j * (t - f[5])))) / .45) ** 2 - ((Y - .42) / .07) ** 2)
    kir_ = kir_ + kat_ + cok
    if kaba:
        pil, kir_, dik, kose = 0 * pil, 0 * kir_, 0 * dik, 0 * kose
    R = R * (1 + .16 * bog * pil + dol + kir_ + dik + kose)
    P = np.stack([R * np.cos(t), Y, R * np.sin(t)], -1)
    P = _yatir(P, boy, egim)
    I = _kafes(P)
    n = _kapat(_normal(P.reshape(-1, 3), I), nh, nd + 1)
    m = P.reshape(-1, 3)
    if (n * (m - m.mean(0))).sum(1).mean() < 0:
        I, n = I[:, ::-1], -n
    yol = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))])
    UV = np.stack([np.repeat((t * .235)[None], nh, 0), np.repeat(yol[:, None], nd + 1, 1)], -1).reshape(-1, 2) * boy / 2
    # açıklık: yere yakın yan, boğaz çevresi ve pile dibi göğü az görür
    ao = np.clip(.35 + m[:, 1] / (.09 * boy), 0, 1) * (1 - .45 * (np.exp(-((Y - BOG) / .035) ** 2)).ravel()) * (1 - .22 * np.clip(-bog * pil, 0, 1)).ravel()
    kir = 40 + 105 * np.clip(1 - m[:, 1] / (.10 * boy), 0, 1) + 40 * (np.abs(np.sin(3 * t + f[3]))[None] * np.exp(-((Y - .15) / .1) ** 2)).ravel()
    kv = np.clip(kir_ + dik, -.07, .07).ravel() / .07 if not kaba else np.zeros(len(m)); tn = 108 + 66 * kv + 10 * np.sin(m[:, 0] * 31 + m[:, 2] * 17)      # kat sırtı açık, dibi koyu
    ao = ao * (1 + .30 * np.minimum(kv, 0)); L = [_ag(m, n, UV, I, ao, kir + 26 * np.clip(-kv, 0, 1), np.clip(tn, 30, 200), KAT)]
    if not kaba:                                                                     # dikilmiş yama + iri dikişler
        ya, yy = f[6] % 1.2 + .9, .30; ht = np.linspace(-1, 1, 9); U_, V_ = np.meshgrid(ht, ht); ta = ya + U_ * .30 + .03 * V_; ye = yy + V_ * .062 + .008 * U_
        def yuz(ta, ye, oy):                                                         # gövde yüzünde nokta (halka × dilim ızgarasından)
            s_ = np.interp(ye, pr[:, 1], np.arange(nh)); i_ = np.clip(s_.astype(int), 0, nh - 2); fi = s_ - i_; j_ = (ta % (2 * np.pi)) / (2 * np.pi) * nd; jj = np.clip(j_.astype(int), 0, nd - 1); fj = j_ - jj; G_, H_ = P, n.reshape(nh, nd + 1, 3)
            al = lambda X: ((1 - fi) * (1 - fj))[..., None] * X[i_, jj] + ((1 - fi) * fj)[..., None] * X[i_, jj + 1] + (fi * (1 - fj))[..., None] * X[i_ + 1, jj] + (fi * fj)[..., None] * X[i_ + 1, jj + 1]
            return al(G_) + oy * al(H_), al(H_)
        Yp, Yn = yuz(ta, ye, .004); Iy = _kafes(Yp); fy = np.cross(Yp.reshape(-1, 3)[Iy[:, 1]] - Yp.reshape(-1, 3)[Iy[:, 0]], Yp.reshape(-1, 3)[Iy[:, 2]] - Yp.reshape(-1, 3)[Iy[:, 0]])
        sar = np.sign((np.cross(m[I[:, 1]] - m[I[:, 0]], m[I[:, 2]] - m[I[:, 0]]) * n[I[:, 0]]).sum()); Iy = Iy if np.sign((fy * Yn.reshape(-1, 3)[Iy[:, 0]]).sum()) == sar else Iy[:, ::-1]
        Yn = Yn.reshape(-1, 3); Yn /= np.linalg.norm(Yn, axis=1, keepdims=True); ya_ao = np.clip(.35 + Yp.reshape(-1, 3)[:, 1] / (.09 * boy), 0, 1) * .95
        L.append(_ag(Yp.reshape(-1, 3), Yn, np.stack([V_.ravel() * .031, U_.ravel() * .035], 1) * boy, Iy, ya_ao, np.full(81, 70), 96, YAMA_))
        for e_ in np.linspace(-.9, .9, 7):                                            # dört kenarda çapraz dikiş
            for u0, v0, u1, v1 in ((e_, .86, e_ + .08, 1.16), (e_, -.86, e_ + .08, -1.16), (.88, e_, 1.12, e_ + .1), (-.88, e_, -1.12, e_ + .1)):
                k_ = np.linspace(0, 1, 4); tt, yt = ya + (u0 + (u1 - u0) * k_) * .30, yy + (v0 + (v1 - v0) * k_) * .062; e3, _ = yuz(tt, yt, .0065); v = np.linspace(0, 2 * np.pi, 5); d_ = np.gradient(e3, axis=0); d_ /= np.maximum(np.linalg.norm(d_, axis=1, keepdims=True), 1e-9)
                x_ = np.cross(d_, [.01, 1, 0]); x_ /= np.maximum(np.linalg.norm(x_, axis=1, keepdims=True), 1e-9); y_ = np.cross(x_, d_); L.append(_boru(e3[None] + .0032 * boy * (np.cos(v)[:, None, None] * x_[None] + np.sin(v)[:, None, None] * y_[None]), UV0=(k_ * .02, v * .002)))
    if not kaba:
        # ağzın içi: aynı halkalar ters yüz, 4 mm içeride
        b = slice(nh - 6, nh)
        Pi = P[b].copy()
        o = Pi.mean(1, keepdims=True)
        Pi = o + (Pi - o) * .93
        Pi[0] = o[1]                                                                 # boğaz kapalı: arkası görünmez
        Ii = _kafes(Pi)
        ni = -_kapat(_normal(Pi.reshape(-1, 3), Ii), 6, nd + 1)
        dis = n.reshape(nh, nd + 1, 3)[b].reshape(-1, 3)
        if (ni * dis).sum() > 0:
            ni, Ii = -ni, Ii
        yon = np.cross(Pi.reshape(-1, 3)[Ii[:, 1]] - Pi.reshape(-1, 3)[Ii[:, 0]], Pi.reshape(-1, 3)[Ii[:, 2]] - Pi.reshape(-1, 3)[Ii[:, 0]])
        a_ = np.cross(m[I[0, 1]] - m[I[0, 0]], m[I[0, 2]] - m[I[0, 0]]) @ n[I[0, 0]]                      # sarım: dış kabukla aynı kural
        if np.sign((yon * ni[Ii[:, 0]]).sum()) != np.sign(a_):
            Ii = Ii[:, ::-1]
        L.append(_ag(Pi.reshape(-1, 3), ni, UV.reshape(nh, nd + 1, 2)[b].reshape(-1, 2), Ii, np.full(len(ni), .45), np.full(len(ni), 90), 96, KAT))
        for h_, r_ in ((BOG - .011, .011), (BOG + .009, .011)):                                # iki tur ip
            u = np.linspace(0, 2 * np.pi, 17)
            v = np.linspace(0, 2 * np.pi, 6)
            rr = .055 + r_ * np.cos(v)[:, None]
            T = np.stack([rr * np.cos(u), h_ + r_ * np.sin(v)[:, None] + .003 * np.sin(u + h_ * 90), rr * np.sin(u)], -1)
            L.append(_boru(_yatir(T, boy, egim), UV0=(u * .055 * boy / 2, v * r_ * boy / 2)))
        for s_ in (1.0, 1.35):                                                       # ipin iki sarkan ucu
            k_ = np.linspace(0, 1, 7)
            ac = 1.35 * s_
            e_ = np.stack([(.058 + .035 * k_) * np.cos(ac + .4 * k_), .004 + BOG + .055 * k_ * (1.6 - s_), (.058 + .035 * k_) * np.sin(ac + .4 * k_)], -1)
            e_ = _yatir(e_, boy, egim)
            e_[:, 1] = np.maximum(e_[:, 1] - .10 * boy * k_ ** 2, .006)
            v = np.linspace(0, 2 * np.pi, 6)
            d_ = np.gradient(e_, axis=0); d_ /= np.linalg.norm(d_, axis=1, keepdims=True)
            x_ = np.cross(d_, [0, 1, .01]); x_ /= np.linalg.norm(x_, axis=1, keepdims=True); y_ = np.cross(x_, d_)
            T = e_[None] + .006 * boy * (np.cos(v)[:, None, None] * x_[None] + np.sin(v)[:, None, None] * y_[None])
            L.append(_boru(T, UV0=(k_ * .06, v * .003)))
    return L


def _boru(T, UV0):
    h, d = T.shape[:2]
    I = _kafes(T)
    P = T.reshape(-1, 3)
    n = _normal(P, I)
    o = np.repeat(T[:-1].mean(0)[None], h, 0).reshape(-1, 3)
    if (n * (P - o)).sum() < 0:
        n, I = -n, I[:, ::-1]
    N = n.reshape(h, d, 3); N[0] = N[-1] = N[0] + N[-1]; n = N.reshape(-1, 3); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    u, v = UV0
    UV = np.stack(np.broadcast_arrays(u[None], v[:, None]), -1).reshape(-1, 2)
    return _ag(P, n, UV, I, np.full(len(P), .8), np.full(len(P), 120), 60, IP)


def _ag(P, N, UV, I, ao, kir, ton, kat):
    ny = N[:, 1]
    C = np.stack([ao * (.5 + .5 * ny) * 255, ao * (.5 - .5 * ny) * 150 * np.clip(P[:, 1] / .05, .2, 1), kir, np.full(len(P), ton)], 1)
    return {"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": UV.astype("<f4"), "UV2": None, "C": np.clip(np.rint(C), 0, 255).astype(np.uint8), "O": np.full(len(P), kat, "<f4"), "I": I.astype("<i4")}


# yuva → [(tohum, ölçek, boğaz eğimi, x, z, dönüş°)]: P5'in parçasının oturduğu alanın içinde
YUVA = {"esya_cuval_a": [(3, .88, .13, .02, 0, 64)], "esya_cuval_b": [(5, .84, .13, -.02, 0, 100)], "esya_cuval_c": [(11, .80, .17, 0, .02, -40)]}      # 1,10 / 1,06 / 0,95 iken "aşırı iri" (tur U)


def cevre(P):
    """çuvalın yere değdiği çevre: (orta, yön → yarıçap)"""
    q = P[P[:, 1] < .07][:, [0, 2]]
    o = (q.min(0) + q.max(0)) / 2
    d = q - o
    ac, r = np.arctan2(d[:, 1], d[:, 0]), np.linalg.norm(d, axis=1)
    t = np.linspace(-np.pi, np.pi, 33)
    R = np.array([r[np.abs(np.angle(np.exp(1j * (ac - x)))) < .30].max(initial=.12) for x in t])
    return o, lambda a: np.interp(a, t, R)


def yer_golgesi(a, W, k):
    """P5'in zemine serili toz ağında (a; W: dünyadaki köşeler) eski çuvalın temas halkasını (katman 12, palet 43) siler, yumuşak temas payını (palet 34) yeni çuvalın çevresine
    göre yeniden yazar: altında tam, 13 cm dışında 0. k: çuvalın dünyadaki ağı"""
    o, R = cevre(k["P"] - np.array([0, k["P"][:, 1].min(), 0], "<f4"))
    d = W[:, [0, 2]] - o
    r = np.linalg.norm(d, axis=1)
    ka = a["O"].astype(int)
    yakin = r < .75
    I = a["I"]
    sil = ((ka == 12 + 32 * 43) & yakin)[I].all(1)
    C = a["C"].copy()
    q = (ka == 12 + 32 * 34) & yakin
    u = r[q] - R(np.arctan2(d[q, 1], d[q, 0]))
    C[q, 3] = np.clip(170 * (1 - np.clip((u + .02) / .15, 0, 1)) ** 1.6, 0, 255).astype(np.uint8)
    return {**a, "C": C, "I": I[~sil]}


def uret(ad, kademe):
    from i3d import birlestir, tasi
    L = []
    for no, boy, eg, x, z, d in YUVA[ad]:
        L += [tasi(q, (x, 0, z), d) for q in cuval(no, boy, eg, kademe != "k0")]
    a = birlestir(L)
    a["I"] = a["I"][:, ::-1].copy()                                                  # oyunun ön yüzü (P5 parçalarıyla aynı sarım)
    return a
