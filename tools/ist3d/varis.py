# varis.py — kemerin ucu (ATILIM_P6 md. 3): kapının dışında, köprü ile oyunun siper hattı arasında kıvrılan yol, iki ağaç, beş çadır.
#  Çadırlar P11'in, ağaçlar P9'un modelidir (komşu teslimleri <kök>/p11, <kök>/p9); kitin tek malzemesine çevrilir: ışık sokakla aynı, tek çizim.
#  Yaprak: P9'un saydam yaprak kartının ortası, gök/yer payı ve dışa eğik normali alınır, her karta birkaç yaprak öbeği oturur (kitte saydamlık yok).
#  Çarpışma: scripts/world/ist/ist3d_halk.gd `DIS` (aynı yerler). Oyuncu buraya yürüyebilir.
import os
import numpy as np
import glb
from i3d import birlestir

X = np.array([-40, -24, -12, -6, 0, 6, 12, 24, 40.])                                    # arazi kotu (bölüm çerçevesi; IstGeo.h, tests/_tmp/dis_yokla ile okundu)
Z = np.arange(52, 109, 8.)
H = np.array([[-3.70, -3.43, -3.43, -3.43, -3.43, -3.43, -3.43, -3.43, -3.14], [-3.70, -3.68, -3.43, -3.43, -3.43, -3.43, -3.43, -3.43, -3.29], [-3.70, -3.60, -3.46, -3.45, -3.45, -3.45, -3.44, -3.42, -3.22],
              [-3.88, -3.74, -3.64, -3.60, -3.56, -3.52, -3.48, -3.41, -3.33], [-3.75, -3.61, -3.51, -3.47, -3.43, -3.39, -3.35, -3.28, -3.21], [-3.62, -3.48, -3.38, -3.34, -3.30, -3.26, -3.22, -3.16, -3.09],
              [-3.49, -3.35, -3.26, -3.22, -3.18, -3.14, -3.10, -3.04, -2.98], [-3.37, -3.23, -3.14, -3.10, -3.06, -3.02, -2.99, -2.93, -2.87]])
GUNES = np.array([.532, .719, -.446])                                                  # gunduz_duman güneşine doğru
# (tür, çeşit, x, z, dönüş°, çap/boy m, yükseklik çarpanı, bez paleti)
CADIR = [("koni", 0, -2.9, 77.0, 195, 4.9, 1.05, 67), ("buyuk", 0, 4.6, 88.5, 172, 9.6, 1.05, 66), ("can", 0, 11.0, 80.5, 215, 5.2, 1.0, 68), ("koni", 2, -7.4, 91.0, 170, 4.7, 1.10, 66), ("can", 1, -1.6, 99.0, 185, 5.4, 1.05, 67)]
CIT, CIT_Z = ((-11.0, -1.3), (3.1, 15.5)), 104.0
# (tür, çeşit, x, z, dönüş°, boy m, palet)
AGAC = [("dut", "a", 6.6, 63.5, 40, 8.2, 64), ("servi", "a", -4.3, 69.5, 0, 9.4, 65), ("servi", "b", -5.6, 72.0, 120, 7.6, 65)]


def kot(x, z):
    x, z = np.clip(np.asarray(x, float), X[0], X[-1]), np.clip(np.asarray(z, float), Z[0], Z[-1] - 1e-6)
    i, j = np.clip(np.searchsorted(X, x, "right") - 1, 0, len(X) - 2), np.clip(np.searchsorted(Z, z, "right") - 1, 0, len(Z) - 2)
    u, v = (x - X[i]) / (X[i + 1] - X[i]), (z - Z[j]) / (Z[j + 1] - Z[j])
    return (H[j, i] * (1 - u) + H[j, i + 1] * u) * (1 - v) + (H[j + 1, i] * (1 - u) + H[j + 1, i + 1] * u) * v


def _sar(P, N, I):
    """kitin sarımı: ön yüz saat yönü (çapraz çarpım normale ters)"""
    y = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); t = np.einsum("ij,ij->i", y, N[I].mean(1)) > 0
    I = I.copy(); I[t] = I[t][:, ::-1]; return I


def _ag(P, N, UV, C, O, I):
    return {"P": P.astype("<f4"), "N": N.astype("<f4"), "UV": UV.astype("<f4"), "UV2": None, "C": np.clip(C, 0, 255).astype(np.uint8), "O": np.asarray(O).astype("<f4"), "I": I.astype("<i4")}


def _don(P, d):
    t = np.radians(d); return np.stack([P[:, 0] * np.cos(t) + P[:, 2] * np.sin(t), P[:, 1], -P[:, 0] * np.sin(t) + P[:, 2] * np.cos(t)], 1)


def cadir(M, tur, no, x, z, don, cap, yk, pal, zar):
    q = M["orta_%s_%d" % (tur, no)]; P = q["POSITION"].astype(float).copy(); N = q["NORMAL"].astype(float); k = cap / np.ptp(P[:, 0]); dk = k * (.80 if tur == "buyuk" else 1.0)
    P *= [k, yk, dk]; N = N / [k, yk, dk]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); boy = P[:, 1].max()
    bez = q["COLOR_0"][:, 3] > .5; ton = q["COLOR_0"][:, :3].mean(1) * 2
    W = _don(P, don) + [x, 0, z]; W[:, 1] += kot(W[:, 0], W[:, 2]) - .1; N = _don(N, don); I = _sar(W, N, q["I"])
    g, y = q["TEXCOORD_1"].T; arka = q["TEXCOORD_2"][:, 0]
    et = np.clip(1 - P[:, 1] / .9, 0, 1)                                                # etek çamurlu
    O = np.where(bez, 22 | (pal << 5), 14 | (18 << 5)); U = np.stack([np.arctan2(P[:, 0], P[:, 2]) * 1.2, P[:, 1]], 1) * .5
    C = np.stack([g * 255 * .85, y * 255 * .8, np.where(bez, 26 + 95 * et ** 1.5, 60), 128 * np.clip(ton, .6, 1.1) + zar.normal(0, 9)], 1)
    D = _ag(W, N, U, C, O, I)
    ic = bez[I].all(1); Ci = C.copy(); Ci[:, 0] = arka * 255 * .16; Ci[:, 1] = 18; Ci[:, 2] = 130            # bezin içi: karanlık oda
    return [D, _ag(W, -N, U, Ci, O, I[ic][:, ::-1])], (x, z, cap * .5, boy)


def agac(M, B, tur, c, x, z, don, boy, pal, zar):
    q = M["%s_%s_k0" % (tur, c)]; P = q["POSITION"].astype(float); k = boy / P[:, 1].max(); P = P * k; N = q["NORMAL"].astype(float); I = q["I"]
    uv2 = q["TEXCOORD_1"] * q["olcek"] * k; yap = np.hypot(*uv2.T) > 1e-3; f = yap[I].all(1)
    al = B[(np.mod(q["TEXCOORD_0"][:, 1], 1) * B.shape[0]).astype(int) % B.shape[0], (np.mod(q["TEXCOORD_0"][:, 0], 1) * B.shape[1]).astype(int) % B.shape[1]]
    yer = float(kot(x, z)); L = []; g = np.array([x, yer, z])
    Ik = I[~f]; u = np.unique(Ik); m = np.zeros(len(P), int); m[u] = np.arange(len(u)); Ik = m[Ik]                # kabuk
    Pk, Nk = _don(P[u], don) + g, _don(N[u], don); Ck = q["COLOR_0"][u] * 255
    L.append(_ag(Pk, Nk, np.stack([Pk[:, 0] + Pk[:, 2], Pk[:, 1]], 1) * .6, np.stack([Ck[:, 0] * .8, Ck[:, 1], np.full(len(u), 70.), np.full(len(u), 120.)], 1), np.full(len(u), 15 | (18 << 5)), _sar(Pk, Nk, Ik)))
    y = np.unique(I[f]); A = np.round(P[y] / .01).astype(int); _, i = np.unique(A, axis=0, return_index=True); y = y[i]           # kart ortaları
    if tur == "servi":
        y = y[zar.permutation(len(y))[:1000]]
    h = np.abs(uv2[y]).max(1); K_ = 2 if tur != "servi" else 1; r = np.repeat(np.arange(len(y)), K_); n = len(r)
    o = zar.normal(0, .42, (n, 3)) * np.repeat(h, K_)[:, None] * ([1, .8, 1] if tur != "servi" else [.7, 1.3, .7]); mr = _don(P[y][r] + o, don) + g
    Ny = _don(N[y][r], don); Ny = Ny + zar.normal(0, .38, (n, 3)); Ny /= np.linalg.norm(Ny, axis=1, keepdims=True)
    bak = np.where(zar.random(n)[:, None] < .6, Ny, zar.normal(0, 1, (n, 3))); bak /= np.linalg.norm(bak, axis=1, keepdims=True)        # öbeğin duruşu; ışığı yine dış normal alır
    e = np.cross(bak, zar.normal(0, 1, (n, 3))); e /= np.linalg.norm(e, axis=1, keepdims=True); w = np.cross(bak, e); s = np.repeat(h, K_) * zar.uniform(.55, .95, n) * (1.0 if tur != "servi" else 1.7)
    if tur == "servi":
        e = np.array([0, 1., 0]) + zar.normal(0, .22, (n, 3)); e /= np.linalg.norm(e, axis=1, keepdims=True); w = np.cross(bak, e); w /= np.maximum(np.linalg.norm(w, axis=1, keepdims=True), 1e-6)
    aci = np.radians([90, 5, 275, 170]); yr = np.array([1.1, .68, 1.0, .72])                 # dört köşeli sivri yaprak öbeği
    R = yr[None] * zar.uniform(.70, 1.25, (n, 4)); V = mr[:, None] + (R * np.sin(aci))[..., None] * (e * s[:, None])[:, None] + (R * np.cos(aci))[..., None] * (w * s[:, None] * (.75 if tur != "servi" else .55))[:, None]
    P6 = V.reshape(-1, 3); N6 = np.repeat(Ny, 4, 0); t = np.array([[0, 1, 2], [0, 2, 3]]); I6 = (np.arange(n)[:, None, None] * 4 + t).reshape(-1, 3)
    Cy = q["COLOR_0"][y][r] * 255; C6 = np.stack([Cy[:, 0] * .9, Cy[:, 1] * .9, np.full(n, 20.), 128 + zar.normal(0, 26, n)], 1)
    U6 = zar.random((n, 2))[:, None] + np.stack([np.cos(aci), np.sin(aci)], 1) * .12
    on = _ag(P6, N6, U6.reshape(-1, 2), np.repeat(C6, 4, 0), np.full(n * 4, 20 | (pal << 5)), I6)
    # tek yüzlü öbek: kart kameraya arkasını dönse de görünür (iki sarım, aynı köşeler)
    on["I"] = np.concatenate([on["I"], on["I"][:, ::-1]]); L.append(on)
    return L, (x, z, .28 if tur != "servi" else .2, boy)


def golge(x, z, r, boy, zar, uz=.62):
    """gölge haritası 45 m'de biter: güneşin ters yanına uzanan koyu toprak (yerden 4 cm)"""
    d = -GUNES[[0, 2]]; d /= np.linalg.norm(d); w = np.array([-d[1], d[0]]); L_ = boy * .97 * uz; n = 22; a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    b = 1 + .10 * np.sin(3 * a + zar.random() * 6) + .06 * np.sin(7 * a + zar.random() * 6); P, C = [], []
    for k, ko in ((0., 1.), (.62, 1.), (1., 0.)):
        for i in range(n if k else 1):
            q = np.array([x, z]) + d * (L_ * .5 + np.cos(a[i]) * k * b[i] * (r + L_ * .5)) + w * np.sin(a[i]) * k * b[i] * r * 1.05
            P.append([q[0], kot(q[0], q[1]) + .045, q[1]]); C.append([70 + 130 * (1 - ko), 40, 120 * ko + 20, 110])
    I = [(0, 1 + (i + 1) % n, 1 + i) for i in range(n)] + [t for i in range(n) for t in ((1 + i, 1 + (i + 1) % n, 1 + n + i), (1 + (i + 1) % n, 1 + n + (i + 1) % n, 1 + n + i))]
    P = np.array(P); N = np.tile([0, 1., 0], (len(P), 1)); return _ag(P, N, P[:, [0, 2]] * .4, np.array(C), np.full(len(P), 18 | (43 << 5)), _sar(P, N, np.array(I)))


def yol(zar):
    """köprüden çadırların arasına kıvrılan, teker izli toprak yol"""
    z = np.arange(50.5, 107.6, 1.0); x = .8 + 2.6 * np.sin((z - 50.5) / 11.5) * np.clip((z - 50.5) / 14, 0, 1) + .05 * (z - 50.5)
    m = np.stack([x, z], 1); t = np.gradient(m, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); w = np.stack([-t[:, 1], t[:, 0]], 1)
    S = np.array([-1.9, -1.35, -.95, -.62, -.25, .25, .62, .95, 1.35, 1.9]); IZ = np.array([0, .3, 1, .75, .25, .25, .75, 1, .3, 0]); P, C, O = [], [], []
    for i in range(len(z)):
        for s, iz in zip(S, IZ):
            q = m[i] + w[i] * s * (1 + .10 * np.sin(z[i] * .9 + s) * (abs(s) > 1.2)); k = abs(s) > 1.8
            P.append([q[0], kot(q[0], q[1]) + (.010 if k else .055 - .030 * iz), q[1]]); C.append([225 - 45 * iz, 60, 30 + 70 * iz, 118 - 14 * iz + zar.normal(0, 5)])
    P = np.array(P); n = len(S); I = [t_ for i in range(len(z) - 1) for j in range(n - 1) for t_ in ((i * n + j, i * n + j + 1, (i + 1) * n + j), (i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j))]
    I = np.array(I); y = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); y[y[:, 1] < 0] *= -1; N = np.zeros_like(P)
    for i in range(3):
        np.add.at(N, I[:, i], y)
    N /= np.linalg.norm(N, axis=1, keepdims=True); return _ag(P, N, P[:, [0, 2]] * .4, np.array(C), np.full(len(P), 18 | (15 << 5)), _sar(P, N, I))


def cit(zar):
    """çadırların ardında sivri kazık çit (IstOrdugah'ınki güneşte gök kadar açık okunuyordu); yolun geçtiği yer açık"""
    P, N, C, I = [], [], [], []

    def cubuk(a, b, r, uc, ton):
        d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [.3, .1, 1.]); u /= np.linalg.norm(u); v = np.cross(d, u); o = sum(len(p) for p in P); t = np.linspace(0, 2 * np.pi, 6, endpoint=False)
        n = np.cos(t)[:, None] * u + np.sin(t)[:, None] * v; H = [a + n * r, b + n * r * .85]; P.append(np.concatenate(H + [[b + d * uc]])); N.append(np.concatenate([n, n, [d]]))
        C.append(np.tile([165, 60, 55, ton], (13, 1))); I.extend(t_ for i in range(6) for t_ in ((o + i, o + (i + 1) % 6, o + 6 + i), (o + (i + 1) % 6, o + 6 + (i + 1) % 6, o + 6 + i), (o + 6 + i, o + 6 + (i + 1) % 6, o + 12)))
    for x0, x1 in CIT:
        x = x0; uc = []
        while x < x1:
            z = CIT_Z + .02 * x + zar.normal(0, .05); y = float(kot(x, z)); h = zar.uniform(1.55, 2.0); a = np.array([x, y - .15, z]); b = a + [zar.normal(0, .07), h + .15, zar.normal(0, .06)]
            cubuk(a, b, zar.uniform(.045, .065), .16, 105 + zar.normal(0, 16)); uc.append(a * .45 + b * .55); x += zar.uniform(.17, .27)
        for i in range(0, len(uc) - 9, 9):
            cubuk(uc[i] + [0, 0, -.07], uc[i + 9] + [0, 0, -.07], .032, .02, 95)
    P, N, C, I = np.concatenate(P), np.concatenate(N), np.concatenate(C), np.array(I); return _ag(P, N, np.stack([P[:, 0], P[:, 1]], 1) * .7, C, np.full(len(P), 14 | (43 << 5)), _sar(P, N, I))


def kur(kok):
    """→ kit ağlarının listesi (dünya yerinde) ya da komşu teslim yoksa []"""
    p11, p9 = f"{kok}/p11/devir/ist3d/p11/cikti", f"{kok}/p9/devir/ist3d/p9/cikti"
    if not (os.path.isdir(p11) and os.path.isdir(p9)):
        print("UYARI varış: P9/P11 teslimi yok, kemerin ucu boş"); return []
    from PIL import Image
    B = np.asarray(Image.open(p9 + "/bitki_nrm.png"))[..., 3]; zar = np.random.default_rng(1453); L = [yol(zar), cit(zar)]; yerler = []
    for t in CADIR:
        a, y = cadir(glb.oku(f"{p11}/cadir_{t[0]}.glb"), *t, zar); L += a + [golge(*y, zar)]; yerler.append(y)
    for t in AGAC:
        a, y = agac(glb.oku(f"{p9}/{t[0]}.glb"), B, *t, zar); L += a + [golge(y[0], y[1], 2.6 if t[0] == "dut" else 1.0, y[3], zar, .9)]; yerler.append(y)
    print("  varış: %d üçgen · yerler %s" % (sum(len(a["I"]) for a in L), [tuple(round(float(v), 2) for v in (y[0], kot(y[0], y[1]), y[1], y[2])) for y in yerler]))
    return L
