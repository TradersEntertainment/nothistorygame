import sys,time; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43, kumas43_dokum as D
S='/tmp/claude-0/s/986356826775/scratchpad'
from cekirdek import *
from PIL import Image
for ad in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz0',ad); t=time.time(); A=kumas43.Ag(m); print(ad,'Ag',time.time()-t, A.n, A.kumas.sum(), A.astar.sum(), A.bacak.sum())
    t=time.time(); ku,O,SW,MW=D.dok(A,A.bacak_alani()); print('dok',time.time()-t, np.isnan(O).sum(), np.abs(O-SW).max())
    np.savez(S+'/dok_%s.npz'%ad,ku=ku,O=O,SW=SW)
    E,B,asi=D.kenarlar(A,ku,np.ones(len(ku))); L0=np.linalg.norm(A.X[ku][E[:,0]]-A.X[ku][E[:,1]],axis=1)
    l=np.linalg.norm(O[:,E[:,0]]-O[:,E[:,1]],axis=2)
    for h in ('dur','yuru','kos','otur','comel','yer'):
        k=[i for i,x in enumerate(m.kare) if x[0]==h]
        r=(l[k]/np.maximum(L0,.004)); print(h,'gerilme p95 %.2f p99 %.2f'%tuple(np.percentile(r,[95,99])), 'fark ort %.3f max %.3f'%(np.linalg.norm(O[k]-SW[k],axis=2).mean(),np.linalg.norm(O[k]-SW[k],axis=2).max()))
