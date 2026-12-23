#!/usr/bin/env python3
"""parcalar.txt'yi yazar (ölçülü parça listesi) ve ozel_*.gd'lerin S1'de olmayan parçalarını basar."""
import glob, json, re, subprocess
Y = "assets/ist3d/ortak/surum.json"; J = json.load(open(Y)); S1 = json.loads(subprocess.check_output(["git", "show", "HEAD:" + Y]))
VAR = {a for p in S1["paket"].values() for a in p["parca"]}; HEP = {a for p in J["paket"].values() for a in p["parca"]}
o = ["# parça | x aralığı | z aralığı | boy | üçgen k0 | not (temas, tozu, yol_*31 yazılmadı; * = S1'in kaydında henüz yok)"]
for p, v in J["paket"].items():
    o.append(f"## {p}")
    for a, q in sorted(v["parca"].items()):
        if "_temas" in a or "_tozu" in a or "31_" in a and a.startswith("yol") or a == "zz_pano": continue
        e = q.get("ek", {}); al, us = e.get("alt"), e.get("ust"); y = "" if a in VAR else "*"
        o.append(f"{a}{y}" if not al else f"{a}{y} | {al[0]:.1f}…{us[0]:.1f} | {al[2]:.1f}…{us[2]:.1f} | {al[1]:.1f}…{us[1]:.1f} | {q.get('ucgen', {}).get('k0', '')} | {'katı' if e.get('carp') else ''}")
open("docs/_kanit_semt/s2/arac/parcalar.txt", "w").write("\n".join(o) + "\n")
for f in sorted(glob.glob("scripts/world/ist/semt/ozel_*.gd") + glob.glob("scripts/world/ist/semt/s2_*.gd")):
    ad = set(re.findall(r'"([a-z0-9_]+)"', open(f).read())); x = sorted(ad & (HEP - VAR))
    if x: print(f.split("/")[-1], "S1'de yok:", " ".join(x))
