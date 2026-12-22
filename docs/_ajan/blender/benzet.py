# benzet.py <yer> <gruplar,> <kam,> <en> <ad:kazanc:dolguhex:dolgu:poz,...> : oyunun iç mekân malzemesini (KOD_IC: albedo × (pişmiş üç yön × kazanç + dolgu × AO)) Blender'da taklit eder;
#   oyun çekmeden ışık ayarı seçilir. Yansıma yok. AgX, görünüm "None" (Godot AGX gibi). Çıktı: <yer>/bz_<ad>_<kam>.png
import sys, os, math, time
Y, GR, KS, EN, AY = sys.argv[1:6]; sys.path[0:0] = ["/root/is/blender/"+Y, "/root/is/blender/kut", "/root/is/blender/buro", "/root/is/blender/yatak", "/root/is/blender/sokak", "/root/is/blender/garaj"]
import bpy, numpy as np; bpy.ops.wm.read_factory_settings(use_empty=True)
import isik; from kit import *
OUT = f"/root/is/blender/{Y}/out/"; sc = bpy.context.scene; KN = []; t0 = time.time()
if not hasattr(isik, "KAM"):
    b = open(f"/root/is/blender/{Y}/bak.py").read(); i = b.index("\nKAM=")+5; isik.KAM = eval(b[i:b.index("}", i)+1])
W = [(math.sqrt(2/3), 0., 1/math.sqrt(3)), (-1/math.sqrt(6), 1/math.sqrt(2), 1/math.sqrt(3)), (-1/math.sqrt(6), -1/math.sqrt(2), 1/math.sqrt(3))]
def mat(nt, op, *g):
    n = nt.nodes.new("ShaderNodeVectorMath"); n.operation = op; r = n.outputs[1] if op == "DOT_PRODUCT" else n.outputs[0]
    for i, v in enumerate(g):
        if isinstance(v, bpy.types.NodeSocket): nt.links.new(v, n.inputs["Scale"] if (op == "SCALE" and i) else n.inputs[i])
        elif op == "SCALE" and i: n.inputs["Scale"].default_value = v
        else: n.inputs[i].default_value = v
    return r
def sk(nt, op, a, b=0.):
    n = nt.nodes.new("ShaderNodeMath"); n.operation = op
    for i, v in enumerate((a, b)):
        if isinstance(v, bpy.types.NodeSocket): nt.links.new(v, n.inputs[i])
        else: n.inputs[i].default_value = v
    return n.outputs[0]
for a in GR.split(","):
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=OUT+a+".glb"); y = [o for o in bpy.data.objects if o not in onc]
    ms = [o for o in y if o.type == 'MESH']; [bpy.data.objects.remove(o) for o in y if o.type != 'MESH']
    for o in ms:
        for s in o.material_slots:
            if not any(n.type == 'TEX_IMAGE' for n in s.material.node_tree.nodes) or not os.path.exists(OUT+a+"_is0.exr"): continue
            m = bpy.data.materials.new("bz"+a); nt = m.node_tree; nt.nodes.clear()
            def dk(yol, ham):
                n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(yol, check_existing=True); n.image.colorspace_settings.name = 'Non-Color' if ham else 'sRGB'; return n.outputs[0]
            nm = mat(nt, "SUBTRACT", mat(nt, "SCALE", dk(OUT+a+"_normal.png", 1), 2.), (1., 1., 1.)); w = [sk(nt, "POWER", sk(nt, "MAXIMUM", mat(nt, "DOT_PRODUCT", nm, q), 0.), 2.) for q in W]
            top = None
            for i in range(3): p = mat(nt, "SCALE", dk(OUT+a+f"_is{i}.exr", 1), w[i]); top = p if top is None else mat(nt, "ADD", top, p)
            L = mat(nt, "SCALE", top, sk(nt, "DIVIDE", 1., sk(nt, "MAXIMUM", sk(nt, "ADD", sk(nt, "ADD", w[0], w[1]), w[2]), 1e-4)))
            kz = nt.nodes.new("ShaderNodeValue"); dl = nt.nodes.new("ShaderNodeRGB"); KN.append((kz, dl)); sp = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(dk(OUT+a+"_orm.png", 1), sp.inputs[0])
            L = mat(nt, "ADD", mat(nt, "SCALE", L, kz.outputs[0]), mat(nt, "SCALE", dl.outputs[0], sp.outputs[0])); r = mat(nt, "MULTIPLY", dk(OUT+a+"_renk.png", 0), L)
            if os.path.exists(OUT+a+"_yayin.exr"): r = mat(nt, "ADD", r, mat(nt, "SCALE", dk(OUT+a+"_yayin.exr", 1), 5.))
            e = nt.nodes.new("ShaderNodeEmission"); nt.links.new(r, e.inputs[0]); c = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(e.outputs[0], c.inputs[0]); s.material = m
    if a in getattr(isik, "YER", {}):
        x, y_, zz, r = isik.YER[a]
        for o in ms: o.matrix_world = C4@T((x, y_, zz))@R(0, r, 0)@C4.inverted()@o.matrix_world
print("KURULDU", round(time.time()-t0), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 6; sc.cycles.max_bounces = 0; sc.cycles.use_denoising = False; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'None'; sc.render.resolution_x = int(EN); sc.render.resolution_y = int(EN)*9//16
for ay in AY.split(","):
    ad, kaz, hx, dg, poz = ay.split(":"); lin = [((int(hx[i:i+2], 16)/255+.055)/1.055)**2.4 for i in (0, 2, 4)]
    for kz, dl in KN: kz.outputs[0].default_value = float(kaz); dl.outputs[0].default_value = (*[v*float(dg) for v in lin], 1)
    sc.view_settings.exposure = math.log2(float(poz))
    for k in KS.split(","):
        p, h, f = isik.KAM[k]; c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); c.clip_start = .02; ko = bpy.data.objects.new("k", c); sc.collection.objects.link(ko); A = C4@Vector(p); q = C4@Vector(h); ko.location = A; ko.rotation_euler = (q-A).to_track_quat('-Z', 'Y').to_euler(); sc.camera = ko
        sc.render.filepath = f"/root/is/blender/{Y}/bz_{ad}_{k}.png"; bpy.ops.render.render(write_still=True); print("KARE", ad, k, round(time.time()-t0), flush=True)
