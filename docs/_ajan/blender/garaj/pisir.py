# pisir.py <grup> <boy> : grubu birleştirir, UV açar, renk/ORM/normal/GI pişirir, GLB yazar
import sys, time, os; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import numpy as np
from sahne import *
G, BOY = sys.argv[1], int(sys.argv[2]); GB = int(sys.argv[3]) if len(sys.argv) > 3 else 512
OUT = "/root/is/blender/garaj/out"; os.makedirs(OUT, exist_ok=True)
hepsi(); sc = bpy.context.scene; t0 = time.time()
if G == "duvar_on_acik":     # sokağa açık kapı: ön duvar (sokak takımında yazılı)
    sys.path.append('/root/is/blender/sokak'); import sokak2; sokak2.duvar_on_acik(); [setattr(o,"hide_render",True) for o in GRUP["duvar_on_kapali"]]
HAR = ("halka0","halka1","halka2","kol","kapi")
yalniz = G in HAR
if not yalniz:
    for i in range(3):
        for o in GRUP["halka%d"%i]: o.matrix_world = T((0,1.6,1.3)) @ (Matrix.Rotation([0.35,0,0][i],4,'Z') @ Matrix.Rotation([0,0.5,0][i],4,'X')) @ o.matrix_world
for ad, l in GRUP.items():
    for o in l:
        if (yalniz and ad != G) or (not yalniz and ad in ("kol","kapi")): o.hide_render = True
def isik(tip, p, g, renk, **k):
    l = bpy.data.lights.new("i", tip); l.energy = g; l.color = renk
    for a,b in k.items(): setattr(l,a,b)
    o = bpy.data.objects.new("i", l); o.location = C4 @ Vector(p); sc.collection.objects.link(o)
isik('POINT',(0,H-0.32,0.3),190,z.hx("dfeeff"),shadow_soft_size=0.25); isik('SPOT',(-3.0,2.06,0),110,z.hx("ffc070"),spot_size=2.0,spot_blend=0.6,shadow_soft_size=0.05); isik('POINT',(0,1.3,-1.6),26,z.hx("6ff2c8"),shadow_soft_size=0.12)
w = bpy.data.worlds.new("w"); sc.world = w; w.node_tree.nodes["Background"].inputs[1].default_value = 0.0
# ışıklı parçalar ayrı
obj = [o for o in GRUP[G]]; isikli_ = [o for o in obj if o.data.materials[0].name.startswith("isik")]; obj = [o for o in obj if o not in isikli_]
def birlestir(l, ad):
    if not l: return None
    bpy.ops.object.select_all(action='DESELECT')
    for o in l: o.select_set(True)
    bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = ad; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
o = birlestir(obj, G); oi = birlestir(isikli_, G+"_isik")
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
if G in ("duvar","duvar_sag","duvar_on_kapali","zemin","tavan"):   # yalnız odaya bakan yüzler
    bm = bmesh.new(); bm.from_mesh(o.data); mer = Vector((0,0,H/2))
    sil = [f for f in bm.faces if not ((mer - f.calc_center_median()).dot(f.normal) > 0.02 and (abs(f.normal.x) > 0.9 and abs(abs(f.calc_center_median().x)-W/2) < 0.01 or abs(f.normal.y) > 0.9 and abs(abs(f.calc_center_median().y)-D/2) < 0.01 or abs(f.normal.z) > 0.9)) and G != "tavan"]
    bmesh.ops.delete(bm, geom=sil, context='FACES'); bm.to_mesh(o.data); bm.free()
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=2.5/BOY); bpy.ops.object.mode_set(mode='OBJECT')
print("UV", round(time.time()-t0), "tri", sum(len(p.vertices)-2 for p in o.data.polygons), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 6; sc.cycles.max_bounces = 5; sc.cycles.use_denoising = False
def pis(ad, tip, spp, boy, uc=None, **k):
    t = time.time(); im = bpy.data.images.new(G+"_"+ad, boy, boy, float_buffer=(ad == "gi")); im.colorspace_settings.name = 'sRGB' if ad in ("renk","gi") else 'Non-Color'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n
        ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.get("P_orm")
            if e is None:
                e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_orm"; c = nt.nodes.new("ShaderNodeCombineColor"); ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 8; ao.inputs["Distance"].default_value = 0.5
                nt.links.new(ao.outputs["AO"], c.inputs[0])
                for i, a in ((1,"P_puruz"),(2,"P_metal")):
                    s = nt.nodes[a].inputs["Color"]
                    if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
                    else: c.inputs[i].default_value = s.default_value[0]
                nt.links.new(c.outputs[0], e.inputs["Color"])
            nt.links.new(e.outputs[0], ck.inputs[0])
        elif uc: nt.links.new(nt.nodes["P_"+uc].outputs[0], ck.inputs[0])
        else: nt.links.new(nt.nodes["BSDF"].outputs[0], ck.inputs[0])
    sc.cycles.samples = spp; bpy.ops.object.bake(type=tip, **k)
    im.filepath_raw = f"{OUT}/{G}_{ad}.{'exr' if ad == 'gi' else 'png'}"; im.file_format = 'OPEN_EXR' if ad == 'gi' else 'PNG'; im.save(); print("PIS", G, ad, round(time.time()-t), flush=True); return im
renk = pis("renk", 'EMIT', (3 if BOY > 3000 else 5), BOY, "renk"); orm = pis("orm", 'EMIT', (3 if BOY > 3000 else 5), BOY, "orm"); nor = pis("normal", 'NORMAL', (3 if BOY > 3000 else 5), BOY)
gi = None if yalniz else pis("gi", 'DIFFUSE', 24, GB, None, pass_filter={'INDIRECT','COLOR'})
# tek malzeme + GLB
m = bpy.data.materials.new(G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
def t(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
nt.links.new(t(renk).outputs[0], b.inputs["Base Color"]); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t(orm).outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"])
nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t(nor).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
o.data.materials.clear(); o.data.materials.append(m)
for p in o.data.polygons: p.material_index = 0
for a in ("loc","rnd"):
    for q in (o, oi):
        if q and a in q.data.attributes: q.data.attributes.remove(q.data.attributes[a])
if oi:
    for ms in oi.material_slots:
        k = ms.material.node_tree; bs = k.nodes["BSDF"]; k.links.new(bs.outputs[0], k.nodes["CIKIS"].inputs[0]); [k.links.remove(l) for l in list(bs.inputs["Normal"].links)]
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
if oi: oi.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True, export_tangents=False, export_apply=False)
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
