# yer tablosu (docs/_kanit_semt/s3/arac/uskudar/yer_uskudar.json): ozel_uskudar_veri.gd ve ozel_kiz_kulesi.gd'deki tekil parçalar, GOREV'in kayıt biçimi
import re,json
v=open('/home/user/nothistorygame/scripts/world/ist/semt/ozel_uskudar_veri.gd').read()
i=v.index('const EV := ['); EV=json.loads(v[i+12:v.index(']]',i)+2])
g=lambda ad: json.loads(re.search(r'const %s := (.*)'%ad,v).group(1))
import math
L=[]; say={}
def ekle(parca,x,z,yaw,carp,k=1,y=0.,semt='Üsküdar'):
    say[parca]=say.get(parca,0)+1; on='uskudar' if semt=='Üsküdar' else 'kiz_kulesi'
    L.append({"id":"%s_%s_%02d"%(on,parca,say[parca]),"semt":semt,"e":round(x/.35,1),"n":round(-z/.35,1),"donus_y":round(yaw%360,1),"parca":parca,"k":k,"bolum":[],"eski":False,"bolge":"","yerel":[0,round(y,3),0,0],"carp":carp,"tarih":""})
for e in EV: ekle(e[0],e[1],e[2],e[3],"ekle",0 if e[4] else 1)
for p,s,wx,d in g('EK'):
    e=EV[s]; a=math.radians(e[3]); ekle(p,e[1]+wx*math.cos(a),e[2]-wx*math.sin(a),e[3]+d,"ekle")
for x,z,y in g('AVLU'): ekle('uskudar_avlu',x,z,y,"ekle")
for p,x,z,y in g('KIYI'): ekle(p,x,z,y,"yok" if p=='uskudar_kiyi' else "ekle")
x,z,y=g('ISKELE'); ekle('uskudar_iskele',x,z,y,"ekle")
a=math.radians(y)
for q in ((-46.,52.,20.),(88.,74.,205.)): ekle('uskudar_yelkenli',x+q[0]*math.cos(a)+q[1]*math.sin(a),z-q[0]*math.sin(a)+q[1]*math.cos(a),y+q[2],"yok")
x,z,y=g('MESCIT'); ekle('uskudar_mescit',x,z,y,"ekle")
for q in g('ESYA'): ekle(q[0],q[1],q[2],q[3],"yok" if q[5]==2 or q[0] in ('avlu_ip34_a','kiyi_ag_yigin','koy_esya_horoz','koy_esya_tavuk_a','koy_esya_tavuk_b','esya_testi_a','esya_testi_b') else "ekle",0)
for q in g('AGAC')+g('CALI'): ekle(q[0]+'_a',q[1],q[2],0,"yok",0)
KK=(701.75,-486.5)
ekle('kiz_kulesi_a',KK[0],KK[1],0,"yok",0,0.921683,'Kız Kulesi (Damalis)')
for q in ((-38.,47.,32.),(58.,-62.,214.)): ekle('uskudar_yelkenli',KK[0]+q[0],KK[1]+q[1],q[2],"yok",1,0,'Kız Kulesi (Damalis)')
L.append({"id":"kiz_kulesi_eski_01","semt":"Kız Kulesi (Damalis)","e":2005.0,"n":1390.0,"donus_y":0,"parca":"kiz_kulesi_b","k":0,"bolum":[],"eski":True,"bolge":"horn_world damalis (-560, 0, -2072)","yerel":[-560.0,0,-2072.0,0],"carp":"yok","tarih":""})
json.dump({"not":"Kurucu ozel_uskudar.gd / ozel_kiz_kulesi.gd bunları zaten dizer; yer_s3.gd'ye dizilecek kayıt olarak KONMAZ (çift çizilir), yalnız döküm ve denetim içindir.","kayit":L},open('/home/user/nothistorygame/docs/_kanit_semt/s3/arac/uskudar/yer_uskudar.json','w'),ensure_ascii=False,indent=0)
print(len(L),{k:n for k,n in say.items()})
