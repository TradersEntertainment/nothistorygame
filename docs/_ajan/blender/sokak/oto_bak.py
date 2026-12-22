# oto_bak.py <ad> <spp> <en> <görüş,..> : yalnız bir aracı stüdyo ışığında gösterir (denetim için)
import sys, time; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, araba, math
from kit import *
ad, spp, en, gor = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split(","); t = time.time(); S.BINA[ad](); sc = bpy.context.scene
print(ad,{k:sum(len(p.vertices)-2 for o in v for p in o.data.polygons) for k,v in GRUP.items()}, round(time.time()-t,1))
cm = bpy.data.materials.new("cam"); nt = cm.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.02,0.025,0.03,1); b.inputs["Roughness"].default_value = 0.03; b.inputs["Alpha"].default_value = 0.35
for o in GRUP.get(ad+"_cam",[]): o.data.materials.clear(); o.data.materials.append(cm)
w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (0.55,0.65,0.8,1); b.inputs[1].default_value = 0.45
def alan(p,h,g,s,r): l = bpy.data.lights.new("i",'AREA'); l.energy = g; l.size = s; l.color = r; o = bpy.data.objects.new("i",l); a = C4@Vector(p); o.location = a; o.rotation_euler = ((C4@Vector(h))-a).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
alan((3,4,3),(0,0.5,0),260,2.5,(1,0.8,0.6)); alan((-4,3,-1),(0,0.5,0),160,3,(0.6,0.75,1)); alan((0,5,-3),(0,0.6,0),120,3,(1,1,1))
bpy.ops.mesh.primitive_plane_add(size=40); m = bpy.data.materials.new("z"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.12,0.12,0.13,1); bpy.context.object.data.materials.append(m)
KAM = {"on34":((2.7,1.35,4.0),(0,0.62,0.5),34),"arka34":((-2.8,1.4,-4.1),(0,0.62,-0.4),34),"yan":((6.2,1.1,0.0),(0,0.65,0),40),"on":((0,1.0,5.2),(0,0.65,0),32),"teker":((2.1,0.55,1.9),(0.7,0.36,1.2),30),"icer":((2.3,1.55,1.2),(0,0.95,-0.2),40),"ust":((0.5,5.5,3.2),(0,0.6,0),40)}
sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.view_settings.view_transform = 'AgX'; sc.render.resolution_x = en; sc.render.resolution_y = en*9//16
for k in gor:
    p,h,f = KAM[k]; c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); o = bpy.data.objects.new("k",c); sc.collection.objects.link(o); a = C4@Vector(p); o.location = a; o.rotation_euler = ((C4@Vector(h))-a).to_track_quat('-Z','Y').to_euler(); sc.camera = o; sc.render.filepath = f"/root/is/on/{ad}_{k}.png"; t = time.time(); bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t,1))
