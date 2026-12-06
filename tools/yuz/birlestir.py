#!/usr/bin/env python3
"""Paralel araç koşularının (yuz.py --parca=<dosya>) sonuçlarını tools/yuz/olcu.json'a katar. Kullanım: birlestir.py parça.json..."""
import os, sys, json
OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
olc = json.load(open(OLCU))
n = 0
for f in sys.argv[1:]:
    for ad, r in json.load(open(f)).items():
        olc[ad] = r; n += 1
json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
print("BIRLESTIR model=%d" % n)
