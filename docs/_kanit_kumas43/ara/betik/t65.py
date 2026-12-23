import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[1:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); F=A.F
    acik=A.bol&~A.bacak&~A.kumas&~A.astar&~A.ayak
    g=np.zeros(A.n); t=np.zeros(A.n)
    for k in range(3): np.add.at(g,F[:,k],m.gizli.astype(float)); np.add.at(t,F[:,k],1.)
    gz=(g/np.maximum(t,1))
    print(x,'sınıfsız',acik.sum(),'tümü gizli',(acik&(gz>.99)).sum(),'gizli bacak',A.gizli_bacak.sum(),'bölge',A.bol.sum(), 'y ort', np.round(A.X[acik&(gz>.99)][:,1].mean(),2) if (acik&(gz>.99)).any() else '-', 'bel',m.bel_y*m.olcek)
