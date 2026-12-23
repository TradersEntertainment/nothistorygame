# onizle.py <çıktı.png> kx,ky,kz hx,hy,hz fov [halka] : pişirmeden önce geometri bakışı (Cycles, kaba). Konum oyun ekseninde
import sys, math; sys.path[0:0] = ['/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import atolye, isik; from kit import *
v = lambda s: [float(q) for q in s.split(",")]
atolye.hepsi(); sc = bpy.context.scene; isik.isiklar(sc)
for a,l in GRUP.items():
    if a.startswith("halka"):
        i = int(a[-1]); M = C4 @ T((0,1.30,-1.6)) @ R(*((20,0,0),(0,0,25),(35,10,0))[i]) @ C4.inverted()
        for o in l: o.matrix_world = M @ o.matrix_world
    if a in ("kepenk","altcita","ic","levha","kol"):
        for o in l: o.hide_render = True
sc.render.engine = 'CYCLES'; c = sc.cycles; c.samples = 24; c.use_denoising = True; c.max_bounces = 3; sc.view_settings.view_transform = 'Standard'; sc.view_settings.exposure = 0.6
A = sys.argv[1:]
while len(A) >= 4:
    k = bpy.data.cameras.new("k"); k.angle = math.radians(float(A[3])); o = bpy.data.objects.new("k",k); sc.collection.objects.link(o); p,h = C4 @ Vector(v(A[1])), C4 @ Vector(v(A[2])); o.location = p; o.rotation_euler = (h-p).to_track_quat('-Z','Y').to_euler(); k.clip_start = 0.02
    sc.camera = o; sc.render.resolution_x,sc.render.resolution_y = 960,600; sc.render.filepath = A[0]; bpy.ops.render.render(write_still=True); print("KARE",A[0],flush=True); A = A[4:]
