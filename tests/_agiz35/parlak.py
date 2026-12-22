#!/usr/bin/env python3
"""G35 2. tur, madde 4: ağız içi ve diş, aynı karede yanağın aydınlığını geçiyor mu (kayıpsız çekim kareleri).
  parlak.py <çekim dizini…>   → satır: dizin, açık kare sayısı, ağız içi %95'lik / yanak ortancası (ortanca, en çok), geçen kare
Ağız: çizelgedeki ağız ortası (ax, ay) ve genişlik (mw) çevresinde yatay ±0,30·mw, düşey ±0,22·mw; yalnız çene ≥ 0,25 olan kareler.
Yanak: ağız hizasının üstünde, burun kanadının iki yanında iki kutu; aydınlık olanın ortancası (yan ışıkta karanlık yanak sayılmaz).
Kaba ölçü: dudağın parlaması da ağız kutusuna girer; sonucu ağız içinin lehine değil aleyhine bozar."""
import csv, glob, os, sys
import numpy as np
from PIL import Image

for d in sys.argv[1:]:
    c = glob.glob(os.path.join(d, "olcu35_*.csv"))[0]; kip = os.path.basename(c)[7:-4]
    o = []
    for r in csv.DictReader(open(c)):
        p = os.path.join(d, "kare_%s_%06d.png" % (kip, int(r["kare"])))
        if float(r["cene"]) < 0.25 or not os.path.exists(p):
            continue
        im = np.asarray(Image.open(p).convert("RGB")).astype(float); k = im.shape[1] / 1280.0
        Y = im @ [0.2126, 0.7152, 0.0722]
        x, y, w = float(r["ax"]) * k, float(r["ay"]) * k, float(r["mw"]) * k
        kut = lambda cx, cy, a, b: Y[max(int(cy - b), 0):int(cy + b) + 1, max(int(cx - a), 0):int(cx + a) + 1]
        ag = np.percentile(kut(x, y, 0.30 * w, 0.22 * w), 95)
        ya = max(np.median(kut(x + s * 0.95 * w, y - 0.75 * w, 0.16 * w, 0.14 * w)) for s in (-1, 1))
        o.append((ag / max(ya, 1), int(r["kare"])))
    if not o:
        print("PARLAK35 %s acik=0" % d); continue
    v = np.array([a for a, _ in o])
    print("PARLAK35 %s acik=%d oran_ortanca=%.2f oran_en=%.2f gecen=%d (kare %d)" % ("/".join(d.rstrip("/").split("/")[-2:]), len(v), np.median(v), v.max(), (v > 1).sum(), o[int(v.argmax())][1]))
