#!/usr/bin/env python3
"""ortak_al, P17'nin k0'sız parçalarına ölçü yazmıyor (parcalar.json'u {"parca": [...]} biçiminde, dönüştürücü ölçüyü k0'dan alıyor).
   Yerel surum.json'daki boş alanları P17'nin kendi parcalar.json'undan doldurur.  python3 p17_olcu.py <ortak_ara>"""
import json, os, sys
Y = "assets/ist3d/ortak/surum.json"
J = json.load(open(Y)); P = json.load(open(sys.argv[1] + "/p17/devir/ist3d/p17/cikti/parcalar.json"))["parca"]; n = 0
for q in P:
    s = J["paket"].get("p17", {}).get("parca", {}).get(q["ad"])
    if s is None: continue
    e = s["ek"]; once = len(e)
    for a in ("alt", "ust", "ayak_izi", "tepe"):
        if a in q and a not in e: e[a] = q[a]
    if "carp" not in e and q.get("carpisma"):
        k = [c["kutu"] for c in q["carpisma"] if "kutu" in c] + [[c["silindir"][0] - c["silindir"][2] * .9, c["silindir"][3], c["silindir"][1] - c["silindir"][2] * .9, c["silindir"][0] + c["silindir"][2] * .9, c["silindir"][4], c["silindir"][1] + c["silindir"][2] * .9] for c in q["carpisma"] if len(c.get("silindir", [])) == 5]
        e["carp"] = [[round(v, 3) for v in ((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2, b[3] - b[0], b[4] - b[1], b[5] - b[2], 0.0)] for b in k]
    n += len(e) > once
json.dump(J, open(Y + ".yeni", "w"), ensure_ascii=False, sort_keys=True, separators=(",", ":")); os.replace(Y + ".yeni", Y)
print("P17OLCU dolan=%d" % n)
