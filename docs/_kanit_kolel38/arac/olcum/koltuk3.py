import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np, colorsys
from collections import Counter
import koltuk as K
gor=Counter()
for aci in (45,60,72,80,88):
  for on in (0,10,25,-15):
    d=K.kur(sys.argv[1],aci=aci,on=on); T=d['T']; H,W_=d['im'].shape[:2]
    for y in 'LR':
        s=-1 if y=='L' else 1
        for yn in ((.6,0,s),(1,0,s*.3),(.3,0,s),(.6,.3,s),(.6,-.3,s)):
            im,tb=K.ciz(d,yn,d['bas'][y+'_Upperarm']+[0.03,-.09,0],.2,N=300)
            for t,n in zip(*np.unique(tb[tb>=0],return_counts=True)): gor[int(t)]+=int(n)
uvc=d['UV'][T].mean(1); c=d['im'][np.clip((uvc[:,1]%1*H).astype(int),0,H-1),np.clip((uvc[:,0]%1*W_).astype(int),0,W_-1)].astype(int)
kol=[i for i,a in enumerate(d['ad']) if any(q in a for q in('Upperarm','Forearm'))]
wk=(d['W']*np.isin(d['J'],kol)).sum(1)[T].mean(1)
P=d['P'][T].mean(1); n=np.cross(d['P'][T[:,1]]-d['P'][T[:,0]],d['P'][T[:,2]]-d['P'][T[:,0]]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-12
sec=[]
for t,nn in gor.most_common():
    if nn<30: continue
    r,g,b=c[t]; h,s_,v=colorsys.rgb_to_hsv(r/255,g/255,b/255)
    tur='yesil' if .3<h<.55 and s_>.3 else 'kurk' if v<.24 else 'kahve' if v<.55 and s_<.85 and r-g<70 else 'kumas'
    if abs(P[t][2])<.045 or P[t][1]>.76 or P[t][1]<.6: continue
    if tur in('yesil','kahve'): sec.append((t,nn,tur,c[t].tolist(),np.round(P[t],3).tolist(),np.round(n[t],2).tolist(),round(float(wk[t]),2)))
print(len(sec)); [print(x) for x in sec[:70]]
np.save(sys.argv[2],np.array([x[0] for x in sec]))
