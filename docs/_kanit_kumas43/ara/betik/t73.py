import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad/'
m=olc.yukle(S+'poz2',sys.argv[1]); A=K.Ag(m); fy=A.Y0[:,[i for i,q in enumerate(m.kemik) if 'Foot' in q or 'Toe' in q]].sum(1)
d=np.load(S+'son/%s.npz'%sys.argv[1]); ix=[m.kemik.index('L_CalfEtek'),m.kemik.index('R_CalfEtek')]; e=np.zeros(A.n); np.maximum.at(e,A.g,(np.isin(d['J'],ix)*d['W']).sum(1))
q=~A.bacak&A.bol&(A.X[:,1]<A.bilek+.06)&(fy>.4); print('bilek',A.bilek,'uc',A.uc,'aday',q.sum())
kom={i:set() for i in np.nonzero(q)[0]}
for a,b in A.E:
    if a in kom: kom[a].add(b)
    if b in kom: kom[b].add(a)
for i in list(kom)[:40]:
    k=list(kom[i]); print(A.X[i].round(2),'K' if A.kumas[i] else 'A' if A.astar[i] else '-','fy %.2f etek %.2f'%(fy[i],e[i]),'N',A.N[i].round(1),'komşu bacak %d/%d en yüksek %.2f'%(A.bacak[k].sum(),len(k),A.X[k][:,1].max()))
