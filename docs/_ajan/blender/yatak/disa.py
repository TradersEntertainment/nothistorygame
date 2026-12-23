# disa.py : dokusuz küçük gruplar → out/isikli.glb (ışıyan), out/camlar.glb (yağmurlu cam), out/bardak.glb (su bardağı: UV.x 0 cam, 1 su)
import sys; sys.path[0:0] = ['/root/is/blender/yatak', '/root/is/blender']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, malz as z, numpy as np
from kit import *
OUT = "/root/is/blender/yatak/out/"
def yolla(ad, uvf=None, sil=("loc", "rnd", "resuv", "yog", "kum")):
    l = GRUP[ad]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); me = o.data; o.name = ad
    if uvf:
        u = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for q, i in enumerate(p.loop_indices): u.data[i].uv = uvf(p, q)
    for x in sil:
        if x in me.attributes: me.attributes.remove(me.attributes[x])
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT+ad+".glb", use_selection=True, export_format='GLB', export_yup=True); print("DISA", ad, sum(len(p.vertices)-2 for p in me.polygons), [m.name for m in me.materials], flush=True)
def isiyan(ad, h, g):
    m = bpy.data.materials.new(ad); b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1); b.inputs["Emission Color"].default_value = (*z.hx(h), 1); b.inputs["Emission Strength"].default_value = g; return m
MT = {"KIRMIZI": isiyan("KIRMIZI", "ff2414", 2.6), "MAVI": isiyan("MAVI", "bfe0ff", 2.2), "CAM": bpy.data.materials.new("CAM"), "SU": bpy.data.materials.new("SU"), "AGIZ": bpy.data.materials.new("AGIZ"), "DIP": bpy.data.materials.new("DIP")}
def degis(ad):
    f = getattr(oda, ad)
    def g(*a, **k): return f(*[MT.get(x, x) if isinstance(x, str) else x for x in a], **{q: (MT.get(v, v) if isinstance(v, str) else v) for q, v in k.items()})
    setattr(oda, ad, g)
for ad in ("levha", "dilim", "torna"):
    if hasattr(oda, ad): degis(ad)
oda.isikli(); yolla("isikli")
oda.bardak(); _u = {"CAM": 0., "AGIZ": .25, "DIP": .4, "SU": 1.}; yolla("bardak", lambda p, q: ((lambda me: (_u[me.materials[p.material_index].name.split(".")[0]], (me.vertices[p.vertices[q]].co.z-.5)/.102))(bpy.context.view_layer.objects.active.data)))
oda.camlar(); m = bpy.data.materials.new("cam")
for o in GRUP["camlar"]: o.data.materials.clear(); o.data.materials.append(m)
yolla("camlar", lambda p, q: ((0, 0), (1, 0), (1, 1), (0, 1))[q % 4])
