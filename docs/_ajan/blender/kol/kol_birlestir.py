# Tolga'nin ceketli kolunun eli + iskeleti, kaftanin yeni. kullanim: kol_birlestir.py el.glb yen.glb cikti.glb
import json,struct,sys,io,numpy as np
from PIL import Image
CT={5126:('<f4',4),5123:('<u2',2),5125:('<u4',4),5121:('u1',1)};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def oku(p):
    b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),b[20+n+8:]
def acc(g,b,i):
    a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];t,s=CT[a['componentType']];c=NC[a['type']];o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',s*c)
    return np.array([np.frombuffer(b,t,c,o+k*st) for k in range(a['count'])]) if st!=s*c else np.frombuffer(b,t,c*a['count'],o).reshape(-1,c).copy()
def agac(g,b):
    p=g['meshes'][0]['primitives'][0];A=p['attributes'];r={k:acc(g,b,A[k]) for k in A if k in('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0','JOINTS_1','WEIGHTS_1')};r['I']=acc(g,b,p['indices']).reshape(-1,3).astype(np.int64)
    v=g['bufferViews'][g['images'][0]['bufferView']];o=v.get('byteOffset',0);r['img']=b[o:o+v['byteLength']];r['mime']=g['images'][0]['mimeType']
    im=np.asarray(Image.open(io.BytesIO(r['img'])).convert('RGB'))/255.;h,w=im.shape[:2];u=r['TEXCOORD_0']%1.0
    r['C']=im[(u[:,1]*h).astype(int).clip(0,h-1),(u[:,0]*w).astype(int).clip(0,w-1)];return r
ge,be=oku(sys.argv[1]);gy,by=oku(sys.argv[2]);print('uzanti',ge.get('extensionsUsed'),gy.get('extensionsUsed'),[k for k in ge['meshes'][0]['primitives'][0]['attributes']])
E=agac(ge,be);Y=agac(gy,by)
def ten(c): return (c[:,0]>0.22)&(c[:,0]-c[:,2]>0.10)
# kaftan yeninin on kenari: ten olmayan (koyu ceket manseti) koseler
z=Y['POSITION'][:,2];koyu=(~ten(Y['C']))&(Y['C'].max(1)<0.2)&(z>0.02)&(z<0.12)
kz=np.percentile(z[koyu],1);ez=E['POSITION'][:,2];ek=(E['C'].max(1)<0.2)&(ez>-0.05)&(ez<0.05);tz=np.percentile(ez[ek],1)
print('manset on kenari: kaftan %.4f ceket %.4f'%(kz,tz))
def tut(M,s):
    I=M['I'][s[M['I']].all(1)];u=np.unique(I);m=-np.ones(len(s),int);m[u]=np.arange(len(u));R={k:M[k][u] for k in M if k not in('I','img','mime')};R['I']=m[I];return R
H=tut(E,ez<0.014)
# ceket mansetinin dugmesi beyaz astarin dibinde ten lekesi gibi duruyordu: o ucgenler duz koyu noktaya baglanir
iE=np.asarray(Image.open(io.BytesIO(E['img'])).convert('RGB'))/255.;hE,wE=iE.shape[:2];TH=H['TEXCOORD_0'][H['I']];oH=H['POSITION'][H['I']].mean(1);kH=np.zeros(len(TH),bool)
for w in [(1,0,0),(0,1,0),(0,0,1),(.33,.33,.34),(.5,.5,0),(0,.5,.5),(.5,0,.5)]:
    u=np.einsum('ijk,j->ik',TH,np.array(w))%1.0;q=iE[(u[:,1]*hE).astype(int).clip(0,hE-1),(u[:,0]*wE).astype(int).clip(0,wE-1)];kH|=(q[:,0]-q[:,2]>0.045)
rH=np.hypot(oH[:,0]+0.008,oH[:,1]+0.01);kH&=(oH[:,2]>-0.012)&(rH>0.0385);kH|=(oH[:,2]>0.002)&(rH>0.034);nt=np.where((H['C'].max(1)<0.14)&(np.ptp(H['C'],axis=1)<0.02))[0][0]
yi=H['I'][kH].reshape(-1);n0=len(H['POSITION']);uv0=H['TEXCOORD_0'][nt].copy()
for k in list(H):
    if k!='I': H[k]=np.concatenate([H[k],H[k][yi]])
H['TEXCOORD_0'][n0:]=uv0;H['I'][kH]=n0+np.arange(len(yi)).reshape(-1,3);print('ceket mansetinde lekeli ucgen',kH.sum())
S=tut(Y,(z>kz-0.004)&~(ten(Y['C'])&(z<kz+0.024)))
# manset dokusundaki ten lekeleri: ucgenin orneklenen renklerinden biri kahveye calarsa ucgen duz koyu noktaya baglanir
im=np.asarray(Image.open(io.BytesIO(Y['img'])).convert('RGB'))/255.;ih,iw=im.shape[:2]
T3=S['TEXCOORD_0'][S['I']];z3=S['POSITION'][S['I'],2];kotu=np.zeros(len(T3),bool)
for w in [(1,0,0),(0,1,0),(0,0,1),(.33,.33,.34),(.5,.5,0),(0,.5,.5),(.5,0,.5),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6)]:
    u=np.einsum('ijk,j->ik',T3,np.array(w))%1.0;q=im[(u[:,1]*ih).astype(int).clip(0,ih-1),(u[:,0]*iw).astype(int).clip(0,iw-1)];kotu|=(q[:,0]-q[:,2]>0.05)
bant=(S['C'].min(1)>0.45)&(S['POSITION'][:,2]<kz+0.08);bz=np.percentile(S['POSITION'][bant,2],2);print('beyaz bant z=%.4f (mansetten %.4f)'%(bz,bz-kz))
PS=S['POSITION'];om=PS[bant].mean(0);ac_=lambda q:((np.arctan2(q[...,1]-om[1],q[...,0]-om[0])+np.pi)/(2*np.pi)*32).astype(int)%32
bb=np.array([np.percentile(PS[bant&(ac_(PS)==i),2],8) if (bant&(ac_(PS)==i)).sum()>4 else np.nan for i in range(32)]);bb=np.where(np.isnan(bb),np.nanmedian(bb),bb);print('bant aciya gore',np.round(bb,3).tolist())
or3=PS[S['I']].mean(1);kotu&=or3[:,2]<bb[ac_(or3)]+0.0005;notr=np.where((S['C'].max(1)<0.16)&(np.ptp(S['C'],axis=1)<0.02)&(S['POSITION'][:,2]<bz-0.004))[0][0]
yi=S['I'][kotu].reshape(-1);n0=len(S['POSITION']);uv0=S['TEXCOORD_0'][notr]
for k in list(S):
    if k!='I': S[k]=np.concatenate([S[k],S[k][yi]])
S['TEXCOORD_0'][n0:]=uv0;S['I'][kotu]=n0+np.arange(len(yi)).reshape(-1,3);print('lekeli ucgen',kotu.sum())
o=Y['POSITION'];b=(z>kz)&(z<kz+0.03)&koyu;c=(o[b].min(0)+o[b].max(0))/2;eb=ek&(ez<0.03);d=(E['POSITION'][eb].min(0)+E['POSITION'][eb].max(0))/2
P=S['POSITION'].astype(float);OL=float(sys.argv[4]) if len(sys.argv)>4 else 1.05;dz=tz-kz-0.004
P[:,0]=(P[:,0]-c[0])*OL+d[0];P[:,1]=(P[:,1]-c[1])*OL+d[1];P[:,2]+=dz
son=ez.max();zz=P[:,2];P[:,2]=np.where(zz>0.12,0.12+(zz-0.12)*(son-0.12)/(zz.max()-0.12),zz)
print('kayma',np.round([d[0]-c[0],d[1]-c[1],dz],4),'boy sonu %.3f'%P[:,2].max())
S['POSITION']=P
# agirlik: ceketli kolda z dilimine gore Kol/El payi (bilek bukulunce yen, altindaki mansetle ayni buzulsun)
J=[ge['nodes'][n].get('name') for n in ge['skins'][0]['joints']];ko,el=J.index('Kol'),J.index('El')
pay=np.where(E['JOINTS_0']==ko,E['WEIGHTS_0'],0).sum(1)+np.where(E['JOINTS_1']==ko,E['WEIGHTS_1'],0).sum(1);Z=np.arange(-0.04,0.14,0.005);pr=np.array([pay[(abs(ez-q)<0.006)&ek|(abs(ez-q)<0.006)&(ez>0.05)].mean() if ((abs(ez-q)<0.006)&(ek|(ez>0.05))).any() else np.nan for q in Z])
pr=np.interp(Z,Z[~np.isnan(pr)],pr[~np.isnan(pr)]);print('Kol payi',dict(zip(np.round(Z,3).tolist()[::4],np.round(pr[::4],2).tolist())))
k=np.interp(P[:,2],Z,pr);S['JOINTS_0']=np.zeros((len(P),4),E['JOINTS_0'].dtype);S['JOINTS_0'][:,0]=ko;S['JOINTS_0'][:,1]=el;S['WEIGHTS_0']=np.stack([k,1-k,0*k,0*k],1).astype('<f4');S['JOINTS_1']=0*S['JOINTS_0'];S['WEIGHTS_1']=0*S['WEIGHTS_0']
# yaz
out=bytearray();bv=[];ac=[]
def ekle(a,t,ct,mm=False,hedef=None):
    while len(out)%4: out.append(0)
    a=np.asarray(a,CT[ct][0]);v={'buffer':0,'byteOffset':len(out),'byteLength':a.nbytes}
    if hedef: v['target']=hedef
    bv.append(v);out.extend(a.tobytes());r={'bufferView':len(bv)-1,'componentType':ct,'count':len(a),'type':t}
    if mm: r['min']=a.min(0).tolist();r['max']=a.max(0).tolist()
    ac.append(r);return len(ac)-1
ibm=acc(ge,be,ge['skins'][0]['inverseBindMatrices']);pri=[]
jt=ge['accessors'][ge['meshes'][0]['primitives'][0]['attributes']['JOINTS_0']]['componentType']
for i,M in enumerate((H,S)):
    pri.append({'attributes':{'POSITION':ekle(M['POSITION'],'VEC3',5126,True,34962),'NORMAL':ekle(M['NORMAL'],'VEC3',5126,False,34962),'TEXCOORD_0':ekle(M['TEXCOORD_0'],'VEC2',5126,False,34962),'JOINTS_0':ekle(M['JOINTS_0'],'VEC4',jt,False,34962),'WEIGHTS_0':ekle(M['WEIGHTS_0'],'VEC4',5126,False,34962),'JOINTS_1':ekle(M['JOINTS_1'],'VEC4',jt,False,34962),'WEIGHTS_1':ekle(M['WEIGHTS_1'],'VEC4',5126,False,34962)},'indices':ekle(M['I'].reshape(-1,1),'SCALAR',5125,False,34963),'material':i})
    print(('el','yen')[i],len(M['POSITION']),'kose',len(M['I']),'ucgen')
g=json.loads(json.dumps(ge));g['skins'][0]['inverseBindMatrices']=ekle(ibm,'MAT4',5126);im=[]
for M,ad in((E,'kol_tolga_doku'),(Y,'kol_tolga_kaftan_doku')):
    while len(out)%4: out.append(0)
    bv.append({'buffer':0,'byteOffset':len(out),'byteLength':len(M['img'])});out.extend(M['img']);im.append({'bufferView':len(bv)-1,'mimeType':M['mime'],'name':ad})
while len(out)%4: out.append(0)
g['images']=im;g['textures']=[{'source':0,'sampler':0},{'source':1,'sampler':0}];g['samplers']=g.get('samplers') or [{}]
m0=g['materials'][0];ma=json.loads(json.dumps(m0));ma['name']='kol_tolga_kaftan';ma['pbrMetallicRoughness']['baseColorTexture']={'index':1};m0['pbrMetallicRoughness']['baseColorTexture']={'index':0};g['materials']=[m0,ma]
g['meshes'][0]['primitives']=pri;g['meshes'][0]['name']='kol_tolga_kaftan';g['accessors']=ac;g['bufferViews']=bv;g['buffers']=[{'byteLength':len(out)}]
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4);open(sys.argv[3],'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(out))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(out),b'BIN\0')+bytes(out))
