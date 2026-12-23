import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); b=A.bacak[A.F].sum(1)
    q=K.kopru(m,A); print(x,'uzun',A.uzun,'kapali',K.kapali(m),'aday',(m.bolge&(b>0)&(b<3)&(m.orta0[:,1]<A.uc+.15)).sum(),'atılan',q.sum(),'uc %.2f'%A.uc)
