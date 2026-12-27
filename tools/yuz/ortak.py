"""G31 yüz araçları: kadro modeli yükleme, doku, numpy z-tamponlu dokulu çizim (ölçüm ve kanıt için)."""
import os, sys, io
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "model"))
import numpy as np
from glb import oku, acc, ekle, yaz, dunyalar, mat_trs  # noqa: F401

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
KADRO = os.environ.get("YUZ_KADRO") or os.path.join(KOK, "assets", "models", "g", "kadro")
# Ön yön +X, yukarı +Y, sağ (R_) +Z. Önden bakış: ekran x = -Z, ekran y = Y, derinlik = +X.
ON = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], dtype=float)


def yukle(ad, yol=None):
    yol = yol or os.path.join(KADRO, ad + ".glb")
    j, b = oku(yol)
    pr = j["meshes"][0]["primitives"][0]
    m = dict(j=j, b=b, ad=ad, yol=yol, pr=pr)
    m["P"] = acc(j, b, pr["attributes"]["POSITION"]).astype(np.float64)
    m["N"] = acc(j, b, pr["attributes"]["NORMAL"]).astype(np.float64)
    m["UV"] = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(np.float64)
    m["I"] = acc(j, b, pr["indices"]).reshape(-1, 3).astype(np.int64)
    m["J"] = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(np.int64)
    m["W"] = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(np.float64)
    if "COLOR_0" in pr["attributes"]:
        c = acc(j, b, pr["attributes"]["COLOR_0"]).astype(np.float64)
        if j["accessors"][pr["attributes"]["COLOR_0"]]["componentType"] == 5121:
            c = c / 255.0
        m["C"] = c
    else:
        m["C"] = np.ones((len(m["P"]), 4))
    m["g31b"] = j.get("extras", {}).get("g31b", {})
    sk = j["skins"][0]
    m["adlar"] = [j["nodes"][x]["name"] for x in sk["joints"]]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    m["ibm"] = ibm
    m["bag"] = np.array([np.linalg.inv(x) for x in ibm])
    return m


def agirlik(m, ad):
    k = m["adlar"].index(ad)
    return (m["W"] * (m["J"] == k)).sum(1)


def doku(m):
    from PIL import Image
    j, b = m["j"], m["b"]
    mat = j["materials"][m["pr"].get("material", 0)]
    ti = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    im = j["images"][j["textures"][ti]["source"]]
    # Godot dokuyu glb'nin yanına çıkarır ve oyun ONU kullanır; yüz şeridi yenilenince yalnız dışarıdaki dosya güncellenir
    for uz in (".jpg", ".png"):
        dis = os.path.join(os.path.dirname(m["yol"]), "%s_%s%s" % (m["ad"], im.get("name") or "0", uz))
        if os.path.exists(dis):
            return Image.open(dis).convert("RGB")
    bv = j["bufferViews"][im["bufferView"]]
    o = bv.get("byteOffset", 0)
    return Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]]))).convert("RGB")


def kaynat(P, tol=1e-6):
    q = np.round(P / tol).astype(np.int64)
    _, inv = np.unique(q, axis=0, return_inverse=True)
    return inv.reshape(-1)


def rot_y(deg):
    a = np.radians(deg)
    return np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])


def cizdoku(P, I, UV, tex, R, merkez, olcek, boy=512, isik=True, renk_tri=None, vc=None, zdon=False):
    """Dokulu z-tampon çizimi. R: satırlar ekran x, y, derinlik (+ bakana yakın). merkez (x,y), olcek: yarı genişlik.
    vc: köşe başına doğrusal renk çarpanı (COLOR_0; oyundaki gibi doğrusal uzayda doku × renk).
    Dönüş: (H,W,3) uint8 ve piksel başına üçgen kimliği (-1 boş) ve barisentrik (zdon: + derinlik tamponu)."""
    tex = np.asarray(tex).astype(np.float32) / 255.0
    th, tw = tex.shape[:2]
    Q = P @ R.T
    sx = (Q[:, 0] - merkez[0]) / olcek * (boy / 2) + boy / 2
    sy = boy / 2 - (Q[:, 1] - merkez[1]) / olcek * (boy / 2)
    z = Q[:, 2]
    img = np.zeros((boy, boy, 3), np.float32) + np.array([0.18, 0.2, 0.24], np.float32)
    zb = np.full(boy * boy, -1e9)
    tid = np.full(boy * boy, -1, np.int64)
    bar = np.zeros((boy * boy, 3), np.float32)
    nrm = np.cross(Q[I[:, 1]] - Q[I[:, 0]], Q[I[:, 2]] - Q[I[:, 0]])
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
    # Üçgenlerin kutu pikselleri topluca (öbek öbek) denenir; eşit derinlikte önce gelen üçgen kalır
    X = sx[I]; Yy = sy[I]; Z = z[I]
    mnx = np.maximum(np.floor(X.min(1)), 0).astype(np.int64); mxx = np.minimum(np.ceil(X.max(1)), boy - 1).astype(np.int64)
    mny = np.maximum(np.floor(Yy.min(1)), 0).astype(np.int64); mxy = np.minimum(np.ceil(Yy.max(1)), boy - 1).astype(np.int64)
    den = (Yy[:, 1] - Yy[:, 2]) * (X[:, 0] - X[:, 2]) + (X[:, 2] - X[:, 1]) * (Yy[:, 0] - Yy[:, 2])
    aday = np.nonzero((mnx <= mxx) & (mny <= mxy) & (np.abs(den) >= 1e-12))[0]
    gen = mxx[aday] - mnx[aday] + 1
    say = gen * (mxy[aday] - mny[aday] + 1)
    top = np.cumsum(say)
    i0 = 0
    while i0 < len(aday):
        i1 = max(i0 + 1, int(np.searchsorted(top, (top[i0 - 1] if i0 else 0) + 400000, "right")))
        n = say[i0:i1]
        r = np.repeat(np.arange(i0, i1), n)
        k = np.arange(len(r)) - np.repeat(np.cumsum(n) - n, n)
        t = aday[r]
        g_ = gen[r]
        px = mnx[t] + k % g_; py = mny[t] + k // g_
        dx = px + 0.5 - X[t, 2]; dy = py + 0.5 - Yy[t, 2]
        l0 = ((Yy[t, 1] - Yy[t, 2]) * dx + (X[t, 2] - X[t, 1]) * dy) / den[t]
        l1 = ((Yy[t, 2] - Yy[t, 0]) * dx + (X[t, 0] - X[t, 2]) * dy) / den[t]
        l2 = 1 - l0 - l1
        ins = np.nonzero((l0 >= -1e-4) & (l1 >= -1e-4) & (l2 >= -1e-4))[0]
        i0 = i1
        if not len(ins):
            continue
        t = t[ins]; l0 = l0[ins]; l1 = l1[ins]; l2 = l2[ins]
        pk = py[ins] * boy + px[ins]
        zz = l0 * Z[t, 0] + l1 * Z[t, 1] + l2 * Z[t, 2]
        sec = np.lexsort((-zz, pk))      # kararlı: eşit derinlikte önceki üçgen önde
        ilk = np.ones(len(sec), bool); ilk[1:] = pk[sec][1:] != pk[sec][:-1]
        sec = sec[ilk]
        sec = sec[zz[sec] > zb[pk[sec]]]
        zb[pk[sec]] = zz[sec]; tid[pk[sec]] = t[sec]
        bar[pk[sec]] = np.stack([l0[sec], l1[sec], l2[sec]], 1)
    zb = zb.reshape(boy, boy); tid = tid.reshape(boy, boy); bar = bar.reshape(boy, boy, 3)
    m = tid >= 0
    tt = tid[m]
    bb = bar[m]
    if renk_tri is not None:
        col = renk_tri[tt]
    else:
        uv = (UV[I[tt, 0]] * bb[:, :1] + UV[I[tt, 1]] * bb[:, 1:2] + UV[I[tt, 2]] * bb[:, 2:3])
        u = np.clip((uv[:, 0] % 1.0) * tw, 0, tw - 1).astype(int)
        v = np.clip((uv[:, 1] % 1.0) * th, 0, th - 1).astype(int)
        col = tex[v, u]
        if vc is not None:
            cv = vc[I[tt, 0]] * bb[:, :1] + vc[I[tt, 1]] * bb[:, 1:2] + vc[I[tt, 2]] * bb[:, 2:3]
            cl = np.where(col <= 0.04045, col / 12.92, ((col + 0.055) / 1.055) ** 2.4) * cv[:, :3]
            col = np.where(cl <= 0.0031308, cl * 12.92, 1.055 * np.maximum(cl, 0) ** (1 / 2.4) - 0.055)
    if isik:
        k = 0.55 + 0.45 * np.clip(np.abs(nrm[tt, 2]), 0, 1)
        col = col * k[:, None]
    img[m] = col
    if zdon:
        return (np.clip(img, 0, 1) * 255).astype(np.uint8), tid, bar, zb
    return (np.clip(img, 0, 1) * 255).astype(np.uint8), tid, bar
