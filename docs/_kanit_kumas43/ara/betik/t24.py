# sınıf özeti: dolu_oran, etek ucu üstünde görünen uzuv alanı / kumaş alanı
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np
from scipy.sparse.csgraph import connected_components
S='/tmp/claude-0/s/986356826775/scratchpad'; L=[a.split()[0] for a in open(S+'/sira.txt')]; k=int(sys.argv[1])
for x in L[k::4]:
    m=olc.yukle(S+'/poz2',x); V0,n,isa,snf,renk=olc.hazirla(m); F=m.F
    al=np.linalg.norm(np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]]),axis=1)*.5; y=m.orta0[:,1]; gv=m.gor0>0
    ku=m.kumas&gv; 
    if not ku.any(): print(x,'kumaş yok'); continue
    d=m.kumas&(np.abs(n[:,1])<.7); uc=np.percentile(y[d],5) if d.any() else 0
    uz=m.uzuv&gv
    K_=olc._komsu(V0,F); kb=np.asarray(K_[np.nonzero(ku)[0]]@uz.astype(float)).sum(); 
    print('%-18s dolu %.2f uc %.2f kumaş %.0f uzuv_üst %.0f uzuv_tüm %.0f komşu %d düzelen %d'%(x,m.dolu_oran,uc,al[ku].sum()*1e4,al[uz&(y>uc+.03)].sum()*1e4,al[uz].sum()*1e4,kb,m.duzelen.sum()),flush=True)
