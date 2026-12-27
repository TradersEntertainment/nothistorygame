# Varlık envanteri (KUM HAVUZU D0)

Kaynak: `tests/_kum/varlik_envanter.tscn` (v2 kataloğunun her kaydı düz zeminde tek başına kurulup ölçülür: kurucunun varsayılanlarıyla, lod 0) + `tools/kum/envanter.py` kaynak taraması. Süreler başsız kapta, tek çekirdek; üçgenler MultiMesh örnekleri dahil, en ayrıntılı katman.

## Dört sınıf

| Sınıf | Katalogda | Katalog dışı kurucu | Kum havuzunda |
|---|---|---|---|
| coğrafyaya bağlı anıt | 97 | – | Haritada yeri sabit; editörde taşınmaz, yalnız açılır/kapanır ve durumu (hasar, gece) değişir |
| serpme (fırça) | 28 | 5 | Fırça aracı: alan boyanır, kit tohumla dağılır |
| tekil | 0 | 32 | Koy, taşı, döndür, sil; tek kök düğüm + kendi çarpışması |
| bağlama bağımlı | 20 | 6 | Hat aracı (sur, yol) ya da bir başka varlığa bağlı (kapı → sur dilimi) |

**Bulgular**

- v2 kataloğunda hiç tekil varlık yok: 145 kaydın hepsi ya gerçek konumlu anıt ya konumsuz kit. Tekil yapılar (ev tipleri, çadır, eşya) katalog dışında, kendi kurucularıyla duruyor. D1'in ilk işi bunları kayda bağlamak.
- Top modeli bölümlere gömülü (ortak kurucu yok). G-model'in top örneği bunu tek kayda bağlar.
- En ağır kayıtlar (üçgen): mesoteikhion 82 bin, romanos 75 bin, aetios 73 bin, pempton 72 bin, pege 71 bin.
- En yavaş kurulanlar: mesoteikhion 361 ms, sur 332 ms, kharisios 302 ms, romanos 283 ms, mese 274 ms.

## D1 için ilk 15 varlık önerisi (düz ova, mini editör)

| # | Varlık | Kurucu | Sınıf |
|---|---|---|---|
| 1 | çadır (iki tür) | OrdugahCadir.mesh(kind) — scripts/world/ist/ordugah_cadir.gd | tekil |
| 2 | sıra ev | IstEvler.build_sira_ev — scripts/world/ist/evler.gd | tekil |
| 3 | dükkânlı ev | IstEvler.build_dukkanli_ev | tekil |
| 4 | kule ev | IstEvler.build_kule_ev | tekil |
| 5 | kulübe | IstEvler.build_kulube | tekil |
| 6 | ağaç (servi, çınar, zeytin...) | bitki kit kimlikleri (IstSehir.KITS) | serpme → tekil koyma |
| 7 | fıçı | Kit.prop("Barrel") | tekil |
| 8 | sandık | Kit.prop("Crate_Wooden") | tekil |
| 9 | tezgâh | Kit.prop("Stall_Empty") | tekil |
| 10 | el arabası | Kit.prop("Stall_Cart_Empty") | tekil |
| 11 | sancak | Kit.prop("Banner_1") | tekil |
| 12 | at | Kit.horse | tekil |
| 13 | kuşatma merdiveni | Ladder | tekil |
| 14 | asker (Osmanlı / Bizans) | Crowd donmuş figür; yakında Soldier / Person | tekil (birlik katmanına bağlanır) |
| 15 | top | bölümlerden biri çıkarılıp kayda bağlanır (aday: arena.gd) — G-model örneği de top | tekil (yeni kayıt) |

## Katalog dışı kurucular (kaynak taraması)

| Sınıf | Kurucu | Yer | Açıklama |
|---|---|---|---|
| tekil | `build_sira_ev` | `scripts/world/ist/evler.gd:108` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_dukkanli_ev` | `scripts/world/ist/evler.gd:114` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_kule_ev` | `scripts/world/ist/evler.gd:120` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_kulube` | `scripts/world/ist/evler.gd:124` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_konak` | `scripts/world/ist/evler.gd:128` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_han` | `scripts/world/ist/evler.gd:132` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_firin` | `scripts/world/ist/evler.gd:136` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_demirci` | `scripts/world/ist/evler.gd:140` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_ambar` | `scripts/world/ist/evler.gd:144` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_latin` | `scripts/world/ist/evler.gd:148` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_harap` | `scripts/world/ist/evler.gd:152` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_teras` | `scripts/world/ist/evler.gd:156` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_harabe` | `scripts/world/ist/evler.gd:161` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_sundurma` | `scripts/world/ist/evler.gd:195` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_sandik` | `scripts/world/ist/evler.gd:200` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `build_merdiven` | `scripts/world/ist/evler.gd:211` | ev tipi (sıra ev, dükkânlı, kule ev, kulübe...) |
| tekil | `mesh` | `scripts/world/ist/ordugah_cadir.gd:32` | ordugâh çadırı (tür: kind) |
| tekil | `tent` | `scripts/level/night.gd:163` | eski çadır (gece ordugâhı) |
| tekil | `prop` | `scripts/level/kit.gd:93` | CC0 eşya modeli (assets/models/props: 91 model) |
| tekil | `horse` | `scripts/level/kit.gd:193` | iskeletli at (Farm Animals) |
| tekil | `food` | `scripts/level/kit.gd:161` | yiyecek modeli |
| tekil | `house` | `scripts/level/kit.gd:362` | modüler köy evi (Medieval Village MegaKit) |
| tekil | `build` | `scripts/level/items.gd:88` | çanta eşyası (telefon, bant, kitap...) |
| tekil | `class_name Ladder` | `scripts/level/ladder.gd:1` | kuşatma merdiveni (dayanır, tırmanılır) |
| tekil | `class_name SiegeTower` | `scripts/level/siege_tower.gd:1` | kuşatma kulesi |
| tekil | `class_name Soldier` | `scripts/npc/soldier.gd:1` | Osmanlı askeri / işçi (tam karakter) |
| tekil | `class_name Person` | `scripts/npc/person.gd:1` | kişi (Bizans askeri, sivil; tam karakter) |
| serpme (fırça) | `place` | `scripts/npc/crowd.gd:217` | donmuş asker kalabalığı (MultiMesh) |
| serpme (fırça) | `class_name PoseCrew` | `scripts/level/pose_crew.gd:1` | poz değiştiren kalabalık (MultiMesh) |
| serpme (fırça) | `scatter` | `scripts/level/scenery.gd:40` | genel MultiMesh serpme |
| serpme (fırça) | `ortu_ekle` | `scripts/level/zemin.gd:585` | yer örtüsü (ot, çiçek, taş) |
| serpme (fırça) | `class_name Dressing` | `scripts/level/dressing.gd:1` | bölge süsleme (parçaları 24 m'lik ağa birleştirir) |
| bağlama bağımlı | `class_name IstSurlar` | `scripts/world/ist/surlar.gd:1` | sur kalemi (dilim, kule, hendek; çizgiye bağlı) |
| bağlama bağımlı | `class_name IstSurlarKapi` | `scripts/world/ist/surlar_kapi.gd:1` | sur kapısı (sur dilimine bağlı) |
| bağlama bağımlı | `class_name SurSet` | `scripts/world/ist/sur_set.gd:1` | yeni sur seti bağdaştırıcısı (bölüm kesiti) |
| bağlama bağımlı | `class_name IstSokak` | `scripts/world/ist/sokak.gd:1` | sokak ağı ve sokağa dizilen evler |
| bağlama bağımlı | `class_name IstMahalleDoku` | `scripts/world/ist/mahalle_doku.gd:1` | mahalle dokusu (bitki/ayrıntı kitlerini serper) |
| bağlama bağımlı | `class_name WallRear` | `scripts/world/wall_rear.gd:1` | sur ardı şeridi |
| tekil | `_build_gun` | `scripts/arena.gd:344` | top modeli (bölüme gömülü; ortak kurucu yok) |
| tekil | `_gun` | `scripts/chapter29o.gd:527` | top modeli (bölüme gömülü; ortak kurucu yok) |
| tekil | `_gun` | `scripts/chapter30.gd:119` | top modeli (bölüme gömülü; ortak kurucu yok) |
| tekil | `_gun` | `scripts/level/bogaz.gd:345` | top modeli (bölüme gömülü; ortak kurucu yok) |
| tekil | `_gun` | `scripts/level/edirne_yard.gd:360` | top modeli (bölüme gömülü; ortak kurucu yok) |

## v2 kataloğu (145 kayıt)

| Kimlik | Modül | Tür | Sınıf | Kurma ms | Üçgen | Düğüm | Kutu (m) | Ad |
|---|---|---|---|---|---|---|---|---|
| amastrianon | forumlar | ayrinti | coğrafyaya bağlı anıt | 167.6 | 3280 | 102 | 43.2x11.3x37.0 | Amastrianon meydanı |
| anemodoulion | forumlar | anit | coğrafyaya bağlı anıt | 3.3 | 1062 | 106 | 14.8x16.9x14.8 | Anemodoulion (rüzgâr kulesi) |
| arkadius | forumlar | anit | coğrafyaya bağlı anıt | 5.7 | 4368 | 132 | 20.0x24.8x20.3 | Arkadius Sütunu |
| bovis | forumlar | anit | coğrafyaya bağlı anıt | 3.5 | 940 | 107 | 46.0x5.3x41.4 | Forum Bovis (Öküz Forumu) |
| kapitolion | forumlar | anit | coğrafyaya bağlı anıt | 5.0 | 1688 | 160 | 32.0x9.9x48.0 | Kapitolion kalıntısı |
| konstantin | forumlar | anit | coğrafyaya bağlı anıt | 15.7 | 4752 | 467 | 84.5x35.9x52.6 | Konstantin Forumu ve Porfir Sütun |
| markianos | forumlar | anit | coğrafyaya bağlı anıt | 2.2 | 1076 | 80 | 16.0x10.4x16.0 | Markianos Sütunu (Kız Taşı) |
| mese | forumlar | ayrinti | coğrafyaya bağlı anıt | 274.4 | 10984 | 1414 | 22.7x7.3x108.2 | Mese (Orta Cadde) revaklı dilimi |
| myrelaion | forumlar | kilise | coğrafyaya bağlı anıt | 5.0 | 1508 | 140 | 26.0x12.9x26.0 | Myrelaion (Bodrum) kilisesi ve rotundası |
| philadelphion | forumlar | anit | coğrafyaya bağlı anıt | 4.2 | 1584 | 183 | 29.3x10.5x29.3 | Philadelphion dörtkapılı tak (tetrapylon) |
| tauri | forumlar | anit | coğrafyaya bağlı anıt | 12.3 | 8612 | 357 | 60.8x20.7x45.4 | Theodosius (Tauri) Forumu: zafer takı ve sütun |
| ceneviz_evi | galata | ev | coğrafyaya bağlı anıt | 3.2 | 718 | 118 | 7.4x8.2x8.8 | Ceneviz taş-ahşap evi |
| galata_ambar | galata | ev | coğrafyaya bağlı anıt | 3.1 | 940 | 114 | 18.0x7.7x10.7 | Ceneviz taş ambarı |
| galata_bag | galata | bitki | coğrafyaya bağlı anıt | 2.5 | 4432 | 54 | 30.0x6.0x26.0 | Galata bağları (sur dışı yamaç) |
| galata_kulesi | galata | anit | coğrafyaya bağlı anıt | 49.6 | 2948 | 182 | 17.8x34.1x11.9 | Christea Turris (Galata Kulesi) |
| galata_loca | galata | anit | coğrafyaya bağlı anıt | 2.8 | 1104 | 106 | 12.5x8.4x7.0 | Ceneviz locası (tüccar revakı) |
| galata_mezarlik | galata | ayrinti | coğrafyaya bağlı anıt | 3.6 | 1348 | 92 | 23.6x7.0x20.5 | Galata mezarlığı (sur dışı) |
| galata_rihtim | galata | liman | coğrafyaya bağlı anıt | 5.6 | 1950 | 138 | 56.0x9.6x30.0 | Galata rıhtımı ve iskeleler |
| galata_tersane | galata | liman | coğrafyaya bağlı anıt | 5.0 | 1114 | 117 | 24.0x7.9x23.3 | Galata tersanesi (kızak ve atölye) |
| palazzo_comune | galata | anit | coğrafyaya bağlı anıt | 4.1 | 1528 | 185 | 18.1x12.5x11.3 | Palazzo del Comune (podestà sarayı) |
| san_benedetto | galata | kilise | coğrafyaya bağlı anıt | 4.6 | 1540 | 175 | 11.2x12.1x15.2 | San Benedetto kilisesi |
| san_domenico | galata | kilise | coğrafyaya bağlı anıt | 5.0 | 1576 | 184 | 15.7x20.1x22.4 | San Domenico kilisesi |
| san_francesco | galata | kilise | coğrafyaya bağlı anıt | 4.7 | 1540 | 175 | 13.7x16.1x17.4 | San Francesco kilisesi |
| san_michele | galata | kilise | coğrafyaya bağlı anıt | 3.8 | 1228 | 147 | 9.4x9.5x14.3 | San Michele kilisesi |
| andreas | guneybati | kilise | coğrafyaya bağlı anıt | 7.1 | 4924 | 210 | 15.3x10.2x13.9 | Aziz Andreas (Krisei) Kilisesi |
| bag | guneybati | bitki | coğrafyaya bağlı anıt | 4.0 | 1836 | 92 | 17.7x4.3x19.4 | Güneybatı bağı ve bekçi kulübesi |
| degirmen | guneybati | ayrinti | coğrafyaya bağlı anıt | 2.8 | 752 | 94 | 24.0x5.0x13.9 | Lykos su değirmeni |
| diomedes | guneybati | kilise | coğrafyaya bağlı anıt | 4.1 | 1182 | 88 | 10.8x6.4x10.9 | Aziz Diomedes Kilisesi |
| kopru | guneybati | ayrinti | coğrafyaya bağlı anıt | 0.9 | 408 | 38 | 22.0x3.0x18.1 | Lykos taş köprüsü |
| mokios | guneybati | anit | coğrafyaya bağlı anıt | 23.1 | 35972 | 354 | 75.7x7.3x98.1 | Mokios Açık Sarnıcı (çukur bostan) |
| peribleptos | guneybati | kilise | coğrafyaya bağlı anıt | 11.2 | 5962 | 291 | 28.7x9.5x29.2 | Peribleptos (Sulu) Manastırı |
| psamathia | guneybati | ev | coğrafyaya bağlı anıt | 12.3 | 2948 | 356 | 23.5x4.5x26.5 | Psamathia balıkçı köyü |
| studios | guneybati | kilise | coğrafyaya bağlı anıt | 22.2 | 7660 | 511 | 33.3x9.1x40.3 | Studios (Stoudios) Manastırı ve İoannes Prodromos Bazilikası (İmrahor) |
| halic_balik | halic | ayrinti | coğrafyaya bağlı anıt | 3.6 | 2652 | 123 | 42.0x3.2x16.0 | Balık pazarı |
| halic_ceneviz | halic | ev | coğrafyaya bağlı anıt | 5.0 | 1982 | 198 | 69.0x6.3x17.5 | Ceneviz'in eski mahallesi (terk edilmiş) |
| halic_eugenios | halic | anit | coğrafyaya bağlı anıt | 12.6 | 5992 | 439 | 66.0x18.4x87.0 | Eugenios Kulesi ve Zincir |
| halic_iskele | halic | liman | coğrafyaya bağlı anıt | 6.1 | 6202 | 188 | 128.0x15.7x56.0 | Ticaret iskeleleri, vinçler ve demirli gemi |
| halic_neorion | halic | liman | coğrafyaya bağlı anıt | 8.3 | 1924 | 99 | 68.0x6.2x95.0 | Neorion limanı (kısmen kumlanmış) |
| halic_pisa_amalfi | halic | ev | coğrafyaya bağlı anıt | 22.5 | 10568 | 756 | 105.8x15.5x32.6 | Pisa ve Amalfi mahalleleri |
| halic_venedik | halic | ev | coğrafyaya bağlı anıt | 27.8 | 12136 | 826 | 122.2x25.5x49.1 | Venedik mahallesi (bailo evi, San Marco, loca, ambarlar) |
| halic_yahudi | halic | ev | coğrafyaya bağlı anıt | 15.1 | 7992 | 541 | 58.0x9.3x41.7 | Yahudi iskelesi ve Vigla debbağ mahallesi |
| hipodrom | hipodrom | anit | coğrafyaya bağlı anıt | 56.5 | 19678 | 1854 | 103.2x19.2x215.6 | Hipodrom (At Meydanı) |
| augustaion | hipodrom_aug | anit | coğrafyaya bağlı anıt | 14.0 | 5828 | 328 | 32.8x24.1x45.0 | Augustaion ve Iustinianus Sütunu |
| aya_irini | hipodrom_aug | kilise | coğrafyaya bağlı anıt | 10.3 | 3150 | 253 | 21.5x18.9x58.8 | Aya İrini (Hagia Eirene) |
| milion | hipodrom_aug | anit | coğrafyaya bağlı anıt | 2.9 | 920 | 106 | 26.1x8.2x12.8 | Milion (kalıntı) |
| sergios | hipodrom_aug | kilise | coğrafyaya bağlı anıt | 6.4 | 2220 | 176 | 24.8x17.5x26.2 | Aya Sergios ve Bakkhos (Küçük Ayasofya) |
| buyuk_saray | hipodrom_saray | anit | coğrafyaya bağlı anıt | 42.7 | 17236 | 1101 | 61.3x8.6x77.4 | Büyük Saray harabeleri |
| nea | hipodrom_saray | kilise | coğrafyaya bağlı anıt | 10.4 | 3820 | 198 | 18.2x15.0x31.4 | Nea Ekklesia kalıntısı |
| zeuksippos | hipodrom_saray | anit | coğrafyaya bağlı anıt | 9.4 | 5300 | 313 | 27.5x8.6x42.1 | Zeuksippos hamamı harabesi |
| aspar | kemer | ayrinti | coğrafyaya bağlı anıt | 38.1 | 8248 | 192 | 93.0x7.6x56.5 | Aspar Açık Sarnıcı (bostan) |
| bozdogan | kemer | anit | coğrafyaya bağlı anıt | 37.5 | 15496 | 1298 | 5.9x18.6x512.8 | Bozdoğan (Valens) Su Kemeri |
| gul | kemer | kilise | coğrafyaya bağlı anıt | 15.8 | 6244 | 192 | 16.3x13.6x13.1 | Aya Theodosia (Gül) |
| havariyun | kemer | kilise | coğrafyaya bağlı anıt | 33.4 | 10282 | 414 | 51.4x13.5x33.1 | Havariyun (Kutsal Havariler) Kilisesi |
| kalenderhane | kemer | kilise | coğrafyaya bağlı anıt | 15.0 | 6256 | 195 | 18.2x14.9x14.6 | Kyriotissa (Kalenderhane) |
| lips | kemer | kilise | coğrafyaya bağlı anıt | 30.7 | 12232 | 318 | 14.8x13.1x19.6 | Lips Manastırı (Fenari İsa) |
| pantepoptes | kemer | kilise | coğrafyaya bağlı anıt | 16.0 | 6220 | 186 | 13.4x12.2x10.1 | Pantepoptes (Eski İmaret) |
| pantokrator | kemer | kilise | coğrafyaya bağlı anıt | 36.4 | 14586 | 488 | 38.7x14.0x50.9 | Pantokrator Manastırı (üç kilise) |
| polyeuktos | kemer | anit | coğrafyaya bağlı anıt | 11.9 | 3736 | 143 | 30.4x5.9x36.4 | Polyeuktos Harabesi |
| vefa | kemer | kilise | coğrafyaya bağlı anıt | 8.8 | 4084 | 156 | 11.7x11.2x8.6 | Vefa Kilisesi (Aziz Theodoros) |
| ayazma | kiliseler | kilise | coğrafyaya bağlı anıt | 7.6 | 1674 | 121 | 16.7x7.2x8.0 | Ayazma (kutsal pınar) |
| bazilika | kiliseler | kilise | coğrafyaya bağlı anıt | 5.2 | 4200 | 167 | 18.8x9.7x19.9 | Üç nefli bazilika (ahşap çatı) |
| harabe_kemer | kiliseler | anit | coğrafyaya bağlı anıt | 2.3 | 1592 | 92 | 12.2x6.5x7.4 | Tek ayakta kalmış kemer |
| harabe_mozaik | kiliseler | ayrinti | coğrafyaya bağlı anıt | 8.6 | 414 | 39 | 11.2x0.4x10.3 | Mozaik döşeme parçası |
| harabe_sarmasik | kiliseler | ayrinti | coğrafyaya bağlı anıt | 1.7 | 3084 | 69 | 10.0x5.6x6.0 | Sarmaşıklı duvar |
| harabe_sutun | kiliseler | anit | coğrafyaya bağlı anıt | 4.7 | 988 | 84 | 8.0x5.4x22.2 | Sütun sırası |
| harabe_tonoz | kiliseler | anit | coğrafyaya bağlı anıt | 3.2 | 1464 | 116 | 6.0x6.0x9.0 | Yıkık tonoz |
| ikona_nisi | kiliseler | ayrinti | coğrafyaya bağlı anıt | 1.7 | 302 | 29 | 2.8x3.1x2.2 | Yol kenarı ikona nişi (proskynetarion) |
| kilise_kucuk | kiliseler | kilise | coğrafyaya bağlı anıt | 7.3 | 3632 | 119 | 11.8x8.6x11.8 | Kapalı Yunan haçı küçük kilise (tek kubbe) |
| kilise_orta | kiliseler | kilise | coğrafyaya bağlı anıt | 8.3 | 5890 | 124 | 19.4x11.1x14.6 | Dört sütunlu orta kilise (narteks, üç apsis) |
| manastir | kiliseler | kilise | coğrafyaya bağlı anıt | 20.4 | 9938 | 452 | 35.9x8.8x37.6 | Manastır külliyesi |
| mezarlik | kiliseler | ayrinti | coğrafyaya bağlı anıt | 6.0 | 1606 | 98 | 12.5x6.1x11.7 | Mezarlık ve lahitler |
| munzevi_kulesi | kiliseler | kilise | coğrafyaya bağlı anıt | 3.3 | 2222 | 85 | 10.0x13.5x11.3 | Münzevi kulesi |
| nymphaion | kiliseler | anit | coğrafyaya bağlı anıt | 3.7 | 2060 | 100 | 14.5x4.6x11.7 | Çeşme / nymphaion kalıntısı |
| sapel | kiliseler | kilise | coğrafyaya bağlı anıt | 3.0 | 1664 | 89 | 9.8x5.9x8.3 | Şapel |
| blakhernai_kilise | kuzeybati_kilise | kilise | coğrafyaya bağlı anıt | 8.8 | 2820 | 136 | 17.5x4.7x15.9 | Blakhernai Meryem Kilisesi (harabe) ve Ayazması |
| khora | kuzeybati_kilise | kilise | coğrafyaya bağlı anıt | 29.5 | 12520 | 295 | 14.5x10.9x17.3 | Khora (Kariye) Manastırı |
| pammakaristos | kuzeybati_kilise | kilise | coğrafyaya bağlı anıt | 27.5 | 13352 | 290 | 12.6x11.6x16.6 | Pammakaristos (Tanrıanası) Manastırı |
| petra | kuzeybati_kilise | kilise | coğrafyaya bağlı anıt | 8.4 | 3492 | 127 | 13.5x8.7x19.5 | Petra (Aziz Yuhanna) Manastırı |
| kynegion | kuzeybati_saray | anit | coğrafyaya bağlı anıt | 17.0 | 2806 | 465 | 25.0x4.8x17.9 | Kynegion (harap arena) |
| tekfur | kuzeybati_saray | anit | coğrafyaya bağlı anıt | 52.2 | 6364 | 209 | 29.6x10.0x23.6 | Tekfur Sarayı (Porphyrogennetos) |
| aetios | kuzeybati_semt | ayrinti | coğrafyaya bağlı anıt | 94.5 | 72892 | 142 | 109.3x5.9x132.2 | Aetios Açık Sarnıcı (bostan) |
| ayvansaray_iskele | kuzeybati_semt | liman | coğrafyaya bağlı anıt | 5.3 | 2398 | 93 | 59.2x4.2x56.4 | Ayvansaray (Blakhernai) İskelesi |
| kaligaria | kuzeybati_semt | ev | coğrafyaya bağlı anıt | 10.1 | 2546 | 247 | 22.6x5.3x24.3 | Kaligaria (ayakkabıcı sokağı) |
| agsehpa | marmara | ayrinti | coğrafyaya bağlı anıt | 8.5 | 4332 | 107 | 18.4x3.2x10.0 | Ağ kurutma sehpaları |
| balikci | marmara | ev | coğrafyaya bağlı anıt | 9.2 | 2804 | 203 | 26.6x4.6x17.2 | Balıkçı barınakları (kamış kulübeler, ateş, kayıklar) |
| bukoleon | marmara | anit | coğrafyaya bağlı anıt | 40.8 | 9948 | 494 | 42.1x16.5x29.3 | Bukoleon Sarayı deniz cephesi |
| kayalar | marmara | ayrinti | coğrafyaya bağlı anıt | 9.7 | 2078 | 57 | 22.3x3.7x12.2 | Kıyı kayaları |
| kayikhane | marmara | ev | coğrafyaya bağlı anıt | 2.8 | 896 | 111 | 14.5x6.9x15.6 | Kayıkhane (taş-ahşap kayık sundurması) |
| kontoskalion | marmara | liman | coğrafyaya bağlı anıt | 9.8 | 3046 | 310 | 75.0x10.7x64.6 | Kontoskalion limanı (Kadırga): kapalı havuz, mendirek, kadırga tezgâhları |
| langa | marmara | bitki | coğrafyaya bağlı anıt | 11.0 | 9692 | 220 | 49.3x7.0x36.0 | Langa bostanları (dolmuş Eleutherios/Theodosius limanı) |
| sophia | marmara | liman | coğrafyaya bağlı anıt | 6.4 | 3900 | 135 | 32.2x5.8x23.0 | Sophia (Iulianos) limanı kalıntısı |
| diplokionion | ordugah | liman | coğrafyaya bağlı anıt | 4.7 | 4136 | 39 | 64.3x15.0x70.9 | Çifte Sütunlar donanma üssü (Diplokionion) |
| fici_kopru | ordugah | liman | coğrafyaya bağlı anıt | 4.1 | 35820 | 90 | 170.0x2.3x5.1 | Haliç fıçı köprüsü |
| mescit | ordugah | ordugah | coğrafyaya bağlı anıt | 1.5 | 546 | 19 | 18.1x6.2x10.2 | Mescit çadırı |
| otag | ordugah | ordugah | coğrafyaya bağlı anıt | 20.9 | 23572 | 109 | 52.4x12.0x52.1 | II. Mehmed'in otağı |
| pazar | ordugah | ordugah | coğrafyaya bağlı anıt | 5.2 | 3280 | 28 | 40.6x2.7x13.2 | Ordugâh pazarı |
| sahi_top | ordugah | ordugah | coğrafyaya bağlı anıt | 90.9 | 19336 | 43 | 28.8x6.5x29.0 | Şahi topu bataryası (Urban) |
| galata_sur | galata | sur | bağlama bağımlı | 5.2 | 1980 | 204 | 43.2x11.3x22.3 | Galata kara surları ve kapısı |
| altinkapi | guneybati | kapi | bağlama bağımlı | 5.1 | 2396 | 230 | 33.0x8.7x16.7 | Altın Kapı içindeki kale (1391 yıkıntısı) |
| halic_fener | halic | kapi | bağlama bağımlı | 4.1 | 1590 | 239 | 37.4x11.0x14.7 | Fener (Phanarion) kapısı |
| halic_petrion | halic | kapi | bağlama bağımlı | 4.4 | 1626 | 240 | 37.4x11.0x14.7 | Petrion kapısı (Haliç yakası) |
| halic_sur | halic | sur | bağlama bağımlı | 54.5 | 12614 | 755 | 160.0x12.5x59.3 | Haliç deniz suru ve kapıları |
| khalke | hipodrom_saray | kapi | bağlama bağımlı | 3.3 | 1136 | 108 | 37.8x11.3x18.0 | Khalke Kapısı kalıntısı |
| anemas | kuzeybati_saray | sur | bağlama bağımlı | 6.0 | 3850 | 185 | 22.9x13.3x16.4 | Anemas Zindanları ve Kuleleri |
| ahirkapi | marmara | kapi | bağlama bağımlı | 22.5 | 7002 | 263 | 58.0x13.6x12.3 | Ahırkapı çevresi: küçük deniz kapısı, çeşme, kıyı |
| mermerkule | marmara | kapi | bağlama bağımlı | 26.8 | 7964 | 437 | 69.3x16.0x76.3 | Mermer Kule (kara ve deniz surlarının birleştiği köşe) |
| msur | marmara | sur | bağlama bağımlı | 136.0 | 7782 | 239 | 87.0x12.2x7.6 | Marmara deniz surları (tipik koşu) |
| altin_kapi | surlar | kapi | bağlama bağımlı | 252.8 | 63312 | 531 | 90.0x17.8x38.6 | Altın Kapı (Chryseia Pyle) |
| kerkoporta | surlar | kapi | bağlama bağımlı | 187.5 | 47780 | 503 | 90.0x19.1x40.1 | Kerkoporta (küçük kapı) |
| kharisios | surlar | kapi | bağlama bağımlı | 302.3 | 67373 | 530 | 90.0x18.8x38.6 | Kharisios Kapısı (Edirnekapı) |
| ksylokerkos | surlar | kapi | bağlama bağımlı | 241.2 | 62263 | 509 | 90.0x18.8x38.6 | Ksylokerkos Kapısı (Belgrad) |
| mesoteikhion | surlar | sur | bağlama bağımlı | 361.1 | 81978 | 647 | 110.0x17.8x38.6 | Mesoteikhion (Lykos vadisi, alçalan kesim) |
| pege | surlar | kapi | bağlama bağımlı | 263.8 | 71247 | 562 | 90.0x18.8x38.6 | Pege Kapısı (Silivri) |
| pempton | surlar | kapi | bağlama bağımlı | 258.8 | 72181 | 567 | 90.0x19.1x38.3 | Pempton Kapısı (Sulukule) |
| rhegion | surlar | kapi | bağlama bağımlı | 268.6 | 66584 | 551 | 90.0x17.8x38.6 | Rhegion Kapısı (Mevlevihane) |
| romanos | surlar | kapi | bağlama bağımlı | 283.0 | 74922 | 585 | 90.0x19.1x38.6 | Aziz Romanos Kapısı (Topkapı) |
| sur | surlar | sur | bağlama bağımlı | 332.3 | 62194 | 493 | 90.0x19.2x38.6 | Theodosius kara surları (hat) |
| badem | bitki | kit | serpme (fırça) | 1.6 | 530 | 4 | 5.9x5.3x4.3 |  |
| cinar | bitki | kit | serpme (fırça) | 0.1 | 490 | 4 | 17.7x17.5x13.5 |  |
| defne | bitki | kit | serpme (fırça) | 1.9 | 520 | 4 | 3.5x4.5x3.6 |  |
| dut | bitki | kit | serpme (fırça) | 0.1 | 464 | 4 | 7.6x7.5x8.2 |  |
| erguvan | bitki | kit | serpme (fırça) | 1.8 | 560 | 4 | 6.0x6.1x7.0 |  |
| incir | bitki | kit | serpme (fırça) | 0.1 | 572 | 4 | 7.8x5.2x7.7 |  |
| kiraz | bitki | kit | serpme (fırça) | 1.8 | 530 | 4 | 6.3x6.6x5.1 |  |
| nar | bitki | kit | serpme (fırça) | 1.7 | 520 | 4 | 3.2x3.6x3.6 |  |
| servi | bitki | kit | serpme (fırça) | 0.1 | 258 | 4 | 2.5x12.2x2.5 |  |
| zeytin | bitki | kit | serpme (fırça) | 0.1 | 520 | 4 | 6.8x5.8x6.4 |  |
| bag | bitki_yama | kit | serpme (fırça) | 28.6 | 33448 | 7 | 24.0x0.3x24.0 |  |
| bahce | bitki_yama | kit | serpme (fırça) | 2.4 | 54417 | 34 | 30.0x0.0x30.0 |  |
| bahce_duvari | bitki_yama | kit | serpme (fırça) | 3.2 | 1682 | 17 | 12.0x0.9x1.0 |  |
| bostan | bitki_yama | kit | serpme (fırça) | 28.6 | 26493 | 6 | 20.0x0.0x20.0 |  |
| bugday | bitki_yama | kit | serpme (fırça) | 32.8 | 51554 | 4 | 30.0x0.0x30.0 |  |
| cayir | bitki_yama | kit | serpme (fırça) | 7.8 | 51960 | 5 | 24.0x0.0x24.0 |  |
| cit | bitki_yama | kit | serpme (fırça) | 1.5 | 792 | 4 | 10.0x1.2x0.2 |  |
| dere | bitki_yama | kit | serpme (fırça) | 2.0 | 6040 | 7 | 40.0x0.1x5.6 |  |
| kaya | bitki_yama | kit | serpme (fırça) | 0.7 | 428 | 4 | 10.0x0.0x10.0 |  |
| kopru | bitki_yama | kit | serpme (fırça) | 0.5 | 60 | 16 | 2.4x1.0x8.0 |  |
| kumsal | bitki_yama | kit | serpme (fırça) | 1.3 | 7664 | 4 | 30.0x0.0x10.0 |  |
| mezarlik | bitki_yama | kit | serpme (fırça) | 2.0 | 8967 | 57 | 24.0x0.0x24.0 |  |
| patika | bitki_yama | kit | serpme (fırça) | 0.7 | 742 | 4 | 40.0x0.0x1.2 |  |
| pinar | bitki_yama | kit | serpme (fırça) | 0.5 | 186 | 14 | 1.8x1.4x1.5 |  |
| sarmasik | bitki_yama | kit | serpme (fırça) | 1.0 | 2032 | 22 | 4.9x2.7x0.8 |  |
| sazlik | bitki_yama | kit | serpme (fırça) | 1.0 | 13291 | 4 | 16.0x0.0x16.0 |  |
| tas_yol | bitki_yama | kit | serpme (fırça) | 46.2 | 8018 | 4 | 40.0x0.0x4.0 |  |
| toprak_yol | bitki_yama | kit | serpme (fırça) | 0.4 | 742 | 4 | 40.0x0.0x3.5 |  |
