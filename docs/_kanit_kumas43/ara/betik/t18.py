import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43_paketle as PK
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in (open(S+'/sira.txt').read().split()[int(sys.argv[1])::int(sys.argv[2])]):
    m=olc.yukle(S+'/poz2',ad); V0=olc.hazirla(m)[0]; bx,bp,pal=PK.astar_renk(m,np.zeros(len(m.F),bool)); F=m.F
    if len(bx):
        al=np.linalg.norm(np.cross(V0[F[bx][:,1]]-V0[F[bx][:,0]],V0[F[bx][:,2]]-V0[F[bx][:,0]]),axis=1)/2*1e4; ton=np.array([p[2] for p in pal])[bp]
        print(ad,'ton yaması %.0f cm² (%d)'%(al[ton>.9].sum(),(ton>.9).sum()),'kara %.0f cm² (%d)'%(al[ton<.9].sum(),(ton<.9).sum()),flush=True)
