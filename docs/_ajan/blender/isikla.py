# isikla.py <yer> <gruplar,> <gi> <spp> [sahne grupları,] : pişmiş dokulu parçaların (out/<ad>.glb) ışığını pişirir.
#   Teğet uzayda üç yöne (RNM) ayrı ışık: out/<ad>_is0/1/2.exr (albedosuz) → oyunda kabartma pişmiş ışıkta da görünür.
#   <yer>/isik.py: isiklar(sc) + (varsa) kabuk(): dışarıdan sızmayı kesen örtü. OIDN: Blender'ın Denoise düğümü.
import sys, time, os, math
YER = sys.argv[1]; KOK = "/root/is/blender/" + YER
sys.path.insert(0, KOK); sys.path[1:1] = ["/root/is/blender/sokak", "/root/is/blender/garaj"]
import bpy, numpy as np
if os.environ.get('GRUPLU') and sys.argv[2].split(',')[0] in ('cita','dosya','kapsul','kure') and not os.environ.get('HEPSI'): print('ATLANDI', sys.argv[2]); sys.exit()
bpy.ops.wm.read_factory_settings(use_empty=True)
os.environ.get('GRUPLU') and os.environ.setdefault('HAM', '1')      # gruplar ağırlıksız pişer
import isik
OUT = KOK + "/out/"; GR = sys.argv[2].split(","); GB = int(sys.argv[3]); SPP = int(sys.argv[4])
SAH = sys.argv[5].split(",") if len(sys.argv) > 5 else GR
sc = bpy.context.scene; t0 = time.time()
Y = [(math.sqrt(2/3), 0., 1/math.sqrt(3)), (-1/math.sqrt(6), 1/math.sqrt(2), 1/math.sqrt(3)), (-1/math.sqrt(6), -1/math.sqrt(2), 1/math.sqrt(3))]
OB = {}
for a in SAH:
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=OUT + a + ".glb"); y = [o for o in bpy.data.objects if o not in onc]
    for o in [o for o in y if o.type != 'MESH']: bpy.data.objects.remove(o)
    ms = [o for o in y if o.name in bpy.data.objects and o.type == 'MESH']
    for o in ms:
        for i, s in enumerate(o.material_slots):
            nt0 = s.material.node_tree; p = [n for n in nt0.nodes if n.type == 'BSDF_PRINCIPLED'][0]; b = p.inputs["Base Color"]
            m = bpy.data.materials.new("s" + a); nt = m.node_tree; nt.nodes.clear(); ck = nt.nodes.new("ShaderNodeOutputMaterial")
            if b.is_linked:
                src = b.links[0].from_node
                while src.type != 'TEX_IMAGE': src = [i.links[0].from_node for i in src.inputs if i.is_linked][0]
                d = nt.nodes.new("ShaderNodeBsdfDiffuse"); tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = src.image; nt.links.new(tr.outputs[0], d.inputs[0])
                if os.path.exists(OUT + a + "_yayin.exr"):      # ışıyan atlas: komşularını aydınlatır, kendi pişmesine girmez
                    ey = nt.nodes.new("ShaderNodeEmission"); ty = nt.nodes.new("ShaderNodeTexImage"); ty.image = bpy.data.images.load(OUT + a + "_yayin.exr"); ty.image.colorspace_settings.name = 'Non-Color'; nt.links.new(ty.outputs[0], ey.inputs[0]); tp = nt.nodes.new("ShaderNodeAddShader"); nt.links.new(d.outputs[0], tp.inputs[0]); nt.links.new(ey.outputs[0], tp.inputs[1])
                nm = nt.nodes.new("ShaderNodeNormalMap"); nm.name = "YON"; nm.inputs["Color"].default_value = (0.5, 0.5, 1.0, 1.0)
            else:
                d = nt.nodes.new("ShaderNodeEmission"); d.inputs[0].default_value = p.inputs["Emission Color"].default_value; d.inputs[1].default_value = p.inputs["Emission Strength"].default_value
            tp = [n for n in nt.nodes if n.type == 'ADD_SHADER']; nt.links.new((tp[0] if tp else d).outputs[0], ck.inputs[0]); s.material = m
    if a in getattr(isik, "YER", {}):
        x, y_, zz, r = isik.YER[a]
        for o in ms: o.matrix_world = isik.C4 @ isik.T((x, y_, zz)) @ isik.R(0, r, 0) @ isik.C4.inverted() @ o.matrix_world
    OB[a] = [o for o in ms if any(n.type == 'TEX_IMAGE' for s in o.material_slots for n in s.material.node_tree.nodes)][0]
isik.isiklar(sc)
if hasattr(isik, "kabuk"): isik.kabuk(sc)
LAMBA = [o for o in sc.objects if o.type == "LIGHT"]; CANLI = [LAMBA[i] for i in getattr(isik, "CANLI", [])]; ISIYAN = [n for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes if n.type == "EMISSION"]
GRUPLU = [g for g in os.environ.get('GRUPLU', '').split(',') if g]; GRUPLU = list(isik.GRUPLAR) if GRUPLU == ['hepsi'] else GRUPLU; DUNYA = sc.world.node_tree.nodes['Background'].inputs[1].default_value; ISIYAN_ = [(n, n.inputs[1].default_value) for n in ISIYAN]
sc.render.engine = 'CYCLES'; c = sc.cycles; c.use_adaptive_sampling = False; c.max_bounces = int(os.environ.get("SEKME", "6")); c.use_denoising = False; c.samples = SPP; c.sample_clamp_indirect = 4.0; sc.render.bake.margin = 8; sc.render.bake.margin_type = 'EXTEND'

def oidn(yol):
    """yol: .exr (Non-Color) yerinde temizlenir"""
    s2 = bpy.data.scenes.new("t"); g = bpy.data.node_groups.new("c", "CompositorNodeTree"); g.interface.new_socket("Image", in_out='OUTPUT', socket_type='NodeSocketColor')
    im = bpy.data.images.load(yol, check_existing=False); im.colorspace_settings.name = 'Linear Rec.709'
    n = g.nodes.new("CompositorNodeImage"); n.image = im; d = g.nodes.new("CompositorNodeDenoise"); q = g.nodes.new("NodeGroupOutput")
    g.links.new(n.outputs["Image"], d.inputs["Image"]); g.links.new(d.outputs[0], q.inputs[0]); s2.compositing_node_group = g
    s2.render.engine = 'CYCLES'; s2.cycles.samples = 1; s2.render.compositor_device = 'CPU'; s2.render.resolution_x, s2.render.resolution_y = im.size; s2.render.resolution_percentage = 100; s2.render.use_compositing = True
    k = bpy.data.objects.new("k", bpy.data.cameras.new("k")); s2.collection.objects.link(k); s2.camera = k
    st = s2.render.image_settings
    if hasattr(st, "media_type"): st.media_type = 'IMAGE'
    st.file_format = 'OPEN_EXR'; st.color_depth = '32'; st.color_mode = 'RGB'; st.exr_codec = 'ZIP'; s2.render.filepath = yol + ".t.exr"
    bpy.ops.render.render(write_still=True, scene=s2.name); os.replace(yol + ".t.exr", yol); bpy.data.scenes.remove(s2)

for a in GR:
    o = OB[a]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    for y in [int(v) for v in os.environ.get('YON', '0,1,2').split(',')]:      # YON=2: yalnız o yön (uzun iş bölünür)
        t = time.time(); im = bpy.data.images.new(f"{a}{y}", GB, GB, float_buffer=True); im.colorspace_settings.name = 'Non-Color'
        for s in o.material_slots:
            nt = s.material.node_tree; nm = nt.nodes.get("YON"); d = [n for n in nt.nodes if n.type == 'BSDF_DIFFUSE'][0]
            nm.inputs["Color"].default_value = (*[v*0.5+0.5 for v in Y[y]], 1.0); nt.links.new(nm.outputs[0], d.inputs["Normal"])
            n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n
        if GRUPLU:      # her lamba grubu ayrı dosyaya (karis.py karıştırır); ortam ve ışıyan yüzeyler 'dolgu' ile, canlı lambanın yalnız dolaylısı
            for gr in GRUPLU:
                t = time.time(); [setattr(l, "hide_render", l.get("grup") != gr) for l in LAMBA]; dol = gr == "dolgu"; sc.world.node_tree.nodes["Background"].inputs[1].default_value = DUNYA if dol else 0.
                for n, v in ISIYAN_: n.inputs[1].default_value = v if dol else 0.
                bpy.ops.object.bake(type='DIFFUSE', pass_filter={'INDIRECT'} if gr == "sarkit" else {'DIRECT', 'INDIRECT'})
                A = np.empty(GB*GB*4, np.float32); im.pixels.foreach_get(A); A = np.clip(np.nan_to_num(A), 0., 200.); A[3::4] = 1.; im.pixels.foreach_set(A)
                yol = f"{OUT}grup/{a}_is{y}_{gr}.exr"; os.makedirs(OUT+"grup", exist_ok=True); im.filepath_raw = yol; im.file_format = 'OPEN_EXR'; im.save(); t1 = time.time(); oidn(yol)
                print("GRUP", a, y, gr, "sn", round(t1-t, 1), "oidn", round(time.time()-t1, 1), "ort", round(float(A.reshape(-1, 4)[:, :3].mean()), 4), flush=True)
            continue
        bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'})
        A = np.empty(GB*GB*4, np.float32); im.pixels.foreach_get(A)
        if CANLI:      # gerçek zamanlı lambanın doğrudan payı pişmişten çıkar (oyunda gölgeli lamba verir)
            eski = [(l, l.hide_render) for l in LAMBA if l not in CANLI]; [setattr(l, "hide_render", True) for l, _ in eski]; dn = sc.world.node_tree.nodes["Background"].inputs[1]; dg = dn.default_value; dn.default_value = 0.; eg = [(n, n.inputs[1].default_value) for n in ISIYAN]
            for n, _ in eg: n.inputs[1].default_value = 0.
            bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT'}); B_ = np.empty_like(A); im.pixels.foreach_get(B_); A = np.maximum(A - B_, 0.); dn.default_value = dg
            for l, v in eski: l.hide_render = v
            for n, v in eg: n.inputs[1].default_value = v
        A = np.clip(np.nan_to_num(A), 0., 200.); A[3::4] = 1.; im.pixels.foreach_set(A)
        yol = f"{OUT}{a}_is{y}.exr"; im.filepath_raw = yol; im.file_format = 'OPEN_EXR'; im.save(); B = A.reshape(-1, 4)[:, :3]
        t1 = time.time(); oidn(yol); print("ISIKLA", YER, a, y, "sn", round(t1-t), "oidn", round(time.time()-t1), "ort", round(float(B.mean()), 4), "p90", np.percentile(B, 90).round(3), "enb", round(float(B.max()), 1), flush=True)
    for s in o.material_slots:
        nt = s.material.node_tree; d = [n for n in nt.nodes if n.type == 'BSDF_DIFFUSE'][0]
        for l in list(d.inputs["Normal"].links): nt.links.remove(l)
print("ISIKLA_BITTI", YER, round(time.time()-t0), flush=True)
