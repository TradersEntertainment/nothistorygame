#!/usr/bin/env python3
"""kur.py : Linux (Steam Deck) ve macOS kurucusu + baslaticisi. Windows'taki kurucu/Kurucu.cs + Fark.cs ile ayni is, ayni kurulum.json.
Indirir, denetler, kurar, guncellemede yalniz degisen icerigi indirir (Godot paketinin dizininden), kisayol yapar, oyunu acar, kaldirir.
Yalniz python3'un kendi kitapligi (gerekirse curl). Dagitilan tek dosya bundan uretilir: yap.py -> GercekTarihBuDegil-Kur.sh / .desktop / .command
  kur.py                 kur ya da guncelle, sonra ac          --kaldir [--evet]  kaldir (kayitlara dokunmaz)
  kur.py --baslat        kisayolun yaptigi: denetle, varsa guncelle, ac (hata olursa eldekini acar)
  --klasor YOL           kurulum yeri      --acma  bitince acma      --sessiz  yazi/pencere yok
  Sinama: --kaynak http://127.0.0.1:PORT/kurulum.json --platform linux|mac --bos BAYT"""
import sys, os, json, hashlib, struct, time, shutil, subprocess, threading, ssl, http.client, signal
from urllib.parse import urlsplit, urljoin

# ---- oyuna ozel tek yer
AD = 'Gerçek Tarih Bu Değil'; KIMLIK = 'gercektarihbudegil'; KLASOR = 'GercekTarihBuDegil'
KAYNAK = 'https://tradersentertainment.github.io/nothistorygamedemo/data/kurulum.json'
IZINLI = 'https://github.com/TradersEntertainment/nothistorygamedemo/releases/download/'
IKON = ''      # yap.py buraya simgeyi (base64 png) koyar
# ----
BLOK = 1 << 24; AG_BLOK = 1 << 18; BITISTIR = 256 << 10; EN_COK_BAS = 1 << 28


def dil_tr():
    if sys.platform == 'darwin' and 'KUR_DIL' not in os.environ:
        try: return subprocess.run(['defaults', 'read', '-g', 'AppleLocale'], capture_output=True, text=True).stdout.startswith('tr')
        except OSError: return False
    for k in ('KUR_DIL', 'LC_ALL', 'LC_MESSAGES', 'LANG'):
        if os.environ.get(k): return os.environ[k].lower().startswith('tr')
    return False


TR = dil_tr()
def S(t, e): return t if TR else e
class Hata(Exception): pass            # oyuncuya gosterilecek
class Durdu(Exception): pass
class AgHatasi(Exception): pass        # yeniden denenir
class AralikYok(Exception): pass       # sunucu Range tanimiyor


# ================================================================ ag
class Ag:
    """url'nin [a, b) baytlari. Baglanti acik tutulur; GitHub'in yonlendirdigi imzali adres saklanir. Python'un ssl'i calismazsa curl."""
    def __init__(s, yerel): s.yerel, s.yon, s.bag, s.inen = yerel, {}, {}, 0; s.curl = any(os.environ.get(k) for k in ('https_proxy', 'HTTPS_PROXY', 'all_proxy', 'ALL_PROXY'))

    def _iste(s, url, a, b, zaman):
        for _ in range(6):
            u = urlsplit(url); k = (u.scheme, u.netloc); c = s.bag.pop(k, None); eski = c is not None
            bas = {'User-Agent': 'Kurucu/2', 'Accept-Encoding': 'identity'}
            if b is not None: bas['Range'] = f'bytes={a}-{b - 1}'
            while True:
                try:
                    if c is None: c = (http.client.HTTPSConnection if u.scheme == 'https' else http.client.HTTPConnection)(u.netloc, timeout=zaman)
                    c.request('GET', u.path + ('?' + u.query if u.query else ''), headers=bas); r = c.getresponse(); break
                except ssl.SSLError: raise
                except (OSError, http.client.HTTPException) as e:
                    if c: c.close()
                    if not eski: raise AgHatasi(str(e))
                    c, eski = None, False      # beklerken kapanmis baglanti: bir kez yenisiyle
            if r.status in (301, 302, 303, 307, 308):
                r.read(); s.bag[k] = c; url = urljoin(url, r.getheader('Location') or '')
                if not (url.startswith('https://') or s.yerel): raise AgHatasi('yonlendirme')
                continue
            if r.status not in (200, 206): r.read(65536); c.close(); raise AgHatasi(f'HTTP {r.status}')
            return url, k, c, r
        raise AgHatasi('yonlendirme')

    def cek(s, url, a, b, zaman=30):
        """bayt parcalari verir; [a, b) tamamlanmazsa AgHatasi. b=None: hepsi"""
        if s.curl: yield from s._curl(url, a, b, zaman); return
        try: son, k, c, r = s._iste(s.yon.get(url, url), a, b, zaman)
        except ssl.SSLError:
            s.curl = True; yield from s._curl(url, a, b, zaman); return
        except AgHatasi: s.yon.pop(url, None); raise
        if b is not None and r.status != 206: c.close(); raise AralikYok()
        n, bek = 0, r.length if b is None else b - a      # r.length: sunucunun soyledigi boy
        try:
            while b is None or n < b - a:
                d = r.read(AG_BLOK if b is None else min(AG_BLOK, b - a - n))
                if not d: break
                n += len(d); s.inen += len(d); yield d
        except (OSError, http.client.HTTPException) as e: s.yon.pop(url, None); c.close(); raise AgHatasi(str(e))
        except GeneratorExit: c.close(); raise
        if bek is not None and n < bek: s.yon.pop(url, None); c.close(); raise AgHatasi('kesildi')
        r.read(); s.yon[url] = son; s.bag[k] = c

    def _curl(s, url, a, b, zaman):
        k = ['curl', '-sSfL', '--connect-timeout', str(min(20, zaman)), '--speed-limit', '1', '--speed-time', '60', '-A', 'Kurucu/2'] + (['-r', f'{a}-{b - 1}'] if b is not None else []) + ['--', url]
        try: p = subprocess.Popen(k, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        except OSError as e: raise Hata(S('curl bulunamadı.', 'curl was not found.')) from e
        n = 0
        try:
            while b is None or n < b - a:
                d = p.stdout.read(AG_BLOK if b is None else min(AG_BLOK, b - a - n))
                if not d: break
                n += len(d); s.inen += len(d); yield d
        finally:
            p.stdout.close()
            if b is not None: p.kill()
            p.wait()
        if (b is None and p.returncode) or (b is not None and n < b - a): raise AgHatasi(f'curl {p.returncode}')


# ================================================================ Godot paketi: yalniz degisen kisim (Fark.cs'in esi)
def bas_boyu(b):
    if len(b) < 32 or b[:4] != b'GDPC' or struct.unpack_from('<I', b, 4)[0] != 2 or struct.unpack_from('<I', b, 20)[0] & 1: return 0
    t, = struct.unpack_from('<q', b, 24); return t if 100 < t < EN_COK_BAS else 0


def dizin(b, boy):
    """[(yer, boy, md5)] yere gore sirali; tanimiyorsa None"""
    taban = bas_boyu(b)
    if taban != len(b): return None
    l, k = [], 100
    try:
        for _ in range(struct.unpack_from('<I', b, 96)[0]):
            ad, = struct.unpack_from('<I', b, k); k += 4 + ad; y, n, m = struct.unpack_from('<qq16s', b, k); k += 36; y += taban
            if ad > 65536 or k > len(b) or n < 0 or y < taban or y + n > boy: return None
            if n: l.append((y, n, m))
    except struct.error: return None
    l.sort(); return None if any(p[0] + p[1] > q[0] for p, q in zip(l, l[1:])) else l


BAS, SIFIR, KOPYA, INDIR = range(4)
class Fark:
    """dilim = [tur, yer, son, eski yer]; dilimler yeni paketi bastan sona orter"""
    def __init__(s, eski_yol, bas, boy):
        s.bas, s.girdiler = bas, dizin(bas, boy); s.ayni_bas = False; s.dilimler = None
        with open(eski_yol, 'rb') as e:
            t = bas_boyu(e.read(32)); e.seek(0, 2); eb = e.tell(); e.seek(0); eskibas = e.read(t) if t else b''
        el = dizin(eskibas, eb) if t else None
        if s.girdiler is None or el is None: return
        s.ayni_bas = eb == boy and eskibas == bas; var = {(m, n): y for y, n, m in el}; h, k = [[BAS, 0, len(bas), 0]], len(bas)
        for y, n, m in s.girdiler + [(boy, 0, b'')]:
            if y > k: h.append([SIFIR if y - k < 64 else INDIR, k, y, 0])
            if n: e = var.get((m, n)); h.append([INDIR if e is None else KOPYA, y, y + n, e or 0])
            k = y + n
        c, son = [], None
        for d in h:      # Indir .. (en cok 256 KB baska sey) .. Indir -> tek istek
            if d[0] == INDIR and son is not None and d[1] - c[son][2] <= BITISTIR: c[son][2] = d[2]; del c[son + 1:]; continue
            c.append(d)
            if d[0] == INDIR: son = len(c) - 1
        z = []
        for i, d in enumerate(c):      # eski pakette de art arda duranlar -> tek buyuk Kopya
            o = z[-1] if z else None
            if o and o[0] == KOPYA:
                q = c[i + 1] if d[0] == SIFIR and i + 1 < len(c) else d
                if q[0] == KOPYA and q[3] - q[1] == o[3] - o[1]: o[2] = d[2]; continue
            z.append(d)
        s.dilimler = z; s.inecek = sum(d[2] - d[1] for d in z if d[0] == INDIR)

    def bul(s, yer):
        a, b = 0, len(s.dilimler) - 1
        while a < b:
            o = (a + b) // 2
            if s.dilimler[o][2] <= yer: a = o + 1
            else: b = o
        return a

    def bozuklar(s, f, yer, son):
        """yazilmis [yer, son) icinde md5'i tutmayan iceriklerin araliklari; dizin ve bosluklar yerinde duzeltilir"""
        c, on = [], len(s.bas)
        if yer < on: f.seek(yer); f.write(s.bas[yer:son])
        for y, n, m in s.girdiler:
            if y - on in range(1, 64) and on >= yer and y <= son: f.seek(on); f.write(bytes(y - on))
            on = y + n
            if y >= son or on <= yer: continue
            a, b = max(yer, y), min(son, on)
            if (a, b) == (y, on):
                h, k = hashlib.md5(), n; f.seek(a)
                while k:
                    d = f.read(min(k, BLOK))
                    if not d: break
                    h.update(d); k -= len(d)
                if h.digest() == m: continue
            if c and a - c[-1][1] <= BITISTIR: c[-1][1] = b
            else: c.append([a, b])
        return c


# ================================================================ kurulum
class Kurulum:
    def __init__(s, klasor, kaynak=KAYNAK, platform='linux', bos=None):
        s.klasor, s.kaynak, s.platform, s.bos = klasor, kaynak, platform, bos; s.yerel = kaynak.startswith('http://127.0.0.1:'); s.ag = Ag(s.yerel); s.iptal = False; s.vazgecme = False; s.bildir = lambda n, t, ne: None
    kayit = property(lambda s: os.path.join(s.klasor, 'Contents/Resources' if s.platform == 'mac' else '', 'kurulu.txt'))
    def satir(s):
        try:
            with open(s.kayit, encoding='utf8') as f: return f.read().split('\n')
        except OSError: return []
    def yol(s, d, ek=''): return os.path.join(s.klasor, d.get('yer', ''), d['ad'] + ek)
    def calisan(s):
        l = s.satir(); y = os.path.join(s.klasor, *l[1].split('/')) if len(l) > 1 and l[1] else ''; return y if y and os.path.isfile(y) else None

    def oku(s, zaman):
        try: b = json.loads(b''.join(s.ag.cek(s.kaynak + f'?t={time.time_ns()}', 0, None, zaman)).decode('utf8'))
        except ValueError as e: raise Hata(S('Sürüm listesi okunamadı.', 'Could not read the version list.')) from e
        try:
            p = (b.get('platformlar') or {}).get(s.platform)
            if not p or not p.get('dosyalar'): raise Hata(S('Bu sürümün bu bilgisayar için paketi yok.', 'This version has no package for this computer.'))
            tam = set()
            for d in p['dosyalar'] + ([p['kurucu']] if p.get('kurucu') else []):
                y = d.get('yer', '')
                if not d['ad'] or d['ad'] != os.path.basename(d['ad']) or d['ad'].startswith('.') or '\\' in d['ad'] or not all(c and c.strip('.') for c in y.split('/') if y) or '\\' in y or ':' in y + d['ad']: raise ValueError('ad')
                for q in d['parcalar']:
                    if not (q['url'].startswith(IZINLI) or s.yerel and q['url'].startswith('http://127.0.0.1:')): raise ValueError('adres')
                    if not (isinstance(q['boy'], int) and q['boy'] > 0 and len(q['sha256']) == 64): raise ValueError('parca')
                if sum(q['boy'] for q in d['parcalar']) != d['boy']: raise ValueError('boy')
                tam.add((y + '/' if y else '') + d['ad'])
            if p['calistir'] not in tam or not str(b['surum']) or '\n' in str(b['surum']): raise ValueError('calistir')
        except (KeyError, TypeError, AttributeError, ValueError) as e: raise Hata(S('Sürüm listesi bozuk: ', 'The version list is broken: ') + str(e)) from e
        return {'surum': str(b['surum']), 'calistir': p['calistir'], 'dosyalar': p['dosyalar'], 'kurucu': p.get('kurucu')}

    def guncel(s, b): l = s.satir(); return l[:2] == [b['surum'], b['calistir']] and s.calisan() is not None

    def dur(s):
        if s.iptal: raise Durdu()

    def ozet(s, f, yer, boy, ilerle=None):
        h = hashlib.sha256(); f.seek(yer)
        while boy:
            s.dur(); d = f.read(min(boy, BLOK))
            if not d: return ''
            h.update(d); boy -= len(d)
            if ilerle: ilerle(len(d))
        return h.hexdigest()

    def ayni(s, y, d):
        try:
            with open(y + '.asil') as f: return f.read() == ' '.join(p['sha256'].lower() for p in d['parcalar'])      # macOS'ta yerel imzalanmis dosya
        except OSError: pass
        with open(y, 'rb') as f:
            if f.seek(0, 2) != d['boy']: return False
            k = 0
            for p in d['parcalar']:
                if s.ozet(f, k, p['boy']) != p['sha256'].lower(): return False
                k += p['boy']
        return True

    def dene(s, isi, surer, n, top):
        """ag isi: koparsa bekleyip yeniden dener; ilerleme oldukca vazgecmez"""
        deneme = 0
        while True:
            once = surer()
            try: return isi()
            except AgHatasi:
                if surer() != once: deneme = 0
                deneme += 1
                if deneme > 8 and not s.vazgecme: raise Hata(S('Sunucuya ulaşılamıyor. İnternetini denetle; yeniden açınca kaldığı yerden sürer.', 'Cannot reach the server. Check your connection; it will resume where it left off.'))
                for _ in range(min(30, 2 * deneme) * (1 if s.yerel else 10)): s.dur(); s.bildir(n + surer(), top, S('Bağlantı koptu, yeniden deneniyor', 'Connection lost, retrying')); time.sleep(.1)

    def planla(s, y, d, top):
        with open(y, 'rb') as f:
            if f.read(4) != b'GDPC' or d['boy'] < 4096: return None
        m = bytearray()
        def al(son):
            while len(m) < son:
                k = 0
                for p in d['parcalar']:
                    if len(m) < k + p['boy']:
                        for t in s.ag.cek(p['url'], len(m) - k, min(son - k, p['boy'])): s.dur(); m.extend(t); s.bildir(0, top, S('Değişenler belirleniyor', 'Finding what changed'))
                        break
                    k += p['boy']
        try:
            s.dene(lambda: al(32), lambda: len(m), 0, top); bas = bas_boyu(m)
            if not bas or bas > d['boy']: return None
            s.dene(lambda: al(bas), lambda: len(m), 0, top); pl = Fark(y, bytes(m), d['boy']); return pl if pl.dilimler else None
        except (AralikYok, OSError): return None

    def kur(s, b):
        os.makedirs(os.path.dirname(s.kayit) or s.klasor, exist_ok=True); top = sum(d['boy'] for d in b['dosyalar']); plan, gerek, inecek, isler = {}, 0, 0, []
        for i, d in enumerate(b['dosyalar']):
            y, yarim = s.yol(d), os.path.exists(s.yol(d, '.indir')); os.makedirs(os.path.dirname(y), exist_ok=True); pl = None
            if os.path.isfile(y):
                pl = s.planla(y, d, top)
                if not yarim and (pl is None or pl.ayni_bas) and s.ayni(y, d): top -= d['boy']; continue
            plan[i] = pl; isler.append((i, d)); inecek += pl.inecek if pl else d['boy']; gerek += d['boy'] - (min(d['boy'], os.path.getsize(s.yol(d, '.indir'))) if yarim else 0)
        top = max(1, top); fark = any(plan.values())
        ne = S('Güncelleniyor', 'Updating') + (S(f' (yalnız değişen {max(1, inecek // 10**6)} MB iner)', f' (only the changed {max(1, inecek // 10**6)} MB)') if fark else '')
        bos = s.bos if s.bos is not None else shutil.disk_usage(s.klasor).free
        if bos < gerek + (0 if s.yerel else 300_000_000): raise Hata(S('Diskte yeterli yer yok. Gereken boş yer: ', 'Not enough disk space. Free space needed: ') + f'{gerek / 1e9 + .3:.1f} GB')
        bit = 0
        for i, d in isler:
            pl = plan[i]; ara = s.yol(d, '.indir'); open(ara, 'ab').close(); eski = open(s.yol(d), 'rb', 0) if pl else None
            try:
                with open(ara, 'r+b') as f:
                    if f.seek(0, 2) > d['boy']: f.truncate(0)
                    yer = 0
                    for p in d['parcalar']:
                        s._parca(f, eski, pl, yer, p, bit, top, ne)
                        if pl and s._aralik_yok: pl = None
                        yer += p['boy']; bit += p['boy']
                    f.flush(); os.fsync(f.fileno())
            finally:
                if eski: eski.close()
        if s.acik_mi(): raise Hata(S('Oyun açık. Kapatıp yeniden dene.', 'The game is running. Close it and try again.'))
        s._yerine_koy(b, [d for _, d in isler])

    _aralik_yok = False
    def _parca(s, f, eski, pl, yer, p, bas, top, ne):
        son, planli, onarildi, deneme = yer + p['boy'], pl is not None, False, 0; boyu = lambda: f.seek(0, 2)
        while True:
            if boyu() < son:
                try: s.dene((lambda: s._doldur(f, eski, pl, yer, p, bas, top, ne)) if planli else (lambda: s._indir(f, yer, p, bas, top)), lambda: max(0, boyu() - yer), bas, top)
                except AralikYok:
                    planli, s._aralik_yok = False, True; f.truncate(yer); continue
            n = [bas]
            def ilerle(k): n[0] += k; s.bildir(bas + p['boy'] if planli else n[0], top, ne if planli else S('Denetleniyor', 'Checking'))
            if s.ozet(f, yer, p['boy'], ilerle) == p['sha256'].lower(): return
            if planli and not onarildi:      # yerel kopya bozuksa yalniz tutmayan icerikler iner
                onarildi, sayi = True, [0]
                def onar():
                    for a, b in pl.bozuklar(f, yer, son):
                        f.seek(a)
                        for t in s.ag.cek(p['url'], a - yer, b - yer): s.dur(); f.write(t); sayi[0] += len(t); s.bildir(bas + p['boy'], top, ne)
                try: s.dene(onar, lambda: sayi[0], bas, top); continue
                except AralikYok: s._aralik_yok = True
            planli = False; f.truncate(yer); deneme += 1
            if deneme > 3: raise Hata(S('İnen dosya bozuk çıktı. Biraz sonra yeniden dene.', 'The download is corrupted. Please try again later.'))

    def _indir(s, f, yer, p, bas, top):
        n = f.seek(0, 2) - yer
        try:
            for t in s.ag.cek(p['url'], n, p['boy'] if n else None): s.dur(); t = t[:p['boy'] - n]; f.write(t); n += len(t); s.bildir(bas + n, top, S('İndiriliyor', 'Downloading'))
        except AralikYok: f.truncate(yer); raise AgHatasi('aralik')      # sunucu ortadan veremiyorsa parca bastan
        if n < p['boy']: raise AgHatasi('kesildi')

    def _doldur(s, f, eski, pl, yer, p, bas, top, ne):
        """dosyanin sonundan parcanin sonuna dek plana gore yazar (dosyanin boyu = nereye gelindigi)"""
        k, son = f.seek(0, 2), yer + p['boy']; i = pl.bul(k)
        while k < son:
            tur, dy, ds, ey = pl.dilimler[i]; i += 1; ds = min(ds, son)
            if tur == BAS: f.write(pl.bas[k:ds]); k = ds
            elif tur == SIFIR: f.write(bytes(ds - k)); k = ds
            elif tur == INDIR:
                for t in s.ag.cek(p['url'], k - yer, ds - yer): s.dur(); f.write(t); k += len(t); s.bildir(bas + k - yer, top, ne)
            else:
                while k < ds:
                    s.dur(); iste = min(BLOK, ds - k)
                    try: eski.seek(ey + k - dy); t = eski.read(iste)
                    except OSError: t = b''
                    f.write(t or bytes(iste)); k += len(t) or iste; s.bildir(bas + k - yer, top, ne)      # okunamayan yer: onarimda iner

    def acik_mi(s):
        c = s.calisan()
        if not c: return False
        if os.path.isdir('/proc/self') and sys.platform.startswith('linux'):
            for p in os.listdir('/proc'):
                try:
                    if p.isdigit() and os.path.samefile(f'/proc/{p}/exe', c): return True
                except OSError: pass
            return False
        try: return sys.platform == 'darwin' and subprocess.run(['pgrep', '-f', c], stdout=subprocess.DEVNULL).returncode == 0
        except OSError: return False

    def _yerine_koy(s, b, isler):
        onceki, calis = s.satir(), s.calisan(); tasinan = []
        if os.path.exists(s.kayit): os.remove(s.kayit)
        try:
            for d in isler:
                y = s.yol(d)
                if os.path.exists(y): os.replace(y, y + '.eski')
                tasinan.append(y); os.replace(y + '.indir', y)
                if (d.get('yer', '') + '/' + d['ad']).lstrip('/') == b['calistir'] and s.platform == 'mac' and sys.platform == 'darwin': s._imzala(y, d)
                calisir = (d.get('yer', '') + '/' + d['ad']).lstrip('/') == b['calistir']
                try: os.chmod(y, 0o755 if calisir else 0o644)
                except OSError:      # izin tutmayan disk (exFAT): zaten calisabiliyorsa sorun yok
                    if calisir and not os.access(y, os.X_OK): raise
        except OSError:
            for y in tasinan:
                if os.path.exists(y + '.eski'):
                    if os.path.isfile(y): os.replace(y, y + '.indir')
                    os.replace(y + '.eski', y)
            if calis: s._yaz(s.kayit, '0\n' + onceki[1])
            raise
        s._yaz(s.kayit, b['surum'] + '\n' + b['calistir'] + '\n' + '\n'.join((d.get('yer', '') + '/' + d['ad']).lstrip('/') for d in b['dosyalar']))
        for y in tasinan:
            try: os.remove(y + '.eski')
            except OSError: pass

    @staticmethod
    def _imzala(y, d):
        """Apple Silicon imzasiz ikili calistirmaz; paketin disinda yerel (kimliksiz) imza atilir"""
        g = y + '.imza'; sus = {'stdout': subprocess.DEVNULL, 'stderr': subprocess.DEVNULL}
        if os.path.exists(y + '.asil'): os.remove(y + '.asil')
        shutil.copyfile(y, g); os.chmod(g, 0o755)
        if subprocess.run(['codesign', '--verify', g], **sus).returncode and subprocess.run(['codesign', '--force', '--sign', '-', g], **sus).returncode == 0: os.replace(g, y); Kurulum._yaz(y + '.asil', ' '.join(p['sha256'].lower() for p in d['parcalar']))
        else: os.remove(g)

    @staticmethod
    def _yaz(y, m, kip=0o644):
        os.makedirs(os.path.dirname(y), exist_ok=True)
        with open(y + '.gecici', 'w', encoding='utf8', newline='\n') as f: f.write(m)
        os.chmod(y + '.gecici', kip); os.replace(y + '.gecici', y)


# ================================================================ kurulum yeri, kisayol, kaldirma
def veri(): return os.environ.get('XDG_DATA_HOME') or os.path.join(os.path.expanduser('~'), '.local', 'share')
def masaustu():
    try:
        y = subprocess.run(['xdg-user-dir', 'DESKTOP'], capture_output=True, text=True).stdout.strip()
        if y and os.path.isdir(y) and os.path.realpath(y) != os.path.realpath(os.path.expanduser('~')): return y
    except OSError: pass
    y = os.path.join(os.path.expanduser('~'), 'Desktop'); return y if os.path.isdir(y) else None

def adaylar(platform):
    if platform == 'mac': return [os.path.join(os.path.expanduser('~'), 'Applications', AD + '.app')]
    c = [os.path.join(veri(), KLASOR)]
    for k in ('/run/media', '/media', '/mnt'):      # Steam Deck'in SD karti ve takili diskler
        for d, alt, _ in os.walk(k):
            if d.count('/') - k.count('/') >= 2: alt[:] = []; continue
            for a in alt:
                y = os.path.join(d, a)
                if os.path.ismount(y) and os.access(y, os.W_OK) and not os.statvfs(y).f_flag & 8: c.append(os.path.join(y, 'Oyunlar', KLASOR))      # 8: noexec
    return c

def bul(platform, kaynak):
    l = adaylar(platform)
    for k in l:
        if Kurulum(k, kaynak, platform).satir(): return k
    for k in l:
        if os.path.isdir(k) and any(x.endswith(('.indir', '.eski')) for _, _, ds in os.walk(k) for x in ds): return k
    return None

def yer_sec(platform, gerek):
    en, iyi = -1, None
    for i, k in enumerate(adaylar(platform)):
        y = k
        while not os.path.isdir(y): y = os.path.dirname(y)
        b = shutil.disk_usage(y).free
        if i == 0 and b > gerek + 2_000_000_000: return k
        if b > en: en, iyi = b, k
    return iyi

def desktop(ad, calistir, ikon, ek=''): return f'[Desktop Entry]\nType=Application\nName={ad}\nExec={calistir}\nIcon={ikon}\nTerminal=false\nCategories=Game;\nStartupNotify=true\n{ek}'
def alinti(y): return '"' + ''.join('\\' + c if c in '"`$\\' else c for c in y).replace('%', '%%') + '"'
def girisler(): return [os.path.join(veri(), 'applications', KIMLIK + '.desktop')] + ([os.path.join(masaustu(), KIMLIK + '.desktop')] if masaustu() else [])

def kisayol(k):
    """kurucuyu kurulum klasorune koyar, uygulama menusune ve masaustune giris yazar"""
    kendi = os.path.join(k.klasor, 'kur.py'); ben = os.path.realpath(__file__)
    if ben != os.path.realpath(kendi): shutil.copyfile(ben, kendi + '.yeni'); os.replace(kendi + '.yeni', kendi)
    Kurulum._yaz(os.path.join(k.klasor, 'baslat.sh'), '#!/usr/bin/env bash\ncd "$(dirname "$(readlink -f "$0")")" && exec python3 ./kur.py --baslat --klasor "$PWD" "$@"\n', 0o755)
    ikon = os.path.join(k.klasor, 'simge.png')
    if IKON:
        import base64
        with open(ikon, 'wb') as f: f.write(base64.b64decode(IKON))
    bas = alinti(os.path.join(k.klasor, 'baslat.sh')); m = desktop(AD, bas, ikon, f'Path={k.klasor}\nActions=Kaldir;\n\n[Desktop Action Kaldir]\nName=Uninstall\nName[tr]=Kaldır\nExec={bas} --kaldir\n')
    for y in girisler(): Kurulum._yaz(y, m, 0o755)
    try: subprocess.run(['update-desktop-database', os.path.join(veri(), 'applications')], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError: pass

def kaldir(k):
    """yalniz kurucunun koydugu dosyalar silinir; kayitlar baska yerdedir"""
    if k.acik_mi(): raise Hata(S('Oyun açık. Kapatıp yeniden dene.', 'The game is running. Close it and try again.'))
    ad = [x for x in k.satir()[1:] if x and '..' not in x] or [KLASOR + '.x86_64', KLASOR + '.pck']; kl = {''}
    for a in dict.fromkeys(ad + ['kur.py', 'baslat.sh', 'simge.png', '.kilit', os.path.relpath(k.kayit, k.klasor)]):
        kl.add(os.path.dirname(a))
        for ek in ('', '.indir', '.eski', '.yeni', '.gecici', '.asil', '.imza'):
            if os.path.isfile(os.path.join(k.klasor, a + ek)): os.remove(os.path.join(k.klasor, a + ek))
    if k.platform != 'mac':
        for y in girisler():
            if os.path.isfile(y): os.remove(y)
    for y in sorted({p for y in kl for p in (y, os.path.dirname(y), '')}, key=len, reverse=True):      # bos kalan klasorler; oyuncunun koydugu dosya varsa klasor durur
        try: os.rmdir(os.path.join(k.klasor, y))
        except OSError: pass


# ================================================================ gorunum: uc birim, zenity ya da hic
class Uc:
    def __init__(s): s.en = 0
    def yaz(s, m): print('\r' + m.ljust(s.en), flush=True); s.en = 0
    def goster(s, n, t, ne, hiz):
        m = f'  [{"#" * int(28 * n / t):<28}] {n / 1e9:.2f} / {t / 1e9:.2f} GB  {hiz}  {ne}'; en = shutil.get_terminal_size((100, 24)).columns - 1; m = m[:en]; print('\r' + m.ljust(s.en), end='', flush=True); s.en = len(m)
    def bitti(s): return False
    def kapat(s): s.yaz('') if s.en else None
    def hata(s, m): s.yaz(''); print(m)
class Zenity:
    def __init__(s): s.p, s.kurulu = None, False
    def yaz(s, m): pass
    def goster(s, n, t, ne, hiz):
        if not s.p: s.p = subprocess.Popen(['zenity', '--progress', '--title', AD, '--text', ne, '--percentage=0', '--width=480', '--auto-close', '--cancel-label', S('Şimdi oyna', 'Play now') if s.kurulu else S('Durdur', 'Stop')], stdin=subprocess.PIPE, text=True, encoding='utf8')
        try: s.p.stdin.write(f'{min(99, int(100 * n / t))}\n# {ne}\\n{n / 1e9:.2f} / {t / 1e9:.2f} GB   {hiz}\n'); s.p.stdin.flush()
        except OSError: pass
    def bitti(s): return s.p is not None and s.p.poll() is not None
    def kapat(s):
        if s.p and s.p.poll() is None: s.p.terminate()
        try: s.p and s.p.stdin.close()
        except OSError: pass      # oyuncu pencereyi kapatmis
        s.p = None
    def hata(s, m): s.kapat(); subprocess.run(['zenity', '--error', '--title', AD, '--width=420', '--no-markup', '--text', m])
class Yok:
    def yaz(s, m): pass
    def goster(s, *a): pass
    def bitti(s): return False
    def kapat(s): pass
    def hata(s, m): print(m, file=sys.stderr)

def gorunum(sessiz):
    if sessiz: return Yok()
    if sys.stdout is not None and sys.stdout.isatty(): return Uc()
    return Zenity() if shutil.which('zenity') and (os.environ.get('DISPLAY') or os.environ.get('WAYLAND_DISPLAY')) else Yok()

def kendini_yenile(k, b):
    """bildirimde daha yeni kur.py varsa kurulum klasorundekinin yerine konur (sonraki acilista o calisir); olmazsa sessizce gecilir"""
    d, y = b.get('kurucu'), os.path.join(k.klasor, 'kur.py')
    if not d or not os.path.isfile(y): return
    try:
        if k.ayni(y, d): return
        with open(y + '.yeni', 'wb') as f:
            for p in d['parcalar']:
                for t in k.ag.cek(p['url'], 0, None): f.write(t)
        if k.ayni(y + '.yeni', d): os.replace(y + '.yeni', y)
        else: os.remove(y + '.yeni')
    except (OSError, AgHatasi, Durdu): pass

def ucta_ac(a):
    """pencere araci (zenity) yoksa guncelleme bir uc birim penceresinde gorunur"""
    if 'KUR_UC' in os.environ or not (os.environ.get('DISPLAY') or os.environ.get('WAYLAND_DISPLAY')): return False
    for t in (['konsole', '-e'], ['gnome-terminal', '--wait', '--'], ['xfce4-terminal', '-x'], ['xterm', '-e']):
        if shutil.which(t[0]): return subprocess.run([*t, sys.executable, os.path.abspath(__file__), *a, '--acma'], env={**os.environ, 'KUR_UC': '1'}).returncode == 0
    return False

def kurmaya_calis(k, b, g):
    """Kurar. True: bitti. False: oyuncu durdurdu (Simdi oyna / Ctrl+C)"""
    son, hiz, hb = [0.], [''], [None, 0.]
    def bildir(n, t, ne):
        z = time.monotonic()
        if z - son[0] < .25: return
        son[0] = z
        if hb[0] is None or n < hb[0]: hb[:] = [n, z]
        elif z - hb[1] > 1.5: h = (n - hb[0]) / (z - hb[1]); hb[:] = [n, z]; hiz[0] = f'{h / 1e6:.1f} MB/s, ' + S('yaklaşık ', 'about ') + f'{max(1, int((t - n) / h / 60))}' + S(' dk', ' min') if h > 1e4 else ''
        g.goster(n, t, ne, hiz[0])
        if g.bitti(): k.iptal = True
    k.bildir = bildir
    try: k.kur(b); return True
    except Durdu: return False
    finally: g.kapat()

def ac(k, yerine=False):
    c = k.calisan()
    if not c: raise Hata(S('Oyunun dosyası bulunamadı.', 'The game file was not found.'))
    if k.platform == 'mac': subprocess.Popen(['open', k.klasor]); return
    if yerine: os.chdir(k.klasor); os.execv(c, [c])      # Steam oyunun surecini izleyebilsin
    subprocess.Popen([c], cwd=k.klasor, start_new_session=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def main(a):
    def al(ad): return a[a.index(ad) + 1] if ad in a else None
    platform = al('--platform') or ('mac' if sys.platform == 'darwin' else 'linux'); kaynak = al('--kaynak') or KAYNAK; baslat = '--baslat' in a; acma = '--acma' in a
    if kaynak != KAYNAK and not kaynak.startswith('http://127.0.0.1:'): return 3
    g = gorunum('--sessiz' in a); klasor = al('--klasor') or bul(platform, kaynak); k = Kurulum(klasor or '', kaynak, platform, int(al('--bos')) if al('--bos') else None)
    if '--kaldir' in a:
        if not klasor or not os.path.isdir(klasor): g.hata(S('Kurulu oyun bulunamadı.', 'The game is not installed.')); return 1
        soru = AD + S(' kaldırılsın mı? Kayıtların silinmez.', ': uninstall? Your saves are kept.')
        if '--evet' not in a:
            if isinstance(g, Uc): evet = input(soru + S(' [e/H] ', ' [y/N] ')).strip().lower()[:1] in ('e', 'y')
            else: evet = isinstance(g, Zenity) and subprocess.run(['zenity', '--question', '--title', AD, '--no-markup', '--text', soru]).returncode == 0
            if not evet: return 0
        try: kaldir(k)
        except Hata as e: g.hata(str(e)); return 1
        g.yaz(S('Kaldırıldı.', 'Uninstalled.')); return 0
    kurulu = bool(klasor) and k.calisan() is not None; kilit = None
    try:
        g.yaz('' if baslat else AD + '\n' + S('Hazırlanıyor…', 'Getting ready…'))
        while True:
            try: b = k.oku(6 if kurulu else 20); break
            except AgHatasi:
                if kurulu: b = None; break
                if '--sessiz' in a: raise Hata(S('İnternet yok.', 'No internet.'))
                g.goster(0, 1, S('İnternet bekleniyor…', 'Waiting for the internet…'), '')
                if g.bitti(): return 1
                time.sleep(4)
        if b and not (kurulu and k.guncel(b)) and not (kurulu and k.acik_mi()):
            if not klasor: k.klasor = yer_sec(platform, sum(d['boy'] for d in b['dosyalar'])); g.yaz(S('Kurulum yeri: ', 'Installing to: ') + k.klasor)
            if isinstance(g, Yok) and '--sessiz' not in a and ucta_ac(a + ([] if '--klasor' in a else ['--klasor', k.klasor])):
                if not acma: ac(k, baslat)
                return 0
            os.makedirs(k.klasor, exist_ok=True); k.vazgecme = '--sessiz' not in a
            if platform != 'mac':
                try:
                    import fcntl; kilit = open(os.path.join(k.klasor, '.kilit'), 'w')
                    try: fcntl.flock(kilit, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    except OSError: raise Hata(S('Kurucu zaten açık.', 'The installer is already running.'))
                except ImportError: pass
            if isinstance(g, Zenity): g.kurulu = kurulu
            tamam = kurmaya_calis(k, b, g)
            if not tamam and not kurulu: g.yaz(S('Durduruldu. Yeniden açınca kaldığı yerden sürer.', 'Stopped. Run it again to resume.')); return 1
        if platform != 'mac' and k.calisan() and not (baslat and os.path.exists(girisler()[0])): kisayol(k)
        if platform != 'mac' and b: kendini_yenile(k, b)
        if not baslat: g.yaz(S('Hazır. Masaüstündeki ve uygulama menüsündeki "', 'Ready. Use the "') + AD + S('" ile açılır.', '" icon on the desktop or in the app menu.') if platform != 'mac' else S('Hazır: ', 'Ready: ') + k.klasor)
        if not baslat and os.path.exists('/usr/bin/steamos-add-to-steam'): g.yaz(S('Oyun kipinde görmek için masaüstündeki simgeye sağ tıkla: "Add to Steam".', 'To see it in Gaming Mode, right-click the desktop icon and choose "Add to Steam".'))
    except KeyboardInterrupt:
        g.kapat(); g.yaz(S('Durduruldu. Yeniden açınca kaldığı yerden sürer.', 'Stopped. Run it again to resume.')); return 1
    except (Hata, OSError) as e:
        g.kapat(); g.hata(S('Diskte yer kalmadı.', 'The disk is full.') if getattr(e, 'errno', 0) == 28 else str(e))
        if not (baslat and k.calisan()): return 1
    if kilit: kilit.close()
    if not acma: ac(k, baslat)
    return 0

if __name__ == '__main__': sys.exit(main(sys.argv[1:]))
