#!/usr/bin/env python3
"""G33f: poz.gd karelerini (poz_<VİZEM>.png) etiketli ızgaraya dizer. izgara.py <dizin> <çıktı.png> [sütun=4] [ölçek=1]"""
import os, sys
from PIL import Image, ImageDraw
SIRA = ["DINLENME", "ACIK", "GENIS_E", "GENIS_I", "YUVARLAK_O", "YUVARLAK_U", "KAPALI", "ORTA", "F", "DIS"]
d, out = sys.argv[1], sys.argv[2]
sut = int(sys.argv[3]) if len(sys.argv) > 3 else 4
olc = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
ims = [(p, Image.open(os.path.join(d, "poz_%s.png" % p))) for p in SIRA if os.path.exists(os.path.join(d, "poz_%s.png" % p))]
w, h = ims[0][1].size
w, h = int(w * olc), int(h * olc)
sat = (len(ims) + sut - 1) // sut
g = Image.new("RGB", (w * sut, (h + 18) * sat), (20, 20, 24))
dr = ImageDraw.Draw(g)
for i, (p, im) in enumerate(ims):
    x, y = (i % sut) * w, (i // sut) * (h + 18)
    g.paste(im.resize((w, h)), (x, y))
    dr.text((x + 4, y + h + 3), p, fill=(230, 230, 230))
g.save(out)
