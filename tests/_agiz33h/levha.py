#!/usr/bin/env python3
"""G33h: poz karelerini (tests/_agiz33h/poz.sh çıktısı) tek levhaya dizer. Birden çok dizin alt alta (önce/sonra).
python3 -I tests/_agiz33h/levha.py <çıktı.png> <dizin> [dizin...] [--pozlar=ACIK,GENIS_E,...] [--olcek=1.0]"""
import sys, os
from PIL import Image, ImageDraw
arg = [a for a in sys.argv[1:] if not a.startswith("--")]
poz = next((a[9:] for a in sys.argv[1:] if a.startswith("--pozlar=")), "ACIK,GENIS_E,GENIS_I,YUVARLAK_O,YUVARLAK_U,ORTA,DIS,KAPALI").split(",")
ol = float(next((a[8:] for a in sys.argv[1:] if a.startswith("--olcek=")), "1"))
cik, dz = arg[0], arg[1:]
sat = []
for d in dz:
    ims = []
    for p in poz:
        f = os.path.join(d, "poz_%s.png" % p)
        ims.append(Image.open(f).convert("RGB") if os.path.exists(f) else Image.new("RGB", (360, 270), (40, 0, 40)))
    sat.append(ims)
w = int(360 * ol); h = int(270 * ol)
o = Image.new("RGB", (w * len(poz), (h + 14) * len(sat)), (20, 20, 24))
dr = ImageDraw.Draw(o)
for r, ims in enumerate(sat):
    for c, im in enumerate(ims):
        o.paste(im.resize((w, h)), (c * w, r * (h + 14) + 14))
        dr.text((c * w + 4, r * (h + 14)), "%s %s" % (os.path.basename(dz[r].rstrip("/")), poz[c]), fill=(230, 230, 230))
o.save(cik)
print(cik, o.size)
