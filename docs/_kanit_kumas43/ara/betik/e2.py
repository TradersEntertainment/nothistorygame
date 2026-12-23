# e2: <çözüm> <ad:hareket:n:yön[:egim]> — alt bölge yakın çekim: önce, sonra, sınıf boyası
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for q in sys.argv[2].split(','):
    x,h,n,y=q.split(':')[:4]; e=float((q.split(':')+[8])[4])
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]
    F=A.F; b=np.full((len(F),3),190.); f=lambda q:q[F].sum(1)>=2
    b[f(A.kumas)]=(90,200,90); b[f(A.astar)]=(230,220,60); b[f(A.bacak)]=(70,110,240); b[f(A.gizli_bacak)]=(200,60,220); b[f(A.ayak)]=(230,50,40); b[A.kapak]=(255,140,0)
    g=K.pay_oku(m,A,d); F0=m.F.copy()
    sr=[]
    P=deri(m.V,m.J,m.W,m.MW[k]); im=ciz(m,P,float(y),egim=e,doku=dk,s=420.)[0]; sr.append(yaz(im[int(im.shape[0]*.6):],q))
    P=deri(d['V'],d['J'],d['W'],m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); B=olc.bakis(float(y),e); 
    gz=olc.geri_kare(g,P[:,1],N,B); tr=~d['atik']
    for bo in (None,b):
        im=ciz(m,P,float(y),egim=e,doku=dk,s=420.,boya=None if bo is None else b[tr],tri=np.nonzero(tr)[0],geri=gz,zemin=True)[0]; sr.append(yaz(im[int(im.shape[0]*.6):],q))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[3])
