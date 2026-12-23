import sys,bpy,math
from mathutils import Vector
from PIL import Image
S='/tmp/claude-0/s/752809200498/scratchpad/'
T=[]
for ad in sys.argv[2:]:
    for gz in ((.6,-1,.55),(-.8,-.7,-.25),(.1,-.35,1)):
        bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
        bpy.ops.import_scene.gltf(filepath=ad)
        ob=[o for o in sc.objects if o.type=='MESH']
        P=[o.matrix_world@Vector(c) for o in ob for c in o.bound_box]
        lo=Vector([min(p[i] for p in P) for i in range(3)]); hi=Vector([max(p[i] for p in P) for i in range(3)]); m=(lo+hi)/2; b=(hi-lo).length
        sc.render.engine='CYCLES'; sc.cycles.samples=14; sc.cycles.use_denoising=False; sc.render.resolution_x=sc.render.resolution_y=420; sc.render.image_settings.file_format='JPEG'; sc.view_settings.view_transform='Standard'
        cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.angle=.4
        g=Vector(gz).normalized(); co.location=m+g*b*2.6; co.rotation_euler=(-g).to_track_quat('-Z','Y').to_euler()
        li=bpy.data.lights.new('l','SUN'); li.energy=2.6; l=bpy.data.objects.new('l',li); l.rotation_euler=(.7,.5,.3); sc.collection.objects.link(l)
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.6,.65,.7,1); w.node_tree.nodes['Background'].inputs[1].default_value=.7
        sc.render.filepath=S+'st/_e.jpg'; bpy.ops.render.render(write_still=True); T.append(Image.open(S+'st/_e.jpg').copy())
o=Image.new('RGB',(3*420,len(T)//3*420))
for i,t in enumerate(T): o.paste(t,((i%3)*420,(i//3)*420))
o.save(sys.argv[1],quality=90)
