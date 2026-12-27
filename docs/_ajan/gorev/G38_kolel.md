# G38 — Kol, el ve eldeki eşya (22 Aralık)

Önce `docs/_ajan/gorev/HAREKET_ORTAK.md`. Dal: `wip/kolel38` (taban `wip/hareket37`). Kanıt dizini `docs/_kanit_kolel38/`.
**Alanın:** omuzdan parmağa kol, tutuş, elden ele verme, taşıma, birinci şahıs eli ve elde görünen eşya. Dosyalar: `rig.gd` ve `g_deri.gd`'nin kol/el/eşya bölümleri, `kavrama.gd`, `person.gd`, `scripts/level/{handover,items,wall_fight}.gd`, `scripts/player/{player,hand_rig,esya_model}.gd`, bölüm betiklerinde eşyanın kurulduğu satırlar. Bacak, kalça, ayak G37'nin.

## A. Kol ve el (çürütücünün ve benim gördüklerim)
1. **Jest yapan el "yarı yumruk" okunuyor** (12 Nihat konuşma 2, 10a Nihat, 3 Rıza D3_R_13 #4–#11): anlatan el açık ve gevşek olsun, parmaklar kademeli kıvrık (işaret en düz, serçe en kıvrık), başparmak ayrı; kamera parmak boyunca bakınca da el okunsun.
2. Fatih: boşta dirsek 39–43°, eller 19 cm önde; konuşurken jest yapmayan sol kol 19,6 cm öne çıkıyor; 43o konuşma 2 #0–#3 savrulma.
3. 3 Hikmet: tepsiyi alırken ilk karede tepsi iki elin arasında tutulmadan duruyor; bırakışta ~0,1 sn yakın el ayrılmışken tepsi eğik; yürüyüşün ilk iki karesinde parmaklar tepsinin 3–5 cm altında. Gömlek eteğindeki küçük kara leke (kökü bilinmiyor).
4. 23 İsmail: kart yalnız kenarından, üç parmak gevşek; elinin üstü koyu kahve "eldiven" dokulu (model dokusu: ten rengine çek). 26 kalas: avuç altta düz, kavramıyor. 26 fıçı/sepet: parmaklar açık. 20/26 hamallar: kalkık ön kol yassı levha gibi, dirsek ucu köşeli.
5. Tepki başında bilek dönmesi (nihat2, el ön kola göre 23,7°/kare): en çok 12°/kare.
6. 26 muhafız: kalkan başın üstünde, kollar dümdüz (kalkan ve kol doğal savunma duruşu). 22'nin ilk tokmakçısı vurmadan bekliyor: ona iş yeri ver.
7. bizans_pecheli ayakta konuşur ya da yürürse eteğin solu yırtılıyor (bugün yalnız 14'te oturuyor): `kumas_sarkit.py` ile düzelt.

## B. Elde görünen eşyalar model olsun (KUTU YASAĞI)
Birinci şahısta ve kişilerin elinde ~44 yerde eşya hâlâ `Props.box/cyl/ball` ilkelinden. `grep` ile say (`scripts/player`, `scripts/chapter*.gd`, `scripts/level/items.gd`, `person.gd`), liste çıkar: eşya × bölüm × kim tutuyor. Önce var olan katalog (`assets/models/g/esya/esya_katalog.json`, `EsyaModel`) ile eşle; karşılığı olmayanı **Blender'da kodla** yap (`bpy==5.3.1`; oyundaki üslup: animasyon filmi oranı, boyalı doku, yumuşak kenar; `sur_b1` ve `mekan_b1` düzeyinde). Her eşya: gerçek ölçü, tutulacak yer, elde avuca oturuş (KAVRAMAAUDIT 0), 1.500–6.000 üçgen, LOD, doku ≤ 1024.
Eşya başına önce/sonra karesi: oyuncunun kendi kamerası + yakın; iki kör eleştirmen ≥ 8.

## Kapı şeritleri (konuşurken, boşta, yürürken, eşyayla; on34 + yan + oyun)
10a Nihat, Fatih, iç oğlanı · 12 Nihat (form gösterme dahil) · 3 Hikmet (konuşma, tepsi alma/yürüme/bırakma), Rıza, Müfide · 43o Fatih · 13:city kadınlar, erkekler, keşiş çuvalı · 26 fıçı, sepet, kalas, muhafız, mızrakçı, tokmakçı · 20 hamal-1…4 · 23 İsmail kart, imparator, Theodoros, Giustiniani, Minotto, Notaras · 10g mektup · 10z tabak · 28o dizgin. Hepsi b ≥ 8.
Sıra: A1–A3 (en çok görülenler), sonra A4–A7, koşut olarak B'nin listesi ve ilk on eşya.
