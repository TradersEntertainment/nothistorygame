#!/usr/bin/env python3
"""G33f: GLB'nin gömülü dokusu, Godot'nun ayıkladığı <ad>_Color_*.jpg kopyasına yazılır (Godot var olan ayıklanmış dokuyu
yeniden yazmıyor; boya_sil.py _yaz ile aynı). doku_esle.py ad ..."""
import os, sys, glob
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
from ortak import yukle, doku, KADRO
for ad in sys.argv[1:]:
    m = yukle(ad)
    t = doku(m)
    n = 0
    for f in glob.glob(os.path.join(KADRO, ad + "_Color_*.jpg")):
        t.save(f, "JPEG", quality=95); n += 1
    print("DOKUESLE model=%s dosya=%d" % (ad, n))
