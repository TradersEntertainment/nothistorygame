# bina_bak.py <ad> <spp> <en> <görüş,..> : bir binayı gece ışığında gösterir (denetim için). İç lambalar yanar.
import sys, time, json; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, araba, math, isaret, importlib, os
for _m in ("bina","esya","uzak"):
    if os.path.exists(f"/root/is/blender/sokak/{_m}.py"): importlib.import_module(_m)
from kit import *
ad, spp, en, gor = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split(","); t = time.time(); S.BINA[ad](); sc = bpy.context.scene; GUN = float(os.environ.get("GUN","0.05"))
print(ad,{k:sum(len(p.vertices)-2 for o in v for p in o.data.polygons) for k,v in GRUP.items()}, round(time.time()-t,1), flush=True)
cm = bpy.data.materials.new("cam"); nt = cm.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.02,0.025,0.03,1); b.inputs["Roughness"].default_value = 0.05; b.inputs["Alpha"].default_value = 0.12
for o in GRUP.get(ad+"_cam",[]): o.data.materials.clear(); o.data.materials.append(cm); o.visible_shadow = False
KAP = [int(q) for q in os.environ.get("KAPALI","").split(",") if q]
mt = {}
for o in GRUP[ad]:
    if "isr" in o.data.attributes:
        v = o.data.attributes["isr"].data[0].vector; k = o.data.attributes["isi"].data[0].value
        if int(k) in KAP: continue
        key = tuple(round(q,3) for q in v); m = mt.get(key)
        if not m: m = mt[key] = bpy.data.materials.new("ysk"); nt = m.node_tree; e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (*v,1); e.inputs[1].default_value = 1; nt.links.new(e.outputs[0], next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL').inputs[0])
        o.data.materials.clear(); o.data.materials.append(m)
for kim,p,r,g,yar in isaret.ISIK.get(ad,[]):
    if kim in KAP: continue
    l = bpy.data.lights.new("i",'POINT'); l.energy = g; l.color = r; l.shadow_soft_size = yar; o = bpy.data.objects.new("i",l); o.location = C4@Vector(p); sc.collection.objects.link(o)
w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (0.25,0.38,0.8,1); b.inputs[1].default_value = GUN
for p in ((-6,5.2,3.4),(7,5.2,3.4)): l = bpy.data.lights.new("i",'POINT'); l.energy = 260; l.color = (1,0.55,0.22); l.shadow_soft_size = 0.15; o = bpy.data.objects.new("i",l); o.location = C4@Vector(p); sc.collection.objects.link(o)
bpy.ops.mesh.primitive_plane_add(size=60); m = bpy.data.materials.new("z"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.10,0.10,0.11,1); m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.35; bpy.context.object.data.materials.append(m)
KAM = {"genel":((1.0,1.7,14.0),(0,6.6,0),62),"zemin":((0.6,1.6,6.6),(0,1.95,0),56),"sag":((3.2,1.6,3.8),(2.9,1.9,0),62),"sol":((-3.2,1.6,3.8),(-2.9,1.9,0),62),"kat1":((0.4,3.2,6.0),(0,5.6,0),58),"capraz":((-8.5,1.6,7.0),(0,4.4,0),60)}
sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.view_settings.view_transform = 'AgX'; sc.view_settings.exposure = float(os.environ.get("POZ","0.6")); sc.render.resolution_x = en; sc.render.resolution_y = en*9//16
for k in gor:
    p,h,f = KAM[k]; c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(f); o = bpy.data.objects.new("k",c); sc.collection.objects.link(o); a = C4@Vector(p); o.location = a; o.rotation_euler = ((C4@Vector(h))-a).to_track_quat('-Z','Y').to_euler(); sc.camera = o; sc.render.filepath = f"/root/is/on/{ad}_{k}.png"; t = time.time(); bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t,1),flush=True)
