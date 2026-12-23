# Oyuncunun yolu: hangi semt nereden, ne kadar yakından görünüyor

23 Aralık 2026. Salt okuma: çalışma ağacı `/home/user/nothistorygame` (d37de785a), `refs/koy/env41`, `refs/koy/semt_oyun`, `refs/koy/semt_halic39`.
Godot koşusu, sınama ve kare çekimi YAPILMADI. Satır numarası olmayan yargılar ve "tahmin" yazanlar doğrulanmadı.

Ölçüler
- v2: gerçek metre × 0,35 (`geo.gd`). "Dünya m" = oyuncunun yürüdüğü metre.
- Eski dünya: semtin gerçek yeri oyunun kendi dönüşümüyle (`scripts/world/city_geo.gd` `real_to_world`) haritaya düşürüldü, bölümün bölge sıfırından kuş uçuşu uzaklık alındı. Oyuncu o sıfırın çevresinde gezdiği için ±60 m oynar.
- Süre: envanterin kare payından (4 sn'de bir kare; en küçük pay 0,08 = 1 kare → %1 ≈ 51 sn). Otomatik oynatmanın süresidir; gerçek oyuncu daha uzun kalır. Envanterde olmayan bölüm: "ölçülmedi".

## 1. Sonuç

1. Oyunda şehri gösteren DÖRT ayrı kurulum var. v2 (yeni şehir) yalnız 11 bölüm parçasında görünür. 32 parça eski sıkışık dünyada, 15 sur bölümünde şehir HİÇ yok, menü, arena ve 4b eski kendi setinde.
2. Oyuncunun dakikalarca içinde yürüdüğü şehir yeri azdır: saray mahallesi, Romanos kapısının içi, Ayasofya önü, Galata rıhtımı, Petrion/Fener, Blakherna suru, Haliç ağzı rıhtımı, Kasımpaşa yokuşu, Eyüp. Bunların yalnız ilk ikisi v2'de.
3. Yarımadanın geri kalanı (Hipodrom'dan Yedikule'ye) yalnız 7 ve 11'in uçuşunda görülür. Orada çatı, sokak izi ve siluet önemlidir; cephe ayrıntısı değil.
4. Semt parçaları gerçek koordinatla tanımlanıp iki dünyaya da yerleşecek biçimde yapılmazsa, işin büyük bölümü oynanan bölümlerde görünmez.

## 2. Bölüm → dünya → semt

### 2a. v2 kullananlar (semt işi burada hemen görünür)

| Bölüm | Kanıt | Semt | Işık | Nasıl |
|---|---|---|---|---|
| 6b | `sur_set_hub.gd` BOLUMLER, `baglama.gd:179` | saray mahallesi, Romanos kapısı içi | gündüz | yürünür + çatı + 3 seyir noktası |
| 7a | `chapter7.gd:75`, `:93` | ordugâh, sonra bütün şehir | gündüz | yürünür + uçuş (3.000 m menzil, 110 m tavan) |
| 7b | aynı | saray mahallesi, sonra bütün şehir | gündüz | yürünür + uçuş |
| 8y | `baglama.gd:157` | Romanos kapısı, peribolos, ova | şafak | yürünür |
| 10h | TOLGA_ACIK `baglama.gd:39` | saray mahallesi, kapı | gündüz, gece (`chapter10h.gd:83`) | yürünür |
| 11 | `chapter11.gd:67`, `:82` | ordugâh, sonra bütün şehir | GECE | yürünür + uçuş |
| 12b | TOLGA_ACIK | iç sur yolu; şehir ve ova manzarası | gün batımı (`chapter12b.gd:58`) | yürünür, sur üstünden bakış |
| 13 (şehir dalı) | `chapter13.gd:220` | saray mahallesi | gündüz (tahmin) | yürünür |
| 23 | `chapter23.gd:54` | saray mahallesi | gündüz (tahmin) | yürünür |
| 24 ilk yarı | `chapter24.gd:79` | saray mahallesi, cadde | gündüz, fırtına | yürünür |
| 31o ilk evre | `chapter31o.gd:203–227` | Romanos caddesi (yağmalanmış) | gündüz | yürünür; IST3D kitini kuran tek yer |

### 2b. Eski dünyada (World1453) kalanlar: yeni semt BURADA GÖRÜNMEZ

| Küme | Bölümler | Kuran | Oyuncunun semti | Işık |
|---|---|---|---|---|
| Ordugâh | 6a, 9, 10, 10b, 10z, 13 (ordugâh dalı), 16, 24o, 25 ilk yarı, 43o | `camp_day.gd:67` "camp" | ordugâh; şehir surun ardında ufukta | gündüz; 24o, 25, 43o sonu ve 10z sonu gece |
| Ayasofya | 24 ikinci yarı (`:397`), 25 (`:580`), 26 (`:2538`, `:3117`), 31o (`:1018`), 44b (`:170–171`) | `byz_city.gd:182` "byz_aya" | Augustaion, Ayasofya önü, Yerebatan üstü | akşam, sis, gündüz |
| Galata | 10g, 13 (Galata dalı), 27 | `galata.gd:49` "galata" | rıhtım, kule meydanı | gündüz |
| Haliç ağzı | 17, 19, 19o, 29, 29o | `sea_walls.gd:52` "horn_chain" | Eugenius, Neorion rıhtımı, zincir | gece, şafak; 29 ailesi öğleden sonra |
| Haliç içi | 18 (`:108`), 18b (`:86`) | "horn_bridge" | Hasköy yakası ve Blakherna önü | gündüz |
| Petrion | 38o (`:117`), 39o (`petrion.gd:56`) | "horn_wall_o", "petrion" | Petrion ve Fener | gece → öğle; akşam → gece |
| Blakherna | 30, 30o | `blachernae.gd` "blachernae" | Blakherna suru | gece |
| Galata sırtı | 2 (`slipway.gd:91`), 17o (`chapter17o.gd:142`) | "slipway", "springs" | Kasımpaşa, Pınarlar | gündüz (tahmin); gece |
| Eyüp | 31o ikinci evre (`:771`) | "eyup" | Eyüp | gün batımı |

18b'nin bir istisnası var: `refs/koy/ist_halic39` dalında görüntü halic3d kitiyle değişti; ana ağaca henüz girmedi.
Eski dünyada iki şey zaten ortak: evler v2'nin ev diliyle çizilir (`city_houses.gd:56` → `IstSehir.houses`) ve v2 anıt parçalarının bir kısmı eski haritaya da konur (`sehir.gd` YER tablosu). Yerleşim, sokaklar, kıyı surları ve Galata eskidir. Eski haritada bilerek KURULMAYANLAR: Konstantin Forumu, Mese, Bozdoğan, Tekfur, Anemas, Altın Kapı, Haliç kapıları ve bütün Galata modülü (`sehir.gd` YER "skip", MOD_SKIP).

### 2c. Şehrin hiç kurulmadığı bölümler

`sur_set_sahne.gd:10` ve `:279`: "Sur uzantısı/şehir kurulmaz". Surun şehir yanında yalnız 86 m derinlikte düz çimen levha var (`sur_oyun_parca.gd:33–43`), ardı boş.
Bölümler: 0, 20, 20o, 21, 22, 22o, 25 son sahne, 26 (sur kısmı), 26o, 28o, 32o, 36b, 37o, 41o, 42b.
- Şehir yanı en çok 42b'de önemli: talim meydanı iç surun 20 m kadar içinde, sabah ışığında (`chapter42b.gd:19`, `:68–80`).
- 26'da fetih caddesi FallenCity'nin 140 ilkel evlik siluetiyle kapanır (`fallen_city.gd:360–373`); 31o aynı caddeyi v2'nin önünde kurar (`fallen_city.gd:59`).
- 20, 21, 22, 25, 36b'de oyuncu iki sur arasındadır; iç sur şehri kapatır, eksiklik yalnız sur yolundan görünür (tahmin).
- 20o, 22o, 26o, 28o, 32o, 37o, 41o ova yanından bakar; surun üstünden hiç kubbe, çatı görünmez.

### 2d. Kendi seti olanlar

4a (ordugâh), 4b (`chapter4.gd:99`: `in_world` verilmez, `sea_walls.gd:54–60` kendi suyunu, şehrini ve karşı kıyısını kurar), 17'nin Edirne arası, 33o (Boğazkesen), 34o, 35o (Edirne, Trakya), ana menü (`title_backdrop.gd:54` eski LandWalls, 28/29 Mayıs gecesi) ve arena (LandWalls; şartnameden). Bir de FallenCity'li 26.

### 2e. Uçuş

- Gerçek uçuş yalnız 7 ve 11, ikisi de v2. Tavan 110 m, menzil 3.000 m (`chapter7.gd:29`, `:93`; `chapter11.gd:82`). Hız 18, süzülüşte 32 m/sn (`nihat_powers.gd`).
- Uçuş hedefleri: Ayasofya, Hipodrom, Konstantin Sütunu, Havariyun, Bozdoğan, zincir, Galata, Blakherna, kara surları. Konma yerleri arasında Galata Kulesi, Konstantin Sütunu ve Ayasofya var. Oyuncunun en çok bu dokuz noktanın çevresinde dolaşacağı tahmin.
- Romanos kapısından Ayasofya 1.720 dünya m: süzülüşte ~55 sn, hızlı uçuşta ~95 sn. 150 m'lik bir semt 5–8 sn'de geçilir.
- 43o'nun dronu 60 m tavanla ordugâh çitinde kalır, ESKİ dünyadır; suru geçemez.
- "13 kuş" ve "24 kuş rehberi" adıyla kodda bir şey bulamadım (chapter13 ve chapter24 dahil). "Serbest gezinti" adında ayrı kip de yok; eski dünya bölümlerinde bütün harita yürünür (`world_walk.gd`), kum havuzu düz ovadır.

## 3. Semt × yakınlık

Y = bölüm oyuncuyu oraya götürüyor. Uzaklıklar dünya metresi.

| Semt | Yürünür | 25–100 m | Uçuş (7 gündüz, 11 gece) | Ufuk | Süre (bot) | Envanter A/B | Ekip |
|---|---|---|---|---|---|---|---|
| Saray mahallesi (Lykos'un kuzey yamacı; gerçek −3540, 845) | 6b 7b 10h 13 23 24 · v2 | – | evet | 12b | ~7 dk (huzur 5,0 + cadde 2,1) | 4,5/4,5 · 6,5/6,5 | YOK |
| Romanos kapısı içi ve cadde | 6b 7b 10h 8y 12b 31o · v2; 26 · FallenCity | – | evet | – | ~4,5 dk + 26, 31o ölçülmedi | 5,5/5 · 6/6 · 7,5/7 | P5, P2; şehir yanı kısmen |
| Sur içi meydanı (42b) | 42b · şehir yok | – | – | – | ölçülmedi | 21'in gecesi 4,5/3,5 | YOK |
| Ayasofya, Augustaion, Yerebatan üstü | 24 25 26 31o 44b · eski | Hipodrom, Büyük Saray, Aya İrini 70–175 m | en çok uğranan hedef | 6b (yön hatalı, §6) | 0,5 dk; 25, 26, 31o, 44b ölçülmedi | 5/5 | anıt P12; çevresi YOK |
| Galata (rıhtım, kule meydanı) | 10g 27 13 · eski | kule 58 m | hedef + konma | 17o 187 m, 2 407 m, 17/19/29 382 m | ~2,2 dk; 27 ölçülmedi | 6,5/6,75 · deniz 4/4 | P14 |
| Petrion, Fener | 39o · eski | 38o 85–160 m | Haliç kıyısı boyunca | 6b, 18 | ölçülmedi | – | YOK |
| Blakherna | 30 30o · eski | 18, 18b ~62–100 m; saray 35 m arkada | hedef | – | 18+18b 2,3 dk; 30 ölçülmedi | 5,5/5 · 4,5/4 | Haliç (yalnız 18b) |
| Haliç ağzı: Eugenius, Neorion | 17 19 19o 29 29o · eski; 4b · kendi seti | zincir | hedef (zincir) | Galata'dan 240 m | ~5,4 dk (kayık gecesi, şafak, rıhtım); 29 ölçülmedi | 5,5/5 · 5/5 | YOK |
| Kasımpaşa, Pınarlar | 2 17o · eski | – | geçerken | 10g | ~2,5 dk | 5,5/5,5 · 6,5/6,5 | YOK |
| Eyüp | 31o · eski | – | uzakta | 18 | ölçülmedi | – | YOK |
| Hasköy | 18 (Osmanlı yakası) · eski | 18b karşı kıyı 62 m | uzakta | 38o 148 m | 0,9 dk (yukarıdaki 2,3'ün içinde) | 4,5/4 | kısmen Haliç |
| Venedik, Amalfi/Pisa, Ceneviz rıhtımları | – | – | Haliç kıyısı boyunca | 10g/27'den 200–280 m, gündüz karşı kıyı | – | – | YOK |
| Zeugma/Unkapanı, Petra/Balat | – | 38o, 39o 35–85 m (Petra) | geçerken | 2'den 340 m | – | – | YOK |
| Hipodrom, Büyük Saray | – | Ayasofya bölümlerinden ~170 m | hedef | – | – | – | P12 anıtlar; mahalle YOK |
| Konstantin Forumu, Tauri, Mese | – | – | hedef + konma | Ayasofya'dan 240 m | – | – | YOK |
| Havariyun, Bozdoğan, Pantokrator/Zeyrek | – | – | hedef, güzergâhın ortası | saraydan 396 m (Havariyun) | – | – | P12 anıtlar; mahalle YOK |
| Khora/Kariye, Edirnekapı | – | 30'dan 160 m | Blakherna yolunda | saraydan 576 m | – | – | YOK |
| Deuteron, Kyparission, Lykos | – | – | kalkıştan sonraki ilk 200–350 m | saray mahallesinden 200–225 m | – | – | YOK |
| Aksaray/Bous | – | – | Ayasofya yolunun güneyi | – | – | – | YOK |
| Xerolophos, Mokios | – | – | güzergâh dışı | saraydan 247–466 m | – | – | YOK |
| Vlanga/Langa, Kontoskalion, Hormisdas, Bukoleon | – | – | güzergâh dışı (Marmara) | Ayasofya'dan 300–520 m | – | – | Bukoleon P12 |
| Psamathia, Studios, Yedikule | – | – | güzergâh dışı; kapıdan 720–900 m | – | – | – | Altın Kapı P12 |
| Mangana, Sarayburnu | – | – | Ayasofya'dan sonra | 17/19/29'dan ~90–150 m, 24'ten 131 m | – | – | YOK |
| Kız Kulesi, Üsküdar | – | – | menzilde (kapıdan 2.400 / 2.750 m) | 17/19/29 492 / 640 m, Ayasofya 592 m | – | – | P12 |
| Beşiktaş | – | – | kapıdan 2.650 m; harita sınırının içinde mi belirsiz | 17/19/29 ~425 m (tahmin) | – | – | YOK |
| Kadıköy, Boğaz köyleri | – | – | Kadıköy menzil dışı (3.180 m) | siluet | – | – | YOK |
| Ordugâh | 10 bölüm eski; 7a, 11 v2; 4a kendi seti | – | evet | – | ~15 dk | 4/3,5 … 7/7 | F1 bekliyor |
| Edirne, Trakya, Boğazkesen | 17, 34o, 35o, 33o · kendi seti | – | – | – | 1,9 dk + ölçülmedi | 5/5 | ayrı iş |

Ek ölçü: planlanan bölüm süreleri 6 ve 7'de 12'şer dk, 10'da 10, 11'de 8 dk (`docs/CHAPTERS.md:280–285`). Kuşatma bölümlerinin çoğunda hedef 10–14 dk (`docs/OTTOMAN_NEW_B.md`). Bunlar bot süresinden uzundur; tablodaki dakikaları alt sınır sayın.

## 4. Öncelik sırası

Ölçüt: yakınlık × süre × düşük puan × sahipsizlik × yeni işin bugün görünür olması.

1. **Saray mahallesi.** En uzun süre, en düşük puan, ekibi yok, zaten v2'de: yapılan iş ertesi gün altı bölümde görünür. Bizans'ın yoksul ve onarımlı saray çevresi olarak ayırt edilir.
2. **Ayasofya–Augustaion.** Beş bölüm, hikâyenin doruğu, uçuşun ilk hedefi. v2 burada bölümler için meydanı şimdiden boş tutuyor (`sehir.gd:2884` `_meydan_rect`, 55 × 50 m). Önce taşıma, sonra semt.
3. **Romanos caddesi, sur dibi ve Lykos** (31o, 26, 8y, 42b). 31o kiti hazırlanıyor; aynı parçaları 26 ve 42b'ye vermek yeni üretim istemez.
4. **Galata.** Üç bölüm yürünür, yedi bölümden ufukta, uçuşta konma yeri. P14 üretiyor; eski "galata" bölgesine takılmazsa 10g, 13 ve 27'de görünmez.
5. **Haliç'in güney kıyısı tek şerit olarak:** Eugenius/Neorion → Venedik/Amalfi/Ceneviz → Zeugma → Petrion/Fener → Blakherna. On üç bölüm bu şeride bakar. Dört ayrı semt karakteri tek kıyı kitiyle verilebilir.
6. **Haliç'in kuzey kıyısı:** Kasımpaşa, Hasköy, Eyüp (2, 17o, 18, 31o).
7. **Uçuş güzergâhı:** Deuteron/Kyparission → Havariyun/Bozdoğan/Zeyrek → Tauri/Konstantin Forumu/Mese → Hipodrom/Büyük Saray → Khora. Semt başına tek büyük ayırt edici iz, çatı rengi ve sokak dokusu yeter. Kareler 60–110 m yükseklikten, gündüz VE gece puanlanmalı: 11 gecedir, envanterde havadan tek kare yok.
8. **Marmara yakası:** Aksaray, Xerolophos, Langa, Kontoskalion, Bukoleon, Psamathia, Studios, Yedikule. Oyuncu ancak özellikle saparsa görür. Bostan, liman ve manastır karakteri uzaktan okunsun yeter.
9. **Ufuk:** Mangana/Sarayburnu (denizden ~90–150 m, öne alınabilir), Üsküdar ve Kız Kulesi (P12), Beşiktaş, Kadıköy, Boğaz köyleri. Tek siluet katmanı.

"Her semt" isteği böylece karşılanır, ama eşit emekle değil: 1–6 yakın plan kalitesi (sokakta 1,7 m gözden ≥8), 7–8 havadan ≥8, 9 siluetten ≥8.

## 5. Eski dünya: çözüm önerisi

**Temel kural.** Semtler gerçek (doğu, kuzey) metreyle bir kez tanımlansın, iki yerleşim okuyucusu olsun: v2 için ×0,35, eski dünya için `CityGeo.real_to_world`. Bu yol var: anıtlar bugün böyle iki dünyaya da düşüyor (`sehir.gd` `attach`, YER tablosu). Eski haritanın ölçeği ortalama 0,285 (v2 0,35; `city_geo.gd`), Haliç çevresinde daha da küçük olduğu için orada semtin bütünü değil çekirdeği (iz yapı + bir sokak) konur (tahmin).

Sırayla:

| Adım | Bölümler | Ne yapılır | Dayanak | Risk |
|---|---|---|---|---|
| A. Ordugâh v2'ye | 6a, 9, 10, 10b, 10z, 13, 16, 24o, 25, 43o | bölüm başında `IstBaglama.hazirla(n)`, numara BOLUMLER'e (`baglama.gd:34`), çıkışta `birak()` | "camp" dönüşümü 7a ve 11'de çalışıyor (`baglama.gd:232`) | 43o'nun dron çiti, bölüm içi eşya yükseklikleri, 9 ve 10z bütçeyi zaten aşıyor |
| B. Ayasofya v2'ye | 24, 25, 26, 31o, 44b | `donusum()`'a "byz_aya" eklenir | alan ayrılmış; 24 ve 31o'nun ilk yarıları zaten v2 | bölümün alanı 64 × 76 m, ayrılan 55 × 50 m: genişletilmeli; iç mekân kapısı hizası |
| C. 26 caddesi | 26 | 31o'nun `_sur_kur_v2` yolu (`chapter31o.gd:203`), FallenCity `v2 = true` | aynı cadde, aynı set | 26 oyunun en ağır bölümü (ortalama 8.231 çizim) |
| D. Sur bölümlerine şehir ufku | §2c'nin 15 bölümü, önce 42b | SurSetSahne'ye v2'nin yalnız uzak katmanı; kesimin v2 yeri belli (`sur_set_sahne.gd:74` harita bunu kullanıyor) | harita dönüşümü + 31o örneği | 0, 20, 22, 25, 26, 26o, 36b, 42b bütçeyi aşıyor: birleşik tek siluet ağı şart |
| E. Haliç ve Galata | 2, 10g, 13, 17, 17o, 18, 18b, 19, 19o, 27, 29, 29o, 30, 30o, 38o, 39o, 31o Eyüp, ayrıca 4b | halic3d kalıbı: eski dünya görünmez çarpışma olarak kalır, kit parçaları bölge dönüşümüyle dizilir | 18b'de denendi (`refs/koy/ist_halic39`) | görünen ile çarpışan ayrışabilir; bölge başına sınama ister |
| F. Menü, arena, 4b | – | LandWalls → SurSetSahne; 4b'ye `in_world = true` | SeaWalls bunu destekliyor (`sea_walls.gd:19`) | menü hafif kalmalı |

E için tam v2 taşımasını önermiyorum: Haliç v2'de daha geniş, köprü, kürek ve yüzme mesafeleri ve süreli görevler değişir.
Bütçe: `docs/PERF.md` 6.000 çizim / 5 M üçgen sınırını 60 sahneden 17'sinin ortalamada aştığını yazar; 31o'da v2 şehriyle tepe 11.544 çizim ölçülmüş. Yeni semtler eskinin YERİNE geçmeli, üstüne eklenmemeli. Gerçek ekran kartında süre ölçülmedi.

## 6. Yol üstünde bulduğum hatalar

1. **6b'nin "Ayasofya" seyir noktası Ayasofya'ya bakmıyor (hesap, ekranda doğrulanmadı).** Bakış noktası yerel (−14, 40, −82) (`chapter6.gd:21`): kamera −95° yönüne, sur boyunca güneye (Mokios ve Marmara yanı) dönüyor. Ayasofya o meydandan 175° yönünde, 1.274 m uzakta: sapma ~90°. Kapanış dönüşü yalnız 20°. Satır "Ayasofya. Minaresiz." diyor. `chapter6.gd:810` yalnız ikinci noktayı (kara surları) düzeltmiş. Yeni dallarda da aynı.
2. **6b'nin "Haliç, zincirin ucundaki kule" noktası** kuleye göre ~42° yana bakıyor (120°'ye karşı 162°); 1.195 m'deki kule karenin kenarında kalır ya da görünmez (hesap).
3. `docs/_kum/BOLUM_MATRISI.md` 18b, 30 ve 38o'yu yeni sur setinde sayıyor; sur yeni, çevreleyen şehir eski.

## 7. Bilinmeyenler

- Envanter 33 bölümü kapsıyor. Süresi ve puanı ölçülmeyenler: 22, 22o, 24o, 25, 26, 26o, 27, 28o, 29, 29o, 30, 30o, 31o, 32o, 33o, 34o, 35o, 36b, 37o, 38o, 39o, 41o, 42b, 43o, 44b. Bunlar şehrin en yakından görüldüğü bölümlerin çoğu.
- Uçuşun gerçek süresi ve oyuncuların hangi hedeflere gittiği bilinmiyor.
- 2, 13 ve 23'ün ışığı koddan kesinleştirilmedi (tahmin).
- Adım A'nın "çağrı + liste" ile yetip yetmediği koşulmadan bilinemez.
