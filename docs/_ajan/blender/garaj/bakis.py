# bakis.py <kamera,> <spp> <en> [poz] [isik,isik] [blend] : atolye.blend'i açar, isik.py'nin ışığıyla hızlı Cycles karesi → /root/is/k0/bak_<kamera>.png (5.: yalnız bu sıradaki ışıklar)
import sys, time, math; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.open_mainfile(filepath=sys.argv[6] if len(sys.argv) > 6 else "/root/is/k0/atolye.blend")
from kit import *
import isik as IS
sc = bpy.context.scene; IS.isiklar(sc)
if len(sys.argv) > 5 and sys.argv[5] != "-":
    L = [o for o in sc.objects if o.type == "LIGHT"]; [setattr(o,"hide_render",str(i) not in sys.argv[5].split(",")) for i,o in enumerate(L)]
KAM = {"y_konsol":((1.05,1.25,0.35),(1.62,0.80,-0.85)),"y_kadran":((0.75,1.85,-0.3),(1.38,1.95,-1.9)),"y_meng":((-1.9,1.35,1.75),(-3.2,0.98,1.72)),"y_havya":((-2.3,1.45,0.1),(-3.5,0.95,0.05)),"y_kep":((-0.4,1.4,0.6),(0.5,1.0,3.0)),"y_lastik":((2.4,1.2,-1.1),(3.45,0.3,-2.55)),"y_zincir":((-1.6,1.3,1.6),(-2.75,0.9,2.9)),"y_bardak":((-2.1,0.85,0.35),(-2.75,0.05,-0.3)),"y_semaver":((-2.2,1.35,-1.2),(-3.25,0.85,-2.45)),"oyuncu":((0,1.62,2.3),(0,1.3,-1.6)),"hikmet":((0.45,1.62,1.75),(-0.6,1.25,0.2)),"sol":((-0.6,1.62,1.6),(-3.4,1.15,-0.8)),"sag":((0.8,1.62,0.6),(3.4,1.35,-1.2)),"panel":((0.75,1.6,0.35),(1.6,1.0,-1.1)),"kapi":((-1.2,1.62,-0.6),(0.4,0.9,3.6)),
 "y_lamba":((-2.1,1.55,0.3),(-3.4,1.05,-0.35)),"y_ayna":((2.2,1.55,1.2),(3.9,1.2,1.7)),"y_sol":((-2.2,1.5,0.9),(-3.3,1.0,3.0)),"y_raf":((2.2,1.5,-0.3),(3.8,1.3,0.1)),"y_kol":((0.4,1.2,1.7),(0.0,0.3,3.0)),"y_alt":((-1.9,1.0,0.6),(-3.6,0.55,0.2)),"y_pano":((-2.0,1.9,0.2),(-4,2.0,0.0)),"y_sag2":((1.6,1.6,1.4),(3.2,1.2,3.0)),"y_tava":((1.35,0.75,1.75),(1.75,0.02,1.0)),"y_kablo":((2.5,1.35,0.0),(3.4,1.22,0.12)),"y_sac":((0.35,1.0,0.35),(0.15,0.1,-0.95))}
def kam(p, h, fov):
    c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov); c.clip_start = 0.03; ko = bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a = C4@Vector(p); b = C4@Vector(h); ko.location = a; ko.rotation_euler = (b-a).to_track_quat('-Z','Y').to_euler(); return ko
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[2]); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = float(sys.argv[4]) if len(sys.argv) > 4 else 0.6
sc.render.resolution_x = int(sys.argv[3]); sc.render.resolution_y = int(sys.argv[3])*9//16; sc.render.use_persistent_data = True
for k in sys.argv[1].split(","):
    sc.camera = kam(*KAM[k],72 if k[1] != "_" else 60); sc.render.filepath = f"/root/is/k0/bak_{k}.png"; t = time.time(); bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t),flush=True)
