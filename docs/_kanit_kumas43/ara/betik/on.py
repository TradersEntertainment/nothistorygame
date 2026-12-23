# on.py png sütun ad:hareket:kare:yön ... : şimdiki | onarılmış | sınıf
import kim, onar, numpy as np, sys; from kim import *
import importlib
def labrgb(L):
    fy=(L[...,0]+16)/116; fx=fy+L[...,1]/500; fz=fy-L[...,2]/200; f=lambda t: np.where(t>6/29,t**3,3*(6/29)**2*(t-4/29)); X=np.stack([f(fx)*.9505,f(fy),f(fz)*1.089],-1)
    l=X@np.linalg.inv(np.array([[.4124,.3576,.1805],[.2126,.7152,.0722],[.0193,.1192,.9505]])).T; l=np.clip(l,0,1); return np.where(l>.0031308,1.055*l**(1/2.4)-.055,12.92*l)*255
B={}
def boya(ad):
    if ad not in B:
        m,A,d,dk,bo,c=yuk(ad); h=onar.onar(m,A,d,bo); ix,e,mer=onar.palet(m,h); b=bo.copy()
        if len(ix): b[ix]=labrgb(mer[e])
        B[ad]=b; print(ad,'boyanan',len(ix),'renk',len(mer) if len(ix) else 0)
    return B[ad]
def sup(ad):
    m,A,d,dk,bo,c=yuk(ad); V0,N0,isa,snf,renk=olc.hazirla(m); duz=np.ptp(m.UV[m.F],axis=1).max(1)<1e-6; r=np.full((len(m.F),3),-1.); r[m.gizli&m.bolge]=(90,90,255); r[duz&~m.gizli]=(255,220,0); r[duz&m.gizli]=(0,230,230); r[(boya(ad)[:,0]>=0)]=r[(boya(ad)[:,0]>=0)]*.55; r[(boya(ad)[:,0]>=0)&(~m.gizli)&~duz]=(255,0,200); return r
def ciz3(q):
    ad,h,k,y=q.split(':'); y=float(y); m,A,d,dk,bo,c=yuk(ad); b2=boya(ad); k=int(h[1:]) if h[0]=='#' else m.kare.index((h,int(k)))
    g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.))
    X=P@olc.bakis(y,10.).T; bo_=X[m.F[m.bolge].ravel()]; x0=bo_[:,0].min()-.05; x1=bo_[:,0].max()+.05; y0=X[:,1].min()-.03; W=int((x1-x0)*s); H=int(UST*s)
    R=[ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=b[t],x0=x0,y0=y0,W=W,H=H)[0] for b in ((bo,b2,c,sup(ad)) if not os.environ.get('IKI') else (bo,b2))]
    R[0]=yaz(R[0].copy(),q); return yan_yana(R)
if __name__=='__main__':
    n=int(sys.argv[2]); I=[ciz3(q) for q in sys.argv[3:]]; sat=[]
    for i in range(0,len(I),n):
        q=I[i:i+n]; hh=max(z.shape[0] for z in q); sat.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+5),(0,12),(0,0)),constant_values=60) for z in q],1))
    w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); f=min(1,1950/max(o.size)); o.resize((int(o.size[0]*f),int(o.size[1]*f))).save(sys.argv[1]); print(o.size,f)
