# yalnız deneme kopyası: GARAJ2'nin eski paketindeki duvar_on dış yüzünü (|x| > 2,3 ve z > 3,02) yok eder (üçgenler tek noktaya çöker)
import struct, json, numpy as np
y="/root/is/kucuk_g/assets/models/g/mekan_b1/garaj/duvar_on.glb"; b=bytearray(open("/tmp/claude-0/s/654676994384/scratchpad/g8/assets/models/g/mekan_b1/garaj/duvar_on.glb","rb").read()); n=struct.unpack_from("<I",b,12)[0]; j=json.loads(bytes(b[20:20+n])); b0=28+n; top=0
print([ (q.get("translation"),q.get("rotation"),q.get("scale")) for q in j["nodes"]])
def oku(i):
    a=j["accessors"][i]; v=j["bufferViews"][a["bufferView"]]; t={5126:np.float32,5123:np.uint16,5125:np.uint32,5122:np.int16}[a["componentType"]]; k={"SCALAR":1,"VEC3":3}[a["type"]]; o=b0+v.get("byteOffset",0)+a.get("byteOffset",0); st=v.get("byteStride",0) or np.dtype(t).itemsize*k
    return np.stack([np.frombuffer(b,t,k,o+q*st) for q in range(a["count"])]) if st!=np.dtype(t).itemsize*k else np.frombuffer(b,t,a["count"]*k,o).reshape(-1,k), o, t
for m in j["meshes"]:
    for p in m["primitives"]:
        P,_,_=oku(p["attributes"]["POSITION"]); I,o,t=oku(p["indices"]); T=I.reshape(-1,3).copy(); q=P[T]; s=((np.abs(q[...,0])>2.3)&(q[...,2]>3.02)); s=s.any(1)|(q[...,2]>3.15).all(1); T[s]=T[s][:,:1]; b[o:o+T.nbytes]=T.astype(t).tobytes(); top+=int(s.sum()); print(m.get("name"),len(T),int(s.sum()),P.min(0),P.max(0))
open(y,"wb").write(b); print("silinen",top)
