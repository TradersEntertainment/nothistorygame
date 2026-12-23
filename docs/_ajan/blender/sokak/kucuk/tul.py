import json,struct,sys,numpy as np
from PIL import Image
def oku(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
    m=j['meshes'][0]['primitives'][0]
    def ac(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; T={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1',5122:'<i2',5120:'i1'}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0); s=np.dtype(T).itemsize*c
        if st and st!=s: return np.stack([np.frombuffer(B,T,c,o+k*st) for k in range(a['count'])]).astype(float)
        r=np.frombuffer(B,T,c*a['count'],o).reshape(-1,c).astype(float)
        if a.get('normalized'): r/= {'<u2':65535,'u1':255,'<i2':32767,'i1':127}[T]
        return r
    print(m['attributes'].keys(), j.get('nodes'))
    return {k:ac(v) for k,v in m['attributes'].items()}, ac(m['indices']).astype(int).reshape(-1,3)
for d in ('/root/is/w/eski/','/root/is/kucuk_g/assets/models/g/mekan_b1/sokak/'):
    A,F=oku(d+'cephe.glb'); V=A['POSITION']; print(V.min(0),V.max(0))
    c=V[F].mean(1); u=A['TEXCOORD_1' if 'TEXCOORD_1' in A else 'TEXCOORD_0'][F].mean(1)
    im=[np.asarray(Image.open(d+f).convert('RGB')).astype(float) for f in ('is_cephe_1_a.webp','is_cephe_1_b.webp','cephe_renk.webp')]
    sel=(np.abs(c[:,0]+2.9)<0.45)&(c[:,1]>4.6)&(c[:,1]<6.1)&(c[:,2]>-0.75)&(c[:,2]<-0.2)
    print(sel.sum(), np.unique(np.round(c[sel,2],2)))
    s=np.where(sel)[0]; s=s[np.argsort(c[s,0])]
    for i in s[:70:2]:
        q=[I[int((u[i,1]%1)*I.shape[0])%I.shape[0],int((u[i,0]%1)*I.shape[1])%I.shape[1]].astype(int).tolist() for I in im]
        print(np.round(c[i],3),q)
