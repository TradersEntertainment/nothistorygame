#!/usr/bin/env python3
"""G26 Faz 0: M26OLC satırlarından ölçüm tablosu (markdown). Kullanım: olc_tablo.py LOG [kararlar.tsv] > olcum.md
kararlar.tsv: ad<TAB>on<TAB>gercek(metre: ayak/boy)<TAB>yer<TAB>karar"""
import re, sys
kar = {}
if len(sys.argv) > 2:
    for l in open(sys.argv[2], encoding="utf-8"):
        if l.strip() and not l.startswith("#"):
            p = l.rstrip("\n").split("\t")
            kar[p[0]] = p[1:]
rows = []
for l in open(sys.argv[1], encoding="utf-8", errors="replace"):
    m = re.match(r"M26OLC ad=(\S+) kat=(\S+) durum=(\S+) ucgen=(\d+) kutu=(\S+) oran=(\S+) taban_y=(\S+) merkez=\((\S+)\) ilk_ms=(\d+) kopuk=(\S+)", l)
    if m:
        rows.append(m.groups())
cat = None
print("| model | kat | durum | üçgen | kutu (x × y × z, birim) | oran en:boy:uz | ön yüz | gerçek ölçü (hedef) | yer | karar | ilk yükleme ms | kopuk |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|")
for r in sorted(rows, key=lambda r: (r[1], r[0])):
    k = kar.get(r[0], ["?", "", "", ""])
    k = k + [""] * (4 - len(k))
    print(f"| `{r[0]}` | {r[1]} | {r[2]} | {r[3]} | {r[4]} | {r[5]} | {k[0]} | {k[1]} | {k[2]} | {k[3]} | {r[8]} | {r[9]} |")
