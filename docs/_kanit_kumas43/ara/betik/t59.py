import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, scipy.sparse as sp
from scipy.sparse.csgraph import connected_components
from concurrent.futures import ProcessPoolExecutor
S='/tmp/claude-0/s/986356826775/scratchpad'
def bir(x):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); q=np.nonzero(A.bol&~A.bacak)[0]; r=[]
    if len(q)==0: return x,r
    yer=-np.ones(A.n,int); yer[q]=np.arange(len(q)); a,b=yer[A.E].T; s=(a>=0)&(b>=0)
    n,e=connected_components(sp.coo_matrix((np.ones(s.sum()),(a[s],b[s])),(len(q),)*2),directed=False)
    diz=A.eksen['L_'][1][1]; kom=np.zeros(A.n,bool); u,v=A.E.T; kom[u[A.bacak[v]]]=1; kom[v[A.bacak[u]]]=1; by=np.bincount(e)
    for i in range(n):
        z=q[e==i]
        if A.kumas[z].any() and len(z)>3 and A.X[z][:,1].max()<diz+.06 and A.uzak[z].max()<.16 and by[i]<.3*by.max():
            r.append((len(z),round(A.X[z][:,1].min(),2),round(A.X[z][:,1].max(),2),round(A.uzak[z].max(),2),round(kom[z].mean(),2),A.yerde))
        if x in olc.PELERIN and A.pel[z].mean()>.3 and ((A.pel[z]<.5)&(A.X[z][:,1]<m.bel_y*m.olcek-.1)).any():
            w=z[(A.pel[z]<.5)&(A.X[z][:,1]<m.bel_y*m.olcek-.1)]; r.append(('PEL',len(z),round(A.pel[z].mean(),2),'p<.5:',len(w),'y',round(A.X[w][:,1].min(),2),round(A.X[w][:,1].max(),2),'x',round(A.X[w][:,0].min(),2),round(A.X[w][:,0].max(),2),'uzak',round(A.uzak[w].min(),2),round(A.uzak[z].min(),2)))
    return x,r
if __name__=='__main__':
    ad=sys.argv[1:] or sorted(l.strip() for f in ('h1.txt','pel.txt') for l in open(S+'/'+f)) 
    ad=sorted(set(ad)|{f[:-5] for f in os.listdir(S+'/h1') if f.endswith('.json')})
    with ProcessPoolExecutor(2) as p:
        for x,r in p.map(bir,ad):
            if r: print(x,r)
