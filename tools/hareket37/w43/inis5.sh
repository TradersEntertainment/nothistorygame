#!/bin/bash
# inis5.sh <proj> <model> <hiz> [args]: AYAKKAYMA ölçütü (bilek en alçağının 1,5 cm üstü) ve inişte topuk yüksekliği/kalan yol
cd /root/is/w43; P=$1; M=$2; H=$3; shift 3
for m in ${M//,/ }; do ./olc.sh $P yuru $m hiz=$H n=60 iz=$m "$@" | /root/is/venv/bin/python3 -I -c "
import sys,re
d={0:[],1:[]}
for l in sys.stdin:
    if 'ERROR' in l: print(l.strip()); continue
    if not l.startswith('IZ43'): continue
    g=lambda k: re.search(k+r'=\s*(-?[\d.]+)(?:/\s*(-?[\d.]+))?',l).groups()
    t=float(g('t')[0]); s=int(g(' s')[0]); 
    b=g('blk'); T=g('top'); U=g('uc'); kk=float(g('kk')[0]); gv=float(g('gvd')[0])
    d[s].append((t,float(b[0]),float(b[1]),float(T[0])+kk+gv,float(T[1]),float(U[1]),int(g(' bas')[0]),float(g('sal')[0])))
en=0; ayr=''; pen=[]
for s,a in d.items():
    a=[x for x in a if x[0]>a[0][0]+0.8]; mn=min(x[2] for x in a); i=0
    while i<len(a):
        if a[i][2]<mn+1.5:
            j=i
            while j<len(a) and a[j][2]<mn+1.5: j+=1
            if j-i>=3 and i>0:
                k=max(range(i,j),key=lambda q:abs(a[q][1]-a[i][1])); z=[abs(a[q][1]-a[i][1]) for q in range(i,j)]
                il=next((q for q in range(i,j) if a[q][6]),j)-i
                pen.append((z[min(il,len(z)-1)],max(z),j-i,il))
                if max(z)>en:
                    en=max(z); ayr=' '.join('%d%s:%.1f/b%.1f/t%.1f/u%.1f'%(q-i,'B' if a[q][6] else '-',a[q][1]-a[i][1],a[q][2]-mn,a[q][4],a[q][5]) for q in range(max(0,i-14),j,2))
            i=j
        else: i+=1
print('%-14s en=%.1f cm | temas basina: basana kadar/toplam/kare/ilk basma '%('$m',en)+' '.join('%.1f/%.1f/%d/%d'%p for p in pen)); print('    '+ayr)
"; done
