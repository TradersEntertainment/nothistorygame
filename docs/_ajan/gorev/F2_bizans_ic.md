# F2 — Bizans mekânları: İmparator'un huzuru, arşiv, kançılarya, zindan, konsey

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). Oyuncu 10h ve 23'te elçilikte tercümanlık eder, 10a'da imparatorluk arşivinde çalışır, 6 ve 7'nin Bizans yolunda kançılaryada izin dolaşır ya da zindana düşer.

## Neden
Envanterde (E41) ekibi olmayan ailelerin ikincisi. İki kör eleştirmenin puanları: huzur 4,5 / 4,5 · arşiv 5,5 / 6. Bugünkü kareler `docs/_kanit_envanter41/sayfa_bizans_ic.jpg`. 10h'nin neredeyse tamamı (2,5 dakika) tek bakışta geçer: "saray duvarı aşırı parlak turuncu-beyaz baklava desenli düz bir karton, önündeki sütunlar patlamış beyaz". Taht düz mor bir levha. Arşivde duvar taşı dev ve birbirinin kopyası, oda boş, raflar güzel. Oyunun en vakur sahneleri burada; yeri oyuncuya **bin yıllık bir devletin yorgun ihtişamını** göstermeli: aşınmış mermer, solmuş altın, yamalı ipek.

**Geçme notu:** aşağıdaki **sekiz karenin hepsi iki taze kör Opus 5.6 eleştirmenden ≥ 8/10** (10 = yüksek bütçeli canlandırma filmi karesi; 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz). Her tura yeni eleştirmen, yalnız tam boy kareye bakar, sürümü bilmez. Aynı kusur iki tur üst üste yazılırsa ayarı bırak, o parçayı sıfırdan kur.

## Taban
Dalın `wip/f2-bizans` (tek dalın); tabanını ana oturum verir. Önce hazır olanı kullan:
- Pişmiş ışıklı iç mekân hattı (yalnız oku, `git show origin/wip/buro-atolye:<yol>`): `scripts/level/mekan_model.gd`, `docs/_ajan/blender/{buro,garaj}/`, kare araçları `tests/_cevre/*_kare.gd`, küçük proje kalıbı. **Arşiv, kançılarya ve zindan** bununla.
- Dış taş dili: `wip/halic39` ve `wip/batarya40` `scripts/world/ist/{tas_kit,dis_isik}.gd` (huzur avlusu dışarıdadır, gün ışığı alır).
- `git clone --depth 1 https://github.com/TradersEntertainment/mstrbought /root/ms` (yalnız okuma): `devir/ist3d/SARTNAME.md`, `KARAR_1…4.md`; dallar `wip/ist3d-p12` (`tekfur.glb`, `blakherna.glb`: **cephe buradan**), `-p4` (avludaki evler), `-p1` (malzeme).
- Oyundaki iyi modeller: `assets/models/g/arsiv/*` (raf, kürsü, kodeks, tomar sepeti, ikona, şamdan, kandil), `rulo_rafi2`, `duvar_kandili2`. Yeniden yapma.

## Yapılacaklar (puanı en çok düşürenden)
1. **Huzur avlusu** (`byz_city.gd _build_palace` 2203): düz `tekfur` desenli kutu duvar → derinliği olan Tekfur cephesi (tuğla-mermer baklava, kör kemerler, derin pencereler, saçak, aşınma); altı silindir sütun → yivli ya da damarlı mermer, kaide ve başlıklı, **beyaza patlamaz**; mor kutu taht → basamaklı, kakmalı ahşap ve ipek; düz mor sancak → dokuma, katlanan ipek. Zemin: aynı taş deseni yerine opus sectile. 23'ün kırmızı halısı ve şamdanları (`chapter23.gd _build` 75) aynı dilde.
2. **Heyetin bayrağı** (`chapter10h.gd _build`, elçinin elindeki 0,02×0,6×0,9 kutu): sahnenin önünde duran bomboş beyaz levha; dalgalanan bez olsun, yeri ve boyu aynı.
3. **Arşiv** (`chapter10a.gd _build_archive` 121): duvar taşı küçülsün ve tekrar okunmasın, tonoz ve kemerler, sıva kalıntısı, solmuş duvar resmi, pencere ışığı ve toz; ortadaki boşluğa uzun masa, sandık, açılmış tomar; ön dolaptaki havada duran rulolar rafa otursun.
4. **Kançılarya** (`_build_chancery` 1909): düz ashlar duvar, kutu masa ve kâğıt yığını, prizma çatı, yedi kopya oda. Her odanın eşyası farklı; Theodoros'unki (Η, en doğudaki) en titizi: yedi nüsha, yedi mühür.
5. **Zindan** (`_build_cell` 497) ve **konsey masası** (`_build_council` 521): nemli kaba taş, dövme demir parmaklık, saman, zincir; masada harita, mum, kadeh.
6. `props.gd:84-96` ters kabuk çizgisini kullanma: köşeli parçada parçalanıyor.

### Sözleşme (değişmez; metre)
- `byz_city` iç grubu `saray_kok` düğümünde kurulur (hub yerelinde `ofs()`; 6, 7, 10h, 12b, 13, 23, 24'te 430 m içeride); aşağıdaki noktalar bu yerelde.
- **Huzur:** EMPEROR_POS e (−27;0;−14); duvar gövdesi 1×8×16 (e+(−5;4;0)); altı sütun r 0,35, x −28,5, z −20…−8 adım 2,4, katı; taht basamağı 1,4×0,4×1,8 (e+(−3,6;0,2;0)), sırtlık 0,9×1,8×1,2 (e+(−4;1,3;0)); İmparator e+(−2,6;0;0); mangala masası 1,1×0,72×0,7 (e+(0,6;·;4,2)), etkileşim `emperor`, `mg:mangala`; konsey masası 2,4×0,9×1,1 (e+(3;·;−6,5)), `ev:council`.
- **Kançılarya:** x ±14, ön duvar z −30, oda duvarı z −32,5, arka z −40, tavan 5; ön kapı 2,4 m (lento 3,2), oda kapıları 1,4×2,6; sekiz sütun x ±3/6/9/12, z −29; masalar 2×0,8×0,8, z −37,8; `clerk:0…6` 2,2×2×1,6 (z −37,4); Yunanca kapı harfleri ve levha yazısı aynen; `nihat` (12,5;0;−31,2).
- **Zindan:** CELL_START (−19,4;0;−26), iç 4×3,2×6,4, parmaklık x −17,4, kapı aralığı z −26 ± 0,8, NIKO_CELL (−15,8;0;−26).
- **Arşiv (10a, kendi yereli):** oda x ±9, z −13…9, boy 7; TABLE (0;0;−2) çarpışma 3,2×0,9×1,6; raflar kırmızı (−6,2;·;−8), mavi (0;·;−10,6), yeşil (6,2;·;−8), 3×3,2×0,8, katlar 0,9/1,8/2,7, **renk levhaları okunur kalır** (bulmaca); etkileşim `shelf_<id>` 3×3×1,4, `table` 3,2×1,2×1,8; FORM_AT (−8,8;2,2;−2); HEN_AT (0,6;3,53;−10,2) rafın üstü.
- Bütün çarpışma kutuları, kişilerin yeri, replik, ses, denge aynen. Yeni kod `scripts/world/ist/bizans_ic_kit.gd` (`class_name` yok, `preload`); eski işlevde yalnız çağrı. Model yoksa eski hâl kurulur.

## Kare aracı ve sekiz kare
`tests/_cevre/bizans_kare.{gd,tscn}`; göz y 1,62, fov 72, 1600×900. İlk iş bugünkü sekiz kare + başlangıç notu.
1. `huzur` (−22,6;−14) → (−31;1,4;−14) · 2. `huzur_yan` (−24;−19) → (−30;2;−13) · 3. `elcilik` 23. bölüm, (−21,4;−14,3) → (−29,6;1,5;−14) · 4. `arsiv` 10a (0,8;1) → (0,6;3;−10,6) · 5. `arsiv_giris` 10a (0,8;1) → (−0,2;1,5;9) · 6. `kancilarya` (0;−31,2) → (12;1,6;−33) · 7. `theodoros` (11,6;−36,8) → (12;1,3;−38,8), oyuncunun masanın önündeki duruşu · 8. `zindan` (−19,4;−26) → (−15,8;1,5;−26).

## Denetim ve bütçe
- Bugünkü çizim: huzur 1.820 (en çok 1.960), arşiv 565 (en çok 750); üçgen huzur 3,7 milyon, arşiv 330 bin. Hiçbir karede çizim artmaz; iç mekânlar ≤ 250 bin üçgen; paket ≤ 45 MB.
- Her gönderimden önce: PARSECHECK PASS; 6 (`=byz`, `=byzfail`, `=byzclimb`), 7 (`=byzcell`, `=byzniko`), 9 (`=cell`), 10a, 10h (`=save`, `=open`), 12b, 13 (`=city`), 23 (`=osm`), 24, 25, 44b `--autotest` PASS, SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0.
- Işık: gölge kuran ışık ayrı geçişte sRGB'de toplanır, `dis_isik.gd` düzeltir; ALBEDO/EMISSION'a doğrusal değer yazma. Godot 4.4.1; ilk iş `--headless --import` (`assets/audio/voice` için geçici `.gdignore`, KAYDETME). Blender: `pip install bpy==5.3.1 numpy scipy pillow`.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, ücretli hizmet, hazır model/fotoğraf; `*.import` (kendi eklediğin modelinki hariç), `_Color_*.jpg`, izlenmeyen `.uid` kaydetmek; **denetim gevşetmek ya da susturmak**; KUTU (ilkel kutu/prizma/silindir görünen herhangi bir şey); havada duran herhangi bir şey; görsel indirim; ikinci bir görsel dil. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_f2/durum.md` (ilk satır `# F2 durum: SÜRÜYOR` / `BİTTİ`; her adımda UTC saat, ne bitti, puanlar, hâlâ kötü olan); kareler `docs/_kanit_f2/kare/turN/`; `rapor.md` (ölçüler, puan tablosu, dürüst "hâlâ kötü"); kaynak betikler `docs/_ajan/blender/bizans/`. Sahte ölçüm yazma; kötüyse kötü yaz.
