import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[1:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); k=A.kumas&(A.X[:,1]<A.eksen['L_'][1][1])
    print(x,'uzuv',int(m.uzuv.sum()),'kumas',int(m.kumas.sum()),'diz altı bacağa yakın kumaş düğümü',int((k&(A.uzak<.1)).sum()))
