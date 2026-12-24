"""kalkan_kenar.py <glb> <cikti.jpg>: kalkanın kenarına ve iki yanına yakın bakış (kayış ucu taşıyor mu)"""
import bpy,sys,math
from mathutils import Vector
G,O=sys.argv[1:3]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=G)
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.device='CPU';s.render.resolution_x=s.render.resolution_y=520
w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.7,.72,.75,1);w.node_tree.nodes['Background'].inputs[1].default_value=1.0
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));s.collection.objects.link(c);s.camera=c;c.data.type='ORTHO'
from PIL import Image
T=Image.new('RGB',(520*4,520*2));i=0
for hed,yon,b in(((0,0,0),(1,0,0),1.08),((0,0,.45),(1,0,0),.22),((0,0,-.45),(1,0,0),.22),((0,0,-.45),(.5,0,-1),.22),((0,0,0),(-1,0,0),1.08),((0,0,.45),(-1,0,0),.22),((0,0,-.45),(-1,0,0),.22),((0,0,.45),(.5,0,1),.22)):
    h=Vector((hed[0],hed[2],hed[1]));y=Vector((yon[0],yon[2],yon[1])).normalized();c.location=h+y*3;c.rotation_euler=(-y).to_track_quat('-Z','Y').to_euler();c.data.ortho_scale=b
    s.render.filepath='C:/oyun/kare/_kk.png';bpy.ops.render.render(write_still=True);T.paste(Image.open(s.render.filepath).convert('RGB'),((i%4)*520,(i//4)*520));i+=1
T.save(O,quality=92)
