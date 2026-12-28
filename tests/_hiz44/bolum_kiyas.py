#!/usr/bin/env python3
"""HIZ 44 bölüm eşdeğerliği: bolum.gd'nin üç kaydı (GDScript, GDScript, yerel).
İki GDScript koşusunun aynı olduğu yerde yerel de aynı olmalı. Kullanım: bolum_kiyas.py g1.bin g2.bin y.bin"""
import struct
import sys

def oku(yol):
    b = open(yol, "rb").read(); o = 0; tn = {}; kr = {}
    def u():
        nonlocal o
        o += 4; return struct.unpack_from("<I", b, o - 4)[0]
    def y():
        nonlocal o
        n = u(); o += n; return b[o - n:o].decode()
    while o < len(b):
        m = u()
        if m == 0x54414e49:
            i = u(); ad = y(); tn[i] = (ad, y().split(","))
        elif m == 0x4B415245:
            f = u(); k = {}
            while True:
                i = u()
                if i == 0xffffffff: break
                n = u(); k[i] = struct.unpack_from("<%di" % n, b, o); o += 4 * n
            kr[f] = k
        else:
            sys.exit("bozuk kayıt %x" % m)
    return tn, kr

def ilk(A, B):
    """(düğüm, değişken) → ilk ayrıldığı kare"""
    r = {}
    for f in sorted(set(A) & set(B)):
        for i in set(A[f]) | set(B[f]):
            x, y = A[f].get(i), B[f].get(i)
            if x is None or y is None or len(x) != len(y):
                r.setdefault((i, -1), f); continue
            for j, (p, q) in enumerate(zip(x, y)):
                if p != q: r.setdefault((i, j), f)
    return r

(t1, a), (t2, b), (t3, c) = map(oku, sys.argv[1:4])
SON = 10 ** 9
def ad(i, j):
    t = t1.get(i, ("?", []))
    return "%s#%d.%s" % (t[0], i, "VAR/YOK" if j < 0 else (t[1] + ["<alt düğümler>"])[j] if j <= len(t[1]) else j)
gg, gy = ilk(a, b), ilk(a, c)
n = {}; kotu = []; say = 0
for i, (bt, dg) in sorted(t1.items()):
    for j in range(len(dg) + 1):
        say += 1
        x, y = gg.get((i, j), SON), gy.get((i, j), SON)
        s = n.setdefault(bt, [0, 0, 0]); s[0] += 1
        if x == SON: s[1] += 1
        if y < x: s[2] += 1; kotu.append((y, x, ad(i, j)))
print("BOLUM kare=%d/%d/%d düğüm=%d değişken=%d" % (len(a), len(b), len(c), len(t1), say))
for bt, s in n.items(): print("  %-16s değişken %d, iki GDScript koşusunda baştan sona aynı %d, yerelde daha erken ayrılan %d" % (bt, *s))
if t1 != t3: print("  düğüm listesi farklı: GDScript %d yerel %d" % (len(t1), len(t3)))
for y, x, s in sorted(kotu)[:25]: print("  kare %d (GDScript kendi içinde %s): %s" % (y, "hiç" if x == SON else x, s))
for k, x in sorted(gg.items(), key=lambda e: e[1])[:12]: print("  GDScript kendi içinde kare %d: %s" % (x, ad(*k)))
print("BOLUM KIYAS", "HATA" if kotu or t1 != t3 else "PASS"); sys.exit(1 if kotu or t1 != t3 else 0)
