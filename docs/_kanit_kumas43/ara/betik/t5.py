import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, kumas43_son as N
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz0',ad); s=N.Son(m,np.load(S+'/c1/%s.npz'%ad)); s.koy(); A=s.A
    fr=[i for i,k in enumerate(m.kare) if k[0] in sys.argv[2].split(',')]
    o=s.olc(fr,cift=True,s=150.); c=o['cift']; snf,renk=m._haz[3],m._haz[4]
    d=np.zeros(len(c))
    for f in np.unique(c[:,0]):
        t=c[:,0]==f; P=olc.deri(s.V,s.J,s.W,m.MW[f]); fa,fb=m.F[c[t,1]],m.F[c[t,2]]
        n=np.cross(P[fb[:,1]]-P[fb[:,0]],P[fb[:,2]]-P[fb[:,0]])*m._haz[2][c[t,2]][:,None]; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
        d[t]=np.einsum('nkd,nd->nk',P[fa]-P[fb].mean(1)[:,None],n).max(1)
    g=m.gizli[c[:,1]]; bacak=A.gizli_bacak[A.F[c[:,1]]].any(1); dl=np.linalg.norm(renk[c[:,1]]-renk[c[:,2]],axis=1)
    print(ad,'ort %.3f'%(o['T'].mean()/o['S']*100),'| gizli bacak %.2f gizli öbür %.2f görünür bacak %.2f | renk<9 %.2f'%((g&bacak).mean(),(g&~bacak).mean(),(~g).mean(),(dl<9).mean()),'| derinlik cm: <1 %.2f <2 %.2f <4 %.2f <8 %.2f'%tuple((d<x).mean() for x in (.01,.02,.04,.08)),'görünür için <1 %.2f <2 %.2f <4 %.2f'%tuple((d[~g]<x).mean() for x in (.01,.02,.04)))
