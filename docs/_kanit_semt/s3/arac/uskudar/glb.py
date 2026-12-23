import json,struct,numpy as np
S='/tmp/claude-0/s/883452612122/scratchpad/'
def oku(yol):
    b=open(yol,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; J=json.loads(b[20:20+n]); B=b[20+n+8:]
    T={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
    def acc(i):
        a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); k=K[a['type']]; dt=np.dtype(T[a['componentType']]); st=v.get('byteStride',0) or dt.itemsize*k
        r=np.ndarray((a['count'],k),dt,B,o,(st,dt.itemsize)).copy()
        if a.get('normalized'): r=r/np.iinfo(dt).max
        return r
    R={}
    for nd in J['nodes']:
        if 'mesh' not in nd: continue
        m=J['meshes'][nd['mesh']]; L=[]
        for p in m['primitives']:
            V=acc(p['attributes']['POSITION']).astype(float); F=acc(p['indices']).reshape(-1,3) if 'indices' in p else np.arange(len(V)).reshape(-1,3)
            V=V*np.array(nd.get('scale',[1,1,1]))+np.array(nd.get('translation',[0,0,0]))
            L.append((V,F,J['materials'][p['material']]['name'] if 'material' in p else ''))
        R[nd.get('name',m.get('name'))]=L
    return R
def ust(L,x,z,ymax=1e9):
    """(x,z)'den inen ışın: bütün kesişmeler (y, malzeme), yukarıdan aşağı"""
    o=[]
    for V,F,m in L:
        a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]
        d=(b[:,0]-a[:,0])*(c[:,2]-a[:,2])-(c[:,0]-a[:,0])*(b[:,2]-a[:,2]); ok=abs(d)>1e-12; d=np.where(ok,d,1)
        u=((x-a[:,0])*(c[:,2]-a[:,2])-(c[:,0]-a[:,0])*(z-a[:,2]))/d; v=((b[:,0]-a[:,0])*(z-a[:,2])-(x-a[:,0])*(b[:,2]-a[:,2]))/d
        k=ok&(u>=-1e-9)&(v>=-1e-9)&(u+v<=1+1e-9); y=a[:,1]+u*(b[:,1]-a[:,1])+v*(c[:,1]-a[:,1]); o+=[(round(float(q),3),m) for q in y[k] if q<ymax]
    return sorted(o,reverse=True)
