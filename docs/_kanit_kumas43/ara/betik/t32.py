import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; c,x=sys.argv[1:3]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); g=K.bacak_payi(m,A); at=d['atik']|K.ayak_ici(m,A); renk=m._haz[4]
t=np.zeros(len(m.F))
for h,i,yn in [a.split(':') for a in sys.argv[3].split(',')]:
    k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; P=olc.deri(d['V'],d['J'],d['W'],m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); B=olc.bakis(float(yn),10.); X=P@B.T
    X[:,2]+=olc.geri_kare(g,P[:,1],N,B); Fk=np.where(at[:,None],0,m.F); u=K._ust(X,Fk,X[:,0].min(),X[:,1].min(),int(np.ptp(X[:,0])*160)+2,int(np.ptp(X[:,1])*160)+2); t+=np.bincount(u[u>=0],minlength=len(m.F))
q=np.nonzero((t>3)&(m.orta0[:,1]<A.uc+.2)&(m.gor0<30))[0]
for a in q[np.argsort(-t[q])][:40]: print(a,'px',int(t[a]),'y %.2f'%m.orta0[a,1],'N',m._haz[1][a].round(1),'renk',renk[a].round(0),'gz' if m.gizli[a] else 'uz' if m.uzuv[a] else 'ku' if m.kumas[a] else '-','gor0',int(m.gor0[a]),'bacak',A.bacak[A.F[a]].astype(int),'astar',A.astar[A.F[a]].astype(int),'kapak',int(A.kapak[a]))
