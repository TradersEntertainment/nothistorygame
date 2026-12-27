# motor_al.py <surum> <sablon dosyasi ya da klasoru> [cikti] : resmi Godot sablonlarindan Linux motorunu ve Mac .app iskeletini cikarir. INDIRMEZ.
#   sablon: Godot_v4.4.1-stable_export_templates.tpz (zip) ya da icinde linux_release.x86_64 / macos.zip duran klasor
#   cikti (varsayilan C:/oyun/gecici/motor): linux/GercekTarihBuDegil.x86_64   mac/Contents/{MacOS/GercekTarihBuDegil,Info.plist,Resources/simge.icns}
import sys, os, zipfile, struct, io, shutil
from xml.sax.saxutils import escape
MOTOR = '4.4.1.stable'; AD = 'GercekTarihBuDegil'; UZUN = 'Gerçek Tarih Bu Değil'; D = os.path.dirname(os.path.abspath(__file__))
surum, kaynak = sys.argv[1:3]; C = sys.argv[3] if len(sys.argv) > 3 else os.environ.get('OYUN_KOK', 'C:/oyun') + '/gecici/motor'
z = zipfile.ZipFile(kaynak) if os.path.isfile(kaynak) else None
def al(ad):
    """sablon dosyasini acar; yoksa None"""
    if z:
        try: return z.open('templates/' + ad)
        except KeyError: return None
    y = os.path.join(kaynak, ad); return open(y, 'rb') if os.path.isfile(y) else None
def yaz(akis, y):
    os.makedirs(os.path.dirname(y), exist_ok=True)
    with open(y + '.gecici', 'wb') as f: shutil.copyfileobj(akis, f, 1 << 22)
    os.replace(y + '.gecici', y); print(y, os.path.getsize(y), 'bayt')
v = al('version.txt')
if v: v = v.read().decode().strip(); assert v == MOTOR, f'sablon {v}, oyun {MOTOR}: surumler ayni olmali'
l = al('linux_release.x86_64')
if l:
    y = f'{C}/linux/{AD}.x86_64'; yaz(l, y); b = open(y, 'rb').read(20); assert b[:5] == b'\x7fELF\x02' and struct.unpack_from('<H', b, 18)[0] == 62, 'x86_64 ELF degil'
else: print('linux_release.x86_64 yok: Linux atlandi')
m = al('macos.zip')
if m:
    mz = zipfile.ZipFile(io.BytesIO(m.read())); ik = [n for n in mz.namelist() if n.endswith('/MacOS/godot_macos_release.universal')]; assert len(ik) == 1, 'macos.zip icinde release ikilisi yok'
    y = f'{C}/mac/Contents/MacOS/{AD}'; yaz(mz.open(ik[0]), y); assert open(y, 'rb').read(4) in (b'\xca\xfe\xba\xbe', b'\xcf\xfa\xed\xfe'), 'Mach-O degil'
    yaz(open(D + '/../mac/simge.icns', 'rb'), f'{C}/mac/Contents/Resources/simge.icns')
    p = open(D + '/../mac/Info.plist', encoding='utf8').read().replace('@AD@', AD).replace('@UZUN@', escape(UZUN)).replace('@SURUM@', escape(surum)); yaz(io.BytesIO(p.encode()), f'{C}/mac/Contents/Info.plist')
else: print('macos.zip yok: Mac atlandi')
sys.exit(0 if l or m else 1)
