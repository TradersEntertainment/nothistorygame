import sys; sys.path[0:0] = ['/root/is/blender/buro','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import ofis, collections
from kit import *
ofis.hepsi(); d = bpy.context.evaluated_depsgraph_get(); 
for g in sys.argv[1].split(","):
    c = collections.Counter(); n = collections.Counter()
    for o in GRUP[g]:
        me = o.evaluated_get(d).to_mesh(); k = o.name.split(".")[0]+"/"+o.data.materials[0].name[:16]; t = sum(len(p.vertices)-2 for p in me.polygons); c[k] += t; n[k] += 1
    print(g, sum(c.values())); print("  ", [(a,b,n[a]) for a,b in c.most_common(28)])
