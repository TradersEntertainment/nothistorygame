#!/usr/bin/env python3
"""G33f: sakal33f_toplu.py (+ rulo_ince33f.py) kayıtlarındaki model başına seçilmiş kademeyle sakal33f'i yeniden uygular
(renk/normal ayarı değişince; geometri aynı kademe → YUZTASMA aynı). Kayıt dosyaları docs/_kanit_agiz33f/ altında.
  python3 tools/agiz/sakal33f_yeniden.py --kaynak=K [--cikti=C] <toplu.log> [<rulo.log>] [--sadece=ad,...]"""
import os, sys, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import sakal33f as SK
import sakal33f_toplu as ST
kaynak = next(a[9:] for a in sys.argv if a.startswith("--kaynak="))
cikti = next((a[8:] for a in sys.argv if a.startswith("--cikti=")), None)
sadece = next((a[9:].split(",") for a in sys.argv if a.startswith("--sadece=")), None)
kd = {}; ri = {}; ara = {}
for f in [a for a in sys.argv[1:] if not a.startswith("--")]:
    for s in open(f):
        m = re.search(r"SAKALTOPLU model=(\S+) taban=\d+ kademe=(\d+)", s)
        if m:
            kd[m.group(1)] = int(m.group(2))
        m = re.search(r"RULOINCE model=(\S+) kademe=\d+ rulo_ic=([0-9.]+)", s)
        if m:
            ri[m.group(1)] = float(m.group(2))
        m = re.search(r"TASMAARA model=(\S+) once=\d+ son=\d+ ayar=\(([^)]*)\)", s)
        if m:
            ara[m.group(1)] = [float(x) for x in m.group(2).split(",")]
for ad in sorted(set(kd) | set(ara)):
    if sadece and ad not in sadece:
        continue
    if ad in ara:
        a = ara[ad] + [0.0] * (7 - len(ara[ad]))
        SK.CEP_GERI, SK.DIS_UZA, SK.DIS_KAC, SK.DIS_GEN, SK.DIS_KOSE, SK.RULO_IC, SK.DIS_GERI = a
        print(SK.isle(ad, zorla=True, cikti=cikti, kaynak=kaynak), "ara=%s" % a, flush=True)
        continue
    SK.CEP_GERI, SK.DIS_UZA, SK.DIS_KAC, SK.DIS_GEN, SK.DIS_KOSE = ST.KADEME[kd[ad]]
    SK.RULO_IC = ri.get(ad, 0.0); SK.DIS_GERI = 0.0
    print(SK.isle(ad, zorla=True, cikti=cikti, kaynak=kaynak), "kademe=%d rulo_ic=%.2f" % (kd[ad], SK.RULO_IC), flush=True)
