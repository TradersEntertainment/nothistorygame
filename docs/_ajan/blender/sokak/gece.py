# gece.py <spp> <en> <kamera,...> : bütün sokağı kurar, oyundaki gece ışığıyla render eder
import sys, time; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, math, yerlesim
from kit import *
t=time.time(); sc=bpy.context.scene
def kur():
    adlar=sorted({y[0] for y in yerlesim.Y}); [S.BINA[a]() if a!="kaldirim" else None for a in adlar]
    for a in adlar:
        if a not in ("yol",) and a in GRUP or a=="yol":   # tek ağ: binlerce ayrı parça eşitlemeyi tıkıyordu
            bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in GRUP[a]]; bpy.context.view_layer.objects.active=GRUP[a][0]
            if len(GRUP[a])>1: bpy.ops.object.convert(target='MESH'); bpy.ops.object.join()
            GRUP[a]=[bpy.context.view_layer.objects.active]; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        ob=GRUP[a]; K=bpy.data.collections.new(a); [K.objects.link(o) for o in ob]; [sc.collection.objects.unlink(o) for o in ob]
        for y in [q for q in yerlesim.Y if q[0]==a]:
            e=bpy.data.objects.new(a,None); e.instance_type='COLLECTION'; e.instance_collection=K; sc.collection.objects.link(e); e.matrix_world=C4@T(y[1:4])@R(0,y[4],0)@Matrix.Diagonal((y[5],1,1,1))@C4.inverted()
def isik(tip,p,g,renk,**k):
    l=bpy.data.lights.new("i",tip); l.energy=g; l.color=renk
    for a,b in k.items(): setattr(l,a,b)
    o=bpy.data.objects.new("i",l); o.location=C4@Vector(p); sc.collection.objects.link(o); return o
def gece():
    w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(*S.z.hx("33486e"),1); b.inputs[1].default_value=0.09
    for p in yerlesim.LAMBA: isik('POINT',p,420,S.z.hx("ff9c48"),shadow_soft_size=0.12)
    a=isik('AREA',(0,2.2,1.6),160,S.z.hx("cfe6ff"),shape='RECTANGLE',size=4.2,size_y=1.6); a.rotation_euler=(math.radians(60),0,0)
def kam(p,h,fov):
    c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(fov); c.clip_start=0.05; ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a=C4@Vector(p); q=C4@Vector(h); ko.location=a; ko.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); return ko
KAM={"acilis":((-1.2,1.6,10),(0,0.6,3.0),60),"acilis2":((-1.2,1.6,10),(0,2.2,3.0),70),"kapi":((0.6,1.5,2.6),(-1.0,1.4,17),72),"sag":((0,1.6,3.4),(-14,1.8,11),72),"sol":((0,1.6,3.4),(14,1.8,11),72)}
if __name__=="__main__":
    kur(); gece(); print("KUR",round(time.time()-t))
    sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[1]); sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.cycles.sample_clamp_indirect=4; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=1.2; sc.render.resolution_x=int(sys.argv[2]); sc.render.resolution_y=int(sys.argv[2])*9//16
    for k in sys.argv[3].split(","):
        t=time.time(); sc.camera=kam(*KAM[k]); sc.render.filepath=f"/root/is/blender/sokak/gece_{k}.png"; bpy.ops.render.render(write_still=True); print("KARE",k,round(time.time()-t),flush=True)
