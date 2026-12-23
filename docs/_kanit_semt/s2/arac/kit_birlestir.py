#!/usr/bin/env python3
"""Yerel kit listesi = kayıttaki surum.json (S1) + benim ortak_al çıktım (S1'de olmayan parçalar). Kayda girmez (skip-worktree).
   python3 kit_birlestir.py yedek.json   → yedek: benim tam listem; S1'in parçası aynı addaysa S1'inki kalır."""
import json, subprocess, sys
Y = "assets/ist3d/ortak/surum.json"
a = json.loads(subprocess.check_output(["git", "show", "HEAD:" + Y]))
b = json.load(open(sys.argv[1]))
for p, v in b["paket"].items():
    if p not in a["paket"]: a["paket"][p] = v; print(p, "yerelden", len(v["parca"])); continue
    ek = [k for k in v["parca"] if k not in a["paket"][p]["parca"]]
    for k in ek: a["paket"][p]["parca"][k] = v["parca"][k]
    print(p, "S1", len(a["paket"][p]["parca"]) - len(ek), "+ yerel", len(ek))
for alan in ("doku", "malzeme"):
    if isinstance(a[alan], dict):
        for k, v in b[alan].items(): a[alan].setdefault(k, v)
    else: a[alan] += [v for v in b[alan] if v not in a[alan]]
json.dump(a, open(Y, "w"), ensure_ascii=False, sort_keys=True, separators=(",", ":"))
