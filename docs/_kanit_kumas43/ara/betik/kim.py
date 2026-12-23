# kim.py png sütun ad:hareket:kare:yön ... : boyalı son hâl | sınıf haritası (gri dış kumaş, mavi astar/iç, camgöbeği tek renk iç, kırmızı gizli bacak, turuncu görünen bacak, yeşil ayak, mor: düz renk bacak)
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, kumas43_paketle as PK
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; import os; CK=os.environ.get('CK','son'); ONCE=os.environ.get('ONCE'); s=float(os.environ.get('OLC','300')); UST=float(os.environ.get('UST','1.0'))
M={}
def yuk(ad):
    if ad in M: return M[ad]
    m=olc.yukle(S+'/poz2',ad); A=K.Ag(m); f=S+'/%s/%s.npz'%(CK,ad); d=dict(np.load(f)) if os.path.exists(f) else dict(V=m.V,J=m.J,W=m.W,atik=np.zeros(len(m.F),bool),isr=np.full(A.n,-1))
    dk=doku_oku(KOK,ad); bx,bp,pal=PK.astar_renk(m,d['atik'],None if os.environ.get('ESKI') else d); h,w=dk.shape[:2]; bo=np.full((len(m.F),3),-1.)
    for i,(u,v,ton) in enumerate(pal): bo[bx[bp==i]]=dk[int(v*(h-1)),int(u*(w-1))].astype(float)*ton
    F=A.F; ay=A.ayak[F].any(1); ba=A.bacak[F].any(1)&~ay; giz=m.gizli; duz=(np.ptp(m.UV[m.F],axis=1).max(1)<1e-6)
    c=np.full((len(F),3),190.); a=A.astar[F].any(1)&~ba&~ay; c[a]=(60,90,230); c[a&duz]=(60,220,230); c[(~a)&~ba&~ay&duz]=(150,240,150); c[ba]=(240,150,40); c[ba&giz]=(230,40,40); c[ba&duz]=(200,60,220); c[ay]=(40,170,60); c[~m.bolge]=(120,120,120)
    M[ad]=(m,A,d,dk,bo,c); return M[ad]
def cizim(q):
    ad,h,k,y=q.split(':'); y=float(y); m,A,d,dk,bo,c=yuk(ad); k=int(h[1:]) if h[0]=='#' else m.kare.index((h,int(k)))
    g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.))
    X=P@olc.bakis(y,10.).T; bo_=X[m.F[m.bolge].ravel()]; x0=bo_[:,0].min()-.05; x1=bo_[:,0].max()+.05; y0=X[:,1].min()-.03; W=int((x1-x0)*s); H=int(UST*s); R=[]
    if ONCE: R.append(ciz(m,deri(m.V,m.J,m.W,m.MW[k]),y,egim=10.,doku=dk,s=s,zemin=True,x0=x0,y0=y0,W=W,H=H)[0])
    R+=[ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=b[t],x0=x0,y0=y0,W=W,H=H)[0] for b in (bo,c)]
    R[0]=yaz(R[0].copy(),q); return yan_yana(R)
if __name__=='__main__':
    n=int(sys.argv[2]); I=[cizim(q) for q in sys.argv[3:]]; sat=[]
    for i in range(0,len(I),n):
        q=I[i:i+n]; hh=max(z.shape[0] for z in q); sat.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+5),(0,12),(0,0)),constant_values=60) for z in q],1))
    w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); f=min(1,1950/max(o.size)); o.resize((int(o.size[0]*f),int(o.size[1]*f))).save(sys.argv[1]); print(o.size,f)
