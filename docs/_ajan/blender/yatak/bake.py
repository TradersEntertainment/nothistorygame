# bake.py <grup> <boy> [aoboy] : yatak odası grubunun renk/ORM/normal/ışıma atlasları → out/<grup>.glb (+ _yayin.exr). Işık ../isikla.py'de.
#   Kumaş ağları hazır açılımla (tek ada), gerisi smart_project; "yog" yüz özniteliği doku yoğunluğu çarpanı; kuytu gölgesi (AO) ayrı pişer, OIDN ile temizlenir.
import sys, time, os; sys.path[0:0] = ['/root/is/blender/yatak', '/root/is/blender']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, math, numpy as np, bmesh, agirlikli_bl
from kit import *
from temizle import oidn, doldur
G, BOY = sys.argv[1], int(sys.argv[2]); AOB = int(sys.argv[3]) if len(sys.argv) > 3 else max(256, BOY//2); OUT = "/root/is/blender/yatak/out"; os.makedirs(OUT, exist_ok=True); sc = bpy.context.scene; t0 = time.time(); TEK = G in ("telefon", "terlik"); getattr(oda, G)() if TEK else oda.hepsi()
def birlestir(l, ad):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = ad; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
# üçgen bütçesi: sık ama yuvarlak parçalar biçimi bozmadan seyreltilir (dış çizgi ağın kendisinden, ince ayrıntı normalden)
SEYREK = dict(mont=.42, canta=.5, takim=.75, boru=.42, perde_sag=.65, orgu=.44, torna=.60, yumru=.60, kilim=.60, battaniye_ic=.5, ceket_ic=.45, perde_sol_ic=.5, perde_sag_ic=.5, cam_gomlek_ic=.5, cam_havlu_ic=.5, cam_tisort_ic=.5, yastik_ic=.5, sacak=.6, loft=.58, semsiye=.72, yaprak=.8, kol_ic=.5)      # desenli kumaş seyreltilmez: açılım kayar, şerit zikzaklanır
for l in GRUP.values():
    for q in l:
        k = SEYREK.get(q.name.split(".")[0])
        if k: d = q.modifiers.new("d", 'DECIMATE'); d.ratio = k; d.use_collapse_triangulate = False
TUM = {a: birlestir(l, a) for a, l in GRUP.items() if l}; o = TUM[G]; me = o.data
# UV: hazır açılımlı yüzler (kum=1) kalır, gerisi açı projeksiyonu; eşit yoğunluk, sonra yog çarpanı, sonra paket
if "UVMap" not in me.uv_layers: me.uv_layers.new(name="UVMap")
me.uv_layers.active = me.uv_layers["UVMap"]; kum = np.zeros(len(me.polygons), np.int32)
if "kum" in me.attributes: me.attributes["kum"].data.foreach_get("value", kum)
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
bpy.ops.object.mode_set(mode='EDIT'); bpy.context.tool_settings.mesh_select_mode = (False, False, True); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
me.polygons.foreach_set("select", (kum == 0)); bpy.ops.object.mode_set(mode='EDIT')
if (kum == 0).any(): bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
if "yog" in me.attributes:
    y = np.ones(len(me.polygons), np.float32); me.attributes["yog"].data.foreach_get("value", y); n = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("loop_total", n); uv = np.empty(len(me.loops)*2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)*np.repeat(np.maximum(y, .05), n)[:, None]; me.uv_layers.active.data.foreach_set("uv", uv.ravel())
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin={"zemin": 6., "oda": 5.}.get(G, 3.5)/4096 if BOY >= 1024 else 2./BOY); bpy.ops.object.mode_set(mode='OBJECT')
_o = agirlikli_bl.sapma(o); agirlikli_bl.uygula(o, serbest=set(np.nonzero(kum)[0].tolist())); print('NORMAL', G, 'sapma %.1f -> %.1f derece' % (_o, agirlikli_bl.sapma(o)), flush=True)
uv = np.empty(len(me.loops)*2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); dolu = sum(.5*abs(sum(uv[i][0]*uv[j][1]-uv[j][0]*uv[i][1] for i, j in zip(p.loop_indices, list(p.loop_indices)[1:]+[p.loop_start]))) for p in me.polygons)
print("UV", G, round(time.time()-t0), "tri", sum(len(p.vertices)-2 for p in me.polygons), "doluluk %.2f" % dolu, "px/m %d" % (BOY*math.sqrt(dolu/max(1e-9, sum(p.area for p in me.polygons)))), flush=True)
for a, q in TUM.items():      # öbür gruplar yalnız kuytu gölgesine girer: malzemeleri sade
    if a != G: q.data.materials.clear()
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 8; sc.cycles.max_bounces = 2; sc.cycles.use_denoising = False
def ucla(uc):
    for ms in o.material_slots: nt = ms.material.node_tree; ck = nt.nodes["CIKIS"]; nt.links.new(nt.nodes[uc if uc == "BSDF" else "P_"+uc].outputs[0], ck.inputs[0])
def pis(ad, tip, spp, boy, uc=None, **k):
    t = time.time(); fl = ad in ("yayin", "ao"); im = bpy.data.images.new(G+"_"+ad, boy, boy, float_buffer=fl); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n
        if uc == "orm" and "P_orm" not in nt.nodes:
            e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_orm"; c = nt.nodes.new("ShaderNodeCombineColor"); c.inputs[0].default_value = 1.
            for i, a in ((1, "P_puruz"), (2, "P_metal")):
                s = nt.nodes[a].inputs["Color"]
                if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
                else: c.inputs[i].default_value = s.default_value[0]
            nt.links.new(c.outputs[0], e.inputs["Color"])
        if uc == "ao" and "P_ao" not in nt.nodes: e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_ao"; ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 16; ao.inputs["Distance"].default_value = .30; nt.links.new(ao.outputs["AO"], e.inputs["Color"])
    ucla(uc or "BSDF"); sc.cycles.samples = spp; bpy.ops.object.bake(type=tip, **k)
    if fl: im.filepath_raw = f"{OUT}/{G}_{ad}.exr"; im.file_format = 'OPEN_EXR'
    print("PIS", G, ad, round(time.time()-t), flush=True); return im
def oku(im): a = np.empty(len(im.pixels), np.float32); im.pixels.foreach_get(a); return a.reshape(im.size[1], im.size[0], 4)
def yaz(im, a):
    a[:, :, :3] = doldur(a[:, :, :3], DOLU); a[:, :, 3] = 1.; im.pixels.foreach_set(a.astype(np.float32).ravel()); im.filepath_raw = f"{OUT}/{im.name}.png"; im.file_format = 'PNG'; im.save()
renk = pis("renk", 'EMIT', 5 if BOY < 3000 else 3, BOY, "renk"); orm = pis("orm", 'EMIT', 3, BOY, "orm"); nor = pis("normal", 'NORMAL', 4, BOY); from scipy.ndimage import binary_erosion; DOLU = binary_erosion((oku(orm)[:, :, 0] > .5) & (oku(renk)[:, :, :3].max(2) > .03), iterations=2); _n = oku(nor); _n[_n[:, :, 2] < .55] = (.5, .5, 1., 1.); yaz(nor, _n)      # dar kıvrımda ters dönen köşe normali: düz say
if TEK: ao = None; yaz(renk, oku(renk)); yaz(orm, oku(orm))
else:
    aoi = pis("ao", 'EMIT', 6, AOB, "ao"); aoi.save(); oidn(f"{OUT}/{G}_ao.exr"); ai = bpy.data.images.load(f"{OUT}/{G}_ao.exr"); ai.colorspace_settings.name = 'Non-Color'; A = oku(ai)[:, :, 0]; os.remove(f"{OUT}/{G}_ao.exr")
    from scipy.ndimage import zoom, median_filter; rr = BOY//AOB; ML = DOLU.reshape(AOB, rr, AOB, rr).mean((1, 3)) > .55; A = doldur(np.repeat(A[:, :, None], 3, 2), ML)[:, :, 0]; A = median_filter(A, 3)      # dar ada dışındaki siyahı okumasın (petekte tırnak izi gibi çizik)
    A = np.clip(zoom(A, BOY/AOB, order=1), 0, 1)
    a = oku(renk); k = np.clip((.44-A)/.40, 0, 1)**1.5; a[:, :, :3] *= (1-(.24 if G != 'ortu' else .12)*k)[:, :, None]; yaz(renk, a); a = oku(orm); a[:, :, 0] = .18+.82*A; yaz(orm, a)      # kuytuya ince kir
yay = pis("yayin", 'EMIT', 3, max(64, BOY//4), "isik"); a = oku(yay)[:, :, :3]; f = f"{OUT}/{G}_yayin.exr"
if a.max() > .01: yay.save()
elif os.path.exists(f): os.remove(f)
m = bpy.data.materials.new(G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
def t(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
nt.links.new(t(renk).outputs[0], b.inputs["Base Color"]); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t(orm).outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"]); nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t(nor).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
me.materials.clear(); me.materials.append(m)
for p in me.polygons: p.material_index = 0
for x in ("loc", "rnd", "resuv", "yog", "kum"):
    if x in me.attributes: me.attributes.remove(me.attributes[x])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True, export_tangents=False, export_apply=False)
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
