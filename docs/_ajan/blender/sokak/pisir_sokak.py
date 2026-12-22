# pisir_sokak.py <grup> <boy> [gi_boy] [spp] : sokak modülünü birleştirir, UV açar, renk/ORM/normal + ışık (kendi pencereleri, vitrin, gece göğü) pişirir → out/<grup>.glb + _gi.exr
import sys, time, os; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import numpy as np, math
import sokak as S, sokak2, yerlesim
from kit import *
G, BOY = sys.argv[1], int(sys.argv[2]); GB = int(sys.argv[3]) if len(sys.argv) > 3 else BOY//2; SPP = int(sys.argv[4]) if len(sys.argv) > 4 else 48
OUT = "/root/is/blender/sokak/out"; sc = bpy.context.scene; t0 = time.time(); BAG = G in ("yol","kaldirim")
if BAG: import pismis; pismis.kur(sc, atla=("araba","araba2","agac","kablolar","yol","kaldirim"), lamba=False)
S.BINA["yol" if BAG else G]()
obj = GRUP[G]
w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (*S.z.hx("3a5078"),1); b.inputs[1].default_value = 0.10
bpy.ops.object.select_all(action='DESELECT')
for o in obj:
    if o.name not in sc.collection.objects: sc.collection.objects.link(o)
    o.select_set(True)
bpy.context.view_layer.objects.active = obj[0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = G; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=2.0/BOY); bpy.ops.object.mode_set(mode='OBJECT')
print("UV", G, round(time.time()-t0), "tri", sum(len(p.vertices)-2 for p in o.data.polygons), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 6; sc.cycles.max_bounces = 3; sc.cycles.use_denoising = False
def pis(ad, tip, spp, boy, uc=None, **k):
    t = time.time(); fl = ad in ("gi","isik"); im = bpy.data.images.new(G+"_"+ad, boy, boy, float_buffer=fl); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.get("P_orm")
            if e is None:
                e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_orm"; c = nt.nodes.new("ShaderNodeCombineColor"); ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 8; ao.inputs["Distance"].default_value = 0.8; nt.links.new(ao.outputs["AO"], c.inputs[0])
                for i, a in ((1,"P_puruz"),(2,"P_metal")):
                    s = nt.nodes[a].inputs["Color"]
                    if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
                    else: c.inputs[i].default_value = s.default_value[0]
                nt.links.new(c.outputs[0], e.inputs["Color"])
            nt.links.new(e.outputs[0], ck.inputs[0])
        elif uc: nt.links.new(nt.nodes["P_"+uc].outputs[0], ck.inputs[0])
        else: nt.links.new(nt.nodes["BSDF"].outputs[0], ck.inputs[0])
    sc.cycles.samples = spp; bpy.ops.object.bake(type=tip, **k)
    if not fl: im.filepath_raw = f"{OUT}/{G}_{ad}.png"; im.file_format = 'PNG'; im.save()
    print("PIS", G, ad, round(time.time()-t), flush=True); return im
renk = pis("renk",'EMIT',5,BOY,"renk"); orm = pis("orm",'EMIT',5,BOY,"orm"); nor = pis("normal",'NORMAL',4,BOY)
isik = pis("isik",'EMIT',4,GB)
sade = bpy.data.materials.new("sade"); nt = sade.node_tree; nt.nodes.clear(); ck = nt.nodes.new("ShaderNodeOutputMaterial"); ck.name = "CIKIS"; bs = nt.nodes.new("ShaderNodeBsdfDiffuse"); bs.name = "BSDF_"; tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = renk; ti = nt.nodes.new("ShaderNodeTexImage"); ti.image = isik; em = nt.nodes.new("ShaderNodeEmission"); ad_ = nt.nodes.new("ShaderNodeAddShader"); ad_.name = "BSDF"
nt.links.new(tr.outputs[0], bs.inputs[0]); nt.links.new(ti.outputs[0], em.inputs[0]); nt.links.new(bs.outputs[0], ad_.inputs[0]); nt.links.new(em.outputs[0], ad_.inputs[1])
o.data.materials.clear(); o.data.materials.append(sade)
for p in o.data.polygons: p.material_index = 0
gi = pis("gi",'DIFFUSE',SPP,GB,None,pass_filter={'DIRECT','INDIRECT','COLOR'})
def al(im): a = np.empty(GB*GB*4,np.float32); im.pixels.foreach_get(a); return a.reshape(GB,GB,4)[:,:,:3]
from scipy.ndimage import median_filter, gaussian_filter
a = al(gi); e = al(isik); L = a.mean(2); ml = median_filter(L,5); m = np.stack([median_filter(a[:,:,c],5) for c in range(3)],2); a = np.where((L > ml*1.5+0.004)[:,:,None],m,a); dl = (a.sum(2) > 1e-7).astype(np.float32); s = 1.1; g = gaussian_filter(dl,s); a = np.stack([gaussian_filter(a[:,:,c]*dl,s) for c in range(3)],2)/np.maximum(g,1e-3)[:,:,None]; a[g < 1e-3] = 0
top = a+e; q = bpy.data.images.new('t',GB,GB,float_buffer=True); q.colorspace_settings.name = 'Non-Color'; q.pixels.foreach_set(np.dstack([top,np.ones((GB,GB),np.float32)]).astype(np.float32).ravel()); sc.render.image_settings.file_format = 'OPEN_EXR'; q.filepath_raw = f"{OUT}/{G}_gi.exr"; q.file_format = 'OPEN_EXR'; q.save(); print("ISIK", G, "ort", round(float(a.mean()),4), "enb", round(float(top.max()),2), flush=True)
m = bpy.data.materials.new(G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
def t(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
nt.links.new(t(renk).outputs[0], b.inputs["Base Color"]); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t(orm).outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"]); nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t(nor).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
o.data.materials.clear(); o.data.materials.append(m)
for p in o.data.polygons: p.material_index = 0
for x in ("loc","rnd"):
    if x in o.data.attributes: o.data.attributes.remove(o.data.attributes[x])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=88, export_yup=True, export_tangents=False, export_apply=False)
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
