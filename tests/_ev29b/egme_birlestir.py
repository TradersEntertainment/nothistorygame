#!/usr/bin/env python3
"""G29b: egme.tscn parçalarını (--parca=k/N --cikti=…) tek tabloya birleştirir.
Kullanım: python3 tests/_ev29b/egme_birlestir.py ÇIKTI.json SINIF.json PARÇA1.json [PARÇA2.json …]"""
import json, sys
out, sinif_out, parts = sys.argv[1], sys.argv[2], sys.argv[3:]
egme, aday, sinif = {}, {}, {}
for p in parts:
    d = json.load(open(p))
    egme.update(d["egme"]); aday.update(d["aday"])
    s = p[:-5] + "_sinif.json"
    sinif.update(json.load(open(s)))
json.dump({"not": "G29b eğme tablosu (tests/_ev29b/egme.tscn): egme 'ad!sınıf' → denetim noktaları; aday 'v|tip' → ['ad!sınıf']",
           "egme": dict(sorted(egme.items())), "aday": dict(sorted(aday.items()))}, open(out, "w"), ensure_ascii=False, indent="\t")
json.dump(dict(sorted(sinif.items())), open(sinif_out, "w"), ensure_ascii=False, indent="\t")
ev = sum(x["ev"] for x in sinif.values()); kap = sum(x["ev"] for x in sinif.values() if x["aday"])
print("BIRLESTI egme=%d aday=%d sinif=%d kapsanan_sinif=%d ev=%d kapsanan_ev=%d oran=%.3f" % (len(egme), len(aday), len(sinif), sum(1 for x in sinif.values() if x["aday"]), ev, kap, kap / max(ev, 1)))
