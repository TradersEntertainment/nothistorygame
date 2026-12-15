#!/usr/bin/env python3
"""G34c hız tablosu: tests/_ayak34c/hiz.sh günlüklerinden (OLCU34C_TEMAS) kararlı yürüyüşte (t ≥ 1,5 sn, son temas
hariç: duruş) temas başına kayma: > 5 cm oranı ve en büyük (cm), temas sayısı; satır kişi, sütun hız.
Kullanım: hiz_tablo.py <dizin>"""
import sys, os, re, collections
d = sys.argv[1]
veri = collections.defaultdict(dict)
for f in sorted(os.listdir(d)):
    m = re.match(r"(\w+?)_([\d.]+)\.log$", f)
    if not m:
        continue
    k, v = m.group(1), m.group(2)
    ks = []
    for ln in open(os.path.join(d, f), errors="replace"):
        if ln.startswith("OLCU34C_TEMAS"):
            x = dict(a.split("=") for a in ln.split()[1:])
            if float(x["t"]) >= 1.5:
                ks.append(float(x["kayma"]))
    if len(ks) > 1:
        ks = ks[:-1]
    veri[k][v] = ks
hizlar = sorted({v for k in veri for v in veri[k]}, key=float)
print("| kişi | " + " | ".join(hizlar) + " |")
print("|---|" + "---|" * len(hizlar))
for k in veri:
    hucre = []
    for v in hizlar:
        ks = veri[k].get(v, [])
        if not ks:
            hucre.append("–")
        else:
            oran = sum(1 for x in ks if x > 0.05) / len(ks)
            hucre.append("%d%% / %.0f (%d)" % (round(oran * 100), max(ks) * 100, len(ks)))
    print("| %s | %s |" % (k, " | ".join(hucre)))
print()
print("Hücre: temasların > 5 cm kayan oranı / en büyük kayma (cm) (temas sayısı)")
