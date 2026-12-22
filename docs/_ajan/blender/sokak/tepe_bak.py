# tepe_bak.py <çıkış> [spp] : cami ve tepenin hızlı ön izlemesi (yerel lambalarla)
import sys, json; sys.path[0:0]=['/root/is/blender/sokak','/root/is/blender']
import bpy, math; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, isaret, bina, uzak, numpy as np; from kit import *
S.BINA["tepe"](); sc=bpy.context.scene
for o in GRUP["tepe"]:
    if "isr" in o.data.attributes:
        v=o.data.attributes["isr"].data[0].vector
        if max(v)>0: m=bpy.data.materials.new("e"); e=m.node_tree.nodes; e.clear(); q=e.new("ShaderNodeEmission"); q.inputs[0].default_value=(*v,1); c=e.new("ShaderNodeOutputMaterial"); m.node_tree.links.new(q.outputs[0],c.inputs[0]); o.data.materials.clear(); o.data.materials.append(m)
for k,p,r,g,y in isaret.ISIK["tepe"]:
    if k==956: l=bpy.data.lights.new("l",'POINT'); l.energy=g; l.color=r; l.shadow_soft_size=y; o=bpy.data.objects.new("l",l); o.location=C4@Vector(p); sc.collection.objects.link(o)
w=bpy.data.worlds.new("w"); sc.world=w; w.node_tree.nodes["Background"].inputs[0].default_value=(0.044,0.060,0.116,1)
c=bpy.data.cameras.new("c"); c.angle=math.radians(24); co=bpy.data.objects.new("c",c); sc.collection.objects.link(co); co.location=C4@Vector((20,4,11)); co.rotation_mode='QUATERNION'; co.rotation_quaternion=((C4@Vector((141,yuks(141,24)+7 if False else 22,20)))-co.location).to_track_quat('-Z','Y'); sc.camera=co
sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[2]) if len(sys.argv)>2 else 12; sc.cycles.use_denoising=False; sc.render.resolution_x=960; sc.render.resolution_y=600; sc.view_settings.exposure=1.4; sc.view_settings.view_transform='Standard'; sc.render.filepath=sys.argv[1]; bpy.ops.render.render(write_still=True)
