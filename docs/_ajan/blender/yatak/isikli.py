# isikli.py : ışıyan küçük parçalar → out/isikli.glb (dokusuz, ışıyan malzeme)
import sys; sys.path.insert(0,'/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, malz as z
from kit import *
MT = {}
for ad,h,g in (("KIRMIZI","ff2414",5.0),("MAVI","bfe0ff",4.0)):
    m = bpy.data.materials.new(ad); b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.01,0.01,0.01,1); b.inputs["Emission Color"].default_value = (*z.hx(h),1); b.inputs["Emission Strength"].default_value = g; MT[ad] = m
_e = oda.kutu
def kutu(s,p,mat,*a,**k): return _e(s,p,MT[mat],*a,**k)
oda.kutu = kutu; oda.isikli(); l = GRUP["isikli"]
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o = bpy.context.view_layer.objects.active
for x in ("loc","rnd"): o.data.attributes.remove(o.data.attributes[x])
bpy.ops.export_scene.gltf(filepath="/root/is/blender/yatak/out/isikli.glb", use_selection=True, export_format='GLB', export_yup=True); print("ISIKLI", len(o.data.polygons), [m.name for m in o.data.materials])
