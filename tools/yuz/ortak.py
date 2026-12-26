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
    zb = np.full((boy, boy), -1e9)
    tid = np.full((boy, boy), -1, np.int64)
    bar = np.zeros((boy, boy, 3), np.float32)
    nrm = np.cross(Q[I[:, 1]] - Q[I[:, 0]], Q[I[:, 2]] - Q[I[:, 0]])
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
    # pencere dışındaki üçgenler baştan elenir (hız)
    tx = sx[I]; ty = sy[I]
    aday = np.nonzero((tx.max(1) >= -1) & (tx.min(1) <= boy + 1) & (ty.max(1) >= -1) & (ty.min(1) <= boy + 1))[0]
    for t in aday:
        a, b_, c = I[t]
        x0, x1, x2 = sx[a], sx[b_], sx[c]
        y0, y1, y2 = sy[a], sy[b_], sy[c]
        mnx = int(max(np.floor(min(x0, x1, x2)), 0)); mxx = int(min(np.ceil(max(x0, x1, x2)), boy - 1))
        mny = int(max(np.floor(min(y0, y1, y2)), 0)); mxy = int(min(np.ceil(max(y0, y1, y2)), boy - 1))
        if mnx > mxx or mny > mxy:
            continue
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-12:
            continue
        xs, ys = np.meshgrid(np.arange(mnx, mxx + 1) + 0.5, np.arange(mny, mxy + 1) + 0.5)
        l0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) / den
        l1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) / den
        l2 = 1 - l0 - l1
        ins = (l0 >= -1e-4) & (l1 >= -1e-4) & (l2 >= -1e-4)
        if not ins.any():
            continue
        zz = l0 * z[a] + l1 * z[b_] + l2 * z[c]
        sub = zb[mny:mxy + 1, mnx:mxx + 1]
        yaz_ = ins & (zz > sub)
        if not yaz_.any():
            continue
        sub[yaz_] = zz[yaz_]
        tid[mny:mxy + 1, mnx:mxx + 1][yaz_] = t
        bb = bar[mny:mxy + 1, mnx:mxx + 1]
        bb[yaz_] = np.stack([l0[yaz_], l1[yaz_], l2[yaz_]], 1)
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
