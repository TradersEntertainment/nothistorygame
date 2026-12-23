import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from t6 import geri_kur
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz0',ad); A=K.Ag(m); d=np.load(S+'/c1/%s.npz'%ad); ge=geri_kur(m,A,.06); gd=np.zeros(A.n); gd[A.g]=ge
    fr=range(0,len(m.kare),3); J,W,V=d['J'],d['W'].astype(float),d['V']
    o=olc.olc(m,fr,J,W,V=V,atik=d['atik'],s=130.,geri=ge,cift=True); c=o['cift']
    a=c[:,1]; ay=A.ayak[A.F[a]].any(1); gz=m.gizli[a]; uz=m.uzuv[a]|m.kalca[a]; ga=gd[A.F[a]].min(1)
    h=m.orta0[a][:,1]
    print(ad,'ort %.3f'%(o['T'].mean()/o['S']*100),'ayak %.2f'%ay.mean(),'| payı tam alan (>5cm) %.2f az %.2f'%((ga>.05).mean(),(ga<=.05).mean()),'| gizli %.2f uzuv %.2f'%((gz&~ay).mean(),(uz&~ay).mean()),'renk<9 %.2f'%(np.linalg.norm(m._haz[4][c[:,1]]-m._haz[4][c[:,2]],axis=1)<9).mean())
    hk={}
    for f in c[:,0]: hk[m.kare[f][0]]=hk.get(m.kare[f][0],0)+1
    print('   ',sorted(((k,round(v/len(c),2)) for k,v in hk.items()),key=lambda e:-e[1])[:6])
