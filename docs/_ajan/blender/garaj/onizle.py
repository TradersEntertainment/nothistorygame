import sys, time; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from sahne import *
t=time.time(); hepsi()
sc = bpy.context.scene; ku = {"kapi":[],"halka0":[],"halka1":[],"halka2":[],"kol":[]}
def tasi(ad, M_): 
    for o in GRUP[ad]: o.matrix_world = M_ @ o.matrix_world
for i in range(3): tasi("halka%d"%i, T((0,1.6,1.3)) @ (Matrix.Rotation([0.35,0,0][i],4,'Z') @ Matrix.Rotation([0,0.5,0][i],4,'X')))
tasi("kol", C4 @ T((1.55,0,-1.0)) @ R(0,-35,0) @ T((-0.37,0.71,0.05)) @ C4.inverted()); tasi("kapi", C4 @ T((0,0.25,D/2-0.02)) @ C4.inverted())
print("TRI", sum(len(p.vertices)-2 for l in GRUP.values() for o in l for p in o.data.polygons), {k:(len(v), sum(len(p.vertices)-2 for o in v for p in o.data.polygons)) for k,v in GRUP.items()}, "sn", time.time()-t)
# ışıklar (oyundakiler)
def isik(tip, p, g, renk, **k):
    l = bpy.data.lights.new("i", tip); l.energy = g; l.color = renk
    for a,b in k.items(): setattr(l,a,b)
    o = bpy.data.objects.new("i", l); o.location = C4 @ Vector(p); sc.collection.objects.link(o); return o
o = isik('AREA',(0,H-0.14,0.3),230,z.hx("dfeeff"),shape='RECTANGLE',size=1.6,size_y=0.08)
s = isik('SPOT',(-3.0,2.06,0),110,z.hx("ffc070"),spot_size=2.0,spot_blend=0.6,shadow_soft_size=0.05)
isik('POINT',(0,1.3,-1.6),26,z.hx("6ff2c8"),shadow_soft_size=0.12)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (*z.hx("2a3448"),1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
# oyuncu kamerası
def kam(p, h, fov=72):
    c = bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle = math.radians(fov); c.clip_start = 0.03; ko = bpy.data.objects.new("k", c); sc.collection.objects.link(ko)
    a = C4 @ Vector(p); b = C4 @ Vector(h); ko.location = a; ko.rotation_euler = (b-a).to_track_quat('-Z','Y').to_euler(); return ko
KAM = {"oyuncu":((0,1.62,2.3),(0,1.3,-1.6),72),"sol":((-0.6,1.62,1.6),(-3.4,1.15,-0.8),72),"sag":((0.8,1.62,0.6),(3.4,1.35,-1.2),72),"panel":((0.75,1.6,0.35),(1.6,1.0,-1.1),60),"sehpa":((-2.35,1.45,-1.2),(-3.2,0.85,-2.45),55)}
sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[2]) if len(sys.argv)>2 else 32; sc.cycles.use_denoising=True; sc.cycles.max_bounces=6; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=0.95
sc.render.resolution_x, sc.render.resolution_y = (int(sys.argv[3]),int(sys.argv[3])*9//16) if len(sys.argv)>3 else (1280,720)
for k in sys.argv[1].split(","):
    sc.camera = kam(*KAM[k]); sc.render.filepath=f"/root/is/blender/garaj/on_{k}.png"; t=time.time(); bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t))
