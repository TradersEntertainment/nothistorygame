# t68 çözüm ad kare:yön png yüz,yüz : yakın plan + yüz bilgisi
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[2]; m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=dict(np.load(S+'/%s/%s.npz'%(sys.argv[1],x))); dk=doku_oku(KOK,x); g=K.pay_koy(d['isr'])[A.g]; R=[]
yz=[int(q) for q in sys.argv[5].split(',')] if len(sys.argv)>5 else []
bo=np.full((len(m.F),3),185.); bo[(A.bacak[A.F].sum(1)>1)]=(70,110,240); bo[(A.kumas[A.F].sum(1)>1)]=(90,200,90); bo[(A.astar[A.F].sum(1)>1)]=(230,220,60); bo[(A.gizli_bacak[A.F].sum(1)>1)]=(200,60,220); bo[(A.ayak[A.F].sum(1)>1)]=(230,120,40)
for t in yz: bo[t]=(255,0,0)
for q in sys.argv[3].split(','):
    k,y=q.split(':'); k=int(k); y=float(y); r=[]
    for V,J,W,gg,b in ((m.V,m.J,m.W,None,None),(d['V'],d['J'],d['W'].astype(float),g,None),(d['V'],d['J'],d['W'].astype(float),g,bo)):
        P=deri(V,J,W,m.MW[k]); gz=None if gg is None else olc.geri_kare(gg,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.))
        im=ciz(m,P,y,egim=10.,doku=dk,s=400.,geri=gz,zemin=True,boya=b)[0]; r.append(yaz(im[int(im.shape[0]*.5):],q+' '+m.kare[k][0]))
    R.append(yan_yana(r))
w=max(i.shape[1] for i in R); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in R],0)).save(sys.argv[4])
for t in yz:
    F=A.F[t]; Y=np.zeros((3,m.nb)); [np.add.at(Y[i],d['J'][m.F[t][i]],d['W'][m.F[t][i]]) for i in range(3)]
    print(t,A.X[F].round(2).tolist(),'KAgBay'[0:0]+''.join('y' if A.ayak[v] else 'g' if A.gizli_bacak[v] else 'B' if A.bacak[v] else 'K' if A.kumas[v] else 'A' if A.astar[v] else '-' for v in F),'gizli',m.gizli[t],'pel',A.pel[F].round(1),[{m.kemik[j]:round(float(Y[i][j]),2) for j in np.argsort(-Y[i])[:3] if Y[i][j]>.02} for i in range(3)])
