import json,struct,numpy as np,sys
f,ad=sys.argv[1:3]
b=open(f,"rb").read(); n=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+n]); bi=b[28+n:]
def a(i):
    A=j["accessors"][i]; v=j["bufferViews"][A["bufferView"]]; o=v.get("byteOffset",0)+A.get("byteOffset",0)
    t={5126:np.float32,5123:np.uint16,5125:np.uint32}[A["componentType"]]; c={"SCALAR":1,"VEC3":3}[A["type"]]
    st=v.get("byteStride",0) or c*np.dtype(t).itemsize
    return np.lib.stride_tricks.as_strided(np.frombuffer(bi,np.uint8,offset=o),(A["count"],c*np.dtype(t).itemsize),(st,1)).copy().view(t).reshape(-1,c)
m=[m for m in j['meshes'] if m['name']==ad][0]
for p in m['primitives']:
    V=a(p['attributes']['POSITION']); I=a(p['indices']).reshape(-1,3).astype(int)
    k={}; ro=np.array([k.setdefault(tuple(np.round(v*500).astype(int)),len(k)) for v in V]); par=list(range(len(k)))
    def bul(x):
        while par[x]!=x: par[x]=par[par[x]]; x=par[x]
        return x
    for t in ro[I]:
        r=bul(t[0]); par[bul(t[1])]=r; par[bul(t[2])]=r
    g={}
    for i,x in enumerate(ro): g.setdefault(bul(x),[]).append(i)
    for q in sorted(g.values(),key=lambda q:-V[q][:,1].min()):
        P=V[q]; mi,ma=P.min(0).round(2),P.max(0).round(2)
        if ma[1]>0.9: print(len(q),mi,ma)
    if len(sys.argv)>3:
        for x,z,y0 in [(1.505,-.145,.92),(1.365,-.255,.91),(1.69,-.235,.77),(4.04,-.14,.77)]:
            best=[]
            for t in I:
                A,B,C=V[t]
                d=(B[0]-A[0])*(C[2]-A[2])-(C[0]-A[0])*(B[2]-A[2])
                if abs(d)<1e-9: continue
                u=((x-A[0])*(C[2]-A[2])-(C[0]-A[0])*(z-A[2]))/d; w=((B[0]-A[0])*(z-A[2])-(x-A[0])*(B[2]-A[2]))/d
                if u>=0 and w>=0 and u+w<=1:
                    y=A[1]+u*(B[1]-A[1])+w*(C[1]-A[1])
                    if y<y0+.1: best.append(round(float(y),3))
            print((x,z),sorted(best)[-6:])
