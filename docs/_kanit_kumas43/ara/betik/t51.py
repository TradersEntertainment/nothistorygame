# t51: kalkan bacak payı ızgarası (k,M); T (delinme %) ve ters (haklı bacak pikselinin kumaşla örtülmesi %)
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; c=sys.argv[1]
IZ=[(0,0),(1.5,.2),(1.5,.35),(2.5,.35),(2.5,.5)]
for x in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',x); GG=K.bacak_payi(m); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); r=K.isaret(m,A)[A.g]; at=d['atik']; V0,N0,isa,snf,renk=olc.hazirla(m)
    ks=[q for q,z in enumerate(m.kare) if z[0] in ('yuru_hizli','kos','tekme','tirman','comel','bin')][::2]
    so=np.zeros((len(IZ),6,2))
    har=['yuru_hizli','kos','tekme','tirman','comel','bin']; nk=np.zeros(6)
    Fk=np.where(at[:,None],0,m.F); S0=olc.siluet(m); bac=A.bacak[A.F].sum(1)>=2
    for k in ks:
        P=olc.deri(d['V'],d['J'],d['W'],m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); hi=har.index(m.kare[k][0])
        for yn in range(0,360,45):
            nk[hi]+=1
            B=olc.bakis(yn,10.); X=P@B.T; x0,y0=X[:,0].min(),X[:,1].min(); w=int(np.ptp(X[:,0])*250)+2; h=int(np.ptp(X[:,1])*250)+2
            Y=np.maximum(P[:,1],0.001)
            M0=olc._maske(X,Y,Fk,V0,N0,snf,renk,isa,x0,y0,250.,w,h)
            def ust(X):
                import kumas43 as K2
                # 250 px/m
                from cekirdek import katmanlar
                bas,fz,ft,fb=katmanlar(X,Fk,x0,y0,250.,w,h); a=np.full(w*h,-1); q=np.diff(bas)>0; a[q]=ft[bas[:-1][q]]; return a
            a=ust(X)
            for i,(gb,ga) in enumerate(IZ):
                y=P[:,1]; h0=A.X[A.g][:,1]; gg=GG.copy(); kl=(r==0)|(r==1)
                gg[kl,0]=np.maximum(gg[kl,0],np.clip(gb*(y-h0-.10),0,ga)[kl])
                p=np.minimum(gg[:,0]+0,9); t=np.clip((N@B[2])/.3,0,1); p=p+gg[:,1]*t*t*(3-2*t); p=np.minimum(p,np.maximum(y,0)*.8/max(-B[2][1],.15))
                X2=X.copy(); X2[:,2]+=p; b=ust(X2)
                M=olc._maske(X2,Y,Fk,V0,N0,snf,renk,isa,x0,y0,250.,w,h)
                q=(a>=0)&(b>=0)&(a!=b); q[q]=bac[a[q]]&~bac[b[q]]&(np.linalg.norm(renk[a[q]]-renk[b[q]],axis=1)>9); q&=(M0!=2)
                so[i,hi,0]+=(M==2).sum(); so[i,hi,1]+=q.sum()
    print(x, 'işaret', dict(zip(*[q.tolist() for q in np.unique(r,return_counts=True)])))
    for i,z in enumerate(IZ): print('   ',z,'  '.join('%s T %.3f ters %.3f'%(har[j],*(so[i,j]/max(nk[j],1)/S0*100)) for j in range(6)))
