import json,struct,sys,io
import numpy as np
from PIL import Image
def yuk(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0) or k*np.dtype(t).itemsize
        r=np.lib.stride_tricks.as_strided(np.frombuffer(bn,np.uint8,offset=o),(a['count'],k*np.dtype(t).itemsize),(st,1)); return np.frombuffer(r.tobytes(),t).reshape(-1,k)
    m=j['meshes'][0]['primitives'][0]
    print([im.get('name') for im in j.get('images',[])], j['materials'][0].get('doubleSided'))
    im=None
    for q in j.get('images',[]):
        v=j['bufferViews'][q['bufferView']]; im=Image.open(io.BytesIO(bn[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGB'); break
    return acc(m['attributes']['POSITION']),acc(m['attributes']['TEXCOORD_0']),acc(m['indices']).reshape(-1,3).astype(int),im
P,U,F,im=yuk(sys.argv[1]); print(im.size if im else None)
A,B,C=P[F[:,0]],P[F[:,1]],P[F[:,2]]
o=np.array([0.4,0,0]); 
W=60;H=80; out=Image.new('RGB',(W*8,H*8)); 
for iy in range(H):
    for iz in range(W):
        y=0.12+0.16*(1-iy/H); z=-0.06+0.12*iz/W
        # ışın -x yönünde: 2B baryantrik (z,y)
        d=(B[:,2]-A[:,2])*(C[:,1]-A[:,1])-(C[:,2]-A[:,2])*(B[:,1]-A[:,1])
        with np.errstate(all='ignore'):
            u=((z-A[:,2])*(C[:,1]-A[:,1])-(C[:,2]-A[:,2])*(y-A[:,1]))/d; v=((B[:,2]-A[:,2])*(y-A[:,1])-(z-A[:,2])*(B[:,1]-A[:,1]))/d
        ok=np.where((u>=0)&(v>=0)&(u+v<=1)&(np.abs(d)>1e-12))[0]
        if len(ok)==0: c=(255,0,255)
        else:
            x=A[ok,0]+u[ok]*(B[ok,0]-A[ok,0])+v[ok]*(C[ok,0]-A[ok,0])
            # ön yüz: normal x > 0
            n=np.cross(B[ok]-A[ok],C[ok]-A[ok])[:,0]
            i=ok[np.argmax(x)]; k=np.argmax(x); t=U[F[i,0]]+u[i]*(U[F[i,1]]-U[F[i,0]])+v[i]*(U[F[i,2]]-U[F[i,0]])
            c=im.getpixel((int(t[0]%1*im.size[0]),int(t[1]%1*im.size[1])))
            if n[k]<0: c=(0,255,255)
        out.paste(c,(iz*8,iy*8,iz*8+8,iy*8+8))
out.save(sys.argv[2])
