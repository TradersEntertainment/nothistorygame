# arama2.py : gelen arama ekranı, uzaktan okunur düzen (büyük yüz, iki satır ad, büyük düğmeler). Yüz, eski arama.png'den alınır → <2>
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
A, FO, C = sys.argv[1:4]; W, H, S = 720, 1512, 2; e = Image.open(A).convert("RGB"); r0 = 163
yuz = e.crop((360-r0, 540-r0, 360+r0, 540+r0)); im = Image.new("RGB", (W*S, H*S)); d = ImageDraw.Draw(im)
for y in range(H*S): k = y/(H*S); d.line([(0, y), (W*S, y)], fill=tuple(int(a+(b-a)*k) for a, b in zip((20, 58, 78), (38, 116, 98))))
cx, cy, r = 360*S, 395*S, 222*S; hal = Image.new("L", im.size, 0); hd = ImageDraw.Draw(hal)
for k, a in ((1.42, 34), (1.24, 60), (1.09, 100)): q = int(r*k); hd.ellipse((cx-q, cy-q, cx+q, cy+q), fill=a)
im.paste(Image.new("RGB", im.size, (140, 230, 185)), (0, 0), hal); m = Image.new("L", (2*r, 2*r), 0); ImageDraw.Draw(m).ellipse((0, 0, 2*r-1, 2*r-1), fill=255)
im.paste(yuz.resize((2*r, 2*r), Image.LANCZOS), (cx-r, cy-r), m); d = ImageDraw.Draw(im); d.ellipse((cx-r, cy-r, cx+r, cy+r), outline=(244, 252, 248), width=9*S)
for t, y in (("HİKMET", 775), ("AMCA", 930)): d.text((360*S, y*S), t, font=ImageFont.truetype(FO, 158*S), fill=(255, 255, 255), anchor="mm")
d.text((52*S, 58*S), "03:00", font=ImageFont.truetype(FO, 50*S), fill=(236, 246, 240), anchor="lm")
def ahize(ax, ay, renk, don):
    q = 122*S; d.ellipse((ax*S-q, ay*S-q, ax*S+q, ay*S+q), fill=renk); g = Image.new("L", (4*q, 4*q), 0); k = ImageDraw.Draw(g); c = 2*q; b = 1.32
    k.arc((c-58*S*b, c-34*S*b, c+58*S*b, c+82*S*b), 200, 340, fill=255, width=int(27*S*b))
    for s in (-1, 1): k.rounded_rectangle((c+s*47*S*b-21*S*b, c-8*S*b, c+s*47*S*b+21*S*b, c+27*S*b), 9*S, fill=255)
    g = g.rotate(don, resample=Image.BICUBIC); im.paste(Image.new("RGB", g.size, (255, 255, 255)), (int(ax*S-c), int(ay*S-c)), g)
ahize(182, 1262, (224, 48, 42), 0); ahize(538, 1262, (44, 190, 94), 135)
im = im.resize((W, H), Image.LANCZOS); k = Image.new("L", (W*4, H*4), 0); ImageDraw.Draw(k).rounded_rectangle((0, 0, W*4-1, H*4-1), 230, fill=255)
son = Image.new("RGB", (W, H)); son.paste(im, (0, 0), k.resize((W, H), Image.LANCZOS)); son.save(C)
