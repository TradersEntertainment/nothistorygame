# koridor.py <spp> <en> : YALNIZ DENEME PROJESİ — Nihat'ın odasının kapısından görünen koridorun pişmiş görüntüsü (oyunda koridoru bureau.gd kurar)
#   Ölçü, renk, kapı ve açıklık yerleri bureau.gd'den: COR_W 4, COR_H 3,4, C_COR_WALL, C_COR_LOW, C_RUG, DOORS, OPEN_W/OPEN_E. Çıktı: eşikten bakan eş-dikdörtgen panorama.
import sys, math; sys.path[0:0] = ['/root/is/blender/buro','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from ofis import *; from ek2 import duz_gor; from bmalz import gor; from mathutils import Vector
grup("kor"); L_ = 60.0; KRE = q2.boya2("d8caa0"); ALT = q2.dz("4d7c6e",0.44,0.08,0.30); TAV = q2.boya2("d9d0b4")
kutu((4.0,0.02,L_),(0,-0.010,-L_/2-0.1),q2.dz("a08a62",0.35,0.10),pah=0,seg=1)
for i in range(16):
    for j in range(60):
        if (i+j)%2 == 0: kutu((0.250,0.002,0.250),(-1.875+i*0.25,0.0005,-0.225-j*0.25),q2.dz("c8b88a",0.34,0.10),pah=0,seg=1)
kutu((1.40,0.012,L_-0.6),(0,0.008,-L_/2),q2.kum("7c2f2c"),pah=0.003); [kutu((0.06,0.014,L_-0.6),(s*0.66,0.009,-L_/2),q2.kum("d9a84a"),pah=0.003) for s in (-1,1)]; [kutu((0.010,0.014,L_-0.6),(s*0.58,0.0091,-L_/2),q2.kum("d9a84a"),pah=0.001) for s in (-1,1)]
kutu((4.4,0.1,L_),(0,3.45,-L_/2-0.1),TAV,pah=0,seg=1); kutu((4.4,3.4,0.1),(0,1.7,-L_-0.1),KRE,pah=0,seg=1)
AC = {-1:[],1:[]}      # ek 5: düz koridor (oyundaki gerçek koridoru bureau.gd kurar)
KP = [(1,-8.5,"ffc060"),(-1,-12.25,"ffb070"),(-1,-25.5,"ff9a60"),(-1,-38.0,"ffc070"),(-1,-42.5,"ffa860"),(-1,-47.0,"ff7a30"),(-1,-51.5,"ffb060")]
def girinti(s,a,b):      # bekleme girintisi: lambri, küpeşte, çerçeve, iki küre aplik, sıra, saksı
    u = a-b; zc = (a+b)/2; X = s*4.95; kutu((0.03,1.02,u+4),(X-s*0.012,0.51,zc),ALT,pah=0.002); kutu((0.055,0.060,u+4),(X-s*0.026,1.045,zc),CEVK,pah=0.014,seg=3); kutu((0.045,0.15,u+4),(X-s*0.022,0.075,zc),CEVK,pah=0.010,seg=3); kutu((0.040,0.070,u+4),(X-s*0.018,2.86,zc),CEVK,pah=0.012,seg=3)
    n = max(2,round(u/0.92)); g = u/n
    for i in range(n): kutu((0.020,0.62,g-0.20),(X-s*0.030,0.60,a-g*(i+0.5)),ALT,pah=0.008,seg=2)
    en = min(1.5,u*0.30)
    with ic((X-s*0.006,1.85,zc),(0,-s*90,0)): kutu((en,0.95,0.035),(0,0,0),CEV,pah=0.012,seg=3); kutu((en-0.12,0.83,0.01),(0,0,0.016),q2.boya2("d8c79a"),pah=0); kutu((en-0.42,0.36,0.004),(0,-0.05,0.022),q2.dz("5f7f78",0.8),pah=0); kutu((en-0.42,0.05,0.004),(0,0.24,0.022),q2.dz("9a2f2a",0.8),pah=0)
    for q in (-1,1):
        zz = zc+q*(en/2+0.42); boru([(X,1.86,zz),(X-s*0.10,1.84,zz),(X-s*0.14,1.93,zz)],0.012,PIR,10); torna([(0,0),(0.05,0),(0.045,0.012),(0,0.016)],(X,1.86,zz),PIR,(0,0,s*90),n=24); torna([(0,0),(0.04,0.0),(0.03,0.02),(0,0.02)],(X-s*0.14,1.93,zz),PIR,n=20); kure(0.085,(X-s*0.14,2.03,zz),q2._bir("aplik",lambda m: m.son((0,0,0),0.9,0.,isik=q2.hx("ffd9a0"),isikg=5.0)),n=24)
        l = bpy.data.lights.new("a","POINT"); l.energy = 16; l.color = q2.hx("ffcf98")[:3]; l.shadow_soft_size = 0.10; o = bpy.data.objects.new("a",l); bpy.context.scene.collection.objects.link(o); o.location = (C4@Vector((X-s*0.30,2.08,zz,1))).xyz
    kutu((0.46,0.055,min(u-1.2,1.9)),(X-s*0.27,0.45,zc),CEV,pah=0.012,seg=3); [kutu((0.42,0.42,0.06),(X-s*0.27,0.21,zc+q*(min(u-1.2,1.9)/2-0.14)),CEVK,pah=0.01) for q in (-1,1)]; kutu((0.05,0.34,min(u-1.2,1.9)),(X-s*0.06,0.72,zc),CEV,pah=0.012,seg=3)
    zz = b+0.42; torna([(0,0),(0.13,0),(0.19,0.30),(0.21,0.31),(0.21,0.36),(0.17,0.36),(0.16,0.32),(0,0.32)],(X-s*0.32,0,zz),q2.dz("b5633f",0.7),n=28); [levha([(-0.030,0),(0.030,0),(0.042,0.35),(0.0,0.78-0.05*(k%3)),(-0.042,0.35)],0.005,(X-s*0.32+0.05*math.cos(k*2.4),0.32,zz+0.05*math.sin(k*2.4)),q2.dz("4f7a4a",0.5),(8*math.sin(k*1.7),k*51,10*math.cos(k*2.1)),pah=0) for k in range(9)]
def aplik_(s,zz):      # tek sıcak aplik ve oda levhası (kapıdan bakınca sağ duvar)
    X = s*2.0; torna([(0,0),(0.055,0),(0.050,0.012),(0.020,0.018),(0,0.020)],(X,1.78,zz),PIR,(0,0,s*90),n=28); boru([(X-s*0.010,1.78,zz),(X-s*0.09,1.76,zz),(X-s*0.13,1.84,zz)],0.011,PIR,12); torna([(0,0),(0.040,0.0),(0.034,0.018),(0,0.022)],(X-s*0.13,1.85,zz),PIR,n=24)
    torna([(0.036,0.0),(0.060,0.030),(0.078,0.080),(0.084,0.130),(0.080,0.130),(0.074,0.080),(0.056,0.032),(0.032,0.004)],(X-s*0.13,1.865,zz),q2._bir("aplikc",lambda m: m.son(q2.hx("f0d9a8"),0.5,0.,isik=q2.hx("ffa850"),isikg=0.42)),n=30)
    l = bpy.data.lights.new("ap","POINT"); l.energy = 26; l.color = q2.hx("ffa458")[:3]; l.shadow_soft_size = 0.06; o = bpy.data.objects.new("ap",l); bpy.context.scene.collection.objects.link(o); o.location = (C4@Vector((X-s*0.17,2.06,zz,1))).xyz
    kutu((0.014,0.250,0.520),(X-s*0.006,1.68,zz-0.78),CEVK,pah=0.004,seg=2); duz_gor(0.480,0.210,(X-s*0.0142,1.68,zz-0.78),gor("p_oda","p_oda",0.5),(0,-s*90,0))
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
            col = [k[2] for k in KP if k[0] == s and abs(k[1]-(a+b)/2) < 0.1][0]; kutu((0.02,2.3,1.0),(s*2.75,1.15,(a+b)/2),q2._bir("ka"+col,lambda m,c_=col: m.son((0,0,0),0.9,0.,isik=q2.hx(c_),isikg=1.1)),pah=0,seg=1)
            with ic((s*2.06,0,b+0.05),(0,s*52,0)): kutu((0.045,2.28,0.94),(0,1.14,0.47),CEV,pah=0.006); [kutu((0.060,0.80,0.66),(0,yy,0.47),CEV,pah=0.014,seg=3) for yy in (0.60,1.62)]; torna([(0,0),(0.026,0.004),(0.030,0.02),(0.012,0.03),(0.012,0.05),(0,0.05)],(-s*0.03,1.06,0.86),PIR,(0,0,s*90),n=24)
            kutu((0.012,0.13,0.36),(s*1.955,2.52,(a+b)/2),PIRE,pah=0.003)
        else:
            u = a-b; kutu((3.0,0.02,u),(s*3.5,-0.012,(a+b)/2),q2.dz("8a6a40",0.5),pah=0,seg=1); kutu((0.1,3.4,u+4),(s*5.0,1.7,(a+b)/2),KRE,pah=0,seg=1); [kutu((3.0,3.4,0.1),(s*3.6,1.7,q),KRE,pah=0,seg=1) for q in (a+0.05,b-0.05)]; girinti(s,a,b)
            kutu((3.1,0.1,u+0.2),(s*3.5,3.45,(a+b)/2),TAV,pah=0,seg=1)      # tavanı ve yan duvarlarının lambrisi (açıktı)
            for q,y_ in ((a,-1),(b,1)):
                kutu((2.9,1.02,0.03),(s*3.5,0.51,q+y_*0.012),ALT,pah=0.002); kutu((2.9,0.060,0.055),(s*3.5,1.045,q+y_*0.026),CEVK,pah=0.014,seg=3); kutu((2.9,0.15,0.045),(s*3.5,0.075,q+y_*0.022),CEVK,pah=0.010,seg=3); kutu((2.9,0.070,0.040),(s*3.5,2.86,q+y_*0.018),CEVK,pah=0.012,seg=3); kutu((2.9,0.13,0.13),(s*3.5,3.35,q+y_*0.04),TAV,pah=0.045,seg=4)
                [kutu((0.76,0.62,0.020),(s*(2.55+0.95*i),0.60,q+y_*0.030),ALT,pah=0.008,seg=2) for i in range(3)]
                with ic((s*3.45,1.90,q+y_*0.006),(0,0 if y_ > 0 else 180,0)): kutu((0.95,0.70,0.035),(0,0,0),CEV,pah=0.012,seg=3); kutu((0.85,0.60,0.01),(0,0,0.016),q2.boya2("d8c79a"),pah=0); kutu((0.62,0.38,0.004),(0,0.01,0.022),q2.dz("7a5a4a" if y_ > 0 else "5f7f78",0.8),pah=0)
        c = b
    dolu(s,c,-L_)
kutu((4.4,0.02,0.02),(0,3.3,-0.11),TAV); BZ = q2.dz("e8e6dc",0.4)
for k in range(12):
    zz = -3.0-5*k; kutu((0.22,0.05,1.30),(0,3.365,zz),BZ,pah=0.015,seg=3); [silindir(0.017,1.18,(s*0.055,3.315,zz),q2._bir(f"tup{k == 3}",lambda m: m.son((0,0,0),0.9,0.,isik=q2.hx("fff0d0"),isikg=2.0) if k == 3 else m.son(q2.hx("cfcab8"),0.4,0.)),(90,0,0),16) for s in (-1,1)]
sc = bpy.context.scene; w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.03,0.028,0.035,1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.80
def isik_(p,hedef,guc,renk,a,b):
    l = bpy.data.lights.new("a","AREA"); l.energy = guc; l.color = q2.hx(renk)[:3]; l.shape = 'RECTANGLE'; l.size = a; l.size_y = b; o = bpy.data.objects.new("a",l); sc.collection.objects.link(o); P = C4@Vector((*p,1)); H = C4@Vector((*hedef,1)); o.location = P.xyz; o.rotation_euler = (H.xyz-P.xyz).to_track_quat('-Z','Y').to_euler()
isik_((0,3.28,-18.0),(0,0,-18.0),300,"ffdca4",1.2,0.2); isik_((0,3.20,-9.5),(0,0,-9.5),34,"9fb0e0",1.6,3.0)      # koridorun ortası soğuk ve loş: siyah boşluk yerine derinlik
aplik_(1,-3.75); aplik_(-1,-10.2); aplik_(1,-16.0); isik_((0,0.3,-13.0),(0,3.4,-13.0),16,"ffcf98",3.0,3.0)      # yakın aplikten sonra karşı duvarda ikincisi, sonra üçüncüsü: ışık-karanlık-ışık, koridorun derinliği okunur
isik_((0,3.2,-4.6),(0,0,-4.6),46,"ffcf9c",2.2,3.0); isik_((0.2,2.3,-7.0),(2.0,1.2,-8.5),20,"ffbe7c",0.5,0.5);      # yarı açık kapının kanadı kara dikdörtgen okunuyordu
isik_((0,1.9,0.6),(0,0.2,-3.2),52,"ffbe78",1.3,1.6)      # eşikten odanın ışığı sızar
c = bpy.data.cameras.new("k"); o = bpy.data.objects.new("k",c); sc.collection.objects.link(o); sc.camera = o; c.type = 'PANO'
try: c.panorama_type = 'EQUIRECTANGULAR'
except Exception: c.cycles.panorama_type = 'EQUIRECTANGULAR'
o.location = (C4@Vector((0,1.5,-0.30,1))).xyz; o.rotation_euler = (math.radians(90),0,0); sc.render.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[1]); sc.cycles.max_bounces = 5; sc.cycles.use_denoising = True; en = int(sys.argv[2]); sc.render.resolution_x = en; sc.render.resolution_y = en//2; sc.render.resolution_percentage = 100; sc.view_settings.view_transform = 'Raw'; sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '16'
sc.render.use_border = True; sc.render.border_min_x = 0.23; sc.render.border_max_x = 0.77; sc.render.border_min_y = 0.0; sc.render.border_max_y = 1.0; sc.render.use_crop_to_border = False
sc.render.filepath = "/root/is/blender/buro/out/koridor_pano.exr"; bpy.ops.render.render(write_still=True); print("KORIDOR",en)
