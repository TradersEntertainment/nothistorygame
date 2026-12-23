# t22.py <ad> <çözüm> <hareket:kare:yön>: geçen yüzlerin sınıf dökümü
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); isr=K.isaret(m,A); d=np.load(S+'/%s/%s.npz'%(sys.argv[2],x)); F=m.F
print('kapali',K.kapali(m),'dolu',m.dolu_oran, 'isaret say',np.unique(isr,return_counts=True))
for a in sys.argv[3].split(','):
    h,i,yn=a.split(':'); k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]
    P=olc.deri(d['V'],d['J'],d['W'],m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); B=olc.bakis(float(yn),0.); X=P@B.T
    X[:,2]+=olc.geri_kare(g,P[:,1],N,B); X=X.copy()
    Fk=F.copy(); Fk[d['atik']]=0
    w=int(np.ptp(X[:,0])*160)+2;hh=int(np.ptp(X[:,1])*160)+2; u=K._ust(X,Fk,X[:,0].min(),X[:,1].min(),w,hh); c=np.bincount(u[u>=0],minlength=len(F))
    s=np.where(m.gizli,'gizli',np.where(m.uzuv,'uzuv',np.where(m.kumas,'kumas','-')))
    # renk: siyaha yakın ya da ayak düğümlü
    fr=A.bacak[A.F]; q=np.nonzero((c>4)&m.bolge&(fr.any(1)|m.gizli))[0]; q=q[np.argsort(-c[q])][:18]
    print(a); [print('  ',t,s[t],'px',c[t],'bacak düğüm',fr[t].astype(int),'ayak',A.ayak[A.F[t]].astype(int),'isr',isr[A.F[t]],'gor0',int(m.gor0[t]),'y %.2f'%m.orta0[t,1],'renk',m._haz[4][t].round(0)) for t in q]
