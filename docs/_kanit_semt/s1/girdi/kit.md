# Hazır parça dökümü, eksik ortak parçalar, paket payı, yayma yolu

23 Aralık 2026. Salt okuma. Kaynak: oyun `/home/user/nothistorygame`, dallar `refs/koy/semt_oyun` (wip/ist3d-oyun), `refs/koy/semt_halic` (wip/halic39); paketler `/home/user/mstrbought` `refs/koy/semt_p1…p14`, `semt_atolye`.
Godot koşusu, sınama, kare çekimi YAPILMADI. İşaretler: **[Ö]** bu çalışmada ölçüldü (dosya baytı, piksel boyu, parcalar.json üçgeni, şehrin kendi önbelleği) · **[R]** paketin kendi raporundan, yeniden sınanmadı · **[T]** tahmin.
Şehir sayıları gerçek yerleşimden: `user://ist_onbellek/sokak_ea1ace48….bin` (23 Ara 10:00, w19kapi_birZ) çözüldü. O sürümde 8.312 ev, 1.101 sokak var; YAYILMA_PLANI 8.529 ev / 1.097 sokak der (başka sürüm).

## 1. Sonuç

1. **Hiçbir yeni parça oyuncunun gördüğü oyunda açık değil.** Kit 31o caddesinde bayrak arkasında (`ist3d.gd:15`, sekiz bayrak da false), 18B ayrı dalda. Bitti sayılan tek paket P3 (Romanos kapısı).
2. **Ev, yaymanın dar boğazı.** 292 türün 10'u hazır: 555 / 8.312 ev (%6,7) [Ö]. Üreteç bugün yalnız kiremit çatılı, dış merdivensiz sıra/dükkân/fırın biçimini kuruyor: 111 tür, evlerin %55'i. **Yoksul kulübe yalnız 4 türle evlerin %17'si, düz damlı dış merdivenli ev 27 türle %15,6**; ikisinin üreteci yok. Son kör puan ~6,3: çoğaltılırsa 6,3 çoğalır.
3. **Paket 160 MB'a sığmıyor.** §5'in kendi kalemleriyle bugün ~191 MB (plandaki iki kesinti yapılmış sayılarak). Üstüne §5'te hiç yazmayan P9–P12 ~145 MB. Dört ek kesintiyle kit ~157'ye iner; eksik ortak parçalar (~10 MB, plan 3 MB ayırmıştı) ancak yakın ev türü 150'den 100'e inerse sığar.
4. **En ucuz sağlam yol: v2 üretecinin çizimini anahtar anahtar kitle değiştirmek.** Çizim ile çarpışma ayrı işlevde, bütün evler tek kapıdan geçiyor, "ya hep ya hiç" model yolu zaten yazılmış. halic3d kalıbı yalnız Haliç/Galata ve uzaktan görülen kareler için.
5. **v2 değişimi tek başına yetmez:** v2 yalnız 6b, 7, 8y, 10h, 11, 12b, 13, 23, 24 (ilk yarı) ve 31o'da görünür. Eski dünya ikinci bir kancaya muhtaç (§5.3).

## 2. Paketler

"Ham" = daldaki dosya boyu. "Pakette" = ekran kartı biçimiyle doku (piksel boyundan hesap) + `.res` ağ (22 bayt/üçgen; YAYILMA ölçümü 21,3–26,1).

| Paket | Teslim edilen parça | Üçgen (hepsi, k0+k1+k2+g) [Ö] | Ham MB [Ö] | Pakette MB | Son kör puan [R] | Durum |
|---|---|---|---|---|---|---|
| **P1** malzeme | kit/kumaş/temas gölgelendiricisi, ince, makro, palet; 32 katman dizisi betikle üretilir | – | 3,2 | 63,9–80,4 (bütün kit dokusu, gök dahil) | 8. tur A 7,88 / B 8,05; 64/96 kare iki 8. Şehir duvarı 8/8/7,5/8 | KARAR 8: başvuru artık şehir duvarı; kalan 0,5 m ve gece dip bandı |
| **P2** sur (şehir yanı) | 48 parça: yüz 2,5 m ×10, yarım ×4, kaide ×3, tepe ×3, silme, köşe ×2, diş ×5, korkuluk ×3, mazgal; 31o'nun iki kulesi ve iki kolu (yerinde) | 119 bin (kuleler 87 bin) | 14,7 | 2,6 + uzak sayfa | tur 31 A 6/6/6/6/6,5/6 · B 6,5/7/6,5/6/7/6,5 | geçmedi; yakında tur 28 daha iyi |
| **P3** Romanos kapısı | 7 parça: yüz, oda, iki kanat, iki koridor, dış | 56 bin (k0 44.604, k1 10.978) | 2,1 | 1,2 | 8/8 · 8/8 · 8,5/8,5 · 8,5/8 · kapalı 8/8 | **BİTTİ**; öteki 8 kapı yok |
| **P4** ev | 7 yanık ev (31o) + 10 sağlam ev + 5 sancak; üreteç `ev_uret.py` | 233 bin; sağlam k0 ort. 8.873, k1 696–900, k2 ~120; yanık k0 13,6–15,9 bin | 13,7 | 5,1 + uzak sayfa | 14. tur A 6,3 / B 6,25; 8 alan kare yok | `yer_tutucu` duruyor; kök kusur sıva yüzeyi |
| **P5** zemin, enkaz, eşya, ateş | 253 parça: döşeme 2,5 m ×8, toprak ×5, kenar ×3, enkaz ×6, temel ×3, eşya (küp, çuval, sepet, araba, tekerlek, kiriş, kömür, ot, çalı, taş, tahta, bez, ok), temas; toz/is/kül/çakıl 31o'ya özel biçilmiş | 610 bin; ortak döşeme yalnız 18 bin | 13,3 | 13,4 | 35. tur A 7,5/7/6,5/6/7/7,5/6,5 · B 7,5/6,5/6,5/6,5/7/7,5/7 | geçmedi; şehre yalnız ortak modüller taşınır |
| **P8** su, gök | iki gölgelendirici, 7 doku | – | 4,5 | 4,9 (P1 satırındaki gök payı) | 29. tur: akşam geçti, gündüz/kıyı/gece 7,5–8,5; fırtına, dalış, kayık, kuş 7–8, ırmak 6,5–8 | 30. tur puansız |
| **P9** bitki | 149 kayıt, 30 glb: servi, çınar, erguvan, fıstık çamı, zeytin, incir, dut, nar, asma, sarmaşık, defne, ot… | 205 bin | 11,9 | 17,5 | 8. tur ort. 7,35; 8/38 kare iki 8 | geçmedi |
| **P10** kır zemini | tek gölgelendirici, 7 katman, makro, arazi betiği | 4 bin | 16,9 | 23,9 | 29. tur: çayır, kıyı 8/8; 18B 7,5/7,5 (28'de 8/8); diz 7/7,5; ova 6,5/7; sur dibi 7,5/7,5 | iki kare geçti |
| **P11** ordugâh, gemi | 285 kayıt, 13 glb: 9 çadır/siper türü, ocak, 20 eşya, kadırga/fusta/kayık/sal, köprü takımı, sancak | 220 bin | 21,1 | 24,0 | 7. tur 13/22 kare geçti | tepe, otağ, köprü uzağı, kıl çadır kaldı |
| **P12** anıt | 32 glb: 15 yapı, 7 sütun ve dikilitaş, hipodrom takımı ×5, Bozdoğan gözü/ucu, **mahalle kiliseleri** `kilise_hac` 6.565, `kilise_tek` 4.957, `kilise_yikik` 13.626 | 540 bin; anıt k0 ≤18 bin, Ayasofya 39,6 bin (üç kademe) | 85,1 | **80,0** (atlas 56,1 + ağ 23,9 [T]) | 10. tur: büyüklerin çoğu ≥8; zayıf: hipodrom oturağı 2–2,5, Iustinianos 6,5–7, Polyeuktos 6–7, Büyük Saray 7–8 | Kız Kulesi, Üsküdar sürüyor (P12·44) |
| **P13** kara suru, ova yüzü | 208 parça: dış sur modülleri, iki dış ve iki iç kule, hendek, poterna, 4 gedik, dolgu, rampa, geniş dilimler | **2,15 milyon**; gedik tek başına 831 bin, dolgu 268 bin | 82,4 | **72** (ağ 47 [T] + üç uzak sayfa 25,2) | 3. tur A 6,5 / B 6,6 | geçmedi; en ağır paket |
| **P14** Galata | teslim yok, 13:15'te başladı | – | – | – | – | dört kilise, sur, liman, ambar, loca, tersane, 3–4 Ceneviz evi |
| **Haliç atölyesi** | sur yüzü ×4, kapılı yüz, dip, konsol ×2, kule yüzü ×4, kule dip/teras/tepe, mazgal ×6, merdiven, kapı, yol, leke, uzak sur, toplar | ölçülmedi | 10,9 glb | – | yakın yüz 8/8; dış yüz şehir duvarının altında kaldı (KARAR 8) | dış yüz P1 `sur18` ile yenilenecek |

### P4 ev üreteci: neyi kurabiliyor

`ev_uret.py:10–27, 275`: plan + çarpışma dökümünden kurar; dükkân tezgâhı ve tentesi, sundurma, çıkma, köşe taşı, kiremit çatı var.

| Biçim | Tür | Ev | Pay | Üreteçte |
|---|---|---|---|---|
| Kiremit çatılı sıra/dükkân/fırın | 111 | 4.545 | %54,7 | **var** (10'u üretildi) |
| Kulübe (4 × 5 m, 2,2 m, moloz) | 4 | 1.413 | %17,0 | yok |
| Teras: düz dam + dış merdiven | 27 | 1.297 | %15,6 | yok |
| Düz damlı sıra/dükkân/fırın | 23 | 577 | %6,9 | yok (düz dam biçimi) |
| Harap ev | 45 | 168 | %2,0 | yanık evden türetilir [T] |
| Demirci | 23 | 154 | %1,9 | yok |
| Latin, konak, kule, ambar, han | 59 | 158 | %1,9 | yok; Latin = P14 ile ortak |

Kaplama [Ö]: en sık 20 tür evlerin %41'i, 50 tür %63, 100 tür %86, 150 tür %95. En sık üç türün üçü de kulübe (488 + 462 + 462). 292 tür yalnız 25 ayrı ölçüden çıkıyor. Hazır 10 tür sıklıkta 16., 20., 22., 26., 33., 47., 54., 82., 104. ve 113. sırada.

## 3. Oyuna takılı olan

| | 31o caddesi (kit) | 18B Haliç |
|---|---|---|
| Kod | `scripts/world/ist/ist3d.gd` + `_gun`, `_kes`, `_ates`; `tools/ist3d/` | `scripts/world/ist/halic3d.gd` (2.949 satır) |
| Dizer | P1–P5'in 31o parçaları | P8, P9, P10, P11, sekiz P12 anıtı, on P4 evi, atölye suru |
| Yöntem | Çevrim dışı birleşik ağ, 54 düğüm; önce bütün dosyalar denetlenir, biri eksikse bölge eski hâliyle kalır (`eksik()` :51, `kur()` :134); eski çizim hacimle kesilir | Eski dünya aynen kurulur, çizimi `layers = 0` ile kapatılır (`_gizle` :199), yeni ağlar MultiMesh; arazi ve şehir önceden pişmiş `pisik/*.scn` (GDScript'te ~25 sn sürüyordu) |
| Çarpışma | değişmez (IST3DCARP; fark 4, hepsi güneş) | değişmez; `visible = false` yasak, yürüyüş çarpışması kapanır (:4–5) |
| Yük [R] | tezgâhta çizim 85–169 (kitsiz 127–227), üçgen +395…+576 bin; kurulum 27–32 kare, en uzun iş 3,3 ms. Gerçek bölüm karesi 1.721–2.853 çizim, 4,5–7,2 M üçgen: yükün çoğu bölümün kendisi | bütün kare 527–1.311 çizim; üçgeni raporda yok |
| Puan [R] | ara 11: ort. 7,21 / 7,54; üç kare 8/8 | 7. tur 6,5–8; hiçbir kare iki 8 değil |
| Eksik | `assets/ist3d` dalda yok, `.res`'ler yerelde üretiliyor: dalı alan biri bayrağı açsa bölge eksik sayılır | ev gölgelendiricisi ve doku dizisi kitinkinden ayrı ikinci kopya |

18B'nin şehri (`_sehir` :2630) **eski dünya planından** okur (`CityPlan.houses_in`), on evi en/derinlik ölçekleyerek bitiştirir (`EV_DIZI` :2623), 190 m'ye k1, ötesine k2 koyar. Yakın hâl (k0) hiç yok: bu dizim içinde yürünen semte taşınamaz.

**Yayın riski (yeni):** `.github/workflows/release.yml:62–78` `assets/models/g` altındaki bütün dokuları kayıplı WebP'ye çevirir. Haliç dokuları tam orada (`assets/models/g/halic`, 39 dosya bugün ekran kartı biçiminde). Yayında 94 MB'lık doku ekran belleğinde ~440 MB açılır, kabartma da kayıplı sıkışır [boydan hesap]. Yeni İstanbul dokuları ya `assets/ist3d` altına taşınmalı ya da adımda ayrı tutulmalı.

## 4. Eksik ortak parçalar

Adetler yerleşimden [Ö]; üçgen ve MB [T]. Hepsi kitin tek malzemesiyle, yeni doku olmadan. "Üçgen" bütün çeşit ve kademelerin toplamı.

| # | Parça | Şehirde | Bugün kuran | Neyden türer | Üçgen | MB |
|---|---|---|---|---|---|---|
| 1 | **Avlu duvarı**: düz 2,5 m ×4, kapı ağzı ×2, köşe ×2, kırık ×2, harpuşta; 2,4 ve 1,0 m | 1.023 avlu, üç kenarı ~29,7 km | `mahalle_doku.gd:647`, kutu `:972` | P2 yarım yüz + P4 sıva kopuğu | 21 bin | 0,5 |
| 2 | **Sokak**: ara sokak toprağı ×3, basamak ×3, Mese iri levhası ×4, meydan göbeği/kenarı ×3; sokağa bükülen dizici | 66,6 km: ara 49,5 · basamaklı 6,2 · yol 5,4 · Mese 2,9 · savunma 2,7 | `mahalle_doku.gd:386`; basamak `sehir.gd:3409` (kutu) | P5 döşeme, toprak ve kenar modülleri hazır | 40 bin | 0,9 |
| 3 | **Çarşı**: tezgâh ×4, tente ×4, kepenk ×2, asılı mal ×10, sığ dükkân içi ×3, tabela ×3 | 1.914 dükkân; 31 pazar köşesi, 39 mumcu | `ayrinti_api.gd:6,13`, `ayrinti_set.gd:7–` | P4 dükkânı, P11 tezgâhı, P5 küp/çuval/sepet | 45 bin | 1,0 |
| 4 | **Zanaat**: demirci ocağı, fırın ağzı, boya kazanı + ipte kumaş, tezgâh, değirmen taşı, zeytin presi | 164 fırın, 154 demirci | `evler.gd:376–388`, `ayrinti_api.gd:209–230` | P11 ocağı | 24 bin | 0,5 |
| 5 | **Kuyu ×3, çeşme ×3, yalak ×2** | 96 kuyu, 87 meydan | `ayrinti_api.gd:132,125`, `sehir.gd:3691` | P2 bloğu, P12 kemeri | 24 bin | 0,5 |
| 6 | **Bostan**: tarh ×6, su dolabı, ark ×3, sırık, korkuluk | 10 yama + 65 bahçe + 3 sarnıç bostanı + Langa | `bitki_yama.gd:320,556`; uzağı `sehir.gd:3710` (düz renkli levha) | P9 yaprakları, P10 toprağı | 36 bin | 0,8 |
| 7 | **Bağ, tarla, teras duvarı** | şehirde 10; karşı kıyıların çoğu | `bitki_yama.gd:555,557` | P9 asması ve otu | 14 bin | 0,3 |
| 8 | **Çit ve alçak bahçe duvarı** | 25 yama, 56 ağıl | `bitki_yama.gd:591,647` | P11 kazık çiti | 10 bin | 0,25 |
| 9 | **Harabe**: ayakta duvar ×4, kemer ayağı ×2, tonoz ×2, devrik sütun/başlık ×4, etek ×4, temel izi ×2 + uzak hâl | 11 harabe, 5 harap kilise, 168 harap ev; Büyük Saray çevresi | `evler.gd:161`, `kiliseler_harabe.gd`; uzağı `sehir.gd:3776` (kutu) | P5 temel ve enkaz, P13 molozu, P12 yıkıntıları | 54 bin | 1,2 |
| 10 | **Manastır**: yüksek duvar, kemerli kapı ×2, hücre dizisi ×2, çan çerçevesi, revak, mezar taşı ×4, lahit | Studios, Peribleptos, Lips, Pantokrator, Mokios, Andreas… | `kiliseler_manastir.gd:8`, `guneybati.gd` | 1 numara + P12 modülleri | 42 bin | 0,9 |
| 11 | **Küçük şapel ×2** | 46 şapel; mahalle kilisesi 24 (P12'de var) | `kiliseler.gd` | `kilise_tek` küçültülmez, ayrı biçim | 10 bin | 0,2 |
| 12 | **İskele ve rıhtım**: güverte ×3, taş yüz ×4, basamak ×2, baba, çekek | 27 balıkçı iskelesi; Haliç ve Marmara limanları | `halic_liman.gd:31`, `marmara_liman.gd`, `galata_yapi.gd:300` | P11 kazığı ve kayığı; P14 ile ortak | 31 bin | 0,7 |
| 13 | **Balıkçı barakası ×3, kayıkhane, ağ sehpası ×2, balık kurutma** | Marmara ve Haliç kıyısı | `marmara_kiyi.gd:188,222,291,365` | kulübe + P11 ahşabı | 30 bin | 0,7 |
| 14 | **Köy evi ×3 (ahşap, çardaklı), samanlık, ağıl** | 12 köy | `dunya.gd:612`: tek ev kutusu, yalnız ölçek ve renk değişir | kulübe üreteci | 32 bin | 0,7 |
| 15 | **Ev kaidesi ve istinat** | yamaçtaki her ev | `sehir.gd:948` ölçeklenen birim kutu | P2 kaidesi | 6 bin | 0,15 |
| 16 | **Çatı yolu**: kalas köprü, dayama merdiven, dam merdiveni, bakış kulesi | 6b'nin çatı rotası | `cati.gd` `build_parca` | P13 kalas köprüsü ve merdiveni var | 12 bin | 0,25 |
| 17 | **Mese revakı** ×3 | Mese, forumlar | `forumlar.gd:172` | P12 sütun ve başlığı | 15 bin | 0,35 |
| 18 | **Sokak eşyası kalanı**: testi, tabure, saksı, amfora, sandık, el arabası, masa, bank, kütük, balık kasası | 6.825 eşya, 42 tür | `ayrinti_sokak.gd:22–` | P5 ve P11'de ~12'si hazır | 10 bin | 0,25 |
| | **Toplam** | | | | ~456 bin | **~10** |

Parça olmayan ama eksik işler:
- **Şehir ölçeğinde kapanma haritası** (`ist_dunya`): bugün yalnız 31o'nunki var (`dunya_31o.png`, 128 × 232). O olmadan kit evleri dar sokakta kararmaz.
- **Semt kimliği verisi**: sıva tonu, tabela, tente rengi, eşya karması örnek verisiyle verilir. Emsal: halic3d `SIVA` :2627 (8 ton), eşya karması `ayrinti_sokak.gd` `SEC`. Yeni dosya istemez.
- **Üreteçte beş yeni biçim**: kulübe, teras, düz dam, demirci, harap. MB'si "evler" kaleminin içinde.
- Sur tarafı (dalga 2, 4): sekiz kapı kemeri; Marmara, Haliç, Blakherna, Galata kule planları ve dört diş ölçüsü (YAYILMA_PLANI §3, §5).

### Semte göre ne ayırt eder

Ev sayıları [Ö]; semt sınırı en yakın ad merkezine göre kabaca bölündü.

| Semt | Ev | Baskın ev | Ayırt eden ortak parça |
|---|---|---|---|
| Deuteron, Kyparission, Lykos | 922 + 827 | sıra, teras, kulübe | 6, 7, 9, 1 |
| Psamathia, Studios | 788 + 371 | sıra; harap ev en çok burada (27) | 10, 13, 6 |
| Aksaray, Havariyun, Xerolophos | 607 + 590 + 513 | sıra + dükkân | 5, 17, mezarlık (10) |
| Tauri, Konstantin Forumu, Mese | 521 + 284 | **dükkân** (%37–38) | 3, 17, 2 (iri levha) |
| Kariye, Blakherna | 398 + 93 | sıra; en az ev, saray | 10, 1, basamak (2) |
| Pantokrator, Zeugma | 341 + 293 | dükkân + kulübe | 2 (basamak), 12 |
| Petra, Fener | 248 + 237 | sıra + dükkân, yokuş | 2 (basamak), 12, 1 |
| Vlanga, Kontoskalion | 323 + 95 | dükkân | 6 (Langa), 12, 13, 4 |
| Neorion, Venedik, Pisa, Chalkoprateia | 87 + 146 + 25 + 209 | dükkân, **latin** (46 / 65) | 12, 3, P14 Ceneviz evi |
| Mangana, Arkadianai | 171 + 57 | kulübe + dükkân | 9, 10, meyve bahçesi (6) |
| Augustaion, Sfendone, Hormisdas | 13 + 54 + 7 | neredeyse ev yok: anıt ve yıkıntı | 9, 17, 2 (iri levha) |
| Galata | 92 | kulübe (35), dükkân | P14 |
| Karşı kıyı köyleri | yerleşimde yok | tek kutu ev | 14, 7, 12 |

Galata'nın yerleşimi zayıf: 92 evin 35'i kulübe, Latin evi 11. Plan ve tohum değişmez dendiği için (§0.5) görünüş tek başına Ceneviz mahallesi yapmaz; P14'ün yer listesi kararı gerekir.

## 5. Yayma yolu

### 5.1 Neden v2 üretecinin çizimi (koddan)

- Bütün evler, kaideler, ağaçlar tek kapıdan geçer: `_mesh_for(key, lod)` `sehir.gd:948`, anahtar `ev|v|tip`.
- Çarpışma ayrı işlevde: `_cell_col` :1048 → `IstEvler.shapes` (`evler.gd:824`). Çizim değişince yürüme, tırmanma ve çatı yolu aynı kalır.
- Hazır emsal var: `IstEvModel.hazirla` (`ev_model.gd:194`) bütün türler hazır değilse kapalı kalır; `katmanlar` (:565) 64 m hücrede tür başına MultiMesh kurar. `sehir.gd:1032, 1565, 3832, 3855` modelli evin eski çizimini zaten atlar.
- Eşya da tek kapıdan: `Ayrinti.build` (`ayrinti.gd:67`), `_oge_kur` (`mahalle_doku.gd:1228`); yamalar `_item_lazy` (`sehir.gd:3691`).
- Yük ölçülmüş: evler 2.060 çizimden 64'e iner (ortanca), üçgen %95 noktada +535 bin (YAYILMA_PLANI §2).
- Bir kez yazılır, v2'nin bütün bölümleri ve bütün semtler birlikte değişir.

halic3d kalıbı neden ana yol değil: bir bölüm için 2.949 satır ve 13 MB pişmiş sahne; yerler kameraya göre; yakın ev yok; eski çizim gizlenir ama yine kurulur (bellek ve yükleme kalır). İyi yanları alınır: `layers = 0`, pişmiş sahne, örnek başına ton.

31o kalıbı (yere özel birleşik ağ) da yayılmaz: 40 m yolun tozu ve çatlağı 9 MB; şehir için ~15 GB (YAYILMA_PLANI §4).

### 5.2 Sıra

1. Kapı: P4'ten tek ev iki eleştirmenden ≥8 almadan çoğaltma yok.
2. Üretece kulübe ve teras biçimi: 31 türle evlerin %33'ü.
3. `sehir` bayrağı: `hazirla` yerine kit eşlemesi. Yakın ev (25 m) birleştirilmeden, orta hâl hücre başına, uzak hâl 400 m hücrede. `kaide`, `tas`, basamak ölçeklenen kutu olduğu için parçayla **dizilir**, ölçeklenmez.
4. Zemin malzemesi (`_zemin_mat`), sonra 25 m içinde döşeme modülü.
5. Avlu duvarı → çarşı → kuyu/çeşme → harabe/bostan → kıyı → köy.
6. Bölge açma ölçüsü §8: mor 0, çarpışma farkı 0, çizim ≤ bugün, `cati_hareket` PASS.

Dikkat edilecek üç bağ:
- `hayat_veri.gd:347–445` kandil, çamaşır ipi ve pencere ışığını ev modelinin yüzeyine göre koyar (`cephe_z`, `ust_y`): kit evleri için aynı iki ölçü verilmeli, yoksa havada kalırlar.
- Önbellek imzası (`evler.gd:717`, `hayat_veri.gd:171`) kitin sürümünü içermeli; yoksa eski ağ okunur.
- `_merge_groups` ile yakın ev birleştirmek 773 ms sürüyor (ŞARTNAME); kit bu yola girmemeli.

### 5.3 Eski dünya bölümleri

Ev kapısı iki tane: `CityHouses.build` (`city_houses.gd:55`) önce `IstSehir.houses`'a sorar (`sehir.gd:836`), o da `enabled` kapalıysa geri çevirir. `enabled` yalnız `attach_v2`'de açılır (:1475), `scripts/` içinde kapatan satır yok. **Sonuç: aynı bölüm, aynı oturumda önce v2'li bölüm oynandıysa başka evle, oynanmadıysa eski evle açılır** (koddan okundu, koşuyla doğrulanmadı). `yol.md` §2b'deki "eski dünyada evler v2 diliyle" cümlesi yalnız ilk durumda doğru.

Öneri: 1453 bölümlerinde `enabled` hep açık olsun; o zaman eski dünyanın evleri de aynı `_mesh_for` kapısından geçer ve kit iki dünyaya birden takılır. Bedeli: bu bölümlerde ev çarpışması kutu yerine v2 şekilleri olur (§0.5 kuralına dokunur), ayrıca v2 anıtları ve ayrıntıları da eski haritaya kurulur (`attach` :232); otomatik koşular yeniden ister. İstenmezse ikinci kapı `CityHouses.meshes(v)` (:160): yalnız 7 ev örneği, ~1,5 MB [T], çarpışma aynı, ama semtler birbirine benzer.

## 6. Paket payı (§5 tavanı 160 MB)

| Kalem | Plan | Bugünkü gerçek | Ek kesintiyle |
|---|---|---|---|
| Dokular (14 katman 512² yapılmış sayılır) | 63,9 | 63,9 | 63,9 |
| 31o'nun kendi ağları (zemin modüle dönmüş sayılır; bugün 22–23,7) | 9,4 | 9,4 | 9,4 |
| Evler: 150 yakın + 292 orta/uzak | 36,6 | 36,6 | 36,6 |
| Kara suru (P13) | 17,9 | **72,2** [Ö üçgen/piksel, T bayt] | 37,7 |
| Deniz, Haliç, Blakherna, Galata kuleleri | 6 | 6 [T] | 6 |
| Sokak, enkaz, çarşı | 3 | 3 [T] | 3 |
| **Kit toplamı** | ~146 (ordugâh/anıt yüzü 9 dahil) | **~191** | **~157** |
| Eksik ortak parçalar (3 MB'ı yukarıda) | – | +7 | **~164: hâlâ aşar** |
| Yakın ev 150 → 100 tür | – | – | **~151; kalan pay ~9** |

P13 kesintisi (−34,5) [T]: gedik molozu P5 enkazıyla ortak (−14), dolgu modül olur (−4), rampa ve stauroma sadeleşir (−2,5), üç uzak sayfa yerine bir buçuk (−14).
100 türde evlerin %86'sı kendi yakın hâliyle, kalan %14 en yakın türün ölçeklenmiş hâliyle çizilir. 31 kulübe/teras türünün 23'ü ilk 100'de, ilk üç sıra kulübe: yoksul semtler bundan az etkilenir.

**§5'te hiç yazmayanlar:** P9 17,5 + P10 23,9 + P11 24,0 + P12 80,0 = **~145 MB**; sürmekte olan P14 ve P12·44 için ~25 [T]. Bu paketlere ayrı pay verilmişti (P9 ≤12, P11 ≤30, P12 atlas ≤40) ama §5 toplamı güncellenmedi. En kolay indirim P12: atlasların 1024'lük hâli 18B'de kullanılıyor, 56 → 31 MB; yakın karede yeniden puan ister.

**Kurulum dosyası açısından:** 1.631 → en çok 1.800 = 169 MB yer; ev2 + ev3 + g/sur silinince +228 (içe aktarılmış hâl, yerelde yeniden ölçüldü: 46 + 166 + 16) → ~397 MB. Kit 151–191 + 145 + 25 = 321–361. Haliç'in kendi ikinci kopyaları (ev ve sur dokusu 24, pişmiş sahneler 13) kalırsa +37. **Pay 0 ile 76 MB arası: ancak kesintiler yapılır ve kopyalar tekleşirse rahat.** Oda modelleri (443 MB) aynı sürüme sığmaz.

**Karar gerekiyor:** 160 MB yalnız kit mi, bütün yeni İstanbul mu? İkincisiyse program tavanın iki katında.

## 7. Bakılmayanlar

- Gerçek ekran kartında süre: hiçbir pakette ölçülmedi.
- P13 ve P12 ağlarının içe aktarılmış boyu: hesap, ölçüm değil.
- 18B'nin üçgen sayısı; atölye parçalarının üçgeni.
- `assets/ist3d`'nin dala neden konmadığı.
