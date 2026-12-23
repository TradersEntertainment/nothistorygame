import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *
S='/tmp/claude-0/s/986356826775/scratchpad'
x,h,n=sys.argv[1],sys.argv[2],int(sys.argv[3])
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); X=A.X; J,W=A.dort(A.Y0)
k=[i for i,z in enumerate(m.kare) if z[0]==h][n]; P=np.zeros((A.n,3)); P[A.g]=deri(m.V,J,W,m.MW[k])
F=A.F; pf=A.pel[F].max(1)>.3
u=np.max([np.linalg.norm(P[F[:,a]]-P[F[:,b]],axis=1)-np.linalg.norm(X[F[:,a]]-X[F[:,b]],axis=1) for a,b in((0,1),(1,2),(2,0))],0)*pf
print(sorted(u)[-20:])
for t in np.argsort(-u)[:7]:
    print(round(u[t],2),'giz',m.gizli[t],'bolge',m.bolge[t])
    for i in F[t]: print('   ',X[i].round(2),P[i].round(2),'pel %.2f'%A.pel[i],A.bol[i],A.kumas[i],A.astar[i],[(m.kemik[b],round(float(A.Y0[i,b]),2)) for b in np.argsort(-A.Y0[i])[:3]])
print('---')
b=np.nonzero((P[:,0]<P[:,0].min()+.4)&(P[:,1]>float(sys.argv[4])))[0]
b=b[np.argsort(P[b][:,0])][:10]
for i in b: print(X[i].round(2),P[i].round(2),'pel %.2f'%A.pel[i],A.bol[i],A.kumas[i],A.astar[i],[(m.kemik[c],round(float(A.Y0[i,c]),2)) for c in np.argsort(-A.Y0[i])[:4]])
