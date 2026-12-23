import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43']
import olc,numpy as np
S='/tmp/claude-0/s/986356826775/scratchpad'
from cekirdek import *
for x in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz2',x); V0,n,isa,snf,renk=olc.hazirla(m); o=m.orta0
    mer=np.stack([m.kem_yer[y+"Thigh"]*m.olcek for y in("L_","R_")]).mean(0)
    P=V0; B=bakis(180.,0.); X=P@B.T; bas,fz,ft,fb=katmanlar(X,m.F,X[:,0].min(),X[:,1].min(),250.,int((np.ptp(X[:,0]))*250)+2,int(np.ptp(X[:,1])*250)+2)
    d=np.nonzero(np.diff(bas)>0)[0]; u,c=np.unique(ft[bas[d]],return_counts=True)
    (a0,a1,aa),_=olc.SALVAR[x]
    q=(o[u,1]>a0)&(o[u,1]<a1)&(abs(o[u,2]-mer[2])<.2)
    print(x,'ondan gorunen',q.sum(),'mer',mer.round(2))
    for t in u[q][np.argsort(-c[q])][:12]: print('  ',o[t].round(2),n[t].round(2),'k%d u%d g%d'%(m.kumas[t],m.uzuv[t],m.gizli[t]),renk[t].round(0))
