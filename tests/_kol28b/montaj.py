#!/usr/bin/env python3
"""montaj.py <hedef.jpg> <başlık> <kare1.png> [<kare2.png> ...] [--sutun=N] [--en=1920]
Kareleri yan yana (sütun sayısı kadar) dizer, her birinin üstüne dosya adını yazar; JPEG q88. Tam boy için tek kare ver."""
import sys, os
from PIL import Image, ImageDraw


def main():
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    sutun = 2
    en = None
    for x in sys.argv[1:]:
        if x.startswith("--sutun="):
            sutun = int(x.split("=")[1])
        elif x.startswith("--en="):
            en = int(x.split("=")[1])
    hedef, baslik, kareler = a[0], a[1], a[2:]
    ims = [Image.open(k).convert("RGB") for k in kareler]
    w, h = ims[0].size
    if en is None:
        en = w * min(sutun, len(ims))
    olc = en / (w * min(sutun, len(ims)))
    kw, kh = int(w * olc), int(h * olc)
    satir = (len(ims) + sutun - 1) // sutun
    W = Image.new("RGB", (kw * min(sutun, len(ims)), kh * satir + 28), "white")
    d = ImageDraw.Draw(W)
    d.text((8, 6), baslik, fill=(0, 0, 0))
    for i, im in enumerate(ims):
        x, y = (i % sutun) * kw, 28 + (i // sutun) * kh
        W.paste(im.resize((kw, kh), Image.LANCZOS), (x, y))
        d.rectangle([x + 4, y + 4, x + 8 + 7 * len(os.path.basename(kareler[i])), y + 20], fill=(255, 255, 255))
        d.text((x + 6, y + 6), os.path.basename(kareler[i]), fill=(0, 0, 0))
    os.makedirs(os.path.dirname(hedef) or ".", exist_ok=True)
    W.save(hedef, "JPEG", quality=88)


if __name__ == "__main__":
    main()
