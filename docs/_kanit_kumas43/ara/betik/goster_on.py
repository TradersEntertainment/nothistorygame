# goster_on.py png sütun başla bit: on/sira.txt sırasındaki modeller, en çok değiştikleri kare: şimdiki | yeni
import sys; a=sys.argv; from kim import *
L=[l.split() for l in open(S+'/on/sira.txt')]; L=L[int(a[3]):int(a[4])] if a[3].isdigit() else [next(x for x in L if x[1]==q) for q in a[3].split(',')]; I=[]
for _,ad,k,y,*_ in L:
    m,A,d,dk,bo,c=yuk(ad); yen=np.load(S+'/on/%s.npz'%ad)['yen']; k=int(k[1:]); y=float(y); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.))
    X=P@olc.bakis(y,10.).T; b_=X[m.F[m.bolge].ravel()]; x0=b_[:,0].min()-.03; x1=b_[:,0].max()+.03; y0=X[:,1].min()-.03; W=int((x1-x0)*s); H=int(UST*s)
    R=[ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=b[t],x0=x0,y0=y0,W=W,H=H)[0] for b in (bo,yen)]; R[0]=yaz(R[0].copy(),'%s %d %d'%(ad,k,y)); I.append(yan_yana(R)); M.clear()
n=int(a[2]); sat=[]; i=0; en=1950/float(os.environ.get('F','1'))
while i<len(I):
    q=[I[i]]; w=I[i].shape[1]; i+=1
    while i<len(I) and w+I[i].shape[1]+12<en: w+=I[i].shape[1]+12; q.append(I[i]); i+=1
    hh=max(z.shape[0] for z in q); sat.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+5),(0,12),(0,0)),constant_values=60) for z in q],1))
w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); f=min(1,1950/max(o.size)); o.resize((int(o.size[0]*f),int(o.size[1]*f))).save(a[1]); print(o.size,f)
