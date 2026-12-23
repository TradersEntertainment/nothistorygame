#!/usr/bin/env python3
"""Birinci şahıs kol modelinin yen uzantısını tek parça boru yapar (G38).

Ölçülen kusur: iskeletli kolun ön kolu, yenin aynalanmış altı kopyasıyla uzatılmıştı. Kopyaların kenarları üçgen üçgen
kesik, hiçbiri ötekine bağlı değil (Tolga: 24 açık döngü, aralar 1,1 cm; Hikmet: 78 döngü). Kol kadraja uzunca girince
(başın üstünde kalkan, iki elle yük) yenden arkası görünüyordu. Kaynak ağ (en büyük bileşen) kapalı ve sağlam: o kalır;
kopyaların yerine yenin kendi yarıçapından ve kendi dokusundan pişen, sürekli bir boru gelir (ikinci yüzey "yen").

Kullanım: python3 tools/kol/yen_boru.py [kol_tolga ...]   (yerinde yazar; ikinci çalıştırma değiştirmez)
"""
import io
import json
import math
import struct
import sys

import numpy as np
from PIL import Image, ImageFilter

DIZIN = "assets/models/g/kol/iskeletli/"
KOLLAR = ["kol_tolga", "kol_tolga_pijama", "kol_tolga_kaftan", "kol_nihat", "kol_hikmet"]
SERIT = 0.11          # borunun kalıbı: yenin ucundan geriye bu kadar
BOY = 0.56            # borunun boyu (el 75 cm öndeyken de ucu kadrajın dışında kalır; eski uzantı 0,40)
NA, NZ, DOKU = 48, 58, 512
TIP = {5126: "f4", 5125: "u4", 5123: "u2", 5121: "u1"}
KAT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def oku(yol):
    b = open(yol, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def dizi(j, bn, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    k = KAT[a["type"]]
    return np.frombuffer(bn, TIP[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)


def ana_bilesen(P, T):
    _, inv = np.unique(np.round(P * 2e4).astype(int), axis=0, return_inverse=True)
    inv = inv.ravel()
    par = np.arange(inv.max() + 1)

    def bul(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for a, b, c in inv[T]:
        par[bul(a)] = bul(b)
        par[bul(b)] = bul(c)
    kok = np.array([bul(i) for i in inv[T[:, 0]]])
    ad, say = np.unique(kok, return_counts=True)
    return T[kok == ad[np.argmax(say)]], len(ad)


def main(ad):
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    yol = DIZIN + ad + ".glb"
    j, bn = oku(yol)
    prim = j["meshes"][0]["primitives"][0]
    if len(j["meshes"][0]["primitives"]) > 1:
        print("YENBORU", ad, "zaten boru")
        return
    A = {k: dizi(j, bn, v) for k, v in prim["attributes"].items()}
    T = dizi(j, bn, prim["indices"]).astype(np.int64).reshape(-1, 3)
    n0 = len(T)
    T, bil = ana_bilesen(A["POSITION"], T)
    P, UV = A["POSITION"].astype(float), A["TEXCOORD_0"]
    vb = j["bufferViews"][j["images"][0]["bufferView"]]
    ham = bn[vb.get("byteOffset", 0):vb.get("byteOffset", 0) + vb["byteLength"]]
    resim = np.asarray(Image.open(io.BytesIO(ham)).convert("RGB")).astype(float)
    # Kalıp şeridi: ucun yuvarlak kapağından önce biter
    zb = P[T].reshape(-1, 3)[:, 2].max() - 0.02
    za = zb - SERIT
    m = (P[:, 2] > za) & (P[:, 2] < zb)
    kul = np.zeros(len(P), bool)
    kul[T.ravel()] = True
    m &= kul
    ex = np.polyfit(P[m, 2], P[m, 0], 1)
    ey = np.polyfit(P[m, 2], P[m, 1], 1)
    for _ in range(3):      # eksen: açıya göre dengeli (sık üçgenli taraf ortayı çekmesin)
        d = np.stack([P[m, 0] - np.polyval(ex, P[m, 2]), P[m, 1] - np.polyval(ey, P[m, 2])], 1)
        aci = np.floor((np.arctan2(d[:, 1], d[:, 0]) + math.pi) / math.tau * 16).astype(int) % 16
        w = 1.0 / np.bincount(aci, minlength=16)[aci]
        ex = np.polyfit(P[m, 2], P[m, 0], 1, w=w)
        ey = np.polyfit(P[m, 2], P[m, 1], 1, w=w)
    agac = BVHTree.FromPolygons([Vector(p) for p in P], [tuple(int(i) for i in t) for t in T])
    H, G = DOKU, DOKU
    R = np.full((H, G), np.nan)
    C = np.zeros((H, G, 3))
    rh, rw = resim.shape[:2]
    for y in range(H):
        z = zb - SERIT * (y + 0.5) / H          # v=0 yenin ucunda
        o = Vector((np.polyval(ex, z), np.polyval(ey, z), z))
        for x in range(G):
            a = math.tau * (x + 0.5) / G
            yon = Vector((math.cos(a), math.sin(a), 0))
            v, _, f, uz = agac.ray_cast(o + yon * 0.2, -yon, 0.2)
            if v is None:
                continue
            R[y, x] = 0.2 - uz
            t = T[f]
            q0, q1, q2 = P[t[0]], P[t[1]], P[t[2]]
            e0, e1, e2 = q1 - q0, q2 - q0, np.array(v) - q0
            d00, d01, d11, d20, d21 = e0 @ e0, e0 @ e1, e1 @ e1, e2 @ e0, e2 @ e1
            den = d00 * d11 - d01 * d01
            b1 = (d11 * d20 - d01 * d21) / den if abs(den) > 1e-18 else 0.0
            b2 = (d00 * d21 - d01 * d20) / den if abs(den) > 1e-18 else 0.0
            u = UV[t[0]] * (1 - b1 - b2) + UV[t[1]] * b1 + UV[t[2]] * b2
            C[y, x] = resim[min(rh - 1, max(0, int(u[1] * rh))), min(rw - 1, max(0, int(u[0] * rw)))]
    bos = np.isnan(R)
    R[bos] = np.nanmedian(R)
    C[bos] = np.median(C[~bos], 0)
    # Işının derin kıvrıma kaçtığı yerler (iç kat) yarıçapı çukurlaştırmasın: açı başına ortancanın %85'inin altı düzlenir
    ort = np.median(R, 0)
    R = np.clip(R, ort * 0.86, ort * 1.16)
    # Yarıçap: üçgen gürültüsü değil, kumaşın kıvrımı (z'de 3 mm, açıda 6 derece yumuşak; açıda sarar)
    def yum(M, sy, sx):
        for eks, s in ((0, sy), (1, sx)):
            k = np.exp(-0.5 * (np.arange(-int(3 * s), int(3 * s) + 1) / s) ** 2)
            k /= k.sum()
            pad = len(k) // 2
            M = np.pad(M, [(pad, pad) if i == eks else (0, 0) for i in range(2)], mode="reflect" if eks == 0 else "wrap")
            M = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), eks, M)
        return M
    Ry = yum(R, H * 0.003 / SERIT, G * 6 / 360)
    doku = Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    # Boru: yarıçap ve renk kalıpta gidip gelir (aynalı, kesintisiz); her katta biraz dönük (kıvrım tekrarı seçilmesin), dirseğe doğru genişler
    rng = np.random.default_rng(38)
    faz = rng.uniform(0, math.tau, 6)
    zz = [zb - 0.006] + [zb + 0.003 + BOY * k / (NZ - 1) for k in range(NZ)]
    V, UU, IX = [], [], []

    def yari(a, z):
        s = max(0.0, z - zb) / SERIT
        t = s % 2.0
        t = t if t <= 1.0 else 2.0 - t
        y = min(H - 1, int(t * H))
        x = (a / math.tau) % 1.0 * G - 0.5
        x0 = int(math.floor(x))
        r = Ry[y, x0 % G] * (1 - x + x0) + Ry[y, (x0 + 1) % G] * (x - x0)
        kiv = sum(math.sin(a * (1 + i % 3) + faz[i] + z * (70 + 23 * i)) for i in range(4)) / 4
        g = min(1.0, max(0.0, z - zb) / 0.06)
        return r * (1 + 0.22 * max(0.0, z - zb) / BOY) + 0.0016 * kiv * g, t
    for k, z in enumerate(zz):
        cx, cy = np.polyval(ex, min(z, zb + 0.1)), np.polyval(ey, min(z, zb + 0.1))
        for i in range(NA + 1):
            a = math.tau * (i % NA) / NA
            r, t = yari(a, z)
            if k == 0:
                r *= 0.95
            V.append((cx + r * math.cos(a), cy + r * math.sin(a), z))
            UU.append((i / NA, t))
    s = NA + 1
    for k in range(len(zz) - 1):
        for i in range(NA):
            a, b, c, d = k * s + i, k * s + i + 1, (k + 1) * s + i + 1, (k + 1) * s + i
            IX += [(a, b, c), (a, c, d)]
    V, UU, IX = np.array(V, np.float64), np.array(UU, np.float32), np.array(IX, np.int64)
    N = np.zeros_like(V)
    fn = np.cross(V[IX[:, 1]] - V[IX[:, 0]], V[IX[:, 2]] - V[IX[:, 0]])
    if (fn[:, :2] * (V[IX[:, 0], :2] - V[:, :2].mean(0))).sum() < 0:
        IX = IX[:, [0, 2, 1]]
        fn = -fn
    for i in range(3):
        np.add.at(N, IX[:, i], fn)
    for k in range(len(zz)):         # dikişte iki sütunun normali ortak
        t = N[k * s] + N[k * s + NA]
        N[k * s] = N[k * s + NA] = t
    # Kapak (üst uç): kadraja girse de içi görünmez
    son = (len(zz) - 1) * s
    kv = np.concatenate([V[son:son + NA], V[son:son + NA].mean(0)[None]])
    b0 = len(V)
    V = np.concatenate([V, kv])
    UU = np.concatenate([UU, np.concatenate([UU[son:son + NA], UU[son][None]])])
    N = np.concatenate([N, np.tile([0, 0, 1.0], (NA + 1, 1))])
    IX = np.concatenate([IX, np.array([(b0 + i, b0 + (i + 1) % NA, b0 + NA) for i in range(NA)])])
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    # Yazım: ana bileşen (yalnız kullanılan noktalar) + boru
    ku = np.unique(T.ravel())
    yeni = np.full(len(P), -1)
    yeni[ku] = np.arange(len(ku))
    kol_i = [j["nodes"][i]["name"] for i in j["skins"][0]["joints"]].index("Kol")
    parca, bv, acs = [], [], []

    def ekle(M, tip, ct, hedef=None, sinir=False):
        ham_ = np.ascontiguousarray(M.astype(TIP[ct])).tobytes()
        bo = sum(len(x) for x in parca)
        parca.append(ham_ + b"\0" * (-len(ham_) % 4))
        v = {"buffer": 0, "byteOffset": bo, "byteLength": len(ham_)}
        if hedef:
            v["target"] = hedef
        bv.append(v)
        a = {"bufferView": len(bv) - 1, "componentType": ct, "count": len(M), "type": tip}
        if sinir:
            f = M.astype("f4")
            a["min"], a["max"] = f.min(0).tolist(), f.max(0).tolist()
        acs.append(a)
        return len(acs) - 1
    ct = {k: (j["accessors"][v]["type"], j["accessors"][v]["componentType"]) for k, v in prim["attributes"].items()}
    ibm = dizi(j, bn, j["skins"][0]["inverseBindMatrices"])
    p0 = {k: ekle(A[k][ku], ct[k][0], ct[k][1], 34962, k == "POSITION") for k in A}
    i0 = ekle(yeni[T].reshape(-1, 1), "SCALAR", 5125, 34963)
    J = np.zeros((len(V), 4))
    J[:, 0] = kol_i
    W = np.zeros((len(V), 4))
    W[:, 0] = 1
    kay = {"POSITION": V, "NORMAL": N, "TEXCOORD_0": UU, "JOINTS_0": J, "WEIGHTS_0": W, "JOINTS_1": np.zeros((len(V), 4)), "WEIGHTS_1": np.zeros((len(V), 4))}
    p1 = {k: ekle(kay[k], ct[k][0], ct[k][1], 34962, k == "POSITION") for k in A if k in kay}
    i1 = ekle(IX.reshape(-1, 1), "SCALAR", 5125, 34963)
    j["skins"][0]["inverseBindMatrices"] = ekle(ibm, "MAT4", 5126)
    t = io.BytesIO()
    doku.save(t, "JPEG", quality=90)
    for i, h in enumerate((ham, t.getvalue())):
        bv.append({"buffer": 0, "byteOffset": sum(len(x) for x in parca), "byteLength": len(h)})
        parca.append(h + b"\0" * (-len(h) % 4))
        if i:
            j["images"].append({"name": ad + "_yen", "mimeType": "image/jpeg"})
        j["images"][i]["bufferView"] = len(bv) - 1
    ornek = dict(j["textures"][0])
    ornek["source"] = 1
    j["textures"].append(ornek)
    mz = json.loads(json.dumps(j["materials"][0]))
    mz["name"] = ad + "_yen"
    mz["pbrMetallicRoughness"]["baseColorTexture"]["index"] = 1
    j["materials"].append(mz)
    yeni0 = dict(prim, attributes=p0, indices=i0)
    yeni0.setdefault("material", 0)
    j["meshes"][0]["primitives"] = [yeni0, dict(prim, attributes=p1, indices=i1, material=1)]
    j["accessors"], j["bufferViews"] = acs, bv
    g = b"".join(parca)
    j["buffers"] = [{"byteLength": len(g)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    open(yol, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(g)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(g), b"BIN\0") + g)
    print("YENBORU %s bileşen %d -> 2 üçgen %d -> %d boş ışın %%%.1f r %.1f..%.1f cm z %.3f..%.3f" % (ad, bil, n0, len(T) + len(IX), bos.mean() * 100, R.min() * 100, R.max() * 100, zb, zz[-1]))


if __name__ == "__main__":
    import bpy  # noqa: F401  (mathutils yalnız bpy ile gelir)
    for a in sys.argv[1:] or KOLLAR:
        main(a)
