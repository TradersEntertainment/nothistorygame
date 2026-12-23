import sys,glob,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from concurrent.futures import ProcessPoolExecutor
S='/tmp/claude-0/s/986356826775/scratchpad'
def bir(f):
    x=os.path.basename(f)[:-4]; m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(f)
    ay=m.yogun()[:,[i for i,q in enumerate(m.kemik) if 'Foot' in q or 'Toe' in q]].sum(1)[m.F].mean(1)
    t=d['atik']&(ay>.5)&(m.orta0[:,1]<A.bilek+.03)
    V=m.V[m.F]; al=np.linalg.norm(np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]),axis=1)*.5*1e4
    return x,A.yerde,int(t.sum()),al[t].sum(),int((t&A.kapak).sum()),int(d['atik'].sum())
if __name__=='__main__':
    fs=[f for k in sys.argv[1:] for f in sorted(glob.glob(S+'/%s/*.npz'%k))]
    with ProcessPoolExecutor(2) as e: r=list(e.map(bir,fs))
    r.sort(key=lambda q:-q[3])
    for q in r:
        if q[2]: print('%s%s %d(%d kapak) %.0fcm2'%(q[0],'*' if q[1] else '',q[2],q[4],q[3]),end=' | ')
    print(len([q for q in r if q[2]]),'/',len(r))
