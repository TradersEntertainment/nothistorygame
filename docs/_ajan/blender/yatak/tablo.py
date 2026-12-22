# tablo.py <çıkış.jpg> <sütun> kareler... : bakış tablosu
import sys; from PIL import Image
L = [Image.open(f).convert("RGB") for f in sys.argv[3:]]; c = int(sys.argv[2]); w, h = L[0].size; im = Image.new("RGB", (w*c, h*((len(L)+c-1)//c)))
for i, a in enumerate(L): im.paste(a.resize((w, h)), ((i % c)*w, (i//c)*h))
im.save(sys.argv[1], quality=88)
