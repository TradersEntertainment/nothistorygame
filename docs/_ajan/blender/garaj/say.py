import sys; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from sahne import *
hepsi()
for g,l in GRUP.items():
    dg=bpy.context.evaluated_depsgraph_get(); L=[]
    for o in l:
        e=o.evaluated_get(dg); m=e.to_mesh(); L.append((sum(len(p.vertices)-2 for p in m.polygons),o.name)); e.to_mesh_clear()
    L.sort(reverse=True); print(g,len(l),sum(a for a,_ in L),L[:12])
