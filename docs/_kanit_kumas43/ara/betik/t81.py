import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43_paketle as PK
S='/tmp/claude-0/s/986356826775/scratchpad'
class H(set):
    def __contains__(s,x): return True
PK.KARA_ACIK=H()
for ad in sys.argv[1:]:
    m=olc.yukle(S+'/poz2',ad); V0,*_=olc.hazirla(m); p=S+'/son/%s.npz'%ad; at=np.load(p)['atik'] if os.path.exists(p) else np.zeros(len(m.F),bool)
    bx,bp,pal=PK.astar_renk(m,at); k=np.array([pal[i][2]==.85 for i in bp],bool); f=bx[k]; al=np.linalg.norm(np.cross(V0[m.F[f][:,1]]-V0[m.F[f][:,0]],V0[m.F[f][:,2]]-V0[m.F[f][:,0]]),axis=1)/2
    if al.sum()>.002: print(ad,len(f),'açıkta',(~m.gizli[f]).sum(),'alan cm² %.0f açık %.0f'%(al.sum()*1e4,al[~m.gizli[f]].sum()*1e4),flush=True)
