# G25b raporu: kadro modelleri her yerde (adlılar, figüranlar, kalabalık); açmaya hazırlık

Dal: `wip/karakter25b` (taban `wip/ist2-birlesik` 1d8c5f75; paket `wip/gkadro-paket` ed3774bb zaten birleşik, 70 kayıt).
**GDeri varsayılanı KAPALI kaldı** (`g_deri.gd` `acik()` değişmedi). Bütün doğrulama `GDERI=1` ortamıyla.

## Kod özeti
- `scripts/npc/g_deri_esleme.gd`: sıra `gderi_model` (yalnız kalabalık pişirme) > adlı `spk` > `gderi_tip` / yan adlı tipi
  (SPK_TIPI) > `face` > başlık. TIP tablosu (aday listeleri; boş liste = "model iste"), görünüş tipleri (`biz_sivil`,
  `osm_asker`, `latin_sivil`: kuran yer tarafı/dönemi söyler, rolü görünüş), SPK_NEDEN ("bekleniyor"/"iste"/"bilerek"),
  çocuk istisnası (biz_cocuk, sehzade, radu), kararlı tohum (`gderi_tohum` > `Person._kit` > konum), figüran ton çeşidi.
- `scripts/npc/g_deri.gd`: "GDERI yok" satırı (sınıf, düğüm yolu, spk, tip, face, hat, bölüm, sahne, neden; sahne+neden+ad
  başına bir kez), `hemen()` eşzamanlı kurulum, `giyecek_mi()`, `poz_aktar()` (görünürlüğe/seyreltmeye bakmayan pişirme
  girişi), figüran tonu, etek ağırlığı, kol boyu, baş pivotunun oturuşta modelle inmesi, Büro konuklarının eldeki eşyası,
  kurucunun görünürlük menzilinin modele uygulanması. `acik()` dokunulmadı.
- `scripts/npc/g_deri_pisir.gd` (yeni): kalabalık pişiricisi (elle deri, dokulu tek yüzey, LOD dizinleri UV'siz kopyadan,
  önbellek tuzu, malzeme).
- `scripts/npc/crowd.gd`: modelli `_bake` yolu, `mat_for()`, spec'ten model (`_model_sec`), `civilian(…, tip)`,
  `ottoman(…, model)`, tuz. Pişmiş ağı kendi malzemesiyle çizen her yer `Crowd.mat_for`'a bağlandı: `pose_crew`,
  `night_army`, `ordugah_kisi` (+ GMODEL), `assault`, `siege_field`, `siege_chaos`, `hayat_yakin`, `asker_olcum` (+ üçgen
  sayımı gerçek LOD'lardan), `kum/katalog`, `tests/_ist/durus_kare`. `rout.gd`/`wall_crowd.gd` DEĞİŞMEDİ (K1).
- `scripts/level/fig_costume.gd`: model giyecekse giysi atlanır; yalnız eldeki simge eşya (+ Diyojen'in küpü).
- `scripts/ui/portrait_studio.gd` (K3): konuşma kartının stüdyo ikizi konuşan anahtarını alır → kartta da model.
- Bölüm betikleri / dünya kurucuları: YALNIZ `set_meta("gderi_tip", …)` (99 satır, 45 dosya; + havuz gövdesinde
  `gderi_tohum`, Dressing'de stil→tip, kalabalık spec'lerinde `tip`/`model`). Tablo sözlüklerine (`p`) anahtar eklenmedi.
- `tests/run_tests.sh` (K4): koşu başına `GDERISAYIM yok=… aday=…` (bilgi, düşürmez), `GDERILISTE=1` ile ayrıntı satırları.
- Yeni test/vitrinler `tests/_karakter/`: `kalabalik_kare`, `poz_kare`, `buro_konuk`, `is_anim_kare`.

## 1. Hedef maddeleri

| Madde | Durum | Not |
|---|---|---|
| 1 Adlılar (paketteki her model kişisine) | TAMAM | 34 yeni bağlama: Büro konukları 22 (+Hitler bilerek, Sinan/Gagarin bekleniyor), firuz, mudur, cemil, cayci, kurye, deniz, sehzade, radu, ajan (Büro ajanları). Kanıt `kare/buro/` (önce/sonra tam boy, 25 konuk), `kare/kalabalik` |
| 1 Büro: kostüm, bayrak/fırça, menzil | TAMAM | Giysi atlanır; bayrak sopası/fırça (köke takılı) ve dirsekteki simge eşyalar (ampul, elma, asa, fener, kitap…) modelin el kemiğine; menzil 24 m modele de |
| 2 Figüran `gderi_tip` + kural tablosu | TAMAM | 99 satır; tablo §2. Konumdan bağımsız tohum, ton çeşidi |
| 2 G25 "bilerek eşlenmeyenler" | KISMEN | Başlıksız sivil, sarıklı figüran, Ceneviz/Venedik, vezir: kuran yerde tiplendi; modeli olmayanlar "model iste" (§3). Bir kısım tek seferlik figüran tipsiz kaldı (§2 son tablo) |
| 3 Kalabalık modelle (Faz C) | TAMAM | Bütün pişiriciler; DurusKit pozları (bağdaş, diz üstü, sırt/yan uzanma, kütük, kazan, kazma, balta) pişmiş+canlı kareli; koşu (run_a/m/b, torch) ve crouch |
| 3 Yakın–uzak geçişi | KISMEN | Aynı yer/poz (pişmiş = canlı model aynı kod yolu). Uzak siluet ve ordugâh hafif figürü eski (K9). Bizans mızraklı kalabalıkta mızrakçı/muhafız seçimi kalabalıkta sıra, canlıda görünüş tohumundan: WallCrowd dönüşümünde model değişebilir |
| 3 Başarım | TAMAM (ölçülebilenler) | §5: çizim çağrısı birebir; üçgen donuk/poz azaldı, koşu +%3/+%27. Kare süresi sahibinin makinesinde |
| 4 Etek ağırlığı | TAMAM | `kare/etek/` oturan ve yürüyen önce/sonra |
| 4 Kol boyu %12 | TAMAM | Konum ötelemesi (kalınlaşmaz) + IK boyları; el_esya 136/0; `kare/kol/` |
| 4 İş animasyonları | YOK (kanıtla) | `kare/is_anim/`: dig dört ayak elle kazı, shovel iki elle sap tutuşu yok, süreler 6,6–19,5 sn; oyunun aletli işleriyle (Items) uyuşmuyor → Rig aktarımında (K7) |
| 5 Açmaya hazırlık | TAMAM | `GDERI=1` tam paket temiz; eski bebekte kalan her kişi "GDERI yok" satırıyla listeli (§7) |
| Portre (K3) | TAMAM | Konuşma kartı stüdyosu modeli gösterir; PORTRAITCHECK PASS (her iki paket). Ayna/fotoğraf gövdesi (`player.gd:2038-2054`) eski bebek: yalnız rapor |

## 2. Eşleme tabloları

### Adlı (yeni; G25'in 18 adlısı aynı)
| Anahtar | Model | Nerede |
|---|---|---|
| SPK_NAPOLEON, CLEOPATRA, CAESAR, LEONARDO, EINSTEIN, GENGHIS, COLUMBUS, SULEYMAN, GUIDE, ROBOT, ARCHAEOLOGIST, MARCOPOLO, GALILEO, CURIE, MOZART, NASREDDIN, SHAKESPEARE, TESLA, EDISON, NEWTON, SOCRATES, DIOGENES, EVLIYA | napolyon … evliya (adıyla) | Büro bekleme salonu (`bureau.gd _fg_build`) |
| SPK_FIRUZ | firuz | 33o |
| SPK_MANAGER / SPK_COWORKER_A | mudur / deniz | 2026 ofis (`monday.gd`; Deniz doğrulandı: kadın muhasebeci, etekli) |
| SPK_CEMIL | cemil | 2026 nalbur (`hardware_store.gd`) |
| SPK_NECMI / SPK_ZEKI | cayci / kurye | Büro |
| SPK_SEHZADE / SPK_RADU | sehzade / radu | Edirne arası (çocuk istisnası; kare `env` koşuları 17=edirne_policy giydi) |
| SPK_AGENT1/2, monday W8 ajanı | ajan (tip buro_ajan) | 8, 2026 durak |
| Yan adlı → genel tip | SPK_KID/CHILD_BYZ→biz_cocuk, EUDOKIA/WOMAN_BYZ→biz_kadin, PODESTA→ceneviz_tuccar, GENOESE→ceneviz_asker, DERVISH→dervis, CAMELEER/DROVER→deveci, PRIEST→biz_papaz, MONK/STREET_MONK→biz_kesis, DULGER→osmanli_isci, PORTER→hamal | |

### Figüran tip kuralı (taraf × dönem × rol; aday birden çoksa kişinin tohumu)
| Tip | Model(ler) | Kuranlar (örnek) |
|---|---|---|
| biz_sivil (görünüşten) | etek→biz_kadin, çocuk→biz_cocuk, kukuleta→biz_kesis, miğfer/kamelaukion→başlık kuralı, öbürü→biz_erkek | city_life, hayat_yakin_govde, byz_city, ayasofya, city_stream, Dressing "byz", 26, 25, 42b, fallen_city |
| biz_asker / biz_okcu / biz_muhafiz | biz_mizrakci ×2 + biz_muhafiz / biz_okcu / biz_muhafiz | devriye, Garrison (yay→okçu), wall_fight, kalabalık (bow→okçu, spear_shield→muhafiz) |
| biz_kesis / biz_papaz / biz_balikci / hamal / biz_isci | biz_kesis / biz_papaz / balikci / hamal / hamal+biz_erkek | 10a kâtipleri, 24 alay, city_life rolleri |
| ceneviz_asker / ceneviz_tuccar / venedik_denizci / latin_sivil | adıyla; latin_sivil: tüylü/berretta→tüccar, etek→biz_kadin, sarık→osm_esnaf, öbürü→latin_halk (model iste) | sea_battle, 17, 17o, 33o, galata, 27 |
| osm_asker (görünüşten) | börk→asker_yeniceri, azap/sarık→azap, miğfer→sipahi, başı açık→osmanli_isci | 17o, 22o, 31o, fallen_city, Dressing "camp" |
| osm_isci / osm_azap / osm_dervis / osm_deveci | osmanli_isci / azap / dervis / deveci | earth_chain, bogaz, thrace_road, istasyonlar, kürekçiler, ordugâh (GMODEL: aşçı, kazmacı, saka, tokmakçı, baltacı, namaz→işçi; seyis→deveci) |
| Kalabalık spec | O: börk→yeniçeri, sarık/azap→azap, miğfer→sipahi; B: silahtan; C: `tip` alanından (siege_chaos: biz_erkek/biz_kadin) | Crowd._model_sec |
| Modelsiz tipler ("model iste", §3) | osm_vezir, osm_ulema, osm_esnaf, osm_cocuk, osm_esir, biz_saray, latin_halk, s1977_*, s2026_*, hikmet_genc, cag_hayaleti | otag_hall, camp_day, 23, 26, galata, 13, 15, monday, street1977, Büro çağ hayaletleri |

### Kalan eski bebekler (GDERI=1 tam paketin "GDERI yok" satırları; sayı = bölüm sayısı)
Neden: "bekleniyor" (sahibi üretiyor), "iste" / "model iste" (§3), "bilerek", "kılık" (Tolga modeli yalnız 1453 fesli
kılık; pijamalı/başı açık Tolga eski), "hat=…" = **tip satırı eksik** (tek seferlik figüran; kuran yer bulunamadı ya da
vakit yetmedi). Her satır  çıktısında düğüm yoluyla (bayrak: 202 yalnız kendi bölümünde okunan: 61 okunmayan: 21 izinli: 21 sorun: 0
INLINECHECK PASS (725 anahtar, 0 sorun)
VOICERULES PASS (9926 anahtar, 0 sorun)
EXPORTREFS PASS
kuşatma sonucu: 76  okunan: 76  okunmayan: 0  izinli: 1  hiç iz bırakmayan bölüm: 0 ()
JOURNEY ok: 68 kart
VOICEGAIN: 0 seslendirilmiş replik seviye tablosunda yok
PLAYTEST report: yapıştırılmış metin okunmadı).

| Neden | Bölüm sayısı | Bölümler |
|---|---|---|
| face=niko bekleniyor | 14 | 4 6 7 13 10h 12b 17 19 23 24 19o 29o 11 29 |
| tip=osm_ulema model iste | 14 | 6 7 9 10 11 12 13 10b 10z 16 24o 43o 25 10a |
| face=kadri bekleniyor | 13 | 4 6 7 9 10 11 13 10b 10z 16 24o 43o 25 |
| hat=turban | 12 | 18 20 26 24o 32o 38o 34o 10b 30 36b 41o 29 |
| spk=SPK_CANDARLI iste | 12 | 6 7 9 10 11 13 10b 10z 16 24o 43o 25 |
| spk=SPK_HASAN bekleniyor | 12 | 2 4 7 8y 9 10 10b 16 22o 26o 32o 18 |
| spk=SPK_HUNGARIAN iste | 12 | 6 7 9 10 11 13 10b 10z 16 24o 43o 25 |
| spk=SPK_HUSEYIN bekleniyor | 10 | 2 4 7 8y 9 10 10b 16 22o 18 |
| face=fatih bekleniyor | 9 | 10 12 10b 10z 10g 26 26o 27 10a |
| hikmet bekleniyor | 8 | 1 3 11 12 13 16 15 9 |
| spk=SPK_CEMAL iste | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_CLERK iste | 7 | 6 7 13 10h 12b 23 24 |
| spk=SPK_FATIH bekleniyor | 7 | 43o 28o 32o 33o 34o 29o 29 |
| spk=SPK_GAGARIN bekleniyor | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_HATICE iste | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_HITLER bilerek | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_NURAN iste | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_RIZA iste | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_SABRI iste | 7 | 3 14 15 17 26 27 13 |
| spk=SPK_SINAN bekleniyor | 7 | 3 14 15 17 26 27 13 |
| tip=biz_saray model iste | 7 | 23 24 25 26 26o 44b 31o |
| hat=none | 6 | 10l 21o 44b 38o 39o 31o |
| face=tolga hat=none | 5 | 20 26 42b 7 36b |
| hat= | 5 | 26 42b 37o 0 41o |
| tip=osm_vezir model iste | 5 | 12 23 26 26o 10a |
| spk=SPK_KADRI bekleniyor | 4 | 17o 26o 32o 31o |
| tip=osm_esnaf model iste | 4 | 10g 39o 31o 27 |
| spk=SPK_BRIG iste | 3 | 19 19o 27 |
| spk=SPK_GRANT iste | 3 | 10l 21 30o |
| spk=SPK_NIKO bekleniyor | 3 | 8y 24 20 |
| tip=latin_halk model iste | 3 | 10g 25 27 |
| face=tolga kılık | 2 | 7 15 |
| hat=hood | 2 | 21 44b |
| hat=scarf | 2 | 34o 25 |
| spk=SPK_CAPTAIN iste | 2 | 10g 27 |
| spk=SPK_DOUBLE iste | 2 | 10g 27 |
| spk=SPK_FISHMONGER iste | 2 | 10g 27 |
| spk=SPK_KASIM iste | 2 | 21 26 |
| spk=SPK_NOTARY iste | 2 | 10g 27 |
| spk=SPK_WINE iste | 2 | 10g 27 |
| tip=s1977_cocuk model iste | 2 | 15 13 |
| tip=s1977_erkek model iste | 2 | 15 13 |
| tip=s1977_kadin model iste | 2 | 15 13 |
| hat=bun | 1 | 31o |
| hat=skiadion | 1 | 12b |
| spk=SPK_AGA iste | 1 | 10 |
| spk=SPK_AGENCY iste | 1 | 15 |
| spk=SPK_CATTANEO iste | 1 | 29 |
| spk=SPK_COCO iste | 1 | 17 |
| spk=SPK_ENVOY iste | 1 | 10h |
| spk=SPK_GURANI bekleniyor | 1 | 17 |
| spk=SPK_HIKMET bekleniyor | 1 | 15 |
| spk=SPK_ISMAIL iste | 1 | 23 |
| spk=SPK_KAHVECI iste | 1 | 15 |
| spk=SPK_KARACA iste | 1 | 35o |
| spk=SPK_MERCHANT iste | 1 | 6 |
| spk=SPK_NEWSAGENT iste | 1 | 15 |
| spk=SPK_RIZZO iste | 1 | 33o |
| spk=SPK_TAILOR iste | 1 | 10 |
| spk=SPK_TREVISANO iste | 1 | 17 |
| spk=SPK_VLAD bekleniyor | 1 | 17 |
| spk=SPK_YAKOVOS iste | 1 | 44b |
| tip=cag_hayaleti model iste | 1 | 14 |
| tip=hikmet_genc model iste | 1 | 13 |
| tip=osm_cocuk model iste | 1 | 34o |
| tip=s2026_erkek model iste | 1 | 15 |
| tip=s2026_kadin model iste | 1 | 15 |

## 3. "Model iste" listesi
Sahibinin üreteceği modeller (ad · görünüş · bölüm · kanıt/kaynak). "GDERI yok" satırlarında neden `iste`/`model iste`.

| Ad (öneri) | Görünüş | Bölüm | Kaynak |
|---|---|---|---|
| sfrancis | Bizans saray memuru, skiadion (geniş kenarlı başlık), koyu mavi uzun cüppe, sakallı | 12b | `chapter12b.gd:178,226` |
| macar_elci | Macar elçi, kalpak, yeşil kaftan, bıyık | 6, 7, 9, 10, 10b, 10z, 11, 13 (ordugâh) | `camp_day.gd:698` SPK_HUNGARIAN |
| karaca | Karaca Paşa, kalpak, lacivert kaftan, ak şalvar | 35o | SPK_KARACA |
| kukuletali | Kılık değiştirmiş Çandarlı: koyu kukuleta, kara cüppe (Halil modeli kocaman sarıklı) | 6, 7, 9, 10, 11, 13… | `camp_day.gd:882` SPK_CANDARLI |
| osm_vezir (×2–3) | Otağ vezirleri: kavuk (vizier), renkli üst kaftan, sakal | 10a, 12, 23, 26, 26o | `otag_hall.gd:226`, `chapter26.gd` maiyet, `chapter23.gd` yaver |
| osm_ulema | Kâtip/ulema: sarık, cüppe, kucağında yazı | ordugâh, otağ | `camp_day.gd:454`, `otag_hall.gd` |
| osm_esnaf (×2) | Osmanlı çarşı esnafı/tüccar: sarık, önlük ya da kaftan | 10, 6, 10g, 27, 31o, 39o | terzi SPK_TAILOR, SPK_MERCHANT, SPK_AGA, Galata/şehir sarıklıları |
| osm_cocuk | Osmanlı çocuğu (börklü) | 34o | `chapter34o.gd:847` |
| osm_esir | Esir (başı açık, yırtık entari, diz üstü) | ordugâh | `ordugah_kisi.gd` "esir" |
| latin_kaptan (×2) | Venedik/Ceneviz kaptanı: berretta, kırmızı/lacivert yakalı dublet | 17, 19, 19o, 27, 29, 33o | Trevisano, Coco, Brig, Rizzo, Cattaneo |
| grant | Johannes Grant, Alman maden mühendisi | 10l, 21, 30o | SPK_GRANT |
| latin_halk (×2) | Galata Ceneviz halkı (dublet, tüysüz başlık; erkek) | 10g, 25, 27 | galata, chapter27 kuyruğu |
| galata konuşanları | balıkçı, şarapçı (tüylü), noter (gözlüklü), "ikiz" (sarıklı), kaptan | 10g, 27 | `galata.gd _build_people` |
| biz_saray | Bizans saray kâtibi/soylu: kamelaukion, renkli cüppe | 23, 24, 25, 26, 26o, 31o, 44b; SPK_CLERK | `byz_city.gd:1984`, `chapter23.gd:125` |
| ek_yeniceri (×2) | Yeniçeri çeşidi: farklı kaftan rengi (mavi, yeşil), biri okçu | kalabalık her yerde | K5: Osmanlı kalabalığı 3 modele iniyor (yeniçeri/azap/sipahi; tonla çeşit) |
| ek_biz_asker | Bizans mızrakçısı çeşidi (zincir zırh, mavi tunik) | kalabalık, devriye | aynı |
| s1977_erkek / kadin / cocuk | 1977 İstanbul sivilleri (kasket/fötr, takım; etek-ceket; okul önlüğü) | 13 (düğün), 15, 1977 sokağı | street1977, chapter13 |
| s1977 adlıları | gazeteci (SPK_NEWSAGENT), kahveci (SPK_KAHVECI), ajans (SPK_AGENCY) | 15 | street1977 |
| s2026_erkek / kadin | 2026 sivilleri (otobüs durağı, simitçi, ofis) | 15, 2026 bölümleri | monday |
| buro_memur / memure | Büro memurları: Rıza, Cemal, Sabri, Hatice, Nuran (1977 memur) | 3, 13, 14, 15, 17, 26, 27 | bureau.gd |
| hikmet_genc | Genç Hikmet (1977, açık mavi ceket, gözlük) | 13, 15 | `chapter13.gd:695` |
| cag_hayaleti (×5) | Büro bekleyenleri: Romalı senatör, lejyoner, 1920 memuru, Bizans soylusu, astronot | 14, Büro | `bureau.gd _RB_ERA`, `chapter14.gd:261` |
| yan adlılar | Kasım, İsmail, Yakovos, envoy (sarıklı elçi) | 21, 26, 23, 44b, 10h | SPK_KASIM/ISMAIL/YAKOVOS/ENVOY |

Bekleniyor (sahibi üretiyor, gelince yalnız SPK_AD/YUZ satırı): Fatih, Hikmet, Hasan, Hüseyin, Niko, Kadri, Gagarin, Sinan,
Vlad, Gurani, Çavuş, servis şoförü. Bilerek: Hitler (üretici politikası).

## 4. Testler
Son kod (`58b39ab6`; sonrası yalnız rapor/kare): tam paket `GDERI=g GDERILISTE=1 MAXFPS=20 SHARD=k SHARDS=4
tests/run_tests.sh`, dört parça paralel (her kip için ayrı koşu).

| Test | GDERI=1 | GDERI=0 |
|---|---|---|
| parse_check | `PARSECHECK PASS scripts=385` | aynı |
| Bölüm koşuları (AUTOTEST) | 459 PASS, 0 FAIL, 0 TIMEOUT, SCRIPT ERROR 0 | 458 PASS, **1 FAIL** (`26o=lose`: oil=1/1), SCRIPT ERROR 0 |
| Denetim satırları (VISAUDIT/WALKTHRU/HELDAUDIT/ARMAUDIT/ESYAAUDIT/HAREKETAUDIT/ALETAUDIT/DONUKAUDIT/YUKLEMEAUDIT_KESIN) | **1**: `VISAUDIT insolid chapter26 who=Duelist … by=Asama` (`26=isidore`) | 0 |
| Paket sonu: ZFIGHT (bütün bölüm sahneleri), MENURETURN 26/20o | ZFIGHT satırı 0; `MENURETURN PASS` ×2 | aynı |
| Öteki denetimler (PORTRAITCHECK, CITYCHECK, STREETCHECK, WALKCHECK, FLIGHTCHECK, MAPCHECK, KUM*, FX, CAM, UIFIT…) | hepsi PASS | hepsi PASS, yalnız **CITYCHECK 1 parçada FAIL** (31o: 1 kişi havada) |
| `tests/_karakter/el_esya` | `ELESYA SONUC olcum=136 hata=0 esik=0.06` | — (test kendisi `--gderi=1` verir) |
| `tests/_karakter/ayak_kayma` | `AYAKKAYMA SONUC hata=0 esik=0.06` | — |
| `asker_olcum --autotest` (başsız) | `AUTOTEST PASS chapter=kum_olcum` | aynı |

Aralıklılar tek başına yeniden koşuldu: `26=isidore` GDERI=1 ×2 PASS (VISAUDIT yok); `26o=lose` GDERI=0 ×2 PASS
(oil=0/1); `city_check` GDERI=0 ×2 ve GDERI=1 ×2 PASS. Üçü de dört parça paralel yükte çıktı; önceki kodla koşulan ilk iki
tam paket bunları vermedi. Düellocu kökü ve 26o yağı GDeri'den bağımsız (model kök/pivot/oyun mantığına dokunmaz; 26o ve
CITYCHECK GDERI=0'da çıktı) → aralıklı, açık not.

Sözleşme altılısı ve şehir (`tests/_ist/gmodel24_testler.sh denetim` komutlarının aynısı, sıralı, çıktı kazıma klasörüne):

| | GDERI=1 | GDERI=0 |
|---|---|---|
| SURSOZLESME | `PASS kalem=13 kesim=8` | aynı |
| SUROYUN | `nokta=519 havada=0 gomuk=0 katida=0` | aynı |
| WALKTHRU | `yol=7 tamam=7 takilma=0 dusme=0` | aynı |
| ESYATEST | `PASS` | aynı |
| HALICSONDA | `carp=661 karma=3854034809` | aynı |
| MARMARASONDA | `carp=1837 karma=2250736444` | aynı |
| CITYCHECK 24/31o | PASS | PASS |
| ZFIGHT 31o | satır yok | satır yok |
| Menü dönüşü 24 / 31o (`MR_AFTER=60`) | PASS (orphans 376/752; 53/106) | PASS (aynı orphan sayıları) |

Not: `gmodel24_testler.sh denetim` üç sur testini paralel koşar; bu makinede üçü birlikte kilitlendi (13 sn CPU'dan sonra
beklemede kaldılar). Sıralı koşu sorunsuz (sursozlesme 7 sn).

GDERI=1 sayımları (`GDERISAYIM`, 387 koşu): `GDERI yok` 2077 satır (kişi/sahne başına bir), `GDERIAUDIT_ADAY` 1247 (önceki
pakette 3461: baş pivotu düzeltmesi oturan/çömelen/kürek çeken `bas` adaylarını sildi). Kalan adaylar: kalca (katman 1,
standing_relax/look_around) 856, bas 225 (çoğu düşen/yatan `fall`), ayak_gomuk 79, ayak_havada 67, el 14.

Oyun içi kareler (`--dialogshots`, xvfb, oyuncunun diyalog anındaki bakışı): `kare/bolum_*` (önce `--gderi=0` / sonra
`--gderi=1`); hangi bölümlerin çıktığı `kare/bolum_ozet.txt`'de. Yazılım GL'de bölüm başına 10–40 dk; bütün bölümler
alınamadı (aşağıda).

## 5. Başarım ve yükleme (önce `--gderi=0` | sonra `--gderi=1`)
`scenes/kum/asker_olcum.tscn --autotest`. asker_olcum'un üçgen sayımı artık ağın GERÇEK LOD dizinlerini okur (eskiden LOD'ları
yeniden üretiyordu: dokulu model ağında yeniden üretim tek basamak verdiği için modelli ağı yanlış, 3 kat fazla sayıyordu).
Pencereli: xvfb, opengl3, llvmpipe. Başsız: boş makine.

| Kip / n | çizim (pencere) | üçgen (pencere, üst sınır) | kurulum ms (başsız) | işlem ms (başsız) |
|---|---|---|---|---|
| tam 250 | 13106 / 2536 | 10,16 M / 2,28 M | 2182 / 2196 | 24,4 / 23,0 |
| tam 1000 | 59098 / 15046 | 36,55 M / 9,85 M | 8525 / 8463 | 100,9 / 118,9 |
| donuk 250 | 48 / 48 | 37,6 k / 19,8 k | 57 / 159 (ilk pişirme) | 1,55 / 1,60 |
| donuk 1000 | 72 / 72 | 96,5 k / 50,4 k | 44 / 65 | 2,39 / 4,76 |
| poz 250 | 60 / 60 | 59,5 k / 39,8 k | 27 / 29 | 1,72 / 2,40 |
| poz 1000 | 136 / 136 | 117,9 k / 75,1 k | 45 / 63 | 2,12 / 3,80 |
| kosu 250 | 84 / 84 | 317 k / 404 k (+%27) | 50 / 60 | 1,34 / 1,14 |
| kosu 1000 | 156 / 156 | 737 k / 758 k (+%3) | 87 / 80 | 4,78 / 3,06 |

(önce / sonra)
- Kalabalık kiplerinde çizim çağrısı BİREBİR (tek yüzey, tek malzeme). Üçgen donuk/poz'da azaldı (eski pişmiş bebek 20,5 bin
  üçgen, model 7,6 bin; ikisi de 7–9 LOD basamağı), koşuda arttı.
- LOD bulgusu: Godot'nun LOD üretimi dokulu ağda UV dikişlerinde kilitleniyor, modelli ağ tek basamakta kalıyordu (uzakta
  3,6 bin üçgen; eski bebek 37'ye iniyor). Çözüm: LOD dizinleri UV'siz kopyada üretilir, köşe sırası aynı olduğu için asıl
  ağa verilir (`g_deri_pisir.gd lod_dizinleri`); etek ağırlığı uygulanan canlı modellerde de aynısı.
- Kare süresi pencerede yazılım GL sınırında (≈130–150 ms her iki durumda; anlamsız); başsızda kalabalık kiplerinde ≈6,9 ms
  (ağdan bağımsız). K8: +%15 hedefi sahibinin makinesinde ölçülecek.
- tam kipte: üçgen 4,5 kat az, çizim 5 kat az; işlem süresi 1000'de +%18 (aktarım; G25 +%34–48 ölçmüştü).
- Pişirme maliyeti: model başına elle deri (~7–10 bin köşe) + LOD; `user://crowd_cache`'e yazılır. Tuz: GDeri dosyaları +
  SURUM + model baytları + açık/kapalı (GDERI=0 önbelleği değişmez; iki kip birbirinin ağını okumaz).

`tests/load_time.tscn -- --only=chapterN` (ms, `total`; 2. koşu önbellekli):

| Bölüm | önce r1 / r2 | sonra r1 / r2 |
|---|---|---|
| 24 | 33417 / 32484 | 31981 / 31279 |
| 13 | 324 / 318 | 336 / 404 |
| 31o | 30811 / 33187 | 30830 / 32797 |
| 26 | 7022 / 6242 | 7287 / 6949 |

Fark gürültü içinde (13 ms düzeyinde; 26 2. koşu +%11, 1. koşu +%4; 24 ve 31o daha kısa).

## Kanıt dizini (`docs/_kanit_karakter25b/kare/`)
- `sahip_1..8`: Büro konukları, kalabalık dizisi, ordugâh kalabalık duruşları (pişmiş), oturan imparator (etek), iş yapan
  (kol), kalabalık pozları, gece suru (22o oyun içi), Galata (27 oyun içi). Romanos meydanı (26) oyun içi koşusu yazılım GL'de
  40 dk sınırını aştı: yalnız 2 kare (`bolum_26_…`); meydan kalabalığı yerine `sahip_2`/`sahip_6` kalabalık kareleri.
- `bolum_*`: 9, 10, 12b, 13, 14, 17 (Edirne), 22o, 26, 27, 31o oyun içi diyalog kareleri, sol önce / sağ sonra
  (`bolum_ozet.txt`). Öteki bölümler için oyun içi kare YOK (süre); onlar `GDERI yok` satırları ve vitrinlerle belgeli.
- `kalabalik/`, `durus/`, `poz/`, `etek/`, `kol/`, `is_anim/`, `buro/`: vitrin ve sonda kareleri (önce/sonra).
- Oyun içi karelerde görülen: 22o'da sarıklı iki işçi ve Galata'da balıkçı/halk eski bebek (tipsiz ya da "model iste");
  aynı karede iki üslup açmadan önce bu listelerle kapanmalı.

## 6. Hâlâ kötü olanlar (dürüst)
- **İş animasyonları kullanılmıyor**: modelin dig/shovel/chop/lift_heavy animasyonları oyunun aletleriyle uyuşmuyor
  (`kare/is_anim/`); işler Rig aktarımı + kol IK'sıyla. Ters aktarım (alet pivotunu el kemiğine) yazılmadı.
- **Osmanlı kalabalığı üç modele iniyor** (yeniçeri, azap, sipahi; işçi işlerde osmanli_isci): kaftan rengi yerine doku ×
  hafif ton (6 ton). Yakından tekdüze görünebilir (`kare/kalabalik/dizi_goz_sonra.jpg`) → "model iste: ek_yeniceri".
- **Uzun etek** düzeldi ama kusursuz değil: yere oturan imparatorun cüppesi hâlâ yere yayılıyor (daha dar), bir köşe sivri
  çıkıyor (`kare/etek/etek_oturan_once_sonra.jpg` 1. satır). Yürürken pelerin bacakla daha az geriliyor.
- **GDERIAUDIT adayları** (testi düşürmez): katman 1'de `standing_relax/look_around` kalça kayması (G25'ten), düşen/yatanda
  `bas`, eğimli zeminde katman 1 ayak adayları, asılı eşyada `el` 14.
- **Bizans kalabalığında mızrakçı/muhafız seçimi** kalabalıkta sıradan, canlıda görünüş tohumundan: WallCrowd figürü gerçek
  askere dönüşünce model değişebilir (aynı silah, farklı zırh).
- **Tipsiz kalan tek seferlik figüranlar** (§2 son tablo "hat=…"): eski bebek.
- **Ayna/fotoğraf gövdesi** (`player.gd:2038-2054`): eski bebek (K3: yalnız rapor).
- **Bölüm kareleri sınırlı**: yazılım GL'de bölüm koşusu çok yavaş; kanıt ağırlıkla vitrin/sonda kareleri (aynı kod yolu,
  aynı kişi tanımları). Romanos meydanı ve gece suru için `sahip_*` karesi oyun içinden alınamadıysa vitrin karesi kondu
  (`kare/bolum_ozet.txt`).
- **Süreç notu**: rapor yazarken kabuk araya girip `run_tests.sh`'yi bir kez yanlış parça numarasıyla başlattı (koşular
  atlandı, depoda iz yok) ve bellek sıkışması bir kare koşusunu öldürdü; koşu yeniden alındı.

## 7. Açmaya hazırlık
- `GDERI=1` ile tam paket temiz (§4; tek denetim satırı aralıklı, GDeri'den bağımsız). Varsayılan DEĞİŞMEDİ.
- Açma tek satır (`g_deri.gd` `acik()` içinde `_etkin = 0` → 1). CI (`release.yml`) bayraksız koşar: açılınca modelle
  koşar; bu paket o durumu `GDERI=1` ile koştu.
- Açmanın beklediği:
  1. **Modeli gelecek adlılar** (bekleniyor): Fatih (9 bölüm + 7 konuşan), Hikmet (8), Hasan (12), Hüseyin (10), Niko (14),
     Kadri (13), Gagarin, Sinan (Büro), Vlad, Gurani (Edirne), Çavuş, servis şoförü. Gelince `SPK_AD`/`YUZ`'a tek satır
     (fatih/kadri/niko için `YUZ` satırı hazır: `""` → model adı).
  2. **"Model iste" listesi** (§3): en görünürleri ordugâhın Macar elçisi ve kukuletalı adam (12 bölüm), ulema/vezir (otağ,
     ordugâh), Büro memurları (Rıza, Cemal, Sabri, Hatice, Nuran: 7 bölüm), Bizans saray memurları (7), 1977/2026 sivilleri,
     Galata halkı ve konuşanları, Latin kaptanlar, ek asker çeşitleri.
  3. **Tipsiz kalan tek seferlik figüranlar** (§2 son tablo "hat=…", 20 bölüm): kuran yer bulunup bir `gderi_tip` satırı
     (çoğu `osm_asker` / `biz_sivil`). `GDERILISTE=1` düğüm yolunu verir.
  4. **Ayna/fotoğraf gövdesi** (`player.gd`): oyuncunun kendisi eski bebek.
- Açınca aynı karede iki üslup kalacak yerler: Büro (Hitler bilerek; Sinan/Gagarin), ordugâh (Kadri, Hasan/Hüseyin, Macar
  elçi, ulema), 1977/2026 bölümleri (sivillerin hepsi), Büro memurları.
