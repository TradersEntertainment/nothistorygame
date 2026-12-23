import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad/'
for x in sys.argv[1:]:
    m=olc.yukle(S+'poz2',x); A=K.Ag(m); f=S+'son/%s.npz'%x
    if not A.ada.any(): continue
    n=0
    if os.path.exists(f):
        d=np.load(f); g=np.nonzero(A.ada[A.g])[0]; W0=np.zeros((len(g),m.nb)); W1=W0.copy()
        for k in range(4): np.add.at(W0,(np.arange(len(g)),m.J[g][:,k]),m.W[g][:,k]); np.add.at(W1,(np.arange(len(g)),d['J'][g][:,k]),d['W'][g][:,k])
        n=int((abs(W0-W1).sum(1)>.05).sum())
    print(x,'ada düğümü',A.ada.sum(),'yükseklik %.2f'%A.X[A.ada][:,1].max(),'değişen köşe',n,flush=True)
