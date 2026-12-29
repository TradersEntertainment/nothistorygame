# Kareleri yan yana koyar (göz denetimi): python alet/pafta.py <çıktı.jpg> <sütun> <kare1> <kare2> …   ('*' de olur)
import sys, glob, os
from PIL import Image, ImageDraw
cik, sut, l = sys.argv[1], int(sys.argv[2]), [y for a in sys.argv[3:] for y in (sorted(glob.glob(a)) or [a])]
ims = [Image.open(a).convert('RGB') for a in l]
W = 1920 // sut; H = max(im.height * W // im.width for im in ims); n = -(-len(ims) // sut)
o = Image.new('RGB', (W * sut, H * n))
for i, im in enumerate(ims):
    im = im.resize((W, im.height * W // im.width), Image.LANCZOS); d = ImageDraw.Draw(im); t = os.path.basename(l[i])
    d.rectangle((0, 0, 7 * len(t) + 8, 16), fill='black'); d.text((4, 3), t, fill='white'); o.paste(im, (i % sut * W, i // sut * H))
o.save(cik, quality=85); print(cik, len(ims), 'kare')
