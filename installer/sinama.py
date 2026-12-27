# sinama.py : kurucu denemelerinin ortak parcasi (kurucu/dene.py, linux/dene.py). Yerel sunucu + sahte Godot paketi.
#   s=Sunucu(veri, parca_boyu); s.kip='kes'; s.istek -> [(ad.NN, bas, verilen bayt)]; s.bildirim('1.0', {...}) kurulum.json'u kurar
# Kipler: '' duz | kes: baglanti yarida kopar | 503 | yavas | aralik0: Range'i tanimaz | hep:<parca> o parca hep bozuk | bir:<parca> ilk istekte bozuk
import http.server,threading,json,hashlib,struct,os,time,random
def pck(girdiler):
    """[(ad, bayt)] -> Godot 4.4 bicimi (surum 2) paket: once dizin, sonra 16'ya hizali icerikler"""
    d=b''; yer=0; g=[]
    for ad,v in girdiler:
        a=ad.encode(); a+=b'\0'*(-len(a)%4); yer+=-yer%16; g.append((yer,v)); d+=struct.pack('<I',len(a))+a+struct.pack('<QQ',yer,len(v))+hashlib.md5(v).digest()+struct.pack('<I',0); yer+=len(v)
    bas=100+len(d); taban=bas+(-bas%16); o=bytearray(b'GDPC'+struct.pack('<5IQ',2,4,4,1,0,taban)+b'\0'*64+struct.pack('<I',len(g))+d); o+=b'\0'*(taban-len(o))
    for y,v in g: o+=b'\0'*(taban+y-len(o))+v
    return bytes(o)+b'\0'*(-len(o)%16)
def govde(boy,r=None): return (r or random).randbytes(boy)
def parcala(ad,v,kok,B): return {'ad':ad,'boy':len(v),'parcalar':[{'url':f'{kok}{ad}.{i:02d}','boy':len(v[i*B:(i+1)*B]),'sha256':hashlib.sha256(v[i*B:(i+1)*B]).hexdigest()} for i in range((len(v)+B-1)//B)]}
class Sunucu:
    def __init__(s,veri,B=2_000_000):
        s.veri,s.B,s.kip,s.n,s.istek,s.metin,s.duz=veri,B,'',0,[],b'{}',{}
        class H(http.server.BaseHTTPRequestHandler):
            protocol_version='HTTP/1.1'
            def log_message(h,*a): pass
            def yolla(h,kod,g,**bas):
                h.send_response(kod); h.send_header('Content-Length',str(len(g)))
                for k,v in bas.items(): h.send_header(k.replace('_','-'),v)
                h.end_headers()
                try:
                    if s.kip=='kes' and s.n%2 and len(g)>1: h.wfile.write(g[:len(g)//2]); h.wfile.flush(); h.close_connection=True; h.connection.shutdown(2); return
                    if s.kip=='yavas':
                        for j in range(0,len(g),50000): h.wfile.write(g[j:j+50000]); time.sleep(.03)
                    else: h.wfile.write(g)
                except OSError: h.close_connection=True
            def do_GET(h):
                y=h.path.split('?')[0][1:]
                if y=='kurulum.json': k,s.kip=s.kip,''; h.yolla(200,s.metin); s.kip=k; return
                if y.startswith('yon/'): h.yolla(302,b'',Location='/'+y[4:]); return      # GitHub gibi: istek imzali adrese yonlenir
                if y in s.duz: h.yolla(200,s.duz[y]); return
                ad,i=y.rsplit('.',1); d=s.veri[ad][int(i)*s.B:(int(i)+1)*s.B]; s.n+=1; r=h.headers.get('Range')
                if s.kip=='503' and s.n%3==1: h.yolla(503,b''); return
                if s.kip=='hep:'+y or s.kip=='bir:'+y: d=b'x'*len(d); s.kip='' if s.kip[0]=='b' else s.kip
                if s.kip=='yavas': time.sleep(.3)
                if r and s.kip!='aralik0':
                    a,_,b=r[6:].partition('-'); a=int(a); b=min(int(b),len(d)-1) if b else len(d)-1; g=d[a:b+1]; s.istek.append((y,a,len(g))); h.yolla(206,g,Content_Range=f'bytes {a}-{b}/{len(d)}')
                else: s.istek.append((y,0,len(d))); h.yolla(200,d)
        s.sv=http.server.ThreadingHTTPServer(('127.0.0.1',0),H); s.sv.daemon_threads=True; s.sv.handle_error=lambda *a:None; s.kok=f'http://127.0.0.1:{s.sv.server_port}/'; threading.Thread(target=s.sv.serve_forever,daemon=True).start()
    def dosya(s,ad,yon=True): return parcala(ad,s.veri[ad],s.kok+('yon/' if yon else ''),s.B)
    def sifirla(s,kip=''): s.kip,s.n=kip,0; s.istek.clear()
    inen=property(lambda s:sum(x[2] for x in s.istek))
