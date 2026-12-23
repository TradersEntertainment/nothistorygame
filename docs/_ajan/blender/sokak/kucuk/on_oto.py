# on_ic.py <grup> <çıkış> <x,y,z,hx,hy,hz,fov> <kimlik,..> [pay json] : modülün kendi lambalarıyla gece önizlemesi (Cycles, 900x506)
import sys, time, math, json; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, isaret, bina
from kit import *
import importlib; [importlib.import_module(q) for q in ("esya","uzak","araba")]
ad, cik = sys.argv[1:3]; K = list(map(float,sys.argv[3].split(","))); ids = set(map(int,sys.argv[4].split(","))); pay = {int(a):b for a,b in json.loads(sys.argv[5]).items()} if len(sys.argv) > 5 else {}
t=time.time(); S.BINA[ad](); sc=bpy.context.scene; print({k:sum(len(p.vertices)-2 for o in v for p in o.data.polygons) for k,v in GRUP.items()},round(time.time()-t))
[bpy.data.objects.remove(o) for o in GRUP.get(ad+"_cam",[])]
for o in GRUP[ad]:      # ışıyan yüzler
    me=o.data
    if "isr" in me.attributes:
        n=len(me.vertices); a=[0.]*n; me.attributes["isi"].data.foreach_get("value",a); k=int(round(a[0]))
        if k in ids: 
            for m in me.materials:
                nt=m.node_tree; b=nt.nodes.get("BSDF"); at=nt.nodes.new("ShaderNodeAttribute"); at.attribute_name="isr"
                if b and "Emission Color" in b.inputs: nt.links.new(at.outputs["Color"],b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value=0.6
w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(0.30,0.36,0.50,1); b.inputs[1].default_value=1.
bpy.ops.mesh.primitive_plane_add(size=30); _m=bpy.data.materials.new("d"); _m.node_tree.nodes["Principled BSDF"].inputs[0].default_value=(.05,.055,.06,1); _m.node_tree.nodes["Principled BSDF"].inputs[2].default_value=0.15; bpy.context.object.data.materials.append(_m)
l=bpy.data.lights.new("i","POINT"); l.energy=420; l.color=(1,.35,.075); l.shadow_soft_size=.11; o=bpy.data.objects.new("i",l); o.location=C4@Vector((-3.5,4.2,2.5)); sc.collection.objects.link(o); l=bpy.data.lights.new("i","POINT"); l.energy=30; l.color=(.5,.9,1); l.shadow_soft_size=.5; o=bpy.data.objects.new("i",l); o.location=C4@Vector((2,1,-2)); sc.collection.objects.link(o)
for kim,p,renk,g,r in isaret.ISIK.get(ad,[]):
    if int(kim) in ids: l=bpy.data.lights.new("i",'POINT'); l.energy=g*pay.get(int(kim),1.); l.color=renk; l.shadow_soft_size=r; o=bpy.data.objects.new("i",l); o.location=p; sc.collection.objects.link(o)
c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(K[6]); ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); ko.location=C4@Vector(K[:3]); ko.rotation_euler=((C4@Vector(K[3:6]))-ko.location).to_track_quat('-Z','Y').to_euler(); sc.camera=ko; c.clip_start=0.02
sc.render.engine='CYCLES'; sc.cycles.samples=16; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=1.4; sc.render.resolution_x=960; sc.render.resolution_y=540; sc.render.filepath=cik; bpy.ops.render.render(write_still=True); print("sn",round(time.time()-t))
