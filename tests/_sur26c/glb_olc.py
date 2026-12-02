#!/usr/bin/env python3
"""G26c Faz 0: GLB ölçümü (Godot'suz; numpy). Kullanım: python3 -I tests/_sur26c/glb_olc.py <ad> [<ad> …]

Her model için: ham kutu, katalog gerçek boyuna göre tekdüze ölçek, kesit eni (x) ve derinliği (z) yükseklik
yüzdelerinde (gövde ölçüsü: tepe konsolu/dendan taşması kutuyu büyütür), yatay ışınla geçit/kapı taraması (merkezden x ve z
boyunca: hiçbir yüze çarpmadan geçen ya da derin giden ışın = açıklık) ve dikey ışınla tepe terası kotu.
Çıktı: düz metin (olcum.md'ye tablo olarak aktarılır). Eksenler Godot ile aynı (glTF Y yukarı)."""
import json
import struct
import sys

import numpy as np

KAT = "assets/models/g/katalog.json"


def glb_tri(path):
    b = open(path, "rb").read()
    assert b[:4] == b"glTF"
    off = 12
    js = None
    binc = None
    while off < len(b):
        ln, typ = struct.unpack_from("<II", b, off)
        ch = b[off + 8: off + 8 + ln]
        if typ == 0x4E4F534A:
            js = json.loads(ch)
        elif typ == 0x004E4942:
            binc = ch
        off += 8 + ln
    acc = js["accessors"]
    bvs = js["bufferViews"]

    def read(ai):
        a = acc[ai]
        bv = bvs[a["bufferView"]]
        comp = {5126: ("f", 4), 5125: ("I", 4), 5123: ("H", 2), 5121: ("B", 1)}[a["componentType"]]
        ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = bv.get("byteStride", 0) or comp[1] * ncomp
        dt = np.dtype("<" + comp[0])
        out = np.empty((a["count"], ncomp), dtype=dt)
        for i in range(ncomp):
            out[:, i] = np.ndarray((a["count"],), dtype=dt, buffer=binc, offset=start + i * comp[1], strides=(stride,))
        return out

    def node_m(n):
        if "matrix" in n:
            return np.array(n["matrix"], dtype=float).reshape(4, 4).T
        t = np.array(n.get("translation", [0, 0, 0]), dtype=float)
        q = np.array(n.get("rotation", [0, 0, 0, 1]), dtype=float)
        s = np.array(n.get("scale", [1, 1, 1]), dtype=float)
        x, y, z, w = q
        r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                      [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                      [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        m = np.eye(4)
        m[:3, :3] = r * s
        m[:3, 3] = t
        return m

    tris = []

    def walk(ni, pm):
        n = js["nodes"][ni]
        m = pm @ node_m(n)
        if "mesh" in n:
            for pr in js["meshes"][n["mesh"]]["primitives"]:
                v = read(pr["attributes"]["POSITION"]).astype(float)
                v = (m[:3, :3] @ v.T).T + m[:3, 3]
                if "indices" in pr:
                    ix = read(pr["indices"]).reshape(-1).astype(np.int64)
                else:
                    ix = np.arange(len(v))
                tris.append(v[ix.reshape(-1, 3)])
        for c in n.get("children", []):
            walk(c, m)

    sc = js["scenes"][js.get("scene", 0)]
    for ni in sc["nodes"]:
        walk(ni, np.eye(4))
    return np.concatenate(tris, axis=0)


def kesit(T, y):
    """y düzlemiyle kesişen üçgen kenarlarının kesit noktaları → (xmin, xmax, zmin, zmax) ya da None"""
    ys = T[:, :, 1]
    pts = []
    for a, b in ((0, 1), (1, 2), (2, 0)):
        ya = ys[:, a]
        yb = ys[:, b]
        m = (ya - y) * (yb - y) < 0
        if not m.any():
            continue
        t = (y - ya[m]) / (yb[m] - ya[m])
        p = T[m, a] + (T[m, b] - T[m, a]) * t[:, None]
        pts.append(p)
    if not pts:
        return None
    p = np.concatenate(pts)
    return p[:, 0].min(), p[:, 0].max(), p[:, 2].min(), p[:, 2].max()


def isin(T, o, d):
    """Möller–Trumbore, bütün üçgenler: isabet t'leri (sıralı)"""
    v0 = T[:, 0]
    e1 = T[:, 1] - v0
    e2 = T[:, 2] - v0
    h = np.cross(np.broadcast_to(d, e2.shape), e2)
    a = (e1 * h).sum(1)
    ok = np.abs(a) > 1e-12
    f = np.zeros_like(a)
    f[ok] = 1.0 / a[ok]
    s = o - v0
    u = f * (s * h).sum(1)
    q = np.cross(s, e1)
    v = f * (q * np.broadcast_to(d, q.shape)).sum(1)
    t = f * (e2 * q).sum(1)
    m = ok & (u >= 0) & (u <= 1) & (v >= 0) & (u + v <= 1) & (t > 1e-6)
    return np.sort(t[m])


def olc(ad, kat):
    k = kat[ad]
    T = glb_tri(k["dosya"].replace("res://", ""))
    mn = T.reshape(-1, 3).min(0)
    mx = T.reshape(-1, 3).max(0)
    sz = mx - mn
    g = k.get("gercek") or {}
    ref = k.get("ref", "boy")
    if ref == "uzun":
        s = g.get("uzun", 1) / max(sz[0], sz[2])
    elif ref == "kisa":
        s = g.get("kisa", 1) / min(sz[0], sz[2])
    else:
        s = g.get("boy", 1) / sz[1]
    Ts = (T - np.array([(mn[0] + mx[0]) / 2, mn[1], (mn[2] + mx[2]) / 2])) * s
    H = sz[1] * s
    print(f"## {ad}  gercek={g} ref={ref}  ham_kutu={sz.round(4).tolist()}  olcek={s:.3f}  "
          f"m: x={sz[0]*s:.2f} y={H:.2f} z={sz[2]*s:.2f}  ucgen={len(T)}")
    print("  kesit (yükseklik m: x_en, z_derin, x[min,max], z[min,max])")
    for f in (0.05, 0.15, 0.3, 0.45, 0.55, 0.62, 0.7, 0.8, 0.88, 0.95):
        y = H * f
        r = kesit(Ts, y)
        if r is None:
            continue
        print(f"   y={y:5.2f} ({f:.2f}): x={r[1]-r[0]:5.2f} z={r[3]-r[2]:5.2f}  x[{r[0]:6.2f},{r[1]:6.2f}] z[{r[2]:6.2f},{r[3]:6.2f}]")
    # geçit taraması: merkezden geçen yatay ışınlar (x ve z boyunca), 0,25 m adım
    print("  gecit taramasi (ekseni boyunca karşıya geçen ışın: açıklık kotları)")
    for ax, nm in ((0, "x"), (2, "z")):
        acik = []
        for y in np.arange(0.25, H, 0.25):
            for off in (-0.6, 0.0, 0.6):
                o = np.zeros(3)
                o[1] = y
                o[2 - ax] = off
                o[ax] = -60.0
                d = np.zeros(3)
                d[ax] = 1.0
                t = isin(Ts, o, d)
                # ilk isabet ile son isabet arasında 1,2 m'den uzun boş aralık (gövdenin içinden geçen) ya da hiç isabet yok
                if len(t) == 0:
                    acik.append((round(y, 2), off, "bos"))
                    break
        ys = sorted(set(a[0] for a in acik))
        if ys:
            bant = []
            b0 = ys[0]
            pv = ys[0]
            for yy in ys[1:]:
                if yy - pv > 0.3:
                    bant.append((b0, pv))
                    b0 = yy
                pv = yy
            bant.append((b0, pv))
            print(f"   {nm} ekseni: tümden geçen ışın bantları {bant}")
        else:
            print(f"   {nm} ekseni: geçen ışın yok")
    # yan yüzlerde kapı: x yönünde dıştan gelen ışın, yüz düzleminden 1,5 m'den derine giriyor mu
    print("  yan yuz derinligi (x+ yönünden gelen ışın ilk isabet derinliği, z=0)")
    satir = []
    for y in np.arange(0.5, H, 0.5):
        o = np.array([60.0, y, 0.0])
        t = isin(Ts, o, np.array([-1.0, 0, 0]))
        xh = 60.0 - t[0] if len(t) else None
        satir.append(f"{y:.1f}:{'-' if xh is None else round(xh,1)}")
    print("   ", " ".join(satir))
    satir = []
    for y in np.arange(0.5, H, 0.5):
        o = np.array([0.0, y, 60.0])
        t = isin(Ts, o, np.array([0, 0, -1.0]))
        zh = 60.0 - t[0] if len(t) else None
        satir.append(f"{y:.1f}:{'-' if zh is None else round(zh,1)}")
    print("  on yuz (+z) ilk isabet z, x=0:", " ".join(satir))
    satir = []
    for y in np.arange(0.5, H, 0.5):
        o = np.array([0.0, y, -60.0])
        t = isin(Ts, o, np.array([0, 0, 1.0]))
        zh = -60.0 + t[0] if len(t) else None
        satir.append(f"{y:.1f}:{'-' if zh is None else round(zh,1)}")
    print("  arka yuz (-z) ilk isabet z, x=0:", " ".join(satir))
    # tepe: dikey ışınlar (merkez ve çevresi)
    print("  tepe (yukarıdan aşağı ilk isabet y):")
    for px, pz in ((0, 0), (1.5, 0), (-1.5, 0), (0, 1.5), (0, -1.5), (3, 0), (0, 3)):
        t = isin(Ts, np.array([px, H + 20, pz]), np.array([0, -1.0, 0]))
        print(f"   ({px},{pz}): {'-' if len(t)==0 else round(H+20-t[0],2)}", end="")
    print()


if __name__ == "__main__":
    kat = json.load(open(KAT))
    for ad in sys.argv[1:]:
        olc(ad, kat)
