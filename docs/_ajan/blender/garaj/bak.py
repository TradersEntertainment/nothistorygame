# bak.py <kamera,> <spp> <en> [poz] [acik] : pişirmeden önce modelin ve ışığın hızlı Cycles önizlemesi → /root/is/k0/bak_<kamera>.png
import sys, time, os; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from atolye import *
import isik as IS
t = time.time(); hepsi(); sc = bpy.context.scene; ACK = len(sys.argv) > 5 and sys.argv[5] == "acik"
def tasi(ad, M_):
    for o in GRUP[ad]: o.matrix_world = M_ @ o.matrix_world
G = lambda m: C4 @ m @ C4.inverted()
for i,(rx,rz) in enumerate(((0,20),(62,0),(20,-35))): tasi("halka%d"%i, G(T((0,1.6,-1.6)) @ R(rx,0,rz)))
tasi("kol", G(T((1.55,0,-1.0)) @ R(0,-35,0) @ T((-0.37,0.71,0.05)))); tasi("ic", G(T((-2.6,1.9,-2.965))))
if ACK:
    tasi("altcita", G(T((0,1.625,0))))
    for o in GRUP["kepenk"]: o.matrix_world = G(T((0,1.625,0))) @ o.matrix_world; o.hide_render = int(o.name[5]) > 2
bpy.context.view_layer.update()
say = {k:(len(v), sum(len(p.vertices)-2 for o in v for p in o.data.polygons)) for k,v in GRUP.items()}; print("TRI", sum(v[1] for v in say.values()), say, "sn", round(time.time()-t), flush=True)
# cam, çekirdek, ekranlar (oyunda kod çizer)
def kaba(b, p, renk, g=0., ry=0, kr=False):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=16,radius=1) if kr else bmesh.ops.create_cube(bm,size=1); grup("kaba")
    for v in bm.verts: v.co = Vector((v.co.x*b[0],v.co.y*b[1],v.co.z*b[2]))
    return ekle(bm, z.isikli(renk,g,renk) if g else renk, p, (0,ry,0))
am = y2._bir("ayna_",lambda m: m.son((.8,.85,.85),0.02,1.,bevel=0.)); kaba((0.66,1.70,0.004),(3.87,1.15,1.9),am,0,-90); kaba((0.17,0.17,0.17),(0,1.6,-1.6),"bff8e6",14.,kr=True).visible_shadow = False
kaba((0.30,0.20,0.004),(3.535,2.23,0.05),"1a5a30",1.0,-90); kaba((1.44,0.026,0.026),(0,3.08,0.3),"eef4ff",14.).visible_shadow = False
for sx in (-1,1): kaba((0.006,0.10,0.006),(sx*1.38,2.09,-1.6-0.3+0.2),"c02018",0.3)
IS.isiklar(sc)
KAM = {"oyuncu":((0,1.62,2.3),(0,1.3,-1.6)),"hikmet":((0.45,1.62,1.75),(-0.6,1.25,0.2)),"sol":((-0.6,1.62,1.6),(-3.4,1.15,-0.8)),"sag":((0.8,1.62,0.6),(3.4,1.35,-1.2)),"panel":((0.75,1.6,0.35),(1.6,1.0,-1.1)),"kapi":((-1.2,1.62,-0.6),(0.4,0.9,3.6)),
 "y_lamba":((-2.1,1.55,0.3),(-3.4,1.05,-0.35)),"y_ayna":((2.2,1.55,1.2),(3.9,1.2,1.7)),"y_sol":((-2.2,1.5,0.9),(-3.3,1.0,3.0)),"y_raf":((2.2,1.5,-0.3),(3.8,1.3,0.1)),"y_kol":((0.4,1.2,1.7),(0.0,0.3,3.0)),"y_alt":((-1.9,1.0,0.6),(-3.6,0.55,0.2)),"y_pano":((-2.0,1.9,0.2),(-4,2.0,0.0)),"y_sag2":((1.6,1.6,1.4),(3.2,1.2,3.0))}
def kam(p, h, fov):
    c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov); c.clip_start = 0.03; ko = bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a = C4@Vector(p); b = C4@Vector(h); ko.location = a; ko.rotation_euler = (b-a).to_track_quat('-Z','Y').to_euler(); return ko
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[2]); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = float(sys.argv[4]) if len(sys.argv) > 4 else 0.6
sc.render.resolution_x = int(sys.argv[3]); sc.render.resolution_y = int(sys.argv[3])*9//16; sc.render.use_persistent_data = True
for k in sys.argv[1].split(","):
    sc.camera = kam(*KAM[k],72 if k[1] != "_" else 60); sc.render.filepath = f"/root/is/k0/bak_{k}.png"; t = time.time(); bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t),flush=True)
