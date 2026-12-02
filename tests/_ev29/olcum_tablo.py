#!/usr/bin/env python3
"""G29 Faz 0: olcum.gd çıktısından docs/_kanit_ev29/olcum.md (model ölçüleri, ev2 → eski dünya yer uyumu ±%12,
v2 sınıf tablosu). Kullanım: python3 tests/_ev29/olcum_tablo.py <olcum.txt> <cikti.md>"""
import json, sys, collections

src, out = sys.argv[1], sys.argv[2]
M, S = [], []
for ln in open(src, encoding='utf-8'):
    if ln.startswith('EV29OLC '):
        M.append(json.loads(ln[8:]))
    elif ln.startswith('EV29SINIF '):
        S.append(json.loads(ln[10:]))

TOL = 0.12
# Eski dünya ve özel yerlerin ev ölçüleri: (yer, cephe m, derinlik m, toplam yükseklik m [çatı dahil], not)
FH = 3.12
CH = [[2,3,2],[3,3,2],[3,4,3],[4,3,2],[2,3,1],[4,4,3],[5,4,2]]
YER = []
for i, (b, d, k) in enumerate(CH):
    YER.append(('CityHouses v%d (uzak şehir, Haliç, Galata görünüşü, CityPlan)' % i, b*2.0, d*2.0, k*FH + 2.2 + d*0.3, 'Kit evi'))
for h in (6.2, 7.0, 6.6, 7.4):
    YER.append(('ByzCity._house (hub meydanı) saçak %.1f' % h, 5.5, 5.7, h + 1.8, 'cumbalı, çarpışma kutu + çatı'))
for L in (5.0, 6.25, 7.5):
    for h in (6.0, 7.6):
        YER.append(('fallen_city._house (31o) L%.2f h%.1f' % (L, h), L, 6.0, h + 1.5, 'is/yanık/çökük; yanıkta çatı yok'))
for w in (4.0, 6.0, 8.0):
    for k in (2, 3):
        YER.append(('galata.gd ön sıra Kit.house %dm %d kat' % (w, k), w, 6.0, k*FH + 2.2, 'Ceneviz evi (Kit)'))
for w in (5.0, 7.5):
    for h in (6.5, 10.5):
        YER.append(('galata.gd house_face %.1f×%.1f' % (w, h), w, 7.0, h + 1.5, 'kutu + cephe'))
for h in (3.2, 6.4):
    YER.append(('petrion._house h%.1f' % h, 8.0, 7.0, h + 1.5, 'yanan ev oyuk (oyun odası)'))

def ev2_boyut(m):
    bx, by, bz = m['boyut']
    return bx, by, bz

def uyar(m, L, D, H):
    bx, by, bz = ev2_boyut(m)
    best = None
    for fx, fz, eksen in ((bx, bz, 'x cephe'), (bz, bx, 'z cephe')):
        r = (fx / L - 1, fz / D - 1, by / H - 1)
        e = max(abs(x) for x in r)
        if best is None or e < best[0]:
            best = (e, r, eksen)
    return best

L_ = []
w = L_.append
w('# G29 Faz 0: ev modelleri ölçü tablosu')
w('')
w('Kaynak: `tests/_ev29/olcum.tscn` (godot --headless, `-- sinif=1`), tablo `tests/_ev29/olcum_tablo.py`. Oyundaki ölçü: ev2 katalog `gercek` ölçeğiyle (GModel.gercek_hedef, `ref`), ev3 ölçek 1.')
w('Saçak: çatı ızgarasında (9×9 aşağı ışın) kenar sırasının ortancası; sırt: en yüksek; düz: üst yüzeylerin %20–%80 aralığı < 0,5 m. Yüz: dört yönden yarı yükseklikte (≤ 1,5 m) ortadan ışınla cephe düzlemi (model ekseninde).')
w('Pencere/kapı noktaları ev2\'de geometriden ölçülemez (doku resmi); ev3\'te pencere levhaları ışınla cephe yüzüne çekilir (`IstEvModel.cephe_z`).')
w('')
ev3 = [m for m in M if m['kat'] == 'ev3']
ev2 = [m for m in M if m['kat'] == 'ev2']
w('## ev3 (v2 şehri için asıl girdi)')
w('')
if not ev3:
    w('**Pakette yok** (`wip/gmekan-paket` f50af6c2, 2 Aralık 04:37: yalnız `ev2`). Bütün v2 sınıfları "model iste" listesinde; v2 bayrağı kural gereği kapalı (KARARLARIM 5).')
else:
    w('| ad | en×boy×derin (m) | saçak | sırt | düz | kaynak (v, tip) | üye | oran |')
    w('|---|---|---|---|---|---|---|---|')
    for m in ev3:
        b = m['boyut']; y0 = m['min'][1]
        w('| %s | %.2f×%.2f×%.2f | %.2f | %.2f | %s | %s %s | %d | %s |' % (m['ad'], b[0], b[1], b[2], m['sacak'] - y0, m['sirt'] - y0, 'evet' if m['duz'] else '', m['kaynak_v'], m['kaynak_tip'], len(m['uyeler']), m['oran']))
w('')
w('## ev2 (32 serbest model; istem ölçüsü ile oyundaki ölçü)')
w('')
w('| ad | tür | kat | istem uzun×kısa×boy | oyunda x×y×z (m) | boy farkı | kısa kenar farkı | saçak | sırt | düz | yüz +z/−z/+x/−x | üçgen |')
w('|---|---|---|---|---|---|---|---|---|---|---|---|')
for m in ev2:
    g = m['gercek']; b = m['boyut']; y0 = m['min'][1]
    kisa = min(b[0], b[2])
    y = m['yuz']
    w('| %s | %s | %s | %s×%s×%s | %.2f×%.2f×%.2f | %+.0f%% | %+.0f%% | %.2f | %.2f | %s | %s/%s/%s/%s | %d |' % (
        m['ad'], m['tur'], m['kat_sayi'], g.get('uzun'), g.get('kisa'), g.get('boy'), b[0], b[1], b[2],
        (b[1] / g['boy'] - 1) * 100, (kisa / g['kisa'] - 1) * 100, m['sacak'] - y0, m['sirt'] - y0, 'evet' if m['duz'] else '',
        y.get('+z'), y.get('-z'), y.get('+x'), y.get('-x'), m['ucgen']))
w('')
w('## ev2 → eski dünya ve özel yerler (±%12, eksen başına; ya hep ya hiç)')
w('')
w('Hedef ölçüler kurucu kodundan (cephe × derinlik × çatı dahil yükseklik). Model ekseni bilinmediği için iki yatay yön de denendi.')
w('')
w('| yer | hedef C×D×Y | en iyi ev2 | fark (cephe, derin, boy) | ±%12 |')
w('|---|---|---|---|---|')
yer_ok = collections.OrderedDict()
for (yer, L, D, H, nt) in YER:
    bests = sorted(((uyar(m, L, D, H), m['ad']) for m in ev2), key=lambda t: t[0][0])
    (e, r, ek), ad = bests[0]
    ok = e <= TOL
    kok = yer.split(' ')[0]
    yer_ok.setdefault(kok, []).append(ok)
    w('| %s | %.1f×%.1f×%.1f | %s (%s) | %+.0f%%, %+.0f%%, %+.0f%% | %s |' % (yer, L, D, H, ad, ek, r[0]*100, r[1]*100, r[2]*100, 'TUTAR' if ok else 'tutmaz'))
w('')
w('Yer özeti (ya hep ya hiç: yerin bütün ev ölçüleri tutmalı):')
w('')
for k, v in yer_ok.items():
    w('- `%s`: %d/%d ölçü tutar → %s' % (k, sum(v), len(v), 'AÇILABİLİR' if all(v) else 'prosedürel kalır'))
w('')
# sınıf tablosu
w('## v2 sınıfları (IstEvModel.sinif: cephe|saçak|derinlik|tip|over|çatı|merdiven)')
w('')
by = collections.OrderedDict()
for s in S:
    by.setdefault(s['sinif'], []).append((s['v'], s['tip']))
w('Bütün v2 varyantları × tipler: %d (v, tip) → %d sınıf. Şehirde kullanılan alt küme (kit: 363 → 171) şehir kurulunca `EV29 model_iste` satırlarıyla basılır (docs/_kanit_ev29/harita.md).' % (len(S), len(by)))
open(out, 'w', encoding='utf-8').write('\n'.join(L_) + '\n')
print('yazildi', out, 'ev2', len(ev2), 'ev3', len(ev3), 'sinif', len(by))
