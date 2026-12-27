# yeni_hazirla.py <iskeletli_ham.glb> <cikti.glb> [ucgen=22000] [yuz_payi=.5] : Tripo'nun iskeletli kisisini acar, kose sayisini azaltir.
# Yuz ve el korunur (agirlikli azaltma); doku ve kemik agirliklari kalir. Sonra kadro_iskelet.py.
import bpy,sys
from mathutils import Vector
g,c=sys.argv[1:3]; hed=int(sys.argv[3]) if len(sys.argv)>3 else 22000
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=g)
M=[o for o in bpy.data.objects if o.type=='MESH' and o.vertex_groups]; assert len(M)==1,[o.name for o in bpy.data.objects]
for x in [o for o in bpy.data.objects if o.type=='MESH' and o not in M]: bpy.data.objects.remove(x)
o=M[0]; me=o.data; bpy.context.view_layer.objects.active=o; o.select_set(True)
print('NE once',len(me.polygons),'kose',len(me.vertices),'kemik',len(o.vertex_groups))
# kopuk uv dikisi olan koseler birlesmeden azaltma ayirir: once ayni yerdekileri kaynat (uv dongude durur)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
ad={v.index:v.name for v in o.vertex_groups}; P=o.vertex_groups.new(name='_koru'); basad=('Head','FacialBone','L_Eye','R_Eye')
el=lambda n: any(k in n for k in ('Hand','Thumb','Index','Mid','Ring','Pinky'))
hx=[v for v in me.vertices if sum(q.weight for q in v.groups if ad.get(q.group) in basad)>.5]; z1=max(v.co.z for v in hx); z0=min(v.co.z for v in hx)
eksen=0 if (max(v.co.x for v in hx)-min(v.co.x for v in hx))<0 else None
for v in me.vertices:
    b=sum(q.weight for q in v.groups if ad.get(q.group) in basad); e=sum(q.weight for q in v.groups if el(ad.get(q.group,'')))
    P.add([v.index],max(min(1,b),.75*min(1,e)),'REPLACE')
m=o.modifiers.new('d','DECIMATE'); m.ratio=hed/len(me.polygons); m.vertex_group='_koru'; m.invert_vertex_group=True; m.vertex_group_factor=3.0; m.use_collapse_triangulate=True
bpy.context.view_layer.objects.active=o
while o.modifiers[0].name!='d': bpy.ops.object.modifier_move_up(modifier='d')
bpy.ops.object.modifier_apply(modifier='d'); o.vertex_groups.remove(o.vertex_groups['_koru'])
for p in o.data.polygons: p.use_smooth=True
hf=sum(1 for p in o.data.polygons if sum(sum(q.weight for q in o.data.vertices[i].groups if o.vertex_groups[q.group].name in basad) for i in p.vertices)/3>.5)
print('NE sonra',len(o.data.polygons),'bas',hf)
bpy.ops.export_scene.gltf(filepath=c,export_format='GLB',export_animations=False,export_skins=True,export_yup=True,export_image_format='AUTO',export_all_influences=False)
