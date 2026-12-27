# delik_yama.py [--yaz] [--cikti=<jpg>] ad… : kol inince açılan deliği yamar. Kök: Tripo'nun T duruşunda omuzun altında kalan yüz (miğferin zincir örtüsü, kapüşon, omuz zırhı) ağda HİÇ yok; kol inince oradan içerisi görünür.
# YAMA: ad -> liste {bak:[yaw,eğim], mer:[x,y] m, r:[rx,ry] m, kay:[dx,dy] m (doku bu kadar yandan kopyalanır), siş: m, dön: derece}. Merkez ve yarıçap kişinin DURMA duruşunda, o yönden bakışta (pay_benzet.bakis; metre).
# Yama elipsin çevresindeki sağlam yüzeye ışınla oturur (yer, normal, ağırlık orada örneklenir), dokusu yandaki sağlam yerden alınır. Yeni köşe ve üçgen GLB dizilerinin SONUNA eklenir: var olan köşelerin sırası ve yeri değişmez
# (yüz, göz kapağı, giysi tabloları bozulmaz). Eski GLB D:/oyun_gecici/yedek_gece28/KADRO/ altına kopyalanır. İçe alma: bash C:/oyun/arac/ice_hemen.sh
import sys,os,json,struct,shutil,copy; import numpy as np; sys.path.insert(0,'C:/oyun/arac/kadro'); import pay_benzet as PB, astar_sec as AS
from PIL import Image
from scipy.spatial import cKDTree
def dolu(m,B=1024):      # dokunun ucgenle kapli yeri (1024 kare)
    from skimage.draw import polygon
    D=np.zeros((B,B),bool)
    for q in (m.uv[m.ix]%1.0001)*B: r,c=polygon(q[:,1],q[:,0],D.shape); D[r,c]=True
    return D
def uv_yer(m,Pw,b,t,bb,isin,mr,kay,yon,H,D,hed):
    # donus: yon -> uv islevi; aday merkezde ucgenin kendi yer/uv oraniyla duz yayilir, olcek gerekirse kuculur
    ada=[]
    for r in (0,.02,.04,.06,.09,.12,.15):
        for a in np.arange(0,2*np.pi,.7 if r else 9):
            q=mr+kay+r*np.array([np.cos(a),np.sin(a)]); h=isin(q)
            if h is None: continue
            i=m.ix[h[0]]; X=(Pw[i]@b.T)[:,:2]; U=m.uv[i]; E=np.stack([X[1]-X[0],X[2]-X[0]],1)
            if abs(np.linalg.det(E))<1e-9: continue
            J=np.stack([U[1]-U[0],U[2]-U[0]],1)@np.linalg.inv(E); g=np.linalg.svd(J)[1]
            if g[1]<g[0]*.35: continue
            u0=h[1]@U
            for ol in (1.,.75,.55,.4,.28):
                R=np.array([u0+J@(ol*ro*y) for ro in H+(0.,) for y in yon[::2]]); p=np.clip((R*1024).astype(int),0,1023); ic=D[p[:,1],p[:,0]].mean()
                if ic<1: continue
                c=m.tex[p[:,1],p[:,0]].astype(float); ada.append((np.linalg.norm(np.median(c,0)-hed)+.6*abs(c.std(0).mean()-hed_s(m,hed))+60*(1-ol)+120*r,u0,J*ol,ol,r)); break
    if not ada: raise SystemExit('dokuda yer yok')
    a=min(ada,key=lambda z:z[0]); print('  doku olcegi %.2f sapma %.2f puan %.0f (%d aday)'%(a[3],a[4],a[0],len(ada))); return lambda y:a[1]+a[2]@y
hed_s=lambda m,h:getattr(m,'hs',20.)
KD=PB.KD; YD='D:/oyun_gecici/yedek_gece28/KADRO/'; DOK='D:/oyun_gecici/KADRO/dok'; ILK='D:/oyun_gecici/KADRO/ilk'; B=900
YAMA=json.load(open('C:/oyun/arac/kadro/delik_yama.json',encoding='utf8')) if os.path.exists('C:/oyun/arac/kadro/delik_yama.json') else {}
def tam_doku(m):
    if hasattr(m,'tam'): return
    import glob; m.yol=getattr(m,'yol',None) or sorted(glob.glob(KD+m.ad+'_Color*.jpg'))[0]; m.tam=np.asarray(Image.open(m.yol).convert('RGB')).copy(); h,w=m.tam.shape[:2]; from skimage.draw import polygon
    D=np.zeros((h,w),bool)
    for q in m.uv[m.ix]*[w,h]: r,c=polygon(q[:,1],q[:,0],D.shape); D[r,c]=True
    m.kap=D
def orgu(k,S,p=44,o=14,tohum=7):      # ornekten orgu: komsusuna en iyi uyan parcalar ust uste yumusak gecisle (aynali doseme kelebek gibi duruyordu)
    r=np.random.default_rng(tohum); h,w=k.shape[:2]; p=min(p,h-2,w-2); o=min(o,p//3); n=S+p; C=np.zeros((n,n,3)); W=np.zeros((n,n,1)); a=np.minimum(np.arange(p)+1,o)/o; a=np.minimum(a,a[::-1]); A=(a[:,None]*a[None])[...,None]**2+1e-4
    for y in range(0,S,p-o):
        for x in range(0,S,p-o):
            T=C[y:y+p,x:x+p]; V=W[y:y+p,x:x+p]; dolu_=(V>1e-3); best=None
            for _ in range(60):
                i,j=r.integers(0,h-p+1),r.integers(0,w-p+1); q=k[i:i+p,j:j+p]; e=(((T/np.maximum(V,1e-6)-q)**2)*dolu_).sum()
                if best is None or e<best[0]: best=(e,q)
            C[y:y+p,x:x+p]+=best[1]*A; W[y:y+p,x:x+p]+=A
    return (C/np.maximum(W,1e-6))[:S,:S]
def yerine(m,P,b,mer,rx,ry,im,ol,ic):      # resmi ADAnin kendi yerine boyar (delik yok, yuzey var ama dokusu kara): elipste gorunen ucgenlerin pikselleri
    from skimage.draw import polygon
    S=im.shape[0]; h,w=m.tam.shape[:2]; X=(P@b.T)[:,:2]; _,t,_=PB.ciz(m,P,b,0,mer,ol,600); T=np.unique(t[t>=0]); q=(X[m.ix[T]]-mer)/[rx,ry]; T=T[(np.hypot(q[:,:,0],q[:,:,1]).min(1)<1.05)]; n=0; yn=m.tam.copy()
    for f in T:
        u=m.uv[m.ix[f]]*[w,h]; c=u.mean(0); g=c+(u-c)*(1+5./max(np.abs(u-c).min(0).max(),4)); r,k=polygon(g[:,1],g[:,0],(h,w)); E=np.stack([u[1]-u[0],u[2]-u[0]],1)
        if abs(np.linalg.det(E))<1e-6 or not len(r): continue
        ab=np.linalg.solve(E,(np.stack([k+.5,r+.5])-u[0][:,None])); ii=((ab.min(0)>-.03)&(ab.sum(0)<1.03))|~m.kap[r,k]; r,k,ab=r[ii],k[ii],ab[:,ii]; x=X[m.ix[f]]; z=x[0]+(np.stack([x[1]-x[0],x[2]-x[0]],1)@ab).T; e=np.hypot(*(((z-mer)/[rx,ry]).T)); px=np.clip(((z[:,0]-mer[0])/ol*S/2+S/2).astype(int),0,S-1); py=np.clip((S/2-(z[:,1]-mer[1])/ol*S/2).astype(int),0,S-1); a=np.clip((1-e)/.08,0,1)[:,None]; yn[r,k]=(m.tam[r,k]*(1-a)+im[py,px]*a).astype(np.uint8); n+=len(r)
    m.tam=yn; m.tex=np.asarray(Image.fromarray(yn).resize((1024,1024))); m.boya=True; print('  yerine boya: %d ucgen %d piksel'%(len(T),n))
def karo(m,P,b,mer,rx,ry,kyn,S=288,ic=.86,PAY=1.12):
    # deligin oldugu yerin duz resmi (cevre aynen), ici saglam kumastan aynali dosenir, rengi cevrenin yumusak renk alanina uydurulur; dokunun BOS yerine yazilir. donus: yon -> uv
    from scipy.ndimage import distance_transform_cdt as DT, gaussian_filter as G
    tam_doku(m); ol=max(rx,ry)*PAY; bir=lambda bb,me,o,n:PB.ciz2(m,P,bb,me,o,n)
    im=bir(b,mer,ol,S).astype(float); kb=PB.bakis(*kyn['bak']) if 'bak' in kyn else b; yx,yy=kyn['yar']; ko=max(yx,yy); n=int(S*ko/ol); k=bir(kb,kyn['mer'],ko,n).astype(float); hx,hy=int(n*yx/ko/2)-1,int(n*yy/ko/2)-1; k=k[n//2-hy:n//2+hy,n//2-hx:n//2+hx]
    d=orgu(k,S); Y,X=np.mgrid[:S,:S]; ic=kyn.get('ic',ic)
    e=np.hypot((X-S/2+.5)/(S/2/ol*rx),(Y-S/2+.5)/(S/2/ol*ry)); dis=(e>ic+.02)&(im.sum(2)>0)&(np.abs(im-[43,50,61]).sum(2)>6)&(e<1.1)
    from skimage.color import rgb2lab
    lb=rgb2lab(np.clip(G(im,(4,4,0)),0,255)/255.); lk=rgb2lab(np.clip(k.reshape(-1,3).mean(0),0,255)[None,None]/255.)[0,0]; dis&=np.linalg.norm(lb[...,1:]-lk[1:],axis=2)<kyn.get('ton',14)       # komsu baska kumasin (pelerin, ten) rengi sizmasin
    s=S/14.; q=G(dis.astype(float),s)[...,None]; q0=G(dis.astype(float),s*4)[...,None]; alan=(G(im*dis[...,None],(s,s,0))+.02*G(im*dis[...,None],(s*4,s*4,0)))/np.maximum(q+.02*q0,1e-6)       # cevrenin renk alani
    kd=G(d,(s,s,0)); st=lambda a,w:(np.abs(a-G(a,(s,s,0))).mean(2)*w).sum()/max(w.sum(),1); o=np.clip(st(im,dis)/max(st(d,np.ones((S,S))),1e-6),.6,1.6); y=np.clip(alan+(d-kd)*o*kyn.get('det',1.),0,255); a=np.clip((ic-e)/.08+1,0,1)[...,None]; im=im*(1-a)+y*a
    if kyn.get('yerine'): return yerine(m,P,b,np.array(mer),rx,ry,im,ol,ic)
    M=S+16; h,w=m.kap.shape; u=DT(~np.pad(m.kap,1,constant_values=True),'chessboard')[1:-1,1:-1]; cy,cx=np.unravel_index(u.argmax(),u.shape); assert u[cy,cx]>M//2,'dokuda bos yer yok (%d)'%u[cy,cx]
    y0,x0=cy-S//2,cx-S//2; m.tam[y0-8:y0+S+8,x0-8:x0+S+8]=np.pad(im,((8,8),(8,8),(0,0)),mode='edge').astype(np.uint8); m.kap[y0-8:y0+S+8,x0-8:x0+S+8]=True; m.tex=np.asarray(Image.fromarray(m.tam).resize((1024,1024))); m.boya=True
    return lambda v:np.array([(x0+S/2+v[0]/ol*S/2)/w,(y0+S/2-v[1]/ol*S/2)/h])
def tonla(m,P,o):       # tek kumasta iki tonlu yama (fes, tul): kutudaki o renkteki piksellerin rengi (Lab a,b) kumasin ortancasina, aciklik farki kisilarak cekilir; parlaklik golgesi kalir
    from skimage.draw import polygon; from skimage.color import rgb2lab,lab2rgb
    tam_doku(m); h,w=m.tam.shape[:2]; Q=P[m.ix]; k=np.ones(len(Q),bool)
    for e,(a,c) in zip(range(3),o['kutu']): k&=(Q[:,:,e].min(1)>=a)&(Q[:,:,e].max(1)<=c)
    M=np.zeros((h,w),bool)
    for f in np.where(k)[0]:
        u=m.uv[m.ix[f]]*[w,h]; c=u.mean(0); g=c+(u-c)*(1+1.5/max(np.abs(u-c).max(),1)); r,q=polygon(g[:,1],g[:,0],(h,w)); M[r,q]=True
    r,q=np.where(M); L=rgb2lab(m.tam[r,q][None]/255.)[0]; z=np.ones(len(r),bool)
    for e,(a,c) in zip(range(3),o['lab']): z&=(L[:,e]>=a)&(L[:,e]<=c)
    hz=z.copy()
    for e,(a,c) in zip(range(3),o.get('hlab',o['lab'])): hz&=(L[:,e]>=a)&(L[:,e]<=c)
    hd=o.get('hedef') or np.median(L[hz],0).tolist(); X=L[z].copy(); al=o.get('al',.9); X[:,1:]+=(np.array(hd[1:])-X[:,1:])*al; X[:,0]+=(hd[0]-X[:,0])*o.get('acik',.4); print('  ton: %d ucgen %d piksel hedef'%(k.sum(),z.sum()),np.round(hd,1)); yn=m.tam.copy(); yn[r[z],q[z]]=np.clip(lab2rgb(X[None])[0]*255+.5,0,255).astype(np.uint8); m.tam=yn; m.tex=np.asarray(Image.fromarray(yn).resize((1024,1024))); m.boya=True
def isinla(m,P,b,mer,ol):      # duzlemde (x,y) m -> ucgen, bari
    _,t,bb=PB.ciz(m,P,b,0,mer,ol,B)
    def f(q):
        px=int(round((q[0]-mer[0])/ol*(B/2)+B/2)); py=int(round(B/2-(q[1]-mer[1])/ol*(B/2)))
        if not(0<=px<B and 0<=py<B) or t[py,px]<0: return None
        return t[py,px],bb[py,px]/bb[py,px].sum()
    return f
def yama_kur(m,y,K=28,H=(1.,.85,.62,.34)):
    P,N=PB.poz(m,m.T[0]); b=PB.bakis(*y['bak']); mer=y['mer']; ol=max(max(y['r'])*1.5+max(map(abs,y.get('kay',(0,0)))),.12)
    Nk=np.linalg.norm(m.n,axis=1,keepdims=True); nb=m.n/np.maximum(Nk,1e-9); dn=np.radians(y.get('don',0)); R2=np.array([[np.cos(dn),-np.sin(dn)],[np.sin(dn),np.cos(dn)]])
    isin=isinla(m,P,b,mer,ol)
    an=np.arange(K)/K*2*np.pi; yon=np.stack([np.cos(an)*y['r'][0],np.sin(an)*y['r'][1]],1)@R2.T; mr=np.array(mer); hal=[]
    for d in yon:
        h=isin(mr+d); 
        if h is None: raise SystemExit('halka bos: %s'%y)
        i=m.ix[h[0]]; W=np.zeros(len(m.kad)); [np.add.at(W,m.bo[k],m.we[k]*c) for k,c in zip(i,h[1])]; hal.append((h[1]@m.v[i],h[1]@nb[i],W,h[1]@P[i]))
    T0=m.T[0]; hp=np.array([h[3] for h in hal]); hn=np.array([h[1] for h in hal]); hn/=np.linalg.norm(hn,axis=1,keepdims=True); hw=np.array([h[2] for h in hal]); C=hp.mean(0); Cn=hn.mean(0); Cn/=np.linalg.norm(Cn); Cw=hw.mean(0); kal=y.get('kal',.0012)
    if 'cw' in y: Cw=np.zeros(len(m.kad)); [Cw.__setitem__(m.kad.index(k),v) for k,v in y['cw'].items()]      # ortadaki agirlik elle
    pn=hn@T0[:,:,:3].mean(0).T*0+np.array([sum(w*(T0[i,:,:3]@n) for i,w in enumerate(W) if w>1e-4) for n,W in zip(hn,hw)]); pn/=np.linalg.norm(pn,axis=1,keepdims=True); Pn=pn.mean(0); Pn/=np.linalg.norm(Pn)
    ac=np.arccos(np.clip(pn@Pn,-1,1)); rr=np.linalg.norm(hp-C,axis=1); dis=((hp+pn*.01-C)*(hp-C)).sum(1)>(rr**2); sis=y.get('sis',y.get('siso',1.15)*float(np.median(np.where(dis,1,-1)*rr*np.tan(np.clip(ac,0,1.1))/2))); print('  sis %.3f'%sis)
    def tersle(p,n,W):
        M=np.einsum('k,kij->ij',W,T0); A=np.linalg.inv(M[:,:3]); v=A@(p-M[:,3]); q=A@n; return v,q/np.linalg.norm(q)
    if not hasattr(m,'dolu'): m.dolu=dolu(m)
    rk=[]
    for ro in (1.15,1.35):
        for d in yon:
            h=isin(mr+ro*d)
            if h is not None: u=np.clip((h[1]@m.uv[m.ix[h[0]]]*1024).astype(int),0,1023); rk.append(m.tex[u[1],u[0]].astype(float))
    rk=np.array(rk); hed=np.median(rk,0); m.hs=rk.std(0).mean(); kb,ki,km=b,isin,mr+np.array(y.get('kay',(0,0)))
    uvf=karo(m,P,b,mer,y['r'][0],y['r'][1],y['kyn']) if 'kyn' in y else uv_yer(m,P,kb,None,None,ki,km,np.zeros(2),yon,H,m.dolu,hed)
    V=[];NN=[];W=[];U=[]
    for ro in H+(0.,):
        for k in range(K if ro else 1):
            w=Cw+ro*(hw[k]-Cw); o4=np.argsort(-w)[:4]; w4=np.zeros_like(w); w4[o4]=w[o4]/w[o4].sum(); n=Pn+ro*(pn[k]-Pn); n/=np.linalg.norm(n)
            v,q=tersle(C+ro*(hp[k]-C)+(kal+sis*(1-ro*ro))*n,n,w4); V.append(v); NN.append(q); W.append(w4); U.append(uvf(ro*yon[k]))
    F=[]; L=len(H)
    for a in range(L-1):
        for k in range(K): p,q,r,s=a*K+k,a*K+(k+1)%K,(a+1)*K+(k+1)%K,(a+1)*K+k; F+=[(p,q,r),(p,r,s)]
    F+=[((L-1)*K+k,(L-1)*K+(k+1)%K,L*K) for k in range(K)]; V,NN,W,U,F=map(np.array,(V,NN,W,U,F)); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])
    if (g*NN[F].sum(1)).sum()<0: F=F[:,::-1]
    e=np.linalg.norm(U[F]-U[F[:,[1,2,0]]],axis=2); e3=np.linalg.norm(V[F]-V[F[:,[1,2,0]]],axis=2); o=e/np.maximum(e3,1e-9); print('  UV gerilme en cok / ortanca %.1f'%(o.max()/max(np.median(o),1e-9)),'yaricap',np.linalg.norm(hp-C,axis=1).mean().round(3)); return dict(V=V,N=NN,W=W,U=U,F=F)
def dort(W):            # en agir 4 kemik
    i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); return i,w/w.sum(1,keepdims=True)
def ekle_m(m,y):
    q=copy.copy(m); n=len(m.v); i,w=dort(y['W']); k=m.bo.shape[1]; I=np.zeros((len(i),k),m.bo.dtype); Wx=np.zeros((len(i),k)); I[:,:min(4,k)]=i[:,:k]; Wx[:,:min(4,k)]=w[:,:k]
    q.v=np.r_[m.v,y['V']]; q.n=np.r_[m.n,y['N']]; q.uv=np.r_[m.uv,y['U']]; q.bo=np.r_[m.bo,I]; q.we=np.r_[m.we,Wx]; q.cl=np.r_[m.cl,np.ones((len(i),4))]; q.a=np.r_[m.a,np.zeros(len(i),int)]; q.ix=np.r_[m.ix,y['F']+n]; return q
def jpg(yol_ya_da_bayt,A):   # ayni nicemleme tablosuyla yeniden yazar: degismeyen yerde kayip neredeyse yok
    import io; o=Image.open(yol_ya_da_bayt if isinstance(yol_ya_da_bayt,str) else io.BytesIO(yol_ya_da_bayt)); from PIL import JpegImagePlugin as J; x=io.BytesIO(); Image.fromarray(A).save(x,'JPEG',qtables=o.quantization,subsampling=J.get_sampling(o),optimize=True); return x.getvalue()
def doku_yaz(m):       # yalniz yandaki jpg (oyunun kullandigi). GLB'nin icindeki 1024'luk kucuk kopyaya DOKUNULMAZ: ozeti .import'ta kayitli, degisirse Godot yandaki buyuk dokuyu ezer
    yj=YD+os.path.basename(m.yol)
    if not os.path.exists(yj): shutil.copy2(m.yol,yj)
    nb=jpg(m.yol,m.tam); open(m.yol+'.y','wb').write(nb); os.replace(m.yol+'.y',m.yol); print('  doku:',os.path.basename(m.yol))
def glb_ekle(ad,kad,Y):
    f=KD+ad+'.glb'; os.makedirs(YD,exist_ok=True)
    if not os.path.exists(YD+ad+'.glb'): shutil.copy2(f,YD+ad+'.glb')
    b=open(f,'rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); bn=bytearray(b[28+L:]); T={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}; Cn={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
    mi=max(range(len(j['meshes'])),key=lambda i:j['accessors'][j['meshes'][i]['primitives'][0]['attributes']['POSITION']]['count']); pr=j['meshes'][mi]['primitives'][0]; assert not Y or 'targets' not in pr; nd=next(x for x in j['nodes'] if x.get('mesh')==mi); jn=[j['nodes'][i]['name'] for i in j['skins'][nd['skin']]['joints']]
    n0=j['accessors'][pr['attributes']['POSITION']]['count']; o=n0
    if Y:
        Vt=sum(len(y['V']) for y in Y); i4=[];w4=[]
        for y in Y:
            i,w=dort(y['W'])
            for a,c in zip(i,w): i4.append([jn.index(kad[x]) if c[q]>1e-4 else 0 for q,x in enumerate(a)]); w4.append(c)
        veri=dict(POSITION=np.concatenate([y['V'] for y in Y]),NORMAL=np.concatenate([y['N'] for y in Y]),TEXCOORD_0=np.concatenate([y['U'] for y in Y]),JOINTS_0=np.array(i4),WEIGHTS_0=np.array(w4)); u=[]; o=n0
        for y in Y: u.append(y['F'].ravel()+o); o+=len(y['V'])
        def yazla(ai,ek):
            a=j['accessors'][ai]; v=j['bufferViews'][a['bufferView']]; t=np.dtype(T[a['componentType']]); c=Cn[a['type']]; s=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride') or t.itemsize*c; e=np.frombuffer(bytes(bn),np.uint8)[(s+st*np.arange(a['count'])[:,None]+np.arange(t.itemsize*c)).ravel()].tobytes()
            while len(bn)%4: bn.append(0)
            d=e+np.asarray(ek).astype(t).reshape(-1,c).tobytes(); y={'buffer':0,'byteOffset':len(bn),'byteLength':len(d)}
            if 'target' in v: y['target']=v['target']
            j['bufferViews'].append(y); a['bufferView']=len(j['bufferViews'])-1; a['byteOffset']=0; a['count']+=len(np.asarray(ek).reshape(-1,c)); bn.extend(d); return a
        for k,ai in pr['attributes'].items():
            if k in veri: ek=veri[k]
            elif k=='COLOR_0': ek=np.full((Vt,Cn[j['accessors'][ai]['type']]),255 if j['accessors'][ai]['componentType']==5121 else 65535 if j['accessors'][ai]['componentType']==5123 else 1)
            else: ek=np.zeros((Vt,Cn[j['accessors'][ai]['type']]))
            a=yazla(ai,ek)
            if k=='POSITION': p=np.frombuffer(bytes(bn),'<f4',a['count']*3,j['bufferViews'][a['bufferView']]['byteOffset']).reshape(-1,3); a['min']=p.min(0).tolist(); a['max']=p.max(0).tolist()
        ia=j['accessors'][pr['indices']]; assert o<65536 or ia['componentType']==5125; ia.pop('min',None); ia.pop('max',None); yazla(pr['indices'],np.concatenate(u).reshape(-1,1))
    while len(bn)%4: bn.append(0)
    j['buffers'][0]['byteLength']=len(bn); js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode(); js+=b' '*(-len(js)%4); r=b[:8]+struct.pack('<I',28+len(js)+len(bn))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bn))+b'BIN\0'+bytes(bn); g=f+'.dy%d'%os.getpid(); open(g,'wb').write(r); os.replace(g,f); print(ad,'GLB: kose',n0,'->',o)
if __name__=='__main__':
    A=[a for a in sys.argv[1:] if a[:2]!='--']; cik=next((a[8:] for a in sys.argv if a.startswith('--cikti=')),None); R=[]
    for ad in A or YAMA:
        if '--bastan' in sys.argv: import glob; [(shutil.copy2(x,KD+os.path.basename(x)),print('  yedekten:',os.path.basename(x))) for x in glob.glob(YD+ad+'.glb')+glob.glob(YD+ad+'_Color*.jpg')+glob.glob(YD+ad+'_c[12].jpg')]      # ayar degisince eski hâlden yeniden kurulur
        def isle(yol=None,yaz=1):
            m=copy.copy(PB.yukle(DOK,ad)); q=m; q0=copy.copy(m); Y=[]; m.yol=yol
            for y in YAMA[ad]:
                if yaz: print(ad,y['bak'],y['mer'])
                if 'ton' in y: tonla(m,PB.poz(m,m.T[0])[0],y['ton']); q.tex=m.tex; continue
                if y.get('kyn',{}).get('yerine'): P0,_=PB.poz(m,m.T[0]); karo(m,P0,PB.bakis(*y['bak']),y['mer'],*y['r'],y['kyn']); q.tex=m.tex; continue
                Y.append(yama_kur(m,y)); q=ekle_m(q,Y[-1]); q.tex=m.tex
            return m,q0,q,Y
        m,q0,q,Y=isle()
        if cik:
            for y in YAMA[ad]:
                r=[]
                for x in (q0,q):
                    P,N=PB.poz(x,x.T[0])
                    for dy in (0,25): b=PB.bakis(y['bak'][0]+dy,y['bak'][1]); c=np.array(PB.bakis(*y['bak'])); mk=np.array([y['mer'][0],y['mer'][1]]); r.append(PB.ciz(x,P,b,0,(mk[0] if not dy else mk[0]*.8,mk[1]),y.get('ol',.22),420)[0])
                R.append(np.concatenate(r,1))
        if '--yaz' in sys.argv:
            if hasattr(m,'boya'):
                D=[m]+[isle(KD+ad+'_c%d.jpg'%k,0)[0] for k in (1,2) if os.path.exists(KD+ad+'_c%d.jpg'%k)]; [doku_yaz(x) for x in D]      # kumas cesitleri (_c1, _c2) ayni yerden boyanir
            if Y: glb_ekle(ad,m.kad,Y)
    if cik: Image.fromarray(np.concatenate(R,0).astype(np.uint8)).save(cik,quality=88)
