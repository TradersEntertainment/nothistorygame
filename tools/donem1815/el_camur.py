# EL ÇAMURU MASKESİ: kolun dokusuna (UV) oturan çamur lekesi. Leke, elin duruş (rest) hâlindeki noktalarından hesaplanır; parmak kıvrılınca kaymaz, doku dikişinde kesilmez.
# Kurulum: pisir/env python el_camur.py → C:/oyun/log/kolbak/cikti/el_camur.png (R sağ el, G sol el); ardından Godot -s el_camur_paket.gd → scripts/level/el_camur.res
# Ayarlar: AY (ton denemesi için el_raster önizlemesiyle aynı adlar): film ince örtü, leke sürülme, olc sıklık, boy parmak boyunca uzama, derin parmak arası, avuc
import json,struct,io,os
import numpy as np
from PIL import Image
D='C:/oyun/otr/assets/'; S=1024; CIK='C:/oyun/log/kolbak/cikti/el_camur.png'
AY=dict(olc=3.4,boy=.45,gl=3,film=.24,leke=.66,e0=.42,e1=.60,derin=.45,avuc=.16,lod=2,yen=(-.02,.03),kay=((0,0,0),(.37,.21,.53)))
b=open(D+'models/g/kol/iskeletli/kol_tolga.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
v=j['bufferViews'][j['images'][0]['bufferView']]; o=v.get('byteOffset',0); im=Image.open(io.BytesIO(bn[o:o+v['byteLength']])).convert('RGB')
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}[a['componentType']]; c={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride'); s=np.dtype(t).itemsize*c
    if st and st!=s: return np.stack([np.frombuffer(bn,t,c,o+k*st) for k in range(a['count'])])
    return np.frombuffer(bn,t,c*a['count'],o).reshape(-1,c)
p=j['meshes'][0]['primitives'][0]; P=acc(p['attributes']['POSITION']); N=acc(p['attributes']['NORMAL']); U=acc(p['attributes']['TEXCOORD_0']); F=acc(p['indices']).reshape(-1,3)
# --- her texelin duruş hâlindeki yeri ve yüzü
pos=np.zeros((S,S,3)); nor=np.zeros((S,S,3)); dolu=np.zeros((S,S),bool); X=(U[:,0]%1)*S; Y=(U[:,1]%1)*S
for f in F[P[F][:,:,2].min(1)<.06]:
    x=X[f]; y=Y[f]; ar=(x[1]-x[0])*(y[2]-y[0])-(x[2]-x[0])*(y[1]-y[0])
    if abs(ar)<1e-9 or np.ptp(x)>S/2 or np.ptp(y)>S/2: continue
    x0,x1=int(max(x.min()-1,0)),int(min(x.max()+1,S-1)); y0,y1=int(max(y.min()-1,0)),int(min(y.max()+1,S-1))
    gy,gx=np.mgrid[y0:y1+1,x0:x1+1]; gx=gx+.5; gy=gy+.5
    w1=((gx-x[0])*(y[2]-y[0])-(x[2]-x[0])*(gy-y[0]))/ar; w2=((x[1]-x[0])*(gy-y[0])-(gx-x[0])*(y[1]-y[0]))/ar; w0=1-w1-w2
    m=(w0>=-.02)&(w1>=-.02)&(w2>=-.02); w=np.stack([w0,w1,w2],-1)[m]
    pos[y0:y1+1,x0:x1+1][m]=w@P[f]; nor[y0:y1+1,x0:x1+1][m]=w@N[f]; dolu[y0:y1+1,x0:x1+1]|=m
print('dolu',round(dolu.mean(),3))
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); L=np.array([.3,.59,.11])
def mip(q,l):
    for _ in range(l): q=q.resize((max(1,q.width//2),max(1,q.height//2)),Image.BOX)
    return np.asarray(q.convert('RGB')).astype(float)/255
def tex(T,u,v):
    h,w,_=T.shape; x=(u%1)*w-.5; y=(v%1)*h-.5; x0=np.floor(x).astype(int); y0=np.floor(y).astype(int); a=(x-x0)[:,None]; b=(y-y0)[:,None]
    return (T[y0%h,x0%w]*(1-a)+T[y0%h,(x0+1)%w]*a)*(1-b)+(T[(y0+1)%h,x0%w]*(1-a)+T[(y0+1)%h,(x0+1)%w]*a)*b
G=mip(Image.open(D+'textures/zemin_gurultu.png').convert('RGB'),AY['gl']); q=pos[dolu]; n=nor[dolu]; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); w=np.abs(n)/np.abs(n).sum(1,keepdims=True)
ys,xs=np.where(dolu); d3=lin(tex(mip(im,AY['lod']),(xs+.5)/S,(ys+.5)/S))@L
out=np.zeros((S,S,3)); s=AY['olc']
for k in (0,1):
    r=q*np.array([s,s,s*AY['boy']])+np.array(AY['kay'][k])
    b=tex(G,r[:,0],r[:,2])[:,0]*w[:,1]+tex(G,r[:,0]+.3,r[:,1]+.3)[:,0]*w[:,2]+tex(G,r[:,2]+.6,r[:,1]+.6)[:,0]*w[:,0]
    ten=1-ss(-.02,.005,q[:,2])
    m=AY['film']+AY['leke']*ss(AY['e0'],AY['e1'],b)+AY['avuc']*ss(.2,-.6,n[:,1])+ten*AY['derin']*(1-ss(.07,.21,d3))
    out[dolu,k]=np.clip(m,0,1)*(1-ss(AY['yen'][0],AY['yen'][1],q[:,2]+(b-.5)*.10)); print('el',k,'ortalama',round(out[dolu,k][q[:,2]<-.02].mean(),2))
# boş texeller komşudan yayılır (uzakta küçülen dokuda dikiş çizgisi olmasın)
A=dolu.copy()
for it in range(16):
    ac=np.zeros_like(out); say=np.zeros((S,S,1))
    for dy,dx in ((0,1),(0,-1),(1,0),(-1,0),(1,1),(-1,-1),(1,-1),(-1,1)):
        r=np.roll(A,(dy,dx),(0,1))[...,None]; ac+=np.roll(out,(dy,dx),(0,1))*r; say+=r
    y=(~A)&(say[...,0]>0); out[y]=(ac/np.maximum(say,1))[y]; A|=y
os.makedirs(os.path.dirname(CIK),exist_ok=True); Image.fromarray((out*255+.5).astype(np.uint8)).resize((512,512),Image.BOX).save(CIK); print(CIK)
