# ters.py : oyunda delik bırakacak yüzleri arar. Oyun yüzü tek yandan çizer; Cycles iki yandan. Göz noktalarından ARKASI görünen (önü kapalı olmayan) yüzler → parça parça döküm
import sys, math; sys.path.insert(0,'/root/is/blender/garaj')
import bpy, numpy as np; bpy.ops.wm.read_factory_settings(use_empty=True)
import atolye; from kit import *; from mathutils.bvhtree import BVHTree; import isik
atolye.hepsi(); bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); V = []; F = []; S = []; AD = []
for g,l in GRUP.items():
    x,y,z_,r = isik.YER.get(g,(0,0,0,0)); K = C4 @ T((x,y,z_)) @ R(0,r,0) @ C4.inverted()
    if g.startswith("halka"): K = C4 @ T((0,1.3,-1.6)) @ C4.inverted()
    if g == "kol": K = C4 @ T((1.55,0,-1.0)) @ R(0,-35,0) @ T((-0.37,0.71,0.05)) @ C4.inverted()
    for q in l:
        ev = q.evaluated_get(dg); m = ev.to_mesh(); mw = K @ q.matrix_world; b0 = len(V); V += [mw @ v.co for v in m.vertices]; AD.append((g,q.name,tuple(round(c,2) for c in (C4.inverted() @ (mw @ (sum((Vector(c) for c in q.bound_box),Vector())/8))))))
        det = mw.to_3x3().determinant()
        for p in m.polygons: F.append([b0+i for i in (p.vertices if det > 0 else reversed(p.vertices))]); S.append(len(AD)-1)
        ev.to_mesh_clear()
B = BVHTree.FromPolygons(V,F,epsilon=0.); S = np.array(S); C = np.array([sum((V[i] for i in f),Vector())/len(f) for f in F],np.float32); N = np.array([(V[f[1]]-V[f[0]]).cross(V[f[2]]-V[f[0]]) if len(f) < 5 else sum(((V[f[i]]-V[f[0]]).cross(V[f[i+1]]-V[f[0]]) for i in range(1,len(f)-1)),Vector()) for f in F],np.float32); A = np.linalg.norm(N,axis=1)/2; N /= np.maximum(2*A,1e-12)[:,None]
G = [Vector((x,-q,y)) for x,q in ((0,2.4),(-2.3,2.2),(2.0,2.3),(-2.2,0.6),(1.4,1.0),(2.6,0.4),(-2.2,-0.8),(2.6,-1.2),(-1.2,-0.3)) for y in (1.62,1.0)]; ar = np.zeros(len(F),bool); on = np.zeros(len(F),bool)
for g in G:
    d = np.array(g,np.float32)-C; L = np.linalg.norm(d,axis=1); ce = (N*d).sum(1)/np.maximum(L,1e-6)
    for i in np.nonzero(((ce < -0.05) & ~ar) | ((ce > 0.05) & ~on))[0]:
        if A[i] < 2e-7: continue
        c = Vector(C[i]); y = (g-c).normalized(); s = 1 if ce[i] > 0 else -1; h = B.ray_cast(c+Vector(N[i])*(s*0.0008)+y*0.0008,y,float(L[i]))
        if h[0] is None: (on if s > 0 else ar)[i] = True
top = {}
for k in range(len(AD)):
    m = S == k; t = A[m].sum(); a = A[m & ar].sum()
    if a > 1.5e-5 and a > 0.02*t: top[k] = (a,A[m & on].sum(),t)
for k,(a,b,t) in sorted(top.items(),key=lambda q:-q[1][0]): print("TERS",AD[k][0],AD[k][1],AD[k][2],"arka cm2 %.1f ön %.1f toplam %.1f" % (a*1e4,b*1e4,t*1e4))
print("TERS_SAYI",len(top))
