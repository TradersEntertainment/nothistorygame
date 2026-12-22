# golge_govde.py <yer> <ad:oran,...> : gölge için sadeleştirilmiş gövde (<ad>_g.glb; doku, UV, renk yok) -> imp_b1/mekan_b1/<yer>/
import sys
YER = sys.argv[1]; KOK = "/root/is/blender/" + YER; import os; HED = os.environ.get("HED", "/home/user/nothistorygame/assets/models/g/mekan_b1/") + YER + "/"
import bpy
from mathutils import Vector
for a in sys.argv[2].split(","):
    ad, oran = a.split(":"); bpy.ops.wm.read_factory_settings(use_empty=True)
    if oran == "bos":      # duran eşyanın gölgesi pişmiş (golge_pis.py): gövde yalnız adı bulunsun diye döşemenin altında tek küçük üçgen
        me = bpy.data.meshes.new("g"); me.from_pydata([(0,-3,-0.30),(0.01,-3,-0.30),(0,-3.01,-0.30)],[],[(0,1,2)]); o = bpy.data.objects.new("g",me); bpy.context.scene.collection.objects.link(o); o.select_set(True); bpy.ops.export_scene.gltf(filepath=f"{HED}{ad}_g.glb",use_selection=True,export_format='GLB',export_materials='NONE',export_yup=True); print("GOLGE", ad, "bos", flush=True); continue
    bpy.ops.import_scene.gltf(filepath=f"{KOK}/out/{ad}.glb")
    M = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    for o in bpy.context.scene.objects: o.select_set(o in M)
    bpy.context.view_layer.objects.active = M[0]
    if len(M) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; m = o.data; once = len(m.polygons)
    while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
    while m.color_attributes: m.color_attributes.remove(m.color_attributes[0])
    m.materials.clear()
    if m.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for md, kw in (("WELD", {"merge_threshold": 0.0004}), ("DECIMATE", {"ratio": float(oran)})):
        q = o.modifiers.new(md, md)
        for k, v in kw.items(): setattr(q, k, v)
        bpy.ops.object.modifier_apply(modifier=q.name)
    bpy.ops.object.shade_smooth()
    bpy.ops.export_scene.gltf(filepath=f"{HED}{ad}_g.glb", use_selection=True, export_format='GLB', export_materials='NONE', export_tangents=False, export_yup=True)
    print("GOLGE", ad, once, "->", len(o.data.polygons), flush=True)
