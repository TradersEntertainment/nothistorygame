import sys; sys.path.insert(0,'/root/is/blender/sokak')
import bpy, numpy as np
for g,ops in {"bina5":[(-1.3,-0.2),(-5.2,-1.75),(0.25,2.75)],"cephe":[(-3.9,-2.7)],"bina1":[(-5.7,-2.35),(1.75,2.95)],"bina3":[(-0.7,5.2)]}.items():
    with bpy.data.libraries.load(f"/root/is/blender/sokak/out/{g}.blend") as (a,b): b.meshes=[m for m in a.meshes if m==g]
    me=b.meshes[0]; n=len(me.polygons); N=np.empty(n*3,np.float32); me.polygons.foreach_get("normal",N); N=N.reshape(-1,3); C=np.empty(n*3,np.float32); me.polygons.foreach_get("center",C); C=C.reshape(-1,3); A=np.empty(n,np.float32); me.polygons.foreach_get("area",A)
    for a0,b0 in ops:
        for ad,x,s in (("sol",a0,1),("sağ",b0,-1)):
            m=(np.abs(C[:,0]-x)<0.004)&(np.abs(N[:,0])>0.95)&(C[:,1]>-0.02)&(C[:,1]<0.22)&(A>0.05); print(g,(a0,b0),ad,"yüz",int(m.sum()),"normal.x",[round(float(q),2) for q in N[m,0][:4]],"olmalı",s)
