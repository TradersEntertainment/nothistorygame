# batarya_yer.py — mevzinin yerleşimi (tek kaynak): oyun JSON'u okur, Blender yer gölgesini aynı listeden pişirir.
# satır: [küme, parça, x, y, z, ry, rx, rz, ölçek]  (topun köküne göre; derece)
import json, math, random
R = random.Random(1453); L = []
def k(ku, p, x, y, z, ry=0., rx=0., rz=0., s=1.): L.append([ku,p,round(x,3),round(y,3),round(z,3),round(ry,1),round(rx,1),round(rz,1),round(s,3)])
S,D,M = "bat_sepet","bat_depo","mevzi_esya"
# --- ana sepetler: iki sıra; sol ortadaki gülle yemiş, toprağı içeri dökülmüş
k(S,"SepetA",5.42,-0.02,-6.40,35); k(S,"SepetB",6.70,-0.02,-6.33,200); k(S,"SepetD",7.98,-0.02,-6.40,100,s=1.02)
k(S,"SepetD",6.02,1.86,-6.46,250,0,-2,0.96); k(S,"SepetOrta2",7.92,1.39,-6.47,70,0,1.5,0.97)
k(S,"SepetB",-5.42,-0.02,-6.40,310); k(S,"SepetC",-6.72,-0.02,-6.36,170); k(S,"SepetA",-7.98,-0.02,-6.42,140)
k(S,"SepetOrta",-5.50,1.74,-6.47,20,0,1.5,0.95); k(S,"SepetD",-7.90,1.90,-6.47,160,0,-1,0.96)
# kum torbaları: patlak sepetin üstüne yama, sepet diplerine istif
for x,y,z,ry,rz in ((-6.45,1.40,-6.62,15,6),(-6.98,1.37,-6.66,-20,-4),(-6.70,1.53,-6.60,80,0)): k(S,"TorbaA" if ry != 80 else "TorbaB",x,y,z,ry,-8,rz)
for x,z,ry,y in ((8.62,-5.62,8,0),(9.22,-5.70,-6,0),(9.80,-5.60,12,0),(8.92,-5.68,2,0.145),(9.52,-5.66,-9,0.145),(9.20,-5.66,20,0.29)): k(S,R.choice(("TorbaA","TorbaB")),x,y,z,ry,0,R.uniform(-3,3))
for x,z,ry,y in ((-8.86,-5.72,-8,0),(-9.46,-5.66,10,0),(-9.15,-5.68,-3,0.145)): k(S,R.choice(("TorbaA","TorbaB")),x,y,z,ry,0,R.uniform(-3,3))
# yan devam sırası: setin önünde tek kat
for i,x in enumerate((9.35,10.62,11.86)): k(S,("SepetOrta","SepetOrta2","SepetOrta")[i],x,-0.03,-7.30+0.10*(i%2),70*i+20,R.uniform(-3,3),R.uniform(-3,3))
for i,x in enumerate((-9.32,-10.60,-11.88)): k(S,("SepetOrta2","SepetOrta","SepetOrta2")[i],x,-0.03,-7.28-0.08*(i%2),95*i+50,R.uniform(-3,3),R.uniform(-3,3))
# yan duvarlar: toprak set içinde aralıklı sepetler (x ±13)
for sx in (-1,1):
    for i,z in enumerate((-6.0,-4.68,-3.36,-2.04,-0.72,0.62,1.95,3.70,5.00,6.30,7.62,8.95,10.25)): k(S,"SepetOrta" if (i+(sx > 0))%2 else "SepetOrta2",sx*(13.05+R.uniform(-0.08,0.08)),-0.04,z,R.uniform(0,360),R.uniform(-3,3),sx*R.uniform(-1,5),R.uniform(0.92,1.0))
# setin sırtında düşmana bakan sivri kazıklar
for sx in (-1,1):
    for i in range(8): k(S,"KazikA" if i%2 else "KazikB",sx*(4.95+i*1.12+R.uniform(-0.2,0.2)),0.95+R.uniform(-0.1,0.06),-8.95+R.uniform(-0.15,0.15),R.uniform(-14,14),-58+R.uniform(-9,9),0,R.uniform(0.9,1.1))
for x,y,z,ry in ((10.3,-0.02,-6.18,4),(10.45,-0.02,-5.86,-3),(10.36,0.25,-6.02,1),(-10.55,-0.02,-6.14,-5)): k(S,"Cali",x,y,z,ry)
# yere ve sepetlere saplı oklar
for x,y,z,ry,rx,rz in ((2.55,0.,-5.75,0,-24,-32),(-4.55,0.,-4.35,0,-28,-16),(9.7,0.,-3.9,0,-40,-8),(-9.4,0.,-2.6,0,-31,10),(10.4,0.,1.9,0,-36,14),(-7.9,0.,-4.7,0,-44,2),(6.40,3.02,-6.40,0,-30,20),(-8.1,3.10,-6.40,0,-35,-12),(10.9,0.,4.4,0,-30,-12),(-10.6,0.,5.6,0,-38,8),(-5.45,3.32,-6.45,0,-22,16)): k(S,"Ok",x,y,z,ry,rx,rz,1.1)
# --- barut deposu (sol) ve gülleler (sağ)
k(D,"Ortu",-3.40,0,2.98); k(M,"FiciKapali",-3.43,0,2.65,0); k(M,"FiciKapali",-3.36,0,3.25,40); k(M,"FiciAcik",-4.16,0,2.10,25); k(M,"FiciKapali",-3.27,0,1.98,70); k(M,"FiciKapak",-2.985,0.150,1.74,-150,68,0)
k(M,"Hartuc",-3.28,0.655,1.98,20); k(M,"HartucYatik",-3.44,0,1.47,60); k(M,"Hartuc",-3.70,0,1.53,-40); k(D,"SuFicisi",-3.52,0,0.98,200); k(M,"Kova",-3.06,0,0.98,15); k(M,"KovaKulp",-3.06,0.282,0.98,15,62)
k(D,"Kup",-3.40,0,-2.0,30)
for i,(x,z) in enumerate(((4.405,-1.19),(5.115,-1.19),(4.405,-0.48),(5.115,-0.48),(4.405,0.23))): k(D,("IriGulleA","IriGulleB","IriGulleC")[i%3],x,0,z,70*i)
k(D,"IriGulleB",4.76,0.487,-0.835,140); k(D,"GulleYatagi",4.76,0,-0.48)
k(D,"SehpaYatik",2.45,0,3.9,0); k(M,"Kova",3.68,0,4.78,40); k(M,"KovaKulp",3.68,0.282,4.78,40,-58)
def yasli(X,Z,ry,l):                                 # ikinci sehpa: kepçe, süpürge ve manivela kütüğe basar, sırığa yaslanır
    k(D,"Sehpa",X,0,Z,ry); c,s_ = math.cos(math.radians(ry)),math.sin(math.radians(ry))
    for p,x,z,rz in l: k(M,p,X+x*c+z*s_,0.138,Z-x*s_+z*c,ry,15.0,rz)
yasli(7.30,-3.55,78,(("Kepce",-0.30,-0.338,2),("Sunger",0.03,-0.336,-1.5),("Manivela",0.33,-0.340,-4)))
k(M,"Manivela",-2.35,0.033,7.05,64,90,0); k(M,"Manivela",-2.12,0.034,7.18,76,90,0); k(M,"Kama",-1.95,0.0,6.55,40); k(M,"Kama",-2.28,0.0,6.35,-70)
# --- geri çit ve sancaklar
for i in range(9): k(D,("CitKazikA","CitKazikB","CitKazikC")[(i*2)%3],-11.0+i*2.75,0,11.6+0.03*math.sin(i*2.),75*i,R.uniform(-4,4),R.uniform(-4,4))
for i in range(8): k(D,"CitIpA" if i%2 else "CitIpB",-11.0+i*2.75,0,11.6,0)
for x,z,c,ry in ((-12.35,11.9,"SancakA",12),(12.35,11.9,"SancakB",-8),(8.75,-7.95,"SancakA",20),(-8.7,-7.95,"SancakB",6)): k(D,"Direk",x,0 if z > 0 else 0.9,z,40); k(D,c,x+0.03,4.42 if z > 0 else 5.32,z,ry)
# kırıntı: taş, yonga, saman (çoğu yürüme yolunun kenarında)
for p,x,z in (("KirintiTasA",5.9,-4.9),("KirintiTasB",-5.6,-4.6),("KirintiTasA",3.4,-2.2),("KirintiTasB",6.6,0.9),("KirintiTasA",-2.9,-4.2),("KirintiTasB",9.6,-1.5),("KirintiTasA",-8.9,1.2),("KirintiTasB",4.3,8.8),("KirintiTasA",-5.8,8.9),("KirintiTasB",1.2,9.6),("KirintiTasA",11.0,8.6),
    ("KirintiYonga",3.6,3.3),("KirintiYonga",-2.7,-0.6),("KirintiYonga",5.6,-3.4),("KirintiYonga",-1.4,7.9),("KirintiYonga",2.9,-4.6),
    ("KirintiSamanA",-4.6,1.6),("KirintiSamanB",-2.9,6.9),("KirintiSamanA",3.5,1.5),("KirintiSamanB",6.0,2.4),("KirintiSamanA",-6.4,5.4),("KirintiSamanB",7.6,6.6),("KirintiSamanA",0.6,8.3),("KirintiSamanB",-3.9,-3.6),("KirintiSamanA",8.8,-3.6),("KirintiSamanB",-9.6,-0.6)): k(D,p,x,0.012,z,R.uniform(0,360),0,0,R.uniform(0.85,1.2))
# --- meşaleler (gece ışığı sahnede)
MES = ((-8.62,0,-5.28),(8.40,0,-5.22),(-6.9,0,12.15),(6.9,0,12.15),(6.40,0,-2.90))
for i,(x,y,z) in enumerate(MES[:4]): k(D,"Mesale",x,y,z,50*i,R.uniform(-2,2),R.uniform(-2,2))
# --- ikinci istif: sol sepet duvarının dibinde (yürüme sınırının dışı, x -11,9): sıra fıçı, örtülü çift, açık fıçı, hartuçlar, kum torbaları
for x,y,z,ry in ((-11.88,0,-3.95,10),(-11.93,0,-3.27,95),(-11.86,0,-2.60,200),(-11.90,0.655,-3.60,50),(-11.90,0.655,-2.94,140),(-11.89,0,1.53,20),(-11.82,0,2.13,80)): k(D,"FiciSade",x,y,z,ry)
k(D,"Ortu",-11.86,0,1.86); k(M,"FiciAcik",-11.84,0,-1.82,40); k(M,"FiciKapak",-11.53,0.150,-1.62,150,68,0)
for x,y,z,ry in ((-11.88,0,-1.10,88),(-11.62,0,-0.90,70),(-11.80,0.145,-1.02,96)): k(S,"TorbaB" if y == 0 else "TorbaA",x,y,z,ry)
for x,y,z,ry in ((-11.86,0,-0.18,92),(-11.84,0,0.44,86),(-11.88,0.145,0.13,95)): k(S,"TorbaA" if y == 0 else "TorbaB",x,y,z,ry)
# --- (diplerdeki toprak yığını: batarya_zemin.py toprak) üst sıranın altında iki yanda çift kalas (alttaki sepetlerin ağzına ve toprağına oturur)
for sx,xm,y,rz in ((1,6.14,1.79,-2.2),(-1,-6.72,1.80,1.0)):
    for z,d in ((-6.72,1.2),(-6.20,-1.6)): k(S,"Kalas",xm,y,z,d,0,rz)
for z,d in ((-6.70,-2.0),(-6.22,2.4)): k(S,"Kalas",7.92,1.335,z,d,0,0.5,0.52)
k(S,"TorbaB",6.98,1.72,-6.36,8,0,-4); k(S,"TorbaA",7.02,1.72,-6.62,-6,0,-3)
k(D,"Mesale",6.40,0,-2.90,30,1.0,-1.5)
A = "bat_alet"          # iş eşyası (çarpışmasız, alçak): halat kangalı, taşıma tomrukları, kürek
# iş kümesi: kızak tomrukları, halat ve kürek güllelerin yanında toplu; ön toprak boş kalsın
k(A,"Tomruk",7.30,-0.012,0.70,78); k(A,"Tomruk",7.52,-0.014,1.16,70,0,0,0.96); k(A,"Tomruk",7.95,-0.012,1.66,88,0,0,1.02); k(A,"HalatYer",8.55,0.004,0.10,-35); k(A,"KurekYer",9.35,0.0,-0.95,112); k(D,"KirintiYonga",0.35,0.004,-5.72,40); k(D,"KirintiYonga",1.75,0.004,-5.95,170,0,0,0.9)
# --- siperliğin eşiği: iki direk arasında yarı gömülü üç kalas (kapağın altı havada kalmasın)
for i,x in enumerate((-2.72,0.0,2.72)): k(S,"Kalas",x,0.022-0.006*i,-6.47+0.02*(i%2),(0.6,-0.8,180.5)[i],0,(0.3,-0.2,0.2)[i])
# --- iş izi, sol açıklık: kum torbası taşıyan teskere (iki manivela kol, beş tahta), kazılmış toprak yığını ve saplı kürek, çalı demeti
def teskere(X, Z, ry):
    c,s_ = math.cos(math.radians(ry)),math.sin(math.radians(ry)); y_ = lambda x,z: (X+x*c+z*s_,Z-x*s_+z*c)
    for sx in (-0.27,0.27): x,z = y_(sx,-0.94); k(M,"Manivela",x,0.040,z,ry+(1.2 if sx > 0 else -0.8),90,0)
    for i in range(5): x,z = y_(0.0,-0.40+i*0.20); k(S,"Kalas",x,0.076,z,ry+R.uniform(-3,3)+(180 if i%2 else 0),0,R.uniform(-1,1),0.285)
    for x_,z_,y,d in ((0.02,-0.22,0.095,3),(-0.02,0.20,0.095,-5),(0.0,-0.02,0.232,9)): x,z = y_(x_,z_); k(S,"TorbaA" if d > 0 else "TorbaB",x,y,z,ry+d,0,R.uniform(-2,2))
teskere(-6.35,2.55,58)
k(A,"KurekYer",-7.62,0.50,3.52,150,48,8); k(S,"Cali",-8.55,-0.02,1.30,28); k(D,"KirintiTasA",-7.1,0.012,2.0,80); k(D,"KirintiYonga",-5.6,0.012,3.4,10)
def yaz(yol): json.dump({"esya":L,"mesale":[list(q) for q in MES]},open(yol,"w"),separators=(",",":"))
if __name__ == "__main__": import sys; yaz(sys.argv[1]); print(len(L))
