# Nihat'ın odası. Ana ışık sarkıt (masa ve halıda havuz); ikincil: zaman penceresinin mor-pembe alacakaranlığı ve bankacı lambasının yeşil-beyaz
# havuzu. Gerisi koyu yer siyaha çökmesin diye kısık dolgu.
#   Her lamba bir GRUBA bağlı. Işık doğrusal toplandığı için gruplar ayrı ayrı bir kez pişer (isik_grup.py) ve karis.py sayılarla karıştırır:
#   yorum denemek yeniden pişirme istemez. AGIR = seçilen karışım (ağırlık ya da (r,g,b) ağırlık); isikla.py tek geçişte bununla pişirir.
import bpy, math, os, sys, json
from kit import *
import malz as z
CANLI = [0]      # sarkıt lamba oyunda gerçek zamanlı (kişilerin gölgesi yere düşsün)
GRUPLAR = ("sarkit","banka","masa","mor","pembe","huzme","kapi","dolgu","tavan","duvar","duvar2","tablo","sema","harita","pano","dip","dip2","gok","kose","yerhuz","hale","esik","saat")
YER = {"cita":(3.02,2.4,3.0,0),"cekmece":(-2.5,0.77,5.24,0),"damga":(0.98,0.82,3.95,0),"kol":(-0.92,0.852,4.66,0),"saathalka":(-2.97+0.03,2.2,3.0,90),"takvim":(-2.985,1.75,4.5,90),"kurucu":(-1.50,1.95,5.996,180),"dosya":(-0.45,0.8375,4.15,0),"kapsul":(-0.62,0.98,4.66,0),"kure":(2.3,1.1,1.5,0)}
_K = os.path.dirname(os.path.abspath(__file__))
def agirlik():
    """BOYA=1: ham gruplar (ağırlık 1). Yoksa seçilen karışım (agirlik.json)"""
    if os.environ.get("HAM"): return {}
    try:
        W = json.load(open(_K+"/agirlik.json")); p_ = (sys.argv[2] if len(sys.argv) > 2 else "").split(",")[0]+":"
        return {**{k:v for k,v in W.items() if ":" not in k}, **{k[len(p_):]:v for k,v in W.items() if k.startswith(p_)}}      # parça:grup ağırlığı (karis.py ile aynı)
    except FileNotFoundError: return {}
def isiklar(sc):
    AG = agirlik(); al = lambda g: (lambda v: (v,v,v) if isinstance(v,(int,float)) else tuple(v))(AG.get(g,1.0))
    w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(*z.hx("2a2140"),1); b.inputs[1].default_value=0.16*max(al("dolgu"))
    def l(gr,tip,p,h,g,renk,**k):
        q_=al(gr); m=max(q_); i=bpy.data.lights.new("i",tip); i.energy=g*m; i.color=[c*v/max(m,1e-6) for c,v in zip(z.hx(renk),q_)]
        for a,b_ in k.items(): setattr(i,a,b_)
        o=bpy.data.objects.new("i",i); o["grup"]=gr; sc.collection.objects.link(o); a=C4@Vector(p); q=C4@Vector(h); o.location=a; o.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); return o
    l('sarkit','POINT',(0,2.530,3.0),(0,0,0),210,"ffc684",shadow_soft_size=0.04)
    # bankacı lambası: sümende ve ahşapta süren havuz; ikinci küçük pay arkaya, lambriye ve koltuğa
    l('banka','AREA',(-0.14,1.075,4.66),(-0.12,0.0,4.00),105,"ffd488",shape='RECTANGLE',size=0.20,size_y=0.06,spread=math.radians(128))
    l('banka','POINT',(0.08,1.12,4.86),(0,0,0),1.6,"d8f0b0",shadow_soft_size=0.06)
    # masa odakta: sarkıtın masaya düşen payı (abajurun masaya bakan yanı), dar ve ılık
    l('masa','AREA',(0.05,2.45,3.55),(0.05,0.82,4.28),42,"ffc684",shape='RECTANGLE',size=0.35,size_y=0.20,spread=math.radians(56))
    # zaman penceresi: üst yarı mor, alt yarı turuncu-pembe; sedire, perdeye, parkeye yumuşak düşer
    # (dar huzme: renk minderde, perdenin iç kenarında, kürede ve pencere önündeki parkede toplanır; karşı duvarı boyamaz)
    l('mor','AREA',(3.52,2.15,3.0),(2.25,0.20,3.0),46,"8f5cff",shape='RECTANGLE',size=2.4,size_y=0.7,spread=math.radians(64))
    l('pembe','AREA',(3.52,1.40,3.0),(2.30,0.25,2.9),56,"ff7c80",shape='RECTANGLE',size=2.4,size_y=0.7,spread=math.radians(70))
    l('mor','AREA',(3.52,1.75,3.0),(0.0,1.2,3.0),2.0,"b070e0",shape='RECTANGLE',size=2.4,size_y=1.2)
    # gün batımının kendisi: pencereden alçak ve eğik giren huzme; kayıtların gölgesi arka duvara, daktiloya, masanın doğu yüzüne ve perdenin
    # kenarına düşer. Yönü Nihat'ın durduğu yere (1,5 · 3,3) değmeyecek biçimde seçildi: canlı kişi pişmiş huzmede gölge bırakamaz.
    l('huzme','SPOT',(9.8,3.0,-3.5),(3.30,1.75,3.0),9000,"ff8f66",shadow_soft_size=0.10,spot_size=math.radians(20),spot_blend=0.15)
    # pencerenin yerdeki izi: aynı gün batımının yukarıdan süzülen payı; kayıtların gölgesiyle halının doğu yarısına düşer; batı yarısı gölgede kalır
    l('yerhuz','SPOT',(7.60,5.42,4.10),(0.55,0.0,2.35),30000,"ffa070",shadow_soft_size=0.06,spot_size=math.radians(26),spot_blend=0.2)
    l('kapi','AREA',(0,2.2,-1.2),(0,0.6,1.5),12,"ffc890",shape='RECTANGLE',size=1.6,size_y=1.2)
    # koridorun ışığı eşikten odaya dökülür: kapı boşluğunun biçiminde, parkede batıya uzanan ılık yamuk
    l('esik','SPOT',(1.25,2.35,-2.60),(-0.75,0.0,1.50),900,"ffbe6c",shadow_soft_size=0.10,spot_size=math.radians(50),spot_blend=0.4)
    l('hale','AREA',(0,2.76,3.0),(0,3.0,3.0),5.0,"ffb45c",shape='DISK',size=0.34)      # sarkıtın göbeğindeki sıcak hale: tavanın geri kalanı serin
    # tavandan dönen dolgu (hafif serin: koyu yer siyaha çökmesin ama sarı da olmasın)
    l('dolgu','AREA',(0,2.40,1.2),(0,0.0,1.9),7.0,"dcb8a8",shape='RECTANGLE',size=4.6,size_y=1.6)
    l('dolgu','AREA',(0,2.40,5.0),(0,0.0,5.2),5.5,"dcb8a8",shape='RECTANGLE',size=4.4,size_y=1.2)
    l('dolgu','AREA',(0,1.45,5.35),(0,0.35,4.40),2.4,"e0c0b0",shape='RECTANGLE',size=2.6,size_y=0.6)      # masanın çalışma yanı, diz boşluğu
    l('tavan','AREA',(-0.25,1.30,3.0),(-0.25,3,3.0),11,"ffbe74",shape='DISK',size=1.5)      # halıdan ve sümenden tavana dönen ılık pay: göbeğin çevresinde havuz, köşeler koyu
    l('gok','AREA',(2.85,1.45,3.0),(1.75,3.0,3.0),9.0,"ff8a96",shape='RECTANGLE',size=2.2,size_y=0.4,spread=math.radians(130))      # pencere denizliğinden tavana seken gün batımı pembesi
    l('kose','AREA',(2.55,1.95,4.55),(2.25,1.55,6.0),3.0,"ff9e80",shape='RECTANGLE',size=0.9,size_y=1.1,spread=math.radians(150))      # perdeden arkadaki köşeye dönen ılık pay (Nihat'ın arkasındaki duvar)
    l('duvar','AREA',(0,2.30,3.7),(0,1.40,6.0),8.0,"ffc78a",shape='RECTANGLE',size=1.6,size_y=0.5,spread=math.radians(110))      # sarkıtın arka duvardaki geniş havuzu
    l('duvar2','AREA',(-0.7,2.30,3.0),(-3.0,1.40,3.2),6.0,"ffc78a",shape='RECTANGLE',size=1.6,size_y=0.5,spread=math.radians(110))      # batı duvarındaki
    l('saat','SPOT',(-0.75,2.50,3.0),(-3.0,1.98,3.0),60,"ffc27c",shadow_soft_size=0.12,spot_size=math.radians(44),spot_blend=0.85)      # sarkıtın saate düşen payı: batı duvarının tek odağı
    # tablo lambaları (ek4.tablo_lambasi): teşkilât şeması ve zaman haritası
    l('sema','AREA',(-2.826,2.225,1.0),(-2.99,1.55,1.0),10.0,"ffc684",shape='RECTANGLE',size=0.40,size_y=0.03,spread=math.radians(104))
    l('harita','AREA',(-1.87,2.340,0.172),(-1.87,1.65,0.0),12.0,"ffc684",shape='RECTANGLE',size=0.44,size_y=0.03,spread=math.radians(104))
    # FORM Z-1, kurucu çerçevesi ve mantar pano: aynı müze lambasından, altında sıcak koni
    l('tablo','AREA',(0,2.525,5.828),(0,1.70,6.0),15.0,"ffc684",shape='RECTANGLE',size=0.42,size_y=0.03,spread=math.radians(104))
    l('tablo','AREA',(-1.50,2.525,5.828),(-1.50,1.70,6.0),13.0,"ffc684",shape='RECTANGLE',size=0.38,size_y=0.03,spread=math.radians(104))
    l('pano','AREA',(-2.826,2.125,3.815),(-2.99,1.45,3.815),10.0,"ffc684",shape='RECTANGLE',size=0.40,size_y=0.03,spread=math.radians(104))
    # kapı duvarının dibi (ayakkabılık, vantilatör) ve portmanto köşesi: iki küçük ılık pay
    l('dip','AREA',(-1.5,1.35,1.75),(-1.6,0.25,0.05),9.0,"ffd0a0",shape='RECTANGLE',size=1.8,size_y=0.5)
    l('dip2','AREA',(1.35,1.75,1.55),(2.35,0.75,0.25),11.0,"ffd2a8",shape='RECTANGLE',size=0.9,size_y=0.7)
    l('dip','POINT',(-2.62,1.56,5.40),(0,0,0),0.12,"ffb040",shadow_soft_size=0.03)
def kabuk(sc):
    m=bpy.data.materials.new("kabuk"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(0.05,0.04,0.03,1)
    def k(b,p):
        me=bpy.data.meshes.new("k"); x,y,q=[v/2 for v in b]; V=[(sx*x+p[0],sy*y+p[1],sz*q+p[2]) for sx in (-1,1) for sy in (-1,1) for sz in (-1,1)]
        me.from_pydata([C4@Vector(v) for v in V],[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); me.materials.append(m); o=bpy.data.objects.new("k",me); sc.collection.objects.link(o)
    k((0.04,3.6,6.9),(-3.10,1.5,3)); k((6.9,0.04,6.9),(0,3.08,3)); k((6.9,0.04,6.9),(0,-0.10,3)); k((6.9,3.6,0.04),(0,1.5,6.10))
