#!/usr/bin/env python3
"""G34c başarım özeti: tests/_ayak34/basarim.sh günlüklerinden betik süresi (AYAKPERF proc_ms) ve GAyak + IK
(AYAK34PERF ayak_us). Bölüm açılışı (ilk ölçüm ve 30'dan az karelik ölçümler: yükleme takılması) ATILIR; G34b'nin özeti
açılış ölçümünü de ortalamaya katabiliyordu (26'da 7 sn'lik ilk kare). Ortanca ve ortalama.
Kullanım: basarim_ozet.py <günlük> [...]"""
import re, sys, os, statistics as st

for f in sys.argv[1:]:
    t = open(f, errors="replace").read()
    pm = [(int(k), float(v)) for k, v in re.findall(r"AYAKPERF kare=(\d+) proc_ms=([\d.]+)", t)]
    au = [(int(k), float(v), float(n), float(i)) for k, v, n, i in
          re.findall(r"AYAK34PERF kare=(\d+) proc_ms=[\d.]+ ayak_us=([\d.]+) kisi=([\d.]+) isin=([\d.]+)", t)]
    pm = [v for k, v in pm[1:] if k >= 30]
    au = [x for x in au[1:] if x[0] >= 30]
    ort = lambda a: sum(a) / len(a) if a else float("nan")
    med = lambda a: st.median(a) if a else float("nan")
    print("%s proc_ms ort=%.1f ortanca=%.1f (n=%d) | gayak_us ort=%.0f ortanca=%.0f (n=%d) kisi=%.1f isin=%.1f" % (
        os.path.basename(f), ort(pm), med(pm), len(pm), ort([x[1] for x in au]), med([x[1] for x in au]), len(au),
        ort([x[2] for x in au]), ort([x[3] for x in au])))
