import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, kumas43_son as N
S='/tmp/claude-0/s/986356826775/scratchpad'
m=olc.yukle(S+'/poz0','baltaoglu'); s=N.Son(m,np.load(S+'/c1/baltaoglu.npz')); s.koy()
o=s.olc(None,cift=True,s=150.); p,T=N.puan(s,o); print('puan',p, 'çift',len(o['cift']))
c=o['cift']; A=s.A
fa=A.F[c[:,1]]; fb=A.F[c[:,2]]
print('A sınıf: gizli bacak %.2f uzuv %.2f astar %.2f öbür kumas %.2f'%(A.gizli_bacak[fa].any(1).mean(),(m._haz[3][c[:,1]]&4>0).mean(),A.astar[fa].any(1).mean(),A.kumas[fa].all(1).mean()),'B q içinde',(s.yer[fb]>=0).all(1).mean())
h,yon=s.itme(o); print('itilen düğüm-kare',(h>0).sum(),'ort',h[h>0].mean(), 'dolu düğüm',(h.max(1)>0).sum(),len(h))
w0=s.Y[s.q][:,s.ad]; cur=np.einsum('nb,nfbi->nfi',w0,s.D)
import time; k=h>0.004
for tur in (60,600,3000):
    N_u=N.uydur
    def uy(H,p,w,izin,ka,kb,kw,mu,ro,t_,ic): return N_u(H,p,w,izin,ka,kb,kw,mu,ro,tur,ic)
    N.uydur=uy; Y=s.Y.copy(); t=time.time(); s.adim(h,yon,mu=.002,ro=1e-6); N.uydur=N_u; w=s.Y[s.q][:,s.ad]; y=np.einsum('nb,nfbi->nfi',w,s.D); d=((y-cur)*yon).sum(2)
    print(tur,'oran',(d[k]/h[k]).clip(-1,1.5).mean(),'%.1fsn'%(time.time()-t)); s.Y=Y
