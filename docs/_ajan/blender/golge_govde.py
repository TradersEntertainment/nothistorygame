# golge_govde.py <yer> <ad:oran,...> : gölge için sadeleştirilmiş gövde (<ad>_g.glb; doku, UV, renk yok) -> imp_b1/mekan_b1/<yer>/
import sys
YER = sys.argv[1]; KOK = "/root/is/blender/" + YER; import os; HED = os.environ.get("HED", "/home/user/nothistorygame/assets/models/g/mekan_b1/") + YER + "/"
import bpy
for a in sys.argv[2].split(","):
    ad, oran = a.split(":"); bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"{KOK}/out/{ad}.glb")
    M = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    for o in bpy.context.scene.objects: o.select_set(o in M)
    bpy.context.view_layer.objects.active = M[0]
    if len(M) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; m = o.data; once = len(m.polygons)
    while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
    while m.color_attributes: m.color_attributes.remove(m.color_attributes[0])
    m.materials.clear()
    if YER == "buro" and ad == "esya":      # borunun yatay kolu lambayla aynı yükseklikte: gölgesi duvarda metrelerce uzayıp merdivenleniyordu; yalnız dik boru gölge atar
        import bmesh; b = bmesh.new(); b.from_mesh(m); W_ = o.matrix_world; sil = [f for f in b.faces if (lambda c: c.z > 2.2 and c.x < -0.71 and c.y < -4.3)(W_ @ f.calc_center_median())]; print("KOL", len(sil)); bmesh.ops.delete(b, geom=sil, context='FACES'); b.to_mesh(m); b.free()
    if m.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for md, kw in (("WELD", {"merge_threshold": 0.0004}), ("DECIMATE", {"ratio": float(oran)})):
        q = o.modifiers.new(md, md)
        for k, v in kw.items(): setattr(q, k, v)
        bpy.ops.object.modifier_apply(modifier=q.name)
    bpy.ops.object.shade_smooth()
    bpy.ops.export_scene.gltf(filepath=f"{HED}{ad}_g.glb", use_selection=True, export_format='GLB', export_materials='NONE', export_tangents=False, export_yup=True)
    print("GOLGE", ad, once, "->", len(o.data.polygons), flush=True)
