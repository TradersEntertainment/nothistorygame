# isik_kat.py <spp> <en> <kamera,...> : her ışığı ayrı çizer (beyaz, birim güç) → /root/is/kat/<ışık>_<kamera>.exr ; karışım karistir.py'de denenir
import sys, time, os; sys.path.insert(0, '/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, math
from kit import *
t = time.time(); oda.hepsi(); oda.telefon(); sc = bpy.context.scene
for o in GRUP["telefon"]: o.matrix_world = C4@T((-0.45, 0.5055, -1.42))@R(0, -74, 0)@C4.inverted()@o.matrix_world
exec(open('/root/is/blender/yatak/bak.py').read().split("\nKAM = ")[1].join(("KAM = ", "")).split("\nsc.view")[0])
from isik import kabuk; kabuk(sc); w = bpy.data.worlds.new("w"); sc.world = w; w.node_tree.nodes["Background"].inputs[1].default_value = 0.
AY = [float(q) for q in os.environ.get("AY", "-0.43,-1,1.27").split(",")]
def l(tip, p, h, g, **k):
    i = bpy.data.lights.new("i", tip); i.energy = g; i.color = (1, 1, 1)
    for a, b_ in k.items(): setattr(i, a, b_)
    o = bpy.data.objects.new("i", i); sc.collection.objects.link(o); a = C4@Vector(p); q = C4@Vector(h); o.location = a; o.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); return o
IS = dict(ay=l('SUN', (0, 3, 0), (AY[0], 3+AY[1], AY[2]), 5., angle=float(os.environ.get("AYAC", .013))), gok=l('AREA', (0.3, 1.5, -1.985), (0.3, 1.5, 0.0), 28, shape='RECTANGLE', size=1.02, size_y=1.02, spread=math.radians(140)),
    sod=l('POINT', (-1.45, 0.30, -4.25), (0, 1, 0), 600, shadow_soft_size=0.085), saat=l('POINT', (-0.60, 0.555, -1.545), (0, 0, 0), 0.028, shadow_soft_size=0.03))
me = bpy.data.meshes.new("tabela"); me.from_pydata([C4@Vector(v) for v in ((-1.10, 0.945, -3.2), (-0.30, 0.930, -3.2), (-0.30, 1.35, -3.2), (-1.10, 1.35, -3.2))], [], [(0, 1, 2, 3)]); tb = bpy.data.objects.new("tabela", me); sc.collection.objects.link(tb)
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[1]); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.view_settings.view_transform = 'Standard'; W = int(sys.argv[2]); sc.render.resolution_x, sc.render.resolution_y = W, W*9//16; sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '16'; os.makedirs("/root/is/kat", exist_ok=True); sc.render.use_persistent_data = True
for k in sys.argv[3].split(","):
    p, h, f = KAM[k]; c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); c.clip_start = 0.02; ko = bpy.data.objects.new("k", c); sc.collection.objects.link(ko); a = C4@Vector(p); q = C4@Vector(h); ko.location = a; ko.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); sc.camera = ko
    for ad in os.environ.get("ISIK", "ay,gok,sod").split(","):
        t = time.time()
        for a_, o in IS.items(): o.hide_render = a_ != ad
        tb.hide_render = ad != "sod"; sc.render.filepath = f"/root/is/kat/{ad}_{k}.exr"; bpy.ops.render.render(write_still=True); print("KAT", ad, k, round(time.time()-t), flush=True)
