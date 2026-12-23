# hep2.py adlar : KARA açık/kapalı farkı; en çok değişen kare
import sys,os; os.environ.setdefault('CK','son_v3'); from kim import *
import kumas43_renk as RK
os.makedirs(S+'/on6',exist_ok=True)
for ad in sys.argv[1].split(','):
    try:
        os.environ['ESKI']='1'; M.clear(); m,A,d,dk,b0,c=yuk(ad)
        if 'isr' not in d: d=dict(d,isr=np.full(A.n,-1))
        RK.MODEL=RK.MODEL|{ad}; kr=RK.KARA; R=[]
        for kk in (set(),{ad}):
            RK.KARA=kk; h=RK.onar(m,A,d,b0); R.append(np.where(np.isfinite(h[:,:1]),RK.rgb(np.nan_to_num(h)),-1))
        RK.KARA=kr; fark=(np.abs(R[1]-R[0]).max(1)>3); fx=(np.abs(np.where(R[1]>=0,R[1],b0)-b0).max(1)>3); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; en=(0,0,0); ey=(0,0,0); top=0
        for k,(hh,j) in enumerate(m.kare):
            if hh not in('yuru','yuru_hizli','kos','kalkis') or k%3: continue
            for y in range(0,360,45):
                G=RK.gorunen(m,d,g,k,float(y),t,m.F[t]); v=G[G>=0]; n=fark[v].sum(); top+=n; n2=fx[v].sum()
                if n>en[0]: en=(n,k,y)
                if n2>ey[0]: ey=(n2,k,y)
        np.savez_compressed(S+'/on6/%s.npz'%ad,r0=R[0],r1=R[1],b0=b0,en=en,ey=ey); print(ad,int(fark.sum()),top,'en',en,'hepsi',ey,flush=True)
    except Exception as e: print(ad,'HATA',repr(e),flush=True)
