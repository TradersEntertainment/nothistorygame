# cam.py : pencere camları (yalnız ağ + 0..1 UV) → out/camlar.glb
import sys; sys.path.insert(0,'/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda
from kit import *
oda.camlar(); m = bpy.data.materials.new("cam")
for o in GRUP["camlar"]:
    u = o.data.uv_layers.new(name="UVMap")
    for i, c in enumerate(((0,0),(1,0),(1,1),(0,1))): u.data[i].uv = c
    o.data.materials.clear(); o.data.materials.append(m)
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active = GRUP["camlar"][0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in ("loc","rnd"): bpy.context.view_layer.objects.active.data.attributes.remove(bpy.context.view_layer.objects.active.data.attributes[x])
bpy.ops.export_scene.gltf(filepath="/root/is/blender/yatak/out/camlar.glb", use_selection=True, export_format='GLB', export_yup=True)
print("CAM", len(bpy.context.view_layer.objects.active.data.polygons))
