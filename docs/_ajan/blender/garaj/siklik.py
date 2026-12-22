# siklik.py [ad=boy,…] : altı kameranın GÖRDÜĞÜ yüzlerde doku sıklığı × uzaklık = "1 m'den px/m" (hedef 600, panel 1200). Ekran alanıyla ağırlıklı.
import sys, os, math, glob; sys.path.insert(0,"/root/is/blender/garaj")
import bpy, numpy as np; bpy.ops.wm.read_factory_settings(use_empty=True)
import isik; from kit import *; from mathutils.bvhtree import BVHTree
OUT = "/root/is/blender/garaj/out/"; BOY = dict((a.split("=")[0],int(a.split("=")[1])) for a in sys.argv[1:] if "=" in a)
KAM = {"oyuncu":((0,1.62,2.3),(0,1.3,-1.6)),"hikmet":((0.45,1.62,1.75),(-0.6,1.25,0.2)),"sol":((-0.6,1.62,1.6),(-3.4,1.15,-0.8)),"sag":((0.8,1.62,0.6),(3.4,1.35,-1.2)),"panel":((0.75,1.6,0.35),(1.6,1.0,-1.1)),"kapi":((-1.2,1.62,-0.6),(0.4,0.9,3.6))}
T_ = []; 
for a in ["zemin","duvar","duvar_sag","duvar_on","tavan","kepenk","altcita","esya_sol","esya_sag","makine","panel","afis","levha","ic","kol","ayna"]:
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=OUT+a+".glb"); o = [q for q in bpy.data.objects if q not in onc and q.type == 'MESH'][0]
    x,y_,zz,r = isik.YER.get(a,(0,0,0,0)); M = isik.C4 @ T((x,y_,zz)) @ R(0,r,0) @ isik.C4.inverted() @ o.matrix_world
    if a == "kol": M = C4 @ T((1.55,0,-1.0)) @ R(0,-35,0) @ T((-0.37,0.71,0.05)) @ C4.inverted() @ o.matrix_world
    me = o.data; me.calc_loop_triangles(); n = len(me.loop_triangles); vi = np.empty(n*3,np.int32); me.loop_triangles.foreach_get("vertices",vi); li = np.empty(n*3,np.int32); me.loop_triangles.foreach_get("loops",li)
    V = np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get("co",V); V = V.reshape(-1,3); m = np.array(M,np.float32); V = V@m[:3,:3].T+m[:3,3]; uv = np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].uv.foreach_get("vector",uv); uv = uv.reshape(-1,2)
    P = V[vi].reshape(-1,3,3); U = uv[li].reshape(-1,3,2); boy = BOY.get(a) or bpy.data.images.load(OUT+a+"_renk.png").size[0]
    c = np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); al = np.linalg.norm(c,axis=1)/2; e1 = U[:,1]-U[:,0]; e2 = U[:,2]-U[:,0]; au = np.abs(e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0])/2
    T_.append((a,P,c/np.maximum(al*2,1e-12)[:,None],al,np.sqrt(au/np.maximum(al,1e-12))*boy,au.sum(),boy))
bv = BVHTree.FromPolygons(np.concatenate([t[1].reshape(-1,3) for t in T_]).tolist(),np.arange(sum(len(t[1]) for t in T_)*3).reshape(-1,3).tolist()); rnd = np.random.default_rng(1)
print("DOLU %", {t[0]:(round(float(t[5])*100),t[6]) for t in T_})
for k,(g,h) in KAM.items():
    g = np.array((g[0],-g[2],g[1])); h = np.array((h[0],-h[2],h[1])); f = h-g; f /= np.linalg.norm(f); s = np.cross(f,(0,0,1)); s /= np.linalg.norm(s); u = np.cross(s,f); ty = math.tan(math.radians(36)); sat = []
    for a,P,N,al,den,_,boy in T_:
        C = P.mean(1); d = C-g; L = np.linalg.norm(d,axis=1); z = d@f; ce = -(N*d).sum(1)/np.maximum(L,1e-6); ic = (z > 0.1) & (np.abs(d@s) < z*ty*16/9) & (np.abs(d@u) < z*ty) & (ce > 0.08) & (al > 1e-8); I = np.nonzero(ic)[0]
        if len(I) == 0: continue
        I = I if len(I) < 9000 else rnd.choice(I,9000,replace=False); gor = [i for i in I if bv.ray_cast(Vector(C[i]+N[i]*0.002),Vector(-d[i]/L[i]),L[i]-0.05)[0] is None]
        if len(gor) < 5: continue
        gor = np.array(gor); w = al[gor]*ce[gor]/L[gor]**2; K = den[gor]*L[gor]; q = np.argsort(K); cw = np.cumsum(w[q])/w.sum(); sat.append((a,*[int(K[q][min(np.searchsorted(cw,p),len(q)-1)]) for p in (.1,.5)],round(float(w.sum()*len(I)/max(len(gor),1)),3)))
    print("KAM", k, " ".join("%s %d/%d" % t[:3] for t in sorted(sat,key=lambda t:-t[3])), flush=True)
