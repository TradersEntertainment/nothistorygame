#!/usr/bin/env python3
# gun_yaz.py — P5'in gun.json'unu scripts/world/ist/ist3d_gun.gd'nin GUN tablosuna yazar (tek yer; oyun JSON okumaz):  python3 tools/ist3d/gun_yaz.py <gun.json>
import json, re, sys, os
Y = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../scripts/world/ist/ist3d_gun.gd")
g = json.load(open(sys.argv[1]))
SIRA = ["sabah", "gunduz", "gunduz_duman", "ikindi", "aksam", "gece", "firtina"]
assert set(SIRA) <= set(g), set(SIRA) - set(g)
v3 = lambda a: "Vector3(%s)" % ", ".join("%g" % x for x in a)
L = ["const GUN := {"]
for k in SIRA:
    r = g[k]
    L.append('\t"%s": {"gunes_donus": Vector2(%g, %g), "gunes_renk": Color("%s"), "gunes_enerji": %g, "gok_ust": %s, "gok_ufuk": %s, "yer_sekme": %s, "yangin": %s,' % (
        k, r["gunes_donus"][0], r["gunes_donus"][1], r["gunes_renk"], r["gunes_enerji"], v3(r["gok_ust"]), v3(r["gok_ufuk"]), v3(r["yer_sekme"]), v3(r["yangin"])))
    L.append('\t\t"poz": %g, "sis": %g, "golge_m": %g, "islak": %g, "kisi_k": %g},' % (r["poz"], r["sis"], r["golge_m"], r["islak"], r["kisi_k"]))
L.append("}")
s = open(Y).read()
s = re.sub(r"(# GUN BASI[^\n]*\n).*?(\n# GUN SONU)", lambda m: m[1] + "\n".join(L) + m[2], s, flags=re.S)
open(Y, "w").write(s)
print("GUN satir=%d" % len(SIRA))
