# baslik_yumusat.py [--bastan] [--yaz] [--cikti=<jpg>] [--esik=0.0007] [--tur=2] ad… : koseli duran kavuk/fes/miger siluetini yumusatir. Kafaya bagli, yuz kemiksiz, goz hizasindan yukaridaki ucgenlerin YALNIZ egri kenarlari ikiye bolunur;
# Alin, kulak, ense teni secilmez (yuz yama tablolari ucgen yerine bagli: Hasan'in alninda siyah ucgen aciliyordu).
# yeni kose normallerin gosterdigi egriye (PN egrisi) oturur. Var olan koseler, UV ve kemikler degismez; secilen bolgenin sinirindaki kenar bolunmez (yarik acilmaz). Eski GLB D:/oyun_gecici/yedek_gece28/KADRO/ altina.
import sys,os,json,struct,shutil,glob; import numpy as np; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; from PIL import Image
TEN=.11      # ten rengi goz hizasindan bu kadar yukariya dek aranir (--ten=)
KD='C:/oyun/f2r/assets/models/g/kadro/'; YD='D:/oyun_gecici/yedek_gece28/KADRO/'; T={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}; YUZ=('Jaw','Agiz','Kas_','Kapak','Dudak')
def oku(f):
    b=open(f,'rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); bn=bytearray(b[28+L:]); mi=max(range(len(j['meshes'])),key=lambda i:j['accessors'][j['meshes'][i]['primitives'][0]['attributes']['POSITION']]['count']); pr=j['meshes'][mi]['primitives'][0]; assert 'targets' not in pr
    def al(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=np.dtype(T[a['componentType']]); c=C[a['type']]; st=v.get('byteStride') or t.itemsize*c; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(bytes(bn),np.uint8)[(o+st*np.arange(a['count'])[:,None]+np.arange(t.itemsize*c)).ravel()].tobytes(),t,c
    D={k:np.frombuffer((x:=al(i))[0],x[1]).reshape(-1,x[2]).copy() for k,i in pr['attributes'].items()}; x=al(pr['indices']); nd=next(q for q in j['nodes'] if q.get('mesh')==mi); return b,j,bn,pr,D,np.frombuffer(x[0],x[1]).astype(int).reshape(-1,3),[j['nodes'][i]['name'] for i in j['skins'][nd['skin']]['joints']]
def lab(c):
    c=np.asarray(c,float)/255; c=np.where(c>.04045,((c+.055)/1.055)**2.4,c/12.92)@np.array([[.4124,.2126,.0193],[.3576,.7152,.1192],[.1805,.0722,.9505]])/np.array([.9505,1,1.089]); f=np.where(c>.008856,np.cbrt(c),7.787*c+16/116); return np.stack([116*f[...,1]-16,500*(f[...,0]-f[...,1]),200*(f[...,1]-f[...,2])],-1)
def bol(D,I,ad_,esik,goz=None,tex=None):
    P=D['POSITION'].astype(float); N=D['NORMAL'].astype(float); W=D['WEIGHTS_0'].astype(float); J=D['JOINTS_0']; hd=[i for i,x in enumerate(ad_) if x=='Head']; yz=[i for i,x in enumerate(ad_) if any(q in x for q in YUZ)]
    wh=(np.isin(J,hd)*W).sum(1); wy=(np.isin(J,yz)*W).sum(1); kp=[i for i,x in enumerate(ad_) if 'Kapak' in x]; w=(np.isin(J,kp)*W).sum(1)
    if goz is None: goz=P[w>.3,1].mean() if (w>.3).any() else np.percentile(P[wh>.9,1],35)
    s=(wh[I].min(1)>.9)&(wy[I].max(1)<.02)&(P[I][:,:,1].mean(1)>goz+.004)
    if tex is not None:      # ten rengindeki ucgen ve komsusu disarida
        q=np.einsum('kc,ncd->nkd',np.array([[1,1,1],[2,.5,.5],[.5,2,.5],[.5,.5,2]])/3,D['TEXCOORD_0'][I].astype(float)); h,w_=tex.shape[:2]; c=np.median(lab(tex[np.clip((q[...,1]*h).astype(int),0,h-1),np.clip((q[...,0]*w_).astype(int),0,w_-1)]),1); ten=(c[:,1]>7)&(c[:,1]<32)&(c[:,2]>9)&(c[:,2]<42)&(c[:,0]>30)&(P[I][:,:,1].max(1)<goz+TEN); ten|=np.isin(np.unique(np.round(P,5),axis=0,return_inverse=True)[1].ravel()[I],np.unique(np.unique(np.round(P,5),axis=0,return_inverse=True)[1].ravel()[I[ten]])).any(1); s&=~ten
    _,g=np.unique(np.round(P,5),axis=0,return_inverse=True); g=g.ravel(); G=g.max()+1
    # kaynak normal (ayni yerdeki dikis koseleri) ve keskin kose
    n=np.zeros((G,3)); np.add.at(n,g,N); u=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); mn=np.ones(G); np.minimum.at(mn,g,(N*u[g]).sum(1)/np.maximum(np.linalg.norm(N,axis=1),1e-9)); keskin=mn<.86; X=np.zeros((G,3)); X[g]=P
    E=np.sort(g[I[:,[0,1,1,2,2,0]]].reshape(-1,2),1); k=E[:,0]*G+E[:,1]; ky,ii,cc=np.unique(k,return_inverse=True,return_counts=True); ii=ii.ravel(); sc=np.zeros(len(ky),int); np.add.at(sc,ii,np.repeat(s.astype(int),3)); a,b=ky//G,ky%G
    d=-(((X[b]-X[a])*u[a]).sum(1)[:,None]*u[a]+((X[a]-X[b])*u[b]).sum(1)[:,None]*u[b])/8; l=np.linalg.norm(X[a]-X[b],axis=1); dn=np.linalg.norm(d,axis=1); ok=(sc==cc)&(cc>=2)&~keskin[a]&~keskin[b]&((u[a]*u[b]).sum(1)>.25)&(dn>esik)&(dn<.12*l)
    m=ok[ii].reshape(-1,3); m[~s]=False; yeni={}; top=[D[x] for x in D]; ek={x:[] for x in D}; n0=len(P); F=[]
    def orta(i,j_,e):
        q=(min(i,j_),max(i,j_))
        if q in yeni: return yeni[q]
        for x in D:
            A=D[x][i].astype(float); B=D[x][j_].astype(float)
            if x=='POSITION': v=(A+B)/2+d[e]
            elif x=='NORMAL': v=A+B; v=v/max(np.linalg.norm(v),1e-9)
            elif x in('JOINTS_0','WEIGHTS_0'): v=D[x][i if wh[i]>=wh[j_] else j_]
            else: v=(A+B)/2
            ek[x].append(v)
        yeni[q]=n0+len(yeni); return yeni[q]
    ei=ii.reshape(-1,3)
    for t in range(len(I)):
        q=m[t]; i=I[t]
        if not q.any(): F.append(i); continue
        o=[orta(i[z],i[(z+1)%3],ei[t][z]) if q[z] else None for z in range(3)]; c=int(q.sum())
        if c==3: F+=[(i[0],o[0],o[2]),(o[0],i[1],o[1]),(o[2],o[1],i[2]),(o[0],o[1],o[2])]
        elif c==1: z=int(np.where(q)[0][0]); A,B,Cc=i[z],i[(z+1)%3],i[(z+2)%3]; F+=[(A,o[z],Cc),(o[z],B,Cc)]
        else: z=int(np.where(~q)[0][0]); A,B,Cc=i[z],i[(z+1)%3],i[(z+2)%3]; mb,mc=o[(z+1)%3],o[(z+2)%3]; F+=[(A,B,mb),(A,mb,mc),(mb,Cc,mc)]
    if not yeni: return D,I,s.sum(),0
    R={x:np.concatenate([D[x],np.round(np.array(ek[x])).astype(D[x].dtype) if D[x].dtype.kind=='u' else np.array(ek[x]).astype(D[x].dtype)]) for x in D}; return R,np.array(F,int),s.sum(),len(yeni)
def yaz(ad,b,j,bn,pr,D,I):
    f=KD+ad+'.glb'; os.makedirs(YD,exist_ok=True); os.path.exists(YD+ad+'.glb') or shutil.copy2(f,YD+ad+'.glb')
    def koy(ai,A):
        a=j['accessors'][ai]; v=j['bufferViews'][a['bufferView']]; assert a['componentType']!=5123 or np.max(A)<65536
        while len(bn)%4: bn.append(0)
        q=np.ascontiguousarray(A.astype(T[a['componentType']])).tobytes(); y={'buffer':0,'byteOffset':len(bn),'byteLength':len(q)}; 'target' in v and y.update(target=v['target']); j['bufferViews'].append(y); a['bufferView']=len(j['bufferViews'])-1; a['byteOffset']=0; a['count']=len(A); bn.extend(q); return a
    for x,i in pr['attributes'].items():
        a=koy(i,D[x]); 
        if x=='POSITION': a['min']=D[x].min(0).tolist(); a['max']=D[x].max(0).tolist()
    assert len(D['POSITION'])<65536; a=koy(pr['indices'],I.reshape(-1,1)); a.pop('min',None); a.pop('max',None)
    while len(bn)%4: bn.append(0)
    j['buffers'][0]['byteLength']=len(bn); js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode(); js+=b' '*(-len(js)%4); r=b[:8]+struct.pack('<I',28+len(js)+len(bn))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bn))+b'BIN\0'+bytes(bn); open(f+'.y','wb').write(r); os.replace(f+'.y',f)
def ciz(P,N,UV,I,tex,yaw,mer,ol):
    import ortak; y=np.radians(yaw); B=np.array([[np.sin(y),0,np.cos(y)],[0,1,0],[np.cos(y),0,-np.sin(y)]]); B[0]*=-1; B[2]=np.cross(B[0],B[1]); return ortak.cizdoku(P@B.T,I,UV,tex,np.eye(3),((mer@B.T)[0],mer[1]),ol,boy=360,isik=True)[0]
if __name__=='__main__':
    o=dict(x[2:].split('=') for x in sys.argv[1:] if x[:2]=='--' and '=' in x); R=[]
    for ad in [a for a in sys.argv[1:] if a[:2]!='--']:
        TEN=float(o.get('ten',.11)); b,j,bn,pr,D,I,ek=oku((YD if '--bastan' in sys.argv and os.path.exists(YD+ad+'.glb') else KD)+ad+'.glb'); D0,I0=D,I; es=float(o.get('esik',.0005)); gz=float(o['goz']) if 'goz' in o else None; tx=np.asarray(Image.open(sorted(glob.glob(KD+ad+'_Color*.jpg'))[0]).convert('RGB').resize((1024,1024)))
        for t in range(int(o.get('tur',2))): D,I,s,y=bol(D,I,ek,es/(1+t),gz,tx); print(ad,'tur',t+1,'secili',s,'yeni kose',y,'ucgen',len(I0),'->',len(I),flush=True)
        if 'cikti' in o:
            p=D0['POSITION'].astype(float); ust=p[:,1].max(); mr=np.array([np.median(p[p[:,1]>ust-.12,0]),ust-.09,np.median(p[p[:,1]>ust-.12,2])]); r=[]
            for yw in (0,70,150):
                for Z,Q in ((D0,I0),(D,I)): r.append(ciz(Z['POSITION'].astype(float),None,Z['TEXCOORD_0'].astype(float),Q,tx,yw,mr,.13))
            R.append(np.concatenate(r,1))
        if '--yaz' in sys.argv: yaz(ad,b,j,bn,pr,D,I)
    if R: Image.fromarray(np.concatenate(R,0).astype(np.uint8)).save(o['cikti'],quality=90)
