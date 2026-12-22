# koridor.py <spp> <en> : YALNIZ DENEME PROJESİ — Nihat'ın odasının kapısından görünen koridorun pişmiş görüntüsü (oyunda koridoru bureau.gd kurar)
#   Ölçü, renk, kapı ve açıklık yerleri bureau.gd'den: COR_W 4, COR_H 3,4, C_COR_WALL, C_COR_LOW, C_RUG, DOORS, OPEN_W/OPEN_E. Çıktı: eşikten bakan eş-dikdörtgen panorama.
import sys, math; sys.path[0:0] = ['/root/is/blender/buro','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from ofis import *; from mathutils import Vector
grup("kor"); L_ = 60.0; KRE = q2.boya2("d8caa0"); ALT = q2.dz("4d7c6e",0.44,0.08,0.30); TAV = q2.boya2("d9d0b4")
kutu((4.0,0.02,L_),(0,-0.010,-L_/2-0.1),q2.dz("a08a62",0.35,0.10),pah=0,seg=1)
for i in range(16):
    for j in range(60):
        if (i+j)%2 == 0: kutu((0.250,0.002,0.250),(-1.875+i*0.25,0.0005,-0.225-j*0.25),q2.dz("c8b88a",0.34,0.10),pah=0,seg=1)
kutu((1.40,0.012,L_-0.6),(0,0.008,-L_/2),q2.kum("7c2f2c"),pah=0.003); [kutu((0.06,0.014,L_-0.6),(s*0.66,0.009,-L_/2),q2.kum("d9a84a"),pah=0.003) for s in (-1,1)]; [kutu((0.010,0.014,L_-0.6),(s*0.58,0.0091,-L_/2),q2.kum("d9a84a"),pah=0.001) for s in (-1,1)]
kutu((4.4,0.1,L_),(0,3.45,-L_/2-0.1),TAV,pah=0,seg=1); kutu((4.4,3.4,0.1),(0,1.7,-L_-0.1),KRE,pah=0,seg=1)
AC = {-1:[(-4.2,-8.6),(-15.3,-18.7),(-27.3,-31.2),(-33.0,-35.0)],1:[(-2.2,-7.0),(-10.5,-17.5),(-19.0,-23.4),(-25.0,-28.5),(-29.2,-31.2),(-36.5,-55.5)]}
KP = [(1,-8.5,"ffc060"),(-1,-12.25,"ffb070"),(-1,-25.5,"ff9a60"),(-1,-38.0,"ffc070"),(-1,-42.5,"ffa860"),(-1,-47.0,"ff7a30"),(-1,-51.5,"ffb060")]
def dolu(s,a,b):
    u = a-b; zc = (a+b)/2; x = s*2.0; kutu((0.1,3.4,u),(x+s*0.05,1.7,zc),KRE,pah=0,seg=1); kutu((0.030,1.02,u),(x-s*0.012,0.51,zc),ALT,pah=0.002)
    n = max(1,round(u/0.92)); g = u/n
    for i in range(n): kutu((0.020,0.62,g-0.20),(x-s*0.030,0.60,a-g*(i+0.5)),ALT,pah=0.008,seg=2); [kutu((0.014,0.016 if q else 0.66,g-0.13 if q else 0.016),(x-s*0.030,0.60+(0.335 if q == 1 else -0.335 if q == 2 else 0),a-g*(i+0.5)+(0 if q else (g/2-0.072))),ALT,pah=0.004) for q in (0,1,2)]
    kutu((0.055,0.060,u),(x-s*0.026,1.045,zc),CEVK,pah=0.014,seg=3); kutu((0.045,0.150,u),(x-s*0.022,0.075,zc),CEVK,pah=0.010,seg=3); kutu((0.040,0.070,u),(x-s*0.018,2.86,zc),CEVK,pah=0.012,seg=3); kutu((0.13,0.13,u),(x-s*0.04,3.35,zc),TAV,pah=0.045,seg=4)
for s in (-1,1):
    ara = sorted(AC[s]+[(zz+0.52,zz-0.52) for q,zz,_ in KP if q == s],reverse=True); c = -0.10
    for a,b in ara:
        if c-a > 0.05: dolu(s,c,a)
        kapi = abs((a-b)-1.04) < 0.01; h = 2.34 if kapi else 2.85
        kutu((0.1,3.4-h,a-b),(s*2.05,h+(3.4-h)/2,(a+b)/2),KRE,pah=0,seg=1); [kutu((0.16,h+0.05,0.12),(s*2.0,(h+0.05)/2,q),CEVK,pah=0.012,seg=3) for q in (a,b)]; kutu((0.18,0.14,a-b+0.24),(s*2.0,h+0.05,(a+b)/2),CEVK,pah=0.016,seg=3)
        if kapi:
            col = [k[2] for k in KP if k[0] == s and abs(k[1]-(a+b)/2) < 0.1][0]; kutu((0.02,2.3,1.0),(s*2.75,1.15,(a+b)/2),q2._bir("ka"+col,lambda m,c_=col: m.son((0,0,0),0.9,0.,isik=q2.hx(c_),isikg=1.6)),pah=0,seg=1)
            with ic((s*2.06,0,b+0.05),(0,s*52,0)): kutu((0.045,2.28,0.94),(0,1.14,0.47),CEV,pah=0.006); [kutu((0.060,0.80,0.66),(0,yy,0.47),CEV,pah=0.014,seg=3) for yy in (0.60,1.62)]; torna([(0,0),(0.026,0.004),(0.030,0.02),(0.012,0.03),(0.012,0.05),(0,0.05)],(-s*0.03,1.06,0.86),PIR,(0,0,s*90),n=24)
            kutu((0.012,0.13,0.36),(s*1.955,2.52,(a+b)/2),PIRE,pah=0.003)
        else:
            u = a-b; kutu((3.0,0.02,u),(s*3.5,-0.012,(a+b)/2),q2.dz("8a6a40",0.5),pah=0,seg=1); kutu((0.1,3.4,u+4),(s*5.0,1.7,(a+b)/2),KRE,pah=0,seg=1); [kutu((3.0,3.4,0.1),(s*3.6,1.7,q),KRE,pah=0,seg=1) for q in (a+0.05,b-0.05)]; kutu((0.05,1.0,u),(s*4.93,0.5,(a+b)/2),ALT,pah=0.002); kutu((0.45,0.75,min(u-1,2.2)),(s*4.6,0.375,(a+b)/2),CEV,pah=0.02,seg=3)
        c = b
    dolu(s,c,-L_)
kutu((4.4,0.02,0.02),(0,3.3,-0.11),TAV); BZ = q2.dz("e8e6dc",0.4)
for k in range(12):
    zz = -3.0-5*k; kutu((0.22,0.05,1.30),(0,3.365,zz),BZ,pah=0.015,seg=3); [silindir(0.017,1.18,(s*0.055,3.315,zz),q2._bir("tup",lambda m: m.son((0,0,0),0.9,0.,isik=q2.hx("f4f0dc"),isikg=5.0)),(90,0,0),16) for s in (-1,1)]
sc = bpy.context.scene; w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.03,0.028,0.035,1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
def isik_(p,hedef,guc,renk,a,b):
    l = bpy.data.lights.new("a","AREA"); l.energy = guc; l.color = q2.hx(renk)[:3]; l.shape = 'RECTANGLE'; l.size = a; l.size_y = b; o = bpy.data.objects.new("a",l); sc.collection.objects.link(o); P = C4@Vector((*p,1)); H = C4@Vector((*hedef,1)); o.location = P.xyz; o.rotation_euler = (H.xyz-P.xyz).to_track_quat('-Z','Y').to_euler()
for k in range(12): zz = -3.0-5*k; isik_((0,3.28,zz),(0,0,zz),52,"f2ecd0",1.2,0.2)
for s in (-1,1):
    for a,b in AC[s]: isik_((s*3.6,3.0,(a+b)/2),(s*3.6,0,(a+b)/2),60,"ffd9a0",1.2,1.2)
for k in range(6): isik_((0,0.4,-3.0-10*k),(0,3.4,-3.0-10*k),26,"ffd8a8",3.4,8.0)      # döşemeden tavana dönen pay
isik_((0,2.3,-0.12),(0,0.6,-3),10,"ffb060",1.0,1.2)
c = bpy.data.cameras.new("k"); o = bpy.data.objects.new("k",c); sc.collection.objects.link(o); sc.camera = o; c.type = 'PANO'
try: c.panorama_type = 'EQUIRECTANGULAR'
except Exception: c.cycles.panorama_type = 'EQUIRECTANGULAR'
o.location = (C4@Vector((0,1.5,-0.30,1))).xyz; o.rotation_euler = (math.radians(90),0,0); sc.render.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[1]); sc.cycles.max_bounces = 5; sc.cycles.use_denoising = True; en = int(sys.argv[2]); sc.render.resolution_x = en; sc.render.resolution_y = en//2; sc.render.resolution_percentage = 100; sc.view_settings.view_transform = 'Raw'; sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '16'
sc.render.use_border = True; sc.render.border_min_x = 0.23; sc.render.border_max_x = 0.77; sc.render.border_min_y = 0.0; sc.render.border_max_y = 1.0; sc.render.use_crop_to_border = False
sc.render.filepath = "/root/is/blender/buro/out/koridor_pano.exr"; bpy.ops.render.render(write_still=True); print("KORIDOR",en)
