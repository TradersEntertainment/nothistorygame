#!/usr/bin/env python3
"""G34: kare dizisinden ardışık 12 karelik şerit (2 satır × 6). Kullanım: serit.py <kare dizini> <çıktı.jpg> [başlangıç]
Başlangıç verilmezse kişinin en çok hareket ettiği bölümden (dizinin %35'i) alınır. Kareler 1600×600 (sol: ayağa yakın,
sağ: oyun kamerası); şeritte her kare 800×300'e küçülür, kare numarası köşede."""
import sys, os
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
fs = sorted(f for f in os.listdir(d) if f.endswith(".jpg"))
n = len(fs)
bas = int(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3] else max(0, int(n * 0.35))
adim = int(sys.argv[4]) if len(sys.argv) > 4 else 2
sec = [fs[min(n - 1, bas + i * adim)] for i in range(12)]
W, H = 800, 300
im = Image.new("RGB", (W * 3, H * 4), "white")
for i, f in enumerate(sec):
    k = Image.open(os.path.join(d, f)).convert("RGB").resize((W, H))
    ImageDraw.Draw(k).text((W - 60, H - 16), f[1:5], fill=(0, 0, 0))
    im.paste(k, ((i % 3) * W, (i // 3) * H))
im.save(out, quality=82)
print(out, n, bas)
