import sys; sys.path.insert(0,'/home/user/nothistorygame/tools/model')
import numpy as np
from glb import oku,acc
from collections import Counter,defaultdict
j,b=oku(sys.argv[1]); sk=j['skins'][0]; ad=[j['nodes'][k].get('name','') for k in sk['joints']]
ib=acc(j,b,sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); bas={n:np.linalg.inv(ib[i])[:3,3] for i,n in enumerate(ad)}
pr=j['meshes'][0]['primitives'][0]; P=acc(j,b,pr['attributes']['POSITION']).astype(float); T=acc(j,b,pr['indices']).reshape(-1,3).astype(int); UV=acc(j,b,pr['attributes']['TEXCOORD_0']); J=acc(j,b,pr['attributes']['JOINTS_0']); W=acc(j,b,pr['attributes']['WEIGHTS_0'])
_,key=np.unique(np.round(P*2e4).astype(int),axis=0,return_inverse=True); key=key.ravel(); K=key[T]
c=Counter()
for t in K:
    for a,q in ((t[0],t[1]),(t[1],t[2]),(t[2],t[0])):
        if a!=q: c[(min(a,q),max(a,q))]+=1
rep={}
for i,k in enumerate(key): rep.setdefault(k,i)
kom=defaultdict(set)
for (a,q),n in c.items():
    if n==1: kom[a].add(q); kom[q].add(a)
gor=set(); L=[]
for a in kom:
    if a in gor: continue
    y=[a]; g=[]
    while y:
        x=y.pop()
        if x in gor: continue
        gor.add(x); g.append(x); y+=list(kom[x])
    L.append(g)
print('bilesen',len(L), 'bas', {k:np.round(v,3) for k,v in bas.items() if k in('L_Upperarm','R_Upperarm','Hip','L_Forearm')})
for g in L:
    p=P[[rep[x] for x in g]]
    if len(g)<4: continue
    lo,hi=p.min(0),p.max(0)
    if hi[1]>0.55 and lo[1]<0.8 and np.linalg.norm(hi-lo)>0.03:
        bn=Counter(ad[J[rep[x]][np.argmax(W[rep[x]])]] for x in g).most_common(3)
        print(len(g),'kutu',np.round(lo,3),np.round(hi,3),'boy %.3f'%np.linalg.norm(hi-lo),bn)
