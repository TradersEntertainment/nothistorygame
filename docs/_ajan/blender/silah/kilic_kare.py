"""kilic_kare.py <glb> <cikti.png> [yakin] : modeli dört yandan gösterir (balçak bölgesi)"""
import bpy,sys,math
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.device='CPU';s.render.resolution_x=420;s.render.resolution_y=620
w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.75,.78,.85,1);w.node_tree.nodes['Background'].inputs[1].default_value=.9
l=bpy.data.objects.new('g',bpy.data.lights.new('g','SUN'));l.data.energy=3;l.rotation_euler=(.7,.3,.5);s.collection.objects.link(l)
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));s.collection.objects.link(c);s.camera=c;c.data.type='ORTHO'
from PIL import Image
T=Image.new('RGB',(420*4,620*2))
ob=[o for o in bpy.data.objects if o.type=='MESH'];V=[o.matrix_world@v.co for o in ob for v in o.data.vertices]
E=[max(range(3),key=lambda i:max(v[i] for v in V)-min(v[i] for v in V))][0]
for r,(mer,ol) in enumerate([(None,1.08),(-0.36,0.34)]):
    for k in range(4):
        an=k*math.pi/4;d=Vector((math.cos(an),math.sin(an)*0,math.sin(an))) if E==1 else Vector((math.cos(an),math.sin(an),0))
        up=Vector((0,1,0)) if E==1 else Vector((0,0,1))
        m=Vector((0,0,0));
        if mer is not None:m=up*mer
        z=d.normalized();x=up.cross(z);y=z.cross(x)
        from mathutils import Matrix
        M=Matrix((x,y,z)).transposed().to_4x4();M.translation=m+z*3;c.matrix_world=M;c.data.ortho_scale=ol
        s.render.filepath=f'C:/oyun/kare/_r{r}{k}.png';bpy.ops.render.render(write_still=True);T.paste(Image.open(s.render.filepath).convert('RGB'),(k*420,r*620))
T.save(a[1])
