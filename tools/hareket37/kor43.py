# Kör puanlama şeritleri: kor43.py <cikti> <kod=kare_dizini>...   (kare_dizini: tamyan_kk/ayakyan_kk ya da tam_kk/ayak_kk jpg)
# <cikti>/<kod>_{tam,ayak}.jpg: yalnız kare no ve süre yazar; sürüm, kişi ve ölçü yazmaz.
import glob, json, os, sys
from PIL import Image, ImageDraw, ImageFont
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
f = ImageFont.truetype(F, 18)
cik = sys.argv[1]; os.makedirs(cik, exist_ok=True)
for a in sys.argv[2:]:
    kod, d = a.split("=", 1)
    zam = {}
    if os.path.exists(os.path.join(d, "meta.json")):
        zam = {k["k"]: k["t"] for k in json.load(open(os.path.join(d, "meta.json")))["kareler"]}
    for aci in ("tam", "ayak"):
        y = sorted(glob.glob(os.path.join(d, aci + "yan_[0-9][0-9].jpg"))) or sorted(glob.glob(os.path.join(d, aci + "_[0-9][0-9].jpg")))
        if not y:
            continue
        im = [Image.open(p).convert("RGB") for p in y]
        w, h = im[0].size
        # Gece sahnesi: ayak seçilsin diye yalnız parlaklık açılır (bütün karelere aynı gama; önce/sonra aynı kural)
        ort = sum(sum(i * n for i, n in enumerate(m.convert("L").resize((64, 48)).histogram())) / 3072.0 for m in im) / len(im)
        if ort < 75:
            import math
            ga = max(0.45, math.log(95 / 255.0) / math.log(max(ort, 8) / 255.0))
            tb = [int(255 * (v / 255.0) ** ga + 0.5) for v in range(256)] * 3
            im = [m.point(tb) for m in im]
        s = 2 if w > 2.2 * h else (3 if w > 1.5 * h else 4)
        g = min(1.0, 2200 / (w * s)); w2, h2 = int(w * g), int(h * g)
        o = Image.new("RGB", (w2 * s, h2 * ((len(im) + s - 1) // s)))
        dr = ImageDraw.Draw(o)
        for i, m in enumerate(im):
            x, yy = (i % s) * w2, (i // s) * h2
            o.paste(m.resize((w2, h2), Image.LANCZOS), (x, yy))
            dr.rectangle((x + 3, yy + 3, x + 112, yy + 26), fill=(0, 0, 0))
            dr.text((x + 7, yy + 5), "#%d %.2fs" % (i, zam.get(i, i / 15.0)), font=f, fill=(255, 255, 0))
            dr.rectangle((x, yy, x + w2 - 1, yy + h2 - 1), outline=(60, 60, 60))
        o.save(os.path.join(cik, "%s_%s.jpg" % (kod, aci)), quality=86)
