#!/usr/bin/env python3
"""G26b Faz 0: mekan2 paketinin ölçü tablosu (docs/_kanit_mekan26b/olcum.md).
Girdi: tests/_mekan26/olc.tscn çıktısı (M26OLC satırları; kat=mekan2) ve assets/models/g/katalog.json.
Kullanım: python3 tests/_mekan26b/olcum_tablo.py OLC_CIKTI > docs/_kanit_mekan26b/olcum.md"""
import json, re, sys
kat = json.load(open('assets/models/g/katalog.json'))
# ön yön: dört yan karesinden (docs/_kanit_mekan26b/kare/olcum/mekan2_*.jpg; a −z, b +x, c +z, d −x)
ON = {"asker_cadiri2": "+x (kapı)", "otag3": "+x (kapı + saçak)", "bekleme_banki_1977": "+x (oturak)", "dukkan_rafi_1977": "+x (raflar)",
      "duvar_kandili2": "+x (duvar levhası −x)", "esya_nisan_hedefi": "+x (yüz)", "esya_bombard_namlu": "+z (ağız)",
      "esya_bombard_kizak": "x boyu (namlu yatağı x)", "kagni2": "z boyu (oku +z)", "ordugah_tezgah": "z boyu", "rulo_rafi2": "+x (raflar)",
      "sedir2": "+x (yaslık −x)", "semaver_1977": "−x (musluk)", "tahta_sandalye_1977": "+x (oturak)", "urban_firin": "+x (ağız)",
      "urban_kalip": "−z (merdiven)", "tekfur3": "+x (revaklı cephe)", "tas_kopru2": "z boyu (açıklık x'te görünür)",
      "aya_irini3": "x boyu (bazilika)", "ayasofya2": "−z (narteks/payandalar)", "bukoleon2b": "−z (deniz cephesi), x boyu",
      "biz_kilise_kubbeli": "−z (kapı)", "edirne_saray_kapisi2": "+x (kapı)", "harita_masasi2": "simetrik", "otag_ici_hali2": "x boyu",
      "sancak2": "bayrak −z yönünde", "tug2": "simetrik", "anit_sutun": "simetrik", "polyeuktos3": "simetrik", "gulle_yigini2": "simetrik",
      "saman_yigini2": "simetrik", "tas_grubu_gri": "simetrik", "kis_agaci_1": "simetrik", "kis_agaci_2": "simetrik", "kis_agaci_3": "simetrik",
      "ordugah_at_kazigi2": "+x (halka)"}
KULLANIM = {}
rows = []
for ln in open(sys.argv[1]):
    m = re.search(r'M26OLC ad=(\S+) .*?ucgen=(\d+) kutu=([\d.]+)x([\d.]+)x([\d.]+)', ln)
    if not m: continue
    ad = m.group(1); x, y, z = map(float, m.group(3, 4, 5))
    k = kat.get(ad, {}); g = k.get('gercek') or {}; ref = k.get('ref') or ''
    if g and ref in g:
        sz = {'boy': y, 'uzun': max(x, z), 'kisa': min(x, z)}[ref]
        s = g[ref] / sz
        sx, sy, sz_ = x * s, y * s, z * s
        sap = []
        if 'boy' in g: sap.append('boy %+.0f%%' % ((sy / g['boy'] - 1) * 100))
        if 'uzun' in g: sap.append('uzun %+.0f%%' % ((max(sx, sz_) / g['uzun'] - 1) * 100))
        if 'kisa' in g: sap.append('kısa %+.0f%%' % ((min(sx, sz_) / g['kisa'] - 1) * 100))
        olc = '%.2f × %.2f × %.2f' % (sx, sy, sz_)
        kotu = any(abs(float(re.search(r'([+-]\d+)', a).group(1))) > 15 for a in sap)
        gs = ', '.join('%s %g' % (a, b) for a, b in g.items())
        rows.append((ad, gs, ref, '%.3f×%.3f×%.3f' % (x, y, z), '%.2f' % s, olc, '; '.join(sap) + (' **>%15**' if kotu else ''), ON.get(ad, '—'), k.get('durum', '')))
    else:
        rows.append((ad, 'yok (oyun ölçüsü)', '—', '%.3f×%.3f×%.3f' % (x, y, z), '—', '—', '—', ON.get(ad, '—'), k.get('durum', '')))
print('# G26b ölçü tablosu (mekan2 paketi, 49 model)\n')
print('Ölçüm `tests/_mekan26/olc.tscn -- kat=mekan2` (Tripo modelleri en uzun kenarı 1 birim); dört yan kareleri `kare/olcum/mekan2_*.jpg` '
      '(her modelde a: −z, b: +x / c: +z, d: −x). Ölçek = gerçek[ref] / kutu[ref] (`GModel.gercek_hedef`). Kutu: en (x) × boy (y) × uzunluk (z).\n')
print('| ad | katalog gerçek (m) | ref | model kutusu | ölçek | ölçekli kutu (m) | eksen sapması | ön yön | katalog durum |')
print('|---|---|---|---|---|---|---|---|---|')
for r in rows:
    print('| ' + ' | '.join(r) + ' |')
