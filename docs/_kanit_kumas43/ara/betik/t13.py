# astar rengi denetimi: önce / sonra, en çok iç yüz görünen kareler
from PIL import Image
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, copy, os
from cekirdek import *; from goster import yan_yana,yaz,KOK
import kumas43_paketle as PK
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for ad in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',ad); olc.hazirla(m); dk=doku_oku(KOK,ad)
    bx,bp,pal=PK.astar_renk(m,np.zeros(len(m.F),bool)); al=np.linalg.norm(np.cross(m.V[m.F[bx][:,1]]-m.V[m.F[bx][:,0]],m.V[m.F[bx][:,2]]-m.V[m.F[bx][:,0]]),axis=1).sum()/2*1e4*m.olcek**2 if len(bx) else 0
    print(ad,'boyanan',len(bx),'üçgen %.0f cm²'%al,'palet',pal,flush=True)
    b=copy.copy(m); n=len(m.V); b.F=m.F.copy(); f=m.F[bx].ravel(); b.F[bx]=np.arange(n,n+len(f)).reshape(-1,3)
    P=np.array(pal) if pal else np.zeros((0,3)); r=P[np.repeat(bp,3)] if len(bx) else np.zeros((0,3))
    b.UV=np.concatenate([m.UV,r[:,:2]]); c=np.ones((len(f),4)); c[:,:3]=r[:,2:]; b.C=np.concatenate([m.C,c]); 
    fr=[i for i,k in enumerate(m.kare) if k[0] in ('yuru','kos','otur')][::3]
    isr=np.zeros(len(m.F),bool); isr[bx]=True; X=[]
    for i in fr:
        Pz=deri(m.V,m.J,m.W,m.MW[i])
        for y in range(0,360,45):
            Q=Pz@bakis(y,8.).T; x0,y0=Q[:,0].min(),Q[:,1].min(); w=int(np.ptp(Q[:,0])*120)+2; h=int(np.ptp(Q[:,1])*120)+2
            bas,fz,ft,fb=katmanlar(Q,m.F,x0,y0,120.,w,h); d=np.nonzero(np.diff(bas)>0)[0]; X.append((isr[ft[bas[d]]].sum(),i,y))
    X.sort(reverse=True); sr=[]
    for _,i,y in X[:2]:
        Pz=deri(m.V,m.J,m.W,m.MW[i]); 
        for q in (m,b):
            Z=Pz if q is m else np.concatenate([Pz,Pz[f]]); im=ciz(q,Z,float(y),doku=dk,s=230.)[0]; sr.append(yaz(im[int(im.shape[0]*.35):],'%s %s%d y%d'%(ad,*m.kare[i],y)))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[1])
