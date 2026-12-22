import sys; sys.argv=[sys.argv[0]]; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from sahne import *
hepsi(); sc=bpy.context.scene
for ad in ("kol","kapi","halka0","halka1","halka2"):
    for o in GRUP[ad]: o.hide_render=True
def isik(tip,p,g,renk,**k):
    l=bpy.data.lights.new("i",tip); l.energy=g; l.color=renk
    for a,b in k.items(): setattr(l,a,b)
    o=bpy.data.objects.new("i",l); o.location=C4@Vector(p); sc.collection.objects.link(o)
isik('POINT',(0,H-0.32,0.3),190,z.hx("dfeeff"),shadow_soft_size=0.25); isik('SPOT',(-3.0,2.06,0),110,z.hx("ffc070"),spot_size=2.0,spot_blend=0.6,shadow_soft_size=0.05); isik('POINT',(0,1.3,-1.6),26,z.hx("6ff2c8"),shadow_soft_size=0.12)
kutu((1.6,0.05,0.1),(0,H-0.13,0.3),z.isikli("e8f4ff",14.))
c=bpy.data.cameras.new("k"); c.type='PANO'; c.panorama_type='EQUIRECTANGULAR'; o=bpy.data.objects.new("k",c); sc.collection.objects.link(o); o.location=C4@Vector((0,1.5,0.6)); o.rotation_euler=(math.pi/2,0,0); sc.camera=o
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=True; sc.render.resolution_x=512; sc.render.resolution_y=256; sc.render.image_settings.file_format='OPEN_EXR'; sc.render.filepath='/root/is/blender/garaj/out/yansima.exr'; bpy.ops.render.render(write_still=True)
