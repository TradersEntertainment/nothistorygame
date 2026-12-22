# esya_bak.py <en> <spp> <çıkış> "kam x,y,z;hedef;fov" ad:x:z:yaw ... : eşyaları yan yana stüdyo ışığında gösterir
import sys, time; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, araba, bina, esya, math, kit, os
if os.path.exists("/root/is/blender/sokak/uzak.py"): import uzak
from kit import *
en, spp, cik, kam = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]; sc = bpy.context.scene
for a in sys.argv[5:]:
    ad,x,z_,yw = a.split(":"); kit.EBEVEYN.append(T((float(x),0,float(z_)))@R(0,float(yw),0)); S.BINA[ad](); kit.EBEVEYN.pop()
w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (0.55,0.65,0.8,1); b.inputs[1].default_value = 0.4
p,h,f = [q.split(",") for q in kam.split(";")]; p = [float(q) for q in p]; h = [float(q) for q in h]; f = float(f[0]); d = (Vector(p)-Vector(h)).length
def alan(q,g,s,r): l = bpy.data.lights.new("i",'AREA'); l.energy = g*d*d/12; l.size = s*d/4; l.color = r; o = bpy.data.objects.new("i",l); a = C4@(Vector(h)+Vector(q)*d/4); o.location = a; o.rotation_euler = ((C4@Vector(h))-a).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
alan((3,4,3),200,2.5,(1,0.8,0.6)); alan((-4,3,1),110,3,(0.6,0.75,1)); alan((0,5,-3),90,3,(1,1,1))
bpy.ops.mesh.primitive_plane_add(size=200); m = bpy.data.materials.new("z"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.12,0.12,0.13,1); bpy.context.object.data.materials.append(m); bpy.context.object.location.z = -0.02
sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.view_settings.view_transform = 'AgX'; sc.render.resolution_x = en; sc.render.resolution_y = en*9//16
c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); o = bpy.data.objects.new("k",c); sc.collection.objects.link(o); a = C4@Vector(p); o.location = a; o.rotation_euler = ((C4@Vector(h))-a).to_track_quat('-Z','Y').to_euler(); sc.camera = o; sc.render.filepath = cik; t = time.time(); bpy.ops.render.render(write_still=True); print("KARE",cik,round(time.time()-t,1))
