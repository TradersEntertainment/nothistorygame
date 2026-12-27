"""kisi_atlas.py : ORTAK PARCA. Kadro kisisinin dokusunu bastan dizer: her ucgene istenen yogunluk (px/m), bas derisi TEK ada, gizli yuzler kucuk.
Kullanim (betikten):  A=Atlas(m, yog, tek=[ucgen maskeleri], W=2048, H=4096); A.uv (kose basina yeni uv), A.harita() -> piksel basina yer/normal/eski uv/ucgen
  m    : tools/yuz/ortak.yukle(...) sozlugu        yog : ucgen basina px/m        tek : bastan acilacak ada maskeleri (arkadan dikisli)
Kose sirasi bozulmaz: yeni dikis icin cogaltilan koseler SONA eklenir (glb'deki ek dizinler gecerli kalir). yaz_glb() butun kose verisini tasir."""
import sys,os; sys.path.insert(0,'C:/oyun/ot/tools/yuz'); sys.path.insert(0,'C:/oyun/ot/tools/model')
import numpy as np, io, json, hashlib
from ortak import yukle,doku,kaynat,agirlik,cizdoku
from glb import oku,acc,ekle,yaz
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.signal import fftconvolve
from scipy import ndimage as ND
METRE=1.8       # model boyu 1 birim ~ 1,8 m

def gorunen(P,I,yon=None,B=1100,az=16):
    """ucgenin disaridan gorundugu piksel sayisi (cok yonden)"""
    s=np.zeros(len(I)); c=np.array([(P.min(0)+P.max(0))/2]); 
    for el in (yon or (-25,0,35)):
        for a in np.arange(az)*360/az:
            t,e=np.radians(a),np.radians(el); f=np.array([np.cos(t)*np.cos(e),np.sin(e),np.sin(t)*np.cos(e)]); r=np.array([np.sin(t),0,-np.cos(t)]); u=np.cross(f,r); u*=np.sign(u[1]); R=np.array([r,u,f])
            tid=cizdoku(P-c,I,np.zeros((len(P),2)),np.zeros((2,2,3)),R,(0,0),.56,B,isik=False)[1]; k=np.bincount(tid[tid>=0],minlength=len(I)); s=np.maximum(s,k)
    return s

def _yol(Q,J,agir):
    """acik boru: iki en buyuk sinir halkasi arasinda en ucuz kenar yolu (dikis). agir(orta nokta) -> bedel carpani"""
    from scipy.sparse.csgraph import dijkstra
    e=np.sort(np.concatenate([J[:,[0,1]],J[:,[1,2]],J[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); sn=u[c==1]; n=len(Q)
    et=connected_components(coo_matrix((np.ones(len(sn)),(sn[:,0],sn[:,1])),(n,n)),directed=False)[1]; h=[np.unique(sn[et[sn[:,0]]==x]) for x in np.unique(et[sn[:,0]])]; h.sort(key=lambda x:-np.ptp(Q[x],axis=0).sum()); kesik=set()
    w=np.linalg.norm(Q[u[:,0]]-Q[u[:,1]],axis=1)*agir((Q[u[:,0]]+Q[u[:,1]])/2); G=coo_matrix((np.r_[w,w],(np.r_[u[:,0],u[:,1]],np.r_[u[:,1],u[:,0]])),(n,n)).tocsr()
    d,pr,_=dijkstra(G,indices=h[0],return_predecessors=True,min_only=True)
    for g in h[1:]:
        k=g[np.argmin(d[g])]
        while pr[k]>=0: kesik.add((min(k,pr[k]),max(k,pr[k]))); k=pr[k]
    return kesik

def kapanma(P,I,N,isin=96,uz=.12,kay=.0012,tohum=3):
    """kose basina ortam kapanmasi (1 acik, 0 kapali): kosinuslu isin, BVH"""
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    b=BVHTree.FromPolygons(P.tolist(),I.tolist()); k=kaynat(np.c_[P,N*.01],1e-4); n=k.max()+1; ilk=np.zeros(n,int); ilk[k]=np.arange(len(k)); r=np.random.default_rng(tohum); u,v=(np.arange(isin)+.5)/isin,(np.arange(isin)*.61803)%1
    y=np.c_[np.sqrt(u)*np.cos(2*np.pi*v),np.sqrt(u)*np.sin(2*np.pi*v),np.sqrt(1-u)]; A=np.zeros(n)
    for i in range(n):
        p,q=P[ilk[i]],N[ilk[i]]; t=np.cross(q,[0,1,0] if abs(q[1])<.9 else [1,0,0]); t/=np.linalg.norm(t)+1e-9; w=np.cross(q,t); D=y[:,:1]*t+y[:,1:2]*w+y[:,2:]*q; o=Vector(p+q*kay); s=0
        for d in D:
            h=b.ray_cast(o,Vector(d),uz)
            if h[0] is not None: s+=1-(h[3]/uz)**.7
        A[i]=1-s/isin
    return A[k]

def tek_ada(P,I,sec,agir=None):
    """sec ucgenlerini tek adada acar (Blender, en az gerilme); dikis en ucuz yoldan (agir: orta nokta -> bedel; varsayilan arkadan)"""
    import bpy,bmesh
    k=kaynat(P,1e-5); J=k[I[sec]]; ky,ter=np.unique(J,return_inverse=True); J2=ter.reshape(-1,3); ilk=np.zeros(k.max()+1,int); ilk[k]=np.arange(len(k)); Q=P[ilk[ky]]
    kes=_yol(Q,J2,agir or (lambda c:1+400*np.clip(c[:,0]+.02,0,1)+60*abs(c[:,2])/.05))
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('a'); me.from_pydata(Q.tolist(),[],J2.tolist()); me.update(); o=bpy.data.objects.new('a',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    me.uv_layers.new(name='u'); bpy.ops.object.mode_set(mode='EDIT'); bm=bmesh.from_edit_mesh(me); bm.edges.ensure_lookup_table(); n=0
    for e in bm.edges:
        a,b=e.verts[0].index,e.verts[1].index; e.seam=(min(a,b),max(a,b)) in kes; n+=e.seam
    for f in bm.faces: f.select=True
    bmesh.update_edit_mesh(me); r=bpy.ops.uv.unwrap(method='MINIMUM_STRETCH',margin=0.0,no_flip=True,iterations=80); bpy.ops.object.mode_set(mode='OBJECT'); print('tek ada',len(J2),'dikis',n,r)
    u=np.zeros(len(me.loops)*2); me.uv_layers['u'].data.foreach_get('uv',u); return u.reshape(-1,3,2)

class Atlas:
    def __init__(s,m,yog,tek=(),W=2048,H=4096,pay=3,kes=None):
        s.m=m; s.W,s.H=W,H; P,I,UV=m['P'],m['I'],m['UV']; s.P,s.I=P,I; T=UV[I].copy()*2048.     # kose uv (ucgen,3,2) piksel
        grup=np.zeros(len(I),int); q=np.unique(np.round(yog,1),return_inverse=True)[1]; grup=q+1
        kt=s.gerik(P,I,T,grup)&~np.any(tek,0) if len(tek) else s.gerik(P,I,T,grup); s.duzelen=int(kt.sum())
        if kt.any(): T,grup=s.yeniden(P,I,T,grup,kt)
        for n,t in enumerate(tek): T[t]=tek_ada(P,I,np.nonzero(t)[0],kes[n] if kes else None)*1000; grup[t]=1000+n
        # adalar: kenari (dizin + uv ayni) ve grubu ayni ucgenler
        K=np.round(T*8).astype(np.int64); kw=kaynat(P,1e-5)[I]; anah={}
        a,b=[],[]
        for e in ((0,1),(1,2),(2,0)):
            pass
        kk=np.concatenate([np.concatenate([kw[:,[i,j]],K[:,i],K[:,j],grup[:,None]],1) if 1 else 0 for i,j in ((0,1),(1,2),(2,0))]); ter=np.concatenate([np.concatenate([kw[:,[j,i]],K[:,j],K[:,i],grup[:,None]],1) for i,j in ((0,1),(1,2),(2,0))])
        kk=np.where((kk[:,0]<kk[:,1])[:,None],kk,ter); _,no=np.unique(kk,axis=0,return_inverse=True); no=no.ravel(); t=np.tile(np.arange(len(I)),3); o=np.argsort(no); es=no[o][1:]==no[o][:-1]; a,b=t[o][:-1][es],t[o][1:][es]
        s.ada=connected_components(coo_matrix((np.ones(len(a)),(a,b)),(len(I),len(I))),directed=False)[1]; n=s.ada.max()+1
        e1,e2=P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]; A3=np.linalg.norm(np.cross(e1,e2),axis=1)/2*METRE**2; d1,d2=T[:,1]-T[:,0],T[:,2]-T[:,0]; A2=abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0])/2
        S3=np.bincount(s.ada,A3,n); S2=np.bincount(s.ada,A2,n); hd=np.bincount(s.ada,A3*yog,n)/np.maximum(S3,1e-12); olc=np.where(S2>1e-6,hd*np.sqrt(S3/np.maximum(S2,1e-9)),1)
        k=1.0
        while True:
            Y=s._diz(T,olc*k,W,H,pay)
            if Y is not None: break
            k*=.965
        s.k=k; s.uv=Y/[W,H]; s.T=Y; print('atlas: ada',n,'olcek %.3f'%k,'doluluk %.2f'%((A3*(hd[s.ada]*k)**2).sum()/(W*H)))
    def gerik(s,P,I,T,grup,esik=.42):
        """eski uv'si bir yonde ezilmis ucgenler (desen orada leke olur): en kucuk olcek < esik x ayni gruptaki ortanca olcek"""
        e1,e2=(P[I[:,1]]-P[I[:,0]])*METRE,(P[I[:,2]]-P[I[:,0]])*METRE; x=e1/np.maximum(np.linalg.norm(e1,axis=1,keepdims=True),1e-9); n=np.cross(e1,e2); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-15; y=np.cross(n,x)
        M=np.stack([np.stack([(e1*x).sum(1),(e2*x).sum(1)],-1),np.stack([(e1*y).sum(1),(e2*y).sum(1)],-1)],1); D=np.stack([T[:,1]-T[:,0],T[:,2]-T[:,0]],-1); ok=abs(np.linalg.det(M))>1e-10; J=np.zeros_like(D); J[ok]=D[ok]@np.linalg.inv(M[ok]); s.sv=sv=np.linalg.svd(J,compute_uv=False); al=np.linalg.norm(np.cross(e1,e2),axis=1); k=sv[:,1]<esik*np.median(sv[:,0][ok]); return k&ok&(al>1e-7)
    def yeniden(s,P,I,T,grup,kt,aci=.72):
        """kt ucgenleri, birbirine bitisik ve benzer yone bakan obekler halinde duz izdusumle yeniden acilir"""
        T=T.copy(); grup=grup.copy(); J=kaynat(P,1e-5)[I]; e=np.sort(np.concatenate([J[:,[0,1]],J[:,[1,2]],J[:,[2,0]]]),1); t=np.tile(np.arange(len(I)),3); o=np.lexsort((e[:,1],e[:,0])); e,t=e[o],t[o]; es=(e[1:]==e[:-1]).all(1); kom=[[] for _ in I]
        for a,b in zip(t[:-1][es],t[1:][es]): kom[a].append(b); kom[b].append(a)
        n=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); al=np.linalg.norm(n,axis=1); n/=al[:,None]+1e-15; bos=kt.copy(); no=0
        for q in np.argsort(-al*kt):
            if not bos[q]: continue
            ob=[q]; bos[q]=False; i=0; N=n[q].copy()
            while i<len(ob):
                for b in kom[ob[i]]:
                    if bos[b] and grup[b]==grup[q] and n[b]@N/np.linalg.norm(N)>aci: bos[b]=False; ob.append(b); N+=n[b]*al[b]/al[q]
                i+=1
            N/=np.linalg.norm(N); u=np.cross([0,1,0] if abs(N[1])<.9 else [1,0,0],N); u/=np.linalg.norm(u); v=np.cross(N,u); p=P[I[ob]]*METRE*1000; no+=1; T[ob]=np.stack([p@u,-(p@v)],-1)+[5000.*(no%997+2),5000.*(no//997+2)]
        print('yeniden acilan ucgen',int(kt.sum()),'obek',no); return T,grup
    def _diz(s,T,olc,W,H,pay,HC=8):
        n=len(olc); sira=np.argsort(s.ada,kind='stable'); sn=np.searchsorted(s.ada[sira],np.arange(n+1)); gw,gh=W//HC,H//HC; occ=np.zeros((gh,gw),'f4'); Y=np.zeros_like(T); L=[]
        for i in range(n):
            t=sira[sn[i]:sn[i+1]]; u=T[t]*olc[i]; lo=u.reshape(-1,2).min(0); u=u-lo; b=u.reshape(-1,2).max(0); L.append((float((b[0]+pay*2)*(b[1]+pay*2)),i,t,u,b))
        if sum(x[0] for x in L)>W*H*1.6: return None
        occ[0,:]=0; ilk=True
        for al,i,t,u,b in sorted(L,key=lambda x:-x[0]):
            en=None
            for don in (0,1):
                v=u if not don else np.stack([b[1]-u[...,1],u[...,0]],-1); bb=b if not don else b[::-1]; mw,mh=int(np.ceil((bb[0]+2*pay)/HC))+1,int(np.ceil((bb[1]+2*pay)/HC))+1
                if mw>gw or mh>gh: continue
                M=np.zeros((mh,mw),bool); q=(v+pay)/HC
                for a_,b_,c_ in q:
                    x0,x1=int(min(a_[0],b_[0],c_[0])),int(max(a_[0],b_[0],c_[0])); y0,y1=int(min(a_[1],b_[1],c_[1])),int(max(a_[1],b_[1],c_[1]))
                    if x1-x0<2 and y1-y0<2: M[y0:y1+1,x0:x1+1]=True; continue
                    gx,gy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); de=(b_[0]-a_[0])*(c_[1]-a_[1])-(b_[1]-a_[1])*(c_[0]-a_[0]); sg=np.sign(de) or 1; ic=np.ones(gx.shape,bool)
                    for p,r in ((a_,b_),(b_,c_),(c_,a_)): ic&=((r[0]-p[0])*(gy-p[1])-(r[1]-p[1])*(gx-p[0]))*sg/max(np.hypot(*(r-p)),1e-9)>-.75
                    M[y0:y1+1,x0:x1+1]|=ic
                pd=int(np.ceil(pay/HC)); M=ND.binary_dilation(M,iterations=pd) if pd else M
                f=fftconvolve(occ,M[::-1,::-1].astype('f4'),mode='valid')<.5; ys,xs=np.nonzero(f)
                if not len(ys): continue
                j=np.argmin(ys*1.0+xs*.05); pu=ys[j]+mh+xs[j]*.01
                if en is None or pu<en[0]: en=(pu,ys[j],xs[j],M,v)
            if en is None: return None
            _,y,x,M,v=en; occ[y:y+M.shape[0],x:x+M.shape[1]]=np.maximum(occ[y:y+M.shape[0],x:x+M.shape[1]],M); Y[t]=v+pay+[x*HC,y*HC]
        return Y
    def harita(s,ss=1,pay=6,sec=None,kutu=None):
        """piksel basina: ucgen no (-1 bos), agirlik; ss: ust ornekleme. pay: ada disina tasma. sec: yalniz bu ucgenler; kutu: (x0,y0,x1,y1) atlas pikseli"""
        x_,y_,X_,Y_=kutu or (0,0,s.W,s.H); W,H=(X_-x_)*ss,(Y_-y_)*ss; T=(s.T-[x_,y_])*ss; tid=np.full((H,W),-1,np.int32); bar=np.zeros((H,W,3),'f4'); uz=np.full((H,W),-1e9,'f4'); pay*=ss
        for t in (range(len(T)) if sec is None else np.nonzero(sec)[0]):
            a,b,c=T[t]; de=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
            if abs(de)<1e-7: continue
            x0,x1=int(max(0,min(a[0],b[0],c[0])-pay)),int(min(W-1,max(a[0],b[0],c[0])+pay)); y0,y1=int(max(0,min(a[1],b[1],c[1])-pay)),int(min(H-1,max(a[1],b[1],c[1])+pay))
            if x1<x0 or y1<y0: continue
            gx=np.arange(x0,x1+1)[None]+.5; gy=np.arange(y0,y1+1)[:,None]+.5; w1=((gx-a[0])*(c[1]-a[1])-(gy-a[1])*(c[0]-a[0]))/de; w2=((b[0]-a[0])*(gy-a[1])-(b[1]-a[1])*(gx-a[0]))/de; w0=1-w1-w2; d=abs(de)
            u=np.minimum(np.minimum(np.minimum(w0*d/np.hypot(*(c-b)),w1*d/np.hypot(*(a-c))),w2*d/np.hypot(*(b-a))),0); z=uz[y0:y1+1,x0:x1+1]; y=(u>-pay)&(u>z)
            if y.any(): z[y]=u[y]; tid[y0:y1+1,x0:x1+1][y]=t; bar[y0:y1+1,x0:x1+1][y]=np.stack([w0,w1,w2],-1)[y]
        return tid,bar,uz>-.75
    def yaz_glb(s,yol,P2,N2,im,uv1_kara=None,kalite=93,C2=None):
        """yeni uv/yer/normal/doku ile glb yazar. im: PIL (W x H)"""
        m=s.m; j,b=oku(m['yol']); pr=j['meshes'][0]['primitives'][0]; at=pr['attributes']; I=s.I; n=len(s.P); uv=s.uv
        k=np.round(uv*[s.W*16,s.H*16]).astype(np.int64); kay={}; yeni=I.copy(); src=list(range(n)); UV=np.zeros((n,2)); dolu=np.zeros(n,bool)
        for t in range(len(I)):
            for c in range(3):
                v=I[t,c]; key=(v,k[t,c,0],k[t,c,1])
                if key in kay: yeni[t,c]=kay[key]; continue
                if not dolu[v]: dolu[v]=True; kay[key]=v; UV[v]=uv[t,c]
                else: kay[key]=len(src); yeni[t,c]=len(src); src.append(v); UV=np.vstack([UV,uv[t,c]]) if 0 else UV; s._ek=getattr(s,'_ek',[]); s._ek.append(uv[t,c])
        UV=np.vstack([UV]+([np.array(s._ek)] if getattr(s,'_ek',None) else [])); s._ek=[]; src=np.array(src)
        ver={}
        for ad,i in at.items():
            x=j['accessors'][i]; v=acc(j,b,i)[src]
            if ad=='POSITION': v=P2[src].astype('f4')
            if ad=='NORMAL': v=N2[src].astype('f4')
            if ad=='TEXCOORD_0': v=UV.astype('f4')
            if ad=='COLOR_0' and C2 is not None: v=(C2[src]*255).round().astype(v.dtype) if v.dtype==np.uint8 else C2[src].astype(v.dtype)
            if ad=='TEXCOORD_1':
                u0=acc(j,b,at['TEXCOORD_0'])[src]; fark=np.abs(v-u0).max(1)>1e-6; v=np.where(fark[:,None],np.array(uv1_kara if uv1_kara is not None else [0,0]),UV).astype('f4')
            ver[ad]=(v,x['type'],x['componentType'],x.get('normalized'))
        ct=5125 if len(src)>65535 else 5123; ver['_I']=(yeni.reshape(-1,1),'SCALAR',ct,None); q=io.BytesIO(); im.save(q,'JPEG',quality=kalite,subsampling=0); q=q.getvalue()
        # bastan kur: eski yuzey verileri ve resim atilir, animasyon/deri dizinleri tasinir
        at_=set(at.values())|{pr['indices']}; imv=j['images'][0]['bufferView']; B=bytearray(); BV=[]; AC=[]; hrt={}
        for i,x in enumerate(j['accessors']):
            if i in at_: continue
            v=j['bufferViews'][x['bufferView']]; o=v.get('byteOffset',0); d=bytes(b[o:o+v['byteLength']])
            while len(B)%4: B.append(0)
            nv={kk:vv for kk,vv in v.items() if kk!='byteOffset'}; nv['byteOffset']=len(B); B+=d; BV.append(nv); y=dict(x); y['bufferView']=len(BV)-1; hrt[i]=len(AC); AC.append(y)
        for an in j['animations']:
            for sm in an['samplers']: sm['input']=hrt[sm['input']]; sm['output']=hrt[sm['output']]
        for sk in j['skins']: sk['inverseBindMatrices']=hrt[sk['inverseBindMatrices']]
        J=dict(j); J['bufferViews'],J['accessors']=BV,AC
        for ad,(v,tp,ctt,nr) in ver.items():
            i=ekle(J,B,v,tp,ctt,34963 if ad=='_I' else 34962)
            if nr: J['accessors'][i]['normalized']=True
            if ad=='_I': pr['indices']=i
            else: at[ad]=i
        while len(B)%4: B.append(0)
        BV.append({'buffer':0,'byteOffset':len(B),'byteLength':len(q)}); J['images'][0]['bufferView']=len(BV)-1; B+=q; J['buffers']=[{'byteLength':len(B)}]; yaz(yol,J,B); open(yol[:-4]+'_Color.jpg','wb').write(q); print('yazildi',yol,'kose',len(src),'(once',n,') bayt',os.path.getsize(yol)); return src,yeni
