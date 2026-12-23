#!/usr/bin/env python3
"""Yazıyla kroki: kroki.py x z [yarıçap]  → 2 m hücre; '#' sokak, 'e' ev, 'O' eser çemberi, '.' boş. IZGARA=izgara.json klasörü."""
import json, math, os, sys
J = json.load(open(os.environ["IZGARA"] + "/izgara.json")); G = J["G"]
x, z = float(sys.argv[1]), float(sys.argv[2]); R = float(sys.argv[3]) if len(sys.argv) > 3 else 30
def uz(p, a, b):
    d = (b[0]-a[0], b[1]-a[1]); L = d[0]**2 + d[1]**2 or 1e-9; t = max(0, min(1, ((p[0]-a[0])*d[0] + (p[1]-a[1])*d[1]) / L))
    return math.hypot(p[0]-a[0]-t*d[0], p[1]-a[1]-t*d[1])
S = []
for s in J["sokak"]:
    p = s["pts"] if isinstance(s, dict) else next(q for q in s if isinstance(q, list)); w = s["w"] if isinstance(s, dict) else next(q for q in s if isinstance(q, (int, float)))
    p = [p[i:i+2] for i in range(0, len(p), 2)] if not isinstance(p[0], list) else p
    S += [(a, b, w / 2) for a, b in zip(p, p[1:]) if min(a[0], b[0]) < x+R+9 and max(a[0], b[0]) > x-R-9 and min(a[1], b[1]) < z+R+9 and max(a[1], b[1]) > z-R-9]
if __name__ == "__main__":
    i0 = math.floor((x-R-J["x0"])/G); j0 = math.floor((z-R-J["z0"])/G); n = int(2*R/G)+1
    print("x0=%.1f her sütun %g m" % (J["x0"]+(i0+.5)*G, G))
    for j in range(j0, j0+n):
        cz = J["z0"]+(j+.5)*G; r = ""
        for i in range(i0, i0+n):
            cx = J["x0"]+(i+.5)*G
            r += "#" if any(uz((cx, cz), a, b) <= h for a, b, h in S) else "."
        print("%8.1f %s" % (cz, r))
