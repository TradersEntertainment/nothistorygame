# isin.py : piksel ışını hangi grubun hangi yüzüne, hangi UV'ye çarpıyor; o UV'de doku değerleri
import bpy, numpy as np, math, os, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
O="/root/is/blender/yatak/out/"; GR="zemin,oda,mob,ortu,esya,isikli,telefon,terlik,camlar,bardak".split(","); T={}
for g in GR:
    f=O+g+".glb"
    if not os.path.exists(f): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); V=[];F=[];U=[]
    for o in bpy.data.objects:
        if o.type!='MESH': continue
        me=o.data; n0=len(V); V+=[o.matrix_world@v.co for v in me.vertices]; ul=me.uv_layers[0].data if me.uv_layers else None
        for p in me.polygons: F.append([n0+i for i in p.vertices]); U.append([tuple(ul[l].uv) if ul else (0,0) for l in p.loop_indices])
    T[g]=(BVHTree.FromPolygons(V,F),V,F,U)
im={}
def dok(g,uv):
    r=[]
    for t in ("renk.png","orm.png","normal.png","is0.exr","is1.exr","is2.exr"):
        y=O+g+"_"+t
        if not os.path.exists(y): continue
        if y not in im:
            q=bpy.data.images.load(y); a=np.empty(len(q.pixels),np.float32); q.pixels.foreach_get(a); im[y]=a.reshape(q.size[1],q.size[0],4)
        a=im[y]; h,w=a.shape[:2]; r.append(t[:3]+str(a[min(h-1,int(uv[1]*h)),min(w-1,int(uv[0]*w)),:3].round(3).tolist()))
    return " ".join(r)
def bak(goz,hed,fov,*pk):
    goz=np.array(goz,float); f=np.array(hed)-goz; f/=np.linalg.norm(f); s=np.cross(f,(0,1,0)); s/=np.linalg.norm(s); u=np.cross(s,f); k=450/math.tan(math.radians(fov/2))
    for x,y in pk:
        d=f*k+s*(x-800)-u*(y-450); B=lambda v:Vector((v[0],-v[2],v[1])); L=[]
        for g,(bv,V,F,U) in T.items():
            p,n,i,m=bv.ray_cast(B(goz),B(d).normalized())
            if p is not None: L.append((m,g,p,n,i))
        L.sort(key=lambda q:q[0]); print("==",x,y)
        for m,g,p,n,i in L[:2]:
            _,V,F,U=T[g]; from mathutils.geometry import barycentric_transform as bt
            a,b,c=[V[q] for q in F[i][:3]]; ua,ub,uc=[Vector((*q,0)) for q in U[i][:3]]; uv=bt(p,a,b,c,ua,ub,uc)
            print("  %.2fm %s (%.3f,%.3f,%.3f) n(%.2f,%.2f,%.2f) uv(%.4f,%.4f) %s"%(m,g,p.x,p.z,-p.y,n.x,n.z,-n.y,uv.x,uv.y,dok(g,uv)))
if __name__=="__main__":
    bak((-.95,.85,-1.0),(-.42,.52,-1.52),40,(573,246),(545,246),(573,262))
    bak((.1,1.3,-.2),(.75,0.,-1.0),42,(1095,160),(1125,160),(1060,150))
