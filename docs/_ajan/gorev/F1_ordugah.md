# F1 — Ordugâh: mutfak, meydan, dökümhane, otağın önü, esir alanı

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). Oyuncu 22 Nisan gecesi esir alanından kaçar (4), ertesi gün ordugâhta otağa yol arar (6, 7, 8y, 9, 10, 10b, 10z, 11, 13, 16, 24o, 25, 43o).

## Neden
Envanterde (E41) ekibi olmayan yerlerin en ağırı: en çok bölümde görünen yer burası. İki kör eleştirmenin puanları: dökümhane 6,75 · meydan 6 · mutfak 5,5 · esir alanı 4,25 · 8y'nin siper pazarı 3,75 · gece meydanı 5,5 · otağın önü 6,75 (gece 7). Bugünkü kareler `docs/_kanit_envanter41/sayfa_ordugah.jpg`. İki eleştirmenin ortak cümleleri: "ordugâhın ön yarısı bomboş, tek düze toprak; çadırlar ufukta ince bir şerit", "dev beyaz kazan boyanmamış model gibi", "sandıklar düz ten rengi küpler". Yani iyi modellerin (çadır, otağ, top, araba) arasında **yer tutucu ilkel parçalar** kalmış ve meydan boş. Önce onları bitir; iyi olanı yeniden yapma.

**Geçme notu:** aşağıdaki **sekiz karenin hepsi iki taze kör Opus 5.6 eleştirmenden ≥ 8/10** (10 = yüksek bütçeli canlandırma filmi karesi; 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz). Her tura yeni eleştirmen, yalnız tam boy kareye bakar, sürümü bilmez. Aynı kusur iki tur üst üste yazılırsa ayarı bırak, o parçayı sıfırdan kur.

## Taban
Dalın `wip/f1-ordugah` (tek dalın); tabanını ana oturum verir. Önce hazır parçaları kullan, eksiğini yap:
- Bu depo, yalnız oku (`git show origin/wip/<dal>:<yol>`): `wip/batarya40` (`scripts/world/ist/{batarya_kit,tas_kit,dis_isik}.gd`, `docs/_ajan/blender/batarya/`: toprak, kalas, fıçı, çuval, gülle, saman), `wip/ist3d-oyun` (`scripts/world/ist/ist3d*.gd`: yükleyici).
- `git clone --depth 1 https://github.com/TradersEntertainment/mstrbought /root/ms` (yalnız okuma): `devir/ist3d/SARTNAME.md`, `KARAR_1…4.md`; dallar `wip/ist3d-p11` (çadır, sancak, ateş, duman, ordugâh dizimi), `-p10` (ova toprağı ve yol), `-p9` (ağaç), `-p8` (gök).
- Oyundakiler: `assets/models/g/` içinde `otag3`, `ordugah_tezgah`, `kazan`, `urban_firin`, `urban_kalip`, `gulle_yigini2`, `esya_bombard_*`, `tug2`, `ordugah_mehter_davulu`, `saman_yigini2`.

## Yapılacaklar (puanı en çok düşürenden)
1. **Mutfak** (`camp_day.gd _build_kitchen` 496, `_build_chicken_yard` 465): beyaz dev kazan ve yumurta gibi beyaz çuvallar; düz sarı çokgen ateş; kutu tente (`_pavilion` 418). Yerine isli bakır kazan, dokuma çuval, taş ocak, közlü ateş, dikişli ve sarkan bez tente, asılı kepçe, soğan, odun, yağlı tezgâh.
2. **Meydanın boşluğu** (`_build_ground` 385, `_build_mud`, `_build_ruts`, `_build_tents` 1384): çiğnenmiş yol, teker izi, su birikintisi, saman, kül; yolun iki yanında öbek öbek çadır, silah sehpası, su fıçısı, araba, bağlı at. Çadırlar 26 m'den başlıyor: orta planı doldur (aşağıdaki açık şeritler dışında).
3. **Dökümhane:** 10b'nin döküm yeri `chapter10b.gd _build_field` 122–152'de (ocak kutusu, pota, üç düz silindir kalıp, düz turuncu kor); ordugâhınki `_build_artillery` 622 (FOUNDRY_C, FURNACE_C modelleri iyi). Döküm yeri aynı dile gelsin: tuğla-çamur ocak, demir çemberli kalıp, döküm çukuru, isli kil pota, kütük vinç. "DÖKÜMHANE" yazısı (152) tabelasız, havada: tahtaya otursun.
4. **Esir alanı, gece** (`camp.gd _build_pen` 125, `_build_market` 157, `_build_gate` 174, `_build_camp` 203): beş siperdeki kutu üstüne kutu sandıklar, kutu saman, kutu tezgâhlar, dev kovanın üstünde ateş. Çakma sandık, çember fıçı, balya, ip, örtülü mal, mangal. Ufuktaki sur 420 m'lik tek kutu: sur ailesinin uzak kademesi.
5. **Pazar ve tercüman** (`_build_market` 943, `_build_interpreter` 601, `_build_calligrapher` 449): beş tezgâh aynı; mal, bez ve gölgelik çeşitlensin.
6. **Siper pazarı** (`chapter8y.gd _build_lines` 841, `_build_market` 923): 9. bölümün pazarının kötü kopyası; uçsuz çıplak toprak, düz beyaz silindir çadırlar, beş kutu tezgâh. Aynı kit, aynı dizim.
7. **Otağın önü** (`_build_otag` 1022): kamp ateşinin düz turuncu alevi (alev 11. bölümde otağı kapatıyor, saydamlık sırası bozuk), `tug2`nin direği yok, at kılı yerden bir metre yukarıda bitiyor; ipi seçilmeyen fenerler; köşeli saydam dumanlar.
8. **Kontur:** `props.gd:84-96` ters kabuk çizgisi köşeli kutularda parçalanıyor. Sıkı köşeli hiçbir yeni parçada kullanma.

### Sözleşme (değişmez; metre, `camp_day` yerel ekseni, kuzey −z)
- Noktalar: SPAWN (0;0;4), KITCHEN_SPAWN (−11;0;−3), KADRI (−13;0;−7,5), LUTFI (12,5;0;−6,7), URBAN (−3;0;−20), SOLDIER (5,5;0;12), RING (−4,2;0;13,5), CANDARLI (9;0;19,5), MERCHANT (10,5;0;12,5), OTAG (0;0;−62).
- Çarpışma aynen: kazanlar 1,1³ (x −14,8/−13/−11,2; z −8,8), mutfak tezgâhı 3×0,9×0,8 (−13;·;−6,6), çuvallar 0,7×0,6×2,3 (−10,1;·;−8,6), ağıl x −19…−13, z −2…5, tercüman masası 1,8×0,75×0,9 (13;·;−5,8), top 2,6×0,8×7,6 (3;·;−21), fırın 3,4×3×6,6 (−10;·;−22), kalıp 4,4×3×4,6 (−4,2;·;−17), beş tezgâh 2,4×0,9×1,2 (x −8…8 adım 4; z 17), otağ r 7,05.
- 10b döküm yeri FOUNDRY (f): ocak 2,4×0,9×1,6 (f+(0;·;−1,2)), pota f+(0;1,5;−0,4) (`_crucible`, eğilir), `_stream`, `_molds` (üç kalıp r 0,45, boy 0,9, f+(−1,4/0/1,4;·;1,4); içlerindeki dolgu diski `fill` yerinde ve görünür kalır).
- Etkileşim kutuları aynen: `kadri lutfi urban cannon letter ring goat candarli merchant npc:calligrapher ev:envoy mg:cauldron mg:archery mg:haggle_urban`. `extra_avoid` ve `_ready`'deki ayrılmış şeritler boş kalır.
- Esir alanı: PEN_X 10, z −12…6, kapı yarısı 1,3, kaçış z 9,5; siperler (−2,6;2,6) (2,8;3,4) (−5,5;3) (0,4;−1,2) (4,5;0,8): kutu 1,2×1,1×0,9 ve fıçı r 0,35 aynen (**nöbetçinin görüşünü kestiği için boyu da değişmez**).
- Karakter, replik, ses, denge değişmez. Yeni kod `scripts/world/ist/ordugah_yakin_kit.gd` (`class_name` yok, `preload`); eski işlevde yalnız çağrı. Model yoksa eski hâl kurulur.

## Kare aracı ve sekiz kare
`tests/_cevre/ordugah_kare.{gd,tscn}` (kalıp: `wip/batarya40` `batarya_kare`). Göz y 1,62, fov 72, 1600×900. İlk iş bugünkü sekiz kare + başlangıç notu.
1. `giris` (0;4) → (0;1,7;−20) · 2. `mutfak` (−13;−5,8) → (−13;0,9;−11) · 3. `mutfak_yan` (−10,8;−15) → (−11,5;1,2;−8) · 4. `dokum` (9,8;−22,7) → (14;0,9;−28) · 5. `top` (5,4;−16) → (2,6;1,1;−21,5) · 6. `otag` (0,6;−34) → (0;5;−62) · 7. `gece` = (−3,6;−40,8) → (−4,8;0,6;−48), 11. bölümün gecesi · 8. `esir` = `camp.gd`, (−3,7;−3,4) → (0;1,4;6).

## Denetim ve bütçe
- Bugünkü çizim: meydan 2.450, mutfak 2.580 (en çok 3.700), dökümhane 4.320 (en çok 6.830), esir alanı 1.480. Hiçbir karede artmaz; hedef dökümhane ≤ 3.000. Üçgen: yakın kit ≤ 150 bin, sahne bugünkünden az (dökümhanede bugün 8 milyon). Yeni varlık ≤ 40 MB.
- Her gönderimden önce: PARSECHECK PASS; 4, 6, 7, 8y, 9, 10, 10b, 10z, 11, 13, 16, 24o, 25, 43o `--autotest` PASS (6 `=byz`, 7 `=form`, 4 `=caught`, `=market` dâhil), SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0.
- Işık: gölge kuran ışık ayrı geçişte sRGB'de toplanır, `dis_isik.gd` düzeltir; ALBEDO/EMISSION'a doğrusal değer yazma. Godot 4.4.1; ilk iş `--headless --import` (`assets/audio/voice` için geçici `.gdignore`, KAYDETME). Blender: `pip install bpy==5.3.1 numpy scipy pillow`.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, ücretli hizmet, hazır model/fotoğraf; `*.import` (kendi eklediğin modelinki hariç), `_Color_*.jpg`, izlenmeyen `.uid` kaydetmek; **denetim gevşetmek ya da susturmak**; KUTU (ilkel kutu/prizma/silindir görünen herhangi bir şey); havada duran herhangi bir şey; görsel indirim; ikinci bir görsel dil. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_f1/durum.md` (ilk satır `# F1 durum: SÜRÜYOR` / `BİTTİ`; her adımda UTC saat, ne bitti, puanlar, hâlâ kötü olan); kareler `docs/_kanit_f1/kare/turN/`; `rapor.md` (ölçüler, puan tablosu, dürüst "hâlâ kötü"); kaynak betikler `docs/_ajan/blender/ordugah/`. Sahte ölçüm yazma; kötüyse kötü yaz.
