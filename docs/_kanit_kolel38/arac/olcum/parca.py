import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat import *
import glob,os
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
ads=sys.argv[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob(S+'ag4e/*.bin'))
for ad in ads:
    try: m=D(S+'ag4e',ad)
    except Exception as e: print(ad,e); continue
    for y in ('L_','R_'):
        o=K(m,y); q=(o.kol>.5)&(o.s<1.05); F=m.F[q[m.F].all(1)]; n=len(m.P)
        g=coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),(n,n)); _,l=connected_components(g,False)
        r=[]
        for c in np.unique(l[F[:,0]]):
            i=(l==c)&q
            if i.sum()>=30: r.append((int(i.sum()),round(o.s[i].min(),2),round(o.s[i].max(),2),round(np.percentile(o.rl[i],50)/o.b,2)))
        ek=[x for x in r if x[2]<.8 and x[2]>-.35 and x[1]<-.2]
        if ek or len(sys.argv)>1: print(ad,y,sorted(r,reverse=True)[:6])
