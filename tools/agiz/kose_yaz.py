#!/usr/bin/env python3
"""G33d: kose_sinir.py çıktı satırlarını (KOSESINIR model=... kose_o= kose_e= kose_g=) olcu.json'a yazar (kose_sinir --yaz
ile aynı kural: 1,0 ise alan silinir). Kullanım: kose_yaz.py KOSE.log"""
import json, os, re, sys
OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
olc = json.load(open(OLCU))
n = 0
for l in open(sys.argv[1], encoding="utf-8"):
    m = re.match(r"KOSESINIR model=(\S+) kose_o=([0-9.]+) kose_e=([0-9.]+) kose_g=([0-9.]+)", l)
    if not m:
        continue
    ad = m.group(1)
    olc[ad].pop("kose_sinir", None)
    for anah, k in (("kose_o", float(m.group(2))), ("kose_e", float(m.group(3))), ("kose_g", float(m.group(4)))):
        if k >= 1.0:
            olc[ad].pop(anah, None)
        else:
            olc[ad][anah] = k
    n += 1
json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
print("KOSEYAZ model=%d" % n)
