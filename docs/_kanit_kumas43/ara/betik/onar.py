# onar.py v4: şüpheli yüz (dinlenmede görünmeyen kumaş, düz renk astar, kara üçgen), oyunda göründüğü karelerde ekranda çevresini saran kumaşın ana rengini alır
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import numpy as np, olc, kumas43 as K, kumas43_paketle as PK, scipy.sparse as sp
from cekirdek import katmanlar, bakis, deri
from scipy.sparse.csgraph import connected_components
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

EN_ALAN=250.0; SARIK=0.62; BUYUK=1.5; ES=7.0; KOM=10.0
def leke(L, S, gv, sm2):
    """L: H,W,3 Lab (nan boş); S: şüpheli piksel. döner: piksel başına oy (1 boya, 0 dokunma, -1 yok) ve hedef renk"""
    H,W=S.shape; no=np.arange(H*W).reshape(H,W); dl=np.isfinite(L[...,0]); P=[]; kt=[]
    for (a,b,la,lb,da,db) in ((no[:,:-1],no[:,1:],L[:,:-1],L[:,1:],dl[:,:-1],dl[:,1:]),(no[:-1],no[1:],L[:-1],L[1:],dl[:-1],dl[1:])):
        i=da&db; es=i&(np.linalg.norm(np.where(i[...,None],la-lb,99),axis=2)<ES); P.append((a[es],b[es])); kt.append((a[~es&(da|db)],b[~es&(da|db)]))
    r=np.concatenate([p[0] for p in P]); c=np.concatenate([p[1] for p in P]); n,e=connected_components(sp.csr_matrix((np.ones(len(r)),(r,c)),(H*W,H*W)),directed=False)
    d=dl.ravel(); al=np.bincount(e,d,n); Lr=np.where(d[:,None],L.reshape(-1,3),0); ort=np.stack([np.bincount(e,Lr[:,z],n) for z in range(3)],1)/np.maximum(al,1)[:,None]; sf=np.bincount(e,S.ravel()&d,n)/np.maximum(al,1)
    p=np.concatenate([k[0] for k in kt]); q=np.concatenate([k[1] for k in kt]); p,q=np.r_[p,q],np.r_[q,p]; u=d[p]; p,q=p[u],q[u]
    ep=e[p]; eq=np.where(d[q],e[q],n); u=ep!=eq; B=sp.csr_matrix((np.ones(u.sum()),(ep[u],eq[u])),(n,n+1)); top=np.asarray(B.sum(1)).ravel()
    aday=np.nonzero((sf>=.6)&(al>=3)&(al*sm2<=EN_ALAN))[0]; oy=np.full(n,-1); hd=np.zeros((n,3)); oy[(sf>=.6)&(al>0)]=0
    for i in aday:
        j=B.indices[B.indptr[i]:B.indptr[i+1]]; v=B.data[B.indptr[i]:B.indptr[i+1]]; ic=j<n; j,v=j[ic],v[ic]
        if not len(j): continue
        z=j[v.argmax()]; g=np.linalg.norm(ort[j]-ort[z],axis=1)<KOM
        if v[g].sum()>=SARIK*top[i] and al[j[g]].sum()>BUYUK*al[i]: oy[i]=1; hd[i]=(ort[j[g]]*v[g][:,None]).sum(0)/v[g].sum()
    return np.where(d,oy[e],-1).reshape(H,W), hd[e].reshape(H,W,3)
def _rgb(L):
    fy=(L[...,0]+16)/116; fx=fy+L[...,1]/500; fz=fy-L[...,2]/200; f=lambda t: np.where(t>6/29,t**3,3*(6/29)**2*(t-4/29)); X=np.stack([f(fx)*.9505,f(fy),f(fz)*1.089],-1)
    return np.clip(X@np.linalg.inv(np.array([[.4124,.3576,.1805],[.2126,.7152,.0722],[.0193,.1192,.9505]])).T,0,1)      # doğrusal
def golge_farki(r, h):
    """r, h'nin (hedef) aydınlık/koyu hâllerinden birine ne kadar yakın (Lab)"""
    en=np.full(len(r),1e9); X=_rgb(h)
    for f in np.geomspace(.01,1.6,22): l=np.clip(X*f,0,1); q=PK.lab(np.where(l>.0031308,1.055*l**(1/2.4)-.055,12.92*l)); en=np.minimum(en,np.linalg.norm((q-r)*[.8,1,1],axis=1))
    return en
def temel(m, A, d, bo):
    """var olan boya (Lab, üçgen başına) + adıyla kurallar. döner: renk, şüpheli, dokunma"""
    atik=d['atik']; V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F; O=V0[F].mean(1); nf=len(F); al=alan_(m,V0); duz=np.ptp(m.UV[F],axis=1).max(1)<1e-6
    r=np.where(bo[:,:1]>=0,PK.lab(np.maximum(bo,0)/255.),renk); ay=A.ayak[A.F].any(1)|PK._ayak(m); ba=A.bacak[A.F].sum(1)>=2; ic=m.bolge&~atik&~ay; kum=ic&~ba; dis=(N0*olc._eksen_yon(m,O)).sum(1)
    Kk=olc._komsu(V0,F).tocoo(); a,b=Kk.row,Kk.col; h=np.full((nf,3),np.nan)
    if m.ad in PK.ASTAR_HEDEF:
        ton=np.array(PK.ASTAR_HEDEF[m.ad],float); s=kum[a]&kum[b]; M=sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf)); pay=(M@(M@(duz*al)))/np.maximum(M@(M@al),1e-12)
        g=np.nonzero(kum&~duz&~m.gizli&(renk[:,0]>5))[0]; g=g[(PK._ton_farki(renk[g],ton[None])<12)&(np.hypot(renk[g,1],renk[g,2])>25)]
        x=np.nonzero(kum&(duz|m.gizli|((pay>TON_PAY)&(dis>0))))[0]; h[x]=np.median(renk[g[renk[g,0]>=np.percentile(renk[g,0],50)]],axis=0)
    if m.ad in BACAK_HEDEF:
        x=np.nonzero(ic&duz&(ba|(dis>0))&(O[:,1]>BACAK_HEDEF[m.ad][1])&(O[:,1]<BACAK_HEDEF[m.ad][2]))[0]; h[x]=BACAK_HEDEF[m.ad][0]
    if m.ad in CEVRE:
        import onar4; h=onar4.onar(m,A,d,None)
    u=np.isfinite(h[:,0]); r[u]=h[u]
    su=ic&(duz|m.gizli|((renk[:,0]<11)&kum&(al<.0025)))
    return r,su,(a,b),h
def onar(m, A, d, bo, tur=2):
    atik=d['atik']; V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F; nf=len(F); al=alan_(m,V0); r,su,(a,b),h=temel(m,A,d,bo)
    if not su.any(): return h
    duz_=np.ptp(m.UV[F],axis=1).max(1)<1e-6
    duzg=(N0[a]*N0[b]).sum(1)>0.3; t=np.nonzero(~atik)[0]; Fk=F[t]; g_=K.pay_koy(d['isr'])[A.g]; IM=[]; sr={}
    for k,(hr,_) in enumerate(m.kare):
        sr[hr]=sr.get(hr,-1)+1
        if hr not in HRK or sr[hr]%HRK[hr]: continue
        for y in range(0,360,45):
            G=gorunen(m,d,g_,k,float(y),t,Fk)
            if su[G[G>=0]].any(): IM.append((G,hr))
    for it in range(tur):
        bo_=np.zeros(nf); ko=np.zeros(nf); rs=np.zeros((nf,3)); 
        for G,hr in IM:
            dl=G>=0; L=np.where(dl[...,None],r[G],np.nan); S=dl&su[G]; oy,hd=leke(L,S,None,1e4/S_**2); q=S&(oy==1); w=2.0 if hr=='dur' else 1.0
            np.add.at(bo_,G[q],w); np.add.at(rs,G[q],hd[q]*w); q=S&(oy==0); np.add.at(ko,G[q],w)
        # karar ağda parça parça: düzgün süren, aynı renkteki şüpheli yüzler birlikte
        s=su[a]&su[b]&duzg&(np.linalg.norm(r[a]-r[b],axis=1)<6); nc,par=connected_components(sp.csr_matrix((np.ones(s.sum()),(a[s],b[s])),(nf,nf)),directed=False)
        B=np.bincount(par,bo_,nc); KO=np.bincount(par,ko,nc); C=np.stack([np.bincount(par,rs[:,z],nc) for z in range(3)],1)/np.maximum(B,1e-9)[:,None]
        # parça büyükse üçgenin kendi oyu da gerek
        x=su&(bo_+ko>0)&(((B>OY*KO)[par]&(bo_>=.5*ko))|(bo_>2.5*ko)); kendi=x&(bo_>0); y_=np.where((B>OY*KO)[par][:,None]&(B[par][:,None]>0),C[par],rs/np.maximum(bo_,1e-9)[:,None]); x&=np.linalg.norm(y_-r,axis=1)>FARK; x&=duz_|(golge_farki(r,y_)>GOLGE)|((r[:,0]<9)&np.full(nf,m.ad in KARA_MODEL))
        if not x.any(): break
        r[x]=y_[x]; h[x]=y_[x]
    return h
OY=1.0; GOLGE=8.0; KARA_MODEL={'urban'}; CEVRE={'biz_kadin3','radu','halil2','osm_ulema','biz_kadin2','nasreddin'}
def palet(m,h,en=5.0,cok=24):
    V0=m._haz[0]; al=alan_(m,V0); ix=np.nonzero(np.isfinite(h[:,0]))[0]
    if not len(ix): return ix,ix,[]
    mer,e=PK._obek(h[ix],al[ix],en,cok); return ix,e,mer
