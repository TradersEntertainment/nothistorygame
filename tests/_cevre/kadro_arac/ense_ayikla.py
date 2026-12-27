# ense_ayikla.py [--yaz] [--cikti=<jpg>] [--tut=0..1] ad… : baska bas takilan kadroda (bas_degis.py) ESKI boyundan kalan ten/sac ucgenleri (yakanin ustune diken diken cikar, yeni ensenin icinden gorunur) dizin listesinden cikarilir.
# Kose sirasi ve yerleri degismez. Eski GLB D:/oyun_gecici/yedek_gece28/KADRO/ altina kopyalanir.
import sys,os,copy,shutil,json,struct; import numpy as np; sys.path.insert(0,'C:/oyun/arac/kadro'); import pay_benzet as PB; from PIL import Image
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
KD=PB.KD; YD='D:/oyun_gecici/yedek_gece28/KADRO/'
def renk(m): 
    u=m.uv[m.ix]; o=[]; 
    for b in ((.34,.33,.33),(.7,.15,.15),(.15,.7,.15),(.15,.15,.7)): p=(u*np.array(b)[None,:,None]).sum(1); q=np.clip((p*1024).astype(int),0,1023); o.append(m.tex[q[:,1],q[:,0]].astype(float))
    return np.mean(o,0)
def sec(m):
    P,_=PB.poz(m,m.T[0]); k=np.round(m.v,4); _,g=np.unique(k,axis=0,return_inverse=True); g=g.ravel(); F=g[m.ix]; n=g.max()+1; c,l=CC(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),(n,n)),False); tl=l[F[:,0]]; b=tl==np.bincount(tl).argmax()
    r=renk(m); ten=(r[:,0]>r[:,2]*1.22)&(r[:,0]>r[:,1]*1.08)&(r[:,0]>18)&(r[:,1]<r[:,0]*.79); bk=np.isin(m.bo,[i for i,x in enumerate(m.kad) if 'Neck' in x or x=='Head' or 'Jaw' in x])*m.we; w=bk.sum(1)[m.ix].max(1); Q=P[m.ix]
    beyaz=b&(r.min(1)>95)&(r.max(1)<r.min(1)*1.25)&(w>.15)&(Q[:,:,1].max(1)>np.percentile(P[np.unique(m.ix[b]),1],99.8)-.16)
    if beyaz.sum()<12: raise SystemExit('yaka seridi bulunamadi')
    K=24; q=Q[beyaz].reshape(-1,3); c=(np.percentile(q[:,[0,2]],3,0)+np.percentile(q[:,[0,2]],97,0))/2; an=np.arctan2(q[:,2]-c[1],q[:,0]-c[0]); rr=np.hypot(q[:,0]-c[0],q[:,2]-c[1]); h=np.full(K,np.nan); ra=h.copy(); aa=np.arange(K)/K*2*np.pi
    for i in range(K):
        d=np.abs((an-aa[i]+np.pi)%(2*np.pi)-np.pi)<.22
        if d.any(): h[i]=np.percentile(q[d,1],90); ra[i]=np.percentile(rr[d],40)
    i=np.where(~np.isnan(h))[0]; ii=np.r_[i-K,i,i+K]; dol=lambda x:np.convolve(np.r_[(y:=np.interp(np.arange(K),ii,np.tile(x[i],3)))[-2:],y,y[:2]],[.1,.2,.4,.2,.1],'valid'); h=dol(h); ra=dol(ra); m.yaka=(c,aa,h,ra)
    t=Q.reshape(-1,3); at=np.arctan2(t[:,2]-c[1],t[:,0]-c[0]); ht=np.interp(at,np.r_[aa-2*np.pi,aa,aa+2*np.pi],np.tile(h,3)); ic=np.hypot(t[:,0]-c[0],t[:,2]-c[1])<np.interp(at,np.r_[aa-2*np.pi,aa,aa+2*np.pi],np.tile(ra,3))+.02
    ust=((t[:,1]>ht-.02)).reshape(-1,3).max(1)&(ic.reshape(-1,3).any(1)|((t[:,1]>ht+.012).reshape(-1,3).any(1)))
    m.basuc=~b&(w>.6)&(Q[:,:,1].max(1)>h.min()); return b&ten&ust&(w>.1),P,b
def ilk_yer(ad,m):      # dokum kosesi -> GLB'deki yeri (oyun koseyi birkac mm oynatir; kopya koseler ayni yerdeki asil koseden)
    import astar_sec as A; v0=A.ilk('D:/oyun_gecici/KADRO/ilk',ad)[0]; n=len(v0); s={}
    for k in range(n): s.setdefault(tuple(m.v[k].tolist()),k)
    y=np.full((len(m.v),3),np.nan); y[:n]=v0
    for k in range(n,len(m.v)):
        q=s.get(tuple(m.v[k].tolist()))
        if q is not None: y[k]=v0[q]
    return y
def glb_cikar(ad,V3):      # V3: cikacak ucgenlerin kose uclusu (sirali yer, 1e-4)
    f=KD+ad+'.glb'; b=open(f,'rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); bn=bytearray(b[28+L:]); mi=max(range(len(j['meshes'])),key=lambda i:j['accessors'][j['meshes'][i]['primitives'][0]['attributes']['POSITION']]['count']); pr=j['meshes'][mi]['primitives'][0]
    def al(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; return a,v,v.get('byteOffset',0)+a.get('byteOffset',0)
    a,v,o=al(pr['attributes']['POSITION']); st=v.get('byteStride') or 12; P=np.array([struct.unpack_from('<3f',bn,o+i*st) for i in range(a['count'])]); a,v,o=al(pr['indices']); t={5123:'<u2',5125:'<u4'}[a['componentType']]; I=np.frombuffer(bytes(bn),t,a['count'],o).reshape(-1,3)
    V3=V3[~np.isnan(V3).any((1,2))]; an=lambda q:tuple(sorted(map(tuple,np.round(q*4000).astype(int).tolist()))); S=set(an(q) for q in V3); kal=np.array([an(q) not in S for q in P[I]]); print(ad,'cikan %d / istenen %d'%((~kal).sum(),len(V3)))
    os.makedirs(YD,exist_ok=True); os.path.exists(YD+ad+'.glb') or shutil.copy2(f,YD+ad+'.glb'); y=I[kal].astype(t).tobytes(); bn[o:o+len(y)]=y; a['count']=int(kal.sum()*3); a.pop('min',None); a.pop('max',None); js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode(); js+=b' '*(-len(js)%4)
    r=b[:8]+struct.pack('<I',28+len(js)+len(bn))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bn))+b'BIN\0'+bytes(bn); open(f+'.y','wb').write(r); os.replace(f+'.y',f)
def tup(m,P,b,s):          # yeni basin boynu kisa ya da lime limeyse: yakanin icinden basin icine giren duz ten boyun
    import delik_yama as DY; c,aa,h,ra=m.yaka; K=len(aa); DY.tam_doku(m); T0=m.T[0]; hb=np.unique(m.ix[m.basuc]); Pb=P[hb]
    ys=h.mean()+.075; x=Pb[(np.abs(Pb[:,1]-ys)<.03)]; cu=(np.percentile(x[:,[0,2]],5,0)+np.percentile(x[:,[0,2]],95,0))/2; cu=c+(cu-c)*.6; gv=np.unique(m.ix[b&~s]); V=[];N=[];W=[];U=[]
    W0=np.zeros((len(m.v),len(m.kad))); np.add.at(W0,(np.arange(len(m.v))[:,None],m.bo),m.we); nk=[i for i,q in enumerate(m.kad) if 'Neck' in q]; hd=m.kad.index('Head')
    r=renk(m); tb=m.basuc&(r[:,0]>r[:,2]*1.25)&(r[:,0]>r[:,1]*1.12)&(r[:,1]>r[:,0]*.5)&(r[:,1]<r[:,0]*.8)&(r[:,2]>r[:,0]*.42)&(r[:,0]>80); al=np.linalg.norm(np.cross(P[m.ix][:,1]-P[m.ix][:,0],P[m.ix][:,2]-P[m.ix][:,0]),axis=1); q=r[tb]; o=np.argsort(q.sum(1)); a=np.cumsum(al[tb][o]); ten=q[o[np.searchsorted(a,a[-1]*.45)]]; print('  ten',ten.astype(int),'merkez',c.round(3),cu.round(3),'yaricap',ra.mean().round(3),'yaka',h.min().round(3),h.max().round(3))
    H=[(-.022,.93,0.,.55),(.0,.88,.1,.78),(.02,.80,.3,.95),(.045,.74,.65,.9),(.075,.66,1.,.6)]; S=96; hh,w=m.kap.shape; from scipy.ndimage import distance_transform_cdt as DT; u=DT(~np.pad(m.kap,1,constant_values=True),'chessboard')[1:-1,1:-1]; cy,cx=np.unravel_index(u.argmax(),u.shape); assert u[cy,cx]>S//2+6
    g=np.interp(np.arange(S),np.linspace(4,S-5,len(H)),[z[3] for z in H]); rg=np.random.default_rng(3); from scipy.ndimage import gaussian_filter as G; gr=G(rg.normal(0,1,(S,S)),1.2)*7+G(rg.normal(0,1,(S,S)),9,mode='wrap')*60; im=np.clip(ten[None,None]*g[:,None,None]+gr[...,None]*g[:,None,None],0,255); y0,x0=cy-S//2,cx-S//2; m.tam=m.tam.copy(); m.tam[y0-5:y0+S+5,x0-5:x0+S+5]=np.pad(im,((5,5),(5,5),(0,0)),mode='edge'); m.kap[y0-5:y0+S+5,x0-5:x0+S+5]=True; m.tex=np.asarray(Image.fromarray(m.tam).resize((1024,1024)))
    ta=h.mean()+.6*(h-h.mean())
    ra=np.minimum(ra,np.median(ra))*(1-.3*np.clip((np.sin(aa)-.45)/.4,0,1))      # onde yaka acik ve one uzanir: boyun oradan tasmasin
    for j,(dy,k,t,_) in enumerate(H):
        for i in range(K+1):
            e=aa[i%K]; ce=c+(cu-c)*t; R=ra[i%K]*(1-t)*k/.93*.93+t*min(ra.mean(),.062)*k/.66*.8; p=np.array([ce[0]+R*np.cos(e),h[i%K]*(1-t)+t*ta[i%K]+dy,ce[1]+R*np.sin(e)]); n=np.array([np.cos(e),0,np.sin(e)]); wt=np.zeros(len(m.kad))
            if j<2: wt=W0[gv[np.argsort(((P[gv]-p)**2).sum(1))[:4]]].mean(0)
            else: a=min(1,(j-1)/2.); wt[nk]=(1-a)/len(nk); wt[hd]=a
            o4=np.argsort(-wt)[:4]; w4=np.zeros_like(wt); w4[o4]=wt[o4]/wt[o4].sum(); M=np.einsum('k,kij->ij',w4,T0); A=np.linalg.inv(M[:,:3]); V.append(A@(p-M[:,3])); q=A@n; N.append(q/np.linalg.norm(q)); W.append(w4); f=abs((i/K*2)%2-1); U.append([(x0+4+f*(S-9))/w,(y0+4+j/(len(H)-1)*(S-9))/hh])
    F=[]; L=K+1
    for j in range(len(H)-1):
        for i in range(K): p,q,r_,s_=j*L+i,j*L+i+1,(j+1)*L+i+1,(j+1)*L+i; F+=[(p,q,r_),(p,r_,s_)]
    V,N,W,U,F=map(np.array,(V,N,W,U,F)); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F[:,::-1] if (g*N[F].sum(1)).sum()<0 else F; return dict(V=V,N=N,W=W,U=U,F=F)
if __name__=='__main__':
    import delik_yama as DY
    R=[]; cik=next((a[8:] for a in sys.argv if a.startswith('--cikti=')),None); dk='D:/oyun_gecici/KADRO/dok'
    for ad in [a for a in sys.argv[1:] if a[:2]!='--']:
        m=PB.yukle(dk,ad); s,P,b=sec(m); T=None
        if '--tup' in sys.argv: T=tup(m,P,b,s)
        print(ad,'secilen',s.sum()); q=copy.copy(m); q.ix=m.ix[~s]; q=DY.ekle_m(q,T) if T else q; q.tex=m.tex; g=copy.copy(m); g.ix=m.ix[b&~s]
        for y,x in ((180,-.03),(120,.02),(-120,.02),(20,0)):
            for z,Pz in ((m,P),(q,PB.poz(q,q.T[0])[0])): R.append(PB.ciz(z,Pz,PB.bakis(y,12),0,(x,np.percentile(P[:,1],99.9)-.30),.15,300)[0])
        if '--yaz' in sys.argv: glb_cikar(ad,ilk_yer(ad,m)[m.ix[s]]); T and (DY.doku_yaz(m),DY.glb_ekle(ad,m.kad,[T]))
    if cik: k=8; Image.fromarray(np.concatenate([np.concatenate(R[i:i+k],1) for i in range(0,len(R),k)],0)).save(cik,quality=88)
