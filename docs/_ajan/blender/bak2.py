# bak2.py <yer> <modül> <spp> <en> <kamera,...> : önizleme (isik.py: isiklar, KAM, varsa YER) → <yer>/on_<kam>.png
import sys, time; Y, MD, SPP, EN, KS = sys.argv[1:6]; sys.path[0:0] = ['/root/is/blender/'+Y,'/root/is/blender/kut','/root/is/blender/buro','/root/is/blender/yatak','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, math, isik; mod = importlib.import_module(MD)
from kit import *
assert Y in isik.__file__, isik.__file__
t = time.time(); mod.hepsi(); sc = bpy.context.scene
for a, (x, y, zz, r) in getattr(isik, "YER", {}).items():
    for o in GRUP[a]: o.matrix_world = C4@T((x,y,zz))@R(0,r,0)@C4.inverted()@o.matrix_world
isik.isiklar(sc); sc.render.engine = 'CYCLES'; sc.cycles.samples = int(SPP); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.render.resolution_x = int(EN); sc.render.resolution_y = int(EN)*9//16
print("KURULDU", round(time.time()-t), flush=True)
for k in KS.split(","):
    p, h, f = isik.KAM[k]; t = time.time(); c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); c.clip_start = 0.02; ko = bpy.data.objects.new("k", c); sc.collection.objects.link(ko); a = C4@Vector(p); q = C4@Vector(h); ko.location = a; ko.rotation_euler = (q-a).to_track_quat('-Z','Y').to_euler(); sc.camera = ko
    sc.render.filepath = f"/root/is/blender/{Y}/on_{k}.png"; bpy.ops.render.render(write_still=True); print("KARE", k, round(time.time()-t), flush=True)
