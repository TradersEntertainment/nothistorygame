#!/usr/bin/env python3
"""ev.py <devir/ist3d> <katman dizini> <proje> : P4 evlerinin uzak kademeleri (k1, k2) → assets/models/g/halic/ev/.
Katman dizini: P1'in arac/katman.py çıktısı (KAT=<dizin> python katman.py 10 14 15 7 2 6 0 17 1 3 5): dalda doku dosyası yok, üreten betik var.
Kitin 24 katmanından evlerin gerçekten kullandığı 11'i alınır (öbürleri en yakınına), dilim 512 px; geri kalan yüz 'uzak sayfa'dan okunur."""
import sys, os, json, struct
import numpy as np
from PIL import Image
I, K, P = sys.argv[1:4]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
H = P + "/assets/models/g/halic/ev/"
os.makedirs(H, exist_ok=True)
SIRA = [10, 14, 15, 7, 2, 6, 0, 17, 1, 3, 5]
ES = {k: i for i, k in enumerate(SIRA)} | {31: 31, 22: 0, 23: 0, 21: 2, 16: 2, 13: 9, 8: 3, 11: 0, 12: 0, 4: 4, 9: 3, 18: 3, 19: 3, 20: 3}
EVLER = ["ev_9_sira", "ev_22_dukkan", "ev_44_sira", "ev_50_sira", "ev_13_sira", "ev_32_dukkan", "ev_56_sira", "ev_55_sira", "ev_49_firin", "ev_31_dukkan"]


def oku(yol):
    import gzip
    g = gzip.decompress(open(yol, "rb").read()[4:])
    jl = struct.unpack("<I", g[4:8])[0]
    b = json.loads(g[8:8 + jl]); o = 8 + jl; n = b["nv"]
    def al(t, k, m=n):
        nonlocal o
        a = np.frombuffer(g, t, m * k, o); o += a.nbytes
        return a.reshape(-1, k)
    r = {"P": al("<f4", 3), "N": al("<f4", 3), "UV": al("<f4", 2)}
    r["UV2"] = al("<f4", 2) if b["uv2"] else np.zeros((n, 2), "<f4")
    r["C"] = al(np.uint8, 4); r["O"] = al("<f4", 1); r["I"] = al("<i4", 3, b["ni"] // 3)
    return r


gov, vw, ac, me, no = b"", [], [], [], []
def ekle(a, tur, bt, hedef=34962):
    global gov
    a = np.ascontiguousarray(a); ham = a.tobytes(); ham += b"\0" * (-len(ham) % 4)
    vw.append({"buffer": 0, "byteOffset": len(gov), "byteLength": len(ham), "target": hedef}); gov += ham
    d = {"bufferView": len(vw) - 1, "componentType": bt, "count": len(a), "type": tur}
    if tur == "VEC3": d |= {"min": a.min(0).tolist(), "max": a.max(0).tolist()}
    if tur == "VEC4" and bt == 5121: d["normalized"] = True
    ac.append(d); return len(ac) - 1


for ad in EVLER:
    for k in ("k1", "k2"):
        r = oku(f"{I}/p4/cikti/{ad}_{k}.i3d")
        o = r["O"][:, 0].astype(np.int64); o = (o & ~31) | np.array([ES[int(q)] for q in o & 31])
        T2 = np.stack([o.astype("<f4"), np.zeros(len(o), "<f4")], 1)
        i = r["I"][:, [0, 2, 1]].astype(np.uint16 if len(o) < 65536 else np.uint32)      # Godot içe aktarırken yönü yeniden çevirir
        at = {"POSITION": ekle(r["P"], "VEC3", 5126), "NORMAL": ekle(r["N"], "VEC3", 5126), "TEXCOORD_0": ekle(r["UV"], "VEC2", 5126), "TEXCOORD_1": ekle(r["UV2"], "VEC2", 5126),
              "TEXCOORD_2": ekle(T2, "VEC2", 5126), "COLOR_0": ekle(r["C"], "VEC4", 5121)}
        me.append({"name": f"{ad}_{k}", "primitives": [{"attributes": at, "indices": ekle(i.reshape(-1), "SCALAR", 5123 if i.dtype == np.uint16 else 5125, 34963)}]})
        no.append({"name": f"{ad}_{k}", "mesh": len(me) - 1})
        print(ad, k, len(i), "üçgen", r["P"].min(0).round(2), r["P"].max(0).round(2))
j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(no)))}], "nodes": no, "meshes": me, "accessors": ac, "bufferViews": vw, "buffers": [{"byteLength": len(gov)}]}).encode()
j += b" " * (-len(j) % 4)
open(H + "ev.glb", "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(gov)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(gov), b"BIN\0") + gov)

ort = []
for ek, kip in (("renk", "RGB"), ("nrk", "RGBA")):
    y = Image.new(kip, (2048, 1536))
    for t, k in enumerate(SIRA):
        im = Image.open(f"{K}/{k:02d}_{ek}.png").convert(kip)
        if ek == "renk": ort.append((np.asarray(im).reshape(-1, 3).mean(0) / 255).round(4).tolist())
        y.paste(im.resize((512, 512), Image.LANCZOS), (t % 4 * 512, t // 4 * 512))
    y.save(H + f"ev_katman_{ek}.webp", quality=90, method=6, exact=True)
    u = Image.open(f"{I}/p4/cikti/uzak_ev_{ek}.png").convert(kip)
    u.save(H + f"ev_uzak_{ek}.webp", quality=90, method=6, exact=True)
Image.open(f"{I}/p1/cikti/ist_palet.png").save(H + "ev_palet.png")
print("ORT", ort)
import re
T = open(os.path.dirname(os.path.abspath(__file__)) + "/topla.py").read()
DOKU = re.search(r"DOKU = '''(.*?)'''", T, re.S)[1]; DIZI = re.search(r"DIZI = '''(.*?)'''", T, re.S)[1].replace("slices/horizontal=3", "slices/horizontal=4")
R = "res://assets/models/g/halic/ev/"
for ek in ("renk", "nrk"):
    open(H + f"ev_katman_{ek}.webp.import", "w").write(DIZI % (R + f"ev_katman_{ek}.webp"))
    open(H + f"ev_uzak_{ek}.webp.import", "w").write(DOKU % (R + f"ev_uzak_{ek}.webp", 2, 2, "true"))
open(H + "ev_palet.png.import", "w").write(DOKU % (R + "ev_palet.png", 0, 2, "false"))
print(sum(os.path.getsize(H + f) for f in os.listdir(H)) / 1e6, "MB")
