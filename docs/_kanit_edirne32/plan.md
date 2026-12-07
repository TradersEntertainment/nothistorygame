# G32 yerleşim planı (alan × model × konum)

Saray yereli (m); y = 0 çim, 0,3 köşk döşemesi. Konumlar `scripts/level/edirne_palace.gd` sabitleri. Kararların gerekçesi
görev yazısının DÜZELTMELER maddeleri (numaralar parantezde).

## Bahçe avlusu (Faz A)
| öğe | model | konum / ölçü | not |
|---|---|---|---|
| çınar ×4 | edirne_cinar 13 m (×0,92–1,05) | TREES (±8, ±6) | gövde çarpışması 0,8 kutu; yaw tohumlu (24) |
| servi | edirne_servi 9 m (×0,85–1,10) | doğu duvarı x 20,4 (kütüphane arkası boş), batı duvarı x −20,4 z ≥ 6 | aralık 2,4–3,2 m, yaw tohumlu (8) |
| meyve ağacı ×7 | edirne_elma_agaci 3,8 m (eski narlar ×0,80–0,95) | eski yerler; gül tarhının içindeki iki ağaç tarhın gerisine | nar modeli yok (16) |
| gül tarhı ×10 | edirne_gul_tarhi 3 × 1,2 | güney duvarı z −14,5, x ±(4,2 + 3,3k) | eski taş top kenar + tümsek kalkar (8) |
| lale tarhı ×5 | edirne_lale_tarhi 2,6 × 1,4 (×0,85–1,15) | eski beş tarh | |
| asma çardağı | edirne_asma_cardagi 3,5 × 3,5 × 2,7 | (−14, 14) | altında edirne_sedir_yastikli + edirne_bakir_sini (27); salkım topları ve ibrik kutuları kalkar (8) |
| taş seki ×2 | edirne_tas_seki 2 m | (±7,8, −5,6) | |
| şimşir | edirne_simsir_bordur 2 m parça | eski sekiz bordür çizgisi | parçalar bindirerek, son parça kısaltılmaz (25) |
| süs havuzu | edirne_fiskiye, eni 3,0 m | (−8,8, 11,4): batı yarı, büyük havuzdan ≥ 6 m | (17) |
| okuma halısı + minder | otag_ici_hali2 (1,8 m), edirne_minder | READ_SPOT | mavi kutu kalkar (9) |
| zemin | zemin.gd trakya kopyası | bahçe çimi + aşınma maskesi (yol, ağaç dibi, yapı dibi, avlu); dış zemin kuru ot | (9) |
| taş yollar | Props flagstone (kontursuz) + Zemin.doseme_kir | eski dört yol, havuz çevresi | kenarlar maskede çiğnenmiş çim |

## Havuz (Faz A)
| öğe | çözüm |
|---|---|
| kenar | Props marble dokulu, kontursuz (çarpışma, RIM_H aynı) |
| dip | üretilen "havuz_dibi" dokulu düzlem (y 0,02), katı dip aynı |
| fıskiye | kenar mermerinden lale ağızlı fıskiye başı (çarpışmasız) + CPUParticles3D küçük damlalar (kameraya yakın solar); `_jet` döngüsü kalkar (34) |

## Duvarlar ve kapı (Faz A)
| öğe | model | not |
|---|---|---|
| avlu duvarı | edirne_avlu_duvari 4 m parça | kenar başına eşit parça (3,9–4,1 m), kalınlık 0,8, köşede bindirme; çarpışma eski kutular (25) |
| kapı | edirne_saray_kapisi2 (Faz D; ilk plan edirne_saray_kapisi, çatısı karlı) | boy 6,2, en ≈ 7,75, duvar ortasında; içeri ≈ 0,5 m taşar (18, 34) |

## Dershâne (Faz B)
| öğe | çözüm |
|---|---|
| kabuk | ahşap döşeme, sıva duvar, ahşap dikme, saçak, kiremit çatı: Props dokuları kontursuz (3) |
| tavan | üretilen boyalı tavan dokusu, tek düzlem (117 yıldız kutusu kalkar) |
| çini kuşağı | üretilen İznik çini + bordür dokusu, düzlem (45° kutular kalkar) |
| pencereler ×2 | cam + alfa kafes düzlemi, ahşap çerçeve (çıta kutuları kalkar) |
| halı | otag_ici_buyuk_hali 6,6 × 4,2 |
| minderler, post | edirne_minder (0,05–0,07 m'ye basık) (32) |
| rahleler ×3 | otag_ici_rahle 0,35 m (18) |
| köşe kitaplığı | edirne_kitaplik |
| avize | edirne_kandillik |
| hat levhası | edirne_hat_levhasi (yazı modelde; etiket kalkar) (5) |
| değnek | palace.rod aynı; raf kutusu yerine iki ahşap çivi |

## Kütüphane (Faz B)
| öğe | çözüm |
|---|---|
| kabuk, tavan, madalyon | dokulu kabuk; boyalı tavan + madalyon düzlemi (3) |
| raflar | edirne_kitaplik ×6 (doğu köşeleri, güney ve kuzey ikişer) |
| İskendernâme | palace.shelf_book: esya_sehzade_defteri, güney dolabının rafında SHELF_STAND.x hizasında (29) |
| revzen ×9 + pencere üstü | üretilen revzen dokusu, alfa, ışıyan düzlem |
| doğu penceresi | cam + kafes düzlemi, ahşap çerçeve |
| masa | edirne_yazi_masasi, uzun ekseni K-G (26) |
| masa üstü | Şehnâme esya_kitap ×2, açık kitap esya_acik_kitap_kirmizi, edirne_divit_hokka, palace.notebook = esya_sehzade_defteri (4, 15) |
| usturlap | edirne_usturlap_askisi + palace.astro (Rete, Rule ayrı pivotlu, kontursuz pirinç) (28) |
| gök küresi | edirne_gok_kuresi |
| harita | edirne_harita_levhasi (eski harita dokusu, çubuklar ve _process güncellemesi yeni kalemde yok) (6) |
| kürsü | edirne_kursu_mushaf |
| sedir | otag_ici_sedir, derinlik 0,55 (27) |
| kandillik | edirne_kandillik |
| halı | otag_ici_buyuk_hali 5,2 × 5,6 |
| sandık ve tomarlar, kamış kalemler, rıhdan, eğik kitap sehpası, altın baklava | kalkar (modeli yok; model_iste) |

## Rehine avlusu (Faz C)
| öğe | çözüm |
|---|---|
| rehine odaları | edirne_rehine_odalari 8 × 4 × 3,5 (tek birim; arkası avlu duvarı) (30) |
| Vlad'ın taburesi | edirne_kutuk_tabure 0,34 m (32) |
| yontma kütüğü | edirne_yontma_kutugu iki kısa takoz (edirne_kutuk_tabure ölçekli) üstünde, üstü 0,66 (20) |
| sopa demeti | edirne_sopa_demeti kütüğe yaslı |
| mangal | otag_ici_mangal (ağız 0,56; çarpışma 0,6 × 0,6); köz: üretilen ışıyan köz dokusu diski (10, 31) |
| nişan | esya_nisan_hedefi (yüz BUTT + 0,17, merkez 1,0) (31) |
| ok sadağı | edirne_ok_sadagi |
| talaş kutuları | kalkar |

## Ufuk (Faz C)
| öğe | çözüm |
|---|---|
| Üç Şerefeli | edirne_uc_serefeli_insaat (60 m), uzak katman |
| Eski Cami | edirne_eski_cami (40 m), uzak katman |
| Muradiye | uzak siluet: kesme taş / kurşun dokulu, kontursuz (model yok) |
| tepeler | ortak zemin malzemeli basık yarım küreler (11) |
| damlar | edirne_edirne_evi MultiMesh (seyrek) (11, 12) |
| serviler | edirne_servi MultiMesh |
