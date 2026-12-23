# yan.py png model listesi kareler(h:k:y,..) : eski boya (ESKI) | yeni boya
import sys,os; os.environ['OLC']=os.environ.get('OLC','300'); from kim import *; import kim
I=[]
for ad in sys.argv[2].split(','):
    B=[]
    for es in ('1',''):
        os.environ['ESKI']=es; M.clear(); B.append(yuk(ad))
    m,A,d,dk,_,c=B[1]
    for f in sys.argv[3].split(','):
        h,k,y=f.split(':'); k=m.kare.index((h,int(k))); y=float(y); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; b_=X[m.F[m.bolge].ravel()]; x0=b_[:,0].min()-.03; W=int((b_[:,0].max()+.03-x0)*s)
        R=[ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=b[4][t],x0=x0,y0=X[:,1].min()-.03,W=W,H=int(UST*s))[0] for b in B]; R[0]=yaz(R[0].copy(),'%s %s'%(ad,f)); I.append(yan_yana(R))
sat=[]; i=0
while i<len(I):
    q=[I[i]]; w=I[i].shape[1]; i+=1
    while i<len(I) and w+I[i].shape[1]+12<1950: w+=I[i].shape[1]+12; q.append(I[i]); i+=1
    hh=max(z.shape[0] for z in q); sat.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+5),(0,12),(0,0)),constant_values=60) for z in q],1))
w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); o.save(sys.argv[1]); print(o.size)
