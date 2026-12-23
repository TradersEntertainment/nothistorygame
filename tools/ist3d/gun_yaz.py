#!/usr/bin/env python3
# gun_yaz.py — P5'in gun.json'unu scripts/world/ist/ist3d_gun.gd'nin GUN tablosuna yazar (tek yer; oyun JSON okumaz):  python3 tools/ist3d/gun_yaz.py <gun.json>
import json, re, sys, os
Y = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../scripts/world/ist/ist3d_gun.gd")
g = json.load(open(sys.argv[1]))
SIRA = ["sabah", "gunduz", "gunduz_duman", "ikindi", "aksam", "gece", "firtina"]
assert set(SIRA) <= set(g), set(SIRA) - set(g)
v3 = lambda a: "Vector3(%s)" % ", ".join("%g" % x for x in a)


def sis_uydur(s, bas):
    """KARAR 3: ilk `bas` metrede pus yok, sonra 1 − e^(−s·(d − bas)). Motorun karşılığı derinlik sisi: smoothstep(bas, son, d)^egri · en_cok.
    Kit, kişiler ve komşu eski ağlar aynı sisten geçsin diye eğri ortam sisine uydurulur (0–400 m, en küçük kareler)."""
    from scipy.optimize import least_squares
    import numpy as np
    d = np.concatenate([np.arange(bas, 80, 1.0), np.arange(80, 400, 5.0)])
    h = 1 - np.exp(-s * (d - bas))

    def f(q):
        t = np.clip((d - bas) / max(q[0] - bas, 1), 0, 1)
        return (t * t * (3 - 2 * t)) ** q[1] * q[2]
    r = least_squares(lambda q: f(q) - h, [400, 0.6, 0.9], bounds=([60, 0.2, 0.05], [4000, 3, 1]))
    print("sis uydurma en çok sapma %.3f" % np.abs(r.fun).max(), r.x.round(3))
    return [round(float(x), 4) for x in r.x]


# KARAR 5 ve 7 (docs/_kanit_ist3d/KARAR_7_GUNES.md): P5'in gun.json'u hâlâ eski güneşi taşıyorsa satır buradan; P5 yazınca bu adım boşa düşer
r = g["gunduz_duman"]
if list(r["gunes_donus"]) == [-48, 150]:
    r.update(gunes_donus=[-46, 130], gunes_enerji=2.46, gok_ufuk=[0.495, 0.585, 0.735], gok_ust=[0.5434, 0.6365, 0.7918], yer_sekme=[0.375, 0.39, 0.42])
    print("gunduz_duman: KARAR 7 satırı P6'dan")
L = ["const GUN := {"]
for k in SIRA:
    r = g[k]
    L.append('\t"%s": {"gunes_donus": Vector2(%g, %g), "gunes_renk": Color("%s"), "gunes_enerji": %g, "gok_ust": %s, "gok_ufuk": %s, "yer_sekme": %s, "yangin": %s,' % (
        k, r["gunes_donus"][0], r["gunes_donus"][1], r["gunes_renk"], r["gunes_enerji"], v3(r["gok_ust"]), v3(r["gok_ufuk"]), v3(r["yer_sekme"]), v3(r["yangin"])))
    ek = ""
    if r.get("sis_renk"):
        ek += ', "sis_renk": %s' % (v3(r["sis_renk"]) if isinstance(r["sis_renk"], list) else 'Color("%s")' % r["sis_renk"])
    if r.get("sis_bas"):
        o = r.get("sis_ortam") or [r["sis_bas"]] + sis_uydur(r["sis"], r["sis_bas"])       # P5 uydurduysa onunki
        ek += ', "sis_bas": %g, "sis_d": %s' % (o[0], v3(o[1:4]))
    L.append('\t\t"poz": %g, "sis": %g, "golge_m": %g, "islak": %g, "kisi_k": %g%s},' % (r["poz"], r["sis"], r["golge_m"], r["islak"], r["kisi_k"], ek))
L.append("}")
s = open(Y).read()
s = re.sub(r"(# GUN BASI[^\n]*\n).*?(\n# GUN SONU)", lambda m: m[1] + "\n".join(L) + m[2], s, flags=re.S)
open(Y, "w").write(s)
print("GUN satir=%d" % len(SIRA))
