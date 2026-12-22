import sys, time; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, math
from kit import *
ad, spp, en, kip = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), (sys.argv[4] if len(sys.argv)>4 else "gunduz")
t=time.time()
for i,a in enumerate(ad.split(",")): S.BINA[a]()
print({k:sum(len(p.vertices)-2 for o in v for p in o.data.polygons) for k,v in GRUP.items()}, round(time.time()-t)); sc=bpy.context.scene
w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(0.6,0.7,0.9,1) if kip=="gunduz" else (0.05,0.08,0.16,1); b.inputs[1].default_value=0.7 if kip=="gunduz" else 0.8
if kip=="gunduz": l=bpy.data.lights.new("g",'SUN'); l.energy=2.5; o=bpy.data.objects.new("g",l); o.rotation_euler=(math.radians(50),0,math.radians(-35)); sc.collection.objects.link(o)
def kam(p,h,fov):
    c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(fov); ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a=C4@Vector(p); q=C4@Vector(h); ko.location=a; ko.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); return ko
sc.render.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.render.resolution_x=en; sc.render.resolution_y=en*9//16
for k,(p,h,f) in {"uzak":((3,1.6,14),(0,6.0,0),62),"yakin":((-1.5,1.6,7),(0.5,2.6,0),55),"oto":((2.6,1.5,4.2),(0,0.6,0.2),42),"otoarka":((3.4,1.7,-3.6),(0,0.6,-0.2),42),"terlik":((0.22,0.26,0.36),(0,0.03,0.02),38),"ondu":((0.6,1.62,-0.4),(0,1.45,3.0),72),"ayna":((1.6,1.62,0.6),(4.0,1.2,2.4),60),"agac":((4,1.6,8),(0,2.6,0),50),"yol":((0,1.7,2.4),(0.5,0,9),60)}.items():
    if len(sys.argv)>5 and k not in sys.argv[5]: continue
    sc.camera=kam(p,h,f); sc.render.filepath=f"/root/is/blender/sokak/on_{ad}_{k}.png"; t=time.time(); bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t))
