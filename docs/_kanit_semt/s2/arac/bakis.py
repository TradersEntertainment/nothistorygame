#!/usr/bin/env python3
"""Kamera yeri arar: bakis.py x0 z0 x1 z1 R [enaz enuzak]  → (x0,z0)-(x1,z1) hedef çizgisini en açık gören sokak noktaları. Ev kutuları engeldir (boyu 6,5 m sayılır)."""
import math, sys
A = list(map(float, sys.argv[1:])); sys.argv = ["x", str((A[0]+A[2])/2), str((A[1]+A[3])/2), str(A[4])]
import arsa
from kroki import S, uz
J = arsa.J; R = A[4]; mn, mx = (A[5], A[6]) if len(A) > 6 else (12, R); cx, cz = (A[0]+A[2])/2, (A[1]+A[3])/2
EV = [e for e in J["ev"] if math.hypot(e[0]-cx, e[1]-cz) < R+15]
H = lambda x, z: arsa.al(arsa.H, x, z)
def ic(x, z, y):
    for e in EV:
        dx, dz = x-e[0], z-e[1]
        if dx*dx+dz*dz < 100:
            c, s = math.cos(e[2]), math.sin(e[2])
            if abs(dx*c-dz*s) < e[4]/2+.4 and abs(dx*s+dz*c) < e[5]/2+.4 and y < H(e[0], e[1])+6.5: return True
    return False
def acik(x, z, hx, hz, hy):
    y = H(x, z)+1.7; d = math.hypot(hx-x, hz-z); n = int(d/1.2)
    return all(not ic(x+(hx-x)*i/n, z+(hz-z)*i/n, y+(hy-y)*i/n) for i in range(1, n))
Q = []; T = [(A[0]+(A[2]-A[0])*i/10, A[1]+(A[3]-A[1])*i/10) for i in range(11)]
x = cx-R
while x < cx+R:
    z = cz-R
    while z < cz+R:
        d = min(math.hypot(x-t[0], z-t[1]) for t in T)
        if mn < d < mx and any(uz((x, z), a, b) <= h for a, b, h in S) and not ic(x, z, H(x, z)+1.7):
            alt = sum(acik(x, z, t[0], t[1], H(*t)+3) for t in T); ust = sum(acik(x, z, t[0], t[1], H(*t)+12) for t in T); Q.append((alt+ust, alt, ust, round(x, 1), round(z, 1), round(d)))
        z += 2.5
    x += 2.5
Q.sort(reverse=True); sec = []
for q in Q:
    if all(math.hypot(q[3]-p[3], q[4]-p[4]) > 8 for p in sec): sec.append(q)
    if len(sec) > 11: break
print("puan alt ust  x  z  uzaklik"); print(*sec, sep="\n")
