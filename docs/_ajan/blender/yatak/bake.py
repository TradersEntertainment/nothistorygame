# bake.py <grup> <boy> <gi> <spp> : yatak odası grubunu pişirir (renk/ORM/normal + bütün ışık) → out/<grup>.glb + _gi.exr
import sys, time, os; sys.path.insert(0,'/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, math, numpy as np
from kit import *
from isik import isiklar
G, BOY, GB, SPP = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]); OUT = "/root/is/blender/yatak/out"; sc = bpy.context.scene; t0 = time.time()
TEK = G in ("telefon","terlik"); (oda.telefon() if G == "telefon" else (oda.sokak2.terlik() if G == "terlik" else oda.hepsi()))
def birlestir(l, ad):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = ad; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
TUM = {a: birlestir(l, a) for a, l in GRUP.items() if l}; o = TUM[G]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
if not TEK: isiklar(sc)
else: w = bpy.data.worlds.new("w"); sc.world = w; w.node_tree.nodes["Background"].inputs[1].default_value = 0.
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=2.0/BOY); bpy.ops.object.mode_set(mode='OBJECT')
print("UV", G, round(time.time()-t0), "tri", sum(len(p.vertices)-2 for p in o.data.polygons), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 6; sc.cycles.max_bounces = 4; sc.cycles.use_denoising = False
def pis(ad, tip, spp, boy, uc=None, **k):
    t = time.time(); fl = ad in ("gi","isik"); im = bpy.data.images.new(G+"_"+ad, boy, boy, float_buffer=fl); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.get("P_orm")
            if e is None:
                e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_orm"; c = nt.nodes.new("ShaderNodeCombineColor"); ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 8; ao.inputs["Distance"].default_value = 0.35; nt.links.new(ao.outputs["AO"], c.inputs[0])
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
if os.environ.get("MOD") == "yayin":      # yalnız ışıyan yüzeyler (saat rakamı, ekran): out/<grup>_yayin.exr
    im = pis("isik",'EMIT',4,GB,"isik"); im.filepath_raw = f"{OUT}/{G}_yayin.exr"; im.file_format = 'OPEN_EXR'; im.save()
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{OUT}/{G}.glb"); y = [q for q in bpy.data.objects if q not in onc and q.type == 'MESH'][0]
    U = lambda q: (lambda v: (q.data.uv_layers[0].data.foreach_get("uv", v), v)[1])(np.empty(len(q.data.loops)*2, np.float32)); a, b = U(o), U(y)
    print("YAYIN", G, "uv ayni mi", len(a) == len(b), a.reshape(-1,2).mean(0), b.reshape(-1,2).mean(0), "ilk", a[:4], b[:4], flush=True); sys.exit()
renk = pis("renk",'EMIT',5,BOY,"renk"); orm = pis("orm",'EMIT',4,BOY,"orm"); nor = pis("normal",'NORMAL',4,BOY); 
# ışık: odanın öbür grupları ortalama renkte sade malzeme (AO/pah ışınları olmadan), bu grup pişmiş dokusuyla
if not TEK and GB > 0:
    isik = pis("isik",'EMIT',4,GB,"isik")
    def ort(m):
        b = m.node_tree.nodes["BSDF"].inputs["Base Color"]
        if not b.is_linked: return tuple(b.default_value)
        n = [x.default_value for q in m.node_tree.nodes if q.type == 'MIX' for x in (q.inputs[6],q.inputs[7]) if not x.is_linked]; return tuple(sum(float(x[i]) for x in n[:2])/max(1,len(n[:2])) for i in range(3))+(1,)
    for a, q in TUM.items():
        if a == G: continue
        for ms in q.material_slots:
            r = ort(ms.material); ey = ms.material.node_tree.nodes["BSDF"].inputs["Emission Strength"].default_value; y = bpy.data.materials.new("s"); nt = y.node_tree; nt.nodes.clear(); c = nt.nodes.new("ShaderNodeOutputMaterial"); d = nt.nodes.new("ShaderNodeBsdfDiffuse"); d.inputs[0].default_value = r; nt.links.new(d.outputs[0], c.inputs[0]); ms.material = y
    sade = bpy.data.materials.new("sade"); nt = sade.node_tree; nt.nodes.clear(); ck = nt.nodes.new("ShaderNodeOutputMaterial"); ck.name = "CIKIS"; bs = nt.nodes.new("ShaderNodeBsdfDiffuse"); bs.name = "BSDF"; tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = renk; nm_ = nt.nodes.new("ShaderNodeNormalMap"); tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = nor; nt.links.new(tn.outputs[0], nm_.inputs["Color"]); nt.links.new(nm_.outputs[0], bs.inputs["Normal"]); nt.links.new(tr.outputs[0], bs.inputs[0]); nt.links.new(bs.outputs[0], ck.inputs[0])
    o.data.materials.clear(); o.data.materials.append(sade)
    for p in o.data.polygons: p.material_index = 0
    gi = pis("gi",'DIFFUSE',SPP,GB,None,pass_filter={'DIRECT','INDIRECT','COLOR'})
    def al(im): a = np.empty(GB*GB*4,np.float32); im.pixels.foreach_get(a); return a.reshape(GB,GB,4)[:,:,:3]
    from scipy.ndimage import median_filter, gaussian_filter
    a = al(gi); e = al(isik); L = a.mean(2); ml = median_filter(L,5); m = np.stack([median_filter(a[:,:,c],5) for c in range(3)],2); a = np.where((L > ml*1.6+0.003)[:,:,None],m,a); dl = (a.sum(2) > 1e-7).astype(np.float32); s = 0.8; g = gaussian_filter(dl,s); a = np.stack([gaussian_filter(a[:,:,c]*dl,s) for c in range(3)],2)/np.maximum(g,1e-3)[:,:,None]; a[g < 1e-3] = 0
    top = a+e*6.; q = bpy.data.images.new('t',GB,GB,float_buffer=True); q.colorspace_settings.name = 'Non-Color'; q.pixels.foreach_set(np.dstack([top,np.ones((GB,GB),np.float32)]).astype(np.float32).ravel()); q.filepath_raw = f"{OUT}/{G}_gi.exr"; q.file_format = 'OPEN_EXR'; q.save(); print("ISIK", G, "ort", round(float(a.mean()),4), "enb", round(float(top.max()),2), flush=True)
m = bpy.data.materials.new(G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
def t(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
nt.links.new(t(renk).outputs[0], b.inputs["Base Color"]); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t(orm).outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"]); nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t(nor).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
o.data.materials.clear(); o.data.materials.append(m)
for p in o.data.polygons: p.material_index = 0
for x in ("loc","rnd"):
    if x in o.data.attributes: o.data.attributes.remove(o.data.attributes[x])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True, export_tangents=False, export_apply=False)
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
