# gos6.py png başla bit : KARA kapalı | açık, en çok değişen kare
import sys,os; os.environ['ESKI']='1'; os.environ.setdefault('CK','son_v3'); from kim import *; import re
L=[l.split()[0] for l in sorted((x for k in range(4) for x in open('k/h2_%d.txt'%k) if 'HATA' not in x),key=lambda x:-int(x.split()[2]))]
if sys.argv[2].isdigit(): L=L[int(sys.argv[2]):int(sys.argv[3])]
else: L=sys.argv[2].split(',')
I=[]
for ad in L:
    M.clear(); z=np.load(S+'/on6/%s.npz'%ad); m,A,d,dk,_,c=yuk(ad); k,y=int(z['en'][1]),float(z['en'][2]); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; b_=X[m.F[m.bolge].ravel()]; x0=b_[:,0].min()-.03; W=int((b_[:,0].max()+.03-x0)*s)
    B=[np.where(z[q]>=0,z[q],z['b0']) for q in ('r0','r1')]
    R=[ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=b[t],x0=x0,y0=X[:,1].min()-.03,W=W,H=int(UST*s))[0] for b in B]; R[0]=yaz(R[0].copy(),'%s %s%d %d'%(ad,*m.kare[k],y)); I.append(yan_yana(R))
sat=[]; i=0
while i<len(I):
    q=[I[i]]; w=I[i].shape[1]; i+=1
    while i<len(I) and w+I[i].shape[1]+12<1950: w+=I[i].shape[1]+12; q.append(I[i]); i+=1
    hh=max(z.shape[0] for z in q); sat.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+5),(0,12),(0,0)),constant_values=60) for z in q],1))
w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=60) for z in sat],0)); o.save(sys.argv[1]); print(o.size)
