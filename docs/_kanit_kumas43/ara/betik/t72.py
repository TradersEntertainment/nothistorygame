import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, scipy.sparse as sp
from scipy.sparse.csgraph import connected_components as cc
S='/tmp/claude-0/s/986356826775/scratchpad/'
def ada(m,A):
    fy=A.Y0[:,[i for i,q in enumerate(m.kemik) if 'Foot' in q or 'Toe' in q]].sum(1); s=~A.bacak&A.bol; a,b=A.E.T; k=s[a]&s[b]; n=A.n
    _,l=cc(sp.csr_matrix((np.ones(k.sum()),(a[k],b[k])),(n,n)),False); r=np.zeros(n,bool); o=[]
    for i in np.unique(l[s&(A.X[:,1]<.12)]):
        q=(l==i)&s
        if A.X[q][:,1].max()>max(A.bilek,.06)+.12: continue
        kom=np.r_[b[q[a]&~s[b]],a[q[b]&~s[a]]]; pay=A.bacak[kom].mean() if len(kom) else 0
        if pay>.4: r|=q; o.append((int(q.sum()),round(float(A.X[q][:,1].max()),2),round(float(fy[q].mean()),2),round(float(pay),2)))
    return r,o
if __name__=='__main__':
    for x in sys.argv[1:]:
        m=olc.yukle(S+'poz2',x); A=K.Ag(m); r,o=ada(m,A); f=S+'son/%s.npz'%x; de=''
        if o:
            if os.path.exists(f):
                d=np.load(f); g=np.nonzero(r[A.g])[0]; W0=np.zeros((len(g),m.nb)); W1=W0.copy()
                for k in range(4): np.add.at(W0,(np.arange(len(g)),m.J[g][:,k]),m.W[g][:,k]); np.add.at(W1,(np.arange(len(g)),d['J'][g][:,k]),d['W'][g][:,k])
                de='değişen köşe %d'%((abs(W0-W1).sum(1)>.05).sum())
            print(x,'bilek %.2f'%A.bilek,o[:6],de,flush=True)
