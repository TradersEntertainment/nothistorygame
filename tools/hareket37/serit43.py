# Yan şerit montajı (tests/_g37/serit43.gd kareleri). Kullanım: serit43.py <dizin> [önek]
# <dizin>/<kip>_<model>/{tam,ayak}_<kk>.jpg -> <dizin>/serit_<kip>_<model>_<aci>.jpg (4 sütun)
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
kok = sys.argv[1]; on = sys.argv[2] if len(sys.argv) > 2 else ""; fps = float(sys.argv[3]) if len(sys.argv) > 3 else 15.0
f = ImageFont.truetype(F, 20) if os.path.exists(F) else ImageFont.load_default()
for d in sorted(glob.glob(os.path.join(kok, on + "*", ""))):
    ad = os.path.basename(d.rstrip("/"))
    for aci in ("tam", "ayak", "on34"):
        y = sorted(glob.glob(os.path.join(d, aci + "_*.jpg")))
        if not y:
            continue
        im = [Image.open(p).convert("RGB") for p in y]
        w, h = im[0].size
        s = 2 if w > 2.2 * h else 4      # yatık kareler iki sütun
        o = Image.new("RGB", (w * s, h * ((len(im) + s - 1) // s)), (20, 20, 20))
        dr = ImageDraw.Draw(o)
        for i, m in enumerate(im):
            x0, y0 = (i % s) * w, (i // s) * h
            o.paste(m, (x0, y0))
            dr.rectangle((x0 + 4, y0 + 4, x0 + 128, y0 + 30), fill=(0, 0, 0))
            dr.text((x0 + 8, y0 + 6), "#%d %.2fs" % (i, i / fps), font=f, fill=(255, 255, 0))
            dr.rectangle((x0, y0, x0 + w - 1, y0 + h - 1), outline=(60, 60, 60))
        h_ = os.path.join(kok, "serit_%s_%s.jpg" % (ad, aci))
        o.save(h_, quality=88)
