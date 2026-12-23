# Semt envanteri 2: surların içi, kuzey ve Haliç yüzü

23 Aralık 2026 · salt okuma. Kod satırları `/home/user/nothistorygame` ağacından. "tahmin" = koddan ya da docs'tan doğrulanmadı.
Koordinat: gerçek (e, n) metre, Ayasofya (0,0). Dünya x = e × 0,35, z = −n × 0,35 (geo.gd:12, 81-88).

## 0. Önce bilinmesi gerekenler

1. **Semt adı bugün hiçbir görüntüyü değiştirmiyor.** `IstGeo.mahalle()` "ad" döndürüyor ama oyun kodunda okuyan yok: sokak.gd:905-930, hayat_veri.gd:53-60, hayat_yakin.gd:355, ayrinti_sokak.gd:49, dunya.gd:630 yalnız `tur`, `alt`, `yogunluk`, `serit` okuyor. Tek yer farkı `_latin()` (sokak.gd:949-953): −1250 < e < −200 ve Haliç suruna < 520 gerçek m. Sonuç: Zeyrek, Petrion, Khora, Havariyun aynı ev karışımını alıyor. "Birbirinden ayırt edilsin" isteğinin kökü burası; tek tek model yapmak yetmez, **semt kimliği tablosu** gerekir (bölüm 3).
2. **Sık yazan yer orta çıkıyor.** sokak.gd:913'te yoğunluk < 0,75 olan "sik" → "orta". Ölçtüğüm ortalamalar: Khora 0,60 · Havariyun 0,62 · Fener 0,69 · Petra 0,70 · Zeugma 0,73 · Pantokrator 0,74. Hepsi "orta"; yalnız Haliç'e < 300 m şerit sık. docs §1 (ISTANBUL_1453.md:17) Pantokrator yamacını ve Petra–Phanar kıyısını SIK sayıyor.
3. **Latin kıyısında çıplak kahverengi boşluk var.** Kanıt: `docs/_kanit_gmodel24/kare/sehir/c43o_drone_halic_sonra.jpg` (gezi noktası −1000,1300; 80 m) ve `docs/_kanit_ist2_sehir3/ilk/eser_halic_venedik_15m.jpg`. Surla ilk evler arasında, içinde tek tek duran ambarlar dışında ev, sokak, ağaç yok. Sebep (hesap, koşturup ölçmedim): `_sehir_dokusu_v2` her eserin çevresinde r + 4 m daireyi boş bırakıyor (sehir.gd:3503-3513); yedi Haliç eseri yalnız 44–59 dünya m arayla dizili (YER2, sehir.gd:1430-1437) ve Venedik (120 × 80, halic.gd:16) gibi ölçülerle daireler üst üste biniyor.
4. **Haliç kapıları yanlış yerde.** YERLER_HAM (geo.gd:742-753) Ayakapı, Cibali ve Unkapanı'yı ~32 gerçek m içine yığıyor; Fener ile Petrion 40 m (dünyada 14 m) arayla. Kurulan iki kapı modeli de öyle (`halic_petrion`, `halic_fener`, sehir.gd:1438-1439). Kapılar sokak ağının "yokuş başı" olduğu için (sehir.gd:3528-3548) sokaklar da oraya yığılıyor. Öneri sırası bölüm 4'te.
5. **CSV'nin kıyı noktaları suya düşüyor.** Perama, Amalfi, Venedik, Pisa, Hikanatissa vb. R_HALIC'e göre 36–459 m denizde (kendi sayımım). O yüzden "yer" sütununda kod hattına oturtulmuş yer esas.
6. **İki dünya.** v2 (gerçek yerler): 7 ve 11 (Nihat uçar, her yere konar), hub bölümleri 8y, 31o, 6b, 10h, 12b (açık), 13, 23, 24 (denemede); baglama.gd:34-38, 151-196. Hub Romanos'ta: bu bölgeye uzaklık 600–1640 dünya m, yalnız ufuk çizgisi. Eski dünya (≈ 1/4,5 ölçek, şehir kıyısı x −700 düz çizgi; world1453.gd:17-93): 4b, 17, 19, 19o, 29, 29o (zincir, z −1600), 18, 18b (z −90), 38o (z −560), 39o (z −650), 30, 30o (Blakherna, x −640 z 0), 10g, 2, 17o. **Burun buruna bakılan yerlerin hepsi eski dünyada**; v2'de yakın bakış yalnız 7 ve 11.

## 1. Kodun bu bölgede ürettiği bütün adlar

Sayım: `mahalle()` Python'a çevrildi (`hk_ara/say.py`), 20 m ızgara, e −3720…560, n > 600. Deniz ve Lykos şeridi yarımada çokgeniyle yaklaşık. ha = gerçek hektar.

| Koddaki ad [tür] | ha | gerçek sınır (e · n) | dünya ortası (x, z) | gerçekte neresi |
|---|---|---|---|---|
| Blakherna [sik] | 13,2 | −3320…−2880 · 2840…3320 | −1091, −1072 | Blakhernai + Petra'nın kuzeyi |
| Blakherna [liman] | 6,6 | −3080…−2780 · 2960…3500 | −1032, −1126 | Ayvansaray, Ag. Anastasia kapısı |
| sur dibi (Blakherna) | 8,6 | −3440…−3100 · 2880…3480 | −1155, −1115 | Komnenos suru dibi, saray, Anemas |
| Blakherna bağı [bostan/bag] | 1,5 | −3200…−3060 · 3020…3120 | −1095, −1076 | Petra manastırı ile Kynegion TAM bunun içinde |
| Kariye (Khora) [sik] | 34,3 | −3720…−3040 · 1720…2860 | −1175, −799 | Khora + Aetios çevresi |
| sur dibi (Kariye (Khora)) | 6,7 | −3720…−3260 · 2240…2900 | −1215, −914 | Edirnekapı–Eğrikapı arası, Tekfur |
| Kariye (Khora) bostanı | 2,8 | merkez −3199, 2658 r 92 (ikinci ada −3513, 2240 yamuk) | −1120, −930 | Kaligaria sırtı |
| Fener [sik] | 32,0 | −3160…−2560 · 1680…2940 | −1017, −834 | Petra + Pammakaristos + Kaligaria sokağı |
| Fener [liman] | 8,0 | −2840…−2480 · 2380…3000 | −934, −943 | **gerçekte Balat** |
| Fener bağı [bostan/bag] | 3,1 | merkez −2723, 2359 r 113 | −953, −826 | Pammakaristos'un doğu yamacı |
| Petra (Fener) [sik] | 28,7 | −3120…−2080 · 1680…2360 | −894, −686 | **gerçekte Petrion + Aspar çevresi** |
| Petra (Fener) [liman] | 7,4 | −2520…−1980 · 2060…2440 | −799, −777 | **gerçekte Phanarion, Petrion, Ayakapı** |
| Zeugma (Unkapanı) [sik] | 31,6 | −2520…−1660 · 1400…2040 | −729, −576 | Zeyrek yamacı, Pantepoptes, Pantokrator kilisesi |
| Zeugma (Unkapanı) [liman] | 10,4 | −2040…−1480 · 1400…2120 | −614, −608 | Ayakapı, Cibali/Platea, Unkapanı |
| Zeugma (Unkapanı) bostanı | 1,2 | merkez −1941, 1913 r 98 | −690, −664 | Cibali üstü |
| Pantokrator [sik] | 41,0 | −2260…−1560 · 700…1400 | −662, −379 | Zeyrek sırtı + Vefa + kemer altı |
| Pantokrator [liman] | 1,0 | −1620…−1540 · 1260…1380 | −550, −466 | Ayazma kapısı içi |
| Havariyun [sik] | 63,6 | −3180…−2180 · 700…1660 | −944, −408 | dördüncü tepe + Lips |
| Havariyun nekropolü | 2,4 | merkez −2450, 1150 r 90 | −858, −402 | kilisenin doğusu |
| Havariyun manastırı [seyrek/manastir] | 3,2 | merkez −3080, 1102 r 116 | −1078, −387 | Lips'in batısı |
| Aetios sarnıcı (bostan) | 4,9 | merkez −3335, 1880 r 125 | −1167, −658 | model 85 m batıda (−3420, 1880) |
| Aspar sarnıcı (bostan) | 3,4 | merkez −2705, 1930 r 105 | −947, −676 | doğru yer |
| Mese çarşısı [carsi], kuzey kolu | 32,2 | (−1900,520)→(−2450,1150)→(−2950,1750)→(−3646,2564) ± 70 | −1008, −582 | Havariyun ve Kalenderhane bunun içinde kalıyor |
| Venedik mahallesi [sik] | 20,0 | −1580…−960 · 700…1220 | −461, −311 | Vigla, Vefa'nın altı |
| Venedik mahallesi [liman] | 8,6 | −1540…−900 · 940…1400 | −436, −387 | Vigla + Zindan + Perama; Yahudi/debbağ ve iskele modelleri burada |
| Neorion [sik] / [liman] | 6,8 / 4,0 | −1040…−600 · 600…1000 | −290, −266 | **Venedik modeli ve balık pazarı burada** |
| Amalfi/Pisa iskeleleri [sik] / [liman] | 6,0 / 7,0 | −660…0 · 600…920 | −163, −232 / −112, −266 | **Neorion ve terk Ceneviz modelleri burada** |
| Mangana [liman] / [sik] | 6,0 / 2,8 | −40…460 · 600…860 | 77, −263 | Prosphorion–Akropolis ucu |

Komşu işlere ait olup bölgeye taşan adlar: Deuteron, Kyparission, Tauri, Lykos bostanları, Ayasofya çevresi, Chalkoprateia, deniz suru dibi (Mangana).

Üretilmeyen ama gereken adlar: Kaligaria, Petra (doğru yerde), Balat/Kynegos, Phanarion, Pammakaristos, Petrion, Ayakapı/Ag. Theodosia, Aspar çevresi, Platea/Cibali, Vefa, Vigla/Drungaris, Perama, Amalfi, Pisa, Prosphorion/Eugenios.

## 2. Semtler

Ortak notlar. **Ev sayısı ve ayak izi değişmez** (SARTNAME). "Kit" harfleri: P1 malzeme · P2 sur · P4 ev · P5 zemin/eşya · P8 su · P9 bitki · P10 kır/kıyı · P11 gemi/iskele · P12 anıt · P13 kara suru · P14 Galata. P4 dalında bugün 22 parça var (31o'nun evleri + birkaç genel ev); 292 evin hepsi hazır DEĞİL. P14 dalında teslim yok.
Görünüş kısaltması: **UÇUŞ** = 7 ve 11: Nihat bütün şehrin üstünden uçar (tavan 110 m), eserin konma noktasına ve sokağa iner; en yakın 2 m. **HUB** = 8y, 31o, 6b, 10h, 12b: yalnız ufuk.

### 2.1 Kuzeybatı köşesi

**S1 · Blakhernai (saray, Komnenos suru dibi, Meryem harabesi)**
- Yer: gerçek −3440…−2860 · 2980…3500; saray (−3402,3436) sura yaslı; dünya −1204…−1001, −1225…−1043.
- Bugün: saray yerleşimi sehir.gd:1926-1948, kurucu `_make_blakherna` :2618 (sehir_eser.gd, "Tekfur dili" kutu saray); sur `_blakherna_wall` :3311; Meryem kilisesi harabesi + ayazma kuzeybati_kilise.gd:159; Anemas kuzeybati_saray.gd:102; Kynegion :151. Eski dünya: horn_world.gd:855-930, landmarks1453.gd:641, bölüm seti level/blachernae.gd.
- 1453 kimliği: (1) tek sıra, yüksek, aralarında az tuğla olan Komnenos suru ve iri burçlar; hendek yok; (2) bakımsız saray: tuğla-taş bantlı üç kat, kör pencereler, damında ot, bir kanadı çökük; (3) kapıda Minotto'nun Venediklileri: kırmızı zemin altın aslan + Palaiologos kartalı, arbalet sehpaları; (4) 1434'te yanmış Meryem kilisesinin isli dört duvarı, içinde akan ayazma ve kandiller; (5) terasta servi ve bakımsız saray bahçesi, taş korkuluk; (6) Anemas'ın iki sıra küçük mazgallı, kör zindan duvarı.
- Hazır: P12 blakherna (8/8 kareler), P13/P2 sur dilimleri, P9 servi-sarmaşık-incir, P5 enkaz. Yeni: Komnenos suru yüzü ve burcu (P13 dilimi çifte sur içindir), Meryem harabesi + ayazma, Anemas, saray bahçe terası, Kynegion ya kalkar ya düzeltilir (gerçek Kynegion amfisi Akropolis'te, Balat kapısının adı ondan karışmış: tahmin), Venedik karargâhı takımı.
- Görünüş: 30, 30o sur yolunda 1–2 m (eski dünya); 18, 18b'de 60–250 m; UÇUŞ, BLAKHERNA görev işareti ve kâğıdı (sehir.gd:3944, 3986); HUB 1020 m.

**S2 · Kaligaria (Tekfur ile Eğrikapı arası, ayakkabıcılar)**
- Yer: gerçek −3440…−3080 · 2520…3020; dünya −1204…−1078, −1057…−882.
- Bugün: Tekfur kuzeybati_saray.gd:33 (YER2 −3335,2827); ayakkabıcı sokağı kuzeybati_semt.gd:112 (beş dükkânlı kutu sokak) ama YER2 onu (−2980,2760)'a, yani Petra'ya atmış (sehir.gd:1408).
- Kimlik: (1) adı askerî ayakkabıdan: sundurma altında ip ip çizme ve sandal, deri kalıpları, tahta örs; (2) sokağın sonunda Tekfur'un üç katlı, geometrik tuğla cephesi; (3) surun dibine kazılmış karşı lağım ağızları, tahta payanda, toprak yığını, su dolu davul/leğen (mayıs lağım savaşı; nisanda ilk çukurlar: tahmin); (4) dik, taş basamaklı ara sokak; (5) sur yarıklarına dayanmış fıçı ve kereste.
- Hazır: P12 tekfur (8,5), P4 ev + dükkân, P5 sepet-kiriş-enkaz, P13 ickule/yanak. Yeni: ayakkabıcı dükkânı ön yüzü (P4 `ev_22_dukkan` üstüne eşya takımı), deri gerili çerçeve, lağım ağzı.
- Görünüş: UÇUŞ; HUB 860–920 m; 10l ve 21 lağım bölümleri yer altı (dışı görünmez).

**S3 · Khora (Kariye) ve Kharisios kapısı içi**
- Yer: gerçek −3720…−3140 · 1780…2700; kilise (−3444,2516); dünya −1302…−1099, −945…−623.
- Bugün: `_build` kuzeybati_kilise.gd:29, avlu MANASTIR sehir.gd:1338; ada "Kariye bostanı"; eski dünya landmarks1453.gd:452.
- Kimlik: (1) surun hemen içinde küçük, altı kubbeli, dalgalı saçaklı tuğla kilise; (2) avluda Hodegetria ikonunu görmeye gelen alay, mumlar, siyah cüppeli keşişler; (3) çevresi "kır": bostan karıkları, kuru taş çit, çiçekli badem; ev az ve tek katlı; (4) mülteci köylülerin bez barınakları ve ağılları sur dibinde; (5) mezarlıkta servi ve kırık lahit.
- Hazır: P12 khora (8/8; ayak izi bugünkü eski kurucununkiyle), P9, P5 çit-çalı, P4 tek kat/kulübe. Yeni: manastır avlusu takımı (revak, hücre, kuyu, avlu kapısı; bütün manastırlara ortak), mülteci barınağı (P11 `cadir_barinak` uyarlanabilir).
- Görünüş: UÇUŞ; HUB 750 m; 18/18b'de kubbe silueti.

**S4 · Aetios açık sarnıcı (bostan)**
- Yer: gerçek model (−3420,1880) 244 × 85 (k 0,45 → dünyada 110 × 38); ad dairesi (−3335,1880) r 125; dünya −1197, −658.
- Bugün: kuzeybati_semt.gd:23 (duvar kutusu, tarhlar, hendek, ağaç); zemin mahalle_doku.gd.
- Kimlik: (1) toprağın içine gömülü dev dikdörtgen çukur; kenarına varınca birden açılır; (2) 9 m'lik beş sıra tuğla–beş sıra taş duvar, yer yer çökmüş, incir ve sarmaşık sarkıyor; (3) dipte geometrik sebze tarhları (bakla, lahana, soğan), toprak su arkı; (4) bir köşede yeşil su ve kamış; (5) duvara yaslı kulübe, çıkrıklı kuyu, inen toprak rampa.
- Hazır: P2/P13 yüz dilimi (tuğla hatıllı), P9 incir-sarmaşık-badem, P5 ot-çalı-küp, P13 `sazlik_a/b`. Yeni: sarnıç duvarı (iç yüz + çökük parça + köşe), bostan tarhı ağı, çıkrıklı kuyu, su arkı. Aetios, Aspar, Mokios üçü tek kitten.
- Görünüş: UÇUŞ (yukarıdan en okunur leke); HUB 605 m.

**S5 · Sur dibi şeridi (Kharisios–Eğrikapı–Blakherna iç yüzü)**
- Yer: kara suruna < 110 gerçek m (dünya ~38 m), e −3720…−3100 · n 2240…3480.
- Bugün: tür "sur_dibi" geo.gd:398-399; ev karışımı sokak.gd:1225, 1238, 1267; kule-ev %35.
- Kimlik: (1) surun iç yüzüne yaslı tek kat ev ve ağıl, arada 4–6 m savunma yolu; (2) sura çıkan taş merdivenler, dibinde gülle ve taş yığını; (3) nöbet ateşi, yağ kazanı, ok demetleri; (4) onarım iskelesi, yün balyası, deri perde; (5) gölgede yosun, çiğnenmiş çamur; bitki yok denecek kadar az.
- Hazır: P13 (`dkule_merdiven`, `ok_demeti`, `mesale_sepeti`, `perde_deri`, `tas_yigini`, `su_kupu`, `kalas_kopru`), P4, P5. Yeni: kazan + ocak, onarım iskelesi.
- Görünüş: UÇUŞ; 30/30o'da saray avlusu; hub bölümlerinde aynı dil Romanos'ta 1 m'den (P2/P5'in sahnesi).

### 2.2 Haliç yamacının batısı

**S6 · Ayvansaray / Blakhernai iskelesi (Koiliomene ve Ag. Anastasia kapıları)**
- Yer: gerçek −3090…−2780 · 2960…3520; iskele modeli (−3050,3300); dünya −1082…−973, −1232…−1036.
- Bugün: kuzeybati_semt.gd:203 (rıhtım, kazıklı iskele, saydam su levhası); kapı modeli YOK.
- Kimlik: (1) saray iskelesi: alçak taş rıhtım, imparator kayığı, demir halkalar; (2) kara suruyla deniz surunun birleştiği köşe kulesi, dibi yosunlu; (3) Haliç ağının ucunda çekilmiş kayık ve dalyan kazıkları; (4) çamur düzlüğü, sazlık; karşı kıyıda Osmanlı topları görünür.
- Hazır: P11 iskele kazığı, kayık; P13 sazlık; Haliç atölyesi sur yüzü; P10 kıyı. Yeni: taş rıhtım dilimi (P14 ile ortak), saray kayığı, birleşme kulesi, kapı.
- Görünüş: 18/18b'nin sol ucu 200–300 m; UÇUŞ.

**S7 · Petra (Haliç'e bakan sırt)**
- Yer: gerçek −3120…−2800 · 2500…3040; dünya −1092…−980, −1064…−875. Kodda bu alan "Fener" ve "Blakherna" adını taşıyor.
- Bugün: Petra manastırı kuzeybati_kilise.gd:203 (katalogdaki −3100,3050'de, bir bağ adasının içinde); evler genel "orta".
- Kimlik: (1) adı üstünde kaya: yer yer çıplak kaya set, taş oyma basamaklar; (2) Prodromos manastırının uzun çevre duvarı ve tek kapısı, içinde kubbeli küçük kilise, sarnıç; (3) yanında hastane ve okul binası (Kral Ksenonu; Bilgi, tahmin); (4) setler hâlinde bağ ve badem; (5) aşağıda bütün Haliç'in görünüşü.
- Hazır: P12 kilise_hac, P9 asma-badem-servi, P4. Yeni: kaya seti + oyma basamak (Petrion ve Zeyrek yokuşlarıyla ortak), manastır avlu takımı.
- Görünüş: 18/18b'de surun ardındaki yamaç 100–250 m; UÇUŞ.

**S8 · Balat (Kynegos/Basilike kapısı)**
- Yer: gerçek −2860…−2620 · 2560…3080; dünya −1001…−917, −1078…−896. Kodda "Fener [liman]".
- Bugün: genel "liman" evi; kapı yalnız yokuş başı (geo.gd:742), modeli yok.
- Kimlik: (1) üç kemerli büyük deniz kapısı, kemer köşesinde kanatlı Nike kabartması (docs/CSV: olabilir); (2) kapının önünde saraya odun, balık ve ot indiren kayıklar; (3) çukur, düz kıyı: tek katlı balıkçı evi, damda kuruyan ağ; (4) tuzlu balık fıçıları; (5) suyun surun dibine kadar geldiği dar rıhtım. Yahudi mahallesi YAZILMASIN: 1453'te belirsiz (docs madde 33).
- Hazır: P4 tek kat, P11 fıçı-kayık-halat, P14 rıhtım/ağ (iş listesinde), Haliç atölyesi yüzü. Yeni: üçlü kapı (kabartmalı), ağ kurutma çatısı.
- Görünüş: 18, 18b tam karşısı (sur 62 m; 18b'de oyuncu surun üstünde, ardı 10–80 m); UÇUŞ.

**S9 · Phanarion (Fener)**
- Yer: gerçek −2700…−2360 · 2220…2600; kapı önerisi (−2408,2429); dünya −945…−826, −910…−777. Kodda "Petra (Fener)".
- Bugün: kapı `halic_fener` halic_kapi.gd:14, hatta (−2478,2213)'ten oturuyor ve Petrion kapısıyla neredeyse üst üste.
- Kimlik: (1) burundaki deniz feneri: sur kulesinin tepesinde açık ateş sepeti, isli korkuluk; (2) kıyının köşe yaptığı yerde suya giren kule; (3) kayıkçı ve ağ onarımı; (4) yamaca saran dar, basamaklı sokak, ahşap çıkmalar neredeyse değiyor; (5) taş-tuğla şeritli iki üç büyücek ev. Dikkat: "Fenerli konakları" ve Patrikhane sonraki yüzyılların; ISTANBUL_PLAN.md M08'in konak vurgusu buraya abartılı taşınmasın.
- Hazır: Haliç sur yüzü + kule 7×7×14, P13 `mesale_sepeti`, P4 çıkmalı ev, P11. Yeni: fener kulesi başlığı, kapı (deniz kapısı tek kemer çeşidi), basamaklı sokak dilimi.
- Görünüş: 38o ve 39o'nun arka planı (eski dünya z −560…−700); 18'de sağ uç; UÇUŞ, kapı konma noktası (halic.gd:136).

**S10 · Pammakaristos (beşinci tepenin Haliç yüzü)**
- Yer: gerçek −3300…−2620 · 1820…2560; kilise (−2831,2338); dünya −1155…−917, −896…−637. Kodda adı yok ("Fener").
- Bugün: kuzeybati_kilise.gd:100 + avlu (sehir.gd:1338); hemen doğusunda "Fener bağı" adası; eski dünya landmarks1453.gd:468.
- Kimlik: (1) setin ucunda duran iki kubbe kümesi: ağır eski kilise ve yanına yapışık ince, süslü tuğla parekklesion; (2) işleyen kadınlar manastırı: beyaz badanalı hücre sırası, düzenli bahçe, arı kovanı; (3) Haliç'e bakan taş set ve bağ; (4) Notaras bölgesi (docs §4.4): Petra yedeğinin atları ve arabaları meydanda; (5) patrikhane DEĞİL (1456).
- Hazır: P12 pammakaristos (8–8,5), P9 asma-servi-erik, P4. Yeni: manastır avlu takımı (ortak), set duvarı.
- Görünüş: UÇUŞ; 18/18b siluet; HUB 866 m.

**S11 · Petrion**
- Yer: gerçek −2620…−2160 · 1880…2320; kapı önerisi (−2322,2254); dünya −917…−756, −812…−658. Eski dünya: kapı x −700, z −650 (world1453.gd:33, 93).
- Bugün: v2'de kapı `halic_petrion` halic_kapi.gd:14; semtin kendisi genel. **Eski dünyada oynanan cadde** level/petrion.gd:42-275 (`_house` :92, `_fire_house` :162, `_church` :182, `_gate` :216, `_well` :233, `_rubble` :243): düz sıva kutular, 18° eğik iki levha çatı, silindir kubbe, ezilmiş küreden asma.
- Kimlik: (1) surun içinde ikinci bir iç duvarla çevrili küçük hisar mahallesi; (2) 70 m'lik düz, dar taş cadde, iki yanda bitişik sekizer ev; (3) işaretli evler: mavi kapı ve oyma balık, ikon nişi ve sönük kandil, asmalı avlu ve iki küp, kırık kırmızı kepenk, cumbalı ev; (4) kapısı kapalı tuğla kilise; (5) teslim olduğu için evler SAĞLAM: yanık, yağma yok; pencerelerde bez; (6) kuyu ve caddeyi kesen yıkık duvar.
- Hazır: P4 (yanık evler DEĞİL sağlam çeşitler), P12 kilise_hac, P5 yol_doseme + enkaz, P9 asma, P2 kapı içi. Yeni: 16 cephe için işaret takımı (balık kabartması, ikon nişi, cumba konsolu, kepenk), yangın odası içi, kapı iç yüzü. Ölçüler betikten geliyor (kapı, dam, cumba tırmanılıyor): HOUSE_L 8, HALF 4,5, ROOM_Y 3 aynen.
- Görünüş: **39o'nun tamamı 1–3 m, gece**; 38o şafakta kapı ve rıhtım 2 m; 31o'da yalnız adı geçer; UÇUŞ.

**S12 · Ayakapı / Ag. Theodosia (Gül)**
- Yer: gerçek −2300…−1860 · 1680…2180; kilise (−2134,2126); kapılar öneri (−1951,2107) ve Yeni Ayakapı (−2137,2178); dünya −805…−651, −763…−588. Kodda "Petra (Fener)" / "Zeugma".
- Bugün: Theodosia kemer.gd:213 (26 × 22 × 24, k 0,6); kapı modeli yok.
- Kimlik: (1) alt katı kör, çok yüksek bodrum üstünde duran ağır tuğla kilise: surun ardından kale gibi yükselir; (2) kilise önünde şifa bekleyen hastalar, koltuk değnekleri, mum satıcısı; (3) avluda budanmış gül dalları (nisanda tomurcuk; 29 Mayıs yortusunda çiçek); (4) kapıdan kiliseye tek düz yokuş; (5) kıyıda adak kayıkları.
- Hazır: P12 mimari araçları (kit.py), P9, P4. Yeni: Theodosia kilisesi (P12 listesinde YOK), gül çalısı, kapı.
- Görünüş: UÇUŞ; 38o'da surun ardı; eski dünyada karşılığı yok.

**S13 · Aspar sarnıcı ve çevresi**
- Yer: sarnıç (−2705,1915) 152 × 97 (kodda; docs 152 × 152 diyor), çevre −3340…−2260 · 1360…2100; dünya −947, −676.
- Bugün: kemer.gd:217 (k 0,45), ad dairesi geo.gd:664; çevre "Petra (Fener)" adıyla "orta".
- Kimlik: (1) kare çukur (Aetios uzun, bu kare: yukarıdan ayırt eden budur); (2) dibinde sebze değil meyve bahçesi: çiçekte erik, kiraz, elma; ortada tek patika; (3) kenarında iki üç büyük harabe konak duvarı; (4) Haliç'e bakan beşinci tepenin rüzgârlı sırtı, çınar; (5) koyun sürüsü.
- Hazır: Aetios kiti (S4), P9 erik-kiraz-çınar-ayva, P12 kilise_yikik. Yeni: harabe konak duvarı (2 çeşit). Ölçü çelişkisi (97 mi 152 mi) karar ister.
- Görünüş: UÇUŞ; HUB 828 m.

### 2.3 Haliç yamacının ortası

**S14 · Platea (Cibali, Eis Pegas kapısı)**
- Yer: gerçek −2160…−1680 · 1560…1980; kapılar öneri Eis Pegas (−1753,1801), Platea (−1591,1605); dünya −756…−588, −693…−546. Kodda "Zeugma".
- Bugün: genel liman evi + "Zeugma bostanı" adası; üç kapı ~32 m içinde yığılı (geo.gd:746-750).
- Kimlik: (1) adı "düzlük": surun içinde şehrin tek geniş düz kıyısı, evler sokağa dik değil paralel; (2) karşı kıyıdaki Pınarlar'a (Kasımpaşa) giden kayık geçidi: 22 Nisan'dan sonra karşıda Osmanlı gemileri, kapı taşla örülmüş; (3) fıçı yapımcıları: çember, tahta, yarım fıçı; (4) surun iç yüzünde Trevisano'nun nöbet kulübeleri; (5) kıyıda dut ve bostan.
- Hazır: P11 fıçı-istif-tezgâh, P9 dut, P4, sur yüzü. Yeni: örülmüş kapı çeşidi, fıçıcı takımı.
- Görünüş: 2 ve 17o'dan karşı kıyı olarak 250–400 m; 18'in köprüsü bu semte bakar (köprü yeri belirsiz); UÇUŞ.

**S15 · Zeugma (Unkapanı)**
- Yer: gerçek −1880…−1480 · 1180…1680; Ayazma kapısı önerisi (−1514,1373); dünya −658…−518, −588…−413.
- Bugün: genel liman; R_HALIC'te küçük koy girintisi var (−1540,1500), kod kullanmıyor.
- Kimlik: (1) surun içeri büküldüğü küçük koy: şehrin doğal rampası; (2) çeken hayvanın yeri: katır ve öküz ahırları, boyunduruk yığını; (3) kıyıya çekilmiş tomruk salları, bıçkı sehpası; (4) tahıl çuvalı ve kantar, ama kuşatmada yarı boş ambar; (5) kapı içinde küçük ayazma çeşmesi.
- Hazır: P11 `KalasIstifi`, `sal`, `Kagni`, `ArpaCuvali`; P5 çuval-tahta; P14 ambar. Yeni: kantar, bıçkı sehpası, hayvan sundurması, tomruk yığını.
- Görünüş: UÇUŞ; 2/17o uzak.

**S16 · Pantokrator (Zeyrek)**
- Yer: gerçek −2360…−1720 · 920…1660; manastır (−2024,1414), Pantepoptes (−2075,1670); dünya −826…−602, −581…−322.
- Bugün: kemer.gd:193 (34 × 30 × 56, k 0,75), pantepoptes :209 (k 0,6); kare: `docs/_kanit_ist2_sehir3/son/eser_pantokrator_15m.jpg` (mavi-beyaz dilimli plastik kubbe). Eski dünya landmarks1453.gd:427. Koddaki "Pantokrator" adı kilisenin kendisini kapsamıyor (o nokta "Zeugma").
- Kimlik: (1) yan yana üç kilise, kurşun kubbe dizisi, koyu kırmızı girintili tuğla; şehrin Haliç silüetindeki en geniş kütle; (2) altında kemerli dev istinat duvarı ve teras; (3) işleyen büyük manastır: hastane kanadı, uzun kiremitli koğuş, kütüphane penceresi; (4) Union karşıtı kalabalık Gennadios'un hücresi önünde (kapıya çakılı kâğıt); (5) dik, çınarlı yokuş ve basamaklar; (6) kuzeyde küçük, ince Pantepoptes.
- Hazır: P12 pantokrator (8–8,5; 60 m kademesi 7), P9 çınar-servi, P4. Yeni: istinat duvarı ve teras (kemerli), hastane/hücre kanadı, Pantepoptes, basamaklı yokuş.
- Görünüş: UÇUŞ, görev işareti; Haliç'ten her kare (18, 38o, 10g siluet); HUB 1000 m.

**S17 · Havariyun ve nekropolü (dördüncü tepe, kuzey Mese)**
- Yer: gerçek −3220…−2140 · 700…1480; kilise (−2540,1210), nekropol (−2450,1150) r 90; dünya −1127…−749, −518…−245.
- Bugün: kemer.gd:189 (78 × 36 × 78, k 0,75), Polyeuktos :221, Lips :197; nekropol yalnız "seyrek/mezarlık" dokusu; eski dünya horn_world.gd:1000-1040. Kilise "Mese çarşısı" bandına düşüyor.
- Kimlik: (1) şehrin en yüksek yerinde haç planlı, beş kubbeli dev; kurşunu yer yer sökülmüş, damında ot; (2) kilisenin doğusunda yuvarlak imparator mezarı ve açıkta duran porfir ve yeşil mermer lahitler; (3) önündeki tören meydanı: devrik sütun, N. Palaiologos'un yedek askerleri; (4) Mese'nin iki yanında harap revak, arada dükkân; (5) yıkık Polyeuktos'un oymalı mermer blokları evlere devşirilmiş; (6) servi grubu.
- Hazır: P12 havariyun (8–8,5; bugünkü siluet ölçüsünde 46 m), polyeuktos (yeni hâli puanlanmadı), kilise_yikik, P9 servi, P5 döşeme. Yeni: imparator mozolesi + lahit (3 çeşit), Lips kilisesi, revak dilimi (Mese işiyle ortak).
- Görünüş: UÇUŞ, HAVARIYUN işareti; HUB 812 m: ufkun en iri parçalarından; Haliç silüeti.

**S18 · Vefa ve Bozdoğan kemeri eteği**
- Yer: gerçek −2200…−1360 · 700…1160; Vefa (−1571,880), Kalenderhane (−1880,560); dünya −770…−476, −406…−245. Kodda "Pantokrator" / "Venedik mahallesi".
- Bugün: kemer sehir.gd "bozdogan" hattı (R_BOZDOGAN geo.gd), kemer.gd:84; vefa :205, kalenderhane :201.
- Kimlik: (1) mahallenin üstünden geçen iki katlı kemer: evler kemer gözlerinin içine yaslanmış; (2) kemerden sızan suyla yosunlu ayak, dibinde yalak ve çamaşırcı; (3) küçük, zarif Vefa kilisesi; (4) kitap ve mum satan birkaç dükkân (tahmin); (5) gölgeli, nemli sokak, incir ve sarmaşık.
- Hazır: P12 bozdogan_goz/uc (8–8,5), P9, P4, P5 kuyu/çeşme. Yeni: Vefa ve Kalenderhane kiliseleri, göz altı ev dolgusu, yalak.
- Görünüş: UÇUŞ, BOZDOGAN işareti ve kâğıdı; HUB.

**S29 · Mese'nin kuzey kolu ("Mese çarşısı", Philadelphion–Havariyun–Kharisios kapısı)**
- Yer: gerçek (−1900,520)→(−2150,800)→(−2450,1150)→(−2950,1750)→(−3646,2564), iki yana 70 m; dünya (−665,−182)→(−1276,−898).
- Bugün: tür "carsi" 0,95 geo.gd:391-393; dükkânlı 2–3 katlı sıra ev sokak.gd:1217, 1256; bütün kol boyunca AYNI yoğunlukta çarşı.
- Kimlik: (1) doğuda (Havariyun'a kadar) harap revaklar arasında seyrek dükkân; (2) Havariyun'dan sonra çarşı biter, geniş ve boş tören yolu kalır: iki yanında bostan duvarı, devrik sütun; (3) taş döşeme ortada, kenarı toprak, tekerlek izi; (4) kapıya gülle, ok, ekmek taşıyan araba ve katır; (5) küçük ayazma ve ikon nişi. Kapalı dükkân çok, mal az: kuşatma.
- Hazır: P5 yol_doseme25/kenar/iz, araba; P4 dükkân; P12 kilise_tek. Yeni: revak dilimi (sağlam, yıkık; Mese ve forumlar işiyle ortak), devrik sütun takımı.
- Görünüş: UÇUŞ (şehrin en okunur çizgisi); HUB ufku. Aynı çizginin kapı ucu 8y ve hub'dan görünmez (Romanos başka kapı).

### 2.4 Latin kıyısı ve limanlar

**S19 · Vigla / Drungaris (Odun kapısı)**
- Yer: gerçek −1680…−1220 · 780…1320; kapı önerisi (−1318,1196); dünya −588…−427, −462…−273. Kodda "Venedik mahallesi".
- Bugün: `halic_yahudi` halic_mahalle.gd:469 (debbağ küvetleri, deri çerçeveleri, havra, kısa iskele) YER2 (−1193,957).
- Kimlik: (1) gece bekçisi komutanının eski karakolu: kapı üstünde fener ve nöbetçi; (2) odun ve kömür iskelesi: istif istif odun, kararmış zemin, hamal semerleri; (3) sura yaslı alçak depolar; (4) surun iç yüzünde kumaş/keten asılı kemer gözleri. **Çelişki:** docs madde 33 Yahudi debbağları Vlanga'ya ve Haliç/Pera'ya koyuyor; 1453'te burada debbağ mahallesi kanıtı yok. Öneri: debbağ küvetleri Vlanga'ya (güney envanteri), burası odun iskelesi.
- Hazır: P11 `Odun`, `KalasIstifi`, P5 kömür-is, P4 ambar, P14 ambar. Yeni: odun istifi büyük, karakol kapısı.
- Görünüş: UÇUŞ, konma noktası; 10g'den uzak.

**S20 · Venedik mahallesi (Drungaris–Perama arası)**
- Yer: gerçek −1340…−920 · 700…1080; kapı önerileri Zindan/Ag. Ioannes (−1017,1072), Perama (−862,999); dünya −469…−322, −378…−245. **Model bugün (−857,935): bir semt doğuda, "Neorion" adlı alanda.**
- Bugün: build_venedik halic_mahalle.gd:145 (tüccar evleri, `_san_marco` :193, `_loca` :265, sandık-balya, "sokak lambaları"); eski dünya `_quay` landmarks1453.gd:585.
- Kimlik: (1) kendi alçak duvarı ve kapısı olan mahalle, kapı üstünde kanatlı aslan levhası, kırmızı-altın bayrak; (2) bailo'nun evi: dar taş cephe, ikiz sivri kemerli pencere, taş balkon; (3) fondaco: avlulu iki kat, demir kilitli kemerli depo kapıları; (4) kuşatmada kapalı dükkân, silah başındaki tüccarlar, Barbaro'nun gemileri iskelede; (5) balya, fıçı, bal mumu ve ipek sandığı; (6) kilise Ag. Akindynos: Bizans yapısı, yanında alçak çan kemeri. Yüksek kare çan kulesi Galata'nın işareti kalsın.
- Hazır: P14'ün Ceneviz evi, ambarı, locası (yapılınca; pencere ve levha değişir), P4, P11 fıçı/balya. Yeni: Venedik cephesi (2 çeşit), aslan levhası, fondaco avlusu, Ag. Akindynos (kilise_hac + çan kemeri). SİLİNECEK: "sokak lambaları" (docs §7.2: 1453'te yok).
- Görünüş: UÇUŞ, konma noktası; 10g ve 43o tarzı Haliç kareleri 80–200 m; 4b, 17, 19 rıhtımının ardındaki siluet.

**S21 · Perama iskelesi ve balık pazarı**
- Yer: gerçek kapı önü (−862,999) ± 100; dünya −302, −350; pazar modeli (−731,913), ticaret iskelesi (−1025,900).
- Bugün: build_balik halic_liman.gd:203, `_stall` :235, build_iskele :31, `_crane` :65, `_ship` :87. İskele modeli YER2'de surun İÇİNE itiliyor ("kiyi", sehir.gd:1431): vinç ve gemi suya bakmıyor olabilir (karede doğrulanmadı).
- Kimlik: (1) Galata'ya geçit: kuyrukta kayıklar, kürekte bekleyen kayıkçılar (kuşatmada izinli geçiş); (2) taş tezgâhta uskumru, palamut, kalkan; pul ve kan bulaşığı akan oluk; (3) sarraf masası, küçük terazi; (4) martı sürüsü, kedi; (5) surla su arasında kalan daracık rıhtım kalabalığı.
- Hazır: P11 kayık-iskele kazığı-halat-fıçı-sepet, P14 rıhtım-vinç-ağ, P5 sepet. Yeni: balık tezgâhı + balık takımı, sarraf masası, kapı.
- Görünüş: UÇUŞ; 10g'nin karşı kıyısı; eski dünyada 17, 19 ve 19o'nun kayık yolu.

**S22 · Amalfi mahallesi**
- Yer: gerçek −1060…−740 · 700…1020; dünya −371…−259, −357…−245.
- Bugün: `_amalfi_chapel` halic_mahalle.gd:362 Pisa ile tek modelde (YER2 −605,840): düz teras, sarı-yeşil çini kubbe.
- Kimlik: (1) küçülmüş koloni: birkaç ev ve bir şapel, yarısı Rum esnafa kiralanmış; (2) beyaz badanalı, düz damlı, dıştan merdivenli evler; (3) küçük avlu, limon küpü (nisanda içeriden çıkarılmış; tahmin); (4) boş arsalarda incir ve moloz. Çini kubbe geç Amalfi işi, 1453 İstanbul'u için dayanak yok: kiremit ya da kurşun olsun.
- Hazır: P4 teras ev + badana biçimi, P12 kilise_tek, P9 incir. Yeni: iki badanalı ev cephesi.
- CSV Amalfi'yi Venedik'in batısına koyuyor; yaygın görüş doğusu (Bilgi). Öneri doğusu.
- Görünüş: UÇUŞ; Haliç siluetinde küçük.

**S23 · Pisa mahallesi**
- Yer: gerçek −820…−600 · 600…940; dünya −287…−210, −329…−210.
- Bugün: build_pisa_amalfi halic_mahalle.gd:306, `_pisa_church` :331 (siyah-beyaz bantlı San Pietro + çan kulesi).
- Kimlik: (1) iki renk taş bandı olan tek küçük kilise (bant ince ve yıpranmış olsun); (2) 1439'dan sonra Floransalı tüccar: zambaklı bayrak (Bilgi, tahmin); (3) yün balyası, boya küpleri; (4) kule-ev; (5) bahçe duvarı ardında servi.
- Hazır: P14 İtalyan kilisesi araçları, P4 `kule`. Yeni: Pisa kilisesi (küçük), bayrak, balya.
- Görünüş: UÇUŞ, konma noktası; `c43o_drone_halic` karesinin ortasındaki kırmızı külahlı kule.

**S24 · Neorion (Horaia kapısı)**
- Yer: gerçek −640…−360 · 600…920; kapı önerisi (−498,878); dünya −224…−126, −322…−210. Model (−479,801) doğru yerde, koddaki ad "Amalfi/Pisa".
- Bugün: build_neorion halic_liman.gd:131 (k 0,5).
- Kimlik: (1) kumla dolmuş eski donanma limanı: yarı gömülü mermer rıhtım, sığ yeşil su, kamış; (2) kemerli gemi evlerinin iki üç gözü ayakta; (3) kuşatma için son gemileri kalafatlayanlar: zift kazanı, ateş, kaburga iskeleti; (4) hurda çapa ve direk yığını; (5) güzel kapı: devşirme mermer söveli Horaia.
- Hazır: P14 tersane (kızak, yarım tekne, katran kazanı), P11 `KayikGovde`, P13 sazlık, P5 enkaz. Yeni: kemerli gemi evi, gömülü rıhtım.
- Görünüş: UÇUŞ; eski dünyada 4b, 17, 19, 19o, 29'un hemen ardı.

**S25 · Terk edilmiş Ceneviz iskelesi**
- Yer: gerçek −400…−250 · 700…800; model (−353,760); dünya −124, −266.
- Bugün: build_ceneviz halic_mahalle.gd:408 (çatısı çökmüş iki ambar, moloz, kazıklar, boş bayrak direği).
- Kimlik: (1) 1267'den beri boş: çatısız taş ambar, içinde ağaç büyümüş; (2) duvarda kırık haçlı arma; (3) suda çürük kazık sırası; (4) içine sığınmış mülteci aile, bez barınak. Karşıda ışıklı Galata ile zıtlık.
- Hazır: P12 kilise_yikik tekniği (kırık baş), P5 enkaz, P9 incir-sarmaşık, P11 kazık, P14 arma. Yeni: yıkık ambar (1 parça).
- Görünüş: UÇUŞ; 4b/17/19 ardı.

**S26 · Prosphorion ve Eugenios kulesi (zincirin şehir ucu)**
- Yer: gerçek −400…220 · 600…860; kule (−336,878) CSV, modelde (−150,790); R_ZINCIR (−379,816)→(−514,1539); dünya −140…77, −301…−210. Kodda "Amalfi/Pisa" ve "Mangana [liman]".
- Bugün: build_eugenios halic_zincir.gd:15, `_chain` :119, `_winch` :160; `_make_zincir` sehir.gd:3480. Eski dünya: Eugenius kulesi horn_world.gd:673-683 ve oynanan rıhtım level/sea_walls.gd:14-26.
- Kimlik: (1) suya giren tek iri kule, dibinden çıkan demir zincir, çıkrık evi; (2) zincirin yüzer tomrukları suda sıra hâlinde, ardında dizili Hristiyan gemileri; (3) Kardinal Isidoros'un askerleri; (4) boş öküz pazarı, eski liman çukuru; (5) Akropolis'in yaban zeytinli, taş setli bayırı.
- Hazır: Haliç sur yüzü, P11 gemi, P9 zeytin-defne. Yeni: Eugenios kulesi (kare mi yuvarlak mı: eski dünyada yuvarlak r 7, v2'de kareye benzer; tek karar), zincir halkası + tomruk, çıkrık.
- Görünüş: **4b, 17, 19, 19o, 29, 29o: kütüklerin üstünde ve rıhtımda 1–10 m, gece**; ZINCIR görev işareti; UÇUŞ.
- Kule yeri: modelin (−150,790) ile zincir hattının başı (−379,816) arasında 230 gerçek m var.

**S27 · Haliç suru, kapıları ve dış rıhtım şeridi**
- Yer: R_HALIC, (438,843)'ten (−3091,3432)'ye, 5.321 gerçek m (dünyada 1.862 m).
- Bugün: hat parçaları `_hat_piece` sehir.gd:3247-3310 (≤ 120 m dilim; boyu 80 m modüle eşit değilse "marmara" yüzüne düşüyor :3267-3274), halic_sur.gd:42, `_quay` :261; eski dünya horn_world.gd:657-790. 18b'de yeni yüz (Haliç ekibi, 7. tur 6,5–8).
- Kimlik: (1) tek sıra, ~10 m, Marmara'dan alçak ve sade, sık dört köşe kule; (2) su çizgisinde midye, yosun, demir halka; (3) sur ile su arasında daracık rıhtım ya da çamur; (4) her semtin kapısı ayrı: üçlü (Balat), fenerli (Phanarion), örülmüş (Cibali), devşirme mermer (Horaia); (5) direk ormanı batıda yok, doğuda (Perama–zincir) sık; 22 Nisan'dan sonra batıda karşı kıyı Osmanlı.
- Hazır: Haliç atölyesi `halic_yuz48`, P2/P1 `sur18`, P8 su, P11 gemiler, P14 rıhtım. Yeni: kapı takımı (tek kemer, üçlü, örülmüş, mermer söveli), rıhtım/çamur/iskele dilimleri, yosun kuşağı.
- Görünüş: 38o 0,5–3 m (merdiven, rıhtım), 18b üstünde, 4b/17/19/29 dibinde, 18 ve 10g 60–300 m, UÇUŞ.

**S28 · Üretilen ada türevleri (bostan, bağ, meyve bahçesi, harabe, manastır, nekropol)**
- Yer: `_ada` geo.gd:539-573. Bölgede çıkan altı ada bölüm 1'de; "harabeleri" ve "meyve bahçesi" bu bölgede HİÇ çıkmıyor.
- Bugün: mahalle_doku.gd (tarh, çit, ağıl), kiliseler_manastir.gd.
- Kimlik: bostan = koyu ıslak toprak ve yeşil karık; bağ = kazıklı budanmış omca, sürülmüş açık toprak; meyve = çiçekli taç; harabe = çatısız duvar ve ağaç; manastır = kapalı duvar, tek kapı, servi. Her ada kuru taş çitle çevrili.
- Hazır: P9 asma/badem/erik/kiraz/incir/servi, P5 ot-çalı, P13 kazık çit benzeri, P11 `KazikCit`, P12 kilise_tek. Yeni: tarh ağı, omca sırası, kuru taş çit, manastır avlu takımı.
- Görünüş: UÇUŞ 20–100 m; HUB'da sırtlardaki yeşil leke.

## 3. Ayırt etme anahtarı (öneri): `SEMT_KIMLIK` tablosu

Ad görüntüyü sürsün: `mahalle()`nin adına göre ev tipi ve duvar biçimi ağırlığı, sıva tonu, sokak zemini, bitki ve eşya takımı seçilsin. Ev yeri, ayak izi ve kat sayısı aynı kalırsa çarpışma değişmez; yalnız `bicim` (evler.gd:232-240) ve görünüş ağı değişir.

| Semt | duvar biçimi | zemin | bitki | eşya takımı | uzaktan işaret |
|---|---|---|---|---|---|
| Blakhernai | taş-tuğla şerit | taş döşeme | servi | silah, sancak | saray + yüksek tek sur |
| Kaligaria | moloz + ahşap | basamak | yok | deri, çizme | Tekfur'un cephesi |
| Khora | moloz, tek kat | toprak | badem, bostan | küp, ağıl | altı küçük kubbe |
| Petra | taş, set | kaya | bağ | – | kaya set |
| Balat | badana, tek kat | çamur | yok | ağ, balık fıçısı | üçlü kapı |
| Phanarion | ahşap çıkma | basamak | sarmaşık | kürek, ağ | ateşli kule |
| Pammakaristos | badana + tuğla | taş | asma, erik | kovan | çift kubbe kümesi |
| Petrion | taş-tuğla + sıva | düz taş cadde | asma | kuyu, küp | iç duvar |
| Theodosia | sıva | yokuş taş | gül, çınar | mum, adak | kale gibi kilise |
| Aspar | harap taş | toprak | meyve | sürü | kare çukur |
| Platea | ahşap | düz toprak | dut | fıçı, çember | örülü kapı |
| Zeugma | ahşap + taş ambar | çamur, saman | yok | tomruk, çuval | koy |
| Zeyrek | koyu tuğla | basamaklı yokuş | çınar | kitap, hastane | üç kilise + teras |
| Havariyun | devşirme mermer | kırık döşeme | servi | lahit | beş kubbe |
| Vefa | moloz, nemli | yosunlu taş | incir | yalak | kemer |
| Vigla | isli taş | kömür karası | yok | odun | karakol kapısı |
| Venedik | kesme taş, sivri kemer | taş | saksı yok, avlu çınarı | balya, sandık | kırmızı-altın bayrak |
| Perama | taş ambar | ıslak taş | yok | balık, terazi | kayık kuyruğu |
| Amalfi | beyaz badana, düz dam | taş | incir | küp | beyaz leke |
| Pisa | iki renk bant | taş | servi | yün, boya | bantlı kilise |
| Neorion | harap mermer | kum, çamur | kamış | zift, kaburga | gemi evleri |
| Prosphorion | taş | otlu çukur | zeytin | zincir | kule + zincir |

## 4. Yer düzeltmesi (öneri, tahmin)

Kapı yerleri bugünkü konumlardan (bellekten enlem/boylam) R_HALIC'e oturtuldu; oturtma kayması 7–71 m. Doğrulama ister. `hk_ara` betiğiyle üretildi.

| Kapı | hatta gerçek (e, n) | dünya (x, z) | koddaki |
|---|---|---|---|
| Balat/Kynegos | −2659, 2791 | −931, −977 | −2592, 2581 |
| Phanarion | −2408, 2429 | −843, −850 | −2348, 2288 |
| Petrion | −2322, 2254 | −813, −789 | −2324, 2256 |
| Yeni Ayakapı | −2137, 2178 | −748, −762 | −2122, 2173 |
| Ayakapı | −1951, 2107 | −683, −737 | −1748, 1793 |
| Eis Pegas (Cibali) | −1753, 1801 | −614, −630 | −1765, 1820 |
| Platea (Unkapanı) | −1591, 1605 | −557, −562 | −1761, 1813 |
| Ayazma | −1514, 1373 | −530, −481 | yok |
| Drungaris (Odun) | −1318, 1196 | −461, −418 | −1498, 1349 |
| Ag. Ioannes (Zindan) | −1017, 1072 | −356, −375 | −1221, 1092 |
| Perama (Balıkpazarı) | −862, 999 | −302, −350 | yok |
| Hikanatissa | −687, 927 | −241, −324 | −1009, 1072 |
| Neorion/Horaia | −498, 878 | −174, −307 | −769, 949 |
| Bonus/Eugenios | −204, 769 | −72, −269 | −436, 847 |

MAH_AD için 21 merkez (hepsi surların içinde, betikle sınandı): Blakhernai (−3150,3200) · Kaligaria (−3230,2790) · Khora (−3440,2490) · Petra (−2960,2760) · Balat (−2700,2800) · Phanarion (−2480,2440) · Pammakaristos (−2860,2330) · Petrion (−2340,2170) · Ayakapı (−2060,2030) · Aspar çevresi (−2620,1800) · Platea (−1830,1800) · Zeugma (−1650,1500) · Pantokrator (−2010,1330) · Havariyun (−2500,1130) · Vefa (−1700,850) · Vigla (−1380,1120) · Venedik (−1080,980) · Amalfi (−850,880) · Pisa (−690,820) · Neorion (−520,790) · Prosphorion (−220,700).
Ada yerleri addan bağımsız (`_hash` hücreden), yani bu değişiklik ev ve sokak düzenini bozmaz. Kapı yerleri ise sokak ağını DEĞİŞTİRİR (gates listesi): ayrı ve dikkatli iş.

## 5. Ölçek uyarısı: P12 anıtları v2'ye birebir oturmaz

P12 parçaları eski kurucuların ölçüsünde. v2 aynı eseri `gercek_olcu × k` ile kuruyor (k: sehir.gd:1331-1366).

| Eser | P12 ayak izi / tepe | v2 hedefi (hesap) | gereken çarpan |
|---|---|---|---|
| Havariyun | 46 × 46 / 22,1 | 58,5 × 58,5 / 27 | ×1,27 |
| Pantokrator | 49 × 46 / 21,5 | 42 × 25,5 / 22,5 | plan uymuyor |
| Tekfur | 29,5 × 8,5 / 9,6 (k 0,5) | k 0,75 | ×1,5 |
| Khora | 21 × 24 / 18 | 22,5 × 22,5 / 15 | yaklaşık 1 |
| Pammakaristos | 26 × 27 / 17,6 | 25,5 × 22,5 / 14 | yaklaşık 1 |
| Polyeuktos | 26 × 26 / 6 | 31 × 31 / 7 | ×1,2 |

1,27 ve 1,5 büyütme tuğlayı da büyütür: yanında 1:1 ev dururken sırıtır. Ya k değiştirilip çarpışma yeniden sınanır ya P12 v2 ölçüsünde ikinci örgü verir.

## 6. Eksik parçaların toplu listesi (hiçbir ekipte yok)

1. Haliç kapı takımı (tek kemer, üçlü, örülmüş, mermer söveli, fenerli kule başı).
2. Rıhtım ve kıyı dilimi (taş rıhtım, çamur, ahşap iskele, yosun kuşağı): P14 rıhtımı bitince şehir yakasına uyarlama.
3. Manastır avlu takımı (duvar, kapı, revak, hücre sırası, kuyu).
4. Yokuş takımı (basamaklı sokak, istinat duvarı, kemerli teras, kaya set).
5. Açık sarnıç kiti (iç duvar, çökük, köşe, rampa, tarh, kamışlı su): Aetios, Aspar, Mokios.
6. Bostan/bağ kiti (karık, omca sırası, kuru taş çit).
7. Kiliseler: Ag. Theodosia, Pantepoptes, Vefa, Kalenderhane, Lips, Ag. Akindynos, Pisa kilisesi, Petra; Meryem harabesi + ayazma.
8. Latin cepheleri: Venedik (2), fondaco avlusu, loca, yıkık ambar.
9. Komnenos suru yüzü ve Anemas.
10. Neorion gemi evi; Eugenios kulesi + zincir + çıkrık.
11. İmparator mozolesi ve lahitler.
12. Meslek takımları: ayakkabıcı, fıçıcı, balıkçı tezgâhı, odun iskelesi, bıçkı, kantar, sarraf, zift.
13. Petrion caddesi (39o) işaret takımı.
14. Semt sancakları: Venedik, Palaiologos, Floransa/Pisa.

## 7. Sıra önerisi (oyuncunun gözüne göre)

1. S11 Petrion (39o baştan sona 1–3 m) ve S26/S27 rıhtım + zincir (altı bölüm, 1–10 m).
2. S1 Blakhernai (30, 30o) ve S8/S7 Balat–Petra yamacı (18, 18b arka planı).
3. `SEMT_KIMLIK` tablosu + ad düzeltmesi: tek iş, 21 semtin hepsini uçuştan ayırır.
4. Latin kıyısının boşluğu (S19–S25): uçuşta en göze batan kusur.
5. Zeyrek terası, sarnıç kiti, manastır avluları; sonra öbür kiliseler.

## 8. Yapmadıklarım

Oyunu açmadım, kare çekmedim; bakılan kareler docs'taki eski kanıtlar. `_coz` eserleri itiyor olabilir: verilen model yerleri YER2 girdisi, kurulduktan sonraki yer ölçülmedi. Kapı enlem/boylamları bellekten. Eski dünyanın bölüm uzaklıkları bölge dönüşümlerinden ve sabitlerden okundu, karede ölçülmedi.
