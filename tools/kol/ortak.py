"""G28b kol araçları: ortak yükleme, doku okuma, basit yazılım çizimi (ölçüm ve kanıt için)."""
import os, sys, io
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "model"))
import numpy as np
from glb import oku, acc, ekle, yaz  # noqa: F401

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
KOLLAR = ["kol_tolga", "kol_tolga_pijama", "kol_tolga_kaftan", "kol_hikmet", "kol_nihat"]


def yukle(ad, yol=None):
    yol = yol or os.path.join(KOK, "assets", "models", "g", "kol", ad + ".glb")
    j, b = oku(yol)
    pr = j["meshes"][0]["primitives"][0]
    P = acc(j, b, pr["attributes"]["POSITION"]).astype(np.float64)
    N = acc(j, b, pr["attributes"]["NORMAL"]).astype(np.float64)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(np.float64)
    I = acc(j, b, pr["indices"]).reshape(-1, 3).astype(np.int64)
    return dict(j=j, b=b, P=P, N=N, UV=UV, I=I, ad=ad)


def doku(m):
    from PIL import Image
    j, b = m["j"], m["b"]
    im = j["images"][0]
    bv = j["bufferViews"][im["bufferView"]]
    o = bv.get("byteOffset", 0)
    return Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]]))).convert("RGB")


def kaynat(P, tol=1e-6):
    """Aynı konumdaki köşeleri (UV dikişi) tek kimliğe indirger: kimlik dizisi döner."""
    q = np.round(P / tol).astype(np.int64)
    _, inv = np.unique(q, axis=0, return_inverse=True)
    return inv.reshape(-1)


def ciz(P, I, renk, R, yol, boy=(900, 900), merkez=None, olcek=None, isaret=None, isik=True):
    """P'yi R (3x3: satırlar ekran x, ekran y, derinlik) ile ortografik çizer; ressam algoritması."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.collections import PolyCollection
    Q = P @ R.T
    tri = Q[I]
    d = tri[:, :, 2].mean(1)
    sira = np.argsort(d)   # uzak önce (derinlik +: bakana yakın)
    f = plt.figure(figsize=(boy[0] / 100, boy[1] / 100), dpi=100)
    ax = f.add_axes([0, 0, 1, 1])
    c = np.asarray(renk, dtype=float)
    if isik:
        n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        k = 0.45 + 0.55 * np.clip(n[:, 2], 0, 1)
        c = np.clip(c * k[:, None], 0, 1)
    pc = PolyCollection(tri[sira][:, :, :2], facecolors=c[sira], edgecolors="none", antialiased=False)
    ax.add_collection(pc)
    if isaret is not None:
        for pts, col in isaret:
            q = np.asarray(pts) @ R.T
            ax.plot(q[:, 0], q[:, 1], "o-", color=col, ms=3, lw=1)
    lo = Q.min(0); hi = Q.max(0)
    if merkez is None:
        merkez = (lo + hi) / 2
    if olcek is None:
        olcek = max(hi[0] - lo[0], hi[1] - lo[1]) * 0.55
    ax.set_xlim(merkez[0] - olcek, merkez[0] + olcek)
    ax.set_ylim(merkez[1] - olcek, merkez[1] + olcek)
    ax.set_aspect("equal")
    ax.axis("off")
    f.savefig(yol)
    plt.close(f)


def yuz_renk(m, tex=None):
    tex = tex or doku(m)
    a = np.asarray(tex)
    uv = m["UV"][m["I"]].mean(1)
    x = np.clip((uv[:, 0] % 1.0) * a.shape[1], 0, a.shape[1] - 1).astype(int)
    y = np.clip((uv[:, 1] % 1.0) * a.shape[0], 0, a.shape[0] - 1).astype(int)
    return a[y, x] / 255.0
