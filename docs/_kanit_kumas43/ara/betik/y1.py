import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43']
import olc,numpy as np
from cekirdek import Model
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in sys.argv[2].split(','):
    b=olc.yukle(S+'/'+sys.argv[1],ad)
    print(ad,'kemik',b.nb, [k for k in b.kemik if 'Etek' in k])
    hatas=[]
    for y in('L_','R_'):
        i=b.kemik.index; k0,a0=b.kem_yer[y+'Calf'],b.kem_yer[y+'Foot']
        for f in range(len(b.kare)):
            e=olc._etek_poz(b.MW[f,i(y+'Thigh')],b.MW[f,i(y+'Calf')],k0,a0); g=b.MW[f,i(y+'CalfEtek')]
            p=lambda M,x:M[:,:3]@x+M[:,3]
            hatas.append((max(np.linalg.norm(p(e,a0)-p(g,a0)),np.linalg.norm(p(e,k0)-p(g,k0)))*100,b.kare[f],y))
    hatas.sort(key=lambda h:-h[0]); print('  en büyük fark cm',[(round(h[0],2),h[1],h[2]) for h in hatas[:4]],'ortanca',np.median([h[0] for h in hatas]).round(3))
