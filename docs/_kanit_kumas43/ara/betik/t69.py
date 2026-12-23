import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad/'
for x in (sys.argv[1].split(',') if len(sys.argv)>1 else olc.PELERIN):
    m=olc.yukle(S+'poz2',x); A=K.Ag(m); d=dict(np.load(S+'h2/%s.npz'%x)); ix=m.kemik.index('PelerinEtek'); p=np.zeros(A.n); np.maximum.at(p,A.g,((d['J']==ix)*d['W']).sum(1))
    F=A.F; pf=p[F]; kar=(pf.max(1)>.5)&(pf.min(1)<.1)          # pelerin ile pelerin olmayanı birleştiren yüz
    v=np.unique(F[kar][pf[kar]<.1]); v=v[(A.X[v][:,1]<m.bel_y*m.olcek-.05)]
    print(x,'pelerin düğümü',(p>.5).sum(),'sınır yüzü',kar.sum(),'bağlı pelerinsiz düğüm (bel altı)',len(v))
    for i in v[np.argsort(A.X[v][:,1])][:14]:
        print('   ',A.X[i].round(2),'bacak' if A.bacak[i] else 'astar' if A.astar[i] else 'kumas' if A.kumas[i] else '-','gizli' if A.gizli_bacak[i] else '','uzak %.2f'%A.uzak[i],'N·dış %.1f'%(A.N[i]@A.dis_yon[i]),'pel',A.pel[i],{m.kemik[j]:round(float(A.Y0[i][j]),2) for j in np.argsort(-A.Y0[i])[:3]})
