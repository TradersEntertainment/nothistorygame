import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in open(S+'/sira.txt').read().split()[int(sys.argv[1])::3]:
    m=olc.yukle(S+'/poz2',ad); V0=olc.hazirla(m)[0]; F=m.F; al=np.linalg.norm(np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]]),axis=1)/2*1e4
    if m.duzelen.any(): print(ad,'düzelen %.0f cm² (%d) uzuv %.0f y %.2f-%.2f'%(al[m.duzelen].sum(),m.duzelen.sum(),al[m.uzuv].sum(),*np.percentile(m.orta0[m.duzelen][:,1],(5,95))),flush=True)
