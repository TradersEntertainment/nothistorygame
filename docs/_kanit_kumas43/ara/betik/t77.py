# t77 çözüm ad kare yön  x0 x1 y0 y1 (pencere içi kesir): pencerede en önde görünen yüzler, dokusunun rengi, sınıfı, dinlenmede gizliliği
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import KOK
S='/tmp/claude-0/s/986356826775/scratchpad'; ck,x,k,y=sys.argv[1:5]; k=int(k); y=float(y); bx=list(map(float,sys.argv[5:9]))
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); d=dict(np.load(S+'/%s/%s.npz'%(ck,x))); V,J,W=d['V'],d['J'],d['W'].astype(float); g=K.pay_koy(d['isr'])[A.g]
tri=np.nonzero(~d['atik'])[0]; F=m.F[tri]; P=deri(V,J,W,m.MW[k]); X=P@olc.bakis(y,10.).T; gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.)); cx=(X[:,0].min()+X[:,0].max())/2; X[:,2]+=gz; s=900
w,h=int((bx[1]-bx[0])*s),int((bx[3]-bx[2])*s); bas,fz,ft,fb=katmanlar(X,F,cx+bx[0],bx[2],s,w,h); dolu=np.nonzero(np.diff(bas)>0)[0]; t=ft[bas[dolu]]
uv=m.UV[F].mean(1); hh,gg=dk.shape[:2]; col=dk[(np.mod(uv[:,1],1)*(hh-1)).astype(int),(np.mod(uv[:,0],1)*(gg-1)).astype(int)].astype(int)
u,c=np.unique(t,return_counts=True)
for f,n in sorted(zip(u,c),key=lambda q:-q[1])[:40]:
    r=col[f]; yes=r[1]>r[0]
    if '-a' not in sys.argv and not yes: continue
    q=A.F[tri[f]]; Y=np.zeros((3,m.nb)); [np.add.at(Y[i],J[F[f][i]],W[F[f][i]]) for i in range(3)]
    Y0=np.zeros((3,m.nb)); [np.add.at(Y0[i],m.J[F[f][i]],m.W[F[f][i]]) for i in range(3)]
    fm=lambda Y:{m.kemik[j]:round(float(Y.mean(0)[j]),2) for j in np.argsort(-Y.mean(0))[:4] if Y.mean(0)[j]>.04}
    print(tri[f],n,r.tolist(),''.join('y' if A.ayak[v] else 'g' if A.gizli_bacak[v] else 'B' if A.bacak[v] else 'K' if A.kumas[v] else 'A' if A.astar[v] else '-' for v in q),'gizli' if m.gizli[tri[f]] else 'açık','işaret',d['isr'][q].tolist(),A.X[q].mean(0).round(2).tolist(),'N',A.N[q].mean(0).round(1).tolist(),fm(Y),'ham',fm(Y0))
