import json,struct,numpy as np,sys
f="assets/models/g/halic/anit/blakherna.glb"
b=open(f,"rb").read(); n=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+n]); bi=b[28+n:]
def a(i):
    A=j["accessors"][i]; v=j["bufferViews"][A["bufferView"]]; o=v.get("byteOffset",0)+A.get("byteOffset",0)
    t={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8,5122:np.int16,5120:np.int8}[A["componentType"]]; c={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[A["type"]]
    st=v.get("byteStride",0) or c*np.dtype(t).itemsize
    x=np.lib.stride_tricks.as_strided(np.frombuffer(bi,np.uint8,offset=o),(A["count"],c*np.dtype(t).itemsize),(st,1)).copy().view(t).reshape(-1,c)
    return x/np.iinfo(t).max if A.get("normalized") else x
m=[m for m in j["meshes"] if m["name"].endswith("_k0")][0]
Tr=[];M=[];Uv=[]
for p in m["primitives"]:
    V=a(p["attributes"]["POSITION"]).astype(float); I=a(p["indices"]).reshape(-1,3).astype(int); Tr.append(V[I]); Uv.append(a(p["attributes"]["TEXCOORD_0"])[I]); M+=[j["materials"][p["material"]]["name"]]*len(I)
Tr=np.concatenate(Tr); Uv=np.concatenate(Uv); M=np.array(M)
O=np.array([-18,1.55,94.0]); R=np.array([[0,0,-1],[0,1,0],[1,0,0.]])
W=Tr@R.T+O
g=np.array([-.25,9.6,60.6]); C=g+[5,-3,-16]; L=g+[0,.2,0]
z=(L-C)/np.linalg.norm(L-C); x=np.cross(z,[0,1,0]); x/=np.linalg.norm(x); y=np.cross(x,z); F=450/np.tan(np.radians(25))
e1=W[:,1]-W[:,0]; e2=W[:,2]-W[:,0]; s=C-W[:,0]; q=np.cross(s,e1)
def isin(px,py):
    d=z*F+x*(px-800)-y*(py-450); d/=np.linalg.norm(d)
    h=np.cross(d,e2); A=(e1*h).sum(1); ok=abs(A)>1e-12; f=np.where(ok,1/np.where(ok,A,1),0)
    u=f*(s*h).sum(1); v=f*(q@d); t=f*(e2*q).sum(1)
    k=np.where(ok&(u>=0)&(v>=0)&(u+v<=1)&(t>.1))[0]
    if not len(k): return None
    i=k[np.argmin(t[k])]; nn=np.cross(e1[i],e2[i]); uu=Uv[i][0]*(1-u[i]-v[i])+Uv[i][1]*u[i]+Uv[i][2]*v[i]
    return (C+d*t[i]).round(2).tolist(),(nn/np.linalg.norm(nn)).round(2).tolist(),str(M[i]),uu.round(3).tolist()
