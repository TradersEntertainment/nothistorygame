"""Kareleri tek resimde yan yana koyar: python yan_yana.py çıktı.jpg sütun küçültme kare1 kare2 …  (hareket bakmak için)"""
import sys
from PIL import Image
c, n, k = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
im = [Image.open(x).convert('RGB') for x in sys.argv[4:]]
w, h = int(im[0].width * k), int(im[0].height * k)
o = Image.new('RGB', (w * n, h * ((len(im) + n - 1) // n)))
for i, x in enumerate(im): o.paste(x.resize((w, h), Image.LANCZOS), (i % n * w, i // n * h))
o.save(c, quality=90)
