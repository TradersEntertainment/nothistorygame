# yerleşim: (model, x, y, z, yaw°, ayna x, renk) — Blender önizlemesi ve oyundaki yükleyici aynı listeyi kullanır (yerlesim.json)
Y = []
def k(ad,x,z,yaw=0,ayna=1,y=0.,renk="ffffff"): Y.append([ad,round(x,3),round(y,3),round(z,3),yaw,ayna,renk])
# garajın yakası (z 3,2)
k("cephe",0,3.2); k("bina3",9.86,3.2); k("bina2",-8.76,3.2); k("bina1",21.75,3.2,0,-1); k("bina1",-19.55,3.2); k("bina2",32.6,3.2,0,-1); k("bina3",-31.5,3.2,0,-1); k("bina3",42.8,3.2); k("bina1",-43.4,3.2,0,-1)
# karşı yaka (z 17,5)
k("bina1",-3.9,17.5,180); k("bina2",7.0,17.5,180); k("bina3",17.3,17.5,180,-1); k("bina2",-14.8,17.5,180,-1); k("bina3",-25.1,17.5,180); k("bina1",29.3,17.5,180,-1); k("bina1",-37.1,17.5,180); k("bina2",40.2,17.5,180); k("bina3",50.5,17.5,180); k("bina3",-49.2,17.5,180,-1)
# sokağın uçları
k("bina1",55.,8.5,-90); k("bina1",-55.,9.5,90)
for i in range(-3,4): k("yol",i*16,0,0,1 if i%2 == 0 else -1); k("kaldirim",i*16,0,0,1 if i%2 == 0 else -1)
YL = -0.165
k("lamba",-5.35,4.62,180); k("lamba",12.6,15.4,0); k("lamba",-20.,15.4,0); k("lamba",28.,4.62,180); k("lamba",-36.,4.62,180)
k("agac",2.0,16.1); k("agac",-10.3,16.1,70); k("agac",24.6,16.1,200); k("agac",-15.2,4.0,120); k("agac",15.6,4.0,300); k("agac",-30.,16.1,20)
k("araba",4.95,5.98,-90,1,YL); k("araba2",-12.2,5.95,90,1,YL,"9fb0a0"); k("araba2",-9.6,13.95,90,1,YL,"6a7c9c"); k("araba2",9.4,13.95,-90,1,YL,"f2efe6"); k("araba2",20.6,13.95,90,1,YL,"b8a070"); k("araba2",19.5,5.95,-90,1,YL,"8c4a42"); k("araba2",-24.,5.95,-90,1,YL,"f2efe6"); k("araba2",-27.,13.95,-90,1,YL,"5a6a62"); k("araba2",34.,13.95,90,1,YL,"9a9aa0")
k("cop",1.0,14.55+1.75,180); k("cop",-16.6,4.1,0); k("kablolar",0,0)
LAMBA = [(-5.35,5.0,5.72),(12.6,5.0,14.3),(-20.,5.0,14.3),(28.,5.0,5.72),(-36.,5.0,5.72)]
if __name__ == "__main__":
    import json; json.dump({"yer":Y,"lamba":LAMBA},open("/root/is/blender/sokak/out/yerlesim.json","w"),indent=0)
