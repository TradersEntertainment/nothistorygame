# t35: <çözüm|-> <ad> <kare,..> : yakın çekim (bel altı), üst: önceki, orta: çözüm, alt: çözüm sınıf renkleri
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import yan_yana,yaz,KOK
from cekirdek import doku_oku,ciz,deri,bakis
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c,x=sys.argv[1:3]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); d0=np.load(S+'/%s/%s.npz'%(sys.argv[4],x)) if len(sys.argv)>4 else None; dk=doku_oku(KOK,x); g=K.bacak_payi(m,A); st=[]
F0=m.F; bac=A.bacak[A.F].sum(1); ast=A.astar[A.F].sum(1); bo=np.full((len(F0),3),-1.); bo[bac==3]=(60,90,230); bo[(bac>0)&(bac<3)]=(240,220,40); bo[(ast==3)&(bac==0)]=(230,60,60); bo[(ast>0)&(ast<3)&(bac==0)]=(240,140,40)
for t in range(3):
    a1=[]
    for q in sys.argv[3].split(','):
        h,i,yn=q.split(':'); k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; yn=float(yn)
        if t==0 and d0 is None: P=deri(m.V,m.J,m.W,m.MW[k]); gg=None; m.F=F0; b=None
        else:
            dd=d0 if t==0 else d; P=deri(dd['V'],dd['J'],dd['W'],m.MW[k]); N=olc.normal_kare(m,dd['J'],dd['W'],k); gg=olc.geri_kare(g,P[:,1],N,bakis(yn,10.)); s=~dd['atik']; m.F=F0[s]; b=bo[s] if t==2 else None
        im,_=ciz(m,P,yn,egim=10.,s=520.,doku=dk,boya=b,geri=gg); m.F=F0; a1.append(yaz(im[-520:],q))
    st.append(yan_yana(a1))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t35.png')
