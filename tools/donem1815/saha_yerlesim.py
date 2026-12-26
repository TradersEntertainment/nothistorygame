# saha_yerlesim.py : Waterloo ovasinin cevresi (ciftlik, agaclar, cit, cavdar, iki ordu, kamp atesi) -> scripts/kum/bolum/waterloo_cevre.json. Merkez: Napolyon'un topu, on -z.
import json,math,random
rg=random.Random(1815); V=[]; n=[0]
def koy(k,x,z,yaw=0.,o=1.,y=0.,ad='',**ay): n[0]+=1; V.append('{"kimlik": "v%04d", "kayit": "%s", "konum": [%.3f, %.3f, %.3f], "yaw": %.3f, "olcek": %.3f, "tohum": %d, "ayar": %s, "ad": "%s"}'%(n[0],k,x,y,z,yaw,o,100+n[0],json.dumps(ay,ensure_ascii=False),ad or 'c%d'%n[0]))
CX,CZ=-74,-205      # La Haye Sainte: yolun solunda, vadide
koy('es_saha_ciftlik',CX,CZ,14,1,-.35,'ciftlik')
for i in range(6):
    for j in range(2): koy('es_saha_mese',CX-19+i*7.5+rg.uniform(-1,1),CZ+31+j*7+rg.uniform(-1,1),rg.uniform(0,360),rg.uniform(.42,.55))      # meyve bahcesi
for i in range(17): koy('es_saha_cali',CX-24+i*3.1,CZ+45+rg.uniform(-.4,.4)+(i-8)*.05,rg.uniform(0,360),rg.uniform(1.,1.35))                       # bahce citi
for x,z,k,o in ((CX-34,CZ-6,'disbudak',1.),(CX-41,CZ+9,'mese',1.1),(CX+31,CZ-14,'mese',1.),(CX+4,CZ-34,'disbudak',1.15),(CX-16,CZ-36,'mese',1.05)): koy('es_saha_'+k,x,z,rg.uniform(0,360),o)
for i in range(11): koy('es_saha_kavak',-26-i*1.9+rg.uniform(-.8,.8),-120-i*21+rg.uniform(-3,3),rg.uniform(0,360),rg.uniform(.85,1.1))              # Charleroi yolunun kavaklari
for i in range(8): koy('es_saha_kavak',64+i*17+rg.uniform(-3,3),-172-i*8+rg.uniform(-3,3),rg.uniform(0,360),rg.uniform(.8,1.05))
for x,z,k,o in ((96,-140,'mese',1.),(108,-150,'disbudak',.9),(150,-96,'mese',1.1),(166,-108,'mese',.9),(-150,-120,'disbudak',1.),(-164,-104,'mese',1.),(-172,-38,'mese',1.1),(186,-20,'disbudak',1.),(196,10,'mese',.95),(-190,46,'mese',1.),(-120,96,'disbudak',1.05),(-104,110,'mese',.9),(-40,128,'mese',1.1),(28,120,'disbudak',1.),(44,132,'mese',1.),(110,104,'mese',1.05),(140,84,'disbudak',.9)): koy('es_saha_'+k,x,z,rg.uniform(0,360),o)
for i in range(26):      # uzak koru cizgisi
    a=rg.uniform(-.95,.95); r=rg.uniform(300,430); koy('es_saha_'+rg.choice(('mese','disbudak','mese','kavak')),math.sin(a)*r,-math.cos(a)*r,rg.uniform(0,360),rg.uniform(.9,1.4))
def bos(x,z):      # atis hatti, saf, batarya ve yuruyus yolu acik kalsin
    if -10<x<15 and z<20: return False
    if abs(z)<12 and abs(x)<48: return False
    if -26<x<16 and -8<z<24: return False
    return not (abs(x-CX)<34 and abs(z-CZ)<48)
L=[]
while len(L)<78:
    q=rg.random(); a=rg.uniform(-1.9,1.9) if q<.8 else rg.uniform(-math.pi,math.pi); r=rg.uniform(17,120)**1.0; x,z=math.sin(a)*r,-math.cos(a)*r
    if bos(x,z) and all((x-u)**2+(z-w)**2>26 for u,w in L): L.append((x,z))
for i,(x,z) in enumerate(L):
    for j in range(2 if i%3 else 3): koy('es_saha_cavdar',x+rg.uniform(-2.6,2.6)*j,z+rg.uniform(-2,2)*j,rg.uniform(-25,25),rg.uniform(.7,1.05))
for i in range(22):
    x,z=rg.uniform(-60,60),rg.uniform(-70,60)
    if bos(x,z): koy('es_saha_cali',x,z,rg.uniform(0,360),rg.uniform(.5,1.))
T=dict(tur='hat_piyade',taraf='fransiz')
for x,z,s,d in ((-78,20,120,'saf'),(-120,8,90,'kol'),(64,30,120,'saf'),(112,16,90,'kol'),(-34,46,120,'saf'),(22,56,120,'saf')): koy('tabur',x,z,180+rg.uniform(-3,3),1,0,'',sayi=s,duzen=d,**T)
for i in range(7): koy('tabur',-250+i*80+rg.uniform(-9,9),-486+rg.uniform(-10,10),rg.uniform(-4,4),1,0,'',tur='hat_piyade',taraf='muttefik',sayi=90,duzen='saf')
for x,z in ((-27,17),(26,20),(41,34),(-58,34)): koy('ates',x,z,0,1,0,'',tur='kamp')
for x,z,a in ((-31,4.4,12),(-24.6,3.6,-20),(16,4.2,8),(25,4.8,-14),(34,5.2,22),(43,6,-6)): koy('es_fr_sandik',x,z,a)
for x,z,a in ((-34.4,2.8,0),(10.2,1.6,30),(19.2,2.2,10),(28.2,2.6,50),(37.2,3.8,0)): koy('es_fr_yigin',x,z,a)
for x,z in ((-35.2,-.4),(14.6,-1.6),(23.6,-1.0),(32.8,-.4)): koy('es_fr_kova',x,z,rg.uniform(0,360))
open('C:/oyun/ot/scripts/kum/bolum/waterloo_cevre.json','w',encoding='utf-8',newline='\n').write('{\n"surum": 1,\n"set": "bos",\n"donem": "1815",\n"varliklar": [\n'+',\n'.join(V)+'\n],\n"noktalar": [],\n"tetikler": [],\n"goc": {}\n}\n'); print(len(V),'varlik')
