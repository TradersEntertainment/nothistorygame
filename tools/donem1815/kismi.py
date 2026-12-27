# kismi.py <ad,ad2..> : ortak uc kayit dosyasinin (kadro_katalog, kumas_katalog, g_deri_yuz_veri) git'teki halini alir, icine yalniz verilen adlarin satirlarini ekler
#   D:/oyun_gecici/donem1815/kismi altina yazar ve kaydet_kismi.sh icin "hazir=yol" satirini basar. Calisma agacindaki dosyalara dokunmaz (baskasinin kaydedilmemis satiri kayda girmesin).
import sys,json,subprocess,os,re; sys.path.insert(0,'C:/oyun/arac/donem1815'); import koy
A=sys.argv[1].split(','); C='D:/oyun_gecici/donem1815/kismi/'; os.makedirs(C,exist_ok=True); cik=[]; koy.YD=C+'yedek/'
def bas(yol): return subprocess.run(['git','show','HEAD:'+yol],cwd='C:/oyun/ot',capture_output=True,check=True).stdout
for yol in ('assets/models/g/kadro/kadro_katalog.json','assets/models/g/kadro/kumas/kumas_katalog.json'):
    p=C+os.path.basename(yol); open(p,'wb').write(bas(yol)); y=json.load(open('C:/oyun/f2r/'+yol,encoding='utf8'))
    for a in A: koy.json_ekle(p,a,y[a])
    cik.append(p+'='+yol)
for yol in ('scripts/npc/g_deri_yuz_veri.gd','scripts/npc/g_deri_durus_veri.gd'):
    p=C+os.path.basename(yol); s=bas(yol).decode('utf8'); w=open('C:/oyun/ot/'+yol,encoding='utf8',newline='').read(); L=s.split('\n'); cr='\r' if L[0].endswith('\r') else ''
    for a in A:
        r=re.search(r'^\t"%s": \{.*\}'%re.escape(a),w,re.M).group(0)+','+cr; i=[n for n,l in enumerate(L) if l.startswith('\t"%s": '%a)]
        if i: L[i[0]]=r
        else: L.insert([n for n,l in enumerate(L) if l.startswith('\t"fr_piyade": ')][0],r)
    open(p,'wb').write('\n'.join(L).encode('utf8')); cik.append(p+'='+yol)
print(' '.join(cik))
