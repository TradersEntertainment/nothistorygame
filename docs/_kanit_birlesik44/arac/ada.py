import sys,os; sys.path.insert(0,'/root/is/bir/tests/_kumas43')
import numpy as np
from cekirdek import Model
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
D='/root/is/poz/k0d0'      # özgün ağ
for ad in sorted(f[:-5] for f in os.listdir(D) if f.endswith('.json')):
    m=Model(D,ad); V=m.V*m.olcek*100
    u,i=np.unique(np.round(m.V*2e4).astype(int),axis=0,return_inverse=True); i=i.reshape(-1)
    P=np.zeros((len(u),3)); P[i]=V; F=i[m.F]
    F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]
    n,c=connected_components(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),shape=(len(u),)*2),directed=False)
    kp=[q for q in m.kemik if 'Head' in q]
    H=m.V[:,1].max()*m.olcek*100
    W=np.zeros(len(u)); 
    hb=[k for k,q in enumerate(m.kemik) if 'Head' in q or 'NeckTwist' in q]
    w=np.isin(m.J,hb)*m.W; np.maximum.at(W,i,w.sum(1))
    ana=np.bincount(c[F[:,0]]).argmax(); fc=c[F[:,0]]
    for k in np.unique(fc):
        if k==ana: continue
        q=P[c==k]; f=F[fc==k]
        if W[c==k].mean()<0.5: continue
        a=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); A=np.linalg.norm(a,axis=1).sum()/2
        o=q.mean(0); hac=abs(np.einsum('ij,ij->i',P[f[:,0]]-o,a).sum()/6); kal=2*hac/max(A,1e-9)
        b=np.sort(q.max(0)-q.min(0)); 
        s=(c!=k)&np.isin(np.arange(len(u)),F[fc!=k]); d=cKDTree(P[s]).query(q)[0]
        # gövdeden uzaklaşan kısım
        if kal<1.5 and d.max()>1.0 and b[2]>1.5:
            print('%-18s ada %4d ucgen %4d alan %6.1f cm2 kal %.2f kutu %.1fx%.1fx%.1f y %.0f/%.0f uzak ort %.1f max %.1f'%(ad,k,len(f),A,kal,*b,q[:,1].mean(),H,d.mean(),d.max()))
