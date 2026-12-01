# G26b — DÜZELTMELER (danışman incelemesi, kod okuması, 1 Aralık 14:40; görev yazısıyla çelişirse bunlar, bunlarla KARARLARIM çelişirse KARARLARIM geçerli)

Satır numaraları: `m26:` önekli olanlar `origin/wip/mekan26`, ötekiler taban (`wip/ist2-birlesik` = f08281d9f).

## Faz 0: birleştirme, paket, ölçü
1. **Paket dalları.** `wip/gsur-paket` yok (sur kiti `gmekan-paket`'te). Fetch: `git fetch origin wip/mekan26 wip/gmekan-paket`. Faz 0'ın ilk çıktısı "pakette var / yok" tablosu; yok olan madde "model bekliyor" diye kapanır, yürütücü durmaz.
2. **`mekan26` birleştirmesinde izlenen iki `.uid` çakışır** (`scripts/npc/g_deri.gd.uid`, `g_deri_esleme.gd.uid`, "added in both"): tabanın sürümü alınır (`git checkout --ours`). Birleştirmeden hemen sonra parse + Bölüm 9, 12, 3, 10a tek koşu.
3. **`GModel` yalnız `assets/models/g/katalog.json`'u okur** (`gmodel.gd:20`, `var_mi` `:82-86`); model yoksa `koy()` sessizce null döner (`m26:gmodel.gd:540-542`). Paket yeni kayıtları doğrudan `katalog.json`'a aynı şemayla yazar (benden). Yürütücü Faz 0'da `var_mi` false dönen her adı listeler.
4. **Gerçek ölçü.**
   - Katalogda her yeni kayıtta `gercek: {"boy", "uzun", "kisa"}` (m) ve `ref` (`"boy"` ya da `"uzun"`) olacak (benden).
   - Kod: tek yardımcı `GModel.gercek_hedef(ad, ek := {})` → `{"uyum": "olcek", "olcek": ref_m / kutu(ad).size[ref]}`. Yerleştirmelerde `ayak`/`boy` sığdırması kullanılmaz; G26'nın devleştirmeleri buradan (`m26:camp_day.gd:945` otağ, `m26:otag_hall.gd:227` ibrik).
   - `olcum.md` sütunları: katalog gerçek ölçü, ölçekli model kutusu, eksen başına sapma %. Sapma > %15 ise "yeniden üret".
5. **Oyundaki referans boylar:**
   - bebek tepe ≈ 1,78 m (`person.gd:184`); oyuncu gözü 1,62, kapsül 1,75 (`player.gd:15,163`);
   - G27 model tepesini bebek tepesine eşitliyor; cetvel bebektir;
   - Büro oda kapısı 1,4 × 2,3 (`bureau.gd:891-899`), koridor kapıları 1,04 × 2,34 (`:1470-1471`), masa üstü 0,82 (`:1007`);
   - poterna 1,4 × 2,3 (`surlar.gd:43-44`);
   - sur merdiveni basamağı 0,26 m ve değişmez; "basamak 0,15–0,2" yalnız yeni modellerin kendi basamağı.
6. **İzinli dosyalar:**
   - `scripts/world/`: `gmodel*.gd`, `world1453.gd`, `world/ist/gorsel_dil.gd`, `sehir.gd` (yalnız G-model eşleme kısmı), `guneybati.gd` (köprü), `ordugah_cadir.gd`, `ordugah_oba.gd`, `ordugah_otag.gd`;
   - `scripts/level/`: `camp_day.gd`, `camp.gd`, `night.gd`, `scenery.gd`, `dressing.gd`, `zemin.gd`, `otag_hall.gd`, `bureau.gd`, `edirne_yard.gd`, `garage.gd`, `hardware_store.gd`, `street2026.gd`, `land_walls.gd` (yalnız `build_great_gun`, `:1135-1190`), `bogaz.gd` (yalnız top, `:353-360`);
   - bölümler: `chapter10a.gd`, `chapter21o.gd`, `chapter5.gd` (yalnız minibüs, `:197`), `chapter10.gd` (yalnız otağ perdesi, `:196-199`);
   - yeni: `scripts/level/mekan_doku.gd`, `tests/_mekan26b/`, `docs/_kanit_mekan26b/`; `tests/run_tests.sh` yalnız ekleme.
   - **Yasak:** `scripts/npc/`, `scripts/player/`, `combat/`, `level/items.gd`, `level/props.gd`, `cannon_crew.gd`, `chapter17o.gd`, `chapter18b.gd`, `arena.gd`, sur dosyaları (bu turda sur yok, KARARLARIM 1).

## Ordugâh
7. **Otağ yuvarlak olmalı.** Oyunun otağ mantığı yuvarlak:
   - çarpışma r 7,05 (`m26:camp_day.gd:953`);
   - Bölüm 25 silindiri r 7,15, dinleme halkası 7,7, nöbetçi turu 10,6 (`chapter25.gd:15-16,136`);
   - kapı z +7,05…+9,2 (`chapter10.gd:193-199,644-648`);
   - v2 R 8,5, alem (0; 11,7; 0) (`ordugah_otag.gd`);
   - iç R 9 (`otag_hall.gd:6`).
   Yuvarlak `otag3` gelir (KARARLARIM 2). Çarpışma silindiri, kapı z +7,0 ve Bölüm 25 halkaları değişmez. `chapter10.gd` perdesi modelin kapı boyuna iner. v2 otağı aynı modeli alır; alem noktası `FLIGHTCHECK` ile sınanır.
8. **Çadırların beş kancası var:** `Night.tent` (`m26:night.gd:191-194`), `Scenery.CAMP_MODEL` (`m26:scenery.gd:233`), `ordugah_cadir.gd` `GM_TEK`, `ordugah_oba.gd` `GM_CADIR`, `CampDay._build_tents`.
   - `Night.tent` 1,6–3,4 yarıçapla çağrılıyor. `asker_cadiri2` yalnız çap 3,4–4,6 m (r 1,6–2,1) aralığında, ölçek [0,85; 1,15]. Daha büyükte `ordugah_cadir_buyuk`/`cadir_subay` (kapısı ≤ 2,5 m ise). Çarpışma değişmez.
   - Sırık demetli model (olası `cadir_koni`) beş kancanın hepsinden çıkar.
9. **Kopya ve çeşit.**
   - Kural kahraman eşyalar içindir (sancak, tuğ, ocak, top, tezgâh, araba, şömine). Çadır ve örtüde "aynı türden yan yana ≥ 3 ise dönüş farkı ≥ 30° ve iki renk tonu".
   - `coklu`'ya `renkler: Array` (`use_colors`, `vertex_color_use_as_albedo`). Tekil modelde `hedef["ton"]` → `_mat_of` kopyasında `albedo_color` (önbellek anahtarına).
   - Yol sancakları sırası: `sancak2` kırmızı, `tug2`, `sancak2` yeşil, boş.
10. **Yol sancağı ve VISAUDIT.** x ±2,8 hattında bayrağın alt ucu ≥ 2,2 m olsun ya da orada yalnız `tug2` (Bölüm 11'de konuşanı örtüp VISAUDIT düşürmüştü). Bölüm 9, 10, 11, 25 ilk koşuda VISAUDIT'e bak.
11. **Avrupalı asker:** `camp_day.gd:27` `CAMP_PEOPLE` beşinci kayıt `"hat": "helm"` → `"bork"`. Kanıt `GDERI=0` ve `1`.
12. **`urban_firin` (5 × 6 m) yerleşime sığmaz.**
    - Ordugâhta ocak `c + (−5,6; 0; 2,8)`, kutu 2,4 × 1,6 × 2,4 (`m26:camp_day.gd:669-712`): körük, kalıp, Urban ve örs 5 m'lik ayak izinin içinde.
    - Ocak kuzeye ve batıya, oynanış dikdörtgeninin dışına kayar; çarpışma modelin ayak izine. Kalıp → `urban_kalip`, ağızdan 3–4 m. Urban, örs, körük ve `foundry` sabiti birlikte taşınır; aşınma maskesi (`:1222`) de.
    - Edirne'de bir `urban_firin` + bir `urban_kalip`. Bölüm 6, 7, 9, 11, 34o autotest + VISAUDIT.
13. **Büyük top, oyun boyunda** (KARARLARIM 4).
    - Ordugâh topu `m26:camp_day.gd:612-660`; `fire_cannon` ağzı `+z 3,4, y 1,3` (`:743`); `"Crack"` (`:765`).
    - `land_walls.gd:1137-1139` `"Carriage"`/`"Pivot"`; `edirne_yard.gd:362-380` `"Shahi"/"Pivot"/"Body"/"Muzzle"`, `touch_hole` (`CannonCrew`'un kurdukları G28'in).
    - Namlu bugünkü boyuna ve eksenine ölçeklenir. Düğüm adları ve yerleri değişmez; çatlak kutusu `GModel.yuzey_y` ile yüzeye.
14. **Minyatür çadır, turuncu topak.**
    - Faz A'nın ilk işi: `tests/_mekan26/kare.gd` `M26DOKUM` ile karedeki `gm:` adlarını çıkar, kusuru adla eşle.
    - Kaynak adayları: `Zemin.Ortu` 13 türü (`m26:zemin.gd:612-624`), `Scenery.camp_clutter` (`m26:camp_day.gd:1080-1093`), `Dressing.hay/firewood`, 21o `lagim_toprak_yigini`.
    - Turuncu örtü türü `Ortu.MODEL`'den silinir (`tas_grubu_gri` yerine geçer).

## Anıtlar
15. **Köprü.**
    - `sehir.gd:316-318`: `gm` varsa `build_kopru` hiç çalışmıyor. Su (`guneybati.gd:841`), rampalar, korkuluk çarpışması ve `climb`/`perch` kayıtları gidiyor.
    - Köprü `BILESIK` kalıbına (`sehir.gd:319-323`, `_gm_govdesiz`): `_b_kopru` çalışır, yalnız görünen gövde çizilmez, model `kabuk: true`.
    - Açıklık ekseni eski `span`, güverte üstü y = `dh` (1,6 m; `yuzey_y` ile). `tas_kopru2` gelmediyse su yine geri gelir (eski eşleme `ESKI_CIKAN`'a).
16. **Şehir anıtları yuva ölçüsüyle.**
    - Anıtlar `GModelEsleme.ESLE` `ayak`/`boy` yuvasına oturur (`m26:gmodel_esleme.gd:23-66`).
    - Tekfur: `uyum: "boy", boy: 19,4`, yatay `ofs` kule tarafının tersine; `YER` kaydı kaydırılmaz; avlu duvarı `BILESIK` ile eski kurucudan.
    - Ayasofya ve Aya İrini: eski modelin çıkan boyu `GModel.donusum` ile okunur, yenisi en az o boya `uyum: "boy"`. Komşu taşması `CITYCHECK` ile.
    - `olcum.md`'de anıtlar için "yuva / model oranı / çıkan ölçek".
17. **Eşleme kimlikleri** KARARLARIM 9'da. Sonda aracına yeni adlar eklenir (GMSONDA `dokulu=0` yazıyordu).

## İç mekânlar
18. **Doku yolu.**
    - `BoxMesh` UV'si 3 × 2 atlas; `Props.mat` desenleri dünya üç düzlemli (`props.gd:48-49`); `buro_duvar_1977` dikeyde döşenemez.
    - Yeni `scripts/level/mekan_doku.gd`:
      - `mat(ad, karo_m, ton)`: toon, kontursuz, `texture_repeat`, önbellekli;
      - `duvar(parent, a, b, y0, y1, ad, karo_m)`: tek yüzlü dörtgen, UV metreyle;
      - `zemin(...)`.
    - Mevcut kutular çarpışma için kalır, ağı gizlenir.
    - Karo ölçüleri: kilim 2 m, ahşap 1,5, arşiv zemini 2, arşiv duvarı 2, Büro karosu 1 (kare 0,25–0,3), otağ kumaşı = pano eni.
    - `.import`: `mipmaps/generate=true`, `compress/mode=1`, `lossy_quality=0.9`.
19. **Otağ içi** (`m26:otag_hall.gd`):
    - **Mevcut durum:** 24 `BoxMesh` pano (`:78-90`), panoda süs kutuları (`:98-112`), tavan düz koni (`:124-131`), zemin levha + 3 kutu halı (`:164-173`), sarı silindir direkler (`:133-135`).
    - **Pano ve tavan:** pano başına tek dokulu dörtgen (`otag_kumas`); süs kutuları kalkar. Tavan `otag_tavan` (`uv1_scale.x` = 24).
    - **Zemin ve halı:** zemin `ahsap_doseme`/`kilim`; halılar `otag_ici_hali2` (kalınlık < 3 cm, yoksa dörtgen + `kilim`).
    - **Direkler:** ahşap desenli silindir.
    - **Fener:** zincir r 0,02, koni yüzeyine kadar; alt ucu 2,5 m (`:147-149` zincir tavana varmıyor).
    - **İbrik ve sedir:** ibrik 0,3 m, sehpa üstünde (`:227`). `sedir2` 2,0 × 0,8 × 0,3.
    - **Fatih ve taht:** iç içelik taht z'si ve minderle çözülür (`:247-248`); `Person` satırına dokunulmaz.
    - **Sınama:** `OtagHall` 10a ve 13'te de kuruluyor (`chapter10a.gd:21,430`); üçü birlikte sınanır.
20. **Arşiv (10a)** (`m26:chapter10a.gd`):
    - Zemin `"marble"`, duvar `"plaster"`: prosedürel desen var.
    - Raf yuvası 0,6 × 5,6 × 2,6 (`:139`): `rulo_rafi2` (2,2 × 1,2 × 0,4) yuva başına 2 × 2 (yan yana, iki kat), dönüş/sıra farkı.
    - Şamdan gerçek boyda (ayaklı 1,5 m, mum 0,15–0,25), ışık mum ucuna (`:197`). Tavan kandili ≤ 0,8 m, zincirli, alt ucu ≥ 2,6 (`:224-225`).
    - Belge panosu (`FORM_AT`, `:18`) rafsız duvara.
    - `SHELVES`/`SHELF_PLANKS` oynanış: plank yükseklikleri ve etkileşim kutuları değişmez.
21. **Büro.**
    - G26 renk satırı değiştirmedi. "Somon" büyük olasılıkla sis döngüsü (`bureau.gd:533-536`, 40 sn mor ↔ camgöbeği) ve kare aracının duvar saatiyle beklemesi (`m26:tests/_mekan26/kare.gd:33-35`). Önce `GMODEL=0/1` aynı karede, sis evresi sabit sınanır; fark yoksa madde "çekim farkı" diye kapanır.
    - Doku yalnız koridor duvarı (`_cor_wall`) ve zemininde (`_floor`, `:805`); ton `C_COR_WALL`/`C_COR_LOW`'a yaklaştırılır; lambri, bant, süpürgelik kutuları kalkar.
22. **21o ve 34o; 1, 5, 8.**
    - **21o:** `"dirt"`/`"rubble"` desenleri; kandil `duvar_kandili2` (0,25 m, 1,5 m'de).
    - **34o:** `kis_agaci_1..3` gerçek boy (6–8 m), gövde çarpışması yerinde, rastgele çekim sırası aynı.
    - **Bölüm 1, 5, 8** 2026'da geçer, 1977 değil.
    - **Garaj:** pano 0,6 m sola ya da yazılar sağa (`garage.gd:409`).
    - **Sokak:** eski direk gizlenir, yenisi aynı noktaya. Lamba boyu bina katlarına göre (bugün 5 m, `m26:street2026.gd:155-156`).
    - **Minibüs:** Bölüm 5 minibüsü `chapter5.gd:197` → `HardwareStore.build_van`. Yazı camdan gövde paneline (y ≈ 0,6–0,9; `m26:hardware_store.gd:134`).
23. **Soldurma.**
    - `albedo_color` yalnız çarpar, doygunluğu düşürmez.
    - Katalogda `doygunluk: 0..1`. `_mat_of`'ta bir kez `albedo_texture.get_image()` → HSV doygunluk çarpılır → `ImageTexture` (önbellek, mip'li). Dosya değişmez.
    - Yalnız turuncu/pembe işaretli modellerde; yükleme süresi ölçülür.

## Testler, kanıt, sıra
31. **Testler.**
    - `GDERI=1` listesi değişen kurucuların kullanıcılarını kapsar:
      - `CampDay`: 6, 7, 9, 10, 10b, 10z, 11, 13, 16, 24o, 25, 43o;
      - `OtagHall`: 10a, 12, 13;
      - `Bureau`: 3, 13, 14, 15, 17, 26, 27;
      - Bölüm 1, 4, 5, 8, 20, 21o, 26, 26o, 34o.
    - `tests/_mekan26b/testler.sh` (kopya, çıktı `docs/_kanit_mekan26b/testler/`); `KUMKATALOG` eklenir.
    - Yükleme eşiği KARARLARIM 11.
32. **Aynı açı.** G26'nın bakışları kayıtlı değil.
    - Bakışlar gözle yeniden kurulur ve `tests/_mekan26b/bakislar.tsv`'ye yazılır; rapor "yaklaşık aynı açı" der.
    - Araçta bekleme kare sayısıyla. Her bakışa ikinci kare: 1,78 m bebek modelin 1 m yanında; bölümde kişi yoksa aracın koyduğu çıplak `Person`.
33. **Ölçek istisna tablosu:**
    - gerçek ölçü: mobilya, çadır, sancak, tuğ, ocak, ağaç, lamba;
    - yuva ölçüsü: şehir anıtları;
    - oyun ölçüsü: toplar, oynanışa bağlı eşya, arşiv raf yuvaları, `Night.tent` yarıçapı, `Zemin.Ortu`.
34. **G27 ile sıra.** Ölçek kanıtı bebekle alınır. Faz D'de `origin/wip/aa27` `## Faz 0: TAMAM` ise birleştirilip `sahip_*` ve otağ/arşiv kareleri `--gderi=1` ile yeniden çekilir; değilse rapora not. G26b G27'yi beklemez.
