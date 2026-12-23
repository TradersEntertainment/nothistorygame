# ozet_sayfa.py <cikti.jpg> <gen> <tamyan|ayakyan> <etiket/dizin>...: her dizinin 6 karesini bir satıra koyar
import sys, glob, os
from PIL import Image, ImageDraw
cik, gen, aci = sys.argv[1], int(sys.argv[2]), sys.argv[3]; sat = []
for x in sys.argv[4:]:
    e, a = x.split("/", 1); f = sorted(glob.glob("/root/is/w43/dizi/%s/kare/%s/*%s*" % (e, a, aci)))
    f = [y for y in f if y.endswith((".jpg", ".png"))]
    if not f: print("yok", x); continue
    k = [f[int(i * (len(f) - 1) / 5)] for i in range(6)]
    im = [Image.open(y).convert("RGB") for y in k]; w = gen // 6; h = int(w * im[0].height / im[0].width)
    s = Image.new("RGB", (gen, h + 14)); ImageDraw.Draw(s).text((3, 1), x, fill=(255, 255, 0))
    for i, m in enumerate(im): s.paste(m.resize((w, h)), (i * w, 14))
    sat.append(s)
o = Image.new("RGB", (gen, sum(s.height for s in sat))); y = 0
for s in sat: o.paste(s, (0, y)); y += s.height
o.save(cik, quality=88); print(o.size)
