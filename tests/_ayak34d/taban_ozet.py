#!/usr/bin/env python3
"""G34d: TABAN34D satırlarının özeti (log başına): temas sayısı, kayma ortanca/p90/en büyük (cm), > 2 cm temas sayısı.
Açılışın ilk 0,8 sn'si ve 0,1 sn'den kısa temaslar (salınımda zemine değip geçen burun da sayılır: AYRI sütun) dahil."""
import re, sys, os, statistics as st
R = re.compile(r"TABAN34D t=([\d.]+) s=(\d) kayma=([\d.]+) sure=([\d.]+) nokta=(-?\d+)")
print("| log | temas | ortanca | p90 | en büyük (t, s, nokta) | > 2 cm | kısa (<0,1 sn) > 2 cm |")
print("|---|---|---|---|---|---|---|")
for f in sys.argv[1:]:
    uz, kisa = [], []
    for l in open(f, errors="replace"):
        m = R.search(l)
        if not m:
            continue
        t, s, k, d, n = float(m[1]), int(m[2]), float(m[3]) * 100, float(m[4]), int(m[5])
        if t < 0.8:
            continue
        (kisa if d < 0.1 else uz).append((k, t, s, n))
    ad = os.path.basename(f).rsplit(".", 1)[0]
    if not uz:
        print(f"| {ad} | 0 | | | | | {sum(1 for x in kisa if x[0] > 2)} |")
        continue
    ks = sorted(x[0] for x in uz)
    p90 = ks[min(len(ks) - 1, int(0.9 * len(ks)))]
    en = max(uz)
    print(f"| {ad} | {len(uz)} | {st.median(ks):.1f} | {p90:.1f} | {en[0]:.1f} (t={en[1]:.2f} s={en[2]} n={en[3]}) | {sum(1 for k in ks if k > 2)} | {sum(1 for x in kisa if x[0] > 2)} |")
