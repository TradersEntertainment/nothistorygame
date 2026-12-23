# doku.py <grup> <boy> [aci] : modülü kurar, yoğunluk ağırlıklı UV açar, köşe normalini ağırlıklar, renk/ORM/normal pişirir → out/<grup>.glb + png + <grup>.blend (işaretli ağ, ışık pişirmesi için) + <grup>.json (iç lambalar)
import sys, time, os, json; sys.path[0:0] = ['/root/is/blender/sokak','/root/is/blender']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import numpy as np, math, importlib
import sokak as S, sokak2, araba, isaret, agirlikli_bl
for _m in ("bina","esya","uzak"):
    if os.path.exists(f"/root/is/blender/sokak/{_m}.py"): importlib.import_module(_m)
from kit import *
G, BOY = sys.argv[1], int(sys.argv[2]); OUT = os.environ.get("CIK","/root/is/blender/sokak/out"); os.makedirs(OUT,exist_ok=True); sc = bpy.context.scene; t0 = time.time(); S.BINA[G]()
w = bpy.data.worlds.new("w"); sc.world = w
def birlestir(l, ad):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = ad; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
def disa(o, ad, mal):
    o.data.materials.clear(); o.data.materials.append(mal); [setattr(p,'material_index',0) for p in o.data.polygons]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{ad}.glb", use_selection=True, export_format='GLB', export_image_format='NONE', export_yup=True, export_tangents=False, export_apply=False)
if GRUP.get(G+"_cam"):      # cam: dokusuz, düz normalli ayrı ağ
    c = birlestir(GRUP[G+"_cam"], G+"_cam"); 
    for a in [x.name for x in c.data.attributes if x.name in ("loc","rnd")]: c.data.attributes.remove(c.data.attributes[a])
    if not c.data.uv_layers: c.data.uv_layers.new(name="UVMap")
    disa(c, G+"_cam", bpy.data.materials.new(G+"_cam")); bpy.data.objects.remove(c)
o = birlestir(GRUP[G], G); me = o.data
if G == "zemin":      # dokusu dünyadan izdüşer
    agirlikli_bl.uygula(o,40.); [me.attributes.remove(me.attributes[x]) for x in ("loc","rnd","yog","yid") if x in me.attributes]; me.name = G; bpy.data.libraries.write(f"{OUT}/{G}.blend",{me},compress=False); json.dump([],open(f"{OUT}/{G}.json","w")); print("BITTI zemin",len(me.polygons)); sys.exit()
YP = np.zeros(len(me.vertices),np.float32); me.attributes["yid"].data.foreach_get("value",YP) if "yid" in me.attributes else None; YP = np.round(YP).astype(int)      # ağaç yaprağı: 4*sıra+köşe
def sec():      # açılacak yüzler: yaprak ızgaraya elle dizilir, gerisi pakete girer
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='SELECT')
    if YP.any(): bpy.ops.object.mode_set(mode='OBJECT'); me.polygons.foreach_set("select",[bool(YP[p.vertices[0]] == 0) for p in me.polygons]); bpy.ops.object.mode_set(mode='EDIT')
sec(); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
if "yog" in me.attributes:      # yoğunluk: köşenin UV'si, yüzün çarpanıyla başlangıca göre ölçeklenir (adalar sonra yeniden paketlenir; ada içinde çarpan sabit)
    y = np.zeros(len(me.vertices),np.float32); me.attributes["yog"].data.foreach_get("value",y); y[y <= 0] = 1.; li = np.empty(len(me.loops),np.int32); me.loops.foreach_get("vertex_index",li); uv = np.empty(len(me.loops)*2,np.float32); me.uv_layers.active.uv.foreach_get("vector",uv); uv = uv.reshape(-1,2)*y[li][:,None]; me.uv_layers.active.uv.foreach_set("vector",uv.ravel())
sec(); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=(2.0 if BOY > 600 else 1.5)/BOY); bpy.ops.object.mode_set(mode='OBJECT')
if YP.any():      # gerisi sol alt çeyreğe; yapraklar kalan L biçimine, komşu yaprak komşu hücreye
    li = np.empty(len(me.loops),np.int32); me.loops.foreach_get("vertex_index",li); uv = np.empty(len(me.loops)*2,np.float32); me.uv_layers.active.uv.foreach_get("vector",uv); uv = uv.reshape(-1,2)*0.496; q = YP[li]; m = q > 0; i = q[m]//4-1; k = q[m]%4; n = int(i.max())+1; c = int(math.ceil(math.sqrt(n/0.74)/2)*2); H = [(x if r%2 == 0 else c-1-x if r < c//2 else c//2+c-1-x,c-1-r) for r in range(c) for x in (range(c) if r < c//2 else range(c//2,c))]; H = np.array(H[:n],np.float32); e = 0.08; K = np.array([(e,e),(e,1-e),(1-e,1-e),(1-e,e)],np.float32); assert len(H) == n; uv[m] = (H[i]+K[k])/c; me.uv_layers.active.uv.foreach_set("vector",uv.ravel()); print("YAPRAK",n,"hücre",round(BOY/c,1),"texel",flush=True)
_o = agirlikli_bl.sapma(o); agirlikli_bl.uygula(o, float(sys.argv[3]) if len(sys.argv) > 3 else 50.); print('NORMAL', G, 'sapma %.1f -> %.1f derece' % (_o, agirlikli_bl.sapma(o)), flush=True)
print("UV", G, round(time.time()-t0), "tri", sum(len(p.vertices)-2 for p in me.polygons), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 8; sc.cycles.max_bounces = 1; sc.cycles.use_denoising = False; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get("IPLIK","4"))
def pis(ad, tip, spp, uc=None):
    t = time.time(); im = bpy.data.images.new(G+"_"+ad, BOY, BOY); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.new("ShaderNodeEmission"); c = nt.nodes.new("ShaderNodeCombineColor"); ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 6; ao.inputs["Distance"].default_value = 0.6; nt.links.new(ao.outputs["AO"], c.inputs[0])
            for i, a in ((1,"P_puruz"),(2,"P_metal")):
                s = nt.nodes[a].inputs["Color"]
                if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
                else: c.inputs[i].default_value = s.default_value[0]
            nt.links.new(c.outputs[0], e.inputs["Color"]); nt.links.new(e.outputs[0], ck.inputs[0])
        elif uc: nt.links.new(nt.nodes["P_"+uc].outputs[0], ck.inputs[0])
        else: nt.links.new(nt.nodes["BSDF"].outputs[0], ck.inputs[0])
    sc.cycles.samples = spp; bpy.ops.object.bake(type=tip); im.filepath_raw = f"{OUT}/{G}_{ad}.png"; im.file_format = 'PNG'; im.save(); print("PIS", G, ad, round(time.time()-t), flush=True); return im
SP = int(os.environ.get("SPP","4")); renk = pis("renk",'EMIT',SP,"renk")
if not os.environ.get("YALNIZ_RENK"): pis("orm",'EMIT',SP,"orm"); pis("normal",'NORMAL',max(3,SP-1))      # YALNIZ_RENK=1: değişmeyen grup, yalnız ışık hesabında komşu olacak
for x in ("loc","rnd","yog","yid"):
    if x in me.attributes: me.attributes.remove(me.attributes[x])
m = bpy.data.materials.new("m_"+G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]; n = nt.nodes.new("ShaderNodeTexImage"); n.image = renk; nt.links.new(n.outputs[0], b.inputs["Base Color"]); disa(o, G, m)
me.name = G; bpy.data.libraries.write(f"{OUT}/{G}.blend", {me}, compress=False); json.dump(isaret.ISIK.get(G,[]), open(f"{OUT}/{G}.json","w"))
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
