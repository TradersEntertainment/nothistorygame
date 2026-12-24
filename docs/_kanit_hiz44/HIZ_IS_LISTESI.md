# g_deri dışındaki hız işleri (HIZ 44'ün konusu dışında kalanlar)

**Kısa yanıt: bu liste 26'yı 60 FPS'e çıkarmaz.** g_deri 0,3 katına inse 26 ~19 FPS olur; listenin tamamı eklenince 22–27 FPS (hesap). 3 ve 12, g_deri düzelince 60'ı geçer. 43o 40–47 FPS'te kalır. 18b, 23, 31o ve 17 için g_deri payı ölçülmediğinden söz verilemez.

Kaynak: `b44/scripts` (`wip/birlesik44`, yalnız okundu), dört okuma raporu (`a.md`–`d.md`) ve denetçi hükümleri. Dört alanın dördünün de hükmü var; "denetlenmedi" bulgu yok. Yollar `scripts/` altındandır.

**İşaretler:** **Ö** = gerçek Windows ölçümü (`tablo.md`, `dokum.md`). **H** = hesap (sayı × birim süre; ±%50 yanılabilir). **T** = tahmin. **Y** = yapı makinesi günlüğü (Linux, paylaşımlı; Windows süresi değildir). `dokum.md` sayılarında ölçücünün %12–15 yükü vardır.

## 1. Hangi bölüm ne kazanır

### Oturmuş kare (açılış takılmaları hariç)

| Bölüm | Bugün, orta kare | g_deri 0,3 katına inerse | Bu listenin kazancı | İkisi birlikte | 60 FPS? |
|---|---|---|---|---|---|
| 3 | 22,1 ms Ö | 12,9 ms, 78 FPS H | 0,3–1 ms T | ~12–12,6 ms | Evet |
| 12 | 16,5 ms Ö | 8,0 ms, 125 FPS H | 0,3–0,8 ms T | ~7–8 ms | Evet |
| **26** | 87,6 ms Ö | 52,7 ms, 19 FPS H | 7–15 ms H/T | 38–46 ms, 22–27 FPS | **Hayır** |
| **43o** | 34,6 ms Ö | 27,3 ms, 37 FPS H | 2,5–6 ms H | 21–25 ms, 40–47 FPS | **Hayır** |
| 18b | 40,2 ms Ö | payı ölçülmedi | 2,5–6 ms H | söylenemez | Zor: yalnız çizim 13,6 ms Ö |
| 23 | ~50 ms Ö (ilk 10 sn ~190) | payı ölçülmedi | 1–3 ms T | söylenemez | Söylenemez |
| 31o | ~19 ms Ö (ilk 5 sn 124) | payı ölçülmedi | 0,3–1 ms T | söylenemez | Olası |
| 17 | 23,6 ms Ö | payı ölçülmedi | bulgu yok, okunmadı | söylenemez | Önce döküm gerek |
| 28o | 16,4 ms Ö | payı ölçülmedi | özel bulgu yok | söylenemez | Sınırda |

Hesap: yeni kare = orta kare − 0,7 × g_deri payı (kapat-ölç: 3'te 13,2, 12'de 12,2, 26'da 49,9, 43o'da 10,4 ms Ö).

### 26 için 60 FPS'e giden yol (hedef 16,7 ms)

| Kalem | Bugün | g_deri 0,3 | + bu liste | + dış kod da C++ (0,3 varsayımı, T) |
|---|---|---|---|---|
| g_deri | 49,9 Ö | 15,0 H | 15,0 | 15,0 |
| Person, Rig, temas gölgesi, ışık | 14–16 Ö | aynı | 10–13 | 3–4 |
| Dövüş kodu (assault, battle_extras, siege_chaos, chapter26) | 8–12 H | aynı | 4–6 | 1–2 |
| Çizim (işlemci) | 6,4 Ö | aynı | 3–6 | 3–6 |
| Açıklanamayan (fizik, motor, öbür kod) | 3–15 (çıkarma) | aynı | aynı | aynı |
| **Toplam** | **87,6 Ö** | **52,7 → 19 FPS** | **38–46 → 22–27 FPS** | **25–42 → 24–40 FPS** |

- g_deri tümden sıfırlansa bile kalan 37,7 ms = 27 FPS. Yayındaki sürüm de aynı şeyi söylüyor: 43,5 ms'nin yalnız 2,9'u g_deri (Ö).
- Toplamlar 52,7 ms'den çıkarılarak bulundu; satırların uçları aynı anda gelmez. "Açıklanamayan" iki yoldan hesaplandı (kapat-ölç farkı ve `dokum.md`'nin ~30 ms'si), aralık bu yüzden geniş.
- 60 için, açıklanamayan 3 ms'de kalırsa bile, g_deri'ye 2–7 ms kalıyor. Yani 0,3 değil **0,05–0,15 kat** gerekir (H). HIZ 44'ün bugünkü oranları 0,23–0,38 (paylaşımlı Linux; Windows'ta ölçülmedi).
- Kurallar içinde kalan ek yollar, hepsi **denenmedi**: (a) `tools/hiz` çeviricisini Person, Rig, temas_golge, assault, battle_extras ve siege_chaos'a genişletmek; (b) C++ poz hesabını kişi kişi iş parçacıklarına bölmek, düğüm yazımını ana parçacıkta tutmak; (c) açıklanamayan 3–15 ms'yi dökümle bulmak.
- Fizik 60 Hz: 87,6 ms'lik karede ~5 adım, 16,7 ms'de 1 adım çalışır. Bu pay kare hızlandıkça kendiliğinden küçülür; büyüklüğü ölçülmedi.

### Takılma ve yükleme

| Yer | Bugün | İşler |
|---|---|---|
| 23 ve 31o, ilk 10–15 sn | 190 / 124 ms orta kare Ö | C1–C5 |
| İlk koşunun takılma payı (17 sn'de) | 43o 9,3 · 23 5,5 · 3 5,0 · 31o 4,8 sn H (`tablo.md`'den) | C6, D4 |
| 13:city geçişi | 42–44 sn Ö (bot kipi) | D1–D3, C8 |
| 23 ve 31o yüklemesi | 63–64 sn Ö | D1–D3 |
| 26 dalga başı | 0,46–0,84 sn üst sınır H | C7 |

## 2. Sıralı işler

**Ortak doğrulama.** Süre: gerçek Windows'ta `araclar/zamanla.py`, önce ve sonra. Sonuç: sabit tohum ve sabit adımla döküm karşılaştırması. **Tuzak:** yüz tohumu ve evreler `get_instance_id()`'den geliyor (`hiz.md`); düğüm sayısını değiştiren her iş (B1, C, D) kimlikleri kaydırır ve yanlış fark gösterir, evreler `tests/_hiz44/kimliksiz.py` ile sabitlenmeli. `person.gd` ve `unclip.gd`'ye dokunmadan önce HIZ 44'e sorulmalı.

### A. Sonucu birebir aynı bırakanlar (önce bunlar)

- **A1. `npc/person.gd:1329` `_clear_way`.** `_cekilir` (1354) uzaklıktan önce soruluyor. Yükseklik, uzaklık ve yön sınaması öne; `_cekilir` en son, ama `_itis_kis` ile `_yana_it`'ten önce (kişi kendisini de orada eliyor). At araması (1293) `_enter_tree`'de saklansın. 26: 2,96 ms Ö, kalan ~1 ms H. Risk: çok düşük, gezme sırası korunur. Doğrulama: 17 ve 26'da 60 sn kişi konumu, fark 0.
- **A2. `world/ist/sur_set.gd:429` `gecisler()`.** Hendekteki her zemin sorusunda ~20 sözlük yeniden kuruluyor; çağıranların hepsi yalnız okuyor. Sonuç ve hendek/teras yükseklikleri bir kez saklansın, `saglam_yap()` ve yeniden kurulumda silinsin. 26: 1,2–2,2 ms H. Risk: çok düşük. Doğrulama: 10 000 rastgele (x, z), eski ve yeni `zemin_y` bit aynı; 20, 22o, 26, 37o.
- **A3. `world/world_walk.gd:344` `_sync_step`.** Her fizik adımında 400 şekil yoklanıyor (18b, 43o, 31o Eyüp). `_process`'e alınsın; tur 1 sn'ye yayılsın; görünürlük kaynak başına bir kez sorulsun; FallenCity'nin var olan `sync` çağrısı kalsın. Bugün 2,5–5,8 ms H; kazanç 1,5–5 ms T. Risk: düşük, yavaş tarama kaldırılmamalı. Doğrulama: gizlenen evin çarpışması en geç 1 sn'de kapanır.
- **A4. `level/siege_field.gd:241` `surf` (çağıran 1182).** Uzak 54 asker her kare 162 `ground()` hesabı yapıyor. 57 × 37 köşe `PackedFloat64Array`'e yazılsın (32 bit yuvarlama konumu değiştirir). `flat_rects`, `flat_blend`, `flat_y`, `blend_rects` ya da `world_on` değişince yenilensin. 18b, 43o: 0,6–1,1 ms H. Risk: düşük. Doğrulama: 10 000 noktada eşit.
- **A5. `level/assault.gd:380, 491` ovadaki 250 koşan.** Parça boyları ve yönleri kurulumda (343) bir kez, ağ kutusu poz başına bir kez hesaplansın; türlü veri. Toplam 2,5–3,5 ms H, kazanç 1–1,7 ms T. Risk: hazır yön ~1e-6 rad sapabilir. Doğrulama: 1000 karede 250 dönüşüm, en büyük fark < 0,1 mm.
- **A6. `level/siege_chaos.gd:247–309`.** 96 koşan üç poz ağının üçüne de yazılıyor. Assault'taki sıkı yerleşim (`assault.gd:448`) ve `visible_instance_count` buraya da. Örnek başına renk ya da veri varsa birlikte taşınsın. 26: 0,4–0,6 ms T, gizli köşe işi ayrıca. Risk: düşük. Doğrulama: kare farkı 0.
- **A7. `level/assault.gd:591–775` tırmananlar.** Merdivene göre üçerli liste, `CLIMB.of` saklansın, `GDERI_FXB0` (719) bir kez okunsun. Canlı değer okunmalı, `rng.randf()` sırası korunmalı. 26: 0,3–0,6 ms T. Doğrulama: 60 sn `t`, `a`, `fall` dökümü bit aynı.
- **A8. `chapter26.gd:2727` dalga saldıranları.** `soldiers` kümesi kare başına bir kez; uzaklık görünürlükten önce; `dx` her adımda yeniden okunsun (kayma birikiyor). Yalnız yaklaşma sırasında (9–22 sn) 0,6–1,2 ms T. Doğrulama: konumlar bit aynı.
- **A9. `level/walker.gd:146, 215`.** Yatay uzaklık, görünürlük ve `lying`'den önce. 23: üst sınır 6 ms/kare, 16,7 ms'lik karede 1,7 ms H. Izgara gerekmez. Doğrulama: 60 sn konum, fark 0.
- **A10. `npc/unclip.gd:281, 325, 824`.** `standable` sonucu (katı, şekil, kare; fizikte ayrıca fizik karesi) anahtarıyla saklansın; üç aday dizisi birleştirilmeden gezilsin; ters dönüşüm kayıtta tutulsun. Canlı dönüşüm denetimi kalmalı (yükselen dolgu). 26: `mesh_floor_y` 1,56 + `floor_hit` 1,38 ms Ö; kazanç 0,7–1,4 ms T. Bir bölümü g_deri payının içinde, C++ sonrası küçülür. Doğrulama: iki sürüm yan yana, fark 0; VISAUDIT float.
- **A11. `level/battle_extras.gd:497–539` peribolos.** Sorgu nesneleri bir kez kurulsun; üç `push`'un komşuları bir kez toplansın, üç hesap ayrı kalsın. 19 koşanda toplam 1,1–1,5 ms H, kazanç 0,3–0,6 ms T. Doğrulama: koşan dökümü bit aynı, 26 VISAUDIT ve WALKTHRU.
- **A12. Küçükler.** `chapter26.gd:225` `_ic_ice_ayir`: konumu bir kez oku, itilince güncelle, çift sırası aynı (6–9 ms'lik tek kare, üst sınır H). `npc/reserve_loop.gd:41`, `spear_loop.gd:47`, `archer_loop.gd:22`: bulunan eşyayı sakla ve doğrula, yoksa her kare yeniden ara. `npc/rig.gd:2296–2318`: model takılıysa göz ve kaş düğümüne yazma. `npc/person.gd:1232`, `npc/soldier.gd:312`: ağız ölçeğini yalnız değişince yaz, `LipSync` ve `randf` çağrıları kalsın. 26: toplam 0,7–1,4 ms T.

### B. Kare karşılaştırması isteyenler

- **B1. Oklar: `level/assault.gd:1433, 1469, 1504, 1600`; ayrıca `npc/archer_loop.gd`.** Her ok 18 sn duran ayrı düğüm; birikince ~940 (H). 8 m'lik hücre başına MultiMesh, ortak alev ağı; `rng` sırası aynı. Tavan 3–4,5 ms H; kadrajdaki pay ölçülmedi, 0,5–3 ms T. Risk: ışık nesne başına seçiliyor, tek büyük ağ gece aydınlanmayı değiştirir; `victory()` temizliği uyarlanmalı. Doğrulama: ok sayısı ve dönüşümü eşit, gece karesi farkı.
- **B2. Temas gölgesi: `npc/temas_golge.gd:143–230`.** Lekesi ekrana giremeyecek kişide ayak, gövde ve duvar işi atlansın. Pay 3 değil en az 4,5 m (duvar gölgesi); `_zemin_rengi` herkes için sürmeli (ortak harita, tek ışın hakkı); ayna kamerası da sayılmalı. 26: 3,44 ms Ö, kazanç 0,8–1,7 ms T. Doğrulama: 12 ve 26'da aynı kamera yolunda piksel farkı.
- **B3. Küçük ve en son.** Plan taramaları (`sehir.gd:771`, `ordugah_yonetici.gd:195`) kamera hiç kıpırdamadıysa ve kuyruk boşsa atlansın: 23'te 0,7–1,1, 31o'da 0,3–0,4 ms H (saniyede 4 plan × 3,4–5,5 ms). `hayat_yakin.gd:282, 706`: evler hazır dizide. Köprü (`chapter18b.gd:98`) ~0,2 ms H, 26 donanımı en çok 0,34 ms H. Birleştirme `bake_static`'in bugünkü hâliyle yapılamaz (bkz. 4).

### C. Takılmalar

- **C1. `world/ist/hayat_yakin.gd:554`.** 44 gövde oyunda iki karede bir kuruluyor (gövde 6–17 ms, kod yorumu). Bölüm kartı ekranı karartmışken karede 8 kurulsun (`city_life.gd`'deki kapı); 6 karede biter (H). Hepsi yüklemeye alınmasın: önbelleksiz ilk açılış saniyelerce uzar. Doğrulama: ilk görünen karede `_built == agents.size()`.
- **C2. `world/ist/mahalle_doku.gd:1152–1214`.** Hücre tek işte: 118–243 ms Y. Öğe öğe kur, sonra pişir, sonra çarpışma; eski hücre yenisi bitince silinsin. Doğrulama: üçgen sayısı ve kutu eşit.
- **C3. `world/ist/ordugah_yonetici.gd:265`.** Kanat başına 330–1076 ms Y. Yerleşim önbelleği; anahtar kanat × lod × gece × tohum × kod sürümü. `K.zemin`, `K.filtre`, `K.gece` durağan: iş parçacığına olduğu gibi verilemez. Kanat ancak bütünü bitince "kurulu" sayılsın. Doğrulama: çadır dönüşümleri eşit.
- **C4. `world/ist/sehir.gd:743–768`.** Sur penceresi 63 ms, başka kanıtta 136–158 ms Y; bütçe 6 ms. Kuleler tek tek farklı: bellek önbelleği ilk kurulumu ucuzlatmaz, disk önbelleği ya da dilimleme gerekir.
- **C5. Ortak kare bütçesi (C2–C4'ten sonra).** Yedi kuyruk ayrı ayrı harcıyor, tavan ~37,5 ms H. Tek başına yetmez: ağır işler bölünmeden 190 ms'yi açıklamıyor.
- **C6. Gölgelendirici ısıtması: `world/shader_warmup.gd:48`, `autoload/game_state.gd:1192`.** Perde kalktıktan sonra çalışıyor; 3, 23 ve 31o açılışında hiç yok. Perdenin ortak yerine alınsın; lamba, gölgeli lamba ve parçacık eklensin. Risk: perde uzarsa kart ve ilk replik altında geçer, akış perdeyi beklemeli. Önce parti süresi yazdırılmalı.
- **C7. Toplu doğuş: `chapter26.gd:800`, `combat/wave_runner.gd:47`.** Yer ve rastgele sıra bugünkü karede hesaplansın, askerler karelere yayılsın; `Soldier._count` ve `soldiers` kümesine giriş anı korunsun. `chapter26o.gd:324`'te çağıran listeyi hemen düzeltiyor, orada olduğu gibi yapılamaz. Doğrulama: yüz, model ve yer aynı; belirme karede görülmemeli.
- **C8. `autoload/game_state.gd:1173`.** Perde, kişiler giyindikten sonraki kareye kadar kalsın. Kareyi kısaltmaz (4,5–5,5 sn Y), yalnız donmayı örter.
- **C9. Düşük öncelik.** `level/zemin.gd:742` hücre üretimi süreyle sınırlı (iş parçacığı olmaz, fizik ışını atıyor). `world_walk.gd:74` kurulum önbelleği şekil → kaynak eşlemesini de saklamalı. `level/drone_defense.gd:65` 43o'da yalnız dron alçalınca. `unclip.gd:765` 10 sn'de bir 30–40 ms (kod notu).

### D. Yükleme süresi ve kararlılık

- **D1. Anıt katmanları: `world/ist/sehir.gd:1517`, `world/world1453.gd:449`.** Her açılışta 11,9–20,2 sn Y. Öge başına disk önbelleği; imzada betik ve arazi özeti (bölüm yamaları araziyi değiştiriyor).
- **D2. Uzak ordugâh, 25 ağ: `world/ist/ordugah_yonetici.gd:30–172`.** 9,7–18,7 sn Y. Aynı önbellek; anahtar plan + arazi + gece. HIZ 44'ün `13ab3c050` ve `6fc95bd4e` kayıtları 13'ün ordugâhına değiyor, önce bakılmalı.
- **D3. Uzak siluet: `sehir.gd:608–673, 2140`.** 5,2–9,7 sn Y (yerleştirme dahil). `_yukari_normal` ayrıntı düzeylerini atıyor: düz katmanda `generate_lods` hiç çalışmasın.
- **D4. Karakter ağları: `npc/g_deri.gd:2804`.** Soğuk açılışta 3'te ~11–12 sn Y. Ağlar pakete konsun; başsız üretilemez, pencereli koşu gerekir. Dosya HIZ 44'te.
- **D5. Çıkış çökmesi (hız değil).** Önce `npc/char_kit.gd:679` durağan Mutex ve `mahalle_doku.gd` görevi beklensin; sonra çıkış sayımı. Windows'taki rc=139'un kökü olduğu kanıtlı değil.
- **D1–D4 doğrulaması:** önbellekli ve önbelleksiz ağların köşe, normal ve renk md5'i aynı; betik değişince eski dosya okunmaz.

**HIZ 44'e not:** `_kaydet` (`g_deri.gd:690`) yalnız güncellenen karede çağrılsın (`poz_aktar` yolu hariç); kare içindeki `OS.has_environment` satırları (7488, 14520, 19035, 8411, 13373, 13398, 13670, 13810, 14264, 17098) bir kez okunsun.

## 3. Önce masaüstünde ölçülecekler (istek 10'a eklenmeli)

1. **26:** `Assault._update_runners`, `_update_climbers`, `_update_stuck`, `_update_flying`; `BattleExtras._process`; `SiegeChaos._process`; `SurSet.zemin_y`; `chapter26._process`, `_kamera_bekci`. Yanında karedeki fizik adımı ve süresi, saplı ok sayısı, kadrajdaki ok sayısı. Açıklanamayan 3–15 ms ancak böyle bulunur.
2. **26, en uzun kare (476 / 345 ms):** kare damgası; dalga doğuşu mu, gölgelendirici mi.
3. **18b, 23, 31o, 17, 28o:** g_deri kapat-ölç. Bu sayı olmadan bu bölümlere hedef yazılamaz. 17 (39 FPS) için ayrıca tam döküm; hiçbir okuma alanı 17'ye bakmadı.
4. **18b, 43o:** `WorldWalk._sync_step`, `SiegeField._update_walkers`; 43o'da `camp_day.gd` parça ve çizim sayısı.
5. **23, 31o:** ilk 20 sn'de kuyruk başına süre; oturmuş hâlde `Walker._physics_process`, `sehir._plan`, `hayat_yakin._process`.
6. **26, 23, 3:** görüş dışı ama 24 m içindeki kişi (B2) ve tümüyle gizli kişi sayısı. Gizliyi uyutma işi bu sayıya bağlı; bugün önerilmiyor.
7. **3, 23, 43o ilk koşu:** gölgelendirici önbelleği dolu, `user://` boş; sonra tersi. `FORCE_WARMUP` ile parti başına süre.
8. **13:city, 23:** `ISTONPISIR`, `ISTORDU`, `ISTSEHIR2` satırları Windows'ta; 13'te oyuncu kipinde gerçek bekleme.

## 4. Reddedilenler

- **Gizli bebeği (Rig) seyrek çalıştırmak.** Model bebeğin gövdesine bağlı; uzaktaki duran kişi sağa sola seğirir.
- **Bebeğin ayak IK'sını kapatmak.** Leğen inişi modele yansıyor; eğimde ve molozda gövde yüksekliği değişir.
- **Işık taramasının bütçesini küçültmek ya da yeni düğümleri ertelemek.** Işık ve eşya gölgesi geç gelir, görüntü değişir. 26'da kazanç da neredeyse yok.
- **Yeni düğümlerin ışık işine ağ önbelleği.** Yük ölçülmedi, tekrar zaten önleniyor.
- **Gemi filolarını dilimlemek.** İlk 7 karede, kararmış ekranın altında bitiyor.
- **13'ün şehrini garaj sahnesinde hazırlamak.** Asıl süre sahne ağacına bağlı; öne alınabilen okuma ~1,5 sn Y. D1–D3'ten sonra yeniden bakılır.
- **117 durağan kaynağı çıkışta boşaltmak.** Kanıt zayıf; önce D5.
- **Koridor önbelleği (peribolos, 0,25 sn).** Araya giren katıyı geç görür, davranış değişir.
- **`bake_static`'i olduğu gibi kullanmak.** Renk açılır, UV düşer, yürünmez olur, `Stage._engel` bozulur.
- **GDScript'te `MultiMesh.buffer`'a toplu yazmak.** 250 × 12 sayı, 250 çağrıdan pahalı olabilir; yalnız C++'ta anlamlı.
- **Kişi, üçgen, gölge ya da efekt azaltmak; duran kişiyi 30 Hz'e düşürmek.** Kural gereği öneri değil.
