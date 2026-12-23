# t63 <çözüm> <ad> <hareket:n:yön>: payla öne geçen yüzlerin sınıfı
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from collections import Counter
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[2]; h,n,y=sys.argv[3].split(':')
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]; r=d['isr']; g=K.pay_koy(r)[A.g]
P=olc.deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); B=olc.bakis(float(y),12.); X=P@B.T; s=200.; x0,y0=X[:,0].min(),X[:,1].min(); w=int(np.ptp(X[:,0])*s)+2; hh=int(np.ptp(X[:,1])*s)+2
a=K._ust(X,m.F,x0,y0,w,hh,s); X[:,2]+=olc.geri_kare(g,P[:,1],N,B); b=K._ust(X,m.F,x0,y0,w,hh,s); q=(a>=0)&(a!=b); renk=m._haz[4]; q[q]=np.linalg.norm(renk[a[q]]-renk[b[q]],axis=1)>olc.RENK_ESIK
def ad(t):
    F=A.F[t]; c='ayak' if A.ayak[F].sum()>1 else 'gizli' if A.gizli_bacak[F].sum()>1 else 'bacak' if A.bacak[F].sum()>1 else 'kapak' if A.kapak[t] else 'astar' if A.astar[F].sum()>1 else 'kumas' if A.kumas[F].sum()>1 else '-'
    ic=(A.N[F]*A.dis_yon[F]).sum(1).mean(); return '%s%s isr%s'%(c,'(içe)' if ic<-.2 else '(alta)' if A.N[F][:,1].mean()<-.5 else '',Counter(r[F].tolist()).most_common(1)[0][0])
c=Counter((ad(i),ad(j)) for i,j in zip(a[q],b[q])); print(x,sys.argv[3],'değişen piksel',q.sum()); 
for (i,j),n in c.most_common(12): print('  %5d  %s -> %s'%(n,i,j))
