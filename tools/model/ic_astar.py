#!/usr/bin/env python3
"""ic_astar.py <girdi.glb> <cikti.glb> --kutu x0,x1,y0,y1,z0,z1 [--esik 110] [--renk r,g,b] [--png <yol>] [--kuru]
Giysinin dokuda KARA boyanmış iç yüzünü (Tripo görünmeyen yüzleri kara bırakır) kumaş rengiyle astarlar. İlk iş G38/A3:
3 Hikmet, tepsiyi koyarken gömlek eteğinde küçük kara leke. Ölçü: gömleğin ön iki yakası y 0,42-0,56'da üst üste; içteki
yüzlerin ve altlarındaki pantolon önünün dokusu 2-60/255; gövde öne eğilince yakalar aralanıp bu yüzler görünüyor.
Seçim (ağ uzayı: y yukarı, ön +x, yanlar ±z): merkezi kutunun içinde olan üçgenler; 28 örneğin ortalama parlaklığı < --esik.
Dolgu: seçilenlerin UV maskesi (1 px genişletilmiş, başka üçgenlerin pikselleri hariç) --renk; parlaklık içeride yukarı doğru
%62'ye iner (etek ucundan giren ışık). Ağ, UV, ağırlık, animasyon aynen: yazımdan sonra bütün erişimciler bayt bayt aynı."""
import sys, os, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, JpegImagePlugin
from glb import oku, acc, yaz
from yan_doku import maske, bufferview_degistir


def arg(argv, ad, v):
    return type(v)(argv[argv.index(ad) + 1]) if ad in argv else v


def main(argv):
    if len(argv) < 2 or "--kutu" not in argv:
        print(__doc__)
        return 2
    girdi, cikti = argv[0], argv[1]
    K = [float(q) for q in arg(argv, "--kutu", "").split(",")]
    esik = arg(argv, "--esik", 110.0)
    renk = np.array([float(q) for q in arg(argv, "--renk", "176,170,160").split(",")])
    j, b = oku(girdi)
    pr = j["meshes"][0]["primitives"][0]
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    IX = acc(j, b, pr["indices"]).astype(int).reshape(-1, 3)
    ti = j["materials"][pr["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    imj = j["images"][j["textures"][ti]["source"]]
    bvi = imj["bufferView"]
    bv = j["bufferViews"][bvi]
    o = bv.get("byteOffset", 0)
    kd = Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]])))
    px = np.array(kd.convert("RGB")).astype(float)
    h_, w_ = px.shape[:2]
    c = V[IX].mean(1)
    ic = np.ones(len(IX), bool)
    for i in range(3):
        ic &= (c[:, i] > K[2 * i]) & (c[:, i] < K[2 * i + 1])
    q = [(a / 6.0, d / 6.0, 1 - (a + d) / 6.0) for a in range(7) for d in range(7 - a)]
    uvs = np.einsum("pk,tkc->tpc", np.array(q), UV[IX])
    s = px[np.clip((uvs[..., 1] % 1 * h_).astype(int), 0, h_ - 1), np.clip((uvs[..., 0] % 1 * w_).astype(int), 0, w_ - 1)]
    par = s.mean(2).mean(1)
    sec = ic & (par < esik)
    m = maske(UV, IX, sec, w_, h_)
    mo = maske(UV, IX, ~sec, w_, h_)
    m2 = m.copy()
    m2[1:] |= m[:-1]
    m2[:-1] |= m[1:]
    m2[:, 1:] |= m[:, :-1]
    m2[:, :-1] |= m[:, 1:]
    m2 &= ~mo
    # Her pikselin yüksekliği: seçilen üçgenlerin merkez yüksekliğinden (yükseldikçe koyulur)
    yuk = np.zeros((h_, w_))
    from PIL import ImageDraw
    im = Image.new("F", (w_, h_), 0.0)
    d = ImageDraw.Draw(im)
    for t in np.nonzero(sec)[0]:
        k = 1.0 - 0.38 * float(np.clip((c[t, 1] - K[2]) / (K[3] - K[2]), 0, 1))
        d.polygon([(u * w_, v * h_) for u, v in UV[IX[t]]], fill=k, outline=k)
    yuk = np.array(im)
    yuk[yuk == 0] = 0.8
    p2 = px.copy()
    p2[m2] = renk[None, :] * yuk[m2][:, None]
    print("ICASTAR %d üçgen (kutuda %d), %d px, ortalama parlaklık %.0f -> %.0f" % (sec.sum(), ic.sum(), m2.sum(), px[m2].mean(), p2[m2].mean()))
    out = Image.fromarray(np.clip(p2, 0, 255).astype(np.uint8))
    if "--png" in argv:
        out.save(arg(argv, "--png", ""))
    if "--kuru" in argv:
        return 0
    buf = io.BytesIO()
    out.save(buf, "JPEG", qtables=kd.quantization, subsampling=JpegImagePlugin.get_sampling(kd))
    eski = {i: acc(j, b, i).tobytes() for i in range(len(j["accessors"]))}
    b2 = bufferview_degistir(j, b, bvi, buf.getvalue())
    yaz(cikti, j, b2)
    j3, b3 = oku(cikti)
    assert not [i for i in range(len(j3["accessors"])) if acc(j3, b3, i).tobytes() != eski[i]], "erişimci değişti"
    print("ICASTAR %d erişimci aynı -> %s" % (len(eski), cikti))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
