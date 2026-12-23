import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43_paketle as PK
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
S='/tmp/claude-0/s/986356826775/scratchpad'
m=olc.yukle(S+'/poz2',sys.argv[1]); V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F; uv=m.UV[F]
alan=np.linalg.norm(np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]]),axis=1)/2
duz=(np.ptp(uv,axis=1).max(1)<1e-6)&(m.C[F][:,:,:3].max((1,2))<.995)&m.bolge
ku=m.bolge&~duz&((snf&4)==0)&((snf&64)==0)&~PK._ayak(m)&(renk[:,0]>8); gk=np.nonzero(ku&~m.gizli)[0]
mer,e=PK._obek(renk[gk],alan[gk]); pay=np.bincount(e,alan[gk],len(mer))/alan[gk].sum(); print('ana',[(q.round(0).tolist(),round(p,2)) for q,p in zip(mer,pay)])
K=olc._komsu(V0,F).tocoo()
for esik in (.3,-2):
    p=(N0[K.row]*N0[K.col]).sum(1)>esik; a,b=K.row[p],K.col[p]
    s=duz[a]&duz[b]&(np.linalg.norm(renk[a]-renk[b],axis=1)<8); nc,par=connected_components(sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(len(F),len(F))),directed=False)
    al=np.bincount(par[duz],alan[duz],nc); 
    for c in np.argsort(-al)[:9]:
        s=(par[a]==c)&(par[b]!=c); r={}
        for i,j in zip(a[s],b[s]):
            q='düz' if duz[j] else ('bacak' if snf[j]&68 else ('ayak' if PK._ayak(m)[j] else 'k%d%s'%(np.linalg.norm(mer-renk[j],axis=1).argmin(),'g' if m.gizli[j] else ''))); r[q]=r.get(q,0)+1
        i=np.nonzero(duz&(par==c))[0]; print(esik,'parça %d üçgen %.0f cm² renk %s y %.2f'%(len(i),al[c]*1e4,renk[i].mean(0).round(0),m.orta0[i][:,1].mean()),r)
