# pano.py: ORTAK PARCA. Herhangi bir .glb'nin onden/yandan/arkadan (ve yuz, el yakin) panosunu ceker; model yapim dongusunun gozu.
#   blender --background --factory-startup -t 4 --python pano.py -- <cikti.jpg> <model.glb>[,<model2.glb>..] [gorunus,gorunus..] [px] [poz] [kare boy/en orani]
# Kadro .glb'sinin yanindaki <ad>_Color*.jpg varsa oyun gibi onu kullanir.
# Ayar: gorunusler on, capraz, yan, arka, arkacapraz, yuz, yuzyan, el, bel, ust, serbest:yaw:yukseklik:boy, nokta:yaw:egim:x:y:z:boy (glTF ekseni, metre) ; px kare eni; poz=T (varsayilan) ya da klip adi:kare (or. walk:10)
import bpy,sys,math,os,glob
from mathutils import Vector,Matrix
a=sys.argv[sys.argv.index('--')+1:]
cikti=a[0]; modeller=a[1].split(','); gor=(a[2] if len(a)>2 and a[2] else 'on,capraz,yan,arka,yuz').split(','); px=int(a[3]) if len(a)>3 else 520; poz=a[4] if len(a)>4 and a[4] else 'T'; oran=float(a[5]) if len(a)>5 else 1.
S=bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
S.render.engine='BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in S.render.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
S.view_settings.view_transform='Standard'; S.render.film_transparent=False
try: S.eevee.taa_render_samples=16
except Exception: pass
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.52,.56,.60,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
def isik(yon,guc,renk=(1,.96,.9)):
    l=bpy.data.lights.new('g','SUN'); l.energy=guc; l.color=renk; l.angle=.15; o=bpy.data.objects.new('g',l); S.collection.objects.link(o); o.rotation_euler=Vector(yon).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.objects.new('k',bpy.data.cameras.new('k')); S.collection.objects.link(cam); S.camera=cam; cam.data.type='PERSP'
isik((-.6,.5,-.7),3.2); isik((.5,-.8,-.2),.9,(.8,.88,1))
import tempfile; tmp=tempfile.mkdtemp(dir='D:/oyun_gecici/donem1815'); kareler=[]
def sinir(nes):
    P=[]; dg=bpy.context.evaluated_depsgraph_get()
    for o in nes:
        if o.type=='MESH':
            e=o.evaluated_get(dg); m=e.to_mesh(); n=max(1,len(m.vertices)//4000); P+=[o.matrix_world@v.co for v in list(m.vertices)[::n]]; e.to_mesh_clear()
    return Vector([min(p[i] for p in P) for i in range(3)]),Vector([max(p[i] for p in P) for i in range(3)])
for m in modeller:
    once=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=m); yeni=[o for o in bpy.data.objects if o not in once]
    for o in yeni:
        if o.type=='MESH' and o.name.startswith('Icosphere'): o.hide_render=True
    dis=[f for f in glob.glob(m[:-4]+'_Color*.jpg')+glob.glob(m[:-4]+'_Color*.png') if not f.endswith('.import')]      # oyun .glb'nin icindeki resmi degil yanindaki dosyayi okur (kadro kurali)
    if dis:
        im=bpy.data.images.load(dis[0])
        for o in yeni:
            for ms in getattr(o,'material_slots',[]):
                for n in ms.material.node_tree.nodes:
                    if n.bl_idname=='ShaderNodeTexImage': n.image=im
    arm=next((o for o in yeni if o.type=='ARMATURE'),None); ag=[o for o in yeni if o.type=='MESH' and not o.name.startswith('Icosphere')]
    if arm:
        if poz=='T': arm.data.pose_position='REST'
        else:
            kl,kr=poz.split(':'); act=[x for x in bpy.data.actions if x.name.startswith(kl)][-1]; arm.animation_data_create(); arm.animation_data.action=act
            if hasattr(act,'slots') and act.slots: arm.animation_data.action_slot=act.slots[0]
            for t in arm.animation_data.nla_tracks: t.mute=True
            S.frame_set(int(kr))
    bpy.context.view_layer.update(); lo,hi=sinir(ag); H=hi.z-lo.z; C=(lo+hi)/2
    bas=None
    if arm:
        pb=arm.pose.bones if poz!='T' else arm.data.bones
        def yer(n): b=arm.data.bones.get(n); return None if b is None else arm.matrix_world@(arm.pose.bones[n].head if poz!='T' else b.head_local)
        bas=yer('Head'); el=yer('L_Hand')
    # modelin onu: glTF +X (kadro) -> Blender +X ; esya icin de +X
    for g in gor:
        p=g.split(':'); ad=p[0]; yaw={'on':0,'capraz':40,'yan':90,'arka':180,'arkacapraz':145,'yuz':12,'yuzyan':70,'el':-20,'bel':25,'ust':30}.get(ad,0); hz=C.copy(); boy=H*1.06; pit=3
        if ad=='serbest': yaw=float(p[1]); hz.z=lo.z+H*float(p[2]); boy=H*float(p[3]); pit=float(p[4]) if len(p)>4 else 3
        if ad=='nokta': yaw,pit=float(p[1]),float(p[2]); hz=Vector((float(p[3]),-float(p[5]),float(p[4]))); boy=float(p[6])
        if ad in('yuz','yuzyan') and bas is not None: hz=bas+Vector((0,0,H*.045)); boy=H*.24
        if ad=='el' and el is not None: hz=el; boy=H*.2; yaw=0; pit=20
        if ad=='bel': hz.z=lo.z+H*.62; boy=H*.45
        if ad=='ust': hz.z=lo.z+H*.78; boy=H*.5; pit=8
        fov=.42; cam.data.angle=fov; en=max(hi.x-lo.x,hi.y-lo.y)*1.04
        if ad in('on','capraz','yan','arka','arkacapraz') : boy=max(boy,en) if len(p)<2 else boy
        d=boy/2/math.tan(fov/2); ya=math.radians(yaw); pi=math.radians(pit)
        cam.location=hz+Vector((math.cos(ya)*math.cos(pi),math.sin(ya)*math.cos(pi),math.sin(pi)))*d; cam.rotation_euler=(hz-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.clip_start=.001; cam.data.clip_end=500
        S.render.resolution_x=px; S.render.resolution_y=int(px*oran); f=f'{tmp}/{len(kareler)}.png'; S.render.filepath=f; bpy.ops.render.render(write_still=True); kareler.append(f)
    for o in yeni: bpy.data.objects.remove(o)
open(cikti+'.liste','w').write('\n'.join([str(len(gor))]+kareler))
