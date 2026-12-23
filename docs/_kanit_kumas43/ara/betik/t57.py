import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *
S='/tmp/claude-0/s/986356826775/scratchpad'; m=olc.yukle(S+'/poz2','tolga_fessiz'); A=K.Ag(m); d=np.load(S+'/i1/tolga_fessiz.npz'); g=K.pay_oku(m,A,d)
k=[i for i,z in enumerate(m.kare) if z[0]=='yuru'][5]; y=225.; B=bakis(y,10.)
P=deri(m.V,m.J,m.W,m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,m.J,m.W,k),B)
ab=K.ayak_butun(A); q=ab[A.g]|A.ayak[A.g]
print('kök y',m.kok[k][1,3],'bakış y',B[2],'ayak y min/maks',P[q][:,1].min(),P[q][:,1].max())
# taban yüzleri: iki ayrı ayak
F=m.F; X=P@B.T; s=500.; x0,y0=X[:,0].min(),X[:,1].min(); W=int(np.ptp(X[:,0])*s)+2; H=int(np.ptp(X[:,1])*s)+2
def kaz(X,tri):
    bas,fz,ft,fb=katmanlar(X,F[tri],x0,y0,s,W,H); r=np.full(W*H,-1); d_=np.nonzero(np.diff(bas)>0)[0]; r[d_]=tri[ft[bas[d_]]]; return r
tum=np.arange(len(F)); kal=np.nonzero(~d['atik'])[0]
a=kaz(X,tum); X2=X.copy(); X2[:,2]+=gz; b=kaz(X2,tum); c=kaz(X,kal)
alt=np.arange(W*H)//W < 0.14*s
for ad,z in (('geri',b),('atik',c)):
    f=alt&(a>=0)&(a!=z); pr,n=np.unique(np.stack([a[f],z[f]]),axis=1,return_counts=True); o=np.argsort(-n)[:8]
    for i in o:
        t,u=pr[:,i]; w=lambda t: (-1,) if t<0 else (int(t),A.bacak[A.F[t]].tolist(),A.ayak[A.F[t]].tolist(),A.kumas[A.F[t]].tolist(),np.round(P[F[t]][:,1],3).tolist(),np.round(gz[F[t]],3).tolist(),bool(m.gizli[t]),bool(d['atik'][t]))
        print(ad,n[i],w(t),'->',w(u))
