#!/usr/bin/env python3
"""yen_uzat.py <girdi.glb> <cikti.glb> --dilim za,zb [--son 0.62] [--genis 0.03]
Oyuncu kol modelinin (kol/iskeletli) dirsek uzantısını yeniden kurar (G38: kol uzanınca yende arkanın göründüğü delikler ve yarıklar).
Eski uzantı yenin ucundan bir parçanın ayna kopyalarıydı ama parça köşe seçilerek ayrılmış, üçgenler düzlemde kesilmemişti: her ek
yerinde dişli delikler; yenin yırtık ağzı da kopyalanınca 12 cm'de bir yarık kalmıştı.
Burada: ağ z = zb'de kesilir (el tarafı aynen kalır); temiz dilim (za..zb) iki düzlemde tam kesilir ve zb'den sonra ardışık
aynalanır. Aynalanan kenar halkası kendisiyle çakışır: ek yeri kapalı. Dilimin merkezi ve yarıçapı (z'ye göre ikinci derece uyum)
uzantıda sürekli çizgiye çekilir (--genis: metre başına genişleme), körük gibi dalgalanmaz. Ağırlık bütünüyle Kol kemiği. İskelet, doku,
animasyon ve el köşeleri değişmez."""
import sys, os, copy
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "model"))
import numpy as np
from glb import oku, acc, yaz, ekle


def arg(argv, ad, v):
    return type(v)(argv[argv.index(ad) + 1]) if ad in argv else v


def kes(A, F, z0, ust):
    """A: köşe × özellik (0:3 konum); z0 düzleminin altı (ust=False: z <= z0) ya da üstü kalır. Kesilen üçgen yeni köşelerle"""
    d = (A[:, 2] - z0) * (1 if ust else -1)
    ic = d >= 0
    n = ic[F].sum(1)
    out = [F[n == 3]]
    yeni, ek = {}, []

    def ara(a, b):
        k = (min(a, b), max(a, b))
        if k not in yeni:
            t = d[k[0]] / (d[k[0]] - d[k[1]])
            v = A[k[0]] + (A[k[1]] - A[k[0]]) * t
            v[2] = z0
            yeni[k] = len(A) + len(ek)
            ek.append(v)
        return yeni[k]

    ul = []
    for f in F[(n == 1) | (n == 2)]:
        g = ic[f]
        p = [f[0], f[1], f[2]]
        while not (ic[p[0]] and not ic[p[2]]):      # p0 içeride, p2 dışarıda (dönüş yönü korunur)
            p = p[1:] + p[:1]
        if g.sum() == 1:
            if ic[p[1]]:
                raise AssertionError
            ul.append([p[0], ara(p[0], p[1]), ara(p[0], p[2])])
        else:
            a, b, c = p
            x, y = ara(b, c), ara(a, c)
            ul += [[a, b, x], [a, x, y]]
    A2 = np.concatenate([A, np.array(ek)]) if ek else A
    F2 = np.concatenate(out + ([np.array(ul)] if ul else []))
    s = np.unique(F2)
    m = np.full(len(A2), -1)
    m[s] = np.arange(len(s))
    return A2[s], m[F2]


def main(argv):
    if len(argv) < 2 or "--dilim" not in argv:
        print(__doc__)
        return 2
    za, zb = [float(x) for x in arg(argv, "--dilim", "").split(",")]
    son, genis = arg(argv, "--son", 0.62), arg(argv, "--genis", 0.03)
    j, b = oku(argv[0])
    pr = j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    P, N, U = [acc(j, b, at[k]).astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0")]
    adl = [j["nodes"][x]["name"] for x in j["skins"][0]["joints"]]
    kol = adl.index("Kol")
    JW = [k for k in at if k.startswith(("JOINTS", "WEIGHTS"))]
    SJ = np.concatenate([acc(j, b, at[k]).astype(float) for k in sorted(JW)], 1)      # JOINTS_0, JOINTS_1, WEIGHTS_0, WEIGHTS_1
    nj = SJ.shape[1] // 2
    kp = ((SJ[:, :nj] == kol) * SJ[:, nj:]).sum(1)
    assert kp[P[:, 2] > za].min() > 0.99, "dilim Kol kemiğine bağlı değil"
    F = acc(j, b, pr["indices"]).ravel().reshape(-1, 3).astype(int)
    A = np.concatenate([P, N, U, SJ], 1)
    El, Fe = kes(A, F, zb, False)
    D, Fd = kes(El, Fe, za, True)
    # Kesik kenarlarda Kol payı tam
    for X in (El, D):
        s = X[:, 2] >= zb - 1e-9
        X[s, 8:] = 0
        X[s, 8] = kol
        X[s, 8 + nj] = 1
    # Dilimin merkezi ve yarıçapı: z dilimlerinde 16 yönlü destek
    yon = np.arange(16) * np.pi / 16
    ds = np.stack([np.cos(yon), np.sin(yon)], 1)
    zz, cc, rr = [], [], []
    kn = np.linspace(za, zb, 13)
    for a, c in zip(kn[:-1], kn[1:]):
        q = D[(D[:, 2] >= a) & (D[:, 2] <= c)][:, :2]
        if len(q) < 24:
            continue
        s = q @ ds.T
        hi, lo = s.max(0), s.min(0)
        m = np.linalg.lstsq(ds, (hi + lo) * 0.5, rcond=None)[0]
        zz.append((a + c) / 2)
        cc.append(m)
        rr.append((hi - lo).mean() * 0.5)
    cx, cy, cr = [np.polyfit(zz, v, 2) for v in (np.array(cc)[:, 0], np.array(cc)[:, 1], rr)]
    pv = lambda z: (np.polyval(cx, z), np.polyval(cy, z), np.polyval(cr, z))
    xb, yb, rb = pv(zb)
    L = zb - za
    par, fl, say = [El], [Fe], len(El)
    z0, k = zb, 0
    while z0 < son:
        X = D.copy()
        z = D[:, 2]
        ayna = k % 2 == 0
        zn = z0 + (zb - z) if ayna else z0 + (z - za)
        x0, y0, r0 = pv(z)
        o = (rb + genis * (zn - zb)) / r0
        X[:, 0] = xb + (D[:, 0] - x0) * o
        X[:, 1] = yb + (D[:, 1] - y0) * o
        X[:, 2] = zn
        G = Fd[:, ::-1] if ayna else Fd
        if ayna:
            X[:, 5] *= -1
        X[:, 8:] = 0
        X[:, 8] = kol
        X[:, 8 + nj] = 1
        par.append(X)
        fl.append(G + say)
        say += len(X)
        z0 += L
        k += 1
    T, Ft = np.concatenate(par), np.concatenate(fl)
    T, Ft = kes(T, Ft, son, False)
    T[:, 3:6] /= np.maximum(np.linalg.norm(T[:, 3:6], axis=1, keepdims=True), 1e-9)
    # Yeni dosya: yalnız kullanılan erişimciler ve görüntüler
    y = copy.deepcopy(j)
    y["bufferViews"], y["accessors"] = [], []
    yb_ = bytearray()
    esk = {}

    def tasi(i):
        if i not in esk:
            a = j["accessors"][i]
            esk[i] = ekle(y, yb_, acc(j, b, i), a["type"], a["componentType"])
            for e in ("min", "max", "name"):
                if e in a:
                    y["accessors"][esk[i]][e] = a[e]
        return esk[i]

    for s in y["skins"]:
        if "inverseBindMatrices" in s:
            s["inverseBindMatrices"] = tasi(s["inverseBindMatrices"])
    for an in y.get("animations", []):
        for sm in an["samplers"]:
            sm["input"], sm["output"] = tasi(sm["input"]), tasi(sm["output"])
    for im in y["images"]:
        bv = j["bufferViews"][im["bufferView"]]
        o = bv.get("byteOffset", 0)
        while len(yb_) % 4:
            yb_.append(0)
        y["bufferViews"].append({"buffer": 0, "byteOffset": len(yb_), "byteLength": bv["byteLength"]})
        yb_.extend(b[o:o + bv["byteLength"]])
        im["bufferView"] = len(y["bufferViews"]) - 1
    yp = y["meshes"][0]["primitives"][0]
    na = {"POSITION": ekle(y, yb_, T[:, :3], "VEC3", 5126, 34962), "NORMAL": ekle(y, yb_, T[:, 3:6], "VEC3", 5126, 34962),
          "TEXCOORD_0": ekle(y, yb_, T[:, 6:8], "VEC2", 5126, 34962)}
    for q, kk in enumerate(sorted(k for k in JW if k.startswith("J"))):
        na[kk] = ekle(y, yb_, np.rint(T[:, 8 + q * 4:12 + q * 4]), "VEC4", 5123, 34962)
    for q, kk in enumerate(sorted(k for k in JW if k.startswith("W"))):
        na[kk] = ekle(y, yb_, T[:, 8 + nj + q * 4:12 + nj + q * 4], "VEC4", 5126, 34962)
    yp["attributes"] = na
    yp["indices"] = ekle(y, yb_, Ft.reshape(-1, 1), "SCALAR", 5125, 34963)
    yaz(argv[1], y, yb_)
    print(os.path.basename(argv[1]), "köşe", len(P), "->", len(T), "üçgen", len(F), "->", len(Ft), "kopya", k,
          "yarıçap %.3f" % rb, os.path.getsize(argv[0]), "->", os.path.getsize(argv[1]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
