# dene.py <kurucu.exe> <bos klasor> [eski kurucu.exe] [SINAMA kurucu.exe] : kurucuyu yerel sunucuyla sinar (kopma, bozuk parca, yarida kesilme,
# guncelleme, kotu bildirim, yalniz degisen kismin inmesi, eski/yeni kurucu ile eski/yeni bildirim). Son ikisi verilmezse o denemeler atlanir.
import sys,os,json,hashlib,http.server,threading,subprocess,shutil,time
E,K=sys.argv[1:3]; K=os.path.abspath(K); os.makedirs(K); B=2_000_000
veri={'Oyun.exe':os.urandom(3_100_000),'Oyun.pck':os.urandom(9_300_000)}; kip={'k':'','n':0}; istek=[]
class S(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s):
        y=s.path.split('?')[0][1:]
        if y=='kurulum.json': d=json.dumps(bildirim()).encode(); s.send_response(200); s.send_header('Content-Length',str(len(d))); s.end_headers(); s.wfile.write(d); return
        ad,i=y.rsplit('.',1); d=veri[ad][int(i)*B:(int(i)+1)*B]; r=s.headers.get('Range'); b=int(r[6:].split('-')[0]) if r else 0; istek.append((y,b)); kip['n']+=1; n=kip['n']
        if kip['k']=='bozuk1' and y=='Oyun.pck.02' and n<7 or kip['k']=='hep' and y=='Oyun.pck.01': d=b'x'*len(d)
        if kip['k']=='503' and n%3==1: s.send_response(503); s.send_header('Content-Length','0'); s.end_headers(); return
        g=d[b:]; s.send_response(206 if r else 200); s.send_header('Content-Length',str(len(g)))
        if r: s.send_header('Content-Range',f'bytes {b}-{len(d)-1}/{len(d)}')
        s.end_headers()
        try:
            if kip['k']=='kes' and n%2: s.wfile.write(g[:len(g)//2]); s.wfile.flush(); s.connection.close(); return
            if kip['k']=='yavas':
                for j in range(0,len(g),50000): s.wfile.write(g[j:j+50000]); time.sleep(.03)
            else: s.wfile.write(g)
        except OSError: pass
sv=http.server.ThreadingHTTPServer(('127.0.0.1',0),S); U=f'http://127.0.0.1:{sv.server_port}/'; threading.Thread(target=sv.serve_forever,daemon=True).start()
sur='a'; degis=None
def bildirim():
    m={'surum':sur,'ad':'deneme','calistir':'Oyun.exe','dosyalar':[{'ad':a,'boy':len(v),'parcalar':[{'url':f'{U}{a}.{i:02d}','boy':len(v[i*B:(i+1)*B]),'sha256':hashlib.sha256(v[i*B:(i+1)*B]).hexdigest()} for i in range((len(v)+B-1)//B)]} for a,v in veri.items()]}
    if degis: degis(m)
    return m
def kos(k,ad,oldur=0,sessiz=True):
    kip.update(k=k,n=0); istek.clear(); d=os.path.join(K,ad); p=subprocess.Popen([E,*(['--sessiz'] if sessiz else []),'--acma','--klasor',d,'--kaynak',U+'kurulum.json'])
    if oldur: time.sleep(oldur); p.kill(); p.wait(); return d,None
    return d,p.wait(100)
def tam(d): return all(os.path.exists(f'{d}/{a}') and open(f'{d}/{a}','rb').read()==v for a,v in veri.items()) and not any(x.endswith('.indir') for x in os.listdir(d))
son=lambda d:open(d+'/sonuc.txt',encoding='utf8').read()
H=0
def bak(ad,iyi,ek=''):
    global H; H+=not iyi; print('GECTI' if iyi else 'KALDI',ad,ek,flush=True)
d,r=kos('','duz'); bak('duz kurulum',r==0 and tam(d))
d,r=kos('kes','kes'); bak('baglanti kopunca surer',r==0 and tam(d) and any(b for _,b in istek),f'{len(istek)} istek')
d,r=kos('503','s503'); bak('sunucu hatasi',r==0 and tam(d))
d,r=kos('bozuk1','bozuk'); bak('bozuk parca yeniden iner',r==0 and tam(d))
d,r=kos('hep','hep'); bak('hep bozuksa kurmaz',r==1 and not os.path.exists(d+'/Oyun.exe'),son(d))
d,_=kos('yavas','kesik',3); y=sum(os.path.getsize(f'{d}/{x}') for x in os.listdir(d)); d,r=kos('','kesik'); bak('yarida kapaninca surer',r==0 and tam(d) and y>0 and istek[0]!=('Oyun.exe.00',0),f'{y} bayt inmisti, ilk istek {istek[0]}')
sur='b'; veri['Oyun.pck']=os.urandom(7_000_000); d,r=kos('','duz'); bak('guncelleme',r==0 and tam(d) and open(d+'/kurulu.txt').read().startswith('b'))
sur='c'; eski=dict(veri); veri['Oyun.pck']=os.urandom(5_000_000); f=open(os.path.join(K,'duz','Oyun.exe'),'rb'); d,r=kos('','duz'); f.close(); g=all(open(f'{d}/{a}','rb').read()==v for a,v in eski.items()) and open(d+'/kurulu.txt').read().startswith('b'); bak('oyun acikken eski surum saglam kalir',r==1 and g,son(d))
sur='d'; d,r=kos('kes','pencere',sessiz=False); bak('pencere hic tiklamadan kurar',r==0 and tam(d))
sur='e'; veri['Oyun.pck']=os.urandom(6_000_000); d,r=kos('','pencere',sessiz=False); bak('pencere hic tiklamadan gunceller',r==0 and tam(d) and open(d+'/kurulu.txt').read().startswith('e'))
d,r=kos('','pencere',sessiz=False); bak('guncelse indirmeden acar',r==0 and not istek)
def a1(m): m['dosyalar'][0]['ad']='..\\kotu.exe'
def a2(m): m['dosyalar'][0]['parcalar'][0]['url']='http://example.com/x'
for n,x in (('klasor disina yazmaz',a1),('yabanci adres reddedilir',a2)):
    degis=x; d,r=kos('',n[:5]+'k'); bak(n,r==1 and not istek and not os.path.exists(K+'/kotu.exe'),son(d))
degis=None
# ---- PARCALI GUNCELLEME: Godot paketinde yalniz degisen icerik iner (Fark.cs)
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); import sinama,random
R=random.Random(1453); KB=1000; Y=sinama.Sunucu({},2_000_000); V=Y.veri; CIK={'surum':'0'}
def yayinla(sr,girdi,exe=None,ek=None):
    CIK['surum']=sr; V['Oyun.pck']=sinama.pck(girdi); V['Oyun.exe']=exe or V['Oyun.exe']; m={'surum':sr,'ad':'deneme','calistir':'Oyun.exe','dosyalar':[Y.dosya('Oyun.exe'),Y.dosya('Oyun.pck')]}
    if ek: ek(m)
    Y.metin=json.dumps(m).encode()
def kur(ad,kip='',oldur=0,sessiz=True,exe=None,*ek):
    Y.sifirla(kip); d=os.path.join(K,ad); p=subprocess.Popen([exe or E,*(['--sessiz'] if sessiz else []),'--acma','--klasor',d,'--kaynak',Y.kok+'kurulum.json',*ek])
    if oldur:      # paket yazilirken oldur
        y=d+'/Oyun.pck.indir'; t=time.time()
        while time.time()-t<20 and p.poll() is None and not(os.path.exists(y) and os.path.getsize(y)>oldur): time.sleep(.01)
        p.kill(); p.wait(); return d,None
    return d,p.wait(100)
def tamam(d,v=None): v=v or V; return all(os.path.exists(f'{d}/{a}') and open(f'{d}/{a}','rb').read()==v[a] for a in ('Oyun.exe','Oyun.pck')) and not any(x.endswith(('.indir','.eski')) and x[:6]!='Baslat' for x in os.listdir(d)) and open(d+'/kurulu.txt').read()==CIK['surum']+'\nOyun.exe'
def klon(a,b):      # isi biten deneme klasorleri silinir
    for x in os.listdir(K):
        if x[:2]=='f_' and x!=b: shutil.rmtree(os.path.join(K,x),ignore_errors=True)
    shutil.copytree(os.path.join(K,a),os.path.join(K,b)); return b
G=[(f'res://i/{i:03d}.ctex',sinama.govde(R.choice((3,700,40*KB,90*KB,300*KB)),R)) for i in range(90)]+[('res://bos',b''),('res://buyuk',sinama.govde(3500*KB,R))]
def degismis(G,n,seed):
    r=random.Random(seed); g=list(G)
    for i in r.sample(range(len(g)),n): g[i]=(g[i][0],sinama.govde(max(1,len(g[i][1])+r.randint(-200,900)),r))
    return g
yayinla('1',G,sinama.govde(3_100_000,R)); d,r=kur('f0'); bak('paketli duz kurulum',r==0 and tamam(d))
G2=degismis(G,4,1); G2.insert(7,('res://yeni.gdc',sinama.govde(5000,R))); del G2[40]; yayinla('2',G2); tum=sum(map(len,V.values()))
eskiG={x[1] for x in G}; ger=sum(len(x[1]) for x in G2 if x[1] not in eskiG)
d,r=kur(klon('f0','f1')); bak('guncellemede yalniz degisen iner',r==0 and tamam(d) and Y.inen<ger+400*KB,f'{tum} baytin {Y.inen} kadari indi (degisen {ger}), {len(Y.istek)} istek')
for kp,ad in (('kes','kopunca surer'),('503','sunucu hatasinda surer'),('bir:Oyun.pck.01','inen dilim bozuksa yeniden iner'),('bir:Oyun.pck.00','dizin bozuk inerse yine kurar')):
    d,r=kur(klon('f0','f_'+kp.replace(':','_')),kp); bak('parcali: '+ad,r==0 and tamam(d),f'{Y.inen} bayt, {len(Y.istek)} istek')
d,r=kur(klon('f0','f_a0'),'aralik0'); bak('parcali: sunucu aralik tanimazsa tamami iner',r==0 and tamam(d),f'{Y.inen} bayt')
d=os.path.join(K,klon('f0','f_yb')); b=bytearray(open(d+'/Oyun.pck','rb').read()); yer=bytes(b).index(G[60][1]) if len(G[60][1])>9 else bytes(b).index(G[91][1]); b[yer+5]^=255; open(d+'/Oyun.pck','wb').write(b)
d,r=kur('f_yb'); bak('parcali: yerel dosya bozuksa yalniz o icerik iner',r==0 and tamam(d) and Y.inen<ger+4_600*KB,f'{Y.inen} bayt')
d=os.path.join(K,klon('f0','f_yd')); b[:200000]=b'GDPC'+os.urandom(199996); open(d+'/Oyun.pck','wb').write(b); d,r=kur('f_yd'); bak('parcali: yerel dizin bozuksa tamami iner',r==0 and tamam(d))
d=os.path.join(K,klon('f0','f_yk')); open(d+'/Oyun.pck','r+b').truncate(3_000_000); d,r=kur('f_yk'); bak('parcali: yerel dosya kesikse yine kurar',r==0 and tamam(d))
klon('f0','f_ol'); d,_=kur('f_ol','yavas',2_500_000); y=[x for x in os.listdir(d) if x.endswith('.indir')]; b1=os.path.getsize(d+'/Oyun.pck.indir') if 'Oyun.pck.indir' in y else 0; a1=Y.inen; d,r=kur('f_ol'); bak('parcali: yarida kapaninca surer',r==0 and tamam(d) and 0<b1<len(V['Oyun.pck']),f'{b1} bayt yazilmisti, sonra {Y.inen} indi')
klon('f0','f_sr'); d,_=kur('f_sr','yavas',2_500_000); v2=dict(V); yayinla('3',degismis(G2,5,3)); d,r=kur('f_sr'); bak('parcali: yarim kalmisken yeni surum cikarsa',r==0 and tamam(d) and Y.inen<9_000_000,f'{Y.inen} bayt')
d,r=kur(klon('f1','f_yy'),'',0,True,None,'--bos','1000000'); bak('parcali: yer yoksa eski surum kalir',r==1 and open(d+'/Oyun.pck','rb').read()==v2['Oyun.pck'] and open(d+'/kurulu.txt').read().startswith('2'),son(d))
d,r=kur('f_yy'); bak('parcali: yer acilinca kurar',r==0 and tamam(d))
d,r=kur(klon('f1','f_hb'),'hep:Oyun.pck.00'); bak('parcali: hep bozuksa eski surum kalir',r==1 and open(d+'/Oyun.pck','rb').read()==v2['Oyun.pck'] and open(d+'/kurulu.txt').read().startswith('2'),son(d))
yayinla('4',G2,sinama.govde(2_000_000,R)); d=os.path.join(K,klon('f1','f_ga')); os.makedirs(d+'/Oyun.pck.indir.x'); once={a:open(f'{d}/{a}','rb').read() for a in ('Oyun.exe','Oyun.pck')}
d,r=kur('f_ga'); bak('yalniz exe degisirse pakete dokunulmaz',r==0 and open(d+'/Oyun.exe','rb').read()==V['Oyun.exe'] and all(x[0].startswith('Oyun.exe') or x[2]<=KB*100 for x in Y.istek),f'{Y.inen} bayt')
yayinla('5',degismis(G2,3,9),sinama.govde(2_100_000,R)); d=os.path.join(K,klon('f1','f_tk')); os.makedirs(d+'/Oyun.pck.eski/dolu'); d,r=kur('f_tk'); bak('yer degistirme tutmazsa geri alinir',r==1 and all(open(f'{d}/{a}','rb').read()==v for a,v in v2.items()) and open(d+'/kurulu.txt').read()=='0\nOyun.exe',son(d))
os.removedirs(d+'/Oyun.pck.eski/dolu') if os.path.isdir(d+'/Oyun.pck.eski/dolu') else None; d,r=kur('f_tk'); bak('sonraki denemede kurar',r==0 and tamam(d),f'{Y.inen} bayt')
kotu=0; r0=random.Random(7)
for n in range(12):
    a=[(f'res://{i}',sinama.govde(r0.choice((0,1,15,16,17,5000,260*KB,600*KB)),r0)) for i in range(r0.randint(1,25))]; b=degismis(a,r0.randint(0,len(a)),n); r0.shuffle(b); b=b[:r0.randint(1,len(b))]+[('res://k',a[0][1])]
    yayinla(f'a{n}',a); d,r=kur('rst'); i=r==0 and tamam(d); yayinla(f'b{n}',b); d,r=kur('rst',r0.choice(('','kes','503'))); kotu+=not(i and r==0 and tamam(d))
bak('rastgele 12 paket cifti',kotu==0,f'{kotu} kotu')
# ---- yeni bildirim (platformlar + kurucu) ve eski kurucu
def yeni_liste(exe_yolu,kopru):
    k=open(exe_yolu,'rb').read(); V['Kurucu2.exe']=k
    def ek(m):
        kd=Y.dosya('Kurucu2.exe',False); m['platformlar']={'windows':{'calistir':'Oyun.exe','dosyalar':m['dosyalar']},'linux':{'calistir':'Oyun.x86_64','dosyalar':[]}}; m['kurucu']={**kd,'ad':'Baslat.exe'}
        if kopru: m['dosyalar']=[kd]; m['calistir']='Kurucu2.exe'
    return ek
yayinla('6',degismis(G2,3,11),None,yeni_liste(E,False)); d,r=kur(klon('f1','y1'),sessiz=False); bak('yeni kurucu + yeni bildirim',r==0 and tamam(d) and Y.inen<4_500_000 and open(d+'/Baslat.exe','rb').read()==V['Kurucu2.exe'],f'{Y.inen} bayt')
yk=os.path.join(K,'yenikurucu.exe'); open(yk,'wb').write(open(E,'rb').read()+b'\0'*64); yayinla('7',degismis(G2,3,12),None,yeni_liste(yk,True)); d,r=kur('y1',sessiz=False); bak('kurucu kendini yeniler (kopru bildirimi)',r==0 and tamam(d) and open(d+'/Baslat.exe','rb').read()==V['Kurucu2.exe'] and Y.inen<4_500_000,f'{Y.inen} bayt')
if len(sys.argv)>3:
    ES=os.path.abspath(sys.argv[3]); yayinla('8',degismis(G2,3,13),None,yeni_liste(E,False)); d,r=kur(klon('f1','e1'),exe=ES); bak('eski kurucu + yeni bildirim (koprusuz): tamami iner',r==0 and tamam(d),f'{Y.inen} bayt')
if len(sys.argv)>4:      # gercek zincir: eski kurucu yalniz yeni kurucuyu indirip acar, o da degisen kismi indirir
    SN=os.path.abspath(sys.argv[4]); klon('f1','e2'); os.makedirs(K+'/e3'); yayinla('9',degismis(G2,3,14),None,yeni_liste(SN,True))
    def zincir(d):
        open(d+'/sinama.txt','w').write('\n'.join(['--acma','--klasor',d,'--kaynak',Y.kok+'kurulum.json'])); Y.sifirla(); r=subprocess.Popen([ES,'--klasor',d,'--kaynak',Y.kok+'kurulum.json']).wait(60)
        for _ in range(100):
            time.sleep(.3)
            if os.path.exists(d+'/kurulu.txt') and open(d+'/kurulu.txt').read()=='9\nOyun.exe' and os.path.exists(d+'/Baslat.exe'): time.sleep(1.5); break
        return r
    d=os.path.join(K,'e3'); r=zincir(d); bak('kopru: eski kurucuyla ilk kurulum',r==0 and tamam(d),f'{Y.inen} bayt')
    d=os.path.join(K,'e2'); r=zincir(d)
    bak('kopru: eski kurucudan yalniz degisen kisim iner',r==0 and tamam(d) and open(d+'/Baslat.exe','rb').read()==V['Kurucu2.exe'] and Y.inen<4_500_000,f'{Y.inen} bayt {Y.istek[:3]} {sorted(os.listdir(d))}')
print('SONUC','kalan',H); sys.exit(H)
