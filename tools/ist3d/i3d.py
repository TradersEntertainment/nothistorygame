# i3d.py — IST3D .i3d okuyucu/yazıcı (oyun deposundaki araçlar için; biçim: ŞARTNAME §9.2–9.3, ekiplerin yazıcısı `ortak/ref/ist_yaz.py` ile aynı).
import gzip, json, struct
import numpy as np


def oku(yol):
    ham = open(yol, "rb").read()
    g = gzip.decompress(ham[4:])
    assert g[:4] == b"I3D1", yol
    jl = struct.unpack("<I", g[4:8])[0]
    b = json.loads(g[8:8 + jl])
    o, n, ni = 8 + jl, b["nv"], b["ni"]

    def al(tur, k, adet=None):
        nonlocal o
        m = (n if adet is None else adet) * k
        a = np.frombuffer(g, tur, m, o)
        o += a.nbytes
        return a.reshape(-1, k) if k > 1 else a
    a = {"P": al("<f4", 3), "N": al("<f4", 3), "UV": al("<f4", 2)}
    a["UV2"] = al("<f4", 2) if b["uv2"] else None
    a["C"] = al(np.uint8, 4)
    a["O"] = al("<f4", 1)
    a["I"] = al("<i4", 3, ni // 3)
    a["b"] = b
    return a


def yaz(yol, a, **bilgi):
    p, uv2 = np.asarray(a["P"], "<f4"), a.get("UV2")
    i = np.asarray(a["I"], "<i4")
    assert np.isfinite(p).all() and i.max() < len(p), yol
    b = {"bicim": "I3D1", "nv": len(p), "ni": int(i.size), "uv2": uv2 is not None, "alt": p.min(0).round(4).tolist(), "ust": p.max(0).round(4).tolist(), "ucgen": len(i), **bilgi}
    j = json.dumps(b, ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    g = b"I3D1" + struct.pack("<I", len(j)) + j + p.tobytes() + np.asarray(a["N"], "<f4").tobytes() + np.asarray(a["UV"], "<f4").tobytes()
    g += (np.asarray(uv2, "<f4").tobytes() if uv2 is not None else b"") + np.asarray(a["C"], np.uint8).tobytes() + np.asarray(a["O"], "<f4").tobytes() + i.tobytes()
    open(yol, "wb").write(struct.pack("<I", len(g)) + gzip.compress(g, 6, mtime=0))
    return b


def tasi(a, yer, donus_y=0.0, olcek=(1, 1, 1), ton=None):
    """dizim kaydı (§9.7): taşı(yer) · döndür(donus_y) · ölçekle(olcek). ton (INSTANCE_CUSTOM.x) COLOR.a'ya işlenir:
    gölgelendiricide (0,80 + 0,40·a)·(0,90 + 0,20·ton) → tek a'ya eşdeğer."""
    e = np.asarray(olcek, float)
    t = np.radians(donus_y)
    c, s = np.cos(t), np.sin(t)
    R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    P = (a["P"] * e) @ R.T + np.asarray(yer, float)
    N = (a["N"] / e) @ R.T
    N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    C = a["C"].copy()
    if ton is not None:
        v = ((0.80 + 0.40 * C[:, 3] / 255.0) * (0.90 + 0.20 * ton) - 0.80) / 0.40
        C[:, 3] = np.clip(np.rint(v * 255), 0, 255).astype(np.uint8)
    return {**a, "P": P.astype("<f4"), "N": N.astype("<f4"), "C": C}


def birlestir(L):
    uv2 = any(q["UV2"] is not None for q in L)
    o = np.cumsum([0] + [len(q["P"]) for q in L])
    k = lambda ad: np.concatenate([q[ad] for q in L])
    return {"P": k("P"), "N": k("N"), "UV": k("UV"), "UV2": np.concatenate([q["UV2"] if q["UV2"] is not None else np.zeros((len(q["P"]), 2), "<f4") for q in L]) if uv2 else None,
            "C": k("C"), "O": k("O"), "I": np.concatenate([q["I"] + o[i] for i, q in enumerate(L)])}


def dunya_yaz(kaynak, hedef):
    """Kapanma haritasını koyar; B kanalı "güneş gören zemin payı" (P5) → "zeminin geri verdiği pay". Gölgedeki zemin de gökten ışık alıp geri verir:
    B' = B + (1 - B) · 0,55 · R. 0,55 = zemin yansıması 0,38 × gök ortalaması / yer_sekme (GUN, gunduz_duman: 0,48 / 0,58 / 0,79). Bu pay yokken sur dibinde
    aşağı bakan her pah ve kemer altı, zemin payı 0,55 iken yansımanın %2'sini alıyor, düz siyah çıkıyordu (ara2, kamera 3)."""
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(kaynak).convert("RGBA")).astype(float) / 255
    a[..., 2] += (1 - a[..., 2]) * .55 * a[..., 0]
    Image.fromarray((a * 255 + .5).astype("uint8"), "RGBA").save(hedef)
