import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, scipy.sparse as sp
from scipy.sparse.csgraph import connected_components
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[1:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); q=np.nonzero(A.bol&~A.bacak)[0]; yer=-np.ones(A.n,int); yer[q]=np.arange(len(q)); a,b=yer[A.E].T; s=(a>=0)&(b>=0)
    n,e=connected_components(sp.coo_matrix((np.ones(s.sum()),(a[s],b[s])),(len(q),)*2),directed=False)
    diz=A.eksen['L_'][1][1]; print(x,'diz',round(diz,2),'bilek',round(A.bilek,2),'uc',round(A.uc,2))
    kom=np.zeros(A.n,bool); u,v=A.E.T; kom[u[A.bacak[v]]]=1; kom[v[A.bacak[u]]]=1
    for i in np.argsort(-np.bincount(e))[:14]:
        z=q[e==i]; print('  %4d y %.2f-%.2f d %.2f-%.2f pel %.2f bacağa komşu %.2f kumaş %d astar %d'%(len(z),A.X[z][:,1].min(),A.X[z][:,1].max(),A.uzak[z].min(),A.uzak[z].max(),A.pel[z].mean(),kom[z].mean(),A.kumas[z].sum(),A.astar[z].sum()))
