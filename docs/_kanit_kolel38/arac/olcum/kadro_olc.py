import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat3 import *
import glob,os
from multiprocessing import Pool
def bir(ad):
    r=[]
    for dz in sys.argv[1:3]:
        try: m=D(S+dz,ad)
        except Exception: return None
        q_=[]
        for y in ('L_','R_'):
            o=K(m,y); W=(o.U,o.A,o.F); top=sum(W); c=orta(o); Q=o.poz(*W,95); q=(top>.9)&(np.abs(o.s)<.65)&(o.rl<.8*o.b); F=m.F[q[m.F].all(1)]
            if len(F)<20: continue
            l,l0,E=ger(o,Q,F); cc=c[E].mean(1); q_.append((np.percentile(l[cc<-.3],97),np.percentile(l[abs(cc)<.3],97)))
        if not q_: return None
        r.append(np.max(q_,0)); r.append(len(m.F))
    return ad,r[0][0],r[2][0],r[0][1],r[2][1],r[1],r[3]
if __name__=='__main__':
    ads=sorted(os.path.basename(f)[:-4] for f in glob.glob(S+sys.argv[2]+'/*.bin'))
    with Pool(2) as p: R=[x for x in p.map(bir,ads) if x]
    R.sort(key=lambda x:-x[2]); A=np.array([x[1:] for x in R])
    print('ortanca dis %.2f -> %.2f  yan %.2f -> %.2f  ucgen artisi %%%.1f  n=%d; artan: %s'%(*np.median(A[:,:4],0),100*(A[:,5].sum()/A[:,4].sum()-1),len(R),[(x[0],round(x[1],2),round(x[2],2)) for x in R if x[2]>x[1]+.05]))
    for x in R[:14]: print('%-20s dis %.2f -> %.2f  yan %.2f -> %.2f  ucgen %d -> %d'%x)
