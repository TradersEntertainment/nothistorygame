import sys, time, math; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2
from kit import *
import esya
ad=sys.argv[1]; t=time.time(); S.BINA[ad](); print({k:sum(len(p.vertices)-2 for o in v for p in o.data.polygons) for k,v in GRUP.items()},round(time.time()-t)); sc=bpy.context.scene
w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(0.10,0.13,0.24,1); b.inputs[1].default_value=0.6
def lam(p,g,c,r=0.11): l=bpy.data.lights.new("i",'POINT'); l.energy=g; l.color=c; l.shadow_soft_size=r; o=bpy.data.objects.new("i",l); o.location=C4@Vector(p); sc.collection.objects.link(o)
lam((9.35,5.0,-1.27),1400,(1,.35,.075)); lam((-4.,2.,-.3),40,(1,.8,.55),.5); lam((2.2,2.7,.9),25,(1,.6,.25),.1)
bpy.ops.mesh.primitive_plane_add(size=40,location=(0,-1.25,0),rotation=(math.radians(90),0,0)); m=bpy.data.materials.new("d"); m.node_tree.nodes["Principled BSDF"].inputs[0].default_value=(.05,.06,.07,1); bpy.context.object.data.materials.append(m)
c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(30); ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); ko.location=C4@Vector((-3.25,1.6,-8.75)); ko.rotation_euler=((C4@Vector((0,3.0,0)))-ko.location).to_track_quat('-Z','Y').to_euler(); sc.camera=ko
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=float(sys.argv[3]) if len(sys.argv)>3 else 1.2; sc.render.resolution_x=900; sc.render.resolution_y=900; sc.render.filepath=sys.argv[2]; bpy.ops.render.render(write_still=True); print("sn",round(time.time()-t))
