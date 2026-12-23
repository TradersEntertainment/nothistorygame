# t82 png sütun ad... : KARA_ACIK açıkken boyanan yüzlerin en çok göründüğü yürüme karesi: boyasız | boyalı
import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, kumas43_paketle as PK
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
class H(set):
    def __contains__(s,x): return True
PK.KARA_ACIK=H(); R=[]
for ad in sys.argv[3:]:
    m=olc.yukle(S+'/poz2',ad); A=K.Ag(m); p=S+'/son/%s.npz'%ad
    d=dict(np.load(p)) if os.path.exists(p) else dict(V=m.V,J=m.J,W=m.W,atik=np.zeros(len(m.F),bool),isr=np.full(A.n,-1)); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; dk=doku_oku(KOK,ad); h,w=dk.shape[:2]
    bx,bp,pal=PK.astar_renk(m,d['atik']); bo=np.full((len(m.F),3),-1.); say=np.zeros(len(m.F),bool)
    for i,(u,v,ton) in enumerate(pal): bo[bx[bp==i]]=dk[int(v*(h-1)),int(u*(w-1))].astype(float)*ton; say[bx[bp==i]]=ton==.85
    en=(-1,)
    for k in [k for k,q in enumerate(m.kare) if q[0] in('dur','yuru')][::3]:
        P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'].astype(float),k)
        for y in range(0,360,45):
            B=olc.bakis(y,10.); X=P@B.T; X[:,2]+=olc.geri_kare(g,P[:,1],N,B); x0,y0=X[:,0].min(),X[:,1].min(); ww=int(np.ptp(X[:,0])*120)+2; hh=int(np.ptp(X[:,1])*120)+2; bas,fz,ft,fb=katmanlar(X,m.F[t],x0,y0,120.,ww,hh); q=np.nonzero(np.diff(bas)>0)[0]; c=say[t[ft[bas[q]]]].mean()
            if c>en[0]: en=(c,k,y,P,N)
    c,k,y,P,N=en; gz=olc.geri_kare(g,P[:,1],N,olc.bakis(y,10.)); im=[ciz(m,P,y,egim=10.,doku=dk,s=300.,geri=gz,zemin=True,tri=t,boya=b)[0] for b in (None,bo[t])]; im=[yaz(i[int(i.shape[0]*.42):],'%s k%d y%d %.2f%%'%(ad,k,y,c*100)) for i in im]; R.append(yan_yana(im)); print(ad,round(c*100,2),k,y,flush=True)
n=int(sys.argv[2]); o=[]
for i in range(0,len(R),n):
    q=R[i:i+n]; hh=max(z.shape[0] for z in q); o.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+6),(0,10),(0,0))) for z in q],1))
ww=max(z.shape[1] for z in o); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,ww-z.shape[1]),(0,0))) for z in o],0)); f=min(1,1950/max(o.size)); o.resize((int(o.size[0]*f),int(o.size[1]*f))).save(sys.argv[1])
