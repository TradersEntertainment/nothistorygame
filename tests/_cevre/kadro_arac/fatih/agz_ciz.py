# agz_ciz.py <yamali.glb> <cikti.jpg> : agiz sekillerini (kapali, A, E, O, U, F ...) onden ve 3/4'ten cizer
import sys,json,math; src=open('ciz.py',encoding='utf8').read().split("yuz=[")[0]; exec(src)
from mathutils import Matrix
ar=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; ar.data.pose_position='POSE'; sys.path.insert(0,'C:/oyun/ot/tools/agiz35'); from sekil import SIRA,DURUM
ay=json.load(open('C:/oyun/ot/tools/agiz35/ayar.json',encoding='utf8'))['fatih']; ag=[o for o in M if o.data.shape_keys][0]; pb=ar.pose.bones['Jaw']; r0=pb.bone.matrix_local.copy(); B=480; S.render.resolution_x=S.render.resolution_y=B; K=[]
C.lens=85
for q in ar.pose.bones: q.matrix_basis=Matrix.Identity(4)
bpy.context.view_layer.update()
ZM=bool(os.environ.get('ZUM'))
if ZM: B=960; S.render.resolution_x=S.render.resolution_y=B
for sk in (['A','E'] if ZM else ['-','A','E','I','O','U','F','S']):
    for k in ag.data.shape_keys.key_blocks[1:]: k.value=1.0 if k.name==sk else 0.0
    th=0 if sk=='-' else (DURUM[sk]|ay.get('durum',{}).get(sk,{}))['cene']*ay['cene']; o=r0.to_translation(); pb.matrix=Matrix.Translation(o)@Matrix.Rotation(th,4,(0,1,0))@Matrix.Translation(-o)@r0; bpy.context.view_layer.update()
    for az,el in (((-40,0),(40,0)) if ZM else ((0,0),(38,-6))):
        t=math.radians(az); e=math.radians(el); h=Vector((.05,0,.842)) if not ZM else Vector((.06,.018 if az>0 else -.018,.838)); c0.location=h+Vector((math.cos(t)*math.cos(e),math.sin(t)*math.cos(e),math.sin(e)))*(.05 if ZM else .10)*85/36
        c0.rotation_euler=(h-c0.location).to_track_quat('-Z','Y').to_euler(); f='D:/oyun_gecici/FATIH/_ag%d.png'%len(K); S.render.filepath=f; bpy.ops.render.render(write_still=True); K.append(f)
O=Image.new('RGB',(B*(2 if ZM else 4),B*(2 if ZM else 4)))
for i,f in enumerate(K): O.paste(Image.open(f).convert('RGB'),(i%(2 if ZM else 4)*B,i//(2 if ZM else 4)*B)); os.remove(f)
O.save(c,quality=92)
