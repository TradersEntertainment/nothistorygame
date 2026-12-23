# yuz.py <modül> <Parça>... : ters yüz taraması (pişirmeden, saniyeler içinde). Önü kapalı ama arkası açık yüz = ters.
import sys; sys.path.insert(0,'/root/is/blender/toplar')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, math, bmesh; from mathutils import Vector; from mathutils.bvhtree import BVHTree
from araz import GRUP
M = importlib.import_module(sys.argv[1]); yn = [Vector((math.sqrt(1-(1-2*(i+.5)/120)**2)*math.cos(i*2.39996),math.sqrt(1-(1-2*(i+.5)/120)**2)*math.sin(i*2.39996),1-2*(i+.5)/120)) for i in range(120)]
for ad in (sys.argv[2:] or list(M.LISTE)):
    once = set(bpy.data.objects); M.LISTE[ad](); obs = [o for o in bpy.data.objects if o not in once and o.type == 'MESH']; bpy.context.view_layer.update(); V = []; P = []; S = []
    for o in obs: k = len(V); V += [o.matrix_world@v.co for v in o.data.vertices]; P += [tuple(i+k for i in p.vertices) for p in o.data.polygons]; S += [o.name]*len(o.data.polygons)
    bv = BVHTree.FromPolygons(V,P); top = {}
    for i,p in enumerate(P):
        a,b,c = V[p[0]],V[p[1]],V[p[2]]; n = (b-a).cross(c-a); ar = n.length/2
        if ar < 2e-5: continue
        n.normalize(); q = sum((V[j] for j in p),Vector())/len(p); on = any(d.dot(n) > 0.08 and bv.ray_cast(q+n*0.0012,d,3.)[0] is None for d in yn)
        if not on and sum(1 for d in yn if d.dot(n) < -0.15 and bv.ray_cast(q-n*0.0012,d,3.)[0] is None) > 6: top.setdefault(S[i],[0,0.,q]); top[S[i]][0] += 1; top[S[i]][1] += ar
    print("YUZ",ad,len(P),{k:(v[0],round(v[1],4),[round(x,2) for x in v[2]]) for k,v in sorted(top.items(),key=lambda q:-q[1][1])[:8]},flush=True)
