#!/usr/bin/env python3
"""kutu.py x z r : o alandaki eski katı kutular: merkez, boy (uzun, kısa), uzun kenarın yönü, kot aralığı, eser"""
import json,sys,math,os
from shapely.geometry import Polygon
C=json.load(open(os.environ['IZGARA']+'/carp.json')); x,z,r=map(float,sys.argv[1:4]); mn=float(sys.argv[4]) if len(sys.argv)>4 else 4
S=set()
for ad,L in C.items():
    for k in L:
        p=Polygon(k['p'])
        if not p.is_valid or p.area<mn: continue
        c=p.centroid
        if math.hypot(c.x-x,c.y-z)>r: continue
        q=list(p.minimum_rotated_rectangle.exterior.coords); a=math.dist(q[0],q[1]); b=math.dist(q[1],q[2]); d=(q[1][0]-q[0][0],q[1][1]-q[0][1]) if a>=b else (q[2][0]-q[1][0],q[2][1]-q[1][1])
        t=(round(c.x,1),round(c.y,1),round(max(a,b),1),round(min(a,b),1),round(math.degrees(math.atan2(-d[1],d[0]))%180,0),round(k['y'][0],1),round(k['y'][1],1),k.get('ad',''))
        S.add(t)
for t in sorted(S,key=lambda t:-t[2]*t[3]): print(*t)
