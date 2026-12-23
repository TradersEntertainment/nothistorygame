# t66 çözüm ad hareket:n:yön : payla öne geçen "-" yüzlerin dökümü
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from collections import Counter
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[2]; h,n,y=sys.argv[3].split(':')
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]; r=d['isr']; g=K.pay_koy(r)[A.g]
P=olc.deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); B=olc.bakis(float(y),10.); X=P@B.T; s=250.; x0,y0=X[:,0].min(),X[:,1].min(); w=int(np.ptp(X[:,0])*s)+2; hh=int(np.ptp(X[:,1])*s)+2
a=K._ust(X,m.F,x0,y0,w,hh,s); X[:,2]+=olc.geri_kare(g,P[:,1],N,B); b=K._ust(X,m.F,x0,y0,w,hh,s); q=(a>=0)&(a!=b)
si=A.kumas|A.astar|A.bacak|A.ayak; ss=si[A.F].sum(1)
c=Counter((int(i),int(j)) for i,j in zip(a[q],b[q]) if ss[j]<2)
kom=A.F
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
E=A.E; _,lab=cc(sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(A.n,A.n)),False)
for (i,j),n_ in c.most_common(12):
    F=A.F[j]; o=A.X[F].mean(0); print(n_,'üst',i,'yerine',j,'orta',o.round(2),'bol',A.bol[F].astype(int),'bolge',bool(m.bolge[j]),'gizli',bool(m.gizli[j]),'isr',r[F],'üstün isr',r[A.F[i]],'parça düğüm',(lab==lab[F[0]]).sum(),'kemik',[m.kemik[q] for q in d['J'][m.F[j][0]][:2]],d['W'][m.F[j][0]][:2].round(2))
print('--- b yüzleri (rengi ayrı değişen) ve görünen karışık sınıf')
renk=m._haz[4]
def yz(j):
    F=A.F[j]; return 'yüz %d orta %s sınıf %s isr %s gizli %d uzuv %d N·dış %.1f kemik %s'%(j,A.X[F].mean(0).round(2),''.join('K' if A.kumas[v] else 'A' if A.astar[v] else 'g' if A.gizli_bacak[v] else 'B' if A.bacak[v] else '-' for v in F),r[F],m.gizli[j],m.uzuv[j],(A.N[F]*A.dis_yon[F]).sum(1).mean(),[(m.kemik[q],round(float(z),2)) for q,z in zip(d['J'][m.F[j][0]][:3],d['W'][m.F[j][0]][:3])])
c=Counter((int(i),int(j)) for i,j in zip(a[q],b[q]) if np.linalg.norm(renk[i]-renk[j])>9)
for (i,j),n_ in c.most_common(6): print(n_,'\n   önce',yz(i),'\n   sonra',yz(j))
def tek(j):
    F=A.F[j]; return max(A.kumas[F].sum(),A.astar[F].sum(),A.bacak[F].sum())<2
c=Counter(int(j) for j in b[b>=0] if tek(j) and A.X[A.F[j]][:,1].mean()<.9)
for j,n_ in c.most_common(5): print(n_,'görünen',yz(j))
