#!/usr/bin/env python3
"""HIZ 44: yerel yol ile GDScript yolu ayrıştığında suçlu işlevi ikili arar.
Kitaplık -DHIZ_BOL ile derlenmiş olmalı. Her adımda HIZ_KAPALI listesindeki işlevler GDScript hâliyle çalışır.
Kullanım: bol.py eski.bin KIT islevler.txt GODOT -- hiz.tscn argümanları (mod, dosya dışında)"""
import json
import os
import subprocess
import sys
import tempfile

kok = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
eski, kit, liste, godot = sys.argv[1:5]
arg = sys.argv[6:]
isl = open(liste).read().split()
es = int(os.environ.get("ES", "3"))


def baslat(kapali):
    d = tempfile.mktemp(suffix=".bin")
    c = dict(os.environ, GDERI_HIZ_KIT=kit, HIZ_KAPALI=",".join(kapali))
    p = subprocess.Popen([godot, "--headless", "--fixed-fps", "60", "--path", kok, "res://tests/_hiz44/hiz.tscn", "--"] + arg + ["mod=dok", "dosya=" + d],
                         env=c, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return p, d


def sonuc(pd):
    p, d = pd
    p.wait()
    r = subprocess.run([sys.executable, os.path.join(kok, "tests/_hiz44/kiyas.py"), eski, d], capture_output=True, text=True).stdout
    try:
        os.remove(d)
    except OSError:
        pass
    x = [h for h in r.splitlines() if h.startswith("KIYAS PASS") or h.startswith("KIYAS HATA kare=")]
    return bool(x) and "ilk_fark=None" in x[0], x[0] if x else r[:200]


print("hepsi kapalı:", sonuc(baslat(isl)))
bulunan = []
while True:
    o, y = sonuc(baslat(bulunan))
    print("bulunan", bulunan, y, flush=True)
    if o or len(bulunan) > 8:
        break
    # suçluları teker teker: önce sondan başlayarak "yeten en kısa önek"
    lo, hi = 0, len(isl)      # isl[:hi]+bulunan kapalı: iyi; isl[:lo]: kötü
    while hi - lo > 1:
        n = min(es, hi - lo - 1)
        nokta = sorted({lo + (hi - lo) * (i + 1) // (n + 1) for i in range(n)} - {lo, hi})
        r = [sonuc(z)[0] for z in [baslat(bulunan + isl[:m]) for m in nokta]]
        print("  ", list(zip(nokta, r)), flush=True)
        for m, ok in zip(nokta, r):
            if ok:
                hi = m
                break
            lo = m
    bulunan.append(isl[hi - 1])
