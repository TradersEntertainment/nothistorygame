#!/bin/bash
# egim5.sh <proj> <kip> <model> : 18 derecelik yüzeyde sekiz yöne bakan kişinin dizleri ve ayak farkı
cd /root/is/w43
for b in 0 45 90 135 180 -135 -90 -45; do ./olc.sh $1 $2 $3 is=hammer alet=mallet egim=${EG:-18} bak=$b n=30 iz=$3 > e5.txt; grep "CAL43" e5.txt | sed -n '150p' | /root/is/venv/bin/python3 -I -c "
import re,sys
l=sys.stdin.read()
d=re.search(r'diz=\[([^]]*)\]',l).group(1); h=re.search(r'hedef=\[(.*)\] boy',l).group(1)
v=[float(x) for x in re.findall(r'-?[\d.]+',h)]
print('bak=%-5s diz=%s ayak farki=%.1f cm aralik=%.0f cm'%('$b',d,v[1]-v[4],((v[0]-v[3])**2+(v[2]-v[5])**2)**.5), end=' ')"; tail -1 e5.txt | cut -c30-110; done
