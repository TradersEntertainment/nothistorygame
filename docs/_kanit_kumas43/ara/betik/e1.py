import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for q in sys.argv[2].split(','):
    x,h,n=q.split(':'); m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x))
    k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]
    P0=m.V*m.olcek; P=olc.deri(d['V'],d['J'],d['W'],m.MW[k]); PB=olc.deri(m.V,m.J,m.W,m.MW[k])
    F=m.F
    def b(P): return np.linalg.norm(P[F]-P[np.roll(F,1,1)],axis=2).max(1)
    r=(b(P)>0.12)&(b(P)>2*b(P0))&~d['atik']
    K_=[A.kumas[A.F[r]].mean(1).round(1),A.ayak[A.F[r]].mean(1).round(1)]
    snf=m._haz[3]; g=m.gizli
    print(x,h,n,'uzayan',r.sum(),'eskide',((b(PB)>0.12)&(b(PB)>2*b(P0))).sum())
    cz=[]
    for i in np.nonzero(r)[0][:40]:
        o=P0[F[i]].mean(0); cz.append((round(b(P)[i],2),round(b(P0)[i],3),'kumas',A.kumas[A.F[i]].astype(int).tolist(),'ayak',A.ayak[A.F[i]].astype(int).tolist(),'gizli',int(g[i]),'snf',int(snf[i]),'kopru',int(A.kopru[i]) if hasattr(A,'kopru') and A.kopru is not None else -1,'y',o.round(2).tolist()))
    for c in sorted(cz,key=lambda c:-c[0])[:14]: print('  ',c)
