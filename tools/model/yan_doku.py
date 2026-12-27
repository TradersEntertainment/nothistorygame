#!/usr/bin/env python3
"""yan_doku.py <girdi.glb> <cikti.glb> [--kusak] [--zmin 0.06] [--xmax 0.04] [--y0 0.50] [--y1 0.72] [--png <yol>] [--kuru]
Gövdenin koltuk altı YAN yüzündeki iç entari yeşilini (--kusak ile altındaki haki kuşak bandını da) dokuda dış kaftanın
sırt brokarıyla doldurur. Fatih (0.99.144 inceleme15, 28o_fatih_konus_3yan/2oyuncu: "yeşil iç kaftan dış kaftanın
yanından taşıyor"): Tripo gövdenin koltuk altı yan yüzünü (y %61-69 H, |z| ~0,095, x -0,07..+0,03) iç entarinin yeşiliyle
boyamış; A-pozda bu yüzü geniş sarkık dış yen örtüyor, atlıda kol dizgine öne-içe gidince yen kolla gidiyor ve yeşil yüz
arkadan görünüyor (binici, yakın arka 3/4: R 3628, L 6375 px). Kök doku: GDeri EN'i kapatılınca açıklık BÜYÜYOR.
Seçim: ağ uzayında (y yukarı, ön +x, yanlar ±z) yan yüz üçgenleri: |z| > zmin, x < xmax, boy oranı y0..y1, kol kemiklerine
payı < 0,5; bunlardan rengi yeşil olanlar (--kusak: ve haki kuşak). Ön patın yeşili (|z| < zmin, kaftanın önden görünen
iç entarisi) dokunulmaz; UV'de seçilenle çakışan ön pikselleri de dışlanır.
Dolgu: seçilen üçgenlerin UV maskesi (1 px genişletilmiş) bağlı adalara ayrılır; her ada için sırt panelindeki turuncu
brokar üçgenlerinin (x < -0,04, kol payı < 0,3) maskesinde adayı en çok örten kaydırma aranır (sabit tohumlu 400 deneme)
ve pikseller oradan kopyalanır: desen ve ışık korunur, dikiş çizgisi oluşmaz.
Doku GLB'deki görüntünün KENDİ bufferView'ına yazılır (BIN yeniden paketlenir, ölü veri kalmaz); JPEG özgün dokunun
nicemleme tabloları ve alt örneklemesiyle kodlanır (dokunulmayan bölgede yeniden kodlama kaybı en az). Ağ, UV, iskelet,
ağırlık ve animasyonlar aynen kalır: yazımdan sonra tüm erişimciler girdiyle bayt bayt karşılaştırılır.
--png: doldurulmuş dokuyu ayrıca PNG olarak yazar (denetim). --kuru: yalnız sayıları yazar, GLB yazmaz.
Ölçüm (w16-d fb_dene.py, binici pozu z-tampon): görünen yeşil px R/L 3628/6375 -> 0/0."""
import sys, os, io
from collections import deque
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, JpegImagePlugin
from glb import oku, acc, yaz

KOL = ["Upperarm", "Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky"]
# Bir adanın sırt brokarında aranan kaydırma sayısı; örtüşme ~1'e varınca erken biter (Fatih --kusak: 31 adanın hepsi ≥0,999)
DENEME = 400


def arg(argv, ad, v):
    return type(v)(argv[argv.index(ad) + 1]) if ad in argv else v


def yesil_mi(c):
    # İç entari yeşili: yeşil kırmızıdan belirgin yüksek, maviden çok düşük değil (koyu gölgeli yeşil dahil). Sırt brokarı
    # (turuncu-kırmızı), kürk (kahve) ve sarık (beyaz) yeşil sayılmaz.
    r, g, b = c[:, 0], c[:, 1], c[:, 2]
    return (g > r + 12) & (g > b - 25) & (g > 35)


def maske(UV, IX, sec, w_, h_):
    m = Image.new("L", (w_, h_), 0)
    dm = ImageDraw.Draw(m)
    for tri in IX[sec]:
        dm.polygon([(u * w_, v * h_) for u, v in UV[tri]], fill=255, outline=255)
    return np.array(m) > 0


def adalar(m):
    """4-komşu bağlı bileşen etiketleri (0 = boş) ve ada sayısı."""
    h_, w_ = m.shape
    et = np.zeros(m.shape, int)
    n = 0
    for (yy, xx) in zip(*np.nonzero(m)):
        if et[yy, xx]:
            continue
        n += 1
        q = deque([(yy, xx)])
        et[yy, xx] = n
        while q:
            a, b = q.popleft()
            for da, db in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                u, v = a + da, b + db
                if 0 <= u < h_ and 0 <= v < w_ and m[u, v] and not et[u, v]:
                    et[u, v] = n
                    q.append((u, v))
    return et, n


def bufferview_degistir(j, b, bvi, veri):
    """bvi görünümünün baytlarını `veri` ile değiştirir; BIN, görünümler özgün sırasıyla (4 bayt hizalı) yeniden paketlenir.
    Erişimci ofsetleri görünüme göreli olduğundan değişmez. Paylaşılan ya da üst üste binen görünüm varsa durur."""
    bvs = j["bufferViews"]
    assert all(bv.get("buffer", 0) == 0 for bv in bvs) and len(j["buffers"]) == 1
    sira = sorted(range(len(bvs)), key=lambda i: bvs[i].get("byteOffset", 0))
    son = 0
    for i in sira:
        assert bvs[i].get("byteOffset", 0) >= son, "üst üste binen bufferView %d" % i
        son = bvs[i].get("byteOffset", 0) + bvs[i]["byteLength"]
    yeni = bytearray()
    for i in sira:
        bv = bvs[i]
        o = bv.get("byteOffset", 0)
        parca = veri if i == bvi else bytes(b[o:o + bv["byteLength"]])
        while len(yeni) % 4:
            yeni.append(0)
        bv["byteOffset"] = len(yeni)
        bv["byteLength"] = len(parca)
        yeni.extend(parca)
    return yeni


def main(argv):
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0
    if len(argv) < 2 or argv[0].startswith("--"):
        print(__doc__)
        return 2
    girdi, cikti = argv[0], argv[1]
    zmin = arg(argv, "--zmin", 0.06)
    xmax = arg(argv, "--xmax", 0.04)
    y0 = arg(argv, "--y0", 0.50)
    y1 = arg(argv, "--y1", 0.72)
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    IX = acc(j, b, pr["indices"]).astype(int).reshape(-1, 3)
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    kol = [k for k, a in enumerate(ad) if any(p in a for p in KOL)]
    kw = (np.isin(J, kol) * W).sum(1)
    ti = j["materials"][pr["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    imj = j["images"][j["textures"][ti]["source"]]
    bvi = imj["bufferView"]
    assert sum(1 for im in j["images"] if im.get("bufferView") == bvi) == 1, "görüntü görünümü paylaşılıyor"
    bv = j["bufferViews"][bvi]
    o = bv.get("byteOffset", 0)
    kaynak_doku = Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]])))
    px = np.array(kaynak_doku.convert("RGB")).astype(float)
    h_, w_ = px.shape[:2]
    uvc = UV[IX].mean(1)
    tc = px[np.clip((uvc[:, 1] * h_).astype(int), 0, h_ - 1), np.clip((uvc[:, 0] * w_).astype(int), 0, w_ - 1)]
    Hh = V[:, 1].max() - V[:, 1].min()
    yv = (V[:, 1] - V[:, 1].min()) / Hh
    c = V[IX].mean(1)
    yc = yv[IX].mean(1)
    G = yesil_mi(tc)
    turuncu = (tc[:, 0] > tc[:, 1] + 40) & (tc[:, 0] > 120) & ~G
    # Haki kuşak: kırmızı ≈ yeşil, mavi düşük, koyu
    kusak = (np.abs(tc[:, 0] - tc[:, 1]) < 40) & (tc[:, 2] < tc[:, 1] - 10) & (tc.mean(1) < 150) & ~turuncu & ~G
    yan = (np.abs(c[:, 2]) > zmin) & (c[:, 0] < xmax) & (yc > y0) & (yc < y1) & (kw[IX].max(1) < 0.5)
    sec = yan & (G | (kusak if "--kusak" in argv else False))
    on = G & ~yan
    kaynak = turuncu & (c[:, 0] < -0.04) & (yc > 0.45) & (yc < 0.75) & (kw[IX].max(1) < 0.3)
    print("YANDOKU yan yeşil %d, kuşak %d, seçilen %d üçgen; ön yeşil %d; kaynak sırt %d"
          % ((yan & G).sum(), (yan & kusak).sum(), sec.sum(), on.sum(), kaynak.sum()))
    if not sec.any() or not kaynak.any():
        print("YANDOKU seçilen ya da kaynak yok: yazılmadı")
        return 1
    mh = maske(UV, IX, sec, w_, h_)
    mo = maske(UV, IX, on, w_, h_)
    mk = maske(UV, IX, kaynak, w_, h_)
    print("YANDOKU UV çakışma: hedef∩ön %d px (hedef %d px)" % ((mh & mo).sum(), mh.sum()))
    # Üçgen kenarlarında doku süzgecinin karıştırdığı bir piksellik halka da dolsun; ön pat pikselleri hariç
    mh2 = mh.copy()
    mh2[1:] |= mh[:-1]
    mh2[:-1] |= mh[1:]
    mh2[:, 1:] |= mh[:, :-1]
    mh2[:, :-1] |= mh[:, 1:]
    mh2 &= ~mo
    et, n = adalar(mh2)
    p2 = px.copy()
    ky, kx = np.nonzero(mk)
    for i in range(1, n + 1):
        yy, xx = np.nonzero(et == i)
        en_iyi = (-1.0, 0, 0)
        for s in range(DENEME):
            r = np.random.default_rng(1000 * i + s).integers(len(ky))
            dy, dx = ky[r] - int(yy.mean()), kx[r] - int(xx.mean())
            ty, tx = yy + dy, xx + dx
            ok = (ty >= 0) & (ty < h_) & (tx >= 0) & (tx < w_)
            ort = ok.copy()
            ort[ok] = mk[ty[ok], tx[ok]]
            if ort.mean() > en_iyi[0]:
                en_iyi = (ort.mean(), dy, dx)
            if en_iyi[0] > 0.999:
                break
        _, dy, dx = en_iyi
        ty, tx = np.clip(yy + dy, 0, h_ - 1), np.clip(xx + dx, 0, w_ - 1)
        p2[yy, xx] = px[ty, tx]
        print("YANDOKU ada %d: %d px, kaynak örtüşme %.3f" % (i, len(yy), en_iyi[0]))
    out = Image.fromarray(p2.astype(np.uint8))
    if "--png" in argv:
        out.save(arg(argv, "--png", ""))
    if "--kuru" in argv:
        print("YANDOKU kuru: yazılmadı")
        return 0
    buf = io.BytesIO()
    if kaynak_doku.format == "JPEG":
        out.save(buf, "JPEG", qtables=kaynak_doku.quantization, subsampling=JpegImagePlugin.get_sampling(kaynak_doku))
        imj["mimeType"] = "image/jpeg"
    else:
        out.save(buf, "PNG")
        imj["mimeType"] = "image/png"
    veri = buf.getvalue()
    eski_bayt = bv["byteLength"]
    eski = {i: acc(j, b, i).tobytes() for i in range(len(j["accessors"]))}
    b2 = bufferview_degistir(j, b, bvi, veri)
    yaz(cikti, j, b2)
    # Denetim: doku dışında hiçbir veri değişmemeli
    j3, b3 = oku(cikti)
    fark = [i for i in range(len(j3["accessors"])) if acc(j3, b3, i).tobytes() != eski[i]]
    assert not fark, "erişimci değişti: %s" % fark[:8]
    print("YANDOKU doku %d -> %d bayt, BIN %d -> %d; %d erişimci aynı -> %s"
          % (eski_bayt, len(veri), len(b), len(b2), len(eski), cikti))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
