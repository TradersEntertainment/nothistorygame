# cent.py png ad:#k:0:yön ... : dinlenme (atılanlar kara) sınıf | kare eski ağ sınıf (atılanlar kara) | kare yeni ağ sınıf, yalnız bacak yöresi
import sys; from kim import *
R=[]
for q in sys.argv[2:]:
    ad,h,k,y=q.split(':'); y=float(y); m,A,d,dk,bo,c=yuk(ad); c2=c.copy(); c2[d['atik']]=(0,0,0); k=int(h[1:]); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; I=[]
    for v,j,w,mw,tri,b,gg in ((m.V,m.J,m.W,m.MW[0],None,c2,None),(m.V,m.J,m.W,m.MW[k],None,c2,None),(d['V'],d['J'],d['W'].astype(float),m.MW[k],t,c2,g)):
        P=deri(v,j,w,mw); gz=None if gg is None else olc.geri_kare(gg,P[:,1],olc.normal_kare(m,j,w,k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; b_=X[m.F[m.bolge].ravel()]; x0,x1=b_[:,0].min()-.03,b_[:,0].max()+.03; y0=X[:,1].min()-.03
        I.append(ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=tri,boya=b if tri is None else b[tri],x0=x0,y0=y0,W=int((x1-x0)*s),H=int(UST*s))[0])
    I[0]=yaz(I[0].copy(),q); R.append(yan_yana(I))
hh=max(r.shape[0] for r in R); n=2; sat=[np.concatenate([np.pad(z,((0,5),(0,12),(0,0)),constant_values=60) for z in R[i:i+n]],1) for i in range(0,len(R),n)]
w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); f=min(1,1950/max(o.size)); o.resize((int(o.size[0]*f),int(o.size[1]*f))).save(sys.argv[1])
