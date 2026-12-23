#!/bin/bash
# olayiz.sh <proj> <model> <hiz> [esik] [olay]: kayma olaylarının çevresi
cd /root/is/w43; m=$2; ./olc.sh $1 yuru $m hiz=$3 n=60 iz=$(echo $m | sed 's/H://') > iz_o.txt; grep KAY43 iz_o.txt | cut -c1-90
python3 - ${4:-0.8} ${5:-2} <<'P'
import re,sys
es=float(sys.argv[1]);N=int(sys.argv[2])
l=[re.sub(r' v=.*kay=',' kay=',x) for x in open('/root/is/w43/iz_o.txt') if 'IZ43' in x]
g=lambda k,x: float(re.search(k+r'=\s*(-?[\d.]+)',x).group(1))
n=0
for s in (0,1):
    ss=[x for x in l if ' s=%d '%s in x]; son=-99
    for i,x in enumerate(ss):
        if g('kay',x)>es and g('t',x)>3.2 and n<N and i>son+12:
            n+=1; son=i; print('---',s)
            for y in ss[max(0,i-5):i+9]: print(y.strip()[5:190])
P
