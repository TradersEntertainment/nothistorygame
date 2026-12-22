# isiyan.py <glb...> : ışıyan yüzey alanını lamba sırasına göre toplar (sadeleştirme öncesi/sonrası karşılaştırma)
import json,struct,sys,numpy as np
for f in sys.argv[1:]:
    b=open(f,"rb").read(); n=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[28+n:]; a=j["meshes"][0]["primitives"][0]
    if "COLOR_0" not in a["attributes"]: continue
    def oku(i):
        q=j["accessors"][i]; v=j["bufferViews"][q["bufferView"]]; t={5126:np.float32,5121:np.uint8,5123:np.uint16,5125:np.uint32}[q["componentType"]]; k={"VEC3":3,"VEC4":4,"VEC2":2,"SCALAR":1}[q["type"]]; return np.frombuffer(bn[v.get("byteOffset",0):][:q["count"]*k*t().nbytes],t).reshape(-1,k)
    P=oku(a["attributes"]["POSITION"]); C=oku(a["attributes"]["COLOR_0"]); I=oku(a["indices"]).reshape(-1,3); A=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1)/2; k=C[I[:,0],3]
    print(f.split("/")[-1],"üçgen",len(I),{int(q):round(float(A[k==q].sum()),2) for q in np.unique(k) if q})
