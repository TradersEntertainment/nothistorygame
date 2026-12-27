#!/usr/bin/env python3
"""el_ten.py <girdi.glb> <cikti.glb> [--yan L_,R_] [--esik 0.78] [--png <yol>] [--kuru]
Tripo bazı ellerin sırtını dokuda ten yerine koyu kahve boyamış: el eldivenli okunuyor (G38 A4, 23 İsmail: "el sırtında koyu kahve
eldiven"). Ölçü (el üçgenlerinin ortasındaki doku pikselleri): ismail_hamza sol el ortanca (86,52,38), p10 (33,23,17), sağ el (134,90,72).
Seçim: el kemiğine ve parmaklara (Hand, Avuc, Thumb..Pinky) toplam > PAY bağlı üçgenlerin UV maskesi; başka üçgenin pikselleri
hariç (yen, kumaş dokunulmaz).
Boyama: elin alçak geçiren parlaklığı (Gauss, σ --sigma piksel; maskeli) referans tenin parlaklığının ESIK katından koyuysa piksel referans
tene çekilir. Referans: iki elin ten rengi piksellerinin üst yarısının ortancası (yüzün teniyle aynı kaynaktan). Boğum, tırnak
ve parmak arası gölgeleri yüksek geçiren parlaklıktan kalır (DETAY). Ağ, UV, ağırlık, animasyon aynen; doku kendi görünümüne
özgün JPEG nicemlemesiyle yazılır ve erişimciler bayt bayt karşılaştırılır."""
import sys, os, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, JpegImagePlugin
from scipy.ndimage import gaussian_filter, binary_dilation
from glb import oku, acc, yaz
from yan_doku import maske, bufferview_degistir

EL = ("Hand", "Avuc", "Thumb", "Index", "Middle", "Ring", "Pinky")
DETAY = 0.2          # eldivenin kendi parlak/koyu çizgileri tende yara gibi okunuyordu: yalnız izi kalır
PAY = 0.3            # el sayılan en az ağırlık (bilek halkası da)


def arg(argv, ad, v):
    return type(v)(argv[argv.index(ad) + 1]) if ad in argv else v


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    girdi, cikti = argv[0], argv[1]
    yan = arg(argv, "--yan", "L_,R_").split(",")
    esik = arg(argv, "--esik", 0.78)
    j, b = oku(girdi)
    pr = j["meshes"][0]["primitives"][0]
    once = [acc(j, b, i).tobytes() for i in range(len(j["accessors"]))]
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    if j["accessors"][pr["attributes"]["TEXCOORD_0"]].get("normalized"):
        UV /= 65535.0
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    F = acc(j, b, pr["indices"]).ravel().reshape(-1, 3).astype(int)
    ad = [j["nodes"][x]["name"] for x in j["skins"][0]["joints"]]
    bvi = j["images"][0]["bufferView"]
    bv = j["bufferViews"][bvi]
    o = bv.get("byteOffset", 0)
    I = Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]])))
    T = np.asarray(I.convert("RGB")).astype(float)
    h, w = T.shape[:2]
    hepsi, m = np.zeros(len(F), bool), {}
    for y in ("L_", "R_"):
        s = np.array([a.startswith(y) and any(k in a for k in EL) for a in ad])
        m[y] = ((W * s[J]).sum(1)[F] > PAY).all(1)
        hepsi |= m[y]
    baska = maske(UV, F, ~hepsi, w, h)
    lum = T @ np.array([0.3, 0.59, 0.11])
    # Referans ten: iki elin ten tonlu (kırmızı > yeşil > mavi, doygunluk ölçülü) piksellerinin üst yarısı
    el = maske(UV, F, hepsi, w, h) & ~baska
    r, g, bb = T[..., 0], T[..., 1], T[..., 2]
    ten = el & (r > g + 18) & (g > bb + 4) & (r < 3.0 * np.maximum(bb, 1)) & (r > 110)
    q = T[ten]
    ql = lum[ten]
    ref = np.median(q[ql >= np.median(ql)], axis=0)
    ref = ref * 0.96
    rl = ref @ np.array([0.3, 0.59, 0.11])
    print("referans ten", ref.round(), "parlaklık", round(rl))
    Y = T.copy()
    for y in yan:
        M = maske(UV, F, m[y], w, h) & ~baska
        k = M.astype(float)
        sg = arg(argv, "--sigma", 9.0)
        al = gaussian_filter(lum * k, sg) / np.maximum(gaussian_filter(k, sg), 1e-3)
        ay = gaussian_filter(lum * k, 2.0) / np.maximum(gaussian_filter(k, 2.0), 1e-3)
        a = np.clip((esik * rl - al) / (0.22 * rl), 0, 1)
        a = a * a * (3 - 2 * a)
        a2 = np.clip((0.62 * rl - ay) / (0.25 * rl), 0, 1)      # ince koyu leke (parlak alanın içinde)
        a = np.maximum(a, a2 * a2 * (3 - 2 * a2) * 0.85) * M
        det = np.clip(lum / np.maximum(al, 1.0), 0.5, 1.45) ** DETAY
        hedef = ref[None, None] * det[..., None]
        # gölgede ten kızarır: parlaklığı düşük detayda mavi/yeşil biraz daha az
        kz = np.clip(1.0 - det, 0, 0.5)[..., None] * np.array([0.0, 0.12, 0.2])
        hedef = hedef * (1 - kz)
        Y = Y * (1 - a[..., None]) + np.clip(hedef, 0, 255) * a[..., None]
        L2 = Y @ np.array([0.3, 0.59, 0.11])
        print(y, "piksel", int(M.sum()), "boyanan", round(100 * (a[M] > 0.5).mean(), 1), "% ortanca parlaklık", round(np.median(lum[M])), "->", round(np.median(L2[M])))
        # dikişte sızma: maskenin 2 px dışı (başka üçgenin olmayan) en yakın iç renkle dolar
        dis = binary_dilation(M, iterations=2) & ~M & ~baska
        yk = np.stack([gaussian_filter(Y[..., c] * k, 1.5) / np.maximum(gaussian_filter(k, 1.5), 1e-3) for c in range(3)], -1)
        Y[dis] = yk[dis]
    out = Image.fromarray(np.clip(Y + 0.5, 0, 255).astype(np.uint8))
    if "--png" in argv:
        out.save(argv[argv.index("--png") + 1])
    if "--kuru" in argv:
        return 0
    bf = io.BytesIO()
    if I.format == "JPEG":
        out.save(bf, "JPEG", qtables=I.quantization, subsampling=JpegImagePlugin.get_sampling(I))
    else:
        out.save(bf, I.format)
    b = bufferview_degistir(j, b, bvi, bf.getvalue())
    yaz(cikti, j, b)
    j2, b2 = oku(cikti)
    assert all(acc(j2, b2, i).tobytes() == once[i] for i in range(len(once))), "erişimci değişti"
    print("yazıldı", cikti, os.path.getsize(girdi), "->", os.path.getsize(cikti))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
