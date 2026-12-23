# iki.py png çöz1,çöz2 ad:hareket:kare:yön ...: aynı kare iki çözüm (boyasız temel boya)
import sys,os; from kim import *; import kim
c1=sys.argv[2].split(','); R=[]
def tek(q,ck):
    kim.CK=ck; M.clear(); ad,h,k,y=q.split(':'); y=float(y); m,A,d,dk,bo,c=yuk(ad); k=int(h[1:]) if h[0]=='#' else m.kare.index((h,int(k))); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; cx=m.MW[k][m.kemik.index('Pelvis')]; b_=X[m.F[m.bolge].ravel()]; x0=(b_[:,0].min()+b_[:,0].max())/2-.62; return ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=bo[t],x0=x0,y0=X[:,1].min()-.03,W=int(1.24*s),H=int(UST*s))[0]
for q in sys.argv[3:]: I=[tek(q,c) for c in c1]; I[0]=yaz(I[0].copy(),q); R.append(yan_yana(I))
n=max(1,int(1950//(R[0].shape[1]+12))); hh=max(r.shape[0] for r in R); sat=[np.concatenate([np.pad(z,((0,5),(0,12),(0,0)),constant_values=60) for z in R[i:i+n]],1) for i in range(0,len(R),n)]; w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); o.save(sys.argv[1]); print(o.size)
