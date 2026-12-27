# kurgu.py <liste.json> <cikti.mp4> : cekimleri keser, altyazi ve ust yaziyi basar, muzikle birlestirir.
# liste: [{"ad","bas","son","ses":1.0,"yaz":"ust yazi","alt":true,"hiz":1.0,"karart":0.2,"kart":"resim.png"}], bas/son = cekim penceresinin icindeki saniye
import json, os, re, subprocess, sys, tempfile
sys.path.insert(0, 'C:/oyun/fragman/arac')
import imageio_ffmpeg
FF = imageio_ffmpeg.get_ffmpeg_exe()
K = 'C:/oyun/fragman/kayit/'
FONT = 'C:/oyun/f2r/assets/fonts'
MUZ = 'C:/oyun/f2r/assets/audio/music/'
FPS = 30.0


def kaynak(ad):
    return K + ad + ('.avi' if os.path.exists(K + ad + '.avi') else '.mp4')


def oku(ad):
    a = b = None; soz = []; cur = None
    for l in open(K + ad + '.log', encoding='utf-8', errors='replace'):
        m = re.match(r'MONTAGE (in|out) seg=\d+ frame=(\d+)', l)
        if m:
            t = int(m[2]) / FPS
            if m[1] == 'in': a = t
            else:
                b = t
                if cur: cur['t1'] = t; soz.append(cur); cur = None
            continue
        m = re.match(r'MONTAGE line on frame=(\d+) key=(\S*) col=(\S+) spk=(.*?) text=(.*)$', l.rstrip('\n'))
        if m:
            if cur: cur['t1'] = int(m[1]) / FPS; soz.append(cur)
            cur = {'t0': int(m[1]) / FPS, 'key': m[2], 'col': m[3], 'spk': m[4].strip(), 'text': m[5].strip()}
            continue
        m = re.match(r'MONTAGE line off frame=(\d+)', l)
        if m and cur: cur['t1'] = int(m[1]) / FPS; soz.append(cur); cur = None
    return a, b, soz


def zaman(t):
    t = max(t, 0); return '%d:%02d:%05.2f' % (t // 3600, t % 3600 // 60, t % 60)


def renk(h):
    return '&H%s%s%s&' % (h[4:6], h[2:4], h[0:2])


def main():
    d = json.load(open(sys.argv[1], encoding='utf-8')); cikti = sys.argv[2]
    L = [p for p in d['planlar'] if p.get('kart') or (not p.get('bekle') and os.path.exists(K + p['ad'] + '.log') and 'MONTAGE done' in open(K + p['ad'] + '.log', encoding='utf-8', errors='replace').read())]; t = 0.0; ev = []; ins = []; fc = ''
    for i, p in enumerate(L):
        if p.get('kart'):
            sure = p['son']; ins += ['-loop', '1', '-t', '%.3f' % sure, '-i', p['kart']]
            fc += '[%d:v]fps=30,scale=2112:1188,zoompan=z=\'1.0+0.0006*on\':d=1:x=\'iw/2-(iw/zoom/2)\':y=\'ih/2-(ih/zoom/2)\':s=1920x1080:fps=30,setsar=1,format=yuv420p,setpts=PTS-STARTPTS' % i
            fc += ',fade=t=in:d=0.35,fade=t=out:st=%.2f:d=0.9[v%d];' % (sure - 0.9, i)
            fc += 'anullsrc=r=48000:cl=stereo,atrim=0:%.3f[a%d];' % (sure, i)
            p['_t'] = t; t += sure; continue
        a, b, soz = oku(p['ad']); bas = a + 0.034 + p.get('bas', 0); son = min(a + p['son'], b); sure = son - bas; hiz = p.get('hiz', 1.0)
        ins += ['-ss', '%.3f' % bas, '-t', '%.3f' % sure, '-i', kaynak(p['ad'])]
        ek = p.get('ek', '')
        fc += '[%d:v]fps=30,setpts=(PTS-STARTPTS)/%.3f,scale=1920:1080:flags=lanczos%s,setsar=1' % (i, hiz, (',' + ek) if ek else '')
        dur = sure / hiz
        if p.get('ac'): fc += ',fade=t=in:d=%.2f' % p['ac']
        if p.get('kapat'): fc += ',fade=t=out:st=%.3f:d=%.2f' % (dur - p['kapat'], p['kapat'])
        fc += ',format=yuv420p[v%d];' % i
        fc += '[%d:a]aresample=48000,asetpts=PTS-STARTPTS,atempo=%.3f,volume=%.2f,afade=t=in:d=0.05,afade=t=out:st=%.3f:d=0.08,apad=whole_dur=%.3f,atrim=0:%.3f[a%d];' % (
            i, hiz, p.get('ses', 1.0), max(dur - 0.08, 0), dur, dur, i)
        for s in soz:
            x0, x1 = max(s['t0'], bas), min(s['t1'], son)
            if x1 - x0 > 0.35 and p.get('alt', True) and s['key'] not in p.get('atla', []):
                g = t + (x0 - bas) / hiz; h = t + (x1 - bas) / hiz
                m = p.get('metin', {}).get(s['key'], s['text']).replace('\n', ' ')
                m = re.sub(r'\([^)]*\)\s*', '', m)
                ev.append('Dialogue: 0,%s,%s,Alt,,0,0,0,,{\\fs42\\c%s}%s{\\r}\\N%s' % (zaman(g), zaman(h), renk(s['col']), s['spk'], m))
        if p.get('yaz'):
            u = p.get('yaz_sn', 2.6)
            ev.append('Dialogue: 1,%s,%s,Ust,,0,0,0,,{\\an%d\\fad(180,220)}%s' % (zaman(t + p.get('yaz_t', 0.1)), zaman(min(t + p.get('yaz_t', 0.1) + u, t + dur)), p.get('yer', 7), p['yaz'].replace('|', '\\N')))
        p['_t'] = t; print('%5.2f  %-10s %.2f sn' % (t, p['ad'], dur)); t += dur
    print('toplam %.2f' % t)
    ass = tempfile.mktemp(suffix='.ass', dir='C:/oyun/fragman').replace('\\', '/')
    open(ass, 'w', encoding='utf-8').write('''[Script Info]
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
WrapStyle: 0
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Alt,Comfortaa,60,&H00FFFFFF,&H00FFFFFF,&H00101010,&H78000000,1,0,0,0,100,100,0,0,1,4,1.5,2,140,140,54,1
Style: Ust,Alfa Slab One,78,&H00C9E6F2,&H00FFFFFF,&H00101010,&H78000000,0,0,0,0,100,100,1,0,1,6,2,7,90,90,78,1
Style: Orta,Alfa Slab One,96,&H00C9E6F2,&H00FFFFFF,&H00101010,&H78000000,0,0,0,0,100,100,1,0,1,7,2,5,90,90,60,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
''' + '\n'.join(ev) + '\n')
    n = len(L)
    fc += ''.join('[v%d][a%d]' % (i, i) for i in range(n)) + 'concat=n=%d:v=1:a=1[cv][ca];' % n
    fc += "[cv]scale=in_color_matrix=bt601:out_color_matrix=bt709:out_range=tv,format=yuv420p,setparams=range=tv:color_primaries=bt709:color_trc=bt709:colorspace=bt709,subtitles='%s':fontsdir='%s'[vo];" % (ass.replace(':', '\\:'), FONT.replace(':', '\\:'))
    # muzik parcalari: {"dosya","bas"(muzik icinde),"t0","t1"(kurguda; "plan:n" = n. planin basi),"db"}
    ms = []
    def yer(v): return next(p for p in L if p.get('im') == v[5:])['_t'] if isinstance(v, str) and v.startswith('plan:') else (t if v == 'son' else float(v))
    for j, m in enumerate(d['muzik']):
        t0, t1 = yer(m['t0']), yer(m['t1']); ins += ['-ss', '%.3f' % m.get('bas', 0), '-t', '%.3f' % (t1 - t0 + 0.6), '-i', MUZ + m['dosya']]
        fc += '[%d:a]aresample=48000,asetpts=PTS-STARTPTS,volume=%.1fdB,afade=t=in:d=%.2f,afade=t=out:st=%.3f:d=%.2f,adelay=%d:all=1[m%d];' % (
            n + j, m.get('db', -9), m.get('gir', 0.3), max(t1 - t0 + 0.6 - m.get('cik', 0.6), 0), m.get('cik', 0.6), int(t0 * 1000), j)
        ms.append('[m%d]' % j)
    fc += ''.join(ms) + 'amix=inputs=%d:duration=longest:normalize=0[mus];' % len(ms)
    fc += '[ca]asplit=2[g1][g2];[mus][g1]sidechaincompress=threshold=0.05:ratio=5:attack=20:release=350[duck];'
    fc += '[g2][duck]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-15:TP=-1.5:LRA=11,aresample=48000[ao]'
    c = [FF, '-v', 'error', '-y'] + ins + ['-filter_complex', fc, '-map', '[vo]', '-map', '[ao]', '-t', '%.3f' % t, '-r', '30', '-c:v', 'libx264', '-preset', 'slower',
         '-crf', str(d.get('crf', 22)), '-maxrate', d.get('azami', '5M'), '-bufsize', '7M', '-pix_fmt', 'yuv420p', '-color_range', 'tv', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-profile:v', 'high', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', cikti]
    r = subprocess.run(c, capture_output=True, text=True, encoding='utf-8', errors='replace'); os.unlink(ass)
    if r.returncode: print(r.stderr[-2500:]); sys.exit('HATA')
    print('yazildi', cikti, round(os.path.getsize(cikti) / 1e6, 1), 'MB')


main()
