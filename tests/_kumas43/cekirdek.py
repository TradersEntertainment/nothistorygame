"""KUMAŞ 43 çekirdeği: poz dökümünü (poz_dok.gd) okur, köşeleri derilendirir, katmanlı (A-tamponlu) çizer.
Yazılım çizicisi numba ile: her pikselde ışının deldiği bütün yüzler derinlik sırasıyla elde edilir; görünen yüzün altındaki
kumaşı "ters geçip geçmediği" buradan ölçülür (olc.py)."""
import json
import os
import numpy as np
from numba import njit, prange

BACAK = ("Thigh", "Calf", "Foot", "Toe")
KOL = ("Clavicle", "Upperarm", "Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc")


class Model:
    def __init__(self, dizin, ad):
        self.ad = ad
        yol = os.path.join(dizin, ad)
        j = json.load(open(yol + ".json"))
        self.kemik = j["kemik"]
        self.kare = [(a, int(i)) for a, i in j["kare"]]
        self.olcek = float(j["olcek"])
        nb = len(self.kemik)
        ham = open(yol + ".ag", "rb").read()
        o = 0
        V, N, UV, C, J, W, F, agi = [], [], [], [], [], [], [], []
        self.parca = []
        taban = 0

        def al(n, t):
            nonlocal o
            d = np.frombuffer(ham, t, n, o)
            o += n * 4
            return d
        for k, a in enumerate(j["aglar"]):
            n = a["v"]
            v = al(n * 3, "<f4").reshape(-1, 3)
            nr = al(n * 3, "<f4").reshape(-1, 3)
            uv = al(n * 2, "<f4").reshape(-1, 2)
            cl = al(a["cl"], "<f4").reshape(-1, 4) if a["cl"] else np.ones((n, 4), "f4")
            bp = a["bpv"]
            bo = al(n * bp, "<i4").reshape(-1, bp)
            we = al(n * bp, "<f4").reshape(-1, bp)
            ix = al(a["ix"], "<i4").reshape(-1, 3)
            V.append(v); N.append(nr); UV.append(uv); C.append(cl); J.append(bo[:, :4]); W.append(we[:, :4])
            F.append(ix[:, ::-1] + taban)          # Godot'da ön yüz saat yönünde: burada normal = (b-a)x(c-a) dışa baksın
            agi.append(np.full(len(ix), k))
            self.parca.append(dict(ad=a["ad"], v0=taban, n=n, kaynak=a["kaynak_v"]))
            taban += n
        self.V = np.concatenate(V).astype(np.float64)
        self.N = np.concatenate(N).astype(np.float64)
        self.UV = np.concatenate(UV)
        self.C = np.concatenate(C)
        self.J = np.concatenate(J).astype(np.int32)
        self.W = np.concatenate(W).astype(np.float64)
        self.F = np.concatenate(F).astype(np.int32)
        self.ag = np.concatenate(agi)
        self.W /= np.maximum(self.W.sum(1, keepdims=True), 1e-9)
        p = np.fromfile(yol + ".poz", "<f4").reshape(len(self.kare), nb + 1, 3, 4).astype(np.float64)
        self.kok = p[:, 0]
        self.M = p[:, 1:]
        # iskelet uzayı -> kişi uzayı (metre)
        K = np.zeros((len(p), 4, 4)); K[:, :3] = self.kok; K[:, 3, 3] = 1
        M4 = np.zeros((len(p), nb, 4, 4)); M4[:, :, :3] = self.M; M4[:, :, 3, 3] = 1
        self.MW = np.einsum("fij,fbjk->fbik", K, M4)[:, :, :3]
        self.nb = nb
        self.bacak = np.array([any(q in n for q in BACAK) for n in self.kemik])
        self.kol = np.array([any(q in n for q in KOL) for n in self.kemik])

    def yogun(self):
        """köşe × bağ ağırlık matrisi"""
        Y = np.zeros((len(self.V), self.nb))
        for k in range(self.J.shape[1]):
            np.add.at(Y, (np.arange(len(self.V)), self.J[:, k]), self.W[:, k])
        return Y


@njit(parallel=True, cache=True, fastmath=True)
def deri(V, J, W, M):
    """M: (nb,3,4) -> köşeler"""
    n = V.shape[0]
    P = np.empty((n, 3))
    for i in prange(n):
        x = y = z = 0.0
        for k in range(J.shape[1]):
            w = W[i, k]
            if w <= 0.0:
                continue
            m = M[J[i, k]]
            x += w * (m[0, 0] * V[i, 0] + m[0, 1] * V[i, 1] + m[0, 2] * V[i, 2] + m[0, 3])
            y += w * (m[1, 0] * V[i, 0] + m[1, 1] * V[i, 1] + m[1, 2] * V[i, 2] + m[1, 3])
            z += w * (m[2, 0] * V[i, 0] + m[2, 1] * V[i, 1] + m[2, 2] * V[i, 2] + m[2, 3])
        P[i, 0] = x; P[i, 1] = y; P[i, 2] = z
    return P


def bakis(yon_derece, egim_derece=12.0):
    """Kamera: kişinin çevresinde yön (0 = önden, +Z), hafif yukarıdan. Döner: sağ, yukarı, içeri (bakış yönü)"""
    a, e = np.radians(yon_derece), np.radians(egim_derece)
    goz = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])      # kişiden kameraya
    ic = -goz
    sag = np.cross(ic, [0, 1.0, 0]); sag /= np.linalg.norm(sag)
    yuk = np.cross(sag, ic)
    return np.stack([sag, yuk, ic])


@njit(cache=True, fastmath=True)
def _say(X, F, x0, y0, s, W, H, sayi):
    for t in range(F.shape[0]):
        a, b, c = F[t]
        ax = (X[a, 0] - x0) * s; ay = (X[a, 1] - y0) * s
        bx = (X[b, 0] - x0) * s; by = (X[b, 1] - y0) * s
        cx = (X[c, 0] - x0) * s; cy = (X[c, 1] - y0) * s
        al = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(al) < 1e-9:
            continue
        mx = max(0, int(np.ceil(min(ax, bx, cx) - 0.5))); Mx = min(W - 1, int(np.floor(max(ax, bx, cx) - 0.5)))
        my = max(0, int(np.ceil(min(ay, by, cy) - 0.5))); My = min(H - 1, int(np.floor(max(ay, by, cy) - 0.5)))
        for j in range(my, My + 1):
            py = j + 0.5
            for i in range(mx, Mx + 1):
                px = i + 0.5
                w1 = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / al
                w2 = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / al
                if w1 >= 0 and w2 >= 0 and w1 + w2 <= 1:
                    sayi[j * W + i + 1] += 1


@njit(cache=True, fastmath=True)
def _doldur(X, F, x0, y0, s, W, H, bas, dol, fz, ft, fb):
    for t in range(F.shape[0]):
        a, b, c = F[t]
        ax = (X[a, 0] - x0) * s; ay = (X[a, 1] - y0) * s
        bx = (X[b, 0] - x0) * s; by = (X[b, 1] - y0) * s
        cx = (X[c, 0] - x0) * s; cy = (X[c, 1] - y0) * s
        al = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(al) < 1e-9:
            continue
        mx = max(0, int(np.ceil(min(ax, bx, cx) - 0.5))); Mx = min(W - 1, int(np.floor(max(ax, bx, cx) - 0.5)))
        my = max(0, int(np.ceil(min(ay, by, cy) - 0.5))); My = min(H - 1, int(np.floor(max(ay, by, cy) - 0.5)))
        for j in range(my, My + 1):
            py = j + 0.5
            for i in range(mx, Mx + 1):
                px = i + 0.5
                w1 = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / al
                w2 = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / al
                if w1 >= 0 and w2 >= 0 and w1 + w2 <= 1:
                    p = j * W + i
                    k = bas[p] + dol[p]
                    z = X[a, 2] * (1 - w1 - w2) + X[b, 2] * w1 + X[c, 2] * w2
                    # derinliğe göre sokarak sırala
                    q = k
                    while q > bas[p] and fz[q - 1] > z:
                        fz[q] = fz[q - 1]; ft[q] = ft[q - 1]; fb[q, 0] = fb[q - 1, 0]; fb[q, 1] = fb[q - 1, 1]
                        q -= 1
                    fz[q] = z; ft[q] = t; fb[q, 0] = w1; fb[q, 1] = w2
                    dol[p] += 1


@njit(cache=True, fastmath=True)
def katmanlar(X, F, x0, y0, s, W, H):
    """X: kamera uzayında köşeler (sağ, yukarı, derinlik). Döner: piksel başları, derinlik, üçgen, ağırlık merkezi."""
    sayi = np.zeros(W * H + 1, np.int64)
    _say(X, F, x0, y0, s, W, H, sayi)
    bas = np.cumsum(sayi)
    n = bas[-1]
    fz = np.empty(n); ft = np.empty(n, np.int32); fb = np.empty((n, 2))
    dol = np.zeros(W * H, np.int32)
    _doldur(X, F, x0, y0, s, W, H, bas, dol, fz, ft, fb)
    return bas, fz, ft, fb


def ciz(m, P, yon, egim=8.0, s=420.0, doku=None, W=None, H=None, x0=None, y0=None, boya=None, tri=None, geri=None, zemin=False):
    """Hızlı dokulu kare (denetim için): en yakın yüz, tel ışık. boya: üçgen başına rgb (0-255) ya da None
    geri: köşe başına derinlik payı (o kare için, olc.geri_kare); zemin: y < 0 olan yer zemindir"""
    B = bakis(yon, egim)
    X = P @ B.T
    Y = P[:, 1]
    if geri is not None:
        X[:, 2] += geri; Y = Y - geri * np.sin(np.radians(egim))
    F = m.F if tri is None else m.F[tri]
    if x0 is None:
        x0, y0 = X[:, 0].min() - .04, X[:, 1].min() - .04
        W = int((X[:, 0].max() + .04 - x0) * s); H = int((X[:, 1].max() + .04 - y0) * s)
    bas, fz, ft, fb = katmanlar(X, F, x0, y0, s, W, H)
    im = np.full((W * H, 3), 200.0)
    dolu = np.nonzero(np.diff(bas) > 0)[0]
    k = bas[dolu].copy()
    while True:         # zeminin altında kalan yüzü zemin örter: üstteki ilk yüz görünür
        t = ft[k]; b = fb[k]
        w = np.stack([1 - b.sum(1), b[:, 0], b[:, 1]], 1)
        alt = (w * Y[F[t]]).sum(1) < 0 if zemin else np.zeros(len(t), bool)
        ile = alt & (k + 1 < bas[dolu + 1])
        if not ile.any():
            break
        k[ile] += 1
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    isik = 0.62 + 0.38 * np.abs(n[t] @ (-B[2]))
    if doku is not None:
        uv = np.einsum("nk,nkd->nd", w, m.UV[F[t]])
        h, g = doku.shape[:2]
        rgb = doku[(np.mod(uv[:, 1], 1) * (h - 1)).astype(int), (np.mod(uv[:, 0], 1) * (g - 1)).astype(int)].astype(float)
        rgb = rgb * np.clip(np.einsum("nk,nkd->nd", w, m.C[F[t]][:, :, :3]), 0, 1)
    else:
        rgb = np.full((len(t), 3), 170.0)
    if boya is not None:
        bo = boya[t]
        var = bo[:, 0] >= 0
        rgb[var] = bo[var]
    im[dolu] = np.clip(rgb * isik[:, None] * 1.15, 0, 255)
    im[dolu[alt]] = (178, 172, 160)
    return im.reshape(H, W, 3)[::-1].astype(np.uint8), (x0, y0, W, H)


YERINE = {"halil": "halil2"}      # g_deri_esleme.gd YERINE: oyunda bu ad öbür modelle giyinir


def doku_oku(kok, ad):
    import sys, io
    sys.path.insert(0, os.path.join(kok, "tools/model"))
    from glb import oku
    from PIL import Image
    ad = YERINE.get(ad, ad)
    j, b = oku(os.path.join(kok, "assets/models/g/kadro", ad + ".glb"))
    i = j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    bv = j["bufferViews"][j["images"][j["textures"][i]["source"]]["bufferView"]]
    o = bv.get("byteOffset", 0)
    return np.asarray(Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]]))).convert("RGB"))
