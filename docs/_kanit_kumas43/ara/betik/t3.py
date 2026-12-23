import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
ad=sys.argv[1]; h_=sys.argv[2]
m=olc.yukle(S+'/poz0',ad); c=K.Cozum(m); A=c.A
kk=[i for i,x in enumerate(m.kare) if x[0]==h_]
def yaz(t): 
    o=c.olc(kk,cift=True); q=np.unravel_index(o['T'].argmax(),o['T'].shape); print(t,'en kötü %.2f ort %.3f'%(o['T'].max()/o['S']*100,o['T'].mean()/o['S']*100),kk[q[0]],olc.YON[q[1]]); return o
c.kur(); yaz('ilk')
for sk in (1,10,100,1000):
    c.sik[:]=sk; c.BA=A.bacak_alani(c.sik); c.al=np.where(A.kumas,1.0,0); c.kur(); o=yaz('sik %d'%sk)
F=A.F; p=o['cift']; 
el=np.linalg.norm(A.X[F]-A.X[np.roll(F,1,1)],axis=2).max(1)
u,n=np.unique(p[:,2],return_counts=True); s=np.argsort(-n)[:12]
for i in s:
    b=u[i]; a=np.bincount(p[p[:,2]==b,1]).argmax()
    print('B',b,n[i],'kenar %.3f'%el[b],'y %.2f'%A.X[F[b]].mean(0)[1],A.X[F[b]].mean(0).round(2),'A',a,'kenar %.3f'%el[a],A.X[F[a]].mean(0).round(2),'gizli',m.gizli[a],'uz',A.uzak[F[b]].round(3), 'renk',m._haz[4][b].round(0),m._haz[4][a].round(0),'kumas',m.kumas[b],'snf',m._haz[3][b],m._haz[3][a])
