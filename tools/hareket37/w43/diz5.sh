#!/bin/bash
# diz5.sh <proj> <modeller> <kip> [args]: görünen dizin en az/en çok bükülmesi, en çok yan kırılması; basan ve havadaki ayakta
cd /root/is/w43; P=$1; M=$2; K=$3; shift 3
timeout 200 ./olc.sh $P $K $M don=hepsi "$@" | /root/is/venv/bin/python3 -I -c "
import sys,re
d={}
for l in sys.stdin:
    if 'ERROR' in l: print(l.strip()); continue
    if not l.startswith('DON43'): continue
    ad=l.split()[1]
    for m in re.finditer(r's([01]) gor=\s*(-?\d+)/\s*(-?\d+).*?bas=(\d)',l): d.setdefault(ad,{}).setdefault(m[4],[]).append((int(m[2]),int(m[3])))
for a,v in d.items():
    s='%-15s'%a
    for b,n in (('1','basan'),('0','havada')):
        x=v.get(b,[(0,0)]); f=sorted(i[0] for i in x); y=sorted(abs(i[1]) for i in x); s+=' | %s buk %4d..%3d ort %3d  yan en %2d p90 %2d'%(n,f[0],f[-1],sum(f)//len(f),y[-1],y[int(len(y)*.9)])
    print(s)
"
