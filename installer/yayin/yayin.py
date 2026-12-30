# yayin.py : surum listesi (kurulum.json) uretir, yerelde prova eder, GitHub'a yukler. Kendi basina hicbir sey YAYINLAMAZ; "yukle" yalniz taslak surume koyar.
#   hazirla <surum> "<ad>" [--koprusuz]   ozetleri hesaplar -> CIKTI/kurulum.json + CIKTI/yukleme.json (internet yok)
#   fark <eski.pck>                       kurulu surumu bu olan oyuncu kac MB indirecek; plani diske yazmadan yurutup ozetleri denetler (internet yok)
#   sunucu [kapi] [MB/s]                  kurulum.json'u ve parcalari 127.0.0.1'den verir: kurucular gercek boyda denenir
#   yukle                                 yukleme.json'daki parcalari TASLAK on surume koyar (gh; biten parcayi atlar)
# Yerler: PAKET (exe+pck), MOTOR (motor_al.py'nin ciktisi: linux/, mac/), KURUCU (Setup exe), CIKTI. Ortam degiskeniyle degisir.
import sys, os, json, hashlib, struct, subprocess, threading, time, http.server, concurrent.futures as cf
KOK = os.environ.get('OYUN_KOK', 'C:/oyun'); D = os.path.dirname(os.path.abspath(__file__))
PAKET = os.environ.get('PAKET', KOK + '/ARA_ADAY'); MOTOR = os.environ.get('MOTOR', KOK + '/gecici/motor'); CIKTI = os.environ.get('CIKTI', KOK + '/gecici/yayin4'); KURUCU = os.environ.get('KURUCU', KOK + '/gecici/kurucu/Kurucu.exe')
DEPO = 'TradersEntertainment/nothistorygamedemo'; AD = 'GercekTarihBuDegil'; PARCA = int(os.environ.get('PARCA', 500_000_000))
sys.path.insert(0, D + '/../linux'); sys.dont_write_bytecode = True
os.environ.setdefault('KUR_DIL', 'tr'); import kur


def pck_surumu(y):
    """paketin icindeki VERSION dosyasi"""
    with open(y, 'rb') as f:
        t = kur.bas_boyu(f.read(32)); assert t, 'paket bicimi taninmadi (Godot degistiyse Fark.cs ve kur.py birlikte yenilenmeli)'; f.seek(0); b = f.read(t); k = 100
        for _ in range(struct.unpack_from('<I', b, 96)[0]):
            n, = struct.unpack_from('<I', b, k); ad = b[k + 4:k + 4 + n].rstrip(b'\0'); k += 4 + n; yer, boy = struct.unpack_from('<qq', b, k); k += 36
            if ad.removeprefix(b'res://') == b'VERSION': f.seek(t + yer); return f.read(boy).decode().strip()

def hazirla(surum, ad, kopru):
    v = pck_surumu(f'{PAKET}/{AD}.pck'); assert v == surum, f'paketin icindeki surum {v}, istenen {surum}'
    os.makedirs(CIKTI, exist_ok=True); yuk = {}; kok = f'https://github.com/{DEPO}/releases/download/v{surum}/'
    def dosya(yol, ad_, ek='', yer=None, tek=None):
        n, ps = os.path.getsize(yol), []
        with open(yol, 'rb') as f:
            for i in range((n + PARCA - 1) // PARCA):
                h, k, boy = hashlib.sha256(), min(PARCA, n - i * PARCA), min(PARCA, n - i * PARCA)
                while k: d = f.read(min(k, 1 << 22)); assert d; h.update(d); k -= len(d)
                a = tek or f'{ek}{ad_}.{i:02d}'; assert not (tek and n > PARCA); yuk[a] = [os.path.abspath(yol).replace('\\', '/'), i * PARCA, boy, h.hexdigest()]; ps.append({'url': kok + a, 'boy': boy, 'sha256': h.hexdigest()})
        return {'ad': ad_, **({'yer': yer} if yer else {}), 'boy': n, 'parcalar': ps}
    pck = dosya(f'{PAKET}/{AD}.pck', AD + '.pck'); win = {'calistir': AD + '.exe', 'dosyalar': [dosya(f'{PAKET}/{AD}.exe', AD + '.exe'), pck] + ([dosya(f'{PAKET}/onbellek.pck', 'onbellek.pck')] if os.path.isfile(f'{PAKET}/onbellek.pck') else [])}; p = {'windows': win}
    subprocess.run([sys.executable, D + '/../linux/yap.py', CIKTI + '/kur'], check=True)
    if os.path.isfile(f'{MOTOR}/linux/{AD}.x86_64'): p['linux'] = {'calistir': AD + '.x86_64', 'dosyalar': [dosya(f'{MOTOR}/linux/{AD}.x86_64', AD + '.x86_64'), pck], 'kurucu': dosya(CIKTI + '/kur/kur.py', 'kur.py', tek=AD + '-Kur.py')}
    m = MOTOR + '/mac/Contents'
    if os.path.isfile(f'{m}/MacOS/{AD}'):
        plist = open(m + '/Info.plist', encoding='utf8').read(); assert f'<string>{surum}</string>' in plist, 'Info.plist surumu eski: motor_al.py yeniden'
        p['mac'] = {'calistir': f'Contents/MacOS/{AD}', 'dosyalar': [dosya(f'{m}/MacOS/{AD}', AD, 'mac-', 'Contents/MacOS'), dosya(m + '/Info.plist', 'Info.plist', 'mac-', 'Contents'), dosya(m + '/Resources/simge.icns', 'simge.icns', 'mac-', 'Contents/Resources'), {**pck, 'yer': 'Contents/Resources'}]}
    k = dosya(KURUCU, 'Kurucu2.exe', tek=f'{AD}-Setup-{surum}.exe')
    # Kopru: 0.99.145'in kurucusu farki bilmez, 5,6 GB'in tamamini indirir. Ustteki (eski bicim) listede yalniz yeni kurucu durursa onu indirip acar, o da yalniz degisen kismi alir.
    ust = {'calistir': 'Kurucu2.exe', 'dosyalar': [k]} if kopru else win
    b = {'surum': surum, 'ad': ad, **ust, 'platformlar': p, 'kurucu': {**k, 'ad': 'Baslat.exe'}}
    for y, m_ in (('kurulum.json', b), ('yukleme.json', {'surum': surum, 'ad': ad, 'dosyalar': yuk})):
        with open(f'{CIKTI}/{y}', 'w', encoding='utf8', newline='\n') as f: json.dump(m_, f, ensure_ascii=False, indent=1)
    n = os.path.getsize(CIKTI + '/kurulum.json'); assert n < 1_000_000      # eski kurucunun JSON siniri 2 MB
    print('HAZIR', surum, '| platformlar:', ', '.join(p), '| yuklenecek', len(yuk), 'parca', round(sum(x[2] for x in yuk.values()) / 1e6), 'MB | liste', n, 'bayt', '| kopru', 'var' if kopru else 'yok')
    for x in ('linux', 'mac'):
        if x not in p: print(f'  {x} YOK: motor dosyasi yok (yayin/motor_al.py)')

def fark(eski):
    """plani cikarir ve diske yazmadan yurutur: kurulu paketten kopya + yeniden inen = yayinlanan parca ozetleri mi"""
    y = f'{PAKET}/{AD}.pck'; t0 = time.time(); boy = os.path.getsize(y)
    with open(y, 'rb') as f: t = kur.bas_boyu(f.read(32)); f.seek(0); bas = f.read(t)
    p = kur.Fark(eski, bas, boy)
    if not p.dilimler: print('PLAN YOK: tamami iner'); return 1
    print(f'inecek {(p.inecek + len(bas)) / 1e6:.1f} MB / {boy / 1e6:.0f} MB, {sum(d[0] == kur.INDIR for d in p.dilimler) + 2} istek')
    L = [x for x in json.load(open(CIKTI + '/kurulum.json', encoding='utf8'))['platformlar']['windows']['dosyalar'] if x['ad'] == AD + '.pck'][0]['parcalar']; oz, h, kalan = [], hashlib.sha256(), L[0]['boy']
    with open(eski, 'rb') as e, open(y, 'rb') as f:
        for tur, a, b, ey in p.dilimler:
            k = a
            if tur == kur.KOPYA: e.seek(ey)
            elif tur == kur.INDIR: f.seek(a)
            while k < b:
                n = min(b - k, kalan, 1 << 24); d = bas[k:k + n] if tur == kur.BAS else bytes(n) if tur == kur.SIFIR else (e if tur == kur.KOPYA else f).read(n); assert len(d) == n; h.update(d); k += n; kalan -= n
                if not kalan: oz.append(h.hexdigest()); h = hashlib.sha256(); kalan = L[len(oz)]['boy'] if len(oz) < len(L) else -1
    iyi = oz == [x['sha256'] for x in L]; print(('DOGRULANDI: parca ozetlerinin hepsi tutuyor' if iyi else 'TUTMUYOR, YAYINLAMA'), f'({len(oz)} parca, {time.time() - t0:.0f} sn)'); return 0 if iyi else 1

def sunucu(kapi, hiz):
    Y = json.load(open(CIKTI + '/yukleme.json', encoding='utf8'))['dosyalar']; say = [0, 0]
    class H(http.server.BaseHTTPRequestHandler):
        protocol_version = 'HTTP/1.1'
        def log_message(s, *a): pass
        def do_GET(s):
            a = s.path.split('?')[0].rsplit('/', 1)[1]
            if a == 'kurulum.json':
                m = open(CIKTI + '/kurulum.json', encoding='utf8').read(); g = m.replace(f'https://github.com/{DEPO}/releases/download/', f'http://127.0.0.1:{kapi}/').encode(); s.send_response(200); s.send_header('Content-Length', str(len(g))); s.end_headers(); s.wfile.write(g); print('liste istendi; o ana dek', say[1], 'istek', round(say[0] / 1e6, 1), 'MB', flush=True); return
            if a not in Y: s.send_response(404); s.send_header('Content-Length', '0'); s.end_headers(); return
            yol, yer, boy, _ = Y[a]; r = s.headers.get('Range'); x, y = 0, boy - 1
            if r: p, _, q = r[6:].partition('-'); x = int(p); y = min(int(q), y) if q else y
            s.send_response(206 if r else 200); s.send_header('Content-Length', str(y - x + 1))
            if r: s.send_header('Content-Range', f'bytes {x}-{y}/{boy}')
            s.end_headers(); say[1] += 1; k = y - x + 1
            with open(yol, 'rb') as f:
                f.seek(yer + x)
                try:
                    while k: d = f.read(min(k, 1 << 18)); s.wfile.write(d); k -= len(d); say[0] += len(d); hiz and time.sleep(len(d) / hiz)
                except OSError: s.close_connection = True
    sv = http.server.ThreadingHTTPServer(('127.0.0.1', kapi), H); sv.handle_error = lambda *a: None; sv.daemon_threads = True; print(f'http://127.0.0.1:{kapi}/kurulum.json', flush=True); sv.serve_forever()

def yukle():
    G = os.environ.get('GH', 'C:/Program Files/GitHub CLI/gh.exe'); m = json.load(open(CIKTI + '/yukleme.json', encoding='utf8')); T = 'v' + m['surum']; os.makedirs(CIKTI + '/ara', exist_ok=True)
    def gh(*a): return subprocess.run([G, *a, '-R', DEPO], capture_output=True, text=True, encoding='utf8')
    if gh('release', 'view', T, '--json', 'tagName').returncode: r = gh('release', 'create', T, '--draft', '--prerelease', '--title', m['ad'], '--notes', m['ad']); assert r.returncode == 0, r.stderr
    def var(): return {x['name']: (x['size'], x.get('digest') or '') for x in json.loads(gh('release', 'view', T, '--json', 'assets').stdout)['assets'] if x['state'] == 'uploaded'}
    V = var(); sayilar = {**m['dosyalar']}
    for x in ('.sh', '.desktop', '.command'):
        y = f'{CIKTI}/kur/{AD}-Kur{x}'; sayilar[os.path.basename(y)] = [y, 0, os.path.getsize(y), hashlib.sha256(open(y, 'rb').read()).hexdigest()]
    def bir(a):
        yol, yer, boy, oz = sayilar[a]
        if V.get(a) == (boy, 'sha256:' + oz): print('var', a); return
        y = f'{CIKTI}/ara/{a}'; h = hashlib.sha256()
        with open(yol, 'rb') as f, open(y, 'wb') as o:
            f.seek(yer); k = boy
            while k: d = f.read(min(k, 1 << 22)); assert d; h.update(d); o.write(d); k -= len(d)
        assert h.hexdigest() == oz, 'dosya hazirla\'dan sonra degismis: ' + a
        for _ in range(5):
            r = gh('release', 'upload', T, y, '--clobber')
            if r.returncode == 0: break
            time.sleep(8)
        else: raise SystemExit('YUKLENEMEDI ' + a + r.stderr)
        os.remove(y); print(time.strftime('%T'), 'tamam', a, flush=True)
    with cf.ThreadPoolExecutor(3) as ex: list(ex.map(bir, sayilar))
    v = var(); assert all(v.get(a) == (x[2], 'sha256:' + x[3]) for a, x in sayilar.items()); print('HEPSI TAMAM (taslak). Sunucudaki ozetler tutuyor.')

if __name__ == '__main__':
    a = sys.argv[1:]
    if a[:1] == ['hazirla'] and len(a) >= 3: hazirla(a[1], a[2], '--koprusuz' not in a)
    elif a[:1] == ['fark'] and len(a) == 2: sys.exit(fark(a[1]))
    elif a[:1] == ['sunucu']: sunucu(int(a[1]) if len(a) > 1 else 8917, float(a[2]) * 1e6 if len(a) > 2 else 0)
    elif a == ['yukle']: yukle()
    else: print(open(__file__, encoding='utf8').read().split('\nimport')[0]); sys.exit(2)
