# bak2.py <spp> <en> <kamera,...> [yalnız modül,..] : modelin hızlı önizlemesi (Cycles, pişirmeden)
import sys, time, os; sys.path[0:0] = ['/root/is/blender/buro','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import isik, ofis, math
from kit import *
t=time.time(); ofis.hepsi(); sc=bpy.context.scene
gz=os.environ.get("GIZ","dosya,kapsul").split(",")
for a,(x,y,zz,r) in ofis.YER.items():
    for o in GRUP[a]:
        o.matrix_world=C4@T((x,y,zz))@R(0,r,0)@C4.inverted()@o.matrix_world
        if a in gz: o.hide_render=True
q=GRUP["cita"]
for i in range(1,9):
    for o in q[:]: n=o.copy(); sc.collection.objects.link(n); n.matrix_world=C4@T((0,i*0.012,0))@C4.inverted()@o.matrix_world
isik.isiklar(sc)
KAM={"oyuncu":((0,1.62,1.2),(0.1,1.15,4.6),75),"giris":((-0.35,1.62,0.25),(0.5,1.05,4.8),75),"pencere":((-1.6,1.62,1.7),(3,1.35,3.1),75),"dolap":((1.3,1.62,1.6),(-2.9,1.1,3.4),75),"masa":((-0.35,1.62,3.0),(0.15,0.8,4.35),62),"geri":((-1.9,1.62,5.4),(0.9,1,0),75),
"y_yanak1":((2.35,1.62,1.9),(3.3,1.7,4.3),60),"y_yanak2":((2.35,1.62,4.1),(3.3,1.7,1.7),60),"y_yanak3":((2.2,0.9,3.0),(3.25,2.6,3.0),70),"y_yanak4":((2.3,2.3,3.0),(3.3,0.9,3.0),70),
"y_lambri":((-0.6,1.1,1.9),(-1.9,0.6,0.0),42),
"y_yer1":((-1.5,1.35,1.9),(-1.9,0.35,0.0),62),"y_yer2":((1.2,1.3,3.0),(2.4,0.15,3.0),62),
"y_minder":((1.75,1.25,2.2),(2.75,0.55,3.0),55),"y_portmanto":((1.05,1.45,1.75),(2.45,1.05,0.45),55),"y_perde":((1.9,1.45,3.9),(2.9,1.2,4.75),50),"y_boru":((-0.45,1.45,3.6),(-0.75,1.12,4.6),52),"y_lamba":((-0.1,1.25,3.95),(-0.32,0.98,4.62),50),"y_daktilo":((0.2,1.3,3.7),(0.45,0.9,4.25),50),"y_koltuk":((0.2,1.35,5.2),(0.1,0.8,4.2),62),"y_sepet":((-0.6,1.25,3.4),(-0.86,0.85,3.98),45),"y_takvim":((-1.9,1.7,4.3),(-3,1.75,4.4),45),"y_saat":((-1.7,1.75,3.0),(-3,2.05,3.0),50),"y_bati":((0.0,1.5,3.9),(-3,1.3,3.9),50),"y_kiris":((-1.2,1.7,3.2),(-2.6,2.95,4.6),55),"y_guney":((0.6,1.5,3.2),(1.7,1.4,0),60),"y_wiki":((-0.8,1.6,1.4),(-3,1.5,1.0),55),"y_yastik":((2.0,1.0,2.6),(2.85,0.7,2.2),45),"y_yastik2":((2.0,1.0,3.4),(2.85,0.7,3.8),45),"y_lambalik":((0,1.6,1.8),(0,2.68,3.0),45),"y_lambaust":((0,2.2,1.4),(0,2.70,3.0),40),"y_kure":((1.2,1.5,1.9),(2.3,1.1,1.5),50),"y_masaalti":((0,1.3,2.6),(0,0.35,3.9),60),"y_dolap2":((1.5,1.6,4.2),(2.6,1.0,5.5),60),"y_radyo":((-1.8,1.6,4.6),(-2.6,1.4,5.4),50),"y_kose":((0.2,1.5,5.7),(1.0,0.6,4.4),70)}
sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[1]); sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=0.6; sc.render.resolution_x=int(sys.argv[2]); sc.render.resolution_y=int(sys.argv[2])*9//16
print("KURULDU",round(time.time()-t),"ucgen",sum(len(o.data.loop_triangles) if o.data.calc_loop_triangles() is None else 0 for l in GRUP.values() for o in l),flush=True)
if os.environ.get("TERS"):      # ters yüz denetimi: arka yüzler mor
    m=bpy.data.materials.new("ters"); nt=m.node_tree; nt.nodes.clear(); g=nt.nodes.new("ShaderNodeNewGeometry"); mx=nt.nodes.new("ShaderNodeMix"); mx.data_type='RGBA'; e=nt.nodes.new("ShaderNodeEmission"); o_=nt.nodes.new("ShaderNodeOutputMaterial"); mx.inputs[7].default_value=(1,0,1,1); d=nt.nodes.new("ShaderNodeVectorMath"); d.operation='DOT_PRODUCT'; nt.links.new(g.outputs["Normal"],d.inputs[0]); nt.links.new(g.outputs["Incoming"],d.inputs[1]); nt.links.new(d.outputs["Value"],mx.inputs[6]); nt.links.new(g.outputs["Backfacing"],mx.inputs[0]); nt.links.new(mx.outputs[2],e.inputs[0]); nt.links.new(e.outputs[0],o_.inputs[0]); bpy.context.view_layer.material_override=m; sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'; sc.view_settings.exposure=0; sc.cycles.use_denoising=False
for k in (sys.argv[3].split(",") if sys.argv[3] != "hepsi" else KAM):
    p,h,f=KAM[k]; t=time.time(); c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(f); c.clip_start=0.02; ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a=C4@Vector(p); q=C4@Vector(h); ko.location=a; ko.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); sc.camera=ko
    sc.render.filepath=f"/root/is/on/{os.environ.get('TERS','')}{k}.png"; bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t),flush=True)
