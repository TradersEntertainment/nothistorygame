# kat.py çıktı ad... : iki kat kumaş (iç etek / dış etek) sızıntısı: önde iç kat, hemen ardında (<7 cm) kameraya bakan dış kat, renk karşıt. siluetin %'si
import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *
from scipy.spatial import cKDTree
S='/tmp/claude-0/s/986356826775/scratchpad/'
def katlar(A,en=.12,yan=.03,halka=2):
    ku=(A.kumas|A.astar)&(A.pel<.5); yn=(A.N*A.dis_yon).sum(1); d=np.nonzero(ku&(yn>.2))[0]; r=np.zeros(A.n,bool); us=np.zeros(A.n,bool)
    if not len(d): return r,us
    T=cKDTree(A.X[d])
    for i,q in zip(d,T.query_ball_point(A.X[d],en+.01)):
        q=d[q]; v=A.X[q]-A.X[i]; u=v@A.dis_yon[i]; l=np.linalg.norm(v-u[:,None]*A.dis_yon[i],axis=1); z=(u>.012)&(u<en)&(l<yan); r[i]=z.any(); us[q[z]]=True
    a,b=np.r_[A.E,A.E[:,::-1]].T; us&=~r
    for _ in range(halka):
        k=np.zeros(A.n,bool); k[b[r[a]]]=True; r|=k&ku&(yn>.2)&~us
    return r,us
def sizinti(m,A,e,g,ic,us,ks,yon=np.arange(8)*45.,s=110.):
    t=np.nonzero(~e['atik'])[0]; F=m.F[t]; f=A.F[t]; I=ic[f].all(1)|(ic[f].sum(1)>1)&~us[f].any(1); U=(us[f].sum(1)>1); renk=m._haz[4]; W=e['W'].astype(float); o=np.zeros((len(ks),len(yon)))
    for a,k in enumerate(ks):
        P=deri(e['V'],e['J'],W,m.MW[k]); N=olc.normal_kare(m,e['J'],W,k); fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])
        for b,y in enumerate(yon):
            B=olc.bakis(y,10.); X=P@B.T; z0=X[:,2].copy()
            pay=np.zeros(len(P)) if g is None else olc.geri_kare(g,P[:,1],N,B); X[:,2]+=pay
            x0,y0=X[:,0].min(),X[:,1].min(); w=int(np.ptp(X[:,0])*s)+2; h=int(np.ptp(X[:,1])*s)+2; bas,fz,ft,fb=katmanlar(X,F,x0,y0,s,w,h); n=np.diff(bas); q=np.nonzero(n>1)[0]; i=bas[q]; t0=ft[i]; pp=lambda j,t:np.einsum('nk,nk->n',np.stack([1-fb[j].sum(1),fb[j][:,0],fb[j][:,1]],1),pay[F[t]]); p0=pp(i,t0); ok=np.zeros(len(q),bool)
            for j in (1,2,3):
                v=n[q]>j; jj=np.minimum(i+j,len(ft)-1); t1=ft[jj]; dz=fz[jj]-fz[i]-pp(jj,t1)+p0; ok|=v&I[t0]&U[t1]&(abs(dz)<.07)&(np.sign(fn[t1]@B[2])==np.sign(fn[t0]@B[2]))&(np.linalg.norm(renk[t[t0]]-renk[t[t1]],axis=1)>olc.RENK_ESIK)
            o[a,b]=ok.sum()/max((n>0).sum(),1)*100
    return o
if __name__=='__main__':
    for ad in sys.argv[2:]:
        m=olc.yukle(S+'poz2',ad); olc.hazirla(m); A=K.Ag(m); p=S+'son/%s.npz'%ad; d=dict(np.load(p)) if os.path.exists(p) else None; ic,us=katlar(A)
        if ic.sum()<15 or us.sum()<15: print(ad,'kat yok',ic.sum(),flush=True); continue
        ks=[k for k,q in enumerate(m.kare) if q[0] in('dur','konus','kalkis','yuru','yuru_hizli','kos','otur','comel')][::3]; h={}
        ham=dict(V=m.V,J=m.J,W=m.W,atik=np.zeros(len(m.F),bool)); R=[('ham',ham,None)]
        if d is not None:
            R.append(('son',d,K.pay_koy(d['isr'])[A.g])); i2=np.where(ic&(d['isr']<0),0,d['isr']); R.append(('son+ic',d,K.pay_koy(i2)[A.g]))
        for n,e,g in R: h[n]=sizinti(m,A,e,g,ic,us,ks)
        x=h[R[-1][0]]; q=np.unravel_index(h.get('son',h['ham']).argmax(),x.shape); print(ad,'iç',ic.sum(),'dış',us.sum(),' '.join('%s ort %.3f en %.2f'%(n,v.mean(),v.max()) for n,v in h.items()),'kare',ks[q[0]],m.kare[ks[q[0]]][0],int(q[1]*45),flush=True)
