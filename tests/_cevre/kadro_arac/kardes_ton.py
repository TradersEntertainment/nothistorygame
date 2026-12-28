# kardes_ton.py [--yaz] [--cikti=<klasor>] [kaynak ad..] : ORTAK PARCA. Ayni agdan ve ayni UV'den boyanmis renk cesitleri (kirmizi yeniceri mavininkinden) otomatik boyanirken bazi yerler yanlis
# kumas sayilmis: cizmede pembe ve kusak rengi lekeler, yakada baska renk, omuz dikisinde gokkusagi. Temiz kardesin (KAYNAK) dokusu sinif verir: kaynakta kaftan olan piksel cesidin
# kaftan rengine, cizme olan cizme rengine, dikis ve serit olan serit rengine cevrilir; aciklik kaynagin golgesinden. YALNIZ rengi sapmis piksel degisir, sinir yumusak.
import sys,glob; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; import numpy as np, baslik_yumusat as BY, ucgen_boya as UB
from PIL import Image; from scipy.ndimage import distance_transform_edt, gaussian_filter, label
KD=BY.KD
# cizme: ucgen ortasi bu yuksekligin altinda; cab: cizmenin a,b rengi (None: kaynaginki); serit: dikis ve on serit rengi a,b
IS={'asker_yeniceri_mavi':dict(ag='asker_yeniceri_kirmizi',cizme=.151,kusak=(.52,.625),dosya=[('asker_yeniceri_kirmizi_Color*',(13,46),(9,30)),('asker_yeniceri_kirmizi_c1',(13,46),(9,30)),('asker_yeniceri_kirmizi_c2',(13,46),(9,30)),('asker_yeniceri_mavi_c1',None,None),('asker_yeniceri_mavi_c2',None,None)]),
    'asker_yeniceri_yesil':dict(ag='',cizme=0,kusak=(.52,.625),kaf=lambda K:(K[...,1]<-4.5)&(K[...,0]>3),dosya=[('asker_yeniceri_yesil_c1',None,None),('asker_yeniceri_yesil_c2',None,None)])}
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def rgb(L):
    f=(L[...,0]+16)/116; f=np.stack([f+L[...,1]/500,f,f-L[...,2]/200],-1); X=np.where(f>6/29,f**3,(f-4/29)*3*(6/29)**2)*[.95047,1,1.08883]; r=X@np.array([[3.2406,-1.5372,-.4986],[-.9689,1.8758,.0415],[.0557,-.2040,1.0570]]).T; r=np.clip(r,0,1)
    return np.clip(np.where(r<=.0031308,12.92*r,1.055*r**(1/2.4)-.055)*255+.5,0,255).astype(np.uint8)
def esle(L,m,T,n):       # kaynagin acikligi (m maskesi) -> hedefin aciklik dagilimi (T: hedef L, n: guvenilir hedef pikselleri)
    a,b=np.median(L[m]),np.median(T[n]); s=np.clip((np.percentile(T[n],90)-np.percentile(T[n],10))/max(np.percentile(L[m],90)-np.percentile(L[m],10),1),.4,1.6); return b+(L-a)*s
def isle(kay,o):
    t0=np.asarray(Image.open(glob.glob(KD+kay+'_Color*.jpg')[0]).convert('RGB')); h,w=t0.shape[:2]; D,I=BY.oku(KD+kay+'.glb')[4:6]; P=D['POSITION'].astype(float); uv=D['TEXCOORD_0'].astype(float); c=P[I].mean(1); K=BY.lab(t0.reshape(-1,3)).reshape(h,w,3)
    p=UB.piks(I,uv,np.arange(len(I)),h,w); Y=np.zeros((h,w)); Z=np.zeros((h,w)); dolu=np.zeros((h,w),bool); Y[p[:,0],p[:,1]]=c[p[:,2],1]; Z[p[:,0],p[:,1]]=np.abs(c[p[:,2],2]); dolu[p[:,0],p[:,1]]=True
    mavi=dolu&(o['kaf'](K) if 'kaf' in o else K[...,2]<-9)&(Y>o['cizme']-.02); alt=dolu&(Y<o['cizme'])&(K[...,2]>-6); cz=alt&(K[...,1]>17)&(K[...,0]>6); ser=dolu&(K[...,1]>18)&(K[...,2]>8)&(Y>o['kusak'][1]+.03)&(Y<.812); print(kay,'kaftan',mavi.sum(),'cizme',cz.sum(),'serit',ser.sum()); R=[]
    for d,cab,sab in o['dosya']:
        f=sorted(glob.glob(KD+d+'.jpg'))[0]; t=np.asarray(Image.open(f).convert('RGB')); T=BY.lab(t.reshape(-1,3)).reshape(h,w,3); N=T.copy(); al=np.zeros((h,w)); ayni=np.abs(T-K).max(2)<2.5
        # kaftan
        ort=np.median(T[mavi&(Y>.2)&(Y<.5)],0); kc=np.hypot(K[...,1],K[...,2]); km=np.median(kc[mavi]); g=mavi&(np.hypot(T[...,1]-ort[1],T[...,2]-ort[2])<7); L=esle(K[...,0],mavi,T[...,0],g); q=np.clip(kc/km,.35,1.25); H=np.stack([np.clip(L,T[...,0]-6,T[...,0]+6),ort[1]*q,ort[2]*q],-1); u=np.hypot(T[...,1]-H[...,1],T[...,2]-H[...,2]); a=np.where(mavi,ss(6,13,u),0)
        # cizme
        if cab is None: H2=K; a2=np.where(alt,ss(4,9,np.hypot(T[...,1]-K[...,1],T[...,2]-K[...,2])),0)
        else:
            g=cz&(np.hypot(T[...,1]-cab[0],T[...,2]-cab[1])<9); r=np.median(T[g],0) if g.sum()>500 else np.array([45,*cab]); L=esle(K[...,0],cz,T[...,0],g); q=np.clip(L/r[0],.4,1.2); H2=np.stack([L,r[1]*q,r[2]*q],-1); ko=ss(9,17,gaussian_filter(np.where(alt,K[...,1],0),1.)/np.maximum(gaussian_filter(alt.astype(float),1.),1e-3))[...,None]; H2=H2*ko+K*(1-ko); a2=np.where(alt,ss(5,11,np.hypot(T[...,1]-H2[...,1],T[...,2]-H2[...,2])),0)      # ko: cizme derisi; taban ve gobek kaynaktaki kahverengi; print('  cizme rengi',r.round(1))
        if sab is None: H3=K; a3=np.zeros((h,w))
        else: q=np.clip(K[...,0]/35,.35,1.3); H3=np.stack([K[...,0]*.85,sab[0]*q,sab[1]*q],-1); a3=np.where(ser&~ayni,1.,0)
        for HH,aa in ((H,a),(H2,a2),(H3,a3)):
            aa=np.where(dolu,gaussian_filter(aa,1.2)/np.maximum(gaussian_filter(dolu.astype(float),1.2),1e-3),0); aa=aa*(~ayni|(aa>.5)); N=N*(1-aa[...,None])+HH*aa[...,None]; al=np.maximum(al,aa)
        y=t.copy(); m=al>.02; y[m]=rgb(N[m]); e,(i,j)=distance_transform_edt(~dolu,return_indices=True); k=(e>0)&(e<7)&m[i,j]; y[k]=y[i[k],j[k]]; print('  ',f.split('/')[-1][:44],'kaftan rengi',ort.round(1),'degisen piksel',int((al>.5).sum())); R.append((f,y))
    return R
# TAKIM: ten, gomlek ve ceket olan kardesler (1977 takim elbisesi). Sinif kaynaktan (renk doygunlugu / aciklik): ten aynen alinir, gomlek ve ceket cesidin kendi rengine cekilir. ilk: temiz baslangic dokusu (yedek).
TAKIM={'s1977_erkek':dict(y=(.50,.875),dosya=['s1977_erkek_b_Color*','s1977_damat_Color*'],ilk='D:/oyun_gecici/yedek_gece28/KADRO/')}
def takim(kay,o):
    t0=np.asarray(Image.open(glob.glob(KD+kay+'_Color*.jpg')[0]).convert('RGB')); h,w=t0.shape[:2]; D,I=BY.oku(KD+kay+'.glb')[4:6]; P=D['POSITION'].astype(float); c=P[I].mean(1); K=BY.lab(t0.reshape(-1,3)).reshape(h,w,3)
    p=UB.piks(I,D['TEXCOORD_0'].astype(float),np.arange(len(I)),h,w); Y=np.zeros((h,w)); X=np.zeros((h,w)); Z=np.zeros((h,w)); dolu=np.zeros((h,w),bool); dolu[p[:,0],p[:,1]]=True
    U=(D['TEXCOORD_0'].astype(float)*[w,h])[I[p[:,2]]]; e1,e2,g=U[:,1]-U[:,0],U[:,2]-U[:,0],np.stack([p[:,1]+.5,p[:,0]+.5],1)-U[:,0]; dt=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; dt=np.where(np.abs(dt)<1e-9,1e-9,dt); b1=np.clip((g[:,0]*e2[:,1]-g[:,1]*e2[:,0])/dt,0,1); b2=np.clip((e1[:,0]*g[:,1]-e1[:,1]*g[:,0])/dt,0,1); Q=P[I[p[:,2]]]; Q=Q[:,0]*(1-b1-b2)[:,None]+Q[:,1]*b1[:,None]+Q[:,2]*b2[:,None]      # pikselin govdedeki gercek yeri
    for A,k in ((X,0),(Y,1),(Z,2)): A[p[:,0],p[:,1]]=Q[:,k]
    yum=lambda x,s:np.where(dolu,gaussian_filter(np.where(dolu,x,0).astype(float),s)/np.maximum(gaussian_filter(dolu.astype(float),s),1e-3),0)
    L=yum(K[...,0],1.5); C=yum(np.hypot(K[...,1],K[...,2]),1.5); ton=np.degrees(np.arctan2(yum(K[...,2],1.5),yum(K[...,1],1.5))); q=C/np.maximum(L,1); yer=dolu&(Y>o['y'][0])&(Y<o['y'][1])&(np.abs(Z)<.12)
    vy=np.where(Y<.84,(np.abs(Z)<(Y-.755)*.5)&(X>-.005),np.hypot(X,Z)<.065)      # yakanin V'si ve boyun
    ten=yer&(Y>.755)&vy&((C>30)|((C>22)&(q>.72)&(L>18)&(Y>.835)&(X>-.02)&(ton<63))); ac=(np.abs(Z)<.075)&((X>.0)|(Y>.80))&~((X<.018)&(np.abs(Z)>.052));      # son kosul: omuz basi gomlek sayilmasin
    gom=yer&~ten&ac&(Y>.583)&((Y<.845)|(X<.02))&(C<31)&((q<.76)|((ton>65)&(q<1.05)))&(L>np.where(Y>.60,24,40)); cek=yer&~ten&~gom&(L<36)&(L>9)&(C>9)&(Y<np.where(X<-.02,.88,.868))&~(vy&(Y>.84)&(X>-.02)); lb,n=label(gom); gom&=np.bincount(lb.ravel())[lb]>500; cek=cek|(yer&~ten&~gom&ac&(Y<.80)&(L<45)); print(kay,'ten',ten.sum(),'gomlek',gom.sum(),'ceket',cek.sum()); R=[]
    for d in o['dosya']:
        f=sorted(glob.glob(KD+d+'.jpg'))[0].replace('\\','/'); t=np.asarray(Image.open((o['ilk'] or KD)+f.split('/')[-1]).convert('RGB')); T=BY.lab(t.reshape(-1,3)).reshape(h,w,3); N=T.copy(); al=np.zeros((h,w)); say=[]; kal=yer&~ten&~gom&~(vy&(X>-.02)&(ton<63))&(yum(np.hypot(T[...,1]-K[...,1],T[...,2]-K[...,2]),1.)<6)&(L>5)&(Y<.88)&((Y<.845)|(X<.02)); kg=kal&ac&(L>30)&(ton>62)&((X>.02)|(Y<.8))      # kal: hic boyanmadan kalmis kirinti
        for m,ad in ((ten,'ten'),(gom|kg,'gomlek'),((cek|kal)&~kg,'ceket')):
            if ad=='ten': H=K; u=np.abs(T-K).max(2); a=np.where(m,ss(3,7,u),0)
            else:
                de=np.hypot(T[...,1]-K[...,1],T[...,2]-K[...,2])>9; g=m&de; mr=np.median(T[g],0); g&=np.hypot(T[...,1]-mr[1],T[...,2]-mr[2])<8; mr=np.median(T[g],0); H=np.stack([esle(K[...,0],m,T[...,0],g),np.full((h,w),mr[1]),np.full((h,w),mr[2])],-1); k0=np.clip(K[...,0]/np.median(K[...,0][m]),.35,1.2); H[...,1:]*=k0[...,None]; u=np.hypot(T[...,1]-H[...,1],T[...,2]-H[...,2]); a=np.where(m,1. if ad=='gomlek' else ss(5,10,u),0); say.append((ad,mr.round(1)))
            a=yum(a,1.2); N=N*(1-a[...,None])+H*a[...,None]; al=np.maximum(al,a)
        y=t.copy(); m=al>.02; y[m]=rgb(N[m]); e,(i,j)=distance_transform_edt(~dolu,return_indices=True); k=(e>0)&(e<7)&m[i,j]; y[k]=y[i[k],j[k]]; print('  ',f.split('/')[-1][:34],say,'degisen piksel',int((al>.5).sum())); R.append((f,y))
    return R
if __name__=='__main__':
    op=dict(x[2:].split('=',1) if '=' in x else (x[2:],1) for x in sys.argv[1:] if x.startswith('--'))
    for kay,o in [*IS.items(),*TAKIM.items()]:
        if [x for x in sys.argv[1:] if x[0]!='-'] and kay not in sys.argv: continue
        for f,y in (takim if kay in TAKIM else isle)(kay,o):
            if 'cikti' in op: Image.fromarray(y).save(op['cikti'].rstrip('/')+'/'+f.replace('\\','/').split('/')[-1],quality=95)
            if 'yaz' in op: Image.fromarray(y).save(f,quality=95,subsampling=0)
