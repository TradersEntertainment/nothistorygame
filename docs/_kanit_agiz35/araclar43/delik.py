import sys; sys.path.insert(0,'/home/user/nothistorygame/tools/yuz'); sys.path.insert(0,'/home/user/nothistorygame/tools/agiz35')
sys.argv=['yama.py']; import yama, numpy as np
from ortak import *
import json; from glb import oku as ho
for m in ('giustiniani2','halil2','fatih'):
    j,b=ho('/home/user/nothistorygame/assets/models/g/kadro/%s.glb'%m)[:2]
    pe=j['meshes'][0]['primitives'][0]; py=j['meshes'][-1]['primitives'][0]
    E=yama.acc(j,b,pe['attributes']['POSITION']).astype(float); V=yama.acc(j,b,py['attributes']['POSITION']).astype(float); I=yama.acc(j,b,py['indices']).reshape(-1,3).astype(int)
    k={}; K=np.array([k.setdefault(tuple(np.round(v*1e6).astype(int)),i) for i,v in enumerate(V)])
    ata=list(range(len(V)))
    def kok(a):
        while ata[a]!=a: ata[a]=ata[ata[a]]; a=ata[a]
        return a
    from collections import Counter
    c=Counter()
    for t in I:
        for e in range(3):
            a,bb=K[t[e]],K[t[(e+1)%3]]
            ata[kok(a)]=kok(bb)
            if a!=bb: c[(min(a,bb),max(a,bb))]+=1
    from scipy.spatial import cKDTree
    d,ix=cKDTree(E).query(V); dik=set(K[d<1.5e-5].tolist()); ana=kok(K[np.nonzero(d<1.5e-5)[0][0]])
    etek=set()
    for (a,q) in c:
        if (a in dik)!=(q in dik): etek.add(q if a in dik else a)
    say=0
    for (a,q),n in c.items():
        if n==1 and kok(a)==ana and not(a in dik and q in dik) and not(a in etek and q in etek and np.linalg.norm(V[a]-V[q])<.02):
            say+=1; print(m,'acik',V[a].round(4),V[q].round(4),'uz %.4f'%np.linalg.norm(V[a]-V[q]),'dik',a in dik,q in dik,'etek',a in etek,q in etek,'eskiye uzaklik mm %.4f %.4f'%(d[a]*1e3,d[q]*1e3))
    print(m,'delik',say,'dik',len(dik),'etek',len(etek))
