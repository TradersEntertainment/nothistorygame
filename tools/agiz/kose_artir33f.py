#!/usr/bin/env python3
"""G33f: kose_sinir.py çıktısındaki köşe çarpanlarından YALNIZ ARTIŞLAR olcu.json'a yazılır (O/U yuvarlaklığı, E/I
genişliği; azalış yazılmaz: köşe G33e'den küçülmez). Sonra tools/yuz/veri.py.
  python3 tools/agiz/kose_artir33f.py <kose.log> ...   Satır: KOSEARTIR model=<ad> kose_o=a→b kose_e=a→b"""
import os, sys, re, json
OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
o = json.load(open(OLCU))
for f in sys.argv[1:]:
    for s in open(f):
        m = re.search(r"KOSESINIR model=(\S+) kose_o=([0-9.]+) kose_e=([0-9.]+)", s)
        if not m:
            continue
        ad = m.group(1); ko = float(m.group(2)); ke = float(m.group(3))
        r = o[ad]
        ko0 = float(r.get("kose_o", 1.0)); ke0 = float(r.get("kose_e", 1.0))
        d = []
        if ko > ko0 + 1e-6:
            r["kose_o"] = ko; d.append("kose_o=%.2f→%.2f" % (ko0, ko))
        if ke > ke0 + 1e-6:
            r["kose_e"] = ke; d.append("kose_e=%.2f→%.2f" % (ke0, ke))
        if d:
            print("KOSEARTIR model=%s %s" % (ad, " ".join(d)))
json.dump(o, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
