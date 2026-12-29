# al_yer_tutucu.py: oyundan yazı tipi, ses, metin ve yer tutucu modelleri demoya KOPYALAR (küçülterek); duman, gök ve ahşap dokusunu hesaplar.
# Yön tektir: oyundan web'e. Hedef C:/oyun/web/ ile başlamıyorsa durur. Oyunun dosyalarına yazmaz.
#   C:/oyun/pisir/env/Scripts/python.exe C:/oyun/web/demo/alet/al_yer_tutucu.py [hepsi|ses|metin|model|doku|portre]
import csv, io, json, os, re, shutil, struct, sys
import numpy as np
from PIL import Image, ImageFilter

KOK = 'C:/oyun/web/demo/'
H = 'C:/oyun/h44/assets/'
G = 'C:/oyun/f2r/assets/models/g/'
CSV = 'C:/oyun/f2/i18n/strings.csv'
TANIM = KOK + 'tanim/urbanin_topu.json'


def hedef(yol):
    y = os.path.abspath(KOK + yol).replace('\\', '/')
    if not y.lower().startswith('c:/oyun/web/'):
        sys.exit('DUR: hedef web dışında: ' + y)
    os.makedirs(os.path.dirname(y), exist_ok=True)
    return y


def kopya(kaynak, yol):
    shutil.copyfile(kaynak, hedef(yol))


def ice_doku(yol, boy=0, sik=2, mip=True, tekrar=False):
    # içe alma ayarı: sik 2 = DXT1/5 (ekran kartında küçük), 0 = sıkışmasız
    with open(hedef(yol + '.import'), 'w', encoding='utf-8') as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=%d\ncompress/high_quality=false\nmipmaps/generate=%s\nprocess/size_limit=%d\ndetect_3d/compress_to=0\n'
                % (sik, 'true' if mip else 'false', boy))


# ------------------------------------------------------------------ model
def glb(kaynak, yol, boy, klip=None, atma=()):
    """GLB'yi küçültür: resim boy piksele iner, klip listesinde olmayan hareketler ve atma listesindeki ağlar çıkar."""
    b = open(kaynak, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    bas = 20 + n + 8
    bv = j['bufferViews']
    if klip is not None:
        j['animations'] = [a for a in j.get('animations', []) if a.get('name') in klip]
    if not j.get('animations'):
        j.pop('animations', None)
    for nd in j['nodes']:
        if 'mesh' in nd and nd.get('name') in atma:
            nd.pop('mesh'), nd.pop('skin', None)
    # kullanılan ağlar
    kul = sorted({nd['mesh'] for nd in j['nodes'] if 'mesh' in nd})
    for nd in j['nodes']:
        if 'mesh' in nd:
            nd['mesh'] = kul.index(nd['mesh'])
    j['meshes'] = [j['meshes'][i] for i in kul]
    yeni, gor, harita = bytearray(), [], {}

    def gorunum(i):
        v = dict(bv[i])
        o = bas + v.get('byteOffset', 0)
        while len(yeni) % 4:
            yeni.append(0)
        v['byteOffset'] = len(yeni)
        yeni.extend(b[o:o + v['byteLength']])
        gor.append(v)
        return len(gor) - 1

    gh, eri = {}, []

    def al(i):
        if i not in harita:
            a = dict(j['accessors'][i])
            if 'bufferView' in a:
                k = a['bufferView']
                if k not in gh:
                    gh[k] = gorunum(k)
                a['bufferView'] = gh[k]
            if 'sparse' in a:      # seyrek hedefler (ağız biçimleri) kendi görünümlerini taşır
                a['sparse'] = json.loads(json.dumps(a['sparse']))
                for q in (a['sparse']['indices'], a['sparse']['values']):
                    if q['bufferView'] not in gh:
                        gh[q['bufferView']] = gorunum(q['bufferView'])
                    q['bufferView'] = gh[q['bufferView']]
            harita[i] = len(eri)
            eri.append(a)
        return harita[i]

    mal = set()
    for m in j['meshes']:
        for p in m['primitives']:
            p['attributes'] = {k: al(v) for k, v in p['attributes'].items() if k not in ('TANGENT', 'COLOR_0', 'TEXCOORD_1')}      # COLOR_0 oyunda bölge maskesidir, renk değil
            if 'indices' in p:
                p['indices'] = al(p['indices'])
            for t in p.get('targets', []):
                for k in t:
                    t[k] = al(t[k])
            if 'material' in p:
                mal.add(p['material'])
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s:
            s['inverseBindMatrices'] = al(s['inverseBindMatrices'])
    for a in j.get('animations', []):
        for s in a['samplers']:
            s['input'], s['output'] = al(s['input']), al(s['output'])
    for im in j.get('images', []):
        if 'bufferView' in im:
            v = bv[im['bufferView']]
            o = bas + v.get('byteOffset', 0)
            dis = [x for x in ('%s_%s.%s' % (kaynak[:-4], im.get('name'), u) for u in ('jpg', 'png')) if os.path.exists(x)]
            r = Image.open(dis[0] if dis else io.BytesIO(b[o:o + v['byteLength']])).convert('RGB')      # oyun yandaki resmi kullanır; GLB'nin içindeki eski kalmış olabilir
            if max(r.size) > boy:
                r = r.resize((boy * r.size[0] // max(r.size), boy * r.size[1] // max(r.size)), Image.LANCZOS)
            # resim GLB'nin dışında, adı belli bir dosya: içe alma ayarı (DXT) elle yazılır, Godot ayrıca resim çıkarmaz
            n = sum('uri' in x for x in j['images'])
            rad = yol[:-4] + ('_%d' % n if n else '') + '.jpg'
            r.save(hedef(rad), 'JPEG', quality=90)
            ice_doku(rad)
            im.clear()
            im['uri'] = os.path.basename(rad)
    j['accessors'], j['bufferViews'] = eri, gor
    while len(yeni) % 4:
        yeni.append(0)
    j['buffers'] = [{'byteLength': len(yeni)}]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    with open(hedef(yol), 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(yeni)))
        f.write(struct.pack('<II', len(js), 0x4E4F534A) + js)
        f.write(struct.pack('<II', len(yeni), 0x004E4942) + bytes(yeni))
    print('%-28s %5d KB -> %5d KB' % (yol, len(b) // 1024, os.path.getsize(hedef(yol)) // 1024))


MODEL = {      # ad: (kaynak, doku boyu)
    'namlu': ('esya/esya_bombard_namlu', 1024), 'kizak': ('esya/esya_bombard_kizak', 512),
    'gulle_yigini': ('mekan2/gulle_yigini2', 512), 'gulle': ('esya/esya_gulle', 256),
    'barut_torbasi': ('esya/esya_barut_torbasi', 512), 'barut_fici': ('esya/esya_barut_fici', 512),
    'tapa_sepeti': ('esya/esya_tapa_sepeti', 512), 'tokmak': ('esya/esya_fr_tokmak', 256),
    'testi': ('esya/esya_toprak_comlek', 512), 'sepet_siper': ('ordugah/ordugah_sepet_siper', 512),
    'kule_ic8': ('mekan2/sur_ic_kule_sekiz4k', 512), 'kule_ic4': ('mekan2/sur_ic_kule_kare3k', 512),
    'kule_dis': ('mekan2/sur_dis_kule3', 512), 'cadir': ('ordugah/ordugah_cadir_azap', 256),
    'cadir_buyuk': ('ordugah/ordugah_cadir_buyuk', 256), 'sancak': ('mekan2/sancak2', 256),
}
KISI = {
    'urban': ('kadro/urban', 1024, ['idle', 'look_around', 'walk', 'standing_relax', 'lift_heavy'], ()),
    'yamak1': ('kadro/hamal2', 512, ['idle', 'look_around', 'walk', 'shovel', 'lift_heavy'], ()),
    'yamak2': ('kadro/azap3a', 512, ['idle', 'look_around', 'walk', 'run'], ()),
    'yeniceri': ('kadro/asker_yeniceri_kirmizi', 512, ['idle', 'look_around', 'walk', 'cheer', 'fold_arms'], ()),
}


def modeller():
    for ad, (k, boy) in MODEL.items():
        glb(G + k + '.glb', 'esya/%s.glb' % ad, boy)
    for ad, (k, boy, kl, at) in KISI.items():
        glb(G + k + '.glb', 'kisi/%s.glb' % ad, boy, kl, at)
    glb(G + 'kol/iskeletli/kol_tolga.glb', 'kisi/kol_tolga.glb', 512, [])


# ------------------------------------------------------------------ ses
SES = {      # demodaki ad: oyundaki dosyalar
    'top': ['top_1', 'top_2', 'top_3'], 'top_uzak': ['top_uzak_1', 'top_uzak_2'], 'gumbur': ['gumbur_1', 'gumbur_2'],
    'harbi': ['harbi_1', 'harbi_2', 'harbi_3'], 'agir_otur': ['agir_otur_1', 'agir_otur_2'],
    'gulle_duvar': ['gulle_duvar_1', 'gulle_duvar_2'], 'gulle_yer': ['gulle_yer_1', 'gulle_yer_2', 'gulle_yer_5'],
    'gulle_gec': ['gulle_gec_2', 'gulle_gec_4'], 'cokme': ['cokme_1', 'cokme_2'], 'moloz': ['moloz_1', 'moloz_5'],
    'cizir': ['cizir_1', 'cizir_2'], 'bant': ['bant_1', 'bant_2', 'bant_4'], 'al': ['al_1', 'al_2'],
    'demir': ['demir_1', 'demir_2'], 'demir_kucuk': ['demir_kucuk_1', 'demir_kucuk_2', 'demir_kucuk_3'],
    'gicir': ['gicir_1', 'gicir_2'], 'sevinc': ['sevinc_1', 'sevinc_2'], 'yag': ['yag_1'], 'fitil': ['fuse_burn'],
    'adim': ['footstep_soft_1', 'footstep_soft_2', 'footstep_soft_3', 'footstep_soft_6'],
    'tahta': ['tahta_kir_1', 'tahta_kir_2'], 'savas_uzak': ['amb_battle_o'], 'sec': ['ui_sec_1', 'ui_tamam_1'], 'savur': ['savur_1', 'savur_2'],
}


def mp3_kareler(b):
    H1 = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
    H2 = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]
    i, son = 0, []
    while i < len(b) - 4:
        if b[i] == 0xFF and (b[i + 1] & 0xE6) == 0xE2:      # MPEG 1/2, katman 3
            v1 = (b[i + 1] >> 3) & 3
            br, sr = b[i + 2] >> 4, (b[i + 2] >> 2) & 3
            if v1 != 1 and 0 < br < 15 and sr < 3:
                hz = [44100, 48000, 32000][sr] // {3: 1, 2: 2, 0: 4}[v1]
                boy = (144 if v1 == 3 else 72) * (H1 if v1 == 3 else H2)[br] * 1000 // hz + ((b[i + 2] >> 1) & 1)
                if i + boy + 1 < len(b) and b[i + boy] == 0xFF or i + boy == len(b):
                    son.append((i, boy, (1152 if v1 == 3 else 576) / hz))
                    i += boy
                    continue
        i += 1
    return son


def muzik(kaynak, yol, sn):
    """Oyunun müziğinin ilk sn saniyesini (oyundaki döngü noktası) kare sınırından keser; yeniden sıkıştırmaz."""
    b = open(kaynak, 'rb').read()
    k = mp3_kareler(b)
    if b'Xing' in b[k[0][0]:k[0][0] + 200] or b'Info' in b[k[0][0]:k[0][0] + 200]:
        k = k[1:]
    t, c = 0.0, bytearray()
    for o, boy, s in k:
        if t >= sn:
            break
        c += b[o:o + boy]
        t += s
    open(hedef(yol), 'wb').write(c)
    print(yol, '%.1f sn %d KB' % (t, len(c) // 1024))


def sozler():
    t = json.load(open(TANIM, encoding='utf-8'))
    return t['sozler']


def sesler():
    for ad, ds in SES.items():
        for i, d in enumerate(ds):
            kopya(H + 'audio/sfx/%s.ogg' % d, 'ses/efekt/%s_%d.ogg' % (ad, i + 1))
    muzik('C:/oyun/f2r/assets/muzik/siege_muster.res', 'ses/muzik/bekle.mp3', 25.6)
    muzik('C:/oyun/f2r/assets/muzik/siege_assault.res', 'ses/muzik/hucum.mp3', 34.32)
    for d in ('tr', 'en'):
        for k in sozler():
            kopya(H + 'audio/voice/%s/%s.mp3' % (d, k), 'ses/%s/%s.mp3' % (d, k))


# ------------------------------------------------------------------ metin
def metin():
    t = json.load(open(TANIM, encoding='utf-8'))
    ist = set(t['sozler']) | set(t['metinler'])
    son = {}
    for s in csv.reader(open(CSV, encoding='utf-8')):
        if s and s[0] in ist:
            son[s[0]] = {'tr': s[1], 'en': s[2]}
    eksik = ist - set(son)
    if eksik:
        sys.exit('EKSİK METİN: %s' % sorted(eksik))
    json.dump(son, open(hedef('tanim/metin_oyun.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1, sort_keys=True)
    print('metin', len(son))


# ------------------------------------------------------------------ doku
def gur(n, k, tohum, g=0.5, okt=5):
    """n×n dikişsiz fbm"""
    r = np.random.default_rng(tohum)
    s, a, t = np.zeros((n, n)), 1.0, 0.0
    for _ in range(okt):
        iz = r.random((k, k))
        y = np.arange(n) * k / n
        i = y.astype(int)
        f = y - i
        f = f * f * f * (f * (f * 6 - 15) + 10)
        i2 = (i + 1) % k
        u = iz[i][:, i] * (1 - f)[None, :] + iz[i][:, i2] * f[None, :]
        v = iz[i2][:, i] * (1 - f)[None, :] + iz[i2][:, i2] * f[None, :]
        s += a * (u * (1 - f)[:, None] + v * f[:, None])
        t += a
        a *= g
        k = min(k * 2, n)
    return s / t


def duman():
    # 2×2 ayrı puf; R: güneşten (sol üst) gelen ışık, G: üst (gök) ışığı, B: iç kalınlık, A: yoğunluk
    N = 256
    al = np.zeros((N * 2, N * 2, 4), np.uint8)
    yy, xx = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
    for v in range(4):
        r = np.random.default_rng(40 + v)
        yuk = np.zeros((N, N))
        for _ in range(26):      # birbirine geçmiş kabarcıklar: kümülüs gibi yumrulu
            a, d = r.random() * 6.283, r.random() ** 0.6 * 0.52
            cx, cy, cr = np.cos(a) * d, np.sin(a) * d * 0.9, 0.16 + 0.22 * r.random() * (1.2 - d)
            yuk = np.maximum(yuk, np.sqrt(np.maximum(0, cr * cr - (xx - cx) ** 2 - (yy - cy) ** 2)) + 0.35 * np.maximum(0, 0.6 - np.hypot(cx, cy)))
        ince = gur(N, 6, 90 + v, 0.55, 5) - 0.5
        g8 = np.asarray(Image.fromarray((np.clip(yuk, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), float) / 255
        h = g8 + ince * 0.07 * (g8 > 0.01)
        gy, gx = np.gradient(h * N * 0.5)
        nz = 1 / np.sqrt(1 + gx * gx + gy * gy)
        nx, ny = -gx * nz, -gy * nz
        gunes = np.clip(nx * -0.55 + ny * -0.55 + nz * 0.63, 0, 1)
        gok = np.clip(0.5 - ny * 0.5, 0, 1)
        rr = np.hypot(xx, yy)
        a = np.clip(h * 2.3 + ince * 0.8 * (rr > 0.3) - 0.05, 0, 1) * np.clip((0.98 - rr) * 3.2, 0, 1)
        k = np.stack([gunes, gok, np.clip(h * 1.5, 0, 1), a], -1)
        al[(v // 2) * N:(v // 2 + 1) * N, (v % 2) * N:(v % 2 + 1) * N] = (k * 255).astype(np.uint8)
    im = Image.fromarray(al, 'RGBA').filter(ImageFilter.GaussianBlur(1.0))
    im.save(hedef('doku/duman.png'))
    ice_doku('doku/duman.png')


def gok():
    # oyunun bulut örtüsünün (level/gok.gd) hesabı, gök renkleri level/savas_alani.gd isik() ile aynı
    W, HH = 2048, 1024
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(HH) + 0.5) / HH
    bo, en = np.meshgrid(u * 2 * np.pi, v * np.pi)
    d = np.stack([np.sin(bo) * np.sin(en), np.cos(en), np.cos(bo) * np.sin(en)], -1).astype(np.float32)
    y = np.maximum(d[..., 1], 0)
    p = np.stack([d[..., 0], d[..., 2]], -1) / (y + 0.16)[..., None] * 0.95

    def fr(x):
        return x - np.floor(x)

    def ha(q):
        a = fr(q * np.array([123.34, 456.21]))
        a = a + (a * (a + 45.32)).sum(-1, keepdims=True)
        return fr(a[..., 0] * a[..., 1])

    def no(q):
        q = q.astype(np.float64)
        i = np.floor(q)
        f = q - i
        f = f * f * f * (f * (f * 6 - 15) + 10)
        a, b = ha(i), ha(i + [1, 0])
        c, e = ha(i + [0, 1]), ha(i + [1, 1])
        return (a * (1 - f[..., 0]) + b * f[..., 0]) * (1 - f[..., 1]) + (c * (1 - f[..., 0]) + e * f[..., 0]) * f[..., 1]

    def don(q):
        return np.stack([0.8 * q[..., 0] - 0.6 * q[..., 1], 0.6 * q[..., 0] + 0.8 * q[..., 1]], -1)

    def fbm(q, o):
        s = a = 0
        a, t = 0.5, 0.0
        for _ in range(o):
            s = s + a * no(q)
            t += a
            q = don(q) * 2.03 + 7.3
            a *= 0.51
        return s / t

    def kabar(q):
        s, a, t = 0, 0.5, 0.0
        for i in range(4):
            x = no(q)
            if i:
                x = 1 - (2 * x - 1) ** 2
            s = s + a * x
            t += a
            q = don(q) * 2.11 + 7.3
            a *= 0.5
        return s / t

    def yog(q):
        k = q + (np.stack([fbm(q * 0.9 + 11.3, 4), fbm(q * 0.9 + [-5.1, 2.7], 4)], -1) - 0.5) * 0.55
        return fbm(k * 1.05, 6) * 0.62 + kabar(k * 2.1 + 4) * 0.20 + (fbm(q * 0.38 + 3.7, 3) - 0.5) * 0.95 + 0.10

    def ss(a, b, x):
        x = np.clip((x - a) / (b - a), 0, 1)
        return x * x * (3 - 2 * x)

    vv = yog(p)
    a = ss(0.555, 0.76, vv) * 0.97
    g = np.clip(0.60 + (vv - yog(p + [0.13, -0.09])) * 1.9 + (vv - yog(p + [0.30, -0.21])) * 0.9, 0, 1)
    kal = ss(0.62, 0.94, vv)
    par = (0.74 + 0.26 * g) * (1 - 0.26 * kal * (1 - g))
    a = np.maximum(a, ss(0.42, 0.78, fbm(p * [0.35, 1.1] + 20, 5)) * 0.16)
    a = a * ss(0.015, 0.16, d[..., 1])
    ust, ufuk, yer = np.array([0x5a, 0x86, 0xb8]) / 255, np.array([0xd9, 0xd3, 0xc2]) / 255, np.array([0xb0, 0xa4, 0x88]) / 255
    k = np.clip(d[..., 1], 0, 1)[..., None] ** 0.42
    r = ufuk * (1 - k) + ust * k
    r = np.where(d[..., 1:2] < 0, yer * 1.0, r)
    bul = np.array([1.0, 0.985, 0.955]) * par[..., None]
    A = (a * 0.86)[..., None]
    r = r * (1 - A) + bul * A
    r = r + (np.random.default_rng(1).random(r.shape) - 0.5) / 255      # bant olmasın
    Image.fromarray((np.clip(r, 0, 1) * 255).astype(np.uint8)).save(hedef('doku/gok.jpg'), quality=92)
    ice_doku('doku/gok.jpg', 0, 0, False)


def ahsap():
    N = 512
    r = np.random.default_rng(7)
    im = np.zeros((N, N, 3))
    renk = [np.array([0.47, 0.35, 0.24]), np.array([0.40, 0.29, 0.20]), np.array([0.52, 0.40, 0.28]), np.array([0.43, 0.33, 0.24])]
    for t in range(4):      # dört kalas, damar düşey (V boyunca)
        g = gur(N, 8, 20 + t, 0.6, 5)
        x = np.arange(N // 4)
        da = gur(N, 4, 60 + t, 0.5, 4)
        dam = np.sin((x[None, :] * 0.32 + da[:, :N // 4] * 26 + g[:, :N // 4] * 3)) * 0.5 + 0.5
        ince = gur(N, 32, 80 + t, 0.6, 3)
        ince = np.repeat(ince[::8][:, :N // 4], 8, 0)      # boyuna uzamış ince çizik
        k = 0.72 + 0.26 * dam + (ince - 0.5) * 0.35
        kenar = np.minimum(x, N // 4 - 1 - x)
        k = k * np.clip(0.25 + kenar / 5.0, 0, 1)[None, :]
        im[:, t * N // 4:(t + 1) * N // 4] = k[..., None] * renk[t]
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(hedef('doku/ahsap.png'))
    ice_doku('doku/ahsap.png')


def dokular():
    z = Image.open(H + 'textures/zemin_el/zemin_renk.jpg')
    for ad, i in (('zemin_cim', 0), ('zemin_kuru', 1), ('zemin_toprak', 2), ('zemin_cakil', 4)):
        z.crop((0, i * 1024, 1024, (i + 1) * 1024)).resize((512, 512), Image.LANCZOS).save(hedef('doku/%s.jpg' % ad), quality=90)
        ice_doku('doku/%s.jpg' % ad)
    for ad, k, b in (('tas', 'ashlar', 1024), ('moloz', 'rubble', 512)):
        Image.open(H + 'textures/desen/%s.png' % k).convert('RGB').resize((b, b), Image.LANCZOS).save(hedef('doku/%s.jpg' % ad), quality=92)
        ice_doku('doku/%s.jpg' % ad)
    Image.open(H + 'art/vfx/patlama_buyuk.png').convert('RGBA').resize((1024, 1024), Image.LANCZOS).save(hedef('doku/alev.png'))
    ice_doku('doku/alev.png')
    ahsap()
    duman()
    gok()
    for f in ('title', 'ui_regular', 'ui_bold'):
        kopya(H + 'fonts/%s.ttf' % f, 'yazi/%s.ttf' % f)
    # geçici afiş: gerçek afiş demonun donan karesi olacak (PLAN 5); dosyayı değiştirmek yeter
    Image.open(H + 'art/covers/ch20o.jpg').convert('RGB').resize((1600, 900), Image.LANCZOS).save(hedef('kabuk/afis.jpg'), quality=84)


def portre():
    # geçici portre: oyunun kendi söz kartından kesildi; gerçeği al_portre.gd'den gelecek (aynı ad, 160x160)
    a = Image.open('C:/oyun/kare/kapak/izle_20o_d2.jpg').convert('RGB')
    b = Image.open('C:/oyun/kare/kapak/izle_20o_d1.jpg').convert('RGB')
    u = Image.open(KOK + 'alet/urban_yuz.png').convert('RGB')      # demonun kendi sahnesinden çekildi (?gor=)
    p = {'tolga': a.crop((1600 + 129, 792, 1600 + 198, 861)), 'nihat': b.crop((129, 342, 198, 411)), 'urban': u}
    for k, im in p.items():
        im.resize((160, 160), Image.LANCZOS).save(hedef('portre/%s.png' % k))
        ice_doku('portre/%s.png' % k, 0, 0)


if __name__ == '__main__':
    ne = sys.argv[1] if len(sys.argv) > 1 else 'hepsi'
    for ad, f in (('model', modeller), ('ses', sesler), ('metin', metin), ('doku', dokular), ('portre', portre)):
        if ne in ('hepsi', ad):
            f()
