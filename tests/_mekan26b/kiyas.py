#!/usr/bin/env python3
"""G26b kıyas kareleri: G26 sonrası (docs/_kanit_mekan26/kare/<bolge>/sonra_<b>_<ad>.jpg) ↔ G26b sonrası
(docs/_kanit_mekan26b/kare/<bolge>/g26b_<b>_<ad>.jpg) yan yana, etiketli → docs/_kanit_mekan26b/kare/kiyas/kiyas_<b>_<ad>.jpg.
Anıtlar: docs/_kanit_mekan26/kare/anit/anit_<id>.jpg ↔ docs/_kanit_mekan26b/kare/anit/<id>_goz.png (ya da ilk eşleşen).
Kullanım: python3 tests/_mekan26b/kiyas.py"""
import glob
import os
import sys

from PIL import Image, ImageDraw

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
A = os.path.join(KOK, "docs/_kanit_mekan26/kare")
B = os.path.join(KOK, "docs/_kanit_mekan26b/kare")
OUT = os.path.join(B, "kiyas")
W, H = 960, 540


def yan(sol, sag, etiket_sol, etiket_sag, hedef):
    im = Image.new("RGB", (W * 2 + 8, H + 34), (24, 24, 24))
    for i, (yol, et) in enumerate([(sol, etiket_sol), (sag, etiket_sag)]):
        k = Image.open(yol).convert("RGB").resize((W, H), Image.LANCZOS)
        im.paste(k, (i * (W + 8), 34))
        ImageDraw.Draw(im).text((i * (W + 8) + 10, 10), et, fill=(240, 240, 240))
    im.save(hedef, quality=88)


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for bolge in ["ordugah", "ic"]:
        for yol in sorted(glob.glob(os.path.join(B, bolge, "g26b_*.jpg"))):
            ad = os.path.basename(yol)[len("g26b_"):]
            eski = os.path.join(A, bolge, "sonra_" + ad)
            if not os.path.exists(eski):
                continue
            yan(eski, yol, "G26 sonra: " + ad, "G26b sonra: " + ad, os.path.join(OUT, "kiyas_" + ad))
            n += 1
    for eski in sorted(glob.glob(os.path.join(A, "anit", "anit_*.jpg"))):
        aid = os.path.basename(eski)[len("anit_"):-4]
        adaylar = sorted(glob.glob(os.path.join(B, "anit", "*%s*goz*.png" % aid))) or \
            sorted(glob.glob(os.path.join(B, "anit", "*%s*.png" % aid)))
        if not adaylar:
            continue
        yan(eski, adaylar[0], "G26 sonra: " + aid, "G26b sonra: " + os.path.basename(adaylar[0]),
            os.path.join(OUT, "kiyas_anit_%s.jpg" % aid))
        n += 1
    print("KIYAS %d" % n)
    return 0


if __name__ == "__main__":
    sys.exit(main())
