# onar.py v4: şüpheli yüz (dinlenmede görünmeyen kumaş, düz renk astar, kara üçgen), oyunda göründüğü karelerde ekranda çevresini saran kumaşın ana rengini alır
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import numpy as np, olc, kumas43 as K, kumas43_paketle as PK, scipy.sparse as sp
from cekirdek import katmanlar, bakis, deri
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree
FARK=6.0; ANA=0.09; S_=130.0; UZAK=14; IC_TON=0.95
HRK=dict(dur=2,konus=3,kalkis=2,yuru=1,yuru_hizli=1,kos=1,otur=2,otur_konus=3,comel=2,cokme=2,egil=2)
TON_PAY=0.3; BACAK_HEDEF={'zaganos':((12.,-1.,-8.),0.42,0.61)}
def alan_(m,V0): F=m.F; return np.linalg.norm(np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]]),axis=1)/2
def gorunen(m,d,g,k,y,t,Fk,eg=10.0):
    """kare k, yön y: piksel başına görünen üçgen (-1 boş/zemin), W,H"""
    P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); B=bakis(y,eg); X=P@B.T; gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),B); Y=P[:,1]
    X[:,2]+=gz; Y=Y-gz*np.sin(np.radians(eg)); u=np.unique(Fk); x0,x1=X[u,0].min()-.05,X[u,0].max()+.05; y0,y1=X[u,1].min()-.05,X[u,1].max()+.02; W=int((x1-x0)*S_)+1; H=int((y1-y0)*S_)+1
    bas,fz,ft,fb=katmanlar(X,Fk,x0,y0,S_,W,H); r=np.full(W*H,-1); do=np.nonzero(np.diff(bas)>0)[0]; kk=bas[do].copy()
    while True:
        q=ft[kk]; b=fb[kk]; w=np.stack([1-b.sum(1),b[:,0],b[:,1]],1); al=(w*Y[Fk[q]]).sum(1)<0; ile=al&(kk+1<bas[do+1])
        if not ile.any(): break
        kk[ile]+=1
    r[do]=np.where(al,-1,t[q]); return r.reshape(H,W)
def onar(m, A, d, ton=None):
    atik=d['atik']; V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F; O=V0[F].mean(1); nf=len(F); al=alan_(m,V0); duz=np.ptp(m.UV[F],axis=1).max(1)<1e-6
    ay=A.ayak[A.F].any(1)|PK._ayak(m); ba=A.bacak[A.F].sum(1)>=2; ic=m.bolge&~atik&~ay; kum=ic&~ba
    Kk=olc._komsu(V0,F).tocoo(); a,b=Kk.row,Kk.col; w=np.linalg.norm(O[a]-O[b],axis=1)+1e-5; duzg=(N0[a]*N0[b]).sum(1)>0.3
    s=kum[a]&kum[b]; M=sp.csr_matrix((np.sqrt(al[b[s]]),(a[s],b[s])),(nf,nf)); M=M@M; kom2=(M@renk[:,0])/np.maximum(M@np.ones(nf),1e-12)
    kara=kum&~duz&~m.gizli&(renk[:,0]<11)&(kom2>19)&(al<0.0025)
    su=(kum&(duz|m.gizli))|kara|(ic&ba&(duz|m.gizli)); gv=ic&~duz&~m.gizli&~kara&(renk[:,0]>5)
    dis=(N0*olc._eksen_yon(m,O)).sum(1); h=np.full((nf,3),np.nan)
    # açık renkli kumaşın içe bakan yüzünde kara kalmış görünen parça (haçlının önlüğü)
    if m.ad in PK.KARA_ACIK:
        dx=np.nonzero(m.kumas&~m.gizli&~atik&(dis>.3))[0]; e_,i_=cKDTree(O[dx]).query(O,k=12); l_=np.median(renk[dx][i_][:,:,0],axis=1)
        ac=kum&(dis<.1)&(l_>55)&(renk[:,0]<.6*l_)&(e_[:,0]<.15); su|=ac; gv&=~ac
    # tek renk iç kat: çoğu düz yüz olan kumaşın arasında kalan işleme ve kara parça da aynı rengi alır
    if ton is not None:
        s=kum[a]&kum[b]; M=sp.csr_matrix((al[b[s]],(a[s],b[s])),(nf,nf)); M=M@sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf))+M
        pay=(M@duz.astype(float))/np.maximum(M@np.ones(nf),1e-12) if False else np.asarray((sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf))@(sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf))@(duz*al))))/np.maximum(np.asarray(sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf))@(sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf))@al)),1e-12)
        x=np.nonzero(kum&(duz|m.gizli|kara|((pay>TON_PAY)&(dis>0))))[0]; g=np.nonzero(gv)[0]; g=g[(PK._ton_farki(renk[g],np.array(ton,float)[None])<12)&(np.hypot(renk[g,1],renk[g,2])>25)]
        h[x]=np.median(renk[g[renk[g,0]>=np.percentile(renk[g,0],50)]],axis=0); su[x]=False; gv[x]=False
    if m.ad in BACAK_HEDEF:
        x=np.nonzero(ic&duz&(ba|(dis>0))&(O[:,1]>BACAK_HEDEF[m.ad][1])&(O[:,1]<BACAK_HEDEF[m.ad][2]))[0]; h[x]=BACAK_HEDEF[m.ad][0]; su[:]=False
    RK=renk*np.array([.55,1,1]); lab=np.full(nf,-1); nl=0; bacl=[]
    for sinif in (0,1):
        g=np.nonzero(gv&(ba==bool(sinif)))[0]
        if len(g)<10: continue
        mer,e=PK._obek(RK[g],al[g],12.0); pay=np.bincount(e,al[g],len(mer))/al[g].sum()
        for z in range(len(mer)):
            if pay[z]>=(ANA if not sinif else .15): lab[g[e==z]]=nl; nl+=1; bacl.append(sinif)
    bacl=np.array(bacl)
    if not nl or not su.any(): return h
    t=np.nonzero(~atik&m.bolge|~m.bolge)[0]; t=t[~atik[t]]; Fk=F[t]; g_=K.pay_koy(d['isr'])[A.g]
    oy=np.zeros((nf,nl)); rt=np.zeros((nf,nl,3)); say=np.zeros(nf); sr={}
    for k,(hr,_) in enumerate(m.kare):
        sr[hr]=sr.get(hr,-1)+1
        if hr not in HRK or sr[hr]%HRK[hr]: continue
        for y in range(0,360,45):
            G=gorunen(m,d,g_,k,float(y),t,Fk); dl=G>=0; sp_=dl&su[G]
            if not sp_.any(): continue
            gp=dl&(np.where(dl,lab[G],-1)>=0); 
            if not gp.any(): continue
            D,ix=distance_transform_edt(~gp,return_indices=True); q=sp_&(D<UZAK); tt=G[q]; kt=G[ix[0][q],ix[1][q]]; w_=1/(D[q]+2)
            np.add.at(oy,(tt,lab[kt]),w_); np.add.at(rt,(tt,lab[kt]),w_[:,None]*renk[kt]); np.add.at(say,tt,1)
    x=np.nonzero(su&(oy.sum(1)>0))[0]; top=oy[x].sum(1,keepdims=True); p=np.zeros_like(oy); p[x]=oy[x]/top; gv_=np.zeros(nf,bool); gv_[x]=True
    # komşu oyu: tek tek değil parça parça karar
    s=gv_[a]&gv_[b]&duzg; M=sp.csr_matrix((np.sqrt(al[b[s]]*np.minimum(say[b[s]],400))/np.maximum(w[s],.004),(a[s],b[s])),(nf,nf)); M=sp.diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1e-12))@M; p0=p.copy()
    for _ in range(25): p=.35*p0+.65*(M@p)
    l=p.argmax(1)
    c=rt.sum(0)/np.maximum(oy.sum(0),1e-9)[:,None]; kc=np.where(oy[...,None]>0,rt/np.maximum(oy,1e-9)[...,None],c[None]); h[x]=kc[x,l[x]]
    s=gv_[a]&gv_[b]&(l[a]==l[b]); M=sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf)); n=np.asarray(M.sum(1)).ravel()
    for _ in range(12): hh=np.where(np.isfinite(h),h,0); h[x]=((M@hh+hh)/(n+1)[:,None])[x]

    # dokusu sağlam gizli bacak yüzü: ancak hep kumaşla çevriliyse kumaş rengini alır
    sag=su&ba&~duz&(renk[:,0]>=9); kp=p[:,bacl==0].sum(1); h[sag&(kp<0.75)]=np.nan
    f=np.linalg.norm((h-renk)*np.array([.8,1,1]),axis=1); h[~(f>FARK)]=np.nan
    return h
def palet(m,h,en=5.0,cok=24):
    V0=m._haz[0]; al=alan_(m,V0); ix=np.nonzero(np.isfinite(h[:,0]))[0]
    if not len(ix): return ix,ix,[]
    mer,e=PK._obek(h[ix],al[ix],en,cok); return ix,e,mer
