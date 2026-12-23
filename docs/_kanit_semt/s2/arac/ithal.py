#!/usr/bin/env python3
"""İçe aktarılmamış dokuları sayar; eksik varsa çıkış 1:  python3 arac/ithal.py"""
import glob, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../.."))
eks = []
for f in glob.glob("assets/**/*.import", recursive=True) + glob.glob("art/**/*.import", recursive=True):
    m = re.search(r"dest_files=\[(.*?)\]", open(f, errors="ignore").read(), re.S)
    if m and any(not os.path.exists(d) for d in re.findall(r'"res://([^"]+)"', m[1])): eks.append(f)
print("ITHAL eksik=%d %s" % (len(eks), " ".join(eks[:6]))); sys.exit(1 if eks else 0)
