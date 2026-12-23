# kat2.py : ışık tasarım tezgâhı. İlk çalışmada oda bir kez kurulup /root/is/on/oda.blend'e yazılır (TAZE=1: yeniden).
#   kat2.py <spp> <en> <kamera,...> <ışık adı>=<tür>:<ayarlar> ... : her ışık beyaz ve birim güçte ayrı çizilir → /root/is/kat/<ad>_<kamera>.exr ; karistir.py karıştırır
#   türler: ay:dx/dy/dz[/açı]  gok:enerji[/yayılım]  sod:x/y/z/yarıçap[/tabela altı|0]
import sys, time, os, math; sys.path[0:0] = ['/root/is/blender/yatak', '/root/is/blender/garaj', '/root/is/blender/sokak']
import bpy; B = "/root/is/on/oda.blend"; t0 = time.time()
if not os.path.exists(B) or "TAZE" in os.environ:
    bpy.ops.wm.read_factory_settings(use_empty=True); import oda; from kit import *; oda.hepsi(); oda.telefon(); sc = bpy.context.scene
    for o in GRUP["telefon"]: o.matrix_world = C4@T((-0.45, 0.5055, -1.42))@R(0, -85, 0)@C4.inverted()@o.matrix_world
    from isik import kabuk; kabuk(sc); bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=B)
bpy.ops.wm.open_mainfile(filepath=B); from kit import C4; from mathutils import Vector; sc = bpy.context.scene; w = bpy.data.worlds.new("w"); sc.world = w; w.node_tree.nodes["Background"].inputs[1].default_value = 0.
P_ = (-1.2, .8, -1.15); S_ = (-.35, 1.62, -.3)
KAM = {"1": (P_, (1.1, 1.15, .9), 62), "2": (P_, (-.45, .55, -1.42), 62), "3": (P_, (.3, 1.5, -1.8), 62), "4": (S_, (-.55, .03, -.75), 75), "5": (S_, (1.25, 1.2, 1.6), 75), "6": ((.2, 1.62, .1), (1.7, .9, -.5), 75), "7": ((.6, 1.62, 1.35), (-1.2, .6, -.9), 75)}
def l(tip, p, h, g, **k):
    i = bpy.data.lights.new("i", tip); i.energy = g; i.color = (1, 1, 1)
    for a, b_ in k.items(): setattr(i, a, b_)
    o = bpy.data.objects.new("i", i); sc.collection.objects.link(o); a = C4@Vector(p); q = C4@Vector(h); o.location = a; o.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); return o
IS = {}
for q in sys.argv[4:]:
    ad, r = q.split("="); tur, r = r.split(":"); v = [float(x) for x in r.split("/")]; ek = []
    if tur == "ay": o = l('SUN', (0, 3, 0), (v[0], 3+v[1], v[2]), 5., angle=v[3] if len(v) > 3 else .013)
    elif tur == "gok": o = l('AREA', (.3, 1.5, -1.985), (.3, 1.5, 0.), v[0], shape='RECTANGLE', size=1.02, size_y=1.02, spread=math.radians(v[1] if len(v) > 1 else 140))
    else:
        o = l('POINT', v[:3], (0, 1, 0), 600, shadow_soft_size=v[3])
        if len(v) > 4 and v[4] > 0: me = bpy.data.meshes.new("t"); me.from_pydata([C4@Vector(c) for c in ((-1.10, v[4]+.015, -3.2), (-.30, v[4], -3.2), (-.30, 1.6, -3.2), (-1.10, 1.6, -3.2))], [], [(0, 1, 2, 3)]); ek = [bpy.data.objects.new("t", me)]; sc.collection.objects.link(ek[0])
    IS[ad] = [o]+ek
c = sc.cycles; sc.render.engine = 'CYCLES'; c.samples = int(sys.argv[1]); c.use_denoising = True; c.max_bounces = 4; sc.view_settings.view_transform = 'Standard'; W = int(sys.argv[2]); r = sc.render; r.resolution_x, r.resolution_y, r.resolution_percentage = W, W*9//16, 100; r.image_settings.file_format = 'OPEN_EXR'; r.image_settings.color_depth = '16'; r.use_persistent_data = True; os.makedirs("/root/is/kat", exist_ok=True)
for k in sys.argv[3].split(","):
    p, h, f = KAM[k]; c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); c.clip_start = .02; ko = bpy.data.objects.new("k", c); sc.collection.objects.link(ko); a = C4@Vector(p); q = C4@Vector(h); ko.location = a; ko.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); sc.camera = ko
    for ad in IS:
        for a_, os_ in IS.items():
            for o in os_: o.hide_render = a_ != ad
        r.filepath = f"/root/is/kat/{ad}_{k}.exr"; bpy.ops.render.render(write_still=True); print("KAT", ad, k, round(time.time()-t0), flush=True)
