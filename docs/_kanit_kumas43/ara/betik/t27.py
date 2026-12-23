# t27: işaretli pikseller (kırmızı) | işaretsiz; hangi yüz çifti
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); d=np.load(S+'/%s/%s.npz'%(sys.argv[2],x)); snf=m._haz[3]
for h,i in [a.split(':') for a in sys.argv[3].split(',')]:
    k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]
    for ad,(J,W,kw) in dict(once=(m.J,m.W,{}),sonra=(d['J'],d['W'],dict(V=d['V'],atik=d['atik'],geri=g))).items():
        o=olc.olc(m,[k],J,W,cift=True,**kw); p=o['cift']; print(x,h,i,ad,'yön başına',np.round(np.ravel(o['T'])/o['S']*100,2))
        c,n=np.unique(p[:,1:3],axis=0,return_counts=True); s=np.argsort(-n)[:12]
        for a,b in c[s]: 
            q=n[(c==[a,b]).all(1)][0]; print('   ',a,b,'px',q,'A y %.2f snf %d N %s renk %s bacak %s'%(m.orta0[a,1],snf[a],m._haz[1][a].round(1),m._haz[4][a].round(0),A.bacak[A.F[a]].astype(int)),'| B y %.2f snf %d N %s renk %s'%(m.orta0[b,1],snf[b],m._haz[1][b].round(1),m._haz[4][b].round(0)))
