import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad/'
for x in olc.PELERIN:
    m=olc.yukle(S+'poz2',x); A=K.Ag(m); P=olc.PELERIN; olc.PELERIN=(); B=K.Ag(m); olc.PELERIN=P; q=B.bacak&~A.bacak; print(x,q.sum(),A.X[q].round(2)[:4].tolist())
