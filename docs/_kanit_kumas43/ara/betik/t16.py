# görünen koyu leke hangi sınıftan: bölgede üst üçgenin sınıfı, normalin kameraya yönü
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *
S='/tmp/claude-0/s/986356826775/scratchpad'; x,cz,h,i,yn=sys.argv[1:6]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); d=np.load(S+'/%s/%s.npz'%(cz,x)); V0,N0,isa,snf,renk=olc.hazirla(m)
k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; P=deri(d['V'],d['J'],d['W'],m.MW[k]); F=m.F; at=d['atik']
Q=P@bakis(float(yn),10.).T; Q[:,2]+=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'],k),bakis(float(yn),10.))
s=200.; x0,y0=Q[:,0].min(),Q[:,1].min(); w=int(np.ptp(Q[:,0])*s)+2; hh=int(np.ptp(Q[:,1])*s)+2
sec=np.nonzero(~at)[0]; bas,fz,ft,fb=katmanlar(Q,F[sec],x0,y0,s,w,hh); u=np.nonzero(np.diff(bas)>0)[0]; t=sec[ft[bas[u]]]; bk=fb[bas[u]]
n0=np.linalg.norm(np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]]),axis=1)
cls=np.where(A.bacak[A.F].any(1),'bacak',np.where(A.astar[A.F].any(1),'astar',np.where(m.bolge,'kumas','diger')))
r={}
for c,b,gz,l in zip(cls[t],bk,m.gizli[t],renk[t][:,0]):
    r.setdefault((c,bool(gz)),[]).append(l)
for q,v in sorted(r.items(),key=lambda e:-len(e[1])): print(q,len(v),'L ort %.0f'%np.mean(v))
print('atilan',at.sum(), {c:int(((cls==c)&at).sum()) for c in set(cls)})
# atılan üçgenin yeri görünüyor mu: üstteki kumaşın arkadan görünen yüzü
from PIL import Image
from collections import Counter
# karşıt renk: gövdenin orta-alt kutusundaki koyu pikseller
px=u%w; py=u//w; n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])*isa[:,None]; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); fw=bakis(float(yn),10.)[2]
kx=[float(q) for q in sys.argv[6].split(',')]   # x0,x1,y0,y1 oran (y alttan)
q=(px>kx[0]*w)&(px<kx[1]*w)&(py>kx[2]*hh)&(py<kx[3]*hh)
c=Counter((int(a)) for a in t[q])
for a,v in c.most_common(30): print(a,v,cls[a],'gizli' if m.gizli[a] else '','L%.0f a%.0f b%.0f'%tuple(renk[a]),'öteye' if n[a]@fw>0 else 'bize','atık komşu')
