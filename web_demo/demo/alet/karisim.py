"""KARISIM: oyun sırasında çalınan seslerin dökümünden karışımı bilgisayarda yeniden kurar ve ölçer (kulak yerine geçmez; patlamayı ve bastırılan sözü bulur).
  python alet/karisim.py <kayit.txt> <tr|en> [cikti.wav]      kayıt: ?dokum=1 ile koşunun konsolu ("OLC SES an tür dosya düzey perde")
Yazar: tepe düzeyi (0 dBFS üstü = patlar), saniye saniye yüksek yerler, her sözün o andaki öbür seslere göre payı."""
import sys, os, re, subprocess
import numpy as np
import os; F = os.path.join(os.environ.get('LOCALAPPDATA', ''), 'Programs/Python/Python313/Lib/site-packages/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v7.1.exe')
H = 'C:/oyun/web/demo/' if 'web/is_' not in __file__.replace('\\', '/') else os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
HZ, ANA = 44100, -3.0
kayit, dil = sys.argv[1], sys.argv[2]
_ac = {}


def ac(y):
    if y not in _ac:
        b = subprocess.run([F, '-v', 'error', '-i', y, '-f', 'f32le', '-ac', '2', '-ar', str(HZ), '-'], capture_output=True).stdout
        _ac[y] = np.frombuffer(b, np.float32).reshape(-1, 2)
    return _ac[y]


def perdele(s, p):
    if abs(p - 1.0) < 0.003:
        return s
    x = np.arange(0, len(s) - 1, p)
    i = x.astype(int)
    f = (x - i)[:, None].astype(np.float32)
    return s[i] * (1 - f) + s[i + 1] * f


g = lambda db: 10 ** (db / 20)
ler = []
for l in open(kayit, encoding='utf-8', errors='replace'):
    m = re.search(r'OLC SES (\d+) (\S+) (\S+) (-?[\d.]+) ([\d.]+)', l)
    if m:
        ler.append((int(m[1]) / 1000, m[2], m[3], float(m[4]), float(m[5])))
t0 = ler[0][0]
son = ler[-1][0] - t0 + 12
N = int(son * HZ)
ef, mz, sz, ot = (np.zeros((N, 2), np.float32) for _ in range(4))
kes = [(t - t0) for t, k, *_ in ler if k == 'sus'] + [1e9]


def ekle(k, s, t, son_t=1e9):
    i = int(t * HZ)
    n = min(len(s), N - i, int(max(0, son_t - t) * HZ))
    if n > 0:
        k[i:i + n] += s[:n]


muz = [(t - t0, ad, db, p) for t, k, ad, db, p in ler if k == 'muzik']
kis = [(t - t0, db, p) for t, k, ad, db, p in ler if k == 'kis']
sozler = []
for i, (t, k, ad, db, p) in enumerate(ler):
    t -= t0
    b = min(x for x in kes if x > t)
    if k == 'efekt':
        ekle(ef, perdele(ac(H + 'ses/efekt/' + ad), p) * g(db), t, b)
    elif k == 'ortam':
        s = ac(H + 'ses/efekt/' + ad)
        ekle(ot, np.tile(s, (int(son / (len(s) / HZ)) + 2, 1)) * g(db), t, b)
    elif k == 'soz':
        s = ac(H + f'ses/{dil}/{ad}.mp3')
        e = min([x[0] - t0 for x in ler[i + 1:] if x[1] in ('soz', 'soz_sus')] + [t + len(s) / HZ])
        ekle(sz, s * g(db), t, e)
        sozler.append((t, min(e, t + len(s) / HZ), ad))
for i, (t, ad, db, gec) in enumerate(muz):
    if ad == '-':
        continue
    b = muz[i + 1][0] if i + 1 < len(muz) else son
    b2 = min(b + 1.6, min(x for x in kes if x > t))
    s = ac(H + 'ses/muzik/' + ad)
    n = int((min(b2, son) - t) * HZ)
    if n <= 0:
        continue
    s = np.tile(s, (n // len(s) + 1, 1))[:n]
    x = np.arange(n) / HZ
    d = np.interp(x, [0, gec, max(gec, b - t), max(gec, b - t) + 1.6], [-40, db, db, -50])
    for kt, kdb, ksn in kis:
        d += np.interp(x + t, [kt, kt + .05, kt + .05 + ksn * .4, kt + .05 + ksn], [0, kdb, kdb, 0]) * (x + t >= kt)
    ekle(mz, s * g(d)[:, None].astype(np.float32), t)
hep = (ef + mz + sz + ot) * g(ANA)
db = lambda x: 20 * np.log10(max(1e-6, float(x)))
rms = lambda a: float(np.sqrt(np.mean(np.square(a)))) if len(a) else 0.0
print('SURE %.1f sn, efekt %d, soz %d' % (son, sum(l[1] == 'efekt' for l in ler), len(sozler)))
print('TEPE %.1f dBFS, 0 ustu ornek %d (%.3f sn)' % (db(np.abs(hep).max()), (np.abs(hep) > 1).any(1).sum(), (np.abs(hep) > 1).any(1).sum() / HZ))
for t in range(0, int(son)):
    a = hep[t * HZ:(t + 1) * HZ]
    if np.abs(a).max() > 1.0:
        c = ' '.join('%s(%+.0f)' % (l[2].replace('.ogg', ''), l[3]) for l in ler if l[1] == 'efekt' and t - 1.0 <= l[0] - t0 < t + 1 and l[3] > -8)
        print('  YUKSEK %3d sn tepe %+.1f dB, tasan %4.1f ms  %s' % (t, db(np.abs(a).max()), (np.abs(a) > 1).any(1).sum() / HZ * 1000, c))
print('GENEL sn sn ortalama (dB): ' + ' '.join('%d' % db(rms(hep[t * HZ:(t + 5) * HZ])) for t in range(0, int(son) - 5, 5)))
for t, e, ad in sozler:
    a, b = int(t * HZ), int(e * HZ)
    s, o = rms(sz[a:b]), rms((ef + mz + ot)[a:b])
    c = ' '.join(l[2].replace('.ogg', '') for l in ler if l[1] == 'efekt' and t <= l[0] - t0 < e and l[3] > -10)
    print('  SOZ %6.1f-%6.1f %-18s soz %5.1f, obur %5.1f, pay %+5.1f dB  %s' % (t, e, ad, db(s), db(o), db(s) - db(o), c))
if len(sys.argv) > 3:
    subprocess.run([F, '-v', 'error', '-y', '-f', 'f32le', '-ac', '2', '-ar', str(HZ), '-i', '-', sys.argv[3]], input=np.clip(hep, -1, 1).tobytes())
