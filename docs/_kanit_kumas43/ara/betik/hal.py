import sys; sys.path[:0]=[sys.argv[1]+'/tests/_kumas43']
import olc,numpy as np,pickle
S='/tmp/claude-0/s/986356826775/scratchpad'; o={}
for ad in open(S+'/f1.txt').read().split():
    m=olc.yukle(S+'/poz2',ad); olc.hazirla(m); al=np.linalg.norm(np.cross(m.V[m.F[:,1]]-m.V[m.F[:,0]],m.V[m.F[:,2]]-m.V[m.F[:,0]]),axis=1)*m.olcek**2/2
    o[ad]=(m.kumas.copy(),m.uzuv.copy(),m.bolge.copy(),al,m.V[m.F].mean(1)[:,1]*m.olcek)
pickle.dump(o,open(S+'/k/'+sys.argv[2],'wb'))
