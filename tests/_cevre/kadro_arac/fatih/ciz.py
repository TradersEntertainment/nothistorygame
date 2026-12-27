# ciz.py <glb> <cikti.jpg> [doku.png|-] [kume=yuz|boy|hepsi] : kadro kisisini dinlenme durusunda cizer (yalniz bakmak icin)
import bpy,sys,math,os
from mathutils import Vector
from PIL import Image
g,c=sys.argv[1:3]; dk=sys.argv[3] if len(sys.argv)>3 else '-'; kume=sys.argv[4] if len(sys.argv)>4 else 'yuz'
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=g)
for o in bpy.data.objects:
    if o.type=='ARMATURE':
        o.animation_data_clear(); o.data.pose_position='REST'
M=[o for o in bpy.data.objects if o.type=='MESH' and o.name.split('.')[0]!='Icosphere']
if dk!='-':
    im=bpy.data.images.load(dk)
    for m in bpy.data.materials:
        if m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type=='TEX_IMAGE': n.image=im
for m in bpy.data.materials:
    if m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type=='BSDF_PRINCIPLED': n.inputs['Specular IOR Level'].default_value=.15; n.inputs['Roughness'].default_value=.9
S=bpy.context.scene; S.render.engine='BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True
bg=W.node_tree.nodes.get('Background') or W.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value=(.55,.58,.62,1); bg.inputs[1].default_value=.9
S.view_settings.view_transform='Standard'
def isik(az,el,g,b):
    L=bpy.data.lights.new('l','SUN'); L.energy=g; L.angle=b; o=bpy.data.objects.new('l',L); S.collection.objects.link(o); o.rotation_euler=(math.radians(90-el),0,math.radians(az+90))
isik(-35,40,2.0,.15); isik(60,15,.7,.5)
C=bpy.data.cameras.new('c'); c0=bpy.data.objects.new('c',C); S.collection.objects.link(c0); S.camera=c0; C.type='PERSP'; C.lens=85; C.clip_start=.01
# model: on +X (gltf), blender: on +X, yukari Z, sag(+Z gltf) = -Y
yuz=[('on',0,0,.885,.21),('uc',38,0,.885,.21),('yan',90,0,.885,.21),('ucs',-38,0,.885,.21),('arka',180,0,.86,.21),('arkac',140,5,.86,.21),('alt',10,-22,.875,.21),('ust',0,22,.885,.21)]
boy=[('on',0,0,.5,1.08),('uc',38,0,.5,1.08),('yan',90,0,.5,1.08),('arka',180,0,.5,1.08),('gogus',0,0,.72,.42),('etek',0,0,.2,.45),('kol',-60,10,.74,.5),('kol2',60,10,.74,.5)]
yaka=[('a',20,18,.80,.13),('b',-20,18,.80,.13),('c',55,18,.80,.13),('d',-55,18,.80,.13)]
L={'yaka':yaka,'yuz':yuz,'boy':boy,'hepsi':yuz+boy}[kume]; B=int(os.environ.get('B',640)); K=[]
S.render.resolution_x=S.render.resolution_y=B
for ad,az,el,z,en in L:
    t=math.radians(az); e=math.radians(el); d=en*85/36; h=Vector((.02 if en<.5 else 0,0,z)); c0.location=h+Vector((math.cos(t)*math.cos(e),math.sin(t)*math.cos(e),math.sin(e)))*d
    c0.rotation_euler=(h-c0.location).to_track_quat('-Z','Y').to_euler(); f=os.path.abspath(c)+'_%s.png'%ad; S.render.filepath=f; bpy.ops.render.render(write_still=True); K.append(f)
O=Image.new('RGB',(B*4,B*((len(K)+3)//4)))
for i,f in enumerate(K): O.paste(Image.open(f).convert('RGB'),(i%4*B,i//4*B)); os.remove(f)
O.save(c,quality=92)
