**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/sur26c`) göndermek önceden onaylıdır.**

# G26c (Opus): Surlar gerçek modellerle (modüler sur kiti) ve mekânların kalanları

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/ist2-birlesik` e6ef7dd9f** (0.99.135 + G27 karakterleri + G26b mekânları + G28 görev yazısı; 0.99.136 adayı). Kendi dalın: `wip/sur26c` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`).

## Neden
- Sahibinin isteği (1 Aralık): "surları ve yerleri de onlara göre ayarla", "tam bir AA çalışma". Kişiler ve eşyalar gerçekçi modellere geçti; surlar hâlâ prosedürel kutu ve silindir (`scripts/world/ist/surlar*.gd`, `sur_kule.gd`, `deniz_set.gd`, `blak_set.gd`, `galata_sur.gd`, eski dünyada `eski_sur.gd`/`siege_field.gd`).
- G26'nın sur pilotu reddedildi (`docs/_ajan/gorev/G26_gorsel_denetim.md` "Sur pilotu"):
  - 08 poterna: mazgal ve lentolar gökyüzünde asılı;
  - 05: dendan yok, turuncu leke;
  - 04: kule yerine eğik levha;
  - 03 ve 06: sandıklar havada;
  - 01, 09, 10: yeni parçalar parlak şeftali, eskiler soluk bej (iki üslup).
  Bu beşi bu görevin kabul ölçütüdür: hiçbiri tekrar etmeyecek.
- G26b mekânları bitirdi; ikinci göz (Fable) ve G26b'nin kendi "hâlâ kötü" listesi aşağıdaki "mekân kalanları"nı bıraktı.

## Girdiler (paket dalı `wip/gmekan-paket`; her faz başında `git fetch` + birleştir; izlenmeyen `.import/.uid` çakışırsa yalnız çakışan yerel dosyaları sil)
- `assets/models/g/mekan2/` (katalog `assets/models/g/katalog.json`, `gercek`/`ref`/`doygunluk`; `GModel.gercek_hedef`):
  - kara surları `sur3`: `sur_ic_sur_dilim3` (20 × 12 × 5), `sur_dis_sur_dilim3` (20 × 8,5 × 2,5), `sur_dis_kule3` (4,5 × 4 × 13; 8 m'de içinden geçen sur yolu geçidi), `sur_ic_kule_kare3` (9 × 11 × 19; 12 m'de iki yan kapı), `sur_dis_kapi3` (24 × 18 × 5);
  - yeni `sur4` (paket `wip/gmekan-paket` 2000ad5a2): `sur_ic_kule_sekiz4` (sekizgen, 10 × 19), `sur_ic_kule_alti4` (altıgen, 10 × 18), `sur_dis_kule_yarim4` (yarım yuvarlak dış kule, 7 × 5 × 12; 8 m'de geçit), `sur_kapi_kulesi4` (kapı kulesi, 12 × 12 × 22; sol yanda kapı kemerinin başlangıcı, sağda 12 m'de sur yolu kapısı);
  - deniz: `deniz_sur_dilim`, `deniz_kule_kare`, `deniz_kule_yuvarlak`, `deniz_kapi`; Blakherna: `blakherna_dilim`, `blakherna_kule`; Galata: `galata_dilim`, `galata_kule`;
  - mekân: `tekfur3`, `tas_kopru2` (kambur güverte: oyun güvertesine oturmadı), `otag3`, `kis_agaci_1..3` ve öbürleri.
- Dokular `assets/models/g/mekan2/doku/` ve `MekanDoku` (`scripts/level/mekan_doku.gd`: dokulu duvar/zemin/halka/koni; UV metreyle).
- Ölçü ve kanıt araçları G26b'den: `tests/_mekan26b/` (`kare.tscn`, `kareler.sh`, `bakislar.tsv`, `sonda.tscn`, `olcum_tablo.py`).

## Hedef
1. **Sur kiti (en önemli).** Prosedürel sur görünür ağının yerine modüler model parçaları; çarpışma, sur yolu, merdiven, poterna, mazgal, gedik ve oyun noktaları BİREBİR aynı kalır (görünüş değişir, oyun değişmez).
   - Pilot: önce tek kesim (Mesoteikhion/Romanos, `GM_PILOT`), kare kabulü (aşağıdaki kanıt), sonra yayılma.
   - Kesimler: kara surları (yeni set `SurSet`/`SurSetSahne`/`SurOyun`, hub `SurSetHub`, v2 şehri `IstSurlar`), eski dünya (`EskiSur`, `SiegeField` uzak kara surları), deniz surları (`deniz_set.gd`, `marmara_sur.gd`, `halic_sur.gd`), Blakherna (`blak_set.gd`), Galata (`galata_sur.gd`, `galata_kule.gd`).
   - Dilimler kesimin gerçek uzunluğuna bölünür (ölçek ±%10 içinde; daha fazlası ayrı parça), kuleler kendi yerinde ve kendi tipinde (kare/sekizgen/altıgen iç, kare/yarım yuvarlak dış, kapı kulesi). Kule tipleri prosedürel kurucunun tipinden (`sur_kule.gd`).
   - Birleşim yerleri: dilim ile kule arasında boşluk, taşma, iç içe yüz yok; dendan çizgisi kesintisiz; sur yolu kulenin geçidinden/kapısından geçer (oyuncu modelin içinde kalmaz, başı tavana girmez).
   - Gedikler ve hasar (yıkık sur aşamaları, `gedik_dunya`) model parçalarında da görünür: yıkık dilim yerinde prosedürel moloz + kırık kenar ya da model kesimi; ya hep ya hiç (yarısı model yarısı kutu olmaz).
   - Hepsi tek palet (soluk gri-bej kalker, solgun tuğla bandı); doygunluk ve ton `GModel` ton ayarıyla eşitlenir; eski parçalarla yan yana iki renk olmaz.
   - Uzak görünüş (LOD, uzak hücreler) aynı modellerden; uzakta kutu sur kalmaz.
   - Sur pilotu varsayılan AÇIK olur ancak bütün kesimlerde tek üslup sağlanırsa; sağlanmazsa `GMODEL_SUR=1` arkasında kalır ve rapor "kalan" listesini verir.
2. **Mekân kalanları** (G26b raporu §1 "hâlâ kötü" + ikinci göz):
   - Otağ (9, 10a, 13, 25, 43o): dış kabuk (`otag3`, 14 m) içerideki geniş salona göre küçük kalıyor. Otağın çevresine kumaş çevre perdesi (saraperde/zokak: 2,5–3 m yüksek, kırmızı desenli kumaş, ahşap direkli, kapılı) ve iç-dış uyumu: ya iç salon dış kabuğa sığar (konik tavanlı yuvarlak iç), ya dış çok bölmeli otağ takımına büyür. Karar raporda; çarpışma ve Bölüm 25 halkaları korunur.
   - Lağım tüneli (21o): tuğla kutu koridor yerine toprak duvar, ahşap dikme ve tavan kalası (1453 lağımları), yer yer kazma, sepet, kandil; dar ve eğri. Oyun yolu ve uzunluğu aynı.
   - Tekfur Sarayı (v2 şehri, `kuzeybati_saray.gd` + `tekfur3`): "piramit çatılı kutu yığını" görünümü: gövde modeli sur kiti ile tek üslupta birleşir; avlu duvarı ve kuleler sur parçalarından.
   - Lykos köprüsü: dere yatağı (taş kıyılı, sulu), köprü ona göre; `tas_kopru2` güvertesi kamburdu (oyun güvertesine oturmuyorsa prosedürel güverte + modelin kemerleri).
   - Edirne (34o): arkadaki dokusuz beyaz cami ve bloklar; cami 1452'de var olanlardan (Üç Şerefeli, Eski Cami) olmalı, Selimiye (1575) silueti değil. Model yoksa "model iste" ve dokulu prosedürel geçici.
   - Ordugâh meydanı (9): karenin yarısı boş toprak; yerdeki anlamsız beyaz parçalar; mutfak yalağı ve çit ilkel; tepeden çadırlar eşit aralıklı özdeş kopya (çeşit ve dizilim).
   - Büro koridoru tavanında çift armatür; Bukoleon'un sura göre açısı; Küçük Ayasofya'nın köşesi.

## Dışında
- Karakterler ve NPC eşyaları (G27, `scripts/npc/`), Tolga'nın kolları ve eşyaları (G28: `scripts/player/`, `Items.build`, `cannon_crew.gd`): dokunma.
- Şehir evleri (G29). `assets/models/g/` altında üretim yok; model benden ("model iste" satırı).
- Replik, ses, müzik, denge ve bölüm akışı değişmez.

## Kanıt (tam boy kareler, `docs/_kanit_sur26c/kare/`)
- Sur, kesim başına: ovadan (göz hizası ve 30 m), hendek kıyısından, sur yolundan (yürürken), peribolostan, kule içi geçitten, poternadan, gedikten; tepeden 70 m. Önce/sonra aynı açıdan.
- Ret ölçütleri karesi: G26 pilotunun 01–10 karelerinin aynı açıları (asılı mazgal, dendan, eğik levha, havada sandık, iki renk).
- Mekân kalanları: her madde önce/sonra, göz hizası ve tepeden.
- `sahip_*`: sahibine 10 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS. Sözleşme altılısı birebir: SURSOZLESME 13/8, SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837.
- Sur bölümleri bütün çeşitleriyle ×2 (`MAXFPS=20`): 6, 7, 8y, 10h, 12b, 13, 17o, 19, 20, 22o, 23, 24, 26, 26o, 27, 28o, 29, 30, 31o, 32o, 33o, 36b, 37o, 38o, 41o, 42b, 43o; ve tam paket `tests/run_tests.sh` dört parça (GDERI=0). Fail 0, denetim 0 (`VISAUDIT`, `WALKTHRU`, `ZFIGHT`, `GORUNMEZZEMIN`).
- Başarım: kesim başına çizim çağrısı ve üçgen önce|sonra; yükleme süresi; `YUKLEMEAUDIT_KESIN` 0.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL; TARİH (1453).
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretim isteği; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma.
- Uzun koşuları arka planda başlatıp turunu bitirme: sonucu alana dek aynı turda kal ya da her fazın sonunda durum.md'ye yaz ve gönder (önceki iki yardımcı turları yarıda kesilince durdu; yazılmamış iş kaybolur).

## Fazlar (her biri `docs/_kanit_sur26c/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: paket birleştirme; sur kurucularının haritası (kesim → kurucu → parça tipi → model); ölçü tablosu (`olcum.md`); pilot planı.
- A: pilot kesim (Mesoteikhion/Romanos) + kanıt + ret ölçütleri karesi.
- B: bütün kara surları (yeni set, v2 şehri, eski dünya) + deniz + Blakherna + Galata.
- C: mekân kalanları.
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G26c durum: BİTTİ`.

## Rapor (`docs/_kanit_sur26c/rapor.md`)
1. Hedef tablosu (madde → sonuç → kare).
2. Kesim → parça → ölçü tablosu.
3. Testler.
4. Başarım ve yükleme.
5. Hâlâ kötü olanlar.
6. "Model iste" listesi (ad, ölçü, tarif, neden).

## Süre
2–3 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

1. **Sorun:** Pilot kapısı hâlâ eski kite bakıyor: `scripts/world/ist/surlar.gd:64` `GModel.var_mi("sur_dis_sur_dilim2")`, 601 ve 613 `*_kule*2`. Katalogdaki eski sıcak renkli `sur_ic_kule_sekiz` (`sur/` kategorisi) kullanılmaz.
   **Düzeltme:** Kapıyı yeni kite çevir, `*2` adlarını kaldır. Model yoksa o kule tipi prosedürel kalır ve "kalan"a yazılır.
2. **Sorun:** Katalog `gercek` ölçüleri modelin gerçek oranı değil (`docs/_kanit_mekan26b/olcum.md:44-48`). `uzun=20` ile çıkan ölçüler:
   - `sur_ic_sur_dilim3`: 20 × 7,31 × 5,29 (boy −%39);
   - `sur_dis_sur_dilim3`: 2,08 × 7,31 × 20 (boy −%14, kalınlık −%17; uzun eksen z, iç dilimde x);
   - `sur_dis_kule3`: 5,16 × 13 × 3,23;
   - `sur_ic_kule_kare3`: 7,42 × 19 × 9,5;
   - `sur_dis_kapi3`: kalınlık 7,65 (+%53).
   Oyun kesiti k=1'de: T 5, HW 12, OT 2,6, OH 8,5, korkuluk +1,2, gövde −1'den (`surlar.gd:80-104`, 557, 587). `GModel.donusum` tekdüze ölçekler (`gmodel.gd:284-305`), `esne` yalnız x (361).
   **Düzeltme:**
   - Faz 0'da her parça için eksen başına gereken çarpanı `olcum.md`'ye yaz.
   - Eksen başına ölçeği host düğümünün `scale`'i ile ver; `gmodel.gd`'nin imzalarına dokunma.
   - Sınır: boy, kalınlık ve uzunluk ±%10. Aşan parça kurulmaz, "model iste"ye girer (KARARLARIM 1).
3. **Sorun:** Model yalnız k=1'de oturur; `dims()` alt sınırlar yüzünden k<1'de oran değişir (k=0,5: OT 2,6, OH 4,25). k=1 kullananlar: `sehir.gd:1330` `K_SUR`, `eski_sur.gd:19`, SurOyun. v1 şehri 0,5 (`sehir.gd:29`), `build_*` varsayılanı 0,5.
   **Düzeltme:** Model yalnız `is_equal_approx(k, 1.0)` iken; öbürleri prosedürel ve raporda.
4. **Sorun (ret kökeni, 04 eğik levha):** `_gm_kule` "ayak" uyumu x, z ve boy oranlarının en küçüğünü alır (`gmodel.gd:297-300`; çağrı `surlar.gd:769-774`). Oranı tutmayan kule dar eksene küçülüp alçak, ince levha olur. Boy `yt − (dy − 2)` olduğundan (613) kademeli dilimde ölçek ve geçit yüksekliği de kayar.
   **Düzeltme:**
   - Kule ölçeği sabit.
   - Çapa modelin geçit/kapı zemini: dış kulede OH (`gap_z`, `gap_w` 1,8; `surlar.gd:405`), iç kulede HW. Zemini `GModel.yuzey_y` ile ölç.
   - Fazla taban gömülür ya da etekle kapanır.
   - Tarifteki "8 m'de geçit" OH 8,5 ile 0,5 m çelişiyor; ölçüp raporla.
5. **Sorun (08 asılı mazgal/lento, 05 dendansız):**
   - `_gm_gizle` açıkken poterna lentosu (`surlar.gd:585`) ve kapı üstü (591) görünmez olur; model yalnız `_segs` parçalarına döşenir (586-589), boşluğun üstü gökyüzü kalır.
   - `Poterna` çerçevesi (`sur_oyun_parca.gd:132`), `IstSurlarAyrinti.build` ve `_wall_niches` (`surlar.gd:734-735`) prosedürel yüzlere (zo0/zo1) kurulmaya devam eder.
   - Dış sur dişleri silinir (`mer.resize`, 650).
   - Kısa kesitte model tekdüze küçülür (755-757), tepe yolun altında kalır.
   **Düzeltme:**
   - Gizlenen her kutunun model karşılığı olacak (poterna ve kapı üstü dahil); yoksa o kutu görünür kalır.
   - Kısa kesitte model kırpılır, küçültülmez.
   - Ayrıntı yüzleri modelin ölçülen yüzüne taşınır ya da o kesimde kurulmaz.
6. **Sorun (03/06 havada sandık):** Fıçı ve gülleler çarpışma kotlarına konur (`surlar_ayrinti.gd:125-127` OTH, 88 OH). Kabuk alçak ya da dar kalınca havada görünür.
   **Düzeltme:** Kabul sondası: sur yolu, kule tepesi ve eşya noktalarında görünen model üstü ile çarpışma üstü farkı ≤ 5 cm, yol eni farkı ≤ 10 cm (`tests/_mekan26b/sonda.tscn` kalıbı).
7. **Sorun (01/09/10 iki renk):** Prosedürel taş `C_STONE cdbd9e` (`sur_kule.gd:15`), kesimde `sur_doku.uygula` gölgelendiricisi (`surlar.gd:456`). GModel bu gölgelendiriciden geçmez (`no_bake`, `gmodel.gd:355`).
   **Düzeltme:**
   - Tek `SUR_TON`/`doygunluk` sabiti (hedefin `ton`, `doygunluk` alanları; `gmodel.gd:402-405`).
   - Model ile prosedürel yüzün ortalama rengi aynı karede ölçülür (ΔRGB ≤ %6), gece ve gündüz.
8. **Sorun:** Sözleşme altılısı pilot AÇIKKEN de birebir geçmişti (`docs/_kanit_mekan26/testler/sur_pilot_acik/`): yalnız çarpışmayı ölçer, görsel kabul değildir. Varsayılan koşuda bayrak kapalı.
   **Düzeltme:**
   - Altılı ve bölüm koşuları hem varsayılan hem `GMODEL_SUR=1` ortamıyla (`run_tests.sh`'e geçer). Beklenen satırlar:
     - `SURSOZLESME PASS kalem=13 kesim=8`
     - `SUROYUN nokta=519 havada=0 gomuk=0 katida=0`
     - `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0`
     - `ESYATEST PASS`
     - `HALICSONDA OZET carp=661 karma=3854034809`
     - `MARMARASONDA OZET carp=1837 karma=2250736444`
   - Sahneler `res://tests/_ist/`: `sur_sozlesme`, `sur_oyun_denetim`, `sur_oyun_yuru`, `esya_fizik`, `tasima11_halic_sonda`, `tur14_marmara_sonda`. Kalıp `tests/_mekan26b/testler.sh denetim`; çıktı yolu sabit olduğundan `tests/_sur26c/`'ye kopyala.
   - Modeller hep `kabuk: true`; yoksa `GModelCarp` karmaları bozar (`gmodel.gd:384-393`).
9. **Sorun:** Kule tipi `sur_kule.gd`'de seçilmiyor, çağıran seçiyor.
   - İç: `[0,1,0,2][(sira+tohum_k)%4]`; büyük kapı kulesi Romanos/Kharisios'ta 1 (`surlar.gd:381-383`).
   - Dış: `(sira+int(absf(cx)))%2`; 0 kare, 1 U (400-403).
   - Aynı plan çokgeni `o["_kuleler"]` ile eteğe gider (385, 729).
   - Blakherna `SURKULE.ic_kule` (`blak_set.gd:83`, 163); deniz kulesi `SURKULE._or` (`deniz_set.gd:335`).
   **Düzeltme:** Model tipi aynı formülden; ayak izi plan çokgenine ±0,15 m oturmalı, yoksa etekle kule arasında boşluk kalır.
10. **Sorun:** "Gedik aşamaları `gedik_dunya`" yanlış: o yalnız konum dizisi (`surlar.gd:45`). Gerçek parçalar:
    - `_gedik` (1208);
    - gedik yanı kule atlama (603-608);
    - `_yikik_kule` (959);
    - `GedikOnarim.asama(1..4)` (`sur_oyun_parca.gd:673-880`);
    - sağlam kip (`sur_set.gd:27`), `gedik_sade`.
    **Düzeltme:** Bunlar prosedürel kalır; model dilimin gediğe bakan ucu kırık kenarla kapanır. Kare: dört aşama + sağlam kip (28o, 36b).
11. **Sorun:** Pilot `lod == 0` şartlı (`surlar.gd:580`).
    - Orta/uzak `_uzak_disler` (921) ve lod 2 kutu (220-221).
    - v2 uzak hücre `_hat_far_add`/`_bake_lod` (`sehir.gd:359`, 2136); `no_bake` düğümünü almaz.
    - EskiSur lod 1 akışlı (`eski_sur.gd:117-166`). Deniz `_yeni = lod < 2` (`marmara_sur.gd:96`, `halic_sur.gd:44`).
    **Düzeltme:** lod 1'de `GModel.coklu(..., dis_hat=false)` (`gmodel.gd:695`; hücreli, `generate_lods`). lod 2: KARARLARIM 3.
12. **Sorun (başarım):** Parça ≈ 4,5–6,8 bin üçgen. `kur` parça başına ayrı ağ, dış hat geçişi ve gölge üretir, pişmez. `sur_set_sahne.gd:146` 4600 çizim çağrısı kazasını anıyor. v2 kara suru binlerce metre, yüzlerce dilim.
    **Düzeltme:** Dilimler ve paneller hep `coklu`; yalnız kule ve kapılar `kur`. Bütçe: çizim ≤ önce + %15, üçgen ≤ 2×; `_orticuler` (147) korunur.
13. **Sorun:** Kesim listesinde `scripts/level/land_walls.gd` yok. `--eskisur`, `arena.gd:55` ve `ui/title_backdrop.gd:54` her zaman bunu kurar; `siege_field.gd:72-73` K6 "LandWalls alanı kutu kalır" der.
    **Düzeltme:** KARARLARIM 4.
14. **Sorun:** Test listesinde SurSetSahne kullanan 0, 20o, 21, 22, 25 ve sur/deniz kullanan 17, 18b, 19o, 29o, 30o, 39o ile arena yok.
    **Düzeltme:** Bunları ekle (çeşitleri `tests/run_tests.sh:115-197`). Mekân için: 3, 9, 10a, 12, 21o, 34o, 43o.
15. **Sorun (mekân varsayımları):**
    - Edirne camisi `scripts/level/edirne_yard.gd:636-645`'te (chapter34o'da değil) ve zaten Üç Şerefeli diye kurulmuş; kusur dokusuz beyaz kutu ve küre.
    - 21o'da dikme, kazma, sepet, kova zaten modelli (`chapter21o.gd:67`, 108-110, 173); katalogdaki `lagim_tunel_dilimi`, `lagim_tunel_girisi`, `lagim_kandil_nisi` kullanılmıyor.
    - Lykos köprüsü `scripts/world/ist/guneybati.gd:41` ve 85 (`_b_kopru`); v2'de `sehir.gd:90` atla, 1414 yer.
    - Çift armatür: `bureau.gd:1494-1501`; floresan 5 m'de bir, ayrıca −6/−20/−30/−60'ta ampul.
    - Otağ: dış `camp_day.gd:1025-1037` (r 7,05), iç ayrı sahne `otag_hall.gd`.
    **Düzeltme:** Bu dosya ve satırlardan başla. Edirne'de siluet aynı, yalnız dokula.
16. **Sorun (çakışma):** `land_walls.gd`, `sur_oyun_parca.gd`, `chapter21o.gd`, `chapter34o.gd` `Items.build`/CannonCrew çağırıyor (G28 bunlarda çalışıyor). `gmodel.gd` ortak.
    **Düzeltme:** Bu çağrı satırlarına, `gmodel.gd` imzalarına, `scripts/player/` ve `cannon_crew.gd`'ye dokunma. Gereken GModel eki yalnız yeni hedef anahtarı olsun.

## KARARLARIM (danışmanın "karar gerekli" maddelerinin cevabı; en son söz bunlardır)
1. **Oranı tutmayan dilimler:**
   - Ölçülü yeniden üretim yolda: paket dalına iki döşenebilir panel gelir.
     - `sur_ic_panel4`: 6 m en × 12 m boy × 5 m kalınlık, üstünde 4 m sur yolu ve dendanlı korkuluk, iki ucu düz kesik.
     - `sur_dis_panel4`: 6 × 8,5 × 2,6, üstünde 1,6 m sur yolu ve dendan.
   - Dilimler bu panellerin dizilmesiyle kurulur: kesim uzunluğuna eşit böl, panel genişliği ±%10, ayna ve hafif çeşit; özdeş kopya göze batmasın.
   - Paneller ölçüde değilse (Faz 0 ölçümü) ya da gelmediyse: dilim gövdesi `sur_doku`'lu prosedürel kalır, yalnız kule ve kapı kuleleri model. Ton eşitlemesi (DÜZELTME 7) yine şart.
   - Eski `sur_*_dilim3` dilimleri kullanılmaz.
2. **Taban ve paket:** taban e6ef7dd9f. `sur4` kuleleri paket dalında (2000ad5a2); paneller gelince aynı dala eklenir. Her faz başında `git fetch origin wip/gmekan-paket` ve birleştir.
3. **lod 2:** model değil; aynı tonda, dişli uzak siluet. Uzakta düz kutu kalmaz.
4. **LandWalls** (arena, başlık arka planı, `--eskisur`): bu görevin kapsamı dışında, dokunma.
5. **Varsayılanı açma:** kesim başına bayrak (`GM_PILOT` listesi büyür). Kabul edilen kesim varsayılan açık; kabul edilmeyen kapalı ve raporda. Son raporda hangi kesimin açık olduğu tablosu.
6. **Otağ:** iç salon (`OtagHall`, 12/10a/13 noktaları) değişmez. Dışarıda çevre perdesi (saraperde) + çok bölmeli dış (ana otağın yanına bitişik iki küçük bölme ya da kubbe çadırı: paketteki `otag3`/`asker_cadiri2` ölçekli ve kumaş dokulu). Çarpışma ve Bölüm 25 halkaları aynı.
7. **Kapılar** (`surlar_kapi.gd`):
   - Kapı yapısı bu turda prosedürel (`sur_dis_kapi3` kullanılmaz).
   - Kapının iki yanındaki büyük kuleler `sur_kapi_kulesi4` olabilir; altındaki kemerli geçit kapı yoluna denk gelmiyorsa kurulmaz.
