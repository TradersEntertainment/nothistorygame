# t53: <çözüm> <ad listesi dosyası> <k/n>: kalkan bacak payı kazancı (delinme düşüşü, haklı bacağın örtülme artışı)
import sys,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, os
from cekirdek import katmanlar
S='/tmp/claude-0/s/986356826775/scratchpad'; c=sys.argv[1]; k_,n_=map(int,sys.argv[3].split('/'))
for x in [q.strip() for q in open(sys.argv[2])][k_::n_]:
    f=S+'/%s/%s.npz'%(c,x); m=olc.yukle(S+'/poz2',x); olc.hazirla(m)
    if K.kapali(m): print(x,'kapali',flush=True); continue
    A=K.Ag(m); d=np.load(f) if os.path.exists(f) else dict(V=m.V,J=m.J,W=m.W,atik=np.zeros(len(m.F),bool))
    r0=K.isaret(m,A); G=[K.pay_koy(r0)[A.g],K.pay_koy(K.kalkan(m,A,r0))[A.g]]; V0,N0,isa,snf,renk=m._haz
    ks=[q for q,z in enumerate(m.kare) if z[0] in ('yuru','yuru_hizli','kos','tekme')][::3]
    Fk=np.where(d['atik'][:,None],0,m.F); S0=olc.siluet(m); bac=A.bacak[A.F].sum(1)>=2; so=np.zeros((2,2)); em=np.zeros(2); nk=0
    for k in ks:
        P=olc.deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); y=P[:,1]
        for yn in range(0,360,45):
            nk+=1; B=olc.bakis(yn,10.); X=P@B.T; x0,y0=X[:,0].min(),X[:,1].min(); w=int(np.ptp(X[:,0])*200)+2; h=int(np.ptp(X[:,1])*200)+2
            Y=np.maximum(P[:,1],.001); u=[]
            for i,g in enumerate(G):
                X2=X.copy(); X2[:,2]+=olc.geri_kare(g,y,N,B); bas,fz,ft,fb=katmanlar(X2,Fk,x0,y0,200.,w,h); a=np.full(w*h,-1); q=np.diff(bas)>0; a[q]=ft[bas[:-1][q]]; u.append(a)
                M=olc._maske(X2,Y,Fk,V0,N0,snf,renk,isa,x0,y0,200.,w,h); so[i,0]+=(M==2).sum(); em[i]=max(em[i],(M==2).sum())
                if i==0: M0=M
            a,b=u; q=(a>=0)&(b>=0)&(a!=b); q[q]=bac[a[q]]&~bac[b[q]]&(np.linalg.norm(renk[a[q]]-renk[b[q]],axis=1)>9); q=q.reshape(-1)&(M0.reshape(-1)!=2); so[1,1]+=q.sum()
    so*=100/nk/S0/(200/250.)**2 if False else 100/nk; print('%-18s delinme %.1f>%.1f px en %.0f>%.0f ortulen %.1f'%(x,so[0,0],so[1,0],*em,so[1,1]),flush=True)
