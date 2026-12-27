# dene.py <kurucu.exe> <bos klasor> : kurucuyu yerel sunucuyla sinar (kopma, bozuk parca, yarida kesilme, guncelleme, kotu bildirim)
import sys,os,json,hashlib,http.server,threading,subprocess,shutil,time
E,K=sys.argv[1:3]; os.makedirs(K); B=2_000_000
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
print('SONUC','kalan',H); sys.exit(H)
