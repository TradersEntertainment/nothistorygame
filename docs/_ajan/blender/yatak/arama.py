# Gelen arama ekranı: arama.py <hikmet_karesi.jpg> <font.ttf> -> out/arama.png
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W, H, S = 720, 1512, 2
kare, font = sys.argv[1], sys.argv[2]
im = Image.new("RGB", (W * S, H * S))
d = ImageDraw.Draw(im)
for y in range(H * S):
    k = y / (H * S)
    d.line([(0, y), (W * S, y)], fill=tuple(int(a + (b - a) * k) for a, b in zip((14, 30, 40), (30, 74, 66))))
# arka plan: aynı fotoğraf, büyütülmüş ve bulanık
f = Image.open(kare).convert("RGB")
yuz = f.crop((590, 215, 1050, 675))
bg = yuz.resize((H * S, H * S), Image.BICUBIC).filter(ImageFilter.GaussianBlur(120)).crop(((H - W) * S // 2, 0, (H + W) * S // 2, H * S))
im = Image.blend(im, bg, 0.30)
d = ImageDraw.Draw(im)
cx, cy, r = 360 * S, 540 * S, 170 * S
hal = Image.new("L", im.size, 0)
hd = ImageDraw.Draw(hal)
for k, a in ((1.55, 26), (1.32, 44), (1.12, 80)):
    q = int(r * k)
    hd.ellipse((cx - q, cy - q, cx + q, cy + q), fill=a)
im.paste(Image.new("RGB", im.size, (120, 215, 165)), (0, 0), hal)
m = Image.new("L", (2 * r, 2 * r), 0)
ImageDraw.Draw(m).ellipse((0, 0, 2 * r - 1, 2 * r - 1), fill=255)
im.paste(yuz.resize((2 * r, 2 * r), Image.LANCZOS), (cx - r, cy - r), m)
d = ImageDraw.Draw(im)
d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(240, 250, 244), width=5 * S)
def yaz(t, x, y, b, renk, orta=True):
    fo = ImageFont.truetype(font, b * S)
    d.text((x * S, y * S), t, font=fo, fill=renk, anchor="mm" if orta else "lm")
yaz("03:00", 48, 50, 42, (232, 244, 238), False)
yaz("HİKMET AMCA", 360, 850, 88, (250, 255, 252))
for i in range(3):
    x = (328 + 32 * i) * S
    d.ellipse((x - 8 * S, 935 * S, x + 8 * S, 951 * S), fill=(190, 225, 208))
for i, h in enumerate((8, 16, 24, 32)):
    d.rounded_rectangle(((532 + 17 * i) * S, (66 - h) * S, (543 + 17 * i) * S, 66 * S), 2 * S, fill=(232, 244, 238))
d.rounded_rectangle((612 * S, 36 * S, 668 * S, 66 * S), 7 * S, outline=(232, 244, 238), width=3 * S)
d.rounded_rectangle((618 * S, 42 * S, 646 * S, 60 * S), 3 * S, fill=(232, 244, 238))
d.rounded_rectangle((670 * S, 45 * S, 675 * S, 57 * S), 2 * S, fill=(232, 244, 238))
def ahize(ax, ay, renk, don):
    q = 92 * S
    d.ellipse((ax * S - q, ay * S - q, ax * S + q, ay * S + q), fill=renk)
    g = Image.new("L", (4 * q, 4 * q), 0)
    k = ImageDraw.Draw(g); c = 2 * q
    k.arc((c - 58 * S, c - 34 * S, c + 58 * S, c + 82 * S), 200, 340, fill=255, width=25 * S)
    for s in (-1, 1):
        k.rounded_rectangle((c + s * 47 * S - 21 * S, c - 8 * S, c + s * 47 * S + 21 * S, c + 27 * S), 9 * S, fill=255)
    g = g.rotate(don, resample=Image.BICUBIC)
    im.paste(Image.new("RGB", g.size, (255, 255, 255)), (ax * S - c, ay * S - c), g)
ahize(190, 1290, (214, 50, 44), 0)
ahize(530, 1290, (46, 178, 92), 135)
im = im.resize((W, H), Image.LANCZOS)
k = Image.new("L", (W * 4, H * 4), 0)
ImageDraw.Draw(k).rounded_rectangle((0, 0, W * 4 - 1, H * 4 - 1), 230, fill=255)
son = Image.new("RGB", (W, H)); son.paste(im, (0, 0), k.resize((W, H), Image.LANCZOS))
son.save("/root/is/blender/yatak/out/arama.png")
