# mansetbak.py cikti model... : L/R el bileği çevresi 4 yönden, dokulu (T-poz, yumuşak ışıksız)
import sys,json,struct,io,math
import numpy as np
from PIL import Image,ImageDraw
R='/home/user/nothistorygame/assets/models/g/kadro/'
def oku(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
        dt={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0); sz=np.dtype(dt).itemsize*c
        if st and st!=sz: return np.stack([np.frombuffer(B,dt,c,o+k*st) for k in range(a['count'])])
        return np.frombuffer(B,dt,c*a['count'],o).reshape(a['count'],c)
    return j,acc,B
def tex(j,B,mi):
    t=j['materials'][mi]['pbrMetallicRoughness']['baseColorTexture']['index']; im=j['images'][j['textures'][t]['source']]; bv=j['bufferViews'][im['bufferView']]; o=bv.get('byteOffset',0)
    return np.asarray(Image.open(io.BytesIO(B[o:o+bv['byteLength']])).convert('RGB'))
def ciz(ad,G=300,kap=0.055):
    j,acc,B=oku(R+ad+'.glb'); sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
    ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); P={n:np.linalg.inv(ibm[k])[:3,3] for k,n in enumerate(nm)}
    out=Image.new('RGB',(G*8,G))
    ps=[p for n in N if 'mesh' in n and 'skin' in n for p in j['meshes'][n['mesh']]['primitives']]
    boy=max(np.ptp(acc(p['attributes']['POSITION'])[:,1]) for p in ps)
    for yi,y in enumerate('LR'):
        H=P[y+'_Hand']; A=P[y+'_Forearm']; ax=(H-A)/np.linalg.norm(H-A); c=H-ax*0.01*boy
        u0=np.cross(ax,[0,1,0]);u0/=np.linalg.norm(u0); v0=np.cross(ax,u0)
        for k in range(4):
            a=k*math.pi/2; goz=u0*math.cos(a)+v0*math.sin(a); sag=np.cross(goz,ax)
            zb=np.full((G,G),-9.);im=np.zeros((G,G,3))+90
            for p in ps:
                V=acc(p['attributes']['POSITION']).astype(float);UV=acc(p['attributes']['TEXCOORD_0']).astype(float);F=acc(p['indices']).reshape(-1,3);T=tex(j,B,p['material']); h,w=T.shape[:2]
                q=V-c; X=np.stack([q@ax,q@sag,q@goz],1)/boy; s=(np.abs(X[F][:,:,0]).min(1)<kap)&(np.abs(X[F][:,:,1]).min(1)<kap)&(np.abs(X[F][:,:,2]).min(1)<kap*1.5)
                for f in F[s]:
                    t=X[f]; px=(t[:,0]/kap*.5+.5)*G; py=(t[:,1]/kap*.5+.5)*G
                    x0,x1=max(0,int(px.min())),min(G-1,int(px.max())+1); y0,y1=max(0,int(py.min())),min(G-1,int(py.max())+1)
                    if x1<=x0 or y1<=y0: continue
                    d=(py[1]-py[2])*(px[0]-px[2])+(px[2]-px[1])*(py[0]-py[2])
                    if abs(d)<1e-9: continue
                    gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
                    l0=((py[1]-py[2])*(gx-px[2])+(px[2]-px[1])*(gy-py[2]))/d; l1=((py[2]-py[0])*(gx-px[2])+(px[0]-px[2])*(gy-py[2]))/d; l2=1-l0-l1
                    z=l0*t[0,2]+l1*t[1,2]+l2*t[2,2]; m=(l0>=0)&(l1>=0)&(l2>=0)&(z>zb[y0:y1+1,x0:x1+1])
                    if not m.any(): continue
                    uv=l0[m][:,None]*UV[f[0]]+l1[m][:,None]*UV[f[1]]+l2[m][:,None]*UV[f[2]]
                    c_=T[np.clip((uv[:,1]%1*h).astype(int),0,h-1),np.clip((uv[:,0]%1*w).astype(int),0,w-1)]
                    im[y0:y1+1,x0:x1+1][m]=c_; zb[y0:y1+1,x0:x1+1][m]=z[m]
            out.paste(Image.fromarray(im.astype(np.uint8)),((yi*4+k)*G,0))
    ImageDraw.Draw(out).text((5,5),ad,fill=(255,255,0)); return out
L=[ciz(a,G=240) for a in sys.argv[2:]]
c=Image.new('RGB',(L[0].width,sum(i.height for i in L))); y=0
for i in L: c.paste(i,(0,y)); y+=i.height
c.save(sys.argv[1])
