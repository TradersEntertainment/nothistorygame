import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43, kumas43_dokum as D
S='/tmp/claude-0/s/986356826775/scratchpad'
m=olc.yukle(S+'/poz0','urban'); A=kumas43.Ag(m); ku=np.nonzero(A.kumas)[0]; X=A.X[ku]
kem,P0,*_=D.borular(A); hy=P0[[0,3],1].mean(); print(hy,X.min(0),X.max(0),m.bel_y*m.olcek)
u=np.clip((X[:,1]-hy)/.08,0,1); print((u>.5).sum())
E,B,asi=D.kenarlar(A,ku,u*u*(3-2*u)); print(len(E),asi.sum())
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
nc,c=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(ku),)*2),directed=False)
for q in range(nc): print(q,(c==q).sum(),u[c==q].max(),X[c==q].min(0).round(2),X[c==q].max(0).round(2))
