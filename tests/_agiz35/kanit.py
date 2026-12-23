#!/usr/bin/env python3
"""G35 2. tur teslim şeridi: üstte önce, altta sonra, ardışık kareler (30 kare/sn), JPG kalite 92, 4:4:4, ≤ 700 KB.
  kanit.py --once <dizin> --sonra <dizin> --anahtar K --t0 SN --kirp1 x,y,w,h --kirp2 x,y,w,h --once_ad 0290a63c --cikti s.jpg [--kare 16]
Kırpımlar puanlanan şeritteki kırpımdır (serit.py json'u). Yakın: ×1 kareler. Oyuncu: ortanca ağız yerine oturan, önce kırpımının 0,42'si boyunda kare (iki sürümde aynı kural), tam sayı katı büyütme."""
import argparse, csv, glob, importlib.util, os
from PIL import Image, ImageDraw

sp = importlib.util.spec_from_file_location("s30", os.path.join(os.path.dirname(os.path.abspath(__file__)), "serit30.py"))
S30 = importlib.util.module_from_spec(sp); sp.loader.exec_module(S30); F = S30.S.font


def oku(d, t0, n):
    kip = "yakin" if "_yakin_" in os.path.basename(d.rstrip("/")) else "oyun"
    k = {int(os.path.basename(p).split("_")[-1][:-4]): p for p in glob.glob(os.path.join(d, "kare_%s_*.png" % kip))}
    R = [r for r in csv.DictReader(open(os.path.join(d, "olcu35_%s.csv" % kip))) if int(r["kare"]) in k and float(r["konum"]) >= t0][:n]
    return kip, [(float(r["konum"]), Image.open(k[int(r["kare"])]).convert("RGB"), float(r["ax"]), float(r["ay"])) for r in R]


ap = argparse.ArgumentParser()
for x in ("once", "sonra", "anahtar", "kirp1", "kirp2", "once_ad", "cikti"):
    ap.add_argument("--" + x)
ap.add_argument("--t0", type=float); ap.add_argument("--kare", type=int, default=0)
a = ap.parse_args()
kip = oku(a.once, a.t0, 1)[0]; n = a.kare or (16 if kip == "yakin" else 12)
metin, harf = S30.harfler(a.anahtar); sat = []
for ad, d, kr in (("ÖNCE (%s)" % a.once_ad, a.once, a.kirp1), ("SONRA (2. tur, son sürüm)", a.sonra, a.kirp2)):
    x, y, w, h = [int(v) for v in kr.split(",")]; K = oku(d, a.t0, n)[1]
    if kip == "oyun":
        s = K[0][1].width / 1280; o = lambda i: sorted(q[i] for q in K)[len(K) // 2] * s; w = h = int(0.42 * [int(v) for v in a.kirp1.split(",")][2])
        x, y = int(o(2) - w / 2), int(o(3) - 0.62 * h); k = max(1, round(260 / w)); fw, fh = w * k, h * k
    else:
        fw = fh = 240
    P = Image.new("RGB", (n * (fw + 2), 34 + fh + 40), (24, 24, 28)); D = ImageDraw.Draw(P)
    D.text((8, 6), ad, fill=(255, 225, 110), font=F(18))
    for j, (t, im, _x, _y) in enumerate(K):
        P.paste(im.crop((x, y, x + w, y + h)).resize((fw, fh), Image.NEAREST if kip == "oyun" else Image.LANCZOS), (j * (fw + 2), 34))
        D.text((j * (fw + 2) + 4, 36 + fh), "%.2f s" % t, fill=(170, 170, 170), font=F(13))
        D.text((j * (fw + 2) + 4, 52 + fh), S30.S.harf_an(harf, t), fill=(255, 255, 255), font=F(16))
    sat.append(P)
W = Image.new("RGB", (max(s.width for s in sat), 30 + sum(s.height for s in sat)), (60, 60, 68))
im0 = oku(a.once, a.t0, 1)[1][0][1]
ImageDraw.Draw(W).text((8, 6), "%s | %s | ardışık %d kare, 30 kare/sn%s" % (a.anahtar, metin, n, "" if kip == "yakin" else " | %d×%d oyuncu görüntüsü, ağız çevresi, ×%d" % (*im0.size, k)), fill=(230, 230, 230), font=F(17))
W.paste(sat[0], (0, 30)); W.paste(sat[1], (0, 30 + sat[0].height))
kal = 92; W.save(a.cikti, quality=kal, subsampling=0)
if os.path.getsize(a.cikti) > 700 * 1024:          # kaliteyi değil kare sayısını düşür
    print("KANIT35 UYARI %s %d KB > 700: --kare küçült" % (a.cikti, os.path.getsize(a.cikti) // 1024))
print("KANIT35", a.cikti, W.size, os.path.getsize(a.cikti) // 1024, "KB")
