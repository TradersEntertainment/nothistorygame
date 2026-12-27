# yeni_ciz_bl.py -- <glb> <cikti_on_eki> : ham kisiyi Blender'da cizer: tam boy, yuz on, yuz capraz, yuz yan (4 png). Yalniz bakmak icin.
import bpy,sys,math; sys.argv=sys.argv if '--' in sys.argv else [sys.argv[0],'--']+sys.argv[1:]
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=a[0])
M=[o for o in bpy.data.objects if o.type=='MESH']; P=[o.matrix_world@v.co for o in M for v in o.data.vertices]
lo=Vector([min(p[i] for p in P) for i in range(3)]); hi=Vector([max(p[i] for p in P) for i in range(3)]); H=hi.z-lo.z; print('NE boy',H,'en',hi.x-lo.x,'der',hi.y-lo.y,'ucgen',sum(len(o.data.polygons) for o in M))
S=bpy.context.scene; S.render.engine='BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; W.node_tree.nodes['Background'].inputs[0].default_value=(.32,.36,.42,1); S.view_settings.view_transform='Standard'
aci=float(a[2]) if len(a)>2 else 0.0
def isik(az,el,g,b):
    L=bpy.data.lights.new('l','SUN'); L.energy=g; L.angle=b; o=bpy.data.objects.new('l',L); S.collection.objects.link(o); o.rotation_euler=(math.radians(90-el),0,math.radians(az+aci))
isik(-35,40,2.4,.15); isik(60,15,.8,.5)
C=bpy.data.cameras.new('c'); c=bpy.data.objects.new('c',C); S.collection.objects.link(c); S.camera=c; C.type='ORTHO'
kafa=[p for p in P if p.z>lo.z+H*.86]; ox=sum(p.x for p in kafa)/len(kafa); oy=sum(p.y for p in kafa)/len(kafa)
YAKIN=len(a)>3 and a[3]=='yuz'; zk=hi.z-H*(.105 if YAKIN else .125); ek=H*(.17 if YAKIN else .27)
for ad,az,z,en,w,h in (('tam',0,lo.z+H/2,H*1.04,620,900),('on',0,zk,ek,900,900),('capraz',38,zk,ek,900,900),('yan',90,zk,ek,900,900)):
    t=math.radians(az+aci); C.ortho_scale=en; S.render.resolution_x=w; S.render.resolution_y=h; c.location=(ox+math.sin(t)*3,oy-math.cos(t)*3,z); c.rotation_euler=(math.pi/2,0,t); S.render.filepath=a[1]+'_'+ad+'.png'; bpy.ops.render.render(write_still=True)
