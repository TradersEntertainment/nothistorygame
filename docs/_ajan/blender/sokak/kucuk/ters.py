# ters.py [kamera,..] : beş kameradan ışın atar, ilk çarpılan yüz arkasını dönükse (oyun çizmez) grup ve yerine göre toplar
import sys, math; sys.path.insert(0,'/root/is/blender/sokak')
import bpy, numpy as np; bpy.ops.wm.read_factory_settings(use_empty=True)
import sahne2 as SH; from kit import C4; from mathutils import Vector; from collections import Counter
sc=bpy.context.scene; ob=SH.kur(sc,(0.,10.),70.); dg=bpy.context.evaluated_depsgraph_get(); C4i=C4.inverted()
K={"sokak":((.2,1.3,3.9),(0,.8,6.5)),"ac_a":((-1.2,1.6,10),(0,.6,3)),"cadde":((-9,1.6,9.5),(12,1.4,10.5)),"karsi":((0,1.6,7.5),(5,2.6,17))}
for ad in (sys.argv[1].split(",") if len(sys.argv)>1 else K):
    p,h=K[ad]; o=C4@Vector(p); f=((C4@Vector(h))-o).normalized(); r=f.cross(Vector((0,0,1))).normalized(); u=r.cross(f); t=math.tan(math.radians(36)); W,H=640,360; S=Counter(); Y={}; n=0
    for j in range(H):
        for i in range(W):
            d=(f+r*((i+.5)/W*2-1)*t*W/H+u*(1-(j+.5)/H*2)*t).normalized(); v,q,nr,_,b,_m=sc.ray_cast(dg,o,d,distance=140.)
            if v and nr.dot(d)>0.02 and not b.name.startswith(("agac","tepe")):
                g=C4i@q; k=b.name.split(".")[0]; S[k]+=1; Y.setdefault(k,Counter())[(round(g.x*2)/2,round(g.y*2)/2,round(g.z*2)/2)]+=1; n+=1
    print("KAM",ad,"ters ışın",n,"/",W*H); [print("   ",k,c,Y[k].most_common(6)) for k,c in S.most_common(12)]
