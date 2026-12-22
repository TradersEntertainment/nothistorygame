# isikla2.py <yer> <liste modülü> <grup,> <gi piksel> <spp> [sahne grupları,] : ortak malzemeli ağların (derle.py) ışığı → <yer>/out/<g>_is0/1/2.exr + _ao.png
#   Işık UV2 ("Isik") atlasına; RNM yönleri UV1'in teğet uzayında (oyunda kabartma karesi UV1'den okunur).
import sys, time, os, math
YER, LST = sys.argv[1:3]; KOK = "/root/is/blender/" + YER; sys.path[0:0] = [KOK, '/root/is/blender/kut', '/root/is/blender/buro', '/root/is/blender/yatak', '/root/is/blender/sokak', '/root/is/blender/garaj']
import bpy, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import isik
from kit import *
OUT = KOK + "/out/"; KUT = "/root/is/blender/kut/out/"; GR = sys.argv[3].split(","); GB = int(sys.argv[4]); SPP = int(sys.argv[5]); SAH = sys.argv[6].split(",") if len(sys.argv) > 6 else GR
sc = bpy.context.scene; t0 = time.time(); Y = [(math.sqrt(2/3), 0., 1/math.sqrt(3)), (-1/math.sqrt(6), 1/math.sqrt(2), 1/math.sqrt(3)), (-1/math.sqrt(6), -1/math.sqrt(2), 1/math.sqrt(3))]
src = open("/root/is/blender/isikla.py").read(); exec("def oidn(yol):" + src.split("def oidn(yol):")[1].split("\nfor a in GR:")[0])
OB = {}; MZ = {}
def mz(ad, esk):
    if ad in MZ: return MZ[ad]
    m = bpy.data.materials.new("s_"+ad); nt = m.node_tree; nt.nodes.clear(); ck = nt.nodes.new("ShaderNodeOutputMaterial"); ck.name = "CK"
    if ad.startswith("k_"):
        d = nt.nodes.new("ShaderNodeBsdfDiffuse"); tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = bpy.data.images.load(KUT + ad[2:] + "_renk.png", check_existing=True); uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "UVMap"; nt.links.new(uv.outputs[0], tr.inputs[0]); nt.links.new(tr.outputs[0], d.inputs[0])
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.name = "YON"; nm.uv_map = "UVMap"; nm.inputs["Color"].default_value = (0.5, 0.5, 1., 1.); d.name = "D"
    else:
        p = [n for n in esk.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0]; d = nt.nodes.new("ShaderNodeEmission"); d.inputs[0].default_value = p.inputs["Emission Color"].default_value; d.inputs[1].default_value = p.inputs["Emission Strength"].default_value
    nt.links.new(d.outputs[0], ck.inputs[0]); MZ[ad] = m; return m
for a in SAH:
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=OUT + a + ".glb"); y = [o for o in bpy.data.objects if o not in onc]; ms = [o for o in y if o.type == 'MESH']; [bpy.data.objects.remove(o) for o in y if o.type != 'MESH']
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in ms]; bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1: bpy.ops.object.join()
    o = ms[0]; u = o.data.uv_layers; u[0].name = "UVMap"; u[1].name = "Isik"; u.active = u["Isik"]; OB[a] = o
    if a in getattr(isik, "YER", {}): x, y_, zz, r = isik.YER[a]; o.matrix_world = C4 @ T((x, y_, zz)) @ R(0, r, 0) @ C4.inverted() @ o.matrix_world
    for s in o.material_slots: s.material = mz(s.material.name.split(".")[0], s.material)
isik.isiklar(sc)
if hasattr(isik, "kabuk"): isik.kabuk(sc)
sc.render.engine = 'CYCLES'; c = sc.cycles; c.use_adaptive_sampling = False; c.max_bounces = 6; c.use_denoising = False; c.samples = SPP; c.sample_clamp_indirect = 4.0; sc.render.bake.margin = 6
def hedef(o, im):
    for s in o.material_slots: nt = s.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n
for a in GR:
    o = OB[a]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    # AO: R geniş (0,35 m), G kuytu (0,08 m)
    t = time.time(); im = bpy.data.images.new(a+"ao", GB, GB); im.colorspace_settings.name = 'Non-Color'; hedef(o, im); esk = {}
    for s in o.material_slots:
        nt = s.material.node_tree; ck = nt.nodes["CK"]; esk[s.material.name] = ck.inputs[0].links[0].from_socket
        if "AOE" not in nt.nodes:
            e = nt.nodes.new("ShaderNodeEmission"); e.name = "AOE"; cc = nt.nodes.new("ShaderNodeCombineColor"); nt.links.new(cc.outputs[0], e.inputs[0]); cc.inputs[2].default_value = 0
            for i, u in enumerate((0.35, 0.08)): q = nt.nodes.new("ShaderNodeAmbientOcclusion"); q.samples = 16; q.inputs["Distance"].default_value = u; nt.links.new(q.outputs["AO"], cc.inputs[i])
        nt.links.new(nt.nodes["AOE"].outputs[0], ck.inputs[0])
    c.samples = 4; bpy.ops.object.bake(type='EMIT', uv_layer="Isik"); im.filepath_raw = f"{OUT}{a}_ao.png"; im.file_format = 'PNG'; im.save(); c.samples = SPP; print("AO", a, round(time.time()-t), flush=True)
    for s in o.material_slots: nt = s.material.node_tree; nt.links.new(esk[s.material.name], nt.nodes["CK"].inputs[0])
    for y in range(3):
        t = time.time(); im = bpy.data.images.new(f"{a}{y}", GB, GB, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; hedef(o, im)
        for s in o.material_slots:
            nt = s.material.node_tree; nm = nt.nodes.get("YON")
            if nm: nm.inputs["Color"].default_value = (*[v*0.5+0.5 for v in Y[y]], 1.0); nt.links.new(nm.outputs[0], nt.nodes["D"].inputs["Normal"])
        bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, uv_layer="Isik")
        A = np.empty(GB*GB*4, np.float32); im.pixels.foreach_get(A); A = np.clip(np.nan_to_num(A), 0., 200.); A[3::4] = 1.; im.pixels.foreach_set(A)
        yol = f"{OUT}{a}_is{y}.exr"; im.filepath_raw = yol; im.file_format = 'OPEN_EXR'; im.save(); B = A.reshape(-1, 4)[:, :3]; bpy.data.images.remove(im)
        t1 = time.time(); oidn(yol); print("ISIKLA2", YER, a, y, "sn", round(t1-t), "oidn", round(time.time()-t1), "ort", round(float(B.mean()), 4), "p90", np.percentile(B, 90).round(3), "enb", round(float(B.max()), 1), flush=True)
    for s in o.material_slots:
        nt = s.material.node_tree
        if "D" in nt.nodes: [nt.links.remove(l) for l in list(nt.nodes["D"].inputs["Normal"].links)]
print("ISIKLA2_BITTI", YER, round(time.time()-t0), flush=True)
