import json,struct,sys
import numpy as np
def yuk(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0)
        if st and st!=k*np.dtype(t).itemsize:
            r=np.lib.stride_tricks.as_strided(np.frombuffer(bn,np.uint8,offset=o)[:],(a['count'],k*np.dtype(t).itemsize),(st,1)); return np.frombuffer(r.tobytes(),t).reshape(-1,k)
        return np.frombuffer(bn,t,a['count']*k,o).reshape(-1,k)
    out=[]
    for m in j['meshes']:
        for pr in m['primitives']:
            out.append((m['name'],acc(pr['attributes']['POSITION']),acc(pr['indices']).reshape(-1,3).astype(int)))
    return out
def delik(p):
    for ad,P,F in yuk(p):
        q=np.round(P*20000).astype(np.int64); u,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.reshape(-1); f=inv[F]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]
        e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); s=np.sort(e,axis=1); uu,c=np.unique(s,axis=0,return_counts=True); b=uu[c==1]
        pos=u/20000.0
        par={}
        def bul(x):
            while par.setdefault(x,x)!=x: par[x]=par[par[x]]; x=par[x]
            return x
        for x,y in b: par[bul(x)]=bul(y)
        g={}
        for x,y in b: g.setdefault(bul(x),[]).append((x,y))
        print(p.split('/')[-1],ad,'köşe',len(P),'üçgen',len(F),'kutu',pos.min(0).round(2),pos.max(0).round(2),'sınır kenarı',len(b),'halka',len(g))
        L=[]
        for k,es in g.items():
            v=pos[np.unique(np.array(es))]; boy=sum(np.linalg.norm(pos[x]-pos[y]) for x,y in es); L.append((boy,len(es),v.mean(0).round(3),(v.max(0)-v.min(0)).round(3)))
        for l in sorted(L,key=lambda t:-t[0])[:14]: print('   çevre %.3f kenar %d orta %s boy %s'%l)
for p in sys.argv[1:]: delik(p)
