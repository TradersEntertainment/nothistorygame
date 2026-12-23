# Hikmet'in garajının ışığı (GARAJ2). Sahnenin kalbi: sıcak tezgâh lambası ↔ turkuaz makine. Güçler Blender W.
import bpy, math
from kit import *
import malz as z
YER = {"ic":(-2.6,1.9,-2.965,0),"levha":(0,0,-1.6,0)}
KUME = {"floresan":[0],"makine":[2,7,8,20]}      # ayrı katmanda pişen lambalar (gerisi: taban, üç yönlü). Oyun: titreme ve makinenin gücü bu katmanları çarpar
HARIC = {8:("panel","makine","kol"), 15:("kepenk","altcita","duvar_on")}      # bu lambalar şu parçalara değmez: dibindeki yüzeyde keskin üçgen, lamada kopuk parlak çizgi bırakıyorlardı
RENK = {"floresan":"dce8f0","makine":"62e8d2"}
def isiklar(sc, kis=1.0):
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (*z.hx("3a4654"),1); b.inputs[1].default_value = 0.0
    def l(tip,p,h,g,renk,**k):
        i = bpy.data.lights.new("i",tip); i.energy = g; i.color = z.hx(renk)
        for a,b_ in k.items(): setattr(i,a,b_)
        o = bpy.data.objects.new("i",i); sc.collection.objects.link(o); a = C4@Vector(p); q = C4@Vector(h); o.location = a; o.rotation_euler = (q-a).to_track_quat('-Z','Y').to_euler(); return o
    l('AREA',(0,3.045,0.3),(0,0,0.301),50,"dce8f0",shape='RECTANGLE',size=1.5,size_y=0.09)
    l('POINT',(-3.20,1.932,-0.36),(0,0,0),175,"ffb566",shadow_soft_size=0.030)
    l('POINT',(0,1.30,-1.6),(0,0,0),270,"62e8d2",shadow_soft_size=0.32)      # yarıçap büyük: asılı kablonun ve tepe mekanizmasının gölgesi duvarda leke, tavanda kutu gibi okunuyordu
    l('POINT',(-2.665,0.42,2.88),(0,0,0),6.0,"ff9440",shadow_soft_size=0.04)
    l('POINT',(3.05,2.482,0.45),(0,0,0),95,"ffc48a",shadow_soft_size=0.034)      # uzun kollu aplik: ışık rafın önünden iner, raflarda ve yerdeki eşyada sıcak havuz
    l('AREA',(0,0.030,2.925),(0,0.0,1.9),30,"ff9a4a",shape='RECTANGLE',size=4.2,size_y=0.035)      # sokak lambası kepenk altından zemine uzanır
    l('POINT',(3.47,2.24,0.05),(0,0,0),0.25,"7dff9a",shadow_soft_size=0.06)
    l('AREA',(0,1.45,-2.30),(0,1.45,-3.0),8,"58e4cc",shape='RECTANGLE',size=3.6,size_y=2.2)      # makinenin arka duvara verdiği yıkama (tüpler + çekirdek)
    l('AREA',(1.75,1.35,-0.75),(3.75,0.35,-0.15),18,"62e8d2",shape='RECTANGLE',size=1.5,size_y=0.6)      # raf altı: çekirdekten gelen tek yönlü serin ışık (makine katmanı; panelin arkası ve raf altı simsiyahtı)
    l('AREA',(-2.0,1.9,1.9),(-3.9,0.3,2.3),6,"a8b4bc",shape='RECTANGLE',size=1.2,size_y=0.7)      # tezgâh ucu köşesi
    l('POINT',(-2.40,2.255,2.745),(0,0,0),108,"ffb870",shadow_soft_size=0.028)      # kapı lambası: kepengi yandan sıyırır, çıtaların derinliği okunur
    l('AREA',(-2.55,1.15,0.0),(-3.6,0.30,0.0),11,"e0c49a",shape='RECTANGLE',size=2.8,size_y=0.5)      # tezgâh altı
    l('AREA',(0,3.02,1.4),(0,0,1.401),6,"a8b8c4",shape='RECTANGLE',size=6.0,size_y=2.6)
    l('POINT',(-3.13,0.70,-2.27),(0,0,0),1.4,"ff8a3c",shadow_soft_size=0.05)      # semaverin koru
    l('AREA',(-2.55,1.95,-1.55),(-3.28,0.85,-2.45),7,"e6cfa8",shape='RECTANGLE',size=0.6,size_y=0.4)      # semaver köşesi: odadan dönen ılık ışık
    l('AREA',(0.10,1.68,2.90),(0.25,0.0,1.50),30,"ffa45c",shape='RECTANGLE',size=2.2,size_y=0.20,spread=math.radians(62))      # delikli lamalardan süzülen sokak ışığı (çizgilerin kendisi oyunda, zeminin gölgelendiricisinde)
    l('AREA',(3.70,0.70,1.95),(2.9,0.42,2.28),18,"d0b898",shape='RECTANGLE',size=0.7,size_y=1.2)      # aynadan geri dönen ışık: kepenk yanındaki kolilerin aynaya bakan yüzü simsiyahtı
    l('AREA',(2.10,2.75,0.0),(4.0,1.7,0.0),5,"b9c6cc",shape='RECTANGLE',size=2.6,size_y=0.6)      # raf duvarının serin dolgusu: raf lambasının gölgesine yalnız tezgâhın turuncusu düşüyor, gölge pas lekesi gibi kırmızı okunuyordu
    l('AREA',(2.30,0.95,0.0),(3.9,0.45,0.0),9,"d9c6a4",shape='RECTANGLE',size=2.8,size_y=0.5)      # raf altı ve yerdeki eşya: duvara gömülüyordu
    l('AREA',(-3.05,2.62,-0.35),(-4.0,2.52,-0.35),4.5,"ffdcae",shape='RECTANGLE',size=2.4,size_y=0.35)      # 19: mantar pano: abajurun gölgesinde kalan notlar okunsun
    l('AREA',(2.86,1.05,-1.75),(3.50,0.35,-2.55),5,"62e8d2",shape='RECTANGLE',size=0.5,size_y=0.9)      # 20 (makine): köşedeki lastiklere çekirdekten kenar ışığı; panelin sağ kenarı onlardan ayrılır
    l('AREA',(2.95,1.95,1.10),(3.95,1.05,1.80),5,"cdbfa4",shape='RECTANGLE',size=0.6,size_y=1.0)      # 21: ayna çerçevesi ve köşe
def kabuk(sc):
    m = bpy.data.materials.new("kabuk"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.06,0.055,0.05,1)
    def k(b,p):
        me = bpy.data.meshes.new("k"); x,y,q = [v/2 for v in b]; V = [(sx*x+p[0],sy*y+p[1],sz*q+p[2]) for sx in (-1,1) for sy in (-1,1) for sz in (-1,1)]
        me.from_pydata([C4@Vector(v) for v in V],[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); me.materials.append(m); o = bpy.data.objects.new("k",me); sc.collection.objects.link(o)
    k((8.8,0.06,7.0),(0,3.46,0)); k((8.8,0.06,7.0),(0,-0.26,0)); k((8.8,3.8,0.06),(0,1.6,3.30)); k((8.8,3.8,0.06),(0,1.6,-3.30)); k((0.06,3.8,7.0),(-4.3,1.6,0)); k((0.06,3.8,7.0),(4.3,1.6,0))
