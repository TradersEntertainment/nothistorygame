# pelerin_kisalt.py <ad> [--yaz] [--cikti=onizleme.jpg --dok=<kadro_dok dokumu>] : ORTAK PARCA. T durusunda iki kolun altindan sarkan pelerin parcasi, kol inince
# kolla doner ve yanlarda kanat gibi dikilir, serit serit ayrilir. GLB'ye dokunmadan (kumas/<ad>.json): yan parca duzgun bir egri boyunca kisaltilir ("uc" kaymasi),
# yeni yerinin agirligini o noktadaki kumastan alir. Pelerin ucunda pelerin kemigine baglanmamis koseler (kopan, koyu kesikli uc) de komsusundan duzelir.
# Kose, ucgen, UV, yuz sirasi degismez. Ayar: model birimi (boy 1); YT: altinda oynanan yukseklik, AL: pelerinin simdiki ucu, yu: kol altindaki yeni uc, z0-z1: egrinin
# basladigi ve bittigi yan uzaklik, ic: panelin yarim genisligi, uc: bu yuksekligin altinda pelerin kemigi aranir
import sys,json,zlib,base64,glob,struct; sys.path.insert(0,'C:/oyun/arac/kadro'); import numpy as np, kumas_esle as KE, baslik_yumusat as BY
from PIL import Image; from scipy.spatial import cKDTree
AYAR={'biz_erkek2':dict(YT=.70,AL=.345,yu=.685,z0=.115,z1=.20,ic=.125,uc=.375,renk=lambda r:r[:,2]>r[:,0]+2)}
def ss(t): t=np.clip(t,0,1); return t*t*(3-2*t)
def kemikler(ad):
    b=open(KE.F+ad+'.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
def etkin(ad):           # GLB agirligi + kumas verisinin yerine koydugu; donen: P, N, UV, I, W (kose x kemik adi), adlar, d, h, dugum
    D,I=BY.oku(KE.F+ad+'.glb')[4:6]; P=D['POSITION'].astype(float); N=D['NORMAL'].astype(float); d,h=KE.veri(ad); A=kemikler(ad); W0=D['WEIGHTS_0'].astype(float); W0/=np.maximum(W0.sum(1,keepdims=True),1e-9); J=D['JOINTS_0'].astype(int)
    for a in d['kemik']:
        if a not in A: A.append(a)
    W=np.zeros((len(P),len(A))); [np.add.at(W,(np.arange(len(P)),J[:,k]),W0[:,k]) for k in range(J.shape[1])]
    an={tuple(a):i for i,a in enumerate(KE.anahtarlar(d,h))}; dug=np.array([an.get(tuple(a),-1) for a in KE.yv(P*1e4)]); o=d['n']*6; kem=[A.index(a) for a in d['kemik']]; kay={}
    for i in range(d['nw']):
        q=struct.unpack_from('<H8B',h,o+i*10); w=np.zeros(len(A)); np.add.at(w,[kem[x] if x<len(kem) else 0 for x in q[1:5]],q[5:9]); kay[q[0]]=w/max(w.sum(),1)
    for k in np.nonzero(dug>=0)[0]:
        if dug[k] in kay: W[k]=kay[dug[k]]
    return P,N,D['TEXCOORD_0'].astype(float),I,W,A,d,h,dug
def hesap(ad):
    S=AYAR[ad]; P,N,U,I,W,A,d,h,dug=etkin(ad); t=np.asarray(Image.open(sorted(glob.glob(KE.F+ad+'_Color*.jpg'))[0]).convert('RGB').resize((1024,1024))).astype(float); q=(np.clip(U[I].mean(1),0,.9999)*1024).astype(int); mv=S['renk'](t[q[:,1],q[:,0]])
    # renk yanilmasi: ayni yerdeki koselerin ucgenlerinde cogunluk
    K=np.unique(KE.yv(P*1e4),axis=0,return_inverse=True)[1].reshape(-1); nk=K.max()+1; F=K[I]
    for _ in range(3):
        a=np.zeros(nk); b=np.zeros(nk); [(np.add.at(a,F[:,z],mv),np.add.at(b,F[:,z],1)) for z in range(3)]; o=(a/np.maximum(b,1))[F].mean(1); mv=np.where(o>.6,True,np.where(o<.4,False,mv))
    kum=np.zeros(nk,bool); kum[F[mv]]=True; diger=np.zeros(nk,bool); diger[F[~mv]]=True; ks=kum[K]&~diger[K]; y=P[:,1]; z=np.abs(P[:,2]); n=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    # yer basina tek deger: normalin ortalamasindan yuz (dis: arkaya bakan)
    nx=np.zeros(nk); np.add.at(nx,K,n[:,0]); dis=nx[K]<0; pe=W[:,[A.index(a) for a in A if 'Pelerin' in a]].sum(1)
    yc=S['AL']+(S['yu']-S['AL'])*ss((z-S['z0'])/(S['z1']-S['z0'])); y2=S['YT']-(S['YT']-y)*(S['YT']-yc)/(S['YT']-S['AL']); V=P.copy(); Y=W.copy()
    kay=ks|((z>S['ic'])&((z>S['ic']+.035)|(P[:,0]<-.045))&(y>S['AL']-.01)&(y<S['YT']-.02))      # kolun altinda yanda sarkan her sey pelerindir (rengi golgede yanilabilir)
    kaynak=kay&(y<S['YT']+.04)&~((y<S['uc'])&(pe<.3)); a=np.nonzero(kaynak)[0]; tr=cKDTree(P[a][:,1:]); h1=np.nonzero(kay&(z>S['ic'])&(y<S['YT'])&(y2>y+1e-4))[0]; h2=np.nonzero(kay&(z<=S['ic'])&(y<S['uc'])&(pe<.3))[0]
    for hd,yy in ((h1,y2),(h2,y)):
        r,i=tr.query(np.c_[yy[hd],P[hd,2]],12); w=1/(r**2+1e-5); w/=w.sum(1,keepdims=True); Y[hd]=(W[a[i]]*w[:,:,None]).sum(1)
    for dd in (True,False):      # derinlik: kendi yuzunun (dis, ic) o noktadaki yeri; o yuz orada yoksa oldugu gibi kalir
        a=np.nonzero(kaynak&(dis==dd))[0]; hd=h1[dis[h1]==dd]; r,i=cKDTree(P[a][:,1:]).query(np.c_[y2[hd],P[hd,2]],8); w=1/(r**2+1e-5); w/=w.sum(1,keepdims=True); x=(P[a[i],0]*w).sum(1); V[hd,1]=y2[hd]; V[hd,0]=np.where(r[:,0]<.03,x,P[hd,0])
    s=np.zeros(nk); np.add.at(s,K,1.); X=np.zeros((nk,3)); np.add.at(X,K,V); G=np.zeros((nk,W.shape[1])); np.add.at(G,K,Y); V=(X/s[:,None])[K]; Y=(G/s[:,None])[K]
    k4=np.argsort(-Y,1)[:,:4]; w4=np.take_along_axis(Y,k4,1); w4/=w4.sum(1,keepdims=True); deg=np.nonzero((np.abs(Y-W).max(1)>.004)|(np.abs(V-P).max(1)>5e-5))[0]; print(ad,'kumas kosesi',ks.sum(),'degisen',len(deg),'kayan',int((np.abs(V-P).max(1)>5e-5).sum()),'uc baglanan',len(h2)); return P,V,k4,w4,deg,A,d,h
def yaz(ad,r):
    P,V,k4,w4,deg,A,d,h=r; assert 'uc' not in d and not d.get('kisa'),'bu veri zaten duzeltilmis'; an=KE.yv(P*1e4); var={tuple(a):i for i,a in enumerate(KE.anahtarlar(d,h))}; n=d['n']; o=n*6; kem=list(d['kemik']); ek=[]; kyt=[]; uc=[]; gor=set()
    for k in deg:
        a=tuple(int(x) for x in an[k])
        if a in gor: continue
        gor.add(a); i=var.get(a,-1)
        if i<0: i=n+len(ek); ek.append(a)
        b=[]
        for x in k4[k]:
            ad_=A[x]
            if ad_ not in kem: kem.append(ad_)
            b.append(kem.index(ad_))
        w=np.maximum(np.round(w4[k]*255),0).astype(int); kyt.append(struct.pack('<H8B',i,*b,*w)); f=np.round((V[k]-P[k])*1e4).astype(int)
        if np.abs(f).max()>0: uc.append(a+tuple(f))
    assert len(kem)<256 and n+len(ek)<65536
    y=bytes(h[:o])+b''.join(struct.pack('<3h',*a) for a in ek)+bytes(h[o:o+d['nw']*10])+b''.join(kyt)+bytes(h[o+d['nw']*10:]); d.update(n=n+len(ek),nw=d['nw']+len(kyt),boy=len(y),kemik=kem,veri=KE.kap(y),kisa=1); d['uc']=dict(n=len(uc),veri=KE.kap(np.array(uc,'<i2').tobytes())); KE.yaz(ad,d); print('yazildi: yeni dugum',len(ek),'agirlik',len(kyt),'kayma',len(uc))
def onizle(ad,r,dok,cik):
    import pay_benzet as PB; P,V,k4,w4,deg,A=r[:6]; m=PB.yukle(dok,ad); R=[]
    def cek():
        s=[]
        for i,ya in ((0,20),(0,90),(0,180),(0,215),(5,200),(5,90),(13,200),(17,30)):
            Q0,N=PB.poz(m,m.T[i]); B=PB.bakis(ya,5); Q=Q0@B.T; a,t,_=PB.ciz(m,Q0,B,PB.pay(m.a,Q0,N,B),(np.median(Q[:,0]),.95),.62,360); g=np.cross(Q0[m.ix[:,1]]-Q0[m.ix[:,0]],Q0[m.ix[:,2]]-Q0[m.ix[:,0]]); g/=np.linalg.norm(g,axis=1,keepdims=True)+1e-12; k=t>=0; a=a.astype(float); a[k]*=(.7+.5*np.abs(g[t[k]]@(B[2]*.7+B[1]*.5+B[0]*.4)))[:,None]; s.append(a.clip(0,255))
        return np.concatenate(s,1)
    R.append(cek()); e=0; ds=set(deg.tolist()); ru,iu=cKDTree(P).query(m.v,1)      # oyun kolu ve omzu biraz oynatir: yer yaklasik aranir
    for x in np.nonzero(ru<.012)[0]:
        i=iu[x]
        if i not in ds: continue
        e+=1; m.v[x]+=V[i]-P[i]; m.bo[x]=0; m.we[x]=0; m.bo[x,:4]=[m.kad.index(A[q]) for q in k4[i]]; m.we[x,:4]=w4[i]
    print('dokumde eslesen',e); R.append(cek()); Image.fromarray(np.concatenate(R,0).astype(np.uint8)).resize((2000,500)).save(cik,quality=90)
if __name__=='__main__':
    o=dict(x[2:].split('=',1) if '=' in x else (x[2:],1) for x in sys.argv[1:] if x.startswith('--'))
    for ad in [x for x in sys.argv[1:] if not x.startswith('--')]:
        r=hesap(ad)
        if 'cikti' in o: onizle(ad,r,o['dok'],o['cikti'])
        if 'yaz' in o: yaz(ad,r)
