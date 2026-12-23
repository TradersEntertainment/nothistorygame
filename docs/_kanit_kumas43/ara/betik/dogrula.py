import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import numpy as np
from cekirdek import Model
S='/tmp/claude-0/s/986356826775/scratchpad'
def yog(m,J,W):
    Y=np.zeros((len(J),m.nb))
    for k in range(4): np.add.at(Y,(np.arange(len(J)),J[:,k]),W[:,k])
    return Y
for x in sys.argv[1:]:
    ad,dz=x.split(':'); a=Model(S+'/poz0',ad); b=Model(S+'/poz1',ad); d=np.load(S+'/%s/%s.npz'%(dz,ad)); n=len(a.V)
    print(ad,'köşe',n,'>',len(b.V),'üçgen',len(a.F),'>',len(b.F),'atık',d['atik'].sum(),'| konum farkı en çok %.5f'%np.abs(b.V[:n]-d['V']).max(),'ağırlık farkı en çok %.4f'%np.abs(yog(b,b.J[:n],b.W[:n])-yog(a,d['J'],d['W'].astype(float))).sum(1).max(),'poz farkı %.6f'%np.abs(a.M-b.M).max())
