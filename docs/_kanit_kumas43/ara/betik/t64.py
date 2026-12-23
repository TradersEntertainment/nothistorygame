# t64 <ad> <kural:yit,...> <hareket:kare:yön,...> <png>: ham | her kural (ağırlık h1) ; en kötü dur karesini yazar
import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]; m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x)
f=S+'/h1/%s.npz'%x; f=f if os.path.exists(f) else S+'/h2/%s.npz'%x; no=np.zeros(len(m.F),bool); d=dict(np.load(f)) if os.path.exists(f) else dict(J=m.J,W=m.W,V=m.V)
F=A.F; b=np.full((len(F),3),190.); q2=lambda q:q[F].sum(1)>=2
b[q2(A.kumas)]=(90,200,90); b[q2(A.astar)]=(230,220,60); b[q2(A.bacak)]=(70,110,240); b[q2(A.gizli_bacak)]=(200,60,220); b[q2(A.ayak)]=(230,50,40); b[A.kapak]=(255,140,0)
R=[]
ku=[None]+[z.split(':') for z in sys.argv[2].split(',')]; rs=[None]
for z in ku[1:]:
    if hasattr(A,'_isr'): del A._isr
    rs.append(K.isaret(m,A,z[0],float(z[1])))
    o=olc.olc(m,[i for i,k in enumerate(m.kare) if k[0] in('dur','konus')][::3],d['J'],d['W'],V=d['V'],atik=no,geri=K.pay_koy(rs[-1])[A.g],s=170.); e=olc.ozet(m,o); print(z,{h:(round(e[h]['oran'],2),e[h]['kare'],e[h]['yon']) for h in e})
for q in sys.argv[3].split(','):
    h,k,y=q.split(':'); k=int(k); y=float(y); k=k if h=='*' else [i for i,z in enumerate(m.kare) if z[0]==h][k]; r=[]
    for z,c in zip(ku,rs):
        V,J,W=(m.V,m.J,m.W) if z is None else (d['V'],d['J'],d['W'].astype(float)); P=deri(V,J,W,m.MW[k])
        for bo in ((None,) if z is None else (None,b)):
            gz=None if z is None else olc.geri_kare(K.pay_koy(c)[A.g],P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.))
            im=ciz(m,P,y,egim=10.,doku=dk,s=300.,geri=gz,zemin=True,boya=bo)[0]; r.append(yaz(im[int(im.shape[0]*.4):],'%s %s'%(q,'ham' if z is None else z)))
    R.append(yan_yana(r))
w=max(i.shape[1] for i in R); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in R],0)).save(sys.argv[4])
