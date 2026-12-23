# SEMTLER · sur dışı ve karşı kıyılar (23 Aralık 2026, salt okuma)

Okunan ağaç: `/home/user/nothistorygame` (çalışma kopyası); kit teslimleri `refs/koy/semt_p*` (P4, P8–P12, P14). Oyun, sınama, kare koşturulmadı.
Kısaltmalar: (e, n) = Ayasofya kubbesinden gerçek metre · v2 = yeni şehir, `x = e·0,35`, `z = −n·0,35` (`geo.gd:12`) · "eski dünya" = `World1453` + `HornWorld`.
Etiketler: **[belge]** depodaki belge ya da CSV · **[bilgi]** kendi genel bilgim, depoda doğrulanmadı · **[tahmin]** · **[hesap]** arazi verisi (`assets/ist2/arazi_h/b.res`) ve kıyı çokgenlerinden Python'la çıkarıldı, oyunda sınanmadı.
Harita: `/root/is/w23/semt/dis_kiyilar_harita.jpg` (arazi verisi, kırmızı daire = köy, sarı yay = otağdan 3.000 m uçuş menzili).

---

## 0. Önce bunu oku

1. **On iki köyün hepsi aynı köy.** Tek ev ağı var: 6 × 5 × 4,5 m düz kutu + turuncu beşik çatı (`dunya.gd:763 _karsi_ag`, "ev"). 40 m'lik her kareye 1–3 tane, rastgele dönük, bir ağaçla (`:635`). Sokak, iskele, ibadet yeri, pencere, insan, kademe, gece ışığı ve çarpışma yok. Köyün adı hiçbir görsel karara girmiyor.
2. **Kandilli hiç kurulmuyor.** Merkezi (6600, 7800) arazi verisinde Boğaz'ın ortası: 300 m yarıçapın %100'ü su, en yakın kara 440 m [hesap]. Anadolu Hisarı'nın tablo yeri de suda (karaya 183 m).
3. **Üsküdar'a uçaktan bakılmıyor, konuluyor.** Nihat'ın 12 numaralı uçan formu Üsküdar köyünün tam ortasında, yerde duruyor: (2900, 1900), kot 16 m gerçek (`sehir.gd:4015–4017`, katı kapak `_pad`). P12 EK_3 ise "en yakın bakış 200 m: yalnız k1/k2" diyor. Bu yeni dünya için yanlış; Üsküdar'ın çekirdeği k0 ister.
4. **Rumeli ve Anadolu Hisarı yeni şehirde yok**, yalnız yer adı tablosunda (`geo.gd:802–803`). Ama uçuş sınırından ~2.260 m ötedeler: siluet yeter. Yakından yalnız 33o'da görülüyorlar ve orası ayrı bir sahne (`bogaz.gd`).
5. **Yürünen dört yer eski dünyada ve yeni şehirden hiç etkilenmez:** Kasımpaşa/Pınarlar (2, 17o), Hasköy kıyısı (18), Eyüp (31o ikinci evre), Boğazkesen (33o). `World1453.build` her bölümde `WorldWalk`'ı bağlıyor (`world1453.gd:294`): dünyanın görünen karası katılaşıyor, yani oyuncu bölümün alanından çıkıp yamaçlara da yürüyebilir (bölümün kendi engelleri dışında; tek tek sınanmadı).
6. **Kimse bakmıyor.** ŞARTNAME §8'in dalgalarında köyler, Boğaz, hisarlar, Haliç ucu, adalar, ufuk ve kır yok. E41'de 2, 17o, 18 ve 10g satırları "ekibi_var = yok".

### Köylerin yeri ve arazisi [hesap]

| Yer | tablodaki (e, n), r | su payı | karanın %20'den dik kısmı | bugünkü ev (yaklaşık) | karar |
|---|---|---|---|---|---|
| Üsküdar | 2950, 1900, r520 | %27 | %25 | 90 | yerinde |
| Khalkedon | 3760, −2070, r650 | %19 | %26 | 155 | yerinde; çekirdeği koyun ağzına al |
| Kuzguncuk | 4180, 2930, r260 | %13 | %58 | 22 | yerinde; dere ağzı düzlüğü oy |
| Beylerbeyi | 5360, 3930, r280 | %42 | %90 | 16 | yamaç dik; kıyı taraçası oy |
| **Kandilli** | 6600, 7800, r300 | **%100** | – | **0** | **(6720, 7120)'ye taşı** (su %8, burun) |
| Diplokionion | 2180, 3710, r380 | %32 | %31 | 37 | yerinde |
| Ortaköy | 3850, 4270, r300 | %70 | %61 | 9 | merkezi ~150 m kuzeye al [tahmin] |
| Arnavutköy | 5230, 6490, r300 | %48 | %26 | 16 | merkezi ~80 m batıya al [tahmin] |
| **Kosmidion** | −3880, 5160, r450 | %16 | %12 | 64 | **(−3881, 4326)'ya taşı**: CSV:169 ve `city_geo.gd` (−3881, 4364) böyle diyor |
| Kasımpaşa | −1030, 2820, r260 | %0 | %9 | 23 | kıyıya değmiyor; **(−1150, 2560)** (su %29) |
| Hasköy | −2540, 3490, r300 | %50 | %74 | 16 | yerinde; kıyı şeridi |
| Haydarpaşa | 3300, −500, r250 | %0 | %11 | 20 | tepede (30–56 m), denizden 382 m; **koya, (3500, −1300) çevresine** taşı |
| Rumeli Hisarı | 6385, 8496 | kıyıda | – | 0 | yerinde |
| **Anadolu Hisarı** | 7141, 8496 | **suda** | – | 0 | **(7340, 8170)** çevresi |
| Kâğıthane ağzı (CSV:171) | −1008, 5271 | %0, 62 m tepe | – | – | CSV yanlış; verideki uç (−2850, 6200) |

Arazinin ortak kusuru: kıyının her yerinde aynı genişlikte, aynı eğimde bir yamaç şeridi var (haritada görülüyor). Dere ağzı düzlüğü, kumsal, burun kayası ayrımı yok. Köyler bu yüzden hem eğri duruyor hem birbirine benziyor. `IstGeo.duzle` ile köy başına bir düzlük gerekir.

### Uçuş oyuncuyu nereye kadar getiriyor (Bölüm 7a, 7b, 11) [hesap]
Sınır iki şeyin kesişimi: kalkıştan 3.000 m (`chapter7.gd:29`, `chapter11.gd:82`) ve `IstBaglama.sinir()` dikdörtgeni (`baglama.gd:666`: yarımada + Galata + uçan formlar + 300 m). Tavan 110 m. Sınır yumuşak; yürüyüşe uygulandığını görmedim. Değerler oyun metresi, köyün kenarına.

| Öbek | Yerler | En yakın |
|---|---|---|
| Üstünde uçulur, konulur | Üsküdar, Kız Kulesi, Kasımpaşa, Hasköy, Eyüp, Haliç ucu, Pera bağları, Pege, Zağanos kolu | 0 m |
| Kenarına varılır | Diplokionion | ~2 m |
| Orta uzaklık | Haydarpaşa 141 · Kuzguncuk 167–374 · Khalkedon 407 · Ortaköy ~485 | 140–490 m |
| Uzak | Beylerbeyi 700–855 · Arnavutköy ~1.400 | 0,7–1,4 km |
| Siluet | Kandilli ~1.850 (taşınınca) · Rumeli Hisarı ~2.260 · Anadolu Hisarı ~2.340 · Adalar 4,4–7,2 km (merkezden) | > 1,8 km |

Üsküdar'daki form otağdan 2.982 m: 3.000 m'lik menzile kıl payı sığıyor. Biri otağı ya da ölçeği oynatırsa form alınamaz olur.

---

## 1. Semtler
Her semtin imzası beş işaret: **siluet · duvar/çatı · zemin · meslek · bitki** (`merkez_guney.md` ile aynı ilke: adı saklı karede semt bilinmeli).

### 1.1 Galata/Pera ve iskelesi: P14'ün, yalnız sınır
- **Yer:** çokgen e −980…−30, n 1513…1965 (v2 x −343…−10, z −688…−530). Eski dünya merkezi (−1060, −1340).
- **P14'te:** dört Latin kilisesi, sur, liman, Palazzo, evler, sur dışında bağ (−300, 2150) ve mezarlık (−450, 2230). Dalında `girdi` var, `cikti` henüz yok.
- **Komşular:** batıda Kasımpaşa (sınır: surun batı ucu, e ≈ −980), kuzeyde Pera bağları (n > 1965 + 90), doğuda Tophane kıyısı ve kızak yolunun başı (e ≈ 200, n ≈ 2020), güneyde zincirin kuzey ucu (−514, 1539; Haliç ekibi).
- **Dikkat:** 10g/27'nin karşı kıyısı ve Fatih'in durduğu burun (`galata.gd:620–734`: dokusuz yeşil toplar, "Batı yakası" küre tepeleri) P14'ün listesinde adıyla geçmiyor. E41 `galata_deniz` 4/4. Ya P14'e eklenir ya K-B ekibine (§3) verilir.

### 1.2 Pera bağları ve arka yamaç
- **Yer:** e −980…1500, n 1965…3000 (v2 x −340…525, z −690…−1050). İçinde Galata yamacı bataryası (84, 2389).
- **Bugün:** `geo.gd:606–609` "Pera bağları / tarlaları"; `dunya.gd:645` 40 m'de 2–3 çalı, %45 ağaç, %12 kutu ev. Eski dünyada koni ağaç ve 420 çadır (`horn_world.gd:186`).
- **İmza:** taraçalı bağ yamacı · kuru taş duvar, taş bağ kulesi · sürülmüş kızıl toprak, kütük sıraları · bağcı ve çoban · asma (Nisan sonunda yeni sürmüş), badem, incir, sur dibinde kapari.
- **Gerekli:** hazır asma, badem, incir, zeytin, ot (P9), kagni ve kazık çit (P11). Yeni: kuru taş duvar dilimi, taraça basamağı, bağ kulesi, üzüm teknesi (dört semt ortak).

### 1.3 Kasımpaşa ve Pınarlar Vadisi
- **Yer:** (−1150, 2560) r260 önerisi; iniş (−1008, 2380), v2 (−353, −833). Eski dünya "springs" (−960, −900), "slipway" (−1051, −930), 17o bölgesi z −1150.
- **Bugün:** v2'de tepede 23 kutu ev. Eski dünyada kıyıya çekilmiş 34 "kadırga": 3 kutu + direk (`horn_world.gd:199–214`). Bölüm 2 yokuşu `slipway.gd:335–1707`, 17o bataryası ve vadi ordugâhı `chapter17o.gd:98–346`.
- **Görünüş:** Bölüm 2'de içinden kayılır, 17o'da içinde yürünür (gece), 7/11'de üstünden uçulur. E41: `kizak_yolu` 5,5/5,5 · `halic_kiyi` 6/5,5 · `halic_deniz` 5/5,5 · `kiyi_bataryasi` 6,5/6,5.
- **İmza:** kuru karada direkli kadırga ormanı · krem keçe çadır, taze yontulmuş kereste · çamur, yağ lekesi, talaş, tekerlek izi · gemi ustası, öküzcü, topçu · dere boyunda söğüt ve kamış (yeni), yamaçta kesik kütük.
- **Tarih:** 22 Nisan'dan önceki sayfalarda gemi ve kızak yok (`Landmarks1453.fleet_in_horn`); yeni parçalar bu anahtara bağlanmalı.

### 1.4 Kızak yolu ve Zağanos yamacı
- **Yer:** altı nokta (`ordugah.gd:224`): (202, 2023) → (−269, 2434) → (−454, 2734) → (−538, 2956) → (−857, 2878) → (−1126, 2378). Boyu ~2.110 m gerçek, ~740 m oyun. Zağanos kutusu e −1361…1159, n 2712…3712 (3 × 3 hücre, `:206–219`), F1'in.
- **Çelişki:** kod Tophane'den, CSV Beşiktaş'tan (1764, 3403) başlatıyor. ORDUGAH_1453 §4.7 Pears'a dayanarak Tophane–Kasımpaşa diyor; kodun yolu korunmalı.
- **Bugün:** `ordugah_donanma.gd:135 build_kizak`: 4 m kutu güverte, iki kutu ray, koyu yağ şeridi, bir gemi. Eski dünyada 70 kutu kütük.
- **İmza:** ormanın içinden geçen açık yara gibi yol, tepede bir kadırga · yontulmuş kalas, yağdan kararmış tomruk · iki yanda çiğnenmiş toprak, talaş, kabuk · öküz koşumu, ırgat, yağ kazanı, davulcu · kesik kütükler, iki yanda duran koru.

### 1.5 Hasköy (Pikridion) ve köprünün kuzey ucu
- **Yer:** (−2540, 3490) r300, v2 (−889, −1222). Köprünün arandığı nokta (−2999, 4323) – (−3226, 3767) (`ordugah.gd:283`). Eski dünyada "horn_bridge" (−810, −90).
- **Bugün:** v2'de ~16 kutu ev, dik kıyıda. Eski dünyada Hasköy diye bir şey yok; 18'in kıyısı `horn.gd:272 _ottoman_shore` + `chapter18.gd:80–420`.
- **Görünüş:** 18'de içinde çalışılır; 18b'de 62 m karşıdan görülür; 7/11'de üstünden uçulur. E41 `fici_kopru` 4,5/4.
- **İmza:** kıyıda fıçı dağları, suya uzanan köprü başı · kerpiç ve taş alçak Rum evi, küçük tek nefli kilise · balçık kıyı, kırık çömlek ve kiremit [tahmin] · fıçıcı, halatçı, marangoz, balıkçı · incir, dut, kamış.
- **Hazır:** P11 `kopru.glb` (KopruBasi, Bolum, Fici, Halat, Kalas, Kirik, Namlu, Top, Uc), `FiciIstifi`, `KalasIstifi`, `HalatKangali`; P12 `kilise_tek`.

### 1.6 Eyüp (Kosmidion)
- **Yer:** (−3881, 4326) r450 önerisi, v2 (−1358, −1514); eski dünya "eyup" (−690, 250).
- **Bugün:** v2'de yanlış yerde 64 kutu ev. 31o'da `chapter31o.gd:926–995`: kutu mezar taşları, kutu pınar, kutu işaret taşı, silindir sütun, kit çınarı.
- **Görünüş:** 31o'da 180 saniyelik süreyle (`SUN_TIME`, `chapter31o.gd:21`) yürünür, gün batımında (göz hizası, k0). 7/11'de üstünden uçulur. 30/30o ve 18'den uzakta. E41'de puanı yok (31o koşulmamış).
- **İmza:** tepede yıkık surlu manastır, kubbesi çökmüş · tuğla-taş almaşık yıkıntı, birkaç bağ evi · otlu eski mezarlık, devrik sütun, pınar ayağı · keşişten boşalmış; 31o'da dervişler · yarık yaşlı çınar, servi, kıyıda söğüt.
- **YASAK:** Eyüp türbesi, cami, Osmanlı mezar taşı (kavuklu): hepsi 1453'ten sonra [belge: ISTANBUL_GORUNUS 74]. 18 mezar taşı Bizans/haçlı ya da yazısız olmalı.

### 1.7 Eyüp bağları ve Haliç ucu (Kydaris ile Barbyses)
- **Yer:** verideki uç (−2850, 6200) r350, v2 (−998, −2170); bağ kuşağı (−3880, 5160) çevresinde 2.000 m (`geo.gd:603`).
- **Bugün:** Haliç n ≈ 6.300'de düz bitiyor; iki kuru vadi çukuru var, dere yüzeyi yok [hesap]. Çalı, seyrek ağaç, kutu ev.
- **Görünüş:** 7/11'de üstünden uçulabilir; uçuşun kuzey ufku.
- **İmza:** iki kıvrımlı derenin birleştiği sazlık · tek su değirmeni, kırık kemerli eski köprü ayağı [tahmin] · balçık, sığ kum dili, ıslak çayır · koyun ve at otlatan çoban, balık dalyanı · kamış, söğüt, kavak, sarı süsen (yeni).

### 1.8 Diplokionion (Beşiktaş), Çifte Sütunlar
- **Yer:** köy (2180, 3710) r380; üs (2377, 3823), v2 (832, −1338), kıyıya oturtma `ordugah.gd:221–223`.
- **Bugün:** v2'de 37 kutu ev + `build_diplokionion` (iki sütun, iskele, iki gemi, üç depo çadırı) + `gemiler.gd` plan_cifte_sutunlar ~90 gemi. Eski dünyada yalnız 18 demirli kadırga; kıyıda köy ve sütun yok (`horn_world.gd:947–974`).
- **Görünüş:** 7/11'de uçuş sınırının tam kenarında; 29/29o'da Sultan'ın atını sürdüğü kıyı (`sea_battle.gd:412 shore`: 46 asker, 7 sancak); 17/19/19o'da ~425 m [yol.md, tahmin].
- **İmza:** yan yana iki yüksek antik sütun ve önünde direk ormanı · soluk mermer, birkaç taş balıkçı evi, katranlı kalas · çakıllı kumsal, kızak izleri · kalafatçı, kürekçi, donanma aşçısı · yamaçta meşe korusu, kıyıda incir.
- **Tarih:** donanma Nisan ortasından önceki sayfalarda yok; eski dünyada anahtar var (`horn_world.gd:947`), v2'de `IstOrdugah.tarih` 28 Nisan'a sabit (`ordugah.gd:29`; değiştiren kod bulamadım) ve donanmayı süzmüyor.

### 1.9–1.15 Boğaz

| Semt | v2 (x, z), r | En yakın bakış | İmza (siluet · duvar/çatı · zemin · meslek · bitki) |
|---|---|---|---|
| **Ortaköy** | (1348, −1494), 105 | ~485 m | dere ağzında kubbeli küçük manastır (Ayios Phokas) [bilgi] · beyaz badana, kırmızı kiremit · kum dili · ağ kurutan balıkçı · çınar, dere boyu söğüt |
| **Arnavutköy** | (1830, −2272), 105 | ~1.400 m | taşları sökülmüş kilise yıkığı (Mikhael; taşı hisara gitmiş) [bilgi] · yarım apsis, gri moloz, tahta baraka · dik kaya burnu, köpüklü akıntı · taş çeken mavnacı · maki, defne |
| **Rumeli Hisarı** | (2235, −2974) | ~2.260 m; 33o'da dibinde | üç dev kule (28/22/21 m [belge]) ve yamacı tırmanan yeni sur · açık renk taze taş, koni ahşap külah [tahmin] · kıyıda toplar, moloz · topçu, taşçı · çevresi çıplak kesilmiş yamaç |
| **Anadolu Hisarı** | (2569, −2860) önerisi | ~2.340 m; 33o'da ~560 m karşıda | tek kare iç kule, alçak dış sur (1393–94 [belge]) · koyu, eskimiş taş · Göksu'nun çayırı · küçük garnizon, kayıkçı · söğüt, çınar |
| **Kandilli** | (2352, −2492) önerisi | ~1.850 m | dik burunda tek gözcü kulübesi ve ateş direği [tahmin] · iki üç koyu ahşap ev · kaya, akıntı köpüğü · kılavuz kayıkçı · sık servi ve çam |
| **Beylerbeyi (Stavros)** | (1876, −1376), 98 | 700–855 m | yamaçta haçlı küçük kilise [bilgi] · pembe tuğla, yıkık bahçe duvarı · taraçalı bahçe · bahçıvan · erguvan (Nisan'da mor), fıstık çamı |
| **Kuzguncuk (Khrysokeramos)** | (1463, −1026), 91 | 167–374 m | adını veren parlak kiremitli eski kilisenin yıkığı, tek duvarda yaldızlı kiremit [bilgi + tahmin] · sıkışık ahşap üst katlı ev · dar dere ağzı · kiremitçi, kayık çeken · incir, dut, erguvan |

- **Bugün (v2):** aynı kutu ev (9, 16, 0, 0, 0, 16, 22 adet). Kandilli, iki hisar: hiç yok. Arnavutköy'ün kuzeyi 64 m'lik kaba arazide ve ayrıntılı zemin renginin penceresi dışında (`dunya.gd:487`: n < 7900, e < 5800).
- **Eski dünyada:** hiçbiri yok.
- **33o (kendi sahnesi):** yürünen inşaat; deniz kulesi, iskele, çıkrık, rakip kuleler `bogaz.gd:174–345`, karşı kıyı 370–450 (kutu hisar, 14 prizma ev). E41'de puanı yok.

### 1.16 Üsküdar (Skutari / Chrysopolis)
- **Yer:** (2950, 1900) r520, v2 (1032, −665) r182; form 12 v2 (1015, −665), kot 5,7. Eski dünya (−700, −2240).
- **Bugün:** v2 ~90 kutu ev (`dunya.gd:635`); eski dünyada 160 CityHouses evi + kutu/silindir mescit (`horn_world.gd:1091–1114`).
- **Görünüş:** 7a/7b/11: konulur ve form alınır; 1,7 m göz, 360°. 11'de gece. 17/19/29 ailesinde ~640 m [yol.md].
- **İmza:** yüz yıldır Osmanlı: tek kısa minareli küçük mescit, kervan iskelesi · kerpiç-ahşap alçak ev, saz ve kiremit karışık dam · kumlu sahil yolu, hayvan izi, gübre · deveci, at taşıyan sal, nalbant · çınar, servi, arkada bağ.
- **Bölüşme:** P12 uzak kıyı şeridi (k1/k2) ve mescidi yapıyor. Eksik: form çevresinde ~60 m'lik yürünen çekirdek (8–12 ev, meydan, kuyu, çeşme yalağı, iskele başı, ahır).
- **Batırılmayacak:** form 12'nin katı kapağı ve yüksekliği.

### 1.17 Damalis / Kız Kulesi: P12'nin
- v2 (703, −486), `dunya.gd:851`; eski dünya (−560, −2072), `horn_world.gd:1083`; form 10 adacığın zemininde (`sehir.gd:4011`). P12 EK_3 iki ölçüyü de yapıyor. Üsküdar ekibi yalnız kıyıdan bakışı denetler.

### 1.18 Haydarpaşa koyu
- **Yer:** bugün (3300, −500), v2 (1155, 175); öneri (3500, −1300), v2 (1225, 455). ~20 kutu ev, denizden kopuk tepede. En yakın bakış 141 m (öneride 338 m).
- **İmza:** köy değil koy: geniş ıslak çayır ve otlayan at sürüsü · iki çoban barakası, taş ayazma kulübesi [tahmin] · sazlı bataklık, koyu çamur · çoban, tuzcu [tahmin] · kamış, söğüt, tek çınar.

### 1.19 Khalkedon (Kadıköy)
- **Yer:** (3760, −2070) r650, v2 (1316, 724) r227; eski dünya (380, −2300). v2 ~155 kutu ev; eski dünyada 130 uzak kutu ev + 70 servi (`horn_world.gd:1116–1155`).
- **Görünüş:** v2 en yakın 407 m; uçuşta Marmara ufkunun baş köşesi. Eski dünyada 1 km'den uzak (kodun kendi notu).
- **İmza:** iki koy arasında düz burun, ortasında çökmüş büyük kilise (Aya Euphemia) [belge: "harap kilise kalıntısı"] · soluk taş yıkıntının içine yaslanmış kerpiç evler · buğday ve bağ düzlüğü · rençber, küçük balıkçı · zeytin, servi, bağ.

### 1.20 Anadolu bağları ve tepeleri
- **Yer:** B_ANADOLU'nun köy dışı kısmı: (2900, 1900)'e < 2.600 m ya da n < 1000; ötesi "Anadolu tepeleri" (`geo.gd:589–595`). v2 x 790…4200.
- **Bugün:** çalı, ağaç, kutu ev, ot konisi. Çamlıca sırtı arazide var (haritada açık tepe).
- **İmza:** Çamlıca'nın yuvarlak sırtı · kerpiç bağ evi · şeritli bağ ve sürülmüş tarla, sırta çıkan kervan yolu · bağcı, deve katarı · fıstık çamı öbeği (Çamlıca), badem, erguvan.

### 1.21 Trakya ovası, koruluklar, boşalmış köyler
- **Yer:** kara surunun 2.600 m batısından sonrası + Haliç'in kuzeyi (`geo.gd:596–613`), v2 x −2870…2270; içi F1'in.
- **Bugün:** 40 m'de bir ot konisi, ağaç ya da çalı; tarla deseni yalnız zemin renginde. 35o kendi sahnesinde ufku küre tepelerle kapatıyor (`thrace_road.gd:528`).
- **Görünüş:** 7/11 uçuşunun batı ve kuzey ufku (ordugâhın hemen ardı, 0–2 km); 8y, 12b, 28o'da surun ötesi; 35o'da yol kenarı.
- **İmza:** kapısı açık, damı yanmış boş köy, dumanı tüten ambar [belge: "yakılmış köyler"] · kararmış kerpiç, saz · hasat edilmemiş buğday, tekerlek izli Edirne yolu, kütük tarlası · odun kesen azap, sürü güden çoban · meşe korusu, gelincik, katırtırnağı.
- **Eklenecek:** en az üç boş köy (öneri yerleri ekip seçer; bugün Trakya'da KOYLER satırı yok), Studios yakınındaki küçük kale (−4621, −1234; CSV; F1 alanında).

### 1.22 Pege (Balıklı) ayazması
- **Yer:** Silivrikapı'nın dışında; CSV yalnız "dışarda" diyor (kapı −5041, −489; batarya −5545, −489). Tahminî (−5120, −250), v2 (−1792, 88). F1'in Anadolu kanadının içinde.
- **Bugün:** hiçbir şey yok. ISTANBUL_PLAN'da M05'in yer işaretiydi.
- **İmza:** servi korusu içinde küçük kubbeli manastır, önünde taş ayazma havuzu [bilgi] · tuğla-taş, sökülmüş kurşun · ıslak taş basamak · ordugâhın su nöbetçisi, sakalar · servi, ıhlamur.

### 1.23 Adalar
- **Yer:** `dunya.gd:1113` sekiz ada; merkezden Kınalı 4,4 km, Sivri 5,1 km, Büyükada 7,2 km (oyun).
- **Bugün:** 14 dilimli tek renk koniler. 19'da ufuk adaları düz silindir (`chapter19.gd:421`, E41 `brigantin_ege` 3/3: "sarı üçgen piramit").
- **İmza:** her adanın gerçek sırt çizgisi (Büyükada iki tepe, Heybeli çift kambur, Sivri tek diş, Yassı düz) [bilgi] · tepede bir manastır lekesi, Büyükada'da yanık kule izi [bilgi] · kızıl kıyı kayası · – · koyu çam örtüsü. Uzaklıkla mavileşir.

### 1.24 Ufuk ve Boğaz sırtları
- **Bugün:** `dunya.gd:1104` altı düz renk şerit; 1,5°'de bir köşe. Eski dünyada üç dev küre (`horn_world.gd:945`).
- **Görünüş:** her v2 açık hava karesinin üst çizgisi; uçuşta sürekli.
- **İmza:** kat kat dört ton (yakın koruluk, orta sırt, mavi Aydos–Kayışdağı, solgun Samanlı) · – · ince tarla yamaları · uzak duman sütunları · ağaç çizgisi kenarı. P8'in göğü ve pusuyla aynı renk tablosundan.

### 1.25 Osmanlı ordugâhı: F1'in, yalnız sınır
- Kara suruna 150–2.600 m, e < −4300, n < 4200 (`geo.gd:596–602`) + Zağanos kutusu + Galata bataryası + kızak yolu öğeleri + Diplokionion üssü (`ordugah.gd plan()`). Bölünme önerisi: **çadır, batarya, insan F1'in; köy, bağ, iskele, manastır, dere bizim.** Diplokionion'un sütunları ve kızak yolu bizim, çevresindeki çadırlar F1'in.

---

## 2. Kitte olmayan parçalar (birden çok semt ister; önce bunlar)

| Kod | Parça | Kim ister | Öneri |
|---|---|---|---|
| KE | köy evi 4 tür: kıyı balıkçı evi, kerpiç-saz dam, ahşap üst katlı, taş bağ evi; her birinin yıkık/boş hâli | bütün köyler | P4'ün evleri şehir evi (22 parça, hepsi `ev31_*` / `ev_*_sira|dukkan|firin`); duvar ve çatı gereci yeniden kullanılır |
| KI | küçük tahta iskele (P11 `IskeleKazigi` ile), kayık kızağı, ağ sırığı, balık sergisi | 9 kıyı | P11 `kayik` hazır |
| KD | kuru taş duvar, taraça, bağ kulesi, çit kapısı | 1.2, 1.7, 1.18–1.21 | duvar 6 m dilim |
| KS | sazlık öbeği, söğüt, kavak, dere yüzeyi, balçık kenarı | 1.3, 1.6, 1.7, 1.18, hisarlar | P9'da kamış, söğüt, kavak, meşe YOK; dere P8 suyundan |
| KM | Osmanlı mescidi (P12), kervan ahırı, su yalağı | Üsküdar | – |
| KH | hisar: yuvarlak dev kule, kare kule, yamaç suru, bitmemiş/iskeleli hâl | iki hisar + 33o | P12 `mimari.py` ile; k0 yalnız 33o için |
| KZ | kızak yolu dilimi (kalas, ray, yağlı tomruk), gemi beşiği, ırgat, yağ kazanı | 2, 1.4, 1.8 | `slipway.gd:2780 kizak_kur`, `:2833 kutuk_xf` ölçü kaynağı |
| KA | iki antik sütun + kaide | 1.8 | P12 sütun gereciyle, küçük iş |
| KU | ada ve sırt silueti (yükseklik eğrisinden), uzak koru şeridi, duman | 1.23, 1.24 | tek ağ, tek malzeme |

Hazır ve hemen kullanılır (teslimde var; hepsi 8 almış değil): P12 `kilise_hac` (11 × 11 m, tepe 9,5; 5.646/771/148 üçgen), `kilise_tek` (4,6 m; 2.409/2.409/139), `kilise_yikik` (11.269/2.086/271, son hâli puanlanmadı); P11 `gemi`, `kopru`, `esya` (24 eşya), 9 çadır, `sancak`; P9'un 28 bitkisi; P10 "kiyi" ve "trakya" yöreleri; P8 su ve gök.

---

## 3. Ekip bölme önerisi

| Ekip | Semtler | Yakınlık | Kabul kareleri |
|---|---|---|---|
| **K-A Üsküdar ve Anadolu** | 1.16 çekirdek, 1.18, 1.19, 1.20, 1.15 Kuzguncuk, Beylerbeyi + ortak KE, KI, KD | k0 yalnız Üsküdar | form 12'den dört yön 1,7 m (gündüz, gece); 60 m tepeden; Kız Kulesi'nden kıyı; 400 m'den Khalkedon |
| **K-B Haliç'in kuzeyi** | 1.3, 1.4, 1.5, 1.6, 1.7, 1.2 + KS, KZ | k0: 2, 17o, 18, 31o | o bölümlerin kendi kareleri + v2 uçuş 60 m |
| **K-C Boğaz ve hisarlar** | 1.8, 1.9–1.13 + KH, KA; 33o sahnesi | k0 yalnız 33o; Diplokionion k1 | 33o iskele ve kule tepesi; 29o kıyısı; uçuş sınırından Beşiktaş ve Boğaz |
| **K-D Kır, ova, ufuk** | 1.20 dış, 1.21, 1.22, 1.23, 1.24 + KU; 19 ve 35o ufku | uçuş ve sur üstü | sur üstünden batı; 110 m'den dört yön; 19 güverte |

Ayırt edilme sınavı: her semtten bir kare, adsız karışık; taze eleştirmen imza listesinden eşlesin. Eşleşmeyen semt puanı kaç olursa olsun döner.

**Sıra (oyuncunun göz hizasında geçirdiği yere göre):** Kasımpaşa/kızak (2, 17o) → Hasköy/köprü (18) → Eyüp (31o) → Üsküdar çekirdeği (7, 11) → 33o Boğazkesen → Diplokionion (29 ailesi, 7) → ufuk ve ova (her kare) → Khalkedon, Kuzguncuk, Haydarpaşa → Ortaköy, Beylerbeyi, Arnavutköy → Kandilli ve iki hisarın v2 silueti.

**Yerleşim kuralı:** semt bir kez gerçek (e, n) ile tanımlanır; v2 × 0,35, eski dünya `CityGeo.real_to_world` (`city_geo.gd`). Eski dünyada yer dar: köyün bütünü değil çekirdeği konur. 2, 17o, 18, 31o ve 33o'da eski düğüm görünmez çarpışma olarak kalır (Haliç ekibinin `halic3d.gd` kalıbı: `layers = 0`).

**Bütçe [tahmin]:** köy başına v2'de ≤ 12 çizim, ≤ 25 bin üçgen uzaktan; Üsküdar çekirdeği konunca ≤ 60 çizim, ≤ 250 bin üçgen; bütün dış kıyı ek paketi ≤ 14 MB (sert tavan 160, bugünkü plan ~146). Yeni parçalar eskinin yerine geçer: `_karsi_kiyilar`'ın "ev" örnekleri kaldırılır.

---

## 4. Boşluklar
1. Kandilli koordinatı denizde; köy hiç kurulmuyor. Anadolu Hisarı'nınki de suda.
2. Kosmidion `KOYLER`'de CSV ve `city_geo.gd`'den ~800 m kuzeyde; Haydarpaşa tepede; Kasımpaşa kıyıya değmiyor; CSV'nin Kâğıthane ağzı 62 m'lik tepede.
3. P12'nin Üsküdar görevi 200 m'yi en yakın sayıyor; form 12 oyuncuyu köyün ortasına indiriyor. Yürünen çekirdeğin sahibi yok.
4. İki hisar v2'de hiç yok; 33o'nun hisarı ayrı sahnede, sahipsiz ve puansız.
5. Köyler tek kutu evden; köy evi, iskele, kuru duvar, sazlık, söğüt, meşe, mescit, hisar, kızak dilimi, ada silueti kitte yok.
6. Yürünen 2, 17o, 18, 31o Eyüp eski dünyada: v2'ye yapılan iş orada görünmez. E41'de hiçbirinin ekibi yok; 31o, 33o, 35o, 29 ve 29o'nun puanı da yok.
7. 10g/27'nin karşı kıyısı ve Fatih'in burnu (`galata.gd:620–734`, 4/4) P14 yazısında adıyla geçmiyor.
8. Pege, Studios yakınındaki kale, yakılmış Trakya köyleri hiçbir listede yok. Therapia (6133, 13944) arazi verisinin dışında (n en çok 11.000).
9. Kıyı yamacı her yerde aynı; dere yüzeyi, dere ağzı düzlüğü ve kumsal yok. Boğaz'ın kuzeyi 64 m kaba arazi ve düz tarla rengi.
10. Kızak yolunun başı kodda Tophane, CSV'de Beşiktaş; köprünün yeri kodda Ayvansaray üstü, CSV'de Cibali. Koda uyulması öneriliyor.
11. Donanma ve kızak yolu tarihe bağlı; eski dünyada anahtar var; v2'de `IstOrdugah.tarih` 28 Nisan'a sabit ve yalnız kuşatma kulelerini, lağımları süzüyor (`ordugah.gd:29, 146–150`). Bölüm 7 (24 Nisan) ile 11 (25 Nisan) için sorun yok; başka tarihli bölüm v2'ye taşınırsa var. Yeni parçalar bu iki anahtara bağlanmalı.
12. Uçuş sınırı ve kayık rotası hesapla bulundu; oyunda sınanmadı. Yürüyerek karşı kıyıların ne kadarına çıkıldığı da sınanmadı.
13. Kimlik satırlarındaki [bilgi] ve [tahmin] etiketliler (Boğaz köylerinin kiliseleri, adaların manastırları, Hasköy'ün çömlekçisi) depodaki belgelerde yok; ekip yapmadan önce kaynak bakmalı.

## 5. Okunan yerler ve kural sapmaları
Okundu: `geo.gd`, `dunya.gd`, `sehir.gd` (1905–2104, 3944–4030), `baglama.gd`, `ordugah.gd`, `ordugah_donanma.gd`, `gemiler.gd`, `galata.gd` (ist ve level), `horn_world.gd`, `world1453.gd`, `world_flight.gd`, `world_walk.gd` başı, `nihat_powers.gd` ilgili yerler, `bogaz.gd`, `chapter31o.gd` Eyüp evresi, `chapter17o.gd`, `chapter18.gd` ve `slipway.gd` parça parça, `chapter19.gd` deniz, `sea_battle.gd` kıyı, `thrace_road.gd` ufuk; E41 `yerler.csv`; ISTANBUL_1453, _GORUNUS, _PLAN, ORDUGAH_1453, ISTANBUL_YERLER.csv ilgili satırlar; P4, P8–P12 teslim listeleri, P14 ve P12 EK_3 görev yazıları.
Sapmalar: (a) oyun deposundaki ilk fetch'lerde `--no-filter` yazmayı unuttum (dallar: halic39, ist3d-oyun, envanter41, f1-ordugah); depoda süzgeç olup olmadığına bakmadım. (b) İzinli küme dışında salt okuyan `git status`, `git log`, `git for-each-ref` ve `git show --stat` çalıştırdım; bir `git grep`'i gc değişkenleri olmadan çağırdım. (c) Hesap betikleri ve bir `halic3d.gd` kopyası oturumun geçici klasöründe: `/tmp/claude-0/s/980617975886/scratchpad/`. (d) İki depoda `refs/koy/semt_*` adlı yeni referanslar açtım.
