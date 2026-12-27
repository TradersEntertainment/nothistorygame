#!/usr/bin/env python3
"""sahne_dok.gd ile yazılmış iki dökümü karşılaştırır: ilk ayrılan kare ve ad, tür tür farklı satır sayısı. Fark varsa çıkış 1."""
import sys, collections
def oku(y): return [l.rstrip("\n").split("\t", 2) for l in open(y, encoding="utf8") if l.count("\t") == 2]
a, b = oku(sys.argv[1]), oku(sys.argv[2]); A = {(f, n): v for f, n, v in a}; B = {(f, n): v for f, n, v in b}
f = [k for k in A if B.get(k) != A[k]] + [k for k in B if k not in A]; t = collections.Counter(k[1].rstrip("0123456789") for k in f)
print(f"kayit {len(A)} / {len(B)}, farkli {len(f)} {dict(t)}")
for k in sorted(f, key=lambda k: (int(k[0]), k[1]))[:6]: print("  kare", k[0], k[1], (A.get(k) or "yok")[-40:], "|", (B.get(k) or "yok")[-40:])
sys.exit(1 if f else 0)
