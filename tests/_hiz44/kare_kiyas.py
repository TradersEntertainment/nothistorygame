#!/usr/bin/env python3
"""HIZ 44: iki dizindeki aynı adlı kareleri piksel piksel karşılaştırır (hiz.tscn mod=kare). Fark varsa çıkış 1.
kare_kiyas.py eski/ yeni/"""
import glob, os, sys
from PIL import Image, ImageChops

e, y = sys.argv[1:3]
ad = sorted(os.path.basename(x) for x in glob.glob(e + "/*.png"))
bas = sorted(os.path.basename(x) for x in glob.glob(y + "/*.png"))
if ad != bas or not ad:
    sys.exit("KARE GECERSIZ: dosyalar ayni degil (%d / %d)" % (len(ad), len(bas)))
kotu, ayni, dolu = 0, 0, 0
for a in ad:
    p, q = Image.open(os.path.join(e, a)).convert("RGB"), Image.open(os.path.join(y, a)).convert("RGB")
    dolu += len(p.getcolors(1 << 24) or []) > 200      # boş kare "aynı" sayılmasın
    d = ImageChops.difference(p, q)
    if d.getbbox() is None:
        ayni += 1
        continue
    h = d.convert("L").histogram()
    n = sum(h[1:])
    m = max(x[1] for x in d.getextrema())
    kotu = max(kotu, m)
    print("%s: %d piksel farkli, en cok %d/255" % (a, n, m))
print("KARE %s kare=%d ayni=%d dolu=%d en_cok=%d/255" % ("PASS" if ayni == len(ad) == dolu else "HATA", len(ad), ayni, dolu, kotu))
sys.exit(0 if ayni == len(ad) == dolu else 1)
