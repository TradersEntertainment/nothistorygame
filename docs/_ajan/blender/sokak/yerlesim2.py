# yerleşim 2: (model, x, y, z, yaw°, ayna, renk, ışık adı, yanan lamba kimlikleri). Aynalama yok (tabela ters okunurdu); aynı cephe iki kez yan yana gelmez.
import math, random, json, os
O = "/root/is/blender/sokak/out/"; Y = []; say = {}
HEP = [950,955,956,957,960,961,962,963,964,965]
def k(ad,x,z,yaw=0,y=0.,renk="ffffff",yan=(),oran=0.42,isik=True,kapa=()):
    say[ad] = say.get(ad,0)+1; rn = random.Random(len(Y)*131+7); j = O+ad+".json"; kim = sorted({int(q[0]) for q in json.load(open(j))}) if os.path.exists(j) else []
    on = [q for q in kim if ((0 < q < 100 and rn.random() < oran) or q in HEP or q in yan) and q not in kapa]
    Y.append({"ad":ad,"p":[round(x,3),round(y,3),round(z,3)],"yaw":round(yaw,2),"renk":renk,"isik":f"{ad}_{say[ad]}" if isik else "","yanik":on})
# garajın yakası (z 3,2)
k("cephe",0,3.2); k("bina5",9.86,3.2,yan=(902,)); k("bina2",-8.76,3.2,oran=.5); k("bina4",20.18,3.2,yan=(903,),oran=.62); k("bina1b",-19.55,3.2,yan=(904,)); k("bina1b",31.15,3.2,yan=(904,),oran=.62); k("bina3",-31.4,3.2,yan=(901,970)); k("bina2b",41.9,3.2,kapa=(17,)); k("bina2b",-41.6,3.2); k("bina5",52.1,3.2,yan=(902,)); k("bina1b",-52.4,3.2)
# karşı yaka (z 17,5)
k("bina1",-3.9,17.5,180,yan=(900,3,966),oran=.45,kapa=(1,)); k("bina2b",7.0,17.5,180,oran=.5,yan=(5,17)); k("bina3",17.3,17.5,180,yan=(901,970)); k("bina4",-14.9,17.5,180,yan=(903,)); k("bina1b",-25.9,17.5,180,yan=(904,)); k("bina1b",29.3,17.5,180,yan=(904,),oran=.62); k("bina5",-37.8,17.5,180,yan=(902,)); k("bina2",40.2,17.5,180); k("bina4",49.5,17.5,180,yan=(903,)); k("bina3",-49.1,17.5,180,yan=(901,970))
# sokağın kıvrılan uçları (dış yaka); -x ucu, +x ucunun (0, 10,35) çevresinde 180° dönmüşü
def uc(ad,a,yan=(),oran=.45):
    t = math.radians(a); x, z = 56+32.9*math.sin(t), 35.95-32.9*math.cos(t); k(ad,x,z,-a,yan=yan,oran=oran)
    k(ad,-x,20.7-z,180-a,yan=yan,oran=oran)
uc("bina2",10.5); uc("bina4",29,(903,),.55); uc("bina2b",47); uc("bina3",66,(901,970))
k("tepe",0,0); k("tepe",0,20.7,180)
k("zemin",0,0,isik=False)
YL = -0.165
ISIK_PAY = {964:0.44,965:0.44,970:0.42}      # ışıklı kutuların parlaklığı: harf okunur, kutu patlamaz (paket2 ve sahne2 aynı payı kullanır)
LAMBA_PAY = {957:2.6,962:1.5,902:14.0,970:0.45,966:17.0,964:1.6,900:1.5}      # pişmiş ışıkta kapı ve hırdavat lambalarının gücü (karşı kaldırımın ortası okunsun)
LAMBA = []
for x,yk in ((-5.35,1),(12.6,-1),(-20.,-1),(28.,1),(-36.,1),(44.,-1),(-50.,-1)): k("lamba",x,4.62 if yk > 0 else 16.08,180 if yk > 0 else 0); LAMBA.append((x,5.0,5.72 if yk > 0 else 14.98))
for a,s in ((26,1),(26,-1),(58,1),(58,-1)): t = math.radians(a); x, z = 56+30.9*math.sin(t), 35.95-30.9*math.cos(t); k("lamba",x if s > 0 else -x,z if s > 0 else 20.7-z,180-a if s > 0 else -a); x, z = 56+29.8*math.sin(t), 35.95-29.8*math.cos(t); LAMBA.append((x if s > 0 else -x,5.0,z if s > 0 else 20.7-z))
k("agac",3.25,16.25); k("agac_b",-13.6,16.25,-8); k("agac",24.4,16.25,14); k("agac_b",-15.2,4.05,174); k("agac",15.6,4.05,188); k("agac_b",-30.,16.25,12); k("agac",37.,4.05,172)      # budanmış yan (+z) binaya
k("araba",4.95,5.98,-90,YL,"ccdada"); k("araba3",-12.2,5.95,90,YL,"9fb0a0"); k("araba2",-9.6,13.95,90,YL,"4a6a66"); k("araba5",9.6,13.95,-90,YL,"b4c4cc"); k("araba3",19.9,5.95,-90,YL,"8c4a42"); k("araba2",-24.,5.95,-90,YL,"d8d4c8"); k("araba4",-27.,13.95,-90,YL,"5a6a62"); k("araba2",34.,13.95,90,YL,"9a9aa0"); k("araba3",20.4,13.95,-90,YL,"d8a01e")
k("cop",0.42,16.62,176); k("cop",-14.0,4.0,0); k("rogar",-4.9,8.05,20,-0.1402); k("rogar",5.2,7.9,-35,-0.1384); k("rogar",13.6,10.6,70,-0.1390); k("rogar",-17.5,10.8,5,-0.1398)
for x in (5.4,-10.6,21.4): k("izgara",x,5.12,0,-0.176)
k("esik",0,0)
for x,z,a in ((-3.5,5.04,3),(0.9,5.03,184),(9.0,5.05,-4),(-8.6,5.04,178),(3.6,14.98,2),(-1.6,14.97,181),(10.4,14.98,-3),(-9.8,14.97,176)): k("birikinti",x,z,a,-0.170)
for x,z,a in ((-5.15,11.15,40),(2.6,8.7,160),(-2.6,7.9,96)): k("yaprak2",x,z,a,-0.142)
k("kedi_a",3.88,3.74,22); k("kedi_c",-6.18,17.24,158,0.13); k("bisiklet",4.62,17.13,-92); k("moped",-5.02,3.57,86); k("moped",6.4,16.5,-94,0.,"8fa0b0"); k("skuter",1.80,15.78,82)
k("kablolar",0,0); k("kepenk",0,3.2); Y[-1]["ozel"] = "kepenk"      # yalnız kapalı kepenk istenince kurulur
if __name__ == "__main__": json.dump({"yer":Y,"lamba":LAMBA},open(O+"yerlesim2.json","w"),indent=0); print(len(Y),"yer",len(LAMBA),"lamba")
