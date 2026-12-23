import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np, koltuk as K
d=K.kur(sys.argv[1],aci=66,on=12)
yn=np.array((1,0,.2)); im,tb=K.ciz(d,yn,d['bas']['R_Upperarm']+[0.03,-.09,0],.2,N=500)
T=d['T']
for y in range(425,462,6):
    print(y,[int(tb[y,x]) for x in range(300,372,6)])
_,key=np.unique(np.round(d['P']*2e4).astype(int),axis=0,return_inverse=True); key=key.ravel(); K_=key[T]
from collections import Counter
c=Counter()
for t in K_:
    for a,q in ((t[0],t[1]),(t[1],t[2]),(t[2],t[0])): c[(min(a,q),max(a,q))]+=1
for t in {int(tb[440,338]),int(tb[434,333]),int(tb[446,344])}:
    v=T[t]; n=np.cross(d['Q'][v[1]]-d['Q'][v[0]],d['Q'][v[2]]-d['Q'][v[0]]); print(t,'P',np.round(d['P'][v],3).tolist(),'Q',np.round(d['Q'][v],3).tolist(),'yuz',float(n@yn)>0,'uv',np.round(d['UV'][v],3).tolist())
    print('  agirlik',[{d['ad'][j]:round(float(w),2) for j,w in zip(d['J'][x],d['W'][x]) if w>0.01} for x in v],'kenar',[c[(min(a,q),max(a,q))] for a,q in ((K_[t][0],K_[t][1]),(K_[t][1],K_[t][2]),(K_[t][2],K_[t][0]))])
