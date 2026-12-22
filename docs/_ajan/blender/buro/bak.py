# bak.py <spp> <en> <kamera,...> : önizleme
import sys, time; sys.path[0:0] = ['/root/is/blender/buro','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import isik, ofis, math
from kit import *
t=time.time(); ofis.hepsi(); sc=bpy.context.scene
for a,(x,y,zz,r) in ofis.YER.items():
    for o in GRUP[a]: o.matrix_world=C4@T((x,y,zz))@R(0,r,0)@C4.inverted()@o.matrix_world
q=GRUP["cita"]
for i in range(1,9):
    for o in q[:]:
        n=o.copy(); sc.collection.objects.link(n); n.matrix_world=C4@T((0,i*0.012,0))@C4.inverted()@o.matrix_world
isik.isiklar(sc)
KAM={"giris":((0,1.6,0.35),(0.1,1.15,4.6),75),"masa":((0.95,1.55,3.2),(-0.1,0.9,4.4),62),"pencere":((-1.3,1.6,1.6),(3.0,1.3,3.1),70),"kose":((-1.2,1.6,3.4),(2.4,1.0,0.5),68),"geri":((1.4,1.65,5.3),(-1.6,1.2,0.6),75),"dolap":((-1.0,1.55,3.6),(-2.5,1.2,5.6),62),"daktilo":((0.45,1.25,4.95),(0.45,0.92,4.2),50),"oyuncu":((-0.2,1.6,2.2),(0.3,1.5,6.0),75)}
sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[1]); sc.cycles.use_denoising=True; sc.cycles.max_bounces=5; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.render.resolution_x=int(sys.argv[2]); sc.render.resolution_y=int(sys.argv[2])*9//16
print("KURULDU",round(time.time()-t),flush=True)
for k in sys.argv[3].split(","):
    p,h,f=KAM[k]; t=time.time(); c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(f); c.clip_start=0.02; ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a=C4@Vector(p); q=C4@Vector(h); ko.location=a; ko.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); sc.camera=ko
    sc.render.filepath=f"/root/is/blender/buro/on_{k}.png"; bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t),flush=True)
