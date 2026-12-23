# bak.py <spp> <en> <kamera,...> [gun|ters] : Cycles önizleme. gun: oda içinden aydınlık (biçim denetimi); ters: ters yüzler mor
import sys, time; sys.path.insert(0, '/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, math
from kit import *
from isik import isiklar
t = time.time(); oda.hepsi(); oda.telefon(); sc = bpy.context.scene; KIP = sys.argv[4] if len(sys.argv) > 4 else ""
for o in GRUP["telefon"]: o.matrix_world = C4@T((-0.45, 0.5055, -1.36))@R(0, 12, 0)@C4.inverted()@o.matrix_world
if KIP == "ters":
    m = bpy.data.materials.new("t"); nt = m.node_tree; nt.nodes.clear(); ck = nt.nodes.new("ShaderNodeOutputMaterial"); mx = nt.nodes.new("ShaderNodeMixShader"); g = nt.nodes.new("ShaderNodeNewGeometry"); d = nt.nodes.new("ShaderNodeBsdfDiffuse"); e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (1, 0, 1, 1); nt.links.new(g.outputs["Backfacing"], mx.inputs[0]); nt.links.new(d.outputs[0], mx.inputs[1]); nt.links.new(e.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], ck.inputs[0])
    for l in GRUP.values():
        for o in l: o.data.materials.clear(); o.data.materials.append(m)
isiklar(sc)
if KIP:
    for p, e in (((0.2, 2.2, 0.3), 45), ((-1.0, 1.8, 0.9), 20)): l = bpy.data.lights.new("g", 'POINT'); l.energy = e; l.shadow_soft_size = 0.25; o = bpy.data.objects.new("g", l); o.location = C4@Vector(p); sc.collection.objects.link(o)
KAM = {"nazar": ((-.70, 1.40, -1.15), (-.885, 1.40, -1.80), 34), "3": ((-1.2, .8, -1.15), (.35, 1.52, -1.8), 62), "8": ((-0.75, 1.25, 1.40), (-1.68, 0.40, 1.42), 38), "9": ((0.25, 1.35, 0.95), (1.05, 0.72, 0.38), 45), "10": ((-0.62, 1.05, -0.70), (-1.15, 0.50, -1.15), 60), "6": ((0.2, 1.62, 0.1), (1.7, 0.9, -0.5), 75), "7": ((0.6, 1.62, 1.35), (-1.2, 0.6, -0.9), 75), "2": ((-1.2, 0.8, -1.15), (-0.45, 0.50, -1.36), 62), "1": ((-1.2, 0.8, -1.15), (1.1, 1.15, 0.9), 62), "2": ((-1.2, 0.8, -1.15), (-0.45, 0.55, -1.42), 62), "3": ((-1.2, 0.8, -1.15), (0.3, 1.5, -1.8), 62), "4": ((-0.35, 1.62, -0.3), (-0.55, 0.03, -0.75), 75), "5": ((-0.35, 1.62, -0.3), (1.25, 1.2, 1.6), 75), "6": ((0.2, 1.62, 0.1), (1.7, 0.9, -0.5), 75), "7": ((0.6, 1.62, 1.35), (-1.2, 0.6, -0.9), 75),
       "omuz": ((0.3, 1.62, 1.52), (1.33, 0.90, 0.36), 26), "omuz6": ((0.2, 1.62, 0.1), (1.33, 0.86, 0.36), 34), "corap": ((0.75, 0.75, -0.25), (1.03, 0.0, -0.92), 40), "lamba7": ((0.3, 1.62, 1.52), (-.2, 2.1, -.4), 22), "ceket": ((0.15, 1.35, -0.45), (1.0, 0.68, 0.35), 42), "komodin": ((-0.95, 0.85, -1.0), (-0.42, 0.52, -1.52), 40), "raf": ((-0.6, 1.6, 0.6), (-2.0, 1.52, 0.1), 45), "sepet": ((-0.9, 1.0, 0.7), (-1.7, 0.3, 1.42), 42), "kitap": ((0.1, 0.75, -0.2), (0.72, 0.0, -0.95), 45), "ayak": ((-0.1, 0.7, 0.75), (-0.15, 0.12, 1.6), 45), "masa": ((1.05, 1.30, 0.25), (1.75, 0.75, 0.3), 60), "saksi": ((-0.35, 1.25, -1.30), (-0.08, 1.12, -1.76), 45), "afis": ((-0.1, 1.5, 0.2), (-0.05, 1.45, 1.8), 55), "dolap": ((0.6, 1.8, 0.2), (1.4, 1.5, -1.4), 60)}
sc.view_settings.exposure = float(__import__('os').environ.get('EXP', 0)); sc.render.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[1]); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Base Contrast'; sc.render.resolution_x = int(sys.argv[2]); sc.render.resolution_y = int(sys.argv[2])*9//16; print("KURULDU", round(time.time()-t), flush=True); sc.render.use_persistent_data = True
for k in sys.argv[3].split(","):
    p, h, f = KAM[k]; t = time.time(); c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); c.clip_start = 0.02; ko = bpy.data.objects.new("k", c); sc.collection.objects.link(ko); a = C4@Vector(p); q = C4@Vector(h); ko.location = a; ko.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); sc.camera = ko
    sc.render.filepath = f"/root/is/on/{k}{'_'+KIP if KIP else ''}.png"; bpy.ops.render.render(write_still=True); print("KARE", k, round(time.time()-t), flush=True)
