# G29b rapor: şehir evleri gerçek modellerle — model çarpışmaya eğildi

Dal `wip/ev29b` (taban `wip/ev29` 83617819f + görev yazısı). Paket: `wip/gmekan-paket` **24b1b655** (ev3 kiti tamam: 171 sınıf; `ek_tente_1/2`, `ek_tezgah_1`, `ek_sundurma_1` pakette YOK). Godot 4.4.1 başsız. Faz kayıtları `durum.md`.

**Özet.** Çarpışma değişmeden ev3 modelleri ona eğiliyor (oyun içi, köşe başına parçalı doğrusal eğme; tablo başsız araçla). Bölüm 24 v2 şehrinin 176 hedef sınıfından (144 v2 sınıfı + kitin kalan 27'si + 5 mahalle dokusu ölçüsü) **164'ü eğilmiş modelle**; eşlenen **745 / 745 örnek sondadan geçti** (sıkılaştırılmış tanım). Ancak 10 v2 sınıfı (Bölüm 24'te **677 / 8324 ev, %8,1**) ve 2 doku ölçüsü için kitteki model eğme sınırına (KARARLARIM 2) sığmıyor → **v2 bayrağı kural gereği KAPALI** (kural gevşetilmedi); `EVMODEL=1` ile açıldığında bu evler prosedürel kalır. Gereken modeller `model_iste.md`'de. Hub bölümleri ByzCity modeli yokken kapalı (KARARLARIM 4). Başarım bütçesi (çizim, üçgen, video) tutuyor.

## 1. Hedef tablosu

| hedef | sonuç | kanıt |
|---|---|---|
| 1. Model çarpışmaya oturur (eğme) | `scripts/world/ist/ev_egme.gd` (`IstEvEgme`): ezme → y (zemin, kat çizgisi, görünen saçak, sırt / dam, korkuluk) → y bandına göre z (zemin / üst kat; 0,2 m harmanlama; cephe önü ötelenir) → x (yan duvarlar); normaller köşegen Jacobi ters-devriği; LOD yeniden; eğilmiş + LOD'lu ağ `user://ist_onbellek/ev3e/` (DÜZELTME 1, 7). Tablo `scripts/world/ist/ev29b_egme.json` (`tests/_ev29b/egme.tscn`, ölçüm `olc.gd`: bant içi normal·eksen > 0,8 üçgenlerin alan ağırlıklı **dış** kipi, ek x'leri ve merdiven bandı dışlanır, sırt 4 x ortancası; ardından sondanın kendi ışınlarıyla kalıntı düzeltmesi). Sınır: gövde %20 (en büyük 20,0, ortalama 10,1), kısa bant 0,35 m (en büyük 0,34), çatı %45 (en büyük 24). 339 (model, sınıf) kaydı. | `egme_ozet.md`, `kare/egme/*` (sol ham, orta eğilmiş + ek, sağ prosedürel) |
| 2. Ekler | Modelin cephe önüne taşan zemin kat parçaları (tente, direkleri, sandık; ek x aralığında kat çizgisine dek) ve merdivenli evde yan duvar dışındakiler **ezilir** (cephenin 0,06 arkasına; +0,03'te ezilmiş bez cephede lacivert şerit bırakıyordu). Yerine `IstEvModel.ek_ag`: prosedürel evin kendi ek kurucuları (`_shop` levha + tente + tezgâh, `_sundurma` + sıra, `_dis_merdiven` + korkuluk, `_demirci` ağız levhası) **çarpışmanın tam yerinde**, hücre başına birleşik ağ. Katalogdaki `seri/sundurma`, `seri/tezgah` kullanılmadı (DÜZELTME 8); `ek_*` modelleri gelmedi → ek prosedürel. Dış merdiven taşı modelin ortalama duvar rengine boyanır (ΔRGB yapı gereği ≈ 0; aynı "ashlar" desen dili). Bulgu: bugünkü prosedürel `ev()` sundurmanın GÖRÜNTÜSÜNÜ pencere rng'si ilerledikten sonraki x'e koyuyor, çarpışması `_sundurma_x`'te — model evlerde bu artık yok (prosedürel evde dokunulmadı: `evler.gd` yasak). | `kare/egme/ev3_068_*`, `kare/pilot/{once,sonra}_sokak_goz.jpg` |
| 3. Bütün v2 şehri AÇIK | **KAPALI (kural).** Eşlenen örneklerin %100'ü geçiyor; ev kapsaması %91,9 < %97. Eksik: 7×3,4×7 dükkân (182 ev), 5×3,4×6 dükkân (247), 5×3,4×9 teras (118), 4×3,4×8 dükkân (47), 8×3,4×10 düz sıra (26), 6×8,5×11 dükkân (12), 5×3,4×9 düz dükkân (7), 7×8,5×12 kule (6) ve küçük demirci/kule sınıfları + doku 7×6×3,4 düz kulübe, 4×4×2,2 kiremit kulübe. `_houses` bağlandı (DÜZELTME 11). | `model_iste.md`, `egme_sinif.json` |
| 4. Hub ve eski dünya | ByzCity hub: model yok → hub bölümleri KAPALI, "model iste" Faz 0'da. CityHouses/galata/fallen_city/31o/petrion/horn_world: ölçüm tablosu (KARARLARIM 3) → G29c. | `eski_dunya_olcum.md` |
| 5. Yakın plan netliği | `GorselDil.KURAL["ev3"]` (yalnız yeni satır), EvMM ve doku model düğümlerinde `gmodel_kat="ev3"`; 512 px döşenebilir izotropik sıva+taş ayrıntısı (`assets/textures/ev3_ayrinti.res`), 1,2 m, güç 0,22, yalnız parlaklık, 70 m'de söner. Renk sınırları "yapi" ile aynı: ΔRGB 0,040. | `kare/ayrinti/*` |
| 6. Çatı rotası (`c_*`) | Parçalar prosedürel (DÜZELTME 8 G29: `model_mi` c_* için yanlış). Ayakları `~dam` evlerin damına basar: o evlerin sonda dam farkı en çok 0,02 m (11 örnek; ≤ 0,08 ölçütü) → parçalar yerinde, ayak–model yüzey farkı ≤ 0,02 m. | `testler/sonda_son/sonda.txt` |

## 2. Model → eğme → sonda; yer → açık/kapalı

Model × sınıf bant düzeltmeleri: `egme_ozet.md` (339 satır; gövde en büyük %, çıkma farkı, kat çizgisi y'de kullanıldı mı). Özet: gövde düzeltmesi ortalama %10,1, en büyük %20,0; kat çizgisi 311 kayıtta y denetiminde, 28'de yalnız harmanlamada.

Sonda (`tests/_ev29b/sonda.tscn` → `scripts/world/ist/ev29_sonda.json`, çalışma zamanının kendi yolu: eğilmiş ağ + ek ağı):

- **Yeni tanım: 745 / 745 geçti** (en büyük farklar: üst kat 0,15, cephe 0,09, saçak 0,09, dam 0,08, korkuluk 0,02, yan/arka 0,01).
- Eski (G29) tanım, aynı bileşik yüzle: 483 / 745. Eski tanımın tutmadıkları KARARLARIM 1 kalibrasyon kalemleri: tek ek ışını meyveye/payandaya, sırt x=0'da bacaya, cephe ışını dükkân/atölye ağzına, teras dam ışını asma çardağına, ince üst bantta ışın saçak taşmasına.
- Eğmesiz (G29 sonu) ile: 140 örnekten 20 → bugün 745 / 745.

| yer | durum | neden |
|---|---|---|
| v2 şehri (İstanbul gezisi, bağlamasız v2) | KAPALI (kural) | 10 v2 sınıfı + 2 doku ölçüsü modelsiz (`EV29 v2 etkin=false … eksik_anahtar=24`); `EVMODEL=1` ile 7647 / 8324 ev modelli |
| v2 hub bölümleri (6, 10h, 12b, 13, 23, 24) | KAPALI | ByzCity modelsiz (KARARLARIM 4) |
| 31o | KAPALI | fallen_city (G29c) |
| Mahalle dokusu | kod hazır (`doku_ev`): 3 / 5 ölçü modelli | 2 ölçü model iste |
| Eski dünya | prosedürel | KARARLARIM 3 |

## 3. Testler

Bütün koşular Godot 4.4.1 başsız, bu dalın son kodunda (v2 bayrağı kural gereği kapalı; model katmanı açıkken davranış ayrıca `EVMODEL=1` ev_kare/sonda koşularıyla). Koşucu `tests/_ev29b/testler.sh`, çıktılar `docs/_kanit_ev29b/testler/`.

| test | sonuç |
|---|---|
| Parse | `PARSECHECK PASS scripts=389` |
| SURSOZLESME | `SURSOZLESME PASS kalem=13 kesim=8` |
| SUROYUN | `SUROYUN nokta=519 havada=0 gomuk=0 katida=0` |
| WALKTHRU | `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` |
| ESYATEST | `ESYATEST PASS` |
| HALICSONDA | `HALICSONDA OZET carp=661` |
| MARMARASONDA | `MARMARASONDA OZET carp=1837` |
| CITYCHECK 24 / 31o | PASS / PASS (evde=0, havada=0, kopuk=0) |
| STREETCHECK, WALKCHECK, FLIGHTCHECK, MAPCHECK | PASS |
| ISTBOS (gezi `bos=1`) | karşı kıyı %0,2, sur dışı %0,5, şehir içi %0,9, Galata %0 (G29 ile aynı; ev yerleşimi değişmedi) |
| BIRLIK (`tests/_ist/birlik_denetim.tscn`) | `malzeme=621 kategorisiz=0 doygunluk_asan=0 duz_buyuk_yuzey=0 saf_beyaz=0` |
| Sonda (`EV29BSONDA_OZET`) | `ornek=745 gecen=745 oran=1.000 eski_tanim_gecen=483`; ev kapsaması 7647 / 8324 (%91,9) — hedef %97 TUTMADI (model iste) |
| Ev bölümleri ×2 (6, 7, 8y, 10h, 12b, 13, 17o, 21o, 23, 24, 26, 27, 31o, 41o, 42b, 43o; `--max-fps 20`) | koşu 1: PASS 16/16; koşu 2: PASS 16/16; FAIL/TIMEOUT/SCRIPT ERROR/VISAUDIT/YÜKLEME_KESİN 0 |
| `GMODEL=0` ev bölümleri ×1 | PASS 16/16, hata 0 |
| ZFIGHT (6, 13, 23, 24, 27, 31o) | 0 satır |
| GORUNMEZZEMIN | 0 (iki bölüm koşusunda ve GMODEL=0 koşusunda hiç `GORUNMEZZEMIN` satırı yok) |
| Tam paket `tests/run_tests.sh` 4 parça GDERI=0 (MAXFPS=20) | PASS 114 + 113 + 115 + 115 = 457; FAIL 0, TIMEOUT 0, SCRIPT ERROR 0, YÜKLEME_KESİN 0. rc=1 iki parçada: parça 0 `ZFIGHT chapter21o.tscn … area=2.60` (G26b/G29'da birebir aynı satır, önceden var) ve `VISAUDIT float scene=chapter19` (ev dışı kişi, 0,94 m; tek başına iki kez yeniden koşuda çıkmadı); parça 1'de iki koşu (15 `newmodel`, 17 `edirne_policy`) hiç çıktı vermedi — o sırada aynı makinede gece kareleri çiziliyordu (bellek baskısı; oturumda çekirdek bellek öldürmesi bildirildi); ikisi tek başına PASS. |
| Tam paket GDERI=1 (MAXFPS=20) | PASS 114 + 115 + 115 + 115 = 459; FAIL 0, TIMEOUT 0, SCRIPT ERROR 0, VISAUDIT 0, YÜKLEME_KESİN 0, KAVRAMAAUDIT 0. rc=1 yalnız parça 0: aynı önceden var `ZFIGHT chapter21o … area=2.60`. (İlk GDERI=1 koşusu arka plan süre sınırında kesildi; yeniden tek başına koşuldu.) |


## 4. Başarım, yükleme, disk

Ölçüm `tests/_ev29/ev_kare.tscn` (xvfb + opengl3 yazılım, 1600×900), Bölüm 24 dünyası Ayasofya yolu, aynı ev (v=55 sira~dam). Önce = EVMODEL=0 (G29 sonu görünüşü), sonra = EVMODEL=1 (7985 model ev), ılık (`basarim/pilot_*.txt`):

| bakış | önce çizim / üçgen / MB | sonra | fark |
|---|---|---|---|
| sokak göz 1,6 m | 424 / 0,88 M / 757 | 450 / 1,08 M / 1021 | +26 |
| cephe 0,5 m | 523 / 1,27 M / 765 | 554 / 1,48 M / 1029 | +31 |
| köşe | 449 / 1,00 M / 773 | 460 / 1,15 M / 1038 | +11 |
| 70 m tepe | 589 / 1,05 M / 781 | 610 / 1,10 M / 1046 | +21 |
| 200 m geçiş | 571 / 1,27 M / 786 | 731 / 1,69 M / 1049 | +160 |
| 300 m | 539 / 1,22 M / 785 | 650 / 1,48 M / 1049 | +111 |

Bütçe (G29 KARARLARIM 3): çizim ≤ +250 **TUTAR** (en çok +160), üçgen ≤ ×3 **TUTAR** (×1,33), video ≤ +300 MB **TUTAR** (+264). Video belleği ilk ölçümde +840 MB idi: ev3 dokuları kayıpsız içe aktarılıyordu (`compress/mode=0`; `detect_3d` yalnız düzenleyicide çevirir) → 171 `*.jpg.import` VRAM sıkıştırmalı (S3TC/ETC2). Renk ΔRGB 0,033–0,040.

Dünya kuruluşu (ev_kare, ms): önce 34 359 | sonra soğuk 66 218 (eğme + LOD üretimi + diske yazma; katman 12,8 sn) | sonra ılık 39 807 (394 ağ diskten; katman 2,75 sn, `pismis_ag` 4,0 sn). Bölüm yükleme (`load_time`): kural kipinde (v2 kapalı) önce | sonra soğuk/ılık ms: 13: 294/324 | 316/268; 23: 31 920/29 923 | 30 279/29 925; 24: 30 960/30 314 | 29 728/32 445; 31o: 29 843/30 372 | 29 929/29 504 (fark gürültü içinde; `testler/yukleme_{once,sonra}/ozet.txt`). Model katmanı açıkken (EVMODEL=1, ev_kare dünyası):

Disk: `ev29b_egme.json` 0,3 MB, `ev29_sonda.json` 0,05 MB, `ev3_ayrinti.res` 0,3 MB (+ kaynak PNG 0,2 MB); GLB kopyası yok (DÜZELTME 1). Dışa aktarılan paket büyümesi ≈ 0,9 MB (≤ 150 MB); ev3 dokuları sıkıştırmalı içe aktarımla paket içinde 1024² DXT1/ETC2 (~0,7 MB/doku) — kayıpsız ~5,6 MB/dokudan küçük. Çalışma diski: `user://ist_onbellek/ev3e/` ~ 394 dosya.

## 5. Hâlâ kötü olanlar

- **v2 bayrağı kapalı**: 677 ev (%8,1) ve 2 doku ölçüsü için kitteki model sınırı aşıyor. Çoğu 3,4 m saçaklı + 0,7 çıkmalı sınıflar: modelin çıkma altı 3,3–3,4 m'de, çarpışmanın üst kutusu 3,0'da başlıyor; kısa bandı 0,35 m'den çok germek gerekiyor. 5×3,4×9 teras modeli 7,5 m derin (sınıf 9). Kural gevşetilmedi.
- Ekler prosedürel (kutu dili): `ek_tente_1/2`, `ek_tezgah_1`, `ek_sundurma_1` gelince aynı eğme yolundan geçirilecek (kod adları hazır değil: ek MultiMesh'i prosedürel ağı kullanıyor; model gelince `ek_kur`'a eklenmeli).
- Ezilen model tentesi/ sundurması cephe arkasına itildi; kapı girintisinde ezik parça görünebilir (kare `pilot/sonra_sokak_goz.jpg`: çıkma altında model tentesinin üst kenarı kaldı).
- Ayrıntı katmanı ince (yalnız parlaklık, ortalama piksel farkı < 1/255): 1024 dokunun bulanıklığını tam gidermiyor; normal kipi yok (DÜZELTME 13).
- Soğuk ilk yükleme +32 sn (eğme + LOD); ılık +5 sn.
- İçe aktarma: başsız `--import` bu makinede her seferinde 19 000 varlığı yeniden içe aktarıp son adımda ("Finalizing") bellekten ölüyor (16 GB); varlıklar yazılıyor ama dosya sistemi önbelleği kaydedilmiyor. Oyuncu/geliştirici düzenleyicisinde sorun beklenmez.
- `_houses`: Bölüm 24 v2 dünyasında çağrılmıyor; kabul karesi alınamadı.
- Gece kareleri `kare/gece/{once,sonra}_gece_*` (pencere ışıkları modelin pencerelerine oturuyor).
- Kanıt eksikleri: hub (6, 13), Galata (27), 31o, 23, 24 Ayasofya yolu hub bakışı, 43o drone — bu yerlerde katman kural gereği kapalı (görünüş G29 sonuyla aynı); GDERI=1 karakterli kare ve dam/saçak üstünde oyuncu kareleri alınmadı (sonda sayısal).

## 6. "Model iste" listesi

`model_iste.md`: Faz 0 ByzCity ×4 (5,5 × 5 (+0,7) × 6,2/6,6/7,0/7,4); Faz A/D 10 v2 sınıfı + 2 doku ölçüsü (ad, ölçü, mevcut modelin neden tutmadığı, istek). Eski dünya için ölçüm tablosu `eski_dunya_olcum.md` (G29c).
