import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; L=[a.split()[0] for a in open(S+'/sira8.txt')]
for x in L[int(sys.argv[1])::4]:
    m=olc.yukle(S+'/poz2',x); olc.hazirla(m); print(x,'KAPALI' if K.kapali(m) else 'acik',flush=True)
