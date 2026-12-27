# duvak_bagla.py [--yaz] [--cikti=<jpg>] ad… : ORTAK PARCA. Bastan sarkan ince ortu (gelin duvagi) otomatik iskelette UST KOLA baglanmis: kol inince ya da kisi oturunca ortu kolla katlanir, ucu yirtik gibi burusur.
# Ortu kendi renginden (AYAR lab kutusu) secilir, en buyuk bagli parca alinir; koseleri yukseklige gore bas -> sirt -> bel zincirine yumusakca baglanir. Kose sirasi, yeri ve dokusu DEGISMEZ, yalniz agirlik.
# Kola bitisik ortak kenar varsa o koseler ortuyle gider. Eski GLB D:/oyun_gecici/yedek_gece28/KADRO/ altina kopyalanir. Ice alma: bash C:/oyun/arac/ice_hemen.sh
import sys,glob; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; import numpy as np, baslik_yumusat as BY, ucgen_boya as UB
from PIL import Image; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
AYAR={'s1977_gelin':dict(lab=((30,101),(-3,1.8),(-6,1.2)),y=(.44,.99),zincir=(('Head',.86),('Spine02',.74),('Spine01',.64),('Waist',.53)))}      # zincir: kemik, tam o kemige ait oldugu boy payi
def isle(ad,o):
    b,j,bn,pr,D,I,ek=BY.oku(BY.KD+ad+'.glb'); P=D['POSITION'].astype(float); uv=D['TEXCOORD_0'].astype(float); t=np.asarray(Image.open(sorted(glob.glob(BY.KD+ad+'_Color*.jpg'))[0]).convert('RGB').resize((1024,1024))); K=BY.lab(t.reshape(-1,3)).reshape(1024,1024,3)
    p=UB.piks(I,uv,np.arange(len(I)),1024,1024); n=np.bincount(p[:,2],minlength=len(I)); r=np.stack([np.bincount(p[:,2],weights=K[p[:,0],p[:,1],k],minlength=len(I))/np.maximum(n,1) for k in range(3)],1); c=P[I].mean(1)
    s=np.all([(r[:,k]>=o['lab'][k][0])&(r[:,k]<=o['lab'][k][1]) for k in range(3)],0)&(c[:,1]>o['y'][0])&(c[:,1]<o['y'][1])
    _,g=np.unique(np.round(P*1e4).astype(int),axis=0,return_inverse=True); g=g.ravel(); T=g[I]; F=T[s]; e=np.r_[F[:,[0,1]],F[:,[1,2]]]; _,l=CC(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(g.max()+1,)*2),False); lt=l[F[:,0]]; s[np.where(s)[0]]=lt==np.bincount(lt).argmax()
    kg=np.zeros(g.max()+1,bool); kg[T[s].ravel()]=True; v=kg[g]; J,W=D['JOINTS_0'],D['WEIGHTS_0']; dis=np.zeros(g.max()+1,bool); dis[T[~s].ravel()]=True; kol=[i for i,x in enumerate(ek) if any(q in x for q in ('Upperarm','Forearm','Hand'))]; ka=(np.isin(J,kol)*W).sum(1)
    print(ad,'ortu ucgen',s.sum(),'kose',v.sum(),'kol agirligi',ka[v].mean().round(2),'govdeyle ortak kose',(v&dis[g]).sum(),'kola dikili ucgen',int(((~s)&(kg[T].any(1))&(ka[I].max(1)>.5)&(~kg[T].all(1))).sum()))
    z=o['zincir']; h=np.array([x[1] for x in z][::-1]); y=np.clip(P[v,1],h[0],h[-1]); i=np.clip(np.searchsorted(h,y,'right')-1,0,len(h)-2); u=(y-h[i])/(h[i+1]-h[i]); u=u*u*(3-2*u); ad_=[x[0] for x in z][::-1]; no=np.array([ek.index(x) for x in ad_])
    Jn=np.zeros((v.sum(),4),J.dtype); Wn=np.zeros((v.sum(),4),np.float32); Jn[:,0]=no[i+1]; Jn[:,1]=no[i]; Wn[:,0]=u; Wn[:,1]=1-u; J=J.copy(); W=W.astype(np.float32).copy(); J[v]=Jn; W[v]=Wn; D=dict(D); D['JOINTS_0']=J; D['WEIGHTS_0']=W
    return b,j,bn,pr,D,I
if __name__=='__main__':
    for ad in [a for a in sys.argv[1:] if a[:2]!='--'] or AYAR:
        x=isle(ad,AYAR[ad])
        if '--yaz' in sys.argv: BY.yaz(ad,*x); print(ad,'yazildi')
