import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[2:]:
    m=olc.yukle(S+'/poz0',x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x))
    r0=olc.ozet(m,olc.olc(m)); r=olc.ozet(m,olc.olc(m,None,d['J'],d['W'].astype(float),V=d['V'],atik=d['atik'],geri=K.bacak_payi(m)))
    for n in ('oran','goz','yama'): print(x,n,' '.join('%s=%.2f>%.2f'%(h,r0[h][n],r[h][n]) for h in r if max(r0[h][n],r[h][n])>0.1),flush=True)
