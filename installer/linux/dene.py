# dene.py <bos klasor> [bash yolu] : Linux/Mac kurucusunu (kur.py) yerel sunucuyla sinar. Linux'ta da Windows'ta da (Git Bash) kosar.
# Gercek motor, gercek masaustu ve zenity penceresi burada SINANMAZ; onlar Steam Deck'te elle bakilir (../yayin/OKU.md).
import sys, os, json, random, shutil, subprocess, time, hashlib
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D + '/..'); sys.dont_write_bytecode = True; import sinama
K = os.path.abspath(sys.argv[1]); os.makedirs(K); BASH = sys.argv[2] if len(sys.argv) > 2 else 'bash'
EV = os.path.join(K, 'ev'); os.makedirs(EV + '/Desktop'); ORT = {**os.environ, 'HOME': EV, 'USERPROFILE': EV, 'XDG_DATA_HOME': EV + '/.local/share', 'KUR_DIL': 'tr', 'PYTHONUTF8': '1', 'PYTHONDONTWRITEBYTECODE': '1'}
for a in ('DISPLAY', 'WAYLAND_DISPLAY'): ORT.pop(a, None)
R = random.Random(1453); KB = 1000; Y = sinama.Sunucu({}, 2_000_000); V = Y.veri; EXE, PCK = 'Oyun.x86_64', 'Oyun.pck'; CIK = ['']; H = 0; N = 0

def bak(ad, iyi, ek=''):
    global H, N; H += not iyi; N += 1; print('GECTI' if iyi else 'KALDI', ad, ek, flush=True)
def yayinla(sr, girdi, exe=None, ek=None, yalniz=None):
    CIK[0] = sr; V[PCK] = sinama.pck(girdi); V[EXE] = exe or V[EXE]; V['Oyun.exe'] = b'MZ' + bytes(5000)
    m = {'surum': sr, 'ad': 'deneme', 'calistir': 'Oyun.exe', 'dosyalar': [Y.dosya('Oyun.exe'), Y.dosya(PCK)], 'platformlar': {'windows': {'calistir': 'Oyun.exe', 'dosyalar': [Y.dosya('Oyun.exe'), Y.dosya(PCK)]}, 'linux': {'calistir': EXE, 'dosyalar': [Y.dosya(EXE), Y.dosya(PCK)]},
         'mac': {'calistir': 'Contents/MacOS/Oyun', 'dosyalar': [{**Y.dosya(EXE), 'ad': 'Oyun', 'yer': 'Contents/MacOS'}, {**Y.dosya(PCK), 'yer': 'Contents/Resources'}]}}}
    if ek: ek(m)
    Y.metin = json.dumps(m).encode()
def kur(ad, kip='', oldur=0, ek=(), sessiz=True, komut=None, girdi=None):
    Y.sifirla(kip); d = os.path.join(K, ad) if ad else None
    p = subprocess.Popen([*(komut or [sys.executable, D + '/kur.py']), *(['--sessiz'] if sessiz else []), '--acma', '--platform', 'linux', *(['--klasor', d] if d else []), '--kaynak', Y.kok + 'kurulum.json', *ek], env=ORT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    if oldur:
        y = d + '/' + PCK + '.indir'; t = time.time()
        while time.time() - t < 30 and p.poll() is None and not (os.path.exists(y) and os.path.getsize(y) > oldur): time.sleep(.005)
        p.kill(); p.wait(); return d, None, ''
    c = p.communicate(timeout=120)[0].decode('utf8', 'replace').strip(); return d, p.returncode, c
def tamam(d, v=None):
    v = v or V
    return all(os.path.exists(f'{d}/{a}') and open(f'{d}/{a}', 'rb').read() == v[a] for a in (EXE, PCK)) and not any(x.endswith(('.indir', '.eski')) for x in os.listdir(d)) and open(d + '/kurulu.txt').read().split('\n')[:2] == [CIK[0], EXE]
def klon(a, b):      # isi biten deneme klasorleri silinir: toplam yer ~80 MB
    for x in os.listdir(K):
        if x[:2] in ('d_', 'f_') and x != b: shutil.rmtree(os.path.join(K, x), ignore_errors=True)
    shutil.copytree(os.path.join(K, a), os.path.join(K, b)); return b
def degismis(G, n, tohum):
    r = random.Random(tohum); g = list(G)
    for i in r.sample(range(len(g)), n): g[i] = (g[i][0], sinama.govde(max(1, len(g[i][1]) + r.randint(-200, 900)), r))
    return g

G = [(f'res://i/{i:03d}.ctex', sinama.govde(R.choice((3, 700, 40 * KB, 90 * KB, 300 * KB)), R)) for i in range(90)] + [('res://bos', b''), ('res://buyuk', sinama.govde(3500 * KB, R))]
yayinla('1', G, sinama.govde(3_100_000, R)); d, r, c = kur('f0'); bak('duz kurulum', r == 0 and tamam(d), c)
bak('kisayol ve menu girisi', all('Exec="' in open(y, encoding='utf8').read() for y in (EV + '/Desktop/gercektarihbudegil.desktop', EV + '/.local/share/applications/gercektarihbudegil.desktop')) and os.path.exists(d + '/baslat.sh') and os.path.exists(d + '/kur.py'))
for kp, ad in (('kes', 'kopunca surer'), ('503', 'sunucu hatasinda surer'), ('bir:Oyun.pck.02', 'bozuk parca yeniden iner'), ('aralik0', 'sunucu aralik tanimasa da kurar')):
    d, r, c = kur('d_' + kp.replace(':', '_'), kp); bak('ilk kurulum: ' + ad, r == 0 and tamam(d), f'{Y.inen} bayt, {len(Y.istek)} istek ' + c)
d, r, c = kur('d_hep', 'hep:Oyun.pck.01'); bak('hep bozuksa kurmaz', r == 1 and not os.path.exists(d + '/' + EXE), c)
d, _, _ = kur('d_ol', 'yavas', 2_500_000); y = sum(os.path.getsize(f'{d}/{x}') for x in os.listdir(d)); d, r, c = kur('d_ol'); bak('yarida oldurulunce surer', r == 0 and tamam(d) and 0 < Y.inen < len(V[EXE]) + len(V[PCK]), f'{y} bayt inmisti, sonra {Y.inen}')
G2 = degismis(G, 4, 1); G2.insert(7, ('res://yeni.gdc', sinama.govde(5000, R))); del G2[40]; yayinla('2', G2); eskiG = {x[1] for x in G}; ger = sum(len(x[1]) for x in G2 if x[1] not in eskiG); tum = len(V[EXE]) + len(V[PCK])
d, r, c = kur(klon('f0', 'f1')); bak('guncellemede yalniz degisen iner', r == 0 and tamam(d) and Y.inen < ger + 400 * KB, f'{tum} baytin {Y.inen} kadari (degisen {ger}), {len(Y.istek)} istek')
for kp, ad in (('kes', 'kopunca surer'), ('503', 'sunucu hatasinda surer'), ('bir:Oyun.pck.01', 'inen dilim bozuksa yeniden iner'), ('bir:Oyun.pck.00', 'dizin bozuk inerse yine kurar'), ('aralik0', 'aralik tanimayan sunucudan tamami iner')):
    d, r, c = kur(klon('f0', 'f_' + kp.replace(':', '_')), kp); bak('parcali: ' + ad, r == 0 and tamam(d), f'{Y.inen} bayt, {len(Y.istek)} istek ' + c)
d = os.path.join(K, klon('f0', 'f_yb')); b = bytearray(open(d + '/' + PCK, 'rb').read()); yer = bytes(b).index(G[91][1]); b[yer + 5] ^= 255; open(d + '/' + PCK, 'wb').write(b)
d, r, c = kur('f_yb'); bak('parcali: yerel dosya bozuksa yalniz o icerik iner', r == 0 and tamam(d) and Y.inen < ger + 4_600 * KB, f'{Y.inen} bayt')
d = os.path.join(K, klon('f0', 'f_yd')); b[:200000] = b'GDPC' + os.urandom(199996); open(d + '/' + PCK, 'wb').write(b); d, r, c = kur('f_yd'); bak('parcali: yerel dizin bozuksa tamami iner', r == 0 and tamam(d))
d = os.path.join(K, klon('f0', 'f_yk')); open(d + '/' + PCK, 'r+b').truncate(3_000_000); d, r, c = kur('f_yk'); bak('parcali: yerel dosya kesikse yine kurar', r == 0 and tamam(d))
klon('f0', 'f_ol'); d, _, _ = kur('f_ol', 'yavas', 2_500_000); b1 = os.path.getsize(f'{d}/{PCK}.indir') if os.path.exists(f'{d}/{PCK}.indir') else 0; d, r, c = kur('f_ol'); bak('parcali: yarida oldurulunce surer', r == 0 and tamam(d) and 0 < b1 < len(V[PCK]), f'{b1} bayt yazilmisti, sonra {Y.inen} indi')
klon('f0', 'f_sr'); d, _, _ = kur('f_sr', 'yavas', 2_500_000); v2 = dict(V); yayinla('3', degismis(G2, 5, 3)); d, r, c = kur('f_sr'); bak('parcali: yarim kalmisken yeni surum cikarsa', r == 0 and tamam(d), f'{Y.inen} bayt')
d, r, c = kur(klon('f1', 'f_yy'), ek=('--bos', '1000000')); bak('yer yoksa eski surum kalir', r == 1 and open(d + '/' + PCK, 'rb').read() == v2[PCK] and open(d + '/kurulu.txt').read().startswith('2\n'), c)
d, r, c = kur('f_yy'); bak('yer acilinca kurar', r == 0 and tamam(d))
d, r, c = kur(klon('f1', 'f_hb'), 'hep:Oyun.pck.00'); bak('parcali: hep bozuksa eski surum kalir', r == 1 and open(d + '/' + PCK, 'rb').read() == v2[PCK] and open(d + '/kurulu.txt').read().startswith('2\n'), c)
yayinla('5', degismis(G2, 3, 9), sinama.govde(2_100_000, R)); d = os.path.join(K, klon('f1', 'f_tk')); os.makedirs(d + '/' + PCK + '.eski/dolu'); d, r, c = kur('f_tk'); bak('yer degistirme tutmazsa geri alinir', r == 1 and all(open(f'{d}/{a}', 'rb').read() == v2[a] for a in (EXE, PCK)) and open(d + '/kurulu.txt').read() == '0\n' + EXE, c)
os.removedirs(d + '/' + PCK + '.eski/dolu'); d, r, c = kur('f_tk'); bak('sonraki denemede kurar', r == 0 and tamam(d), f'{Y.inen} bayt')
d, r, c = kur('f_tk'); bak('guncelse hicbir sey indirmez', r == 0 and not Y.istek)
Y.metin = b'{"surum":'; d, r, c = kur('f_tk', ek=('--baslat',)); bak('bozuk liste: baslatici eldekini acar', r == 0 and not Y.istek, c)
kotu, r0 = 0, random.Random(7)
for n in range(12):
    a = [(f'res://{i}', sinama.govde(r0.choice((0, 1, 15, 16, 17, 5000, 260 * KB, 600 * KB)), r0)) for i in range(r0.randint(1, 25))]; b = degismis(a, r0.randint(0, len(a)), n); r0.shuffle(b); b = b[:r0.randint(1, len(b))] + [('res://k', a[0][1])]
    yayinla(f'a{n}', a); d, r, _ = kur('rst'); i = r == 0 and tamam(d); yayinla(f'b{n}', b); d, r, _ = kur('rst', r0.choice(('', 'kes', '503'))); kotu += not (i and r == 0 and tamam(d))
bak('rastgele 12 paket cifti', kotu == 0, f'{kotu} kotu')
# ---- kotu ve eski bildirimler
def boz(isi, ad, dene_=lambda: True):
    yayinla('6', G2, ek=isi); d, r, c = kur('kotu'); bak(ad, r == 1 and not Y.istek and dene_(), c)
def ilk(alan, deger): return lambda m: m['platformlar']['linux']['dosyalar'][0].__setitem__(alan, deger)
boz(ilk('ad', '../kotu.sh'), 'klasor disina yazmaz (ad)', lambda: not os.path.exists(K + '/kotu.sh')); boz(ilk('yer', '../..'), 'klasor disina yazmaz (yer)'); boz(ilk('yer', '/etc'), 'kok dizine yazmaz')
boz(lambda m: m['platformlar']['linux']['dosyalar'][0]['parcalar'][0].__setitem__('url', 'http://example.com/x'), 'yabanci adres reddedilir'); boz(lambda m: m.pop('platformlar'), 'Linux paketi olmayan eski liste: durust ileti')
# ---- kurucu kendini yeniler, mac duzeni, tek dosyalik .sh, kaldirma
yk = open(D + '/kur.py', 'rb').read() + b'\n# yeni\n'; V['kur.py'] = yk; yayinla('7', degismis(G2, 3, 12), ek=lambda m: m['platformlar']['linux'].__setitem__('kurucu', Y.dosya('kur.py'))); d, r, c = kur('f1', ek=('--baslat',)); bak('baslatici gunceller ve kendini yeniler', r == 0 and tamam(d) and open(d + '/kur.py', 'rb').read() == yk, c)
d, r, c = kur('m.app', ek=('--platform', 'mac'), komut=[sys.executable, '-c', 'import sys;a=sys.argv[1:];i=a.index("--platform");del a[i:i+2];sys.argv=[%r]+a;exec(compile(open(%r,encoding="utf8").read(),%r,"exec"))' % ((D + '/kur.py',) * 3)])
bak('mac duzeni (.app icine kurar)', r == 0 and open(d + '/Contents/MacOS/Oyun', 'rb').read() == V[EXE] and open(d + '/Contents/Resources/Oyun.pck', 'rb').read() == V[PCK], c)
subprocess.run([sys.executable, D + '/yap.py', K + '/cik'], check=True, stdout=subprocess.DEVNULL); SIM = K + '/sim'; os.makedirs(SIM); open(SIM + '/python3', 'w', newline='\n').write('#!/bin/bash\nexec "%s" "$@"\n' % sys.executable.replace('\\', '/')); os.chmod(SIM + '/python3', 0o755); ORT['PATH'] = SIM + os.pathsep + ORT['PATH']
d, r, c = kur(None, sessiz=False, komut=[BASH, K + '/cik/GercekTarihBuDegil-Kur.sh']); d = EV + '/.local/share/GercekTarihBuDegil'; bak('tek dosyalik .sh: olagan yere kurar', r == 0 and tamam(d) and os.path.getsize(d + '/simge.png') > 2000, repr(c[-160:]))
yayinla('8', degismis(G2, 3, 21)); Y.sifirla(); p = subprocess.run([BASH, d + '/baslat.sh', '--acma', '--platform', 'linux', '--kaynak', Y.kok + 'kurulum.json'], env=ORT, capture_output=True, stdin=subprocess.DEVNULL); bak('kisayolun actigi baslat.sh gunceller', p.returncode == 0 and tamam(d) and Y.inen < 4_500_000, f'{Y.inen} bayt {p.stderr[-200:]}')
open(d + '/oyuncunun_dosyasi.txt', 'w').write('x'); p = subprocess.run([BASH, d + '/baslat.sh', '--kaldir', '--evet', '--platform', 'linux'], env=ORT, capture_output=True, stdin=subprocess.DEVNULL)
bak('kaldirma: yalniz kendi dosyalari gider', p.returncode == 0 and os.listdir(d) == ['oyuncunun_dosyasi.txt'] and not os.listdir(EV + '/Desktop') and not os.listdir(EV + '/.local/share/applications'), f'{os.listdir(d)} {p.stdout.decode("utf8", "replace").strip()}')
# ---- yalniz Linux'ta calisan yollar, taklitle: zenity penceresi, kurulum kilidi, oyunun sureci devralmasi, acik oyun
open(K + '/zenity.py', 'w', encoding='utf8').write('''import sys, time
a = sys.argv[1:]; g = open(%r, 'a', encoding='utf8'); g.write('AC ' + ' | '.join(a) + chr(10)); g.flush()
if '--progress' in a:
    for n, l in enumerate(open(0, encoding='utf8')):
        g.write(l); g.flush()
        if %r and n > 2: sys.exit(1)      # oyuncu dugmeye basti
''' % (K + '/zenity.txt', '@DUR@'))
open(K + '/surucu.py', 'w', encoding='utf8').write('''import sys, os, types, subprocess
D, K, kip = sys.argv[1:4]; sys.path.insert(0, D); import kur
P = subprocess.Popen; kur.subprocess.Popen = lambda a, **k: P([sys.executable, K + '/zenity_' + kip + '.py', *a[1:]] if a[0] == 'zenity' else a, **k)
kur.shutil.which = lambda a: a if a == 'zenity' else None; os.environ['DISPLAY'] = ':0'; sys.stdout = types.SimpleNamespace(isatty=lambda: False, write=lambda s: None, flush=lambda: None)
def kilitle(f, n):
    if kip == 'kilitli': raise OSError('kilitli')
sys.modules['fcntl'] = types.SimpleNamespace(LOCK_EX=2, LOCK_NB=4, flock=kilitle); os.execv = lambda c, a: (open(K + '/acildi.txt', 'w').write(os.path.basename(c) + '|' + os.path.basename(os.getcwd())), os._exit(0))
if kip == 'acik': kur.Kurulum.acik_mi = lambda s: True
sys.exit(kur.main(sys.argv[4:]))
''')
z = open(K + '/zenity.py', encoding='utf8').read()
for kp, ad in (('duz', 'zenity: guncellenir, oyun acilir'), ('dur', 'zenity: "Simdi oyna" eski surumu acar'), ('kilitli', 'ikinci kurucu: ileti verir, oyunu acar'), ('acik', 'oyun acikken paket degismez')):
    open(K + '/zenity_' + kp + '.py', 'w', encoding='utf8').write(z.replace('@DUR@', 'x' if kp == 'dur' else ''))
    for x in ('/zenity.txt', '/acildi.txt'):
        if os.path.exists(K + x): os.remove(K + x)
    d = os.path.join(K, klon('f1', 'f_z' + kp)); once = open(d + '/' + PCK, 'rb').read(); sr = open(d + '/kurulu.txt').read().split('\n')[0]; yayinla('9' + kp, degismis(G2, 4, 30)); Y.sifirla('yavas'); p = subprocess.run([sys.executable, K + '/surucu.py', D, K, kp, '--baslat', '--klasor', d, '--platform', 'linux', '--kaynak', Y.kok + 'kurulum.json'], env=ORT, capture_output=True)
    t = open(K + '/zenity.txt', encoding='utf8').read() if os.path.exists(K + '/zenity.txt') else ''; ac_ = open(K + '/acildi.txt').read() if os.path.exists(K + '/acildi.txt') else ''; eski = open(d + '/' + PCK, 'rb').read() == once and open(d + '/kurulu.txt').read().startswith(sr + '\n')
    bak(ad, ac_ == EXE + '|f_z' + kp and {'duz': tamam(d) and 'yalnız değişen' in t and '--cancel-label | Şimdi oyna' in t, 'dur': eski, 'kilitli': eski and 'zaten açık' in t, 'acik': eski and not t}[kp], (t.split('\n')[2] if kp == 'duz' and t.count('\n') > 2 else '') + p.stderr.decode('utf8', 'replace')[-300:])
print('SONUC', N, 'deneme, kalan', H); sys.exit(H)
