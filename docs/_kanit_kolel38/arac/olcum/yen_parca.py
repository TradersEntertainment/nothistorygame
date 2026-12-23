import sys,glob,os; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from omuz_oyun import D; import numpy as np
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
dz='/tmp/claude-0/s/752809200498/scratchpad/ag1'
ayr=len(sys.argv)>1
for ad in sys.argv[1:] or [l.strip() for l in open('/tmp/claude-0/s/752809200498/scratchpad/adlar.txt')]:
    m=D(dz,ad); n=len(m.P); out=[]
    for y in ('L_','R_'):
        f=m.pos[y+'Forearm'];u=m.pos[y+'Upperarm'];h=m.pos[y+'Hand'];b=np.linalg.norm(h-f); ek=(f-u)/np.linalg.norm(f-u)+(h-f)/b; ek/=np.linalg.norm(ek)
        d=m.P-f; s=d@ek/b; r=np.linalg.norm(d-np.outer(s,ek)*b,axis=1)/b
        k=(m.kol(y)>.5)&(s<1.05); F=m.F[k[m.F].all(1)]; E=np.vstack([F[:,[0,1]],F[:,[1,2]]]); A=sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(n,n)); nc,lab=connected_components(A,False)
        for c in np.unique(lab[k]):
            q=(lab==c)&k
            if q.sum()<15: continue
            out.append((y,q.sum(),s[q].min(),s[q].max(),np.median(r[q])))
    if ayr:
        print(ad); [print('  %s n=%d s=%.2f..%.2f r=%.2f'%o) for o in out]
    else:
        for y in ('L_','R_'):
            ic=[o for o in out if o[0]==y and o[3]>.8 and o[2]>-.45]; ds=[o for o in out if o[0]==y and -.1<o[3]<.75 and o[2]<-.4]
            if ic and ds: print(ad,y,'ic s=%.2f..%.2f'%ic[0][2:4],'dis s=%.2f..%.2f r=%.2f n=%d'%(ds[0][2],ds[0][3],ds[0][4],ds[0][1]))
