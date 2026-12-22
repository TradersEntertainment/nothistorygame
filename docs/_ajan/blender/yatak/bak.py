# bak.py <spp> <en> <kamera,...> [gun] : önizleme
import sys, time; sys.path.insert(0,'/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda, math
from kit import *
from isik import isiklar
t=time.time(); oda.hepsi(); oda.telefon(); sc=bpy.context.scene
for o in GRUP["telefon"]: o.matrix_world=C4@T((-0.45,0.5055,-1.36))@R(0,12,0)@C4.inverted()@o.matrix_world
print({k:sum(len(p.vertices)-2 for o in v for p in o.data.polygons) for k,v in GRUP.items()},round(time.time()-t),flush=True)
for a in list(GRUP):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in GRUP[a]]; bpy.context.view_layer.objects.active=GRUP[a][0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.join()
isiklar(sc)
if len(sys.argv)>4: l=bpy.data.lights.new("g",'POINT'); l.energy=70; l.shadow_soft_size=0.4; o=bpy.data.objects.new("g",l); o.location=C4@Vector((0.2,2.2,0.3)); sc.collection.objects.link(o)
KAM={"yatis":((-1.2,0.8,-1.15),(1.1,1.15,0.9),62),"tel":((-1.2,0.8,-1.15),(-0.45,0.55,-1.42),62),"pen":((-1.2,0.8,-1.15),(0.3,1.5,-1.8),62),"ayak":((-0.35,1.6,-0.3),(-0.55,0.0,-0.75),75),"kapi":((-0.6,1.6,-1.0),(1.3,1.0,1.8),75),"yatak":((0.9,1.6,1.4),(-1.2,0.5,-0.8),70),"masa":((0.55,1.45,-0.35),(1.65,0.8,0.4),62)}
sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[1]); sc.cycles.use_denoising=True; sc.cycles.max_bounces=3; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.render.resolution_x=int(sys.argv[2]); sc.render.resolution_y=int(sys.argv[2])*9//16
for k in sys.argv[3].split(","):
    p,h,f=KAM[k]; t=time.time(); c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(f); c.clip_start=0.02; ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a=C4@Vector(p); q=C4@Vector(h); ko.location=a; ko.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); sc.camera=ko
    sc.render.filepath=f"/root/is/blender/yatak/on_{k}{'_gun' if len(sys.argv)>4 else ''}.png"; bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t),flush=True)
