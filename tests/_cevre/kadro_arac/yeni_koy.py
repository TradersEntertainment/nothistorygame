# yeni_koy.py <plan.json> : ORTAK PARCA. Kadrodaki kisilerin modelini YENISIYLE degistirir (ad ayni kalir) ve butun kayitlarini tek komutta yazar.
#   plan: {ad: {"glb":yol, "olcu":[parca.json, kaynak ad], "bas":bas_degis'in _bas.json'u ya da null, "kumas":yol|null, "tarif":metin|null, "ek":{olcu alani: deger}}}
#   Yazdiklari: kadro/<ad>.glb + <ad>_Color.jpg (+ .import), kadro_katalog.json, kumas/<ad>.json + kumas_katalog.json (kumas null: giysi verisi kalkar), tools/yuz/olcu.json, goz.json (satir silinir)
#   Eskiler D:/oyun_gecici/eski_kisi/<saat>/ altina alinir. Sonra: veri.py, goz_kapak.py, goz_bak.py, durus_olc.py, ice_hemen.sh
import sys,os,json,shutil,glob,time,hashlib; sys.path.insert(0,'C:/oyun/arac/donem1815'); import koy as KO, numpy as np
from govde import Govde
KD='C:/oyun/f2r/assets/models/g/kadro/'; T='C:/oyun/ot/tools/yuz/'; YD='D:/oyun_gecici/eski_kisi/'+time.strftime('%d_%H%M')+'/'; os.makedirs(YD,exist_ok=True); plan=json.load(open(sys.argv[1],encoding='utf8')); sil=[]
o=json.load(open(T+'olcu.json',encoding='utf8')); z=json.load(open(T+'goz.json',encoding='utf8'))
for ad,p in plan.items():
    for f in glob.glob(KD+ad+'.glb*')+glob.glob(KD+ad+'_Color*')+glob.glob(KD+ad+'_agiz35*'):
        shutil.copy2(f,YD)
        if '_Color' in f or '_agiz35' in f: os.remove(f); sil.append(f.replace('\\','/').replace('C:/oyun/f2r/',''))
    shutil.copy2(p['glb'],KD+ad+'.glb'); r=open(p['glb'],'rb').read(); n0=int.from_bytes(r[12:16],'little'); j=json.loads(r[20:20+n0]); assert j['images'][0]['name']=='Color',j['images'][0]; b=j['bufferViews'][j['images'][0]['bufferView']]; q=28+n0+b.get('byteOffset',0); open(KD+ad+'_Color.jpg','wb').write(r[q:q+b['byteLength']])
    KO.liste+= [KD+ad+'.glb',KD+ad+'.glb.import',KD+ad+'_Color.jpg']; KO.ice_ayari(KD+ad+'_Color.jpg',KD+'fesli_efendi_Color.jpg' if os.path.exists(KD+'fesli_efendi_Color.jpg') else [f for f in glob.glob(KD+'fr_topcu_Color.jpg')][0])
    kf=KD+'kadro_katalog.json'; kat=json.load(open(kf,encoding='utf8')); k=kat[ad]; g=Govde(ad); el=lambda s:int((g.agirlik(*[s+'_'+x for x in ('Hand','Avuc','Thumb*','Index*','Middle*','Ring*','Pinky*')])>.5).sum()) if 0 else None
    k.update(ucgen=len(g.F),bayt=os.path.getsize(KD+ad+'.glb'),animasyonlar=[a['name'] for a in g.j['animations']]); k['tarif']=p.get('tarif') or k['tarif']; KO.json_ekle(kf,ad,k)
    kk=KD+'kumas/kumas_katalog.json'; c=json.load(open(kk))
    if ad in c:
        shutil.copy2(KD+'kumas/'+ad+'.json',YD+'kumas_'+ad+'.json')
        if p.get('kumas'): h=open(p['kumas'],'rb').read(); open(KD+'kumas/'+ad+'.json','wb').write(h); c[ad]=c[ad][0]+hashlib.md5(h).hexdigest()[:12]; KO.liste.append(KD+'kumas/'+ad+'.json')
        else: os.remove(KD+'kumas/'+ad+'.json'); c.pop(ad); sil.append('assets/models/g/kadro/kumas/'+ad+'.json')
        open(kk,'wb').write(json.dumps(c,indent=0,sort_keys=True).encode()); KO.liste.append(kk)
    pf,ka=p['olcu']; y=json.load(open(pf,encoding='utf8'))[ka]; y['ad']=ad
    if p.get('bas'):
        B=json.load(open(p['bas'])); d,yr,s=np.array(B['donor']),np.array(B['yer']),B['s']
        def cev(v): return [round(float(x),5) for x in (np.array(v)-d)*s+yr] if isinstance(v,list) and len(v)==3 and all(isinstance(x,(int,float)) for x in v) else [cev(x) for x in v] if isinstance(v,list) else v
        for a in list(y):
            if a.endswith('3'): y[a]=cev(y[a])
            elif a in ('ipd','agiz_yar','burun_agiz'): y[a]=round(y[a]*s,5)
    y.update(p.get('ek') or {}); o[ad]=y; z.pop(ad,None)
json.dump(o,open(T+'olcu.json','w',encoding='utf8',newline='\n'),ensure_ascii=False,indent=1,sort_keys=True); open(T+'goz.json','w',encoding='utf8',newline='\r\n').write(json.dumps(z,ensure_ascii=False,indent=0))
print('yedek',YD); print('SIL:',' '.join(sil)); print('KAYIT:',' '.join(sorted({x.replace('\\','/').replace('C:/oyun/f2r/','') for x in KO.liste})))
