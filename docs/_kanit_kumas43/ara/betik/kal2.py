# kalan delikler: sınıf boyası + iki taraf
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43
from cekirdek import *; from goster import yan_yana,yaz,KOK,cift_kare; from once_sonra import uygula
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
dz,out=sys.argv[1:3]; st=[]
for x in sys.argv[3:]:
    ad,k,ys=x.split(':'); k=int(k); m=olc.yukle(S+'/poz0',ad); A=kumas43.Ag(m); dk=doku_oku(KOK,ad); J,W,at,V=uygula(m,dz)
    c=np.zeros(A.n,int); c[A.bol]=5; c[A.astar]=1; c[A.bacak]=2; c[A.gizli_bacak]=3; c[A.kumas]=4
    kc=c[A.F]; bo=np.full((len(m.F),3),(150.,150,150))
    for q,r in ((5,(120,120,200)),(1,(255,0,255)),(2,(255,140,0)),(3,(255,40,0)),(4,(0,200,80))): bo[(kc==q).sum(1)>=2]=r
    P=deri(V,J,W,m.MW[k]); sr=[]
    for y in ys.split(','):
        im,r,n=cift_kare(m,dk,k,float(y),280.,J,W,atik=at,V=V)
        b=ciz(m,P,float(y),egim=10,s=280.,boya=bo[~at],tri=~at)[0]
        u=int(im.shape[0]*.25)
        sr+=[yaz(im[u:],'%s %s%d y%s'%(ad,*m.kare[k],y)),r[u:],b[u:]]
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st)
Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(out)
