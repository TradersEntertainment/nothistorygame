import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
m=olc.yukle(S+'/poz0','baltaoglu'); A=K.Ag(m); d=np.load(S+'/c3t/baltaoglu.npz'); g=K.bacak_payi(m,A)
J,W,V,at=d['J'],d['W'].astype(float),d['V'],d['atik']; fr=[0,1,2,8,20]
n=np.zeros_like(at)
for nm,a in (('taban',(m.J,m.W,m.V,n)),('taban+atik',(m.J,m.W,m.V,at)),('ağırlık',(J,W,m.V,n)),('ağırlık+çekme',(J,W,V,n)),('çekme',(m.J,m.W,V,n)),('hepsi',(J,W,V,at))):
    o=olc.olc(m,fr,a[0],a[1],V=a[2],atik=a[3],geri=g); print(nm,(o['T']/o['S']*100).max(1).round(2))
o=olc.olc(m,[2],J,W,V=V,atik=at,geri=g,cift=True,yon=np.array([0.])); c=o['cift']; snf=m._haz[3]
a,b=c[:,1],c[:,2]; print('A sınıf',np.unique(snf[a],return_counts=True),'gizli',m.gizli[a].mean(),'gizli bacak',A.gizli_bacak[A.F[a]].any(1).mean()); print('B',np.unique(snf[b],return_counts=True),'yük',m.orta0[a][:,1].mean(),m.orta0[b][:,1].mean(), 'renk farkı',np.linalg.norm(m._haz[4][a]-m._haz[4][b],axis=1).mean())
