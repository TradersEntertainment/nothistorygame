#!/usr/bin/env python3
"""HIZ 44: takilma.gd dökümünü özetler: ortanca, p95, p99, en kötü kareler. Kullanım: takilma_ozet.py a.csv [b.csv ...] [--ust 10]"""
import sys
a = sys.argv[1:]; ust = 10
if "--ust" in a: i = a.index("--ust"); ust = int(a[i + 1]); del a[i:i + 2]
def oku(p):
    r = []
    for l in open(p, encoding="utf8"):
        x = l.rstrip("\n").split(";")
        if len(x) >= 11: r.append((int(x[0]), x[1], *map(float, x[2:7]), int(x[7]), int(x[8]), int(x[9]), x[10]))
    return r
for p in a:
    r = oku(p); g = [x for x in r if not x[9]]
    s = sorted(x[2] for x in g); n = len(s)
    if not n: print(p, "boş"); continue
    q = lambda y: s[min(n - 1, int(n * y))]
    o = q(0.5)
    print("%s: %d kare (%d perde altı); ortanca %.1f p95 %.1f p99 %.1f en kötü %.1f ms; >2x ortanca: %d kare (%%%.1f)" % (
        p.split("/")[-1], n, len(r) - n, o, q(.95), q(.99), s[-1], sum(x > 2 * o for x in s), 100.0 * sum(x > 2 * o for x in s) / n))
    for x in sorted(g, key=lambda x: -x[2])[:ust]:
        print("   kare %6d %-12s %7.1f ms (işleme %.1f kuyruk %.1f fizik %.1f; aktarım %.1f) düğüm%+d kaynak%+d %s" % (x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7], x[8], x[10]))
    pr = sorted((x for x in r if x[9]), key=lambda x: -x[2])[:3]
    if pr: print("   perde altı en uzun: " + ", ".join("%d: %.0f ms" % (x[0], x[2]) for x in pr))
