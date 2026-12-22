# Nihat'ın odası: sarkıt lamba (sıcak), bankacı lambası, zaman penceresi (mor-mavi), koridordan sızan sıcak ışık
import bpy, math
from kit import *
import malz as z
CANLI = [0]      # sarkıt lamba oyunda gerçek zamanlı (kişilerin gölgesi yere düşsün)
YER = {"cita":(3.02,2.4,3.0,0),"cekmece":(-2.5,0.77,5.24,0),"damga":(0.98,0.82,3.95,0),"kol":(-0.92,0.852,4.66,0),"saathalka":(-2.97+0.03,2.2,3.0,90),"takvim":(-2.985,1.75,4.5,90),"kurucu":(-1.5,1.95,5.996,180),"dosya":(-0.45,0.8375,4.15,0),"kapsul":(-0.62,0.98,4.66,0),"kure":(2.3,1.1,1.5,0)}
def isiklar(sc):
    w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(*z.hx("2c2430"),1); b.inputs[1].default_value=0.25
    def l(tip,p,h,g,renk,**k):
        i=bpy.data.lights.new("i",tip); i.energy=g; i.color=z.hx(renk)
        for a,b_ in k.items(): setattr(i,a,b_)
        o=bpy.data.objects.new("i",i); sc.collection.objects.link(o); a=C4@Vector(p); q=C4@Vector(h); o.location=a; o.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); return o
    l('POINT',(0,2.530,3.0),(0,0,0),150,"ffc684",shadow_soft_size=0.04)
    # bankacı lambası: sümende ve ahşapta süren havuz; ikinci küçük pay arkaya, lambriye ve koltuğa
    l('AREA',(-0.27,1.075,4.60),(-0.27,0.0,4.50),22,"ffbe78",shape='RECTANGLE',size=0.24,size_y=0.10)
    l('POINT',(-0.27,1.05,5.02),(0,0,0),5.0,"ffb870",shadow_soft_size=0.06)
    # zaman penceresi: üst yarı mor, alt yarı turuncu-pembe; sedire, perdeye, parkeye yumuşak düşer
    l('AREA',(3.52,2.15,3.0),(0.4,0.6,3.0),26,"a07ef0",shape='RECTANGLE',size=2.4,size_y=0.7)
    l('AREA',(3.52,1.40,3.0),(0.8,0.2,2.8),24,"ff8878",shape='RECTANGLE',size=2.4,size_y=0.7)
    l('AREA',(0,2.2,-1.2),(0,0.6,1.5),44,"ffd6a0",shape='RECTANGLE',size=1.6,size_y=1.2)
    # tavandan dönen dolgu (hafif serin: koyu yer siyaha çökmesin ama sarı da olmasın)
    l('AREA',(0,2.40,1.2),(0,0.0,1.9),12,"e8c8b8",shape='RECTANGLE',size=4.6,size_y=1.6)
    l('AREA',(0,2.40,5.0),(0,0.0,5.2),9,"e8c8b8",shape='RECTANGLE',size=4.4,size_y=1.2)
    l('AREA',(0,1.55,5.90),(0,0.35,4.6),5,"d8bcc4",shape='RECTANGLE',size=2.6,size_y=0.6)      # masanın çalışma yanı, diz boşluğu
    l('AREA',(0,0.80,3.0),(0,3,3.0),15,"ffc890",shape='RECTANGLE',size=5.2,size_y=5.0)      # döşemeden tavana dönen ılık pay
    l('AREA',(-0.6,2.30,3.7),(-0.6,1.55,6.0),7,"ffc78a",shape='RECTANGLE',size=3.6,size_y=0.7)
    # tablo lambaları (ek4.tablo_lambasi): teşkilât şeması ve zaman haritası
    l('AREA',(-2.826,2.225,1.0),(-2.99,1.55,1.0),6.0,"ffcf98",shape='RECTANGLE',size=0.40,size_y=0.03)
    l('AREA',(-1.87,2.340,0.172),(-1.87,1.65,0.0),7.0,"ffcf98",shape='RECTANGLE',size=0.44,size_y=0.03)
    l('POINT',(-2.62,1.56,5.40),(0,0,0),0.12,"ffb040",shadow_soft_size=0.03)
def kabuk(sc):
    m=bpy.data.materials.new("kabuk"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(0.05,0.04,0.03,1)
    def k(b,p):
        me=bpy.data.meshes.new("k"); x,y,q=[v/2 for v in b]; V=[(sx*x+p[0],sy*y+p[1],sz*q+p[2]) for sx in (-1,1) for sy in (-1,1) for sz in (-1,1)]
        me.from_pydata([C4@Vector(v) for v in V],[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); me.materials.append(m); o=bpy.data.objects.new("k",me); sc.collection.objects.link(o)
    k((0.04,3.6,6.9),(-3.10,1.5,3)); k((6.9,0.04,6.9),(0,3.08,3)); k((6.9,0.04,6.9),(0,-0.10,3)); k((6.9,3.6,0.04),(0,1.5,6.10))
