#!/usr/bin/env python3
"""manset_boya.py <girdi.glb> <cikti.glb> [--L t0,t1] [--R t0,t1] [--renk 226,218,203] [--kuru]
Tripo'nun gömlek manşetinde bıraktığı yırtık dokuyu onarır (G38, GOZ_43_1 md. 8, büro Rıza: sağ manşet koyu kahve halka, beyazında
kara üçgenler; sol manşette kara lekeler). Yalnız doku değişir; ağ, UV, ağırlık, animasyon bayt bayt aynı kalır.
Manşet üçgeni ölçüden: ön kol ekseni boyunca t0..t1 bandını (el kemiğinin kökünden, boya oran; + parmaklara; yana göre verilir,
verilmeyen yan boyanmaz) baştan sona geçen, dış yüzü eksene dik (|n·eksen| < 0.45) üçgenler. Piksel rengi tek kumaş rengidir; kol ağzına yakın yarısı gölgelenir, alt yüzü biraz koyudur (Tripo'nun
öbür manşetlerindeki pişmiş ışık). Rıza: --L -0.0235,-0.003 --R -0.0098,0.0107"""
import sys, os, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, JpegImagePlugin
from scipy.ndimage import gaussian_filter, binary_dilation
from glb import oku, acc, yaz
from yan_doku import maske, bufferview_degistir


def arg(argv, ad, v):
    return type(v)(argv[argv.index(ad) + 1]) if ad in argv else v


def tara(UV, F, deg, w, h):
    """Üçgenlerin piksellerinde köşe değerlerinin (deg: N×K) ara değeri; dönen (maske, h×w×K)"""
    M = np.zeros((h, w), bool)
    D = np.zeros((h, w, deg.shape[1]))
    for f in F:
        p = UV[f] * [w, h] - 0.5
        x0, y0 = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int) + 1, [w - 1, h - 1])
        d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
        if abs(d) < 1e-9 or x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        a = ((p[1, 1] - p[2, 1]) * (gx - p[2, 0]) + (p[2, 0] - p[1, 0]) * (gy - p[2, 1])) / d
        b = ((p[2, 1] - p[0, 1]) * (gx - p[2, 0]) + (p[0, 0] - p[2, 0]) * (gy - p[2, 1])) / d
        c = 1 - a - b
        s = (a > -0.02) & (b > -0.02) & (c > -0.02)
        M[y0:y1 + 1, x0:x1 + 1] |= s
        D[y0:y1 + 1, x0:x1 + 1][s] = np.stack([a, b, c], -1)[s] @ deg[f]
    return M, D


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    girdi, cikti = argv[0], argv[1]
    renk = np.array([float(x) for x in arg(argv, "--renk", "226,218,203").split(",")])
    j, b = oku(girdi)
    pr = j["meshes"][0]["primitives"][0]
    dolu = [i for i, a in enumerate(j["accessors"]) if "bufferView" in a]
    once = {i: acc(j, b, i).tobytes() for i in dolu}
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    if j["accessors"][pr["attributes"]["TEXCOORD_0"]].get("normalized"):
        UV /= 65535.0
    F = acc(j, b, pr["indices"]).ravel().reshape(-1, 3).astype(int)
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ib = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    P = {n: np.linalg.inv(ib[k])[:3, 3] for k, n in enumerate(ad)}
    boy = np.ptp(V[:, 1])
    bvi = j["images"][0]["bufferView"]
    bv = j["bufferViews"][bvi]
    o = bv.get("byteOffset", 0)
    I = Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]])))
    T = np.asarray(I.convert("RGB")).astype(float)
    h, w = T.shape[:2]
    Y = T.copy()
    N = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    KN = np.zeros_like(V)
    for e in range(3):
        np.add.at(KN, F[:, e], N)
    KN /= np.linalg.norm(KN, axis=1, keepdims=True) + 1e-12
    for y in ("L_", "R_"):
        if "--" + y[0] not in argv:
            continue
        t0, t1 = [float(x) for x in arg(argv, "--" + y[0], "").split(",")]
        L = t1 - t0
        H = P[y + "Hand"]
        ek = H - P[y + "Forearm"]
        ek /= np.linalg.norm(ek)
        q = (V - H) / boy
        t = q @ ek
        r = np.linalg.norm(q - np.outer(t, ek), axis=1)
        dis = ((q[F].mean(1) - np.outer(t[F].mean(1), ek)) * N).sum(1) > 0
        yakin = r[F].max(1) < 0.062
        lo, hi = t[F].min(1), t[F].max(1)
        s = yakin & dis & (np.abs(N @ ek) < 0.45) & (lo > t0 - 0.004) & (lo < t0 + 0.46 * L) & (hi > t0 + 0.52 * L) & (hi < t1 + 0.0015)
        M, D = tara(UV, F[s], np.stack([t, KN[:, 1]], 1), w, h)
        M &= ~maske(UV, F, ~s, w, h)
        u = np.clip((D[..., 0] - t0) / L, 0, 1)
        isik = (0.62 + 0.38 * np.clip(u / 0.45, 0, 1) ** 0.7) * (0.9 + 0.1 * np.clip(D[..., 1] + 0.4, -1, 1))
        kum = 1 + 0.025 * np.sin(np.arange(w) * 2.1)[None, :] * np.sin(np.arange(h) * 1.9)[:, None]      # dokuma izi
        yeni = renk[None, None] * (isik * kum)[..., None]
        Y[M] = yeni[M]
        k = M.astype(float)
        sz = binary_dilation(M, iterations=2) & ~M & ~maske(UV, F, ~s, w, h)
        yk = np.stack([gaussian_filter(Y[..., c] * k, 1.5) / np.maximum(gaussian_filter(k, 1.5), 1e-3) for c in range(3)], -1)
        Y[sz] = yk[sz]
        print(y, "manşet üçgeni", int(s.sum()), "piksel", int(M.sum()), "eski ortanca", np.median(T[M], axis=0).round() if M.any() else "-")
    if "--kuru" in argv:
        return 0
    bf = io.BytesIO()
    out = Image.fromarray(np.clip(Y + 0.5, 0, 255).astype(np.uint8))
    if I.format == "JPEG":
        out.save(bf, "JPEG", qtables=I.quantization, subsampling=JpegImagePlugin.get_sampling(I))
    else:
        out.save(bf, I.format)
    b = bufferview_degistir(j, b, bvi, bf.getvalue())
    yaz(cikti, j, b)
    j2, b2 = oku(cikti)
    assert all(acc(j2, b2, i).tobytes() == once[i] for i in dolu), "erişimci değişti"
    print("yazıldı", cikti, os.path.getsize(girdi), "->", os.path.getsize(cikti))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
