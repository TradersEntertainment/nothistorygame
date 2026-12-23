#!/usr/bin/env python3
"""Kör turun şeritlerini gözle bakılacak önce/sonra karelerine çevirir (üst satırlar önce, alt satırlar sonra; dosya başına en çok 700 KB JPG).
  python3 tests/_agiz35/kare_ver.py <tur dizini> <çıktı dizini> [ad …]"""
import json, os, sys
from PIL import Image

tur, cik, adlar = sys.argv[1], sys.argv[2], sys.argv[3:]
an = json.load(open(os.path.join(tur, "anahtar.json"))); os.makedirs(cik, exist_ok=True); g = {}
for kod, k in an.items():
    g.setdefault((k["ad"], k["kip"], k["h"]), {})[k["surum"]] = os.path.join(tur, kod + ".png")
for (ad, kip, h), s in sorted(g.items()):
    n = ad if s.get("once") is None and kip == "yakin" else "%s_%s%s" % (ad, "oyuncu" if kip == "oyun" else kip, "_1440" if h == "1440" else "")
    if adlar and n not in adlar and ad not in adlar:
        continue
    r = [Image.open(s[x]).convert("RGB") for x in ("once", "sonra") if x in s]
    w = max(i.width for i in r); W = Image.new("RGB", (w, sum(i.height for i in r) + 12 * (len(r) - 1)), (255, 255, 255)); y = 0
    for i in r:
        W.paste(i, (0, y)); y += i.height + 12
    f = os.path.join(cik, n + ".jpg")
    olc = 1.0
    while True:                                   # önce kalite 80'e dek iner, yetmezse kare küçülür (oyuncu şeridi 5.300 nokta geniş)
        w_ = W if olc == 1.0 else W.resize((round(W.width * olc), round(W.height * olc)), Image.LANCZOS)
        for q in (92, 88, 84, 80):
            w_.save(f, quality=q, subsampling=0, optimize=True)
            if os.path.getsize(f) <= 700 * 1024:
                break
        if os.path.getsize(f) <= 700 * 1024:
            break
        olc *= 0.9
    print(f, w_.size, "kalite", q, os.path.getsize(f) // 1024, "KB")
