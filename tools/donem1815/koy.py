# koy.py kisi <ad..> | esya <ad..> : ORTAK PARCA. Uretilen modeli oyuna koyar ve butun kayitlarini TEK komutla yazar (elle tablo duzenlenmez).
#   kisi: kadro/<ad>.glb + <ad>_Color.jpg, kadro_katalog.json, kumas/<ad>.json + kumas_katalog.json, g_deri_durus_veri.gd ve g_deri_yuz_veri.gd satirlari (asil govdeden turetilir)
#   esya: esya/esya_<ad>.glb + esya_katalog.json
# Eski hali D:/oyun_gecici/donem1815/yedek altina alinir. Sonra: bash C:/oyun/arac/ice_hemen.sh. Kayit icin gereken dosya listesi sonda yazilir.
import sys,json,os,shutil,re,hashlib,time; sys.path.insert(0,'C:/oyun/arac/donem1815')
import numpy as np
from govde import Govde,ac; from asker_tablo import ASKER
A=os.environ.get('GMODEL','C:/oyun/f2r/assets/models/g/'); N=os.environ.get('NPC','C:/oyun/ot/scripts/npc/'); OR='C:/oyun/f2r/assets/models/g/'; G='D:/oyun_gecici/donem1815/'; YD=G+'yedek/'+time.strftime('%d_%H%M%S')+'/'; liste=[]
def yedek(p):
    if os.path.exists(p): os.makedirs(YD,exist_ok=True); shutil.copy2(p,YD+os.path.basename(p))
def yaz_atomik(p,b):
    yedek(p); open(p+'.sy','wb').write(b); os.replace(p+'.sy',p); liste.append(p)
def json_ekle(p,ad,kayit):       # dosyanin geri kalani bayt bayt ayni kalsin: once hangi bicimle yazildigi bulunur
    ham=open(p,encoding='utf8',newline='').read(); d=json.loads(ham); cr='\r\n' in ham; t=ham.replace('\r\n','\n'); son=t[len(t.rstrip()):]
    bic=next(((i,x) for i in (1,0,None,2,4,'\t') for x in (False,True) if json.dumps(d,ensure_ascii=x,indent=i)==t.rstrip()),None); assert bic,'bicim taninmadi: '+p
    d[ad]=kayit; y=json.dumps(d,ensure_ascii=bic[1],indent=bic[0])+son; yaz_atomik(p,(y.replace('\n','\r\n') if cr else y).encode('utf8'))
def satir(p,ad,kaynak,degis):             # "const M := {" sozlugune kaynak satirindan turemis satir
    s=open(p,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'; r=re.search(r'^\t"%s": (\{.*\}),?\r?$'%re.escape(kaynak),s,re.M); v=json.loads(r.group(1)); v.update(degis); y='\t"%s": %s,'%(ad,json.dumps(v,ensure_ascii=False))
    e=re.search(r'^\t"%s": .*$'%re.escape(ad),s,re.M)
    if e: s=s[:e.start()]+y+('\r' if e.group(0).endswith('\r') else '')+s[e.end():]
    else: s=s[:r.start()]+y+nl+s[r.start():]
    yaz_atomik(p,s.encode('utf8'))
def ice_ayari(h,ornek):       # yeni dosya kadronun ice aktarma ayariyla gelsin (doku yuksek kalite BPTC; .glb resmi yanina cikarir); kimlik ve yol satirlarini Godot yazar
    if not os.path.exists(h+'.import'):
        s=open(ornek+'.import',encoding='utf8').read(); s=re.sub(r'^(uid|path[^=]*|dest_files)=.*\n','',s,flags=re.M); s=re.sub(r'^(metadata|generator_parameters)=\{.*?^\}\n','',s,flags=re.M|re.S); s=re.sub(r'^source_file=.*$','source_file="res://assets/models/g/'+h[len(A):]+'"',s,flags=re.M); open(h+'.import','w',encoding='utf8',newline='\n').write(s)
    liste.append(h+'.import')
def kisi(ad):
    t=ASKER[ad]; k=t['govde']; shutil.copy2(G+ad+'.glb',A+'kadro/'+ad+'.glb'); shutil.copy2(G+ad+'_Color.jpg',A+'kadro/'+ad+'_Color.jpg'); liste.extend([A+'kadro/'+ad+'.glb',A+'kadro/'+ad+'_Color.jpg']); ice_ayari(A+'kadro/'+ad+'.glb',OR+'kadro/fesli_efendi.glb'); ice_ayari(A+'kadro/'+ad+'_Color.jpg',OR+'kadro/biz_muhafiz2_Color.jpg'); g=Govde(ad,kadro=A+'kadro/'); kat=json.load(open(A+'kadro/kadro_katalog.json',encoding='utf8'))
    json_ekle(A+'kadro/kadro_katalog.json',ad,dict(dosya='res://assets/models/g/kadro/%s.glb'%ad,rol=t['rol'],tarif=t['tarif'],ucgen=len(g.F),animasyonlar=[a['name'] for a in g.j['animations']],bayt=os.path.getsize(A+'kadro/'+ad+'.glb'),parmak=kat[k].get('parmak',{'nakil':True,'sag':True,'sol':True}),**({'beden':t['beden']} if 'beden' in t else {})))
    q=A+'kadro/kumas/'+k+'.json'
    if os.path.exists(q):
        shutil.copy2(q,A+'kadro/kumas/'+ad+'.json'); liste.append(A+'kadro/kumas/'+ad+'.json'); r=open(q,'rb').read(); kk=A+'kadro/kumas/kumas_katalog.json'; json_ekle(kk,ad,('P' if b'"pelerin"' in r else 'E' if b'CalfEtek' in r else 'K')+hashlib.md5(r).hexdigest()[:12])
    dg={}; gz=np.load(G+ad+'_govde.npz'); z=np.load(G+ad+'_donanim.npz')
    if 'canta' in t['donanim']:         # sirttaki sert yukun basladigi yer (Spine02'den, 1e-4): dik durus onu bukmez
        i=[n for n,m in enumerate(z['mallar']) if str(m)=='post'][0]; v=z['V'][np.unique(z['F'][z['mal']==i])]; dg['yx']=int(round((v[:,0].max()-g.kem['Spine02'][0])*1e4))
    satir(N+'g_deri_durus_veri.gd',ad,k,dg); yk=t.get('yuz') or k; satir(N+'g_deri_yuz_veri.gd',ad,yk,{} if yk==k else {'ipd':round(abs(g.kem['Kapak_L'][2]-g.kem['Kapak_R'][2]),5)})
def esya(ad):
    h=A+'esya/esya_'+ad+'.glb'; shutil.copy2(G+ad+'.glb',h); liste.append(h); ice_ayari(h,OR+'esya/esya_fitilli_tufek.glb'); r=open(h,'rb').read(); n0=int.from_bytes(r[12:16],'little'); j0=json.loads(r[20:20+n0]); b0=j0['bufferViews'][j0['images'][0]['bufferView']]; q0=28+n0+b0.get('byteOffset',0); open(h[:-4]+'_Color.jpg','wb').write(r[q0:q0+b0['byteLength']]); liste.append(h[:-4]+'_Color.jpg'); ice_ayari(h[:-4]+'_Color.jpg',OR+'kadro/biz_muhafiz2_Color.jpg'); j,A_=ac(h); V=[]; u=0; no=j['nodes']; par={c:i for i,n in enumerate(no) for c in n.get('children',[])}
    def yer(i): p=np.array(no[i].get('translation',[0,0,0.])); return p+(yer(par[i]) if i in par else 0)
    for i,n in enumerate(no):
        if 'mesh' in n: p=j['meshes'][n['mesh']]['primitives'][0]; V.append(A_(p['attributes']['POSITION'])+yer(i)); u+=j['accessors'][p['indices']]['count']//3
    V=np.concatenate(V); json_ekle(A+'esya/esya_katalog.json','esya_'+ad,dict(dosya='res://assets/models/g/esya/esya_%s.glb'%ad,kategori='esya',ucgen=u,kutu_min=[round(float(x),5) for x in V.min(0)],kutu_max=[round(float(x),5) for x in V.max(0)],bayt=os.path.getsize(h),istem='donem1815: '+ad,durum='onayli',kalibrasyon=None))
if __name__=='__main__':
    for a in sys.argv[2:]: {'kisi':kisi,'esya':esya}[sys.argv[1]](a); print('kondu',a)
    print('KAYIT:',' '.join(sorted({p.replace('C:/oyun/f2r/','').replace('C:/oyun/ot/','') for p in liste}))); print('sirada: bash C:/oyun/arac/ice_hemen.sh')
