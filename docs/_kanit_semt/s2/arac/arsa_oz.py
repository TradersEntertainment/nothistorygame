#!/usr/bin/env python3
"""SEMTARSA --ayrinti=1 çıktısını semt semt özetler:  python3 arsa_oz.py çıktı.txt [semt …]"""
import collections, re, sys
C = collections.OrderedDict()
for l in open(sys.argv[1], errors="replace"):
    m = re.match(r"SEMTARSA (ev|yol|alan|konma|su|yer) (.*)", l)
    if m:
        s = re.split(r"_\d|_duvar", m[2])[0]; C.setdefault((s, m[1]), collections.Counter())[re.sub(r" e=.*", "", m[2]) if m[1] == "yer" else m[2]] += 1
    if l.startswith("SEMTARSA OZET"):
        print(l.strip()); k = re.search(r"kutu=(\d+)", l)
        if not k or int(k[1]) < 1200: print("GEÇERSİZ: kutu < 1200, dünya eksik kurulmuş (betik ayrışmıyor olabilir: ayris.sh)")
for (s, t), v in sorted(C.items()):
    if len(sys.argv) > 2 and not any(s.startswith(a) for a in sys.argv[2:]): continue
    print(f"{s:20s} {t:5s} {sum(v.values()):3d}  " + " | ".join(list(v)[:6]))
