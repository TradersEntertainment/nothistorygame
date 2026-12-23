# sec_uc.py ad kare(h:k:y) x0 y0 x1 y1 (kim.py karesinin SOL resmindeki piksel, OLC ölçeğinde): oradaki üçgenler
import sys,os; from kim import *
import kumas43_renk as RK
def dinlenme(m,d,g,t):
    r=np.zeros(len(m.F)); n=0
    for k,(h,j) in enumerate(m.kare):
        if h!='dur' or n>=2: continue
        n+=1
        for y in range(0,360,45):
            G=RK.gorunen(m,d,g,k,float(y),t,m.F[t]); r+=np.bincount(G[G>=0],minlength=len(m.F))
    return r/n
if __name__=='__main__':
    ad,h,k,y=sys.argv[1].split(':'); x0,y0,x1,y1=map(int,sys.argv[2:6]); y=float(y); m,A,d,dk,bo,c=yuk(ad); k=m.kare.index((h,int(k))); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]
    P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; b_=X[m.F[m.bolge].ravel()]; xx=b_[:,0].min()-.05; yy=X[:,1].min()-.03; H=int(UST*s)
    G=RK.gorunen(m,d,g,k,y,t,m.F[t]); u=np.unique(m.F[t]); X2=X; gx=X2[u,0].min()-.05; gy=X2[u,1].min()-.05
    # kim karesi pikseli -> metre -> G pikseli
    wx=lambda p:(p/s+xx-gx)*RK.OLCEK; wy=lambda p:((H-p)/s+yy-gy)*RK.OLCEK
    a=sorted((wy(y0),wy(y1))); q=G[int(a[0]):int(a[1])+1,int(wx(x0)):int(wx(x1))+1]; T,n=np.unique(q[q>=0],return_counts=True); rn=dinlenme(m,d,g,t); al=RK._alan(m,olc.hazirla(m)[0]); re=olc.hazirla(m)[4]
    for i in np.argsort(-n)[:12]: z=T[i]; print(z,'px',n[i],'gizli',m.gizli[z],'dinlenme %.0f'%rn[z],'alan %.0fcm2'%(al[z]*1e4),'bacak',A.bacak[A.F[z]].sum(),'astar',A.astar[A.F[z]].sum(),'isr',d['isr'][A.F[z]],'Lab',np.round(re[z]),'duz',np.ptp(m.UV[m.F[z]],axis=0).max()<1e-6,'O',np.round(A.X[A.F[z]].mean(0),2))
