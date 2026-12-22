# derle.py <yer> <modül> <liste modülü> <grup,grup> [ışık atlası piksel] : ortak malzemeli mekân ağı
#   UV1 = ortak malzeme karesi (metre), UV2 = ışık atlası. Yüzey malzemesinin adı "k_<ad>" (kütüphane) ya da ışıyan.  → <yer>/out/<grup>.glb
import sys, time, os; YER, MOD, LST, GRS = sys.argv[1:5]; GB = int(sys.argv[5]) if len(sys.argv) > 5 else 2048
sys.path[0:0] = ['/root/is/blender/'+YER,'/root/is/blender/kut','/root/is/blender/buro','/root/is/blender/yatak','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, math, numpy as np
from kit import *
Lm = importlib.import_module(LST); L = Lm.LISTE; DU = getattr(Lm, "DUNYA", ()); mod = importlib.import_module(MOD); OUT = f"/root/is/blender/{YER}/out"; t0 = time.time(); mod.hepsi()
AD = {m.name: k for k, (m, _, _) in L.items()}; bpy.context.view_layer.update()
def uv1(o):
    me = o.data; n = len(me.loops); vi = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", vi); nv = len(me.vertices)
    co = np.empty(nv*3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); M = np.array(o.matrix_world); dw = co @ M[:3,:3].T + M[:3,3]
    lc = np.empty(nv*3, np.float32); me.attributes["loc"].data.foreach_get("vector", lc); lc = lc.reshape(-1, 3)
    np_ = len(me.polygons); ls = np.empty(np_, np.int32); lt = np.empty(np_, np.int32); me.polygons.foreach_get("loop_start", ls); me.polygons.foreach_get("loop_total", lt); mi = np.empty(np_, np.int32); me.polygons.foreach_get("material_index", mi)
    P = np.repeat(np.arange(np_), lt); ad = [AD.get(s.material.name) for s in o.material_slots]; dz = np.array([a in DU for a in ad])[mi][P]; S = np.array([L[a][1] if a else 1. for a in ad])[mi][P]
    k = np.where(dz[:, None], dw[vi], lc[vi]); sn = np.empty_like(vi); ix = np.arange(n); sn = np.where(ix + 1 < (ls + lt)[P], ix + 1, ls[P]); a = k; b = k[sn]
    c = np.cross(a, b); N = np.zeros((np_, 3)); np.add.at(N, P, c - 0); org = k[ls]; c2 = np.cross(a - org[P], b - org[P]); N[:] = 0; np.add.at(N, P, c2); e = np.abs(N).argmax(1)[P]
    U = np.where((e == 0)[:, None], k[:, [1, 2]], np.where((e == 1)[:, None], k[:, [0, 2]], k[:, [0, 1]])); return (U / S[:, None]).astype(np.float32)
for G in GRS.split(","):
    l = GRUP[G]
    for o in l:
        u = o.data.uv_layers.new(name="UVMap"); u.data.foreach_set("uv", uv1(o).ravel()); o.data.uv_layers.new(name="Isik")
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = G; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); me = o.data; me.uv_layers.active = me.uv_layers["Isik"]
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=2.0/GB); bpy.ops.object.mode_set(mode='OBJECT')
    # aynı kütüphane malzemesi tek yüzey
    es = {}; yeni = []
    for i, s in enumerate(o.material_slots):
        a = AD.get(s.material.name); ad = "k_"+a if a else s.material.name
        if ad not in es: es[ad] = len(yeni); yeni.append((ad, a, s.material))
        es[i] = es[ad]
    mi = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", mi); mi = np.array([es[i] for i in range(len(o.material_slots))], np.int32)[mi]
    me.materials.clear()
    for ad, a, esk in yeni:
        if a is None: # ışıyan
            b0 = esk.node_tree.nodes["BSDF"]; m = bpy.data.materials.new("i_"+ad); b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.02,0.02,0.02,1); b.inputs["Emission Color"].default_value = b0.inputs["Emission Color"].default_value; b.inputs["Emission Strength"].default_value = b0.inputs["Emission Strength"].default_value
            if b.inputs["Emission Strength"].default_value == 0: print("KUTUPHANEDE_YOK", ad, flush=True)
        else: esk.name = "eski_"+ad; m = bpy.data.materials.new(ad)
        me.materials.append(m)
    me.polygons.foreach_set("material_index", mi)
    for x in ("loc","rnd","resuv"):
        if x in me.attributes: me.attributes.remove(me.attributes[x])
    for ad, a, esk in yeni:
        if a: AD[esk.name] = a
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_yup=True, export_tangents=False, export_apply=False)
    al = np.empty(len(me.polygons), np.float32); me.polygons.foreach_get("area", al); uv = np.empty(len(me.loops)*2, np.float32); me.uv_layers["Isik"].data.foreach_get("uv", uv)
    print("DERLE", G, "tri", sum(len(p.vertices)-2 for p in me.polygons), "m2", round(float(al.sum())), "yüzey", [m.name for m in me.materials], "uvmax", uv.max(), "sn", round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
