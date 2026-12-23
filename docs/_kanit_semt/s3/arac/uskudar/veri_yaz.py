from dizim import *; import collections
V=json.load(open('veri0.json')); SIRA=json.load(open('sira.json')); ev=V['ev']; V['iskele'][0]=round(V['iskele'][0]-2.05,2); V['iskele'][1]=round(V['iskele'][1]-2.19,2); R=lambda v,k=2:round(float(v),k)
EQ=[dort(*e[1:4],P[e[0]]) for e in ev]; DQ=[dort(a[0],a[1],a[2],(-5.5,5.5,.2,8.5)) for a in V['avlu']]
EKB={'uskudar_ek_a':(0,3.3,-4.0,2.8),'uskudar_ek_b':(0,3.3,-2.8,2.8),'uskudar_ek_c':(0,2.4,-3.6,3.0)}
for t,i,wx,d in V['ek']:
    x0,x1,z0,z1=EKB[t]; s=1 if d==0 else -1; DQ.append(dort(*ev[i][1:4],(wx if s>0 else wx-x1, wx+x1 if s>0 else wx, z0 if s>0 else -z1, z1 if s>0 else -z0)))
# --- merdiven yanı: ön sekinin ucundan yana iner; en az basamaklı, boş yan
def merdiven(i,ad,x,z,yaw,zd):
    x0,x1,z0=P[ad][:3]; lo,hi=olcum(x,z,yaw,(x0,x1,z0,zd)); L=hi-.12; o=[]
    for s in (1,-1):
        xe=(x1 if s>0 else x0)+s*.35; n=0
        while n<20:
            p=dun(x,z,yaw,xe+s*(n+.5)*.29,zd+.75)
            if L-.2*n<=hc(*p)+.16: break
            n+=1
        k=(xe if s>0 else xe-n*.29, xe+n*.29 if s>0 else xe, zd+.1, zd+1.4); Q=dort(x,z,yaw,k); b=n==0 or (daire_uzak(Q,F,6.) and all(j==i or ayri(Q,q,.05) for j,q in enumerate(EQ)) and all(ayri(Q,q,.0) for q in DQ) and yol_uzak(Q,YL)>.8)
        o.append((n+(0 if b else 50),s,n))
    o.sort(); return [o[0][1],o[0][2],o[0][0]<50]
yan=[merdiven(i,*e[:4],-P[e[0]][2]) for i,e in enumerate(ev)]
print('merdiven engelli',sum(not y[2] for y in yan),'en uzun',max(y[1] for y in yan),[ (i,y[1]) for i,y in enumerate(yan) if y[1]>9])
# --- köyün sınırı (eski kutu ev ve ağaç örnekleri burada gizlenir)
SIN=[esle(X,Z)[0] for X,Z in [(x,-1) for x in range(-146,147,18)]+[(146,-60),(140,-120),(120,-185),(60,-195),(0,-195),(-60,-195),(-110,-190),(-150,-120),(-150,-60)]]
# --- eşya (köy yereli X, Z, dönüş, ölçek, kip: 0 yer, 1 eğime yatar, 2 su)
E0=[['esya_araba_a',-13.2,-10.2,64,1,1],['esya_araba_el',21.6,-12.4,200,1,1],['su_kuyu_b',7.6,-10.2,12,1,4],['su_yalak_a',10.6,-11.6,4,1,1],['su_yalak_b',14.0,-12.2,356,1,1],
 ['esya_testi_a',6.1,-10.0,0,1,0],['esya_testi_b',6.3,-9.4,70,1,0],['esya_teker_dik',-15.6,-11.4,20,1,0],
 ['esya_cuval_a',-6.2,-8.4,20,1,1],['esya_cuval_b',-7.3,-8.8,75,1,1],['esya_cuval_c',-6.8,-7.7,140,1,1],['esya_cuval_a',-7.9,-8.0,200,1,1],['kopru_fici_0',-9.6,-8.2,0,1,3],['kopru_fici_0',-10.7,-8.5,40,1,3],['kopru_fici_0',-10.1,-9.3,200,1,3],
 ['esya_sepet_a',-5.2,-9.3,0,1,1],['esya_kufe',-4.6,-8.5,60,1,1],['esya_sepet_b',12.0,-8.4,60,1,1],['esya_kufe',-25.0,-6.4,20,1,1],
 ['avlu_ip34_a',-22.6,-32.8,2,1,1],['avlu_ip34_a',21.4,-41.5,4,1,1],
 ['kayik_govde_0',-17.6,-3.9,6,1,1],['kayik_govde_1',37.0,-4.2,350,1,1],['kayik_govde_2',-38.0,-4.2,340,1,1],['kiyi_ag_yigin',-19.8,-7.6,10,1,1],['kiyi_balik_sergi28',-37.4,-8.8,350,1,1],
 ['kayik_1',3.6,16.0,2,1,2],['sal_0',-4.0,12.5,0,1,2],['kayik_2',34.0,14.0,300,1,2],
 ['koy_esya_tavuk_a',-9.2,-13.0,30,1,0],['koy_esya_tavuk_b',-8.5,-13.6,200,1,0],['koy_esya_tavuk_a',-10.4,-13.5,120,1,0],['koy_esya_horoz',-9.9,-12.4,300,1,0]]
for X0,Z0,n,d in ((14.6,-14.6,4,2),(-24.2,-19.4,3,1),(28.8,-20.3,3,358),(-31.4,-20.8,3,2)): E0+=[['bag_dalcit30',X0+(3.0*i if X0>0 else -3.0*i),Z0,d,1,1] for i in range(n)]
esya=[]
for ad,X,Z,d,o,k in E0:
    p,a=esle(X,Z); esya.append([ad,R(p[0]),R(p[1]),R((a+d)%360,1),o,k])
    if k!=2:
        if np.hypot(*(p-F))<7.0: print('!! form yakin',ad,X,Z,np.hypot(*(p-F)))
        if hc(*p)<.35: print('!! su',ad,X,Z,hc(*p))
        if any(icinde(p,q) for q in EQ): print('!! ev icinde',ad,X,Z)
# --- P16 köy evleri: yamacın boşluklarına, konma düzüne yakın olandan başlayarak; her biri kendi setinde
KG={'koy_kerpic':(-3.2,3.2,-2.8,2.7,3.1,5.3),'koy_ahsap':(-3.3,3.3,-3.0,3.0,3.38,7.0),'koy_osmanli':(-3.2,3.2,-2.8,2.9,2.95,4.8),'koy_bagevi':(-3.3,3.4,-2.8,2.8,3.06,6.6),'koy_balikci':(-3.3,3.3,-2.7,2.8,3.11,5.7),'koy_ahir':(-5.7,5.7,-3.0,3.1,3.6,4.5),'koy_samanlik':(-2.4,2.4,-2.1,2.2,2.59,4.0)}
for a,g in KG.items(): P[a]=(g[0],g[1],g[2],g[4])
EN=[]; EN2=[]; ESP=[np.array(q[1:3]) for q in esya]; BQ=[np.array(b,float) for b in V['bag']]; rk=np.random.default_rng(16)
def yer_bul(ad,cX,cZ,yar,don):
    g=KG[ad]; k=(g[0]-.7,g[1]+.7,g[2]-.6,g[3]+1.7); en=None
    for _ in range(6000):
        r=yar*np.sqrt(rk.random()); t=rk.uniform(0,2*np.pi); X=cX+r*np.cos(t); Z=cZ+r*np.sin(t); p,a=esle(X,Z); y=(a+rk.choice(don)+rk.uniform(-7,7))%360; Q=dort(p[0],p[1],y,k)
        lo,hi=olcum(p[0],p[1],y,(g[0],g[1],g[2],g[3]))
        if hi-lo>2.3 or lo<1.2 or not daire_uzak(Q,F,9.) or yol_uzak(Q,YL)<1.0 or not ayri(Q,MES,1.) or not all(ayri(Q,q,.25) for q in EQ+DQ+BQ): continue
        if yol_uzak(Q,[np.array([F,V['mescit'][:2]],float)])<6. or icinde(F*.5+np.array(V['mescit'][:2])*.5,Q): continue      # konma düzünden mescit görünür kalsın
        if any(np.hypot(p[0]-q[1],p[1]-q[2])<max(abs(g[0]),abs(g[1]))+(.8 if q[0]=='servi' else 1.9) for q in V['agac']) or any(np.hypot(*(p-q))<5.5 for q in ESP): continue
        s=np.hypot(X-cX,Z-cZ)+6*(hi-lo)
        if en is None or s<en[0]: en=(s,p,y,X,Z,hi-lo)
    if en is None: print('!! yer yok',ad); return
    _,p,y,X,Z,f=en; e=[ad,R(p[0]),R(p[1]),R(y,1),int(ad=='koy_kerpic' and not EN2)]; EN2.extend([1]*(ad=='koy_kerpic')); ev.append(e); EQ.append(dort(e[1],e[2],e[3],P[ad])); m=merdiven(len(ev)-1,*e[:4],g[3]); yan.append(m); DQ.append(dort(e[1],e[2],e[3],k)); EN.append((ad,round(X),round(Z),round(f,2),round(float(np.hypot(*(p-F))),1),m))
for ad,cX,cZ,yar,don in (('koy_ahir',30,-32,34,(0,0,90,270)),('koy_samanlik',30,-32,40,(0,90,270)),('koy_kerpic',14,-42,36,(0,90,270)),('koy_ahsap',-34,-40,36,(0,90,270)),('koy_osmanli',14,-62,40,(0,90,270)),('koy_kerpic',44,-46,40,(0,90,270)),('koy_balikci',-52,-20,30,(0,0,90)),('koy_bagevi',56,-60,40,(0,90,270)),('koy_kerpic',-50,-70,40,(0,90,270)),('koy_ahsap',-10,-100,44,(0,90,270)),('koy_osmanli',40,-90,44,(0,90,270))): yer_bul(ad,cX,cZ,yar,don)
for q in EN: print(q)
# gübre yığını ahırın, kümes ilk kerpiç evin yanında
def yaninda(ad,ev_ad,px,pz,d,kip):
    e=next(e for e in ev if e[0]==ev_ad); p=dun(*e[1:4],px,pz); Q=dort(p[0],p[1],e[3],(-1.4,1.4,-1.2,1.2)); ok=all(ayri(Q,q,.0) for q in EQ) and yol_uzak(Q,YL)>.2 and daire_uzak(Q,F,7.) and all(np.hypot(p[0]-q[1],p[1]-q[2])>1.6 for q in V['agac']); print(ad,ev_ad,'uygun' if ok else 'DOLU',px,pz)
    if ok: esya.append([ad,R(p[0]),R(p[1]),R((e[3]+d)%360,1),1,kip])
    return ok
any(yaninda('bostan_gubre','koy_ahir',x,z,20,1) for x,z in ((-8.4,1),(8.4,1),(-8.4,-2),(8.4,-2),(-4,-6),(4,-6)))
any(yaninda('koy_esya_kumes','koy_kerpic',x,z,90,1) for x,z in ((5.4,-1),(-5.4,-1),(5.4,1.5),(-5.4,1.5),(2,-5),(-2,-5)))
V['cali']=[q for q in V['cali'] if not any(icinde(np.array(q[1:3]),Q) for Q in EQ+DQ)]
isik=[[SIRA.index(q[0]),*q[1:]] for q in J['isik'] if q[0] in SIRA]
for i in range(11):
    for q in J['pencere'].get(ev[i][0],[])[:1+(i%2)]: isik.append([i,*q])
fe=[]
for (X,Y,Z,b,m,g,z) in J['fener']:
    if Z<-40: p=dun(V['mescit'][0],V['mescit'][1],V['mescit'][2],0,8.6); fe.append([R(p[0]),2.45,R(p[1]),b,m,g,2])
    else: p,_=esle(X,Z) if Z<0 else (dun(V['iskele'][0],V['iskele'][1],V['iskele'][2],X,Z),0); fe.append([R(p[0]),Y,R(p[1]),b,m,g,z])
mey=[[R(v) for v in esle(X,Z)[0]] for X,Z in ((-20,-5),(-20,-13.5),(-9,-15.5),(-7,-19),(5,-16),(22,-15),(23,-5))]
def G(a): return json.dumps(a,ensure_ascii=False,separators=(', ',': '))
o='extends RefCounted\n## Üsküdar yerleşimi (veri; araç: docs/_kanit_semt/s3/arac/uskudar/). P12 uskudar.json, v2 kıyı eğrisine oturtuldu: x, z v2 dünya metresi, dönüş derece (Godot y).\n## Yükseklik burada YOK: kurucu çizilen arazi ağından okur (IstGeo.duzle gelirse köy kendisi uyar).\n'
o+='const DUNYA := "yok"      # veri dosyası: kanca çağırmaz\n'
o+='## ev: parça, x, z, dönüş, çekirdek (1: k0\'dan başlar), merdiven yanı (±1), merdiven yeri boş (1)\nconst EV := [\n'+',\n'.join('\t'+G(e+[y[0],int(y[2])]) for e,y in zip(ev,yan))+']\n'
o+='## parçanın gövdesi: x0, x1, arka, ön duvar, ön saçak, boy\nconst GOVDE := '+G({**{a:[k[0],k[1],k[2],-k[2],k[3],b] for (a,k),b in zip([q for q in P.items() if q[0] not in KG],(5.13,5.79,8.19,7.53,7.53,5.14,8.19,7.53,5.79,5.79))},**{a:list(g) for a,g in KG.items()}})+'\n'
o+='## ek: parça, ev sırası, duvarın x\'i, dönüş\nconst EK := '+G(V['ek'])+'\n'
o+='const AVLU := '+G(V['avlu'])+'\nconst KIYI := '+G(V['kiyi'])+'\nconst ISKELE := '+G(V['iskele'])+'\nconst MESCIT := '+G(V['mescit'])+'\n'
o+='## ağaç: tür, x, z, boy\nconst AGAC := '+G(V['agac'])+'\nconst CALI := '+G(V['cali'])+'\n'
o+='## bağ parselleri: dört köşe (sıralar 0→1 yönünde)\nconst BAG := '+G(V['bag'])+'\n'
o+='## eşya: parça, x, z, dönüş, ölçek, kip (0 dik durur, 1 eğime yatar, 2 suda, 3 ayağa dikilen fıçı, 4 dik, dibi en alçak köşede)\nconst ESYA := '+G(esya)+'\n'
o+='## yol: çizgi, en\nconst YOL := '+G([[ [[R(a,1),R(b,1)] for a,b in l],e] for l,e in V['yol']])+'\nconst MEYDAN := '+G(mey)+'\nconst SINIR := '+G([[R(a,1),R(b,1)] for a,b in SIN])+'\n'
o+='## gece yanan pencere: ev sırası, x, y, z, en, boy\nconst ISIK := '+G(isik)+'\n## fener: x, y, z, boy, menzil, güç, yer (0 su, 1 zemin, 2 mescit döşemesi)\nconst FENER := '+G(fe)+'\n'
open('/home/user/nothistorygame/scripts/world/ist/semt/ozel_uskudar_veri.gd','w').write(o); print(len(o),'bayt')
json.dump(dict(V=V,esya=esya,yan=yan),open('veri1.json','w'))
