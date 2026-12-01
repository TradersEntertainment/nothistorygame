# G26b rapor — Mekânlar: G26'nın görsel kusurları, iç mekânlar tek üslupta (sur kiti bu turda yok: G26c)

Dal `wip/mekan26b` (taban `wip/ist2-birlesik` a7060bb9; `wip/mekan26` 7a42905b ve `wip/gmekan-paket` ba14d74d birleştirildi).
Kareler `kare/`, test çıktıları `testler/`, ölçü tablosu `olcum.md`, durum `durum.md`. Araçlar `tests/_mekan26b/`:

- `kare.tscn` (G26 `kare.gd` üstüne): bölümün gerçek akışında (`pace=1`, yükleme bitince dünya durur) aynı noktadan TAM BOY kare;
  `bebek=` ile ölçek cetveli (çıplak `Person`, tepe ≈ 1,78 m), `sis=` ile Büro sis evresi sabit, `anit=` ile şehir anıtı,
  `bul=` ile bir noktanın çevresindeki ağların ya da bir ışının çarptığı gövdenin yolu (kusurun kaynağını bulmak için);
- `kareler.sh` + `bakislar.tsv`: bütün kanıt kareleri tek komutla (bakışlar gözle yeniden kuruldu: "yaklaşık aynı açı", DÜZELTME 32);
- `kiyas.py`: G26 sonra ↔ G26b sonra yan yana (`kare/kiyas/`);
- `olcum_tablo.py`, `sonda.tscn` (yüzey sondası: masa üstü, kızak yatağı, köprü güvertesi), `anit_olc.tscn` (anıtların çıkan ölçüsü);
- `testler.sh` (tam / mekan / yukleme / denetim).

Kural özeti: her model katalogdaki gerçek ölçüsüyle (`GModel.gercek_hedef`; DÜZELTME 4), istisnalar DÜZELTME 33'teki tabloya göre
(toplar, oynanışa bağlı eşya, Night.tent yarıçapı, Zemin.Ortu, arşiv raf yuvası oyun ölçüsünde; şehir anıtları yuva ölçüsünde).
Her yerleşimin karesi göz hizasından ve tepeden alındı, şu sorularla tek tek bakıldı: ölçek (bebeğe göre), kara boşluk, iki üslup,
kutu, havada/iç içe, tarih, renk, özdeş kopya, boş sahne, öncekinden kötü mü. Sonuç 1. bölümün "kare / öz denetim" sütununda.

## 1. Denetim listesi (G26 görsel denetimi → sonuç → kare)

Kareler `kare/<bölge>/g26b_<bölüm>_<ad>.jpg` (göz hizası 1,6–1,7 m; "tepe/ust" adlıları yukarıdan), yan yana kıyas `kare/kiyas/kiyas_<bölüm>_<ad>.jpg`.
"Öz denetim" sütunu: ölçek · kara boşluk · iki üslup · kutu · havada/iç içe · tarih · renk · özdeş kopya · boş sahne · öncekinden kötü mü
(yalnız bulunan kusur yazılır; "temiz" = on sorunun hiçbiri yok).

### Ordugâh (Bölüm 9; CampDay 6, 7, 9, 10, 10b, 10z, 11, 13, 16, 24o, 25, 43o)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| otağ: büyütülmüş süs çadırı, pagoda çatı, kara kapı | DÜZELDİ: yuvarlak `otag3` gerçek ölçüde (çap 14 m; kapı perdeli, iki direkli saçak) + prosedürel yaldızlı alem (≈0,8 m, `GModel.ust` ile tepede); çarpışma r 7,05, Bölüm 25 halkaları ve kapı z aynı | `ordugah/g26b_9_otag`, `_otagyakin`, `_otagust` | model boyu +%23 (11,6 m; kapı ≈3 m): sahibin onayladığı üretim, "yeniden üret" satırında |
| sancaklar: altı özdeş dev flama | DÜZELDİ: yol sırası `sancak2` kırmızı / `tug2` / `sancak2` yeşil (doku kırmızısı boyandı) / boş; direk 4 m, tuğ 3 m | `ordugah/g26b_9_yol`, `_tepe` | temiz |
| kayalar et/pembe, yanında sarı parça | DÜZELDİ: `Zemin.Ortu` `m_tas1` → `tas_grubu_gri`; turuncu `m_kutuk` türü çıktı | `ordugah/g26b_9_meydan` | temiz |
| asker çadırları: sırık demeti | DÜZELDİ: `asker_cadiri2` beş kancada (Night.tent, Scenery.CAMP_MODEL, v2 `GM_TEK`, `GM_CADIR`, CampDay çadırları), iki bez tonu, çeşit çarpanı [0,85; 1,15] | `ordugah/g26b_9_tepe`, `_meydan` | temiz |
| meydan: diz boyu minyatür çadır | DÜZELDİ: kaynak eski dünyanın (`SiegeField`) ordugâhı; çadır bölümün düz alanına düşüyor, zeminin altında kalıp yalnız tepesi görünüyordu. `Scenery.camp` bölümün keep alanına çadır kurmaz (rng sırası aynı); koni/subay çadırının çeşit çarpanı da [0,85; 1,15] (1,5–3 örnek ölçeği 0,67'ye iniyordu) | `ordugah/g26b_9_meydan`, `_tepe` | temiz |
| meydan: turuncu topaklar, kutu tezgâh ve fıçı | DÜZELDİ: turuncu odun yığını (`ordugah_odun_yigini`) soldu (doygunluk 0,35, odun tonu); mutfak ve pazar tezgâhı `ordugah_tezgah`; `Scenery.camp_clutter` kutuları (ot, sandık, araba, cephane sandığı, kazan) `saman_yigini2`/`sandik`/`kagni2`/`kazan` | `ordugah/g26b_9_meydan`, `_mutfak` | pazar tente direkleri ve tenteler ilkel (ince donatı, kutu sayılmadı) |
| mutfak: tezgâh, yalak, sandık, çit kutu | KISMEN: tezgâh modelli; yalak ve çit ilkel kaldı (kalın kutu değil, çit çubuk) | `ordugah/g26b_9_mutfak` | "hâlâ kötü"de |
| okçu: bulanık çadır dokusu, yastık hedef, neon saman | DÜZELDİ: `esya_nisan_hedefi` (×1,6), `saman_yigini2` kuru ot sarısına çekili (`Scenery.SAMAN_TON`); yakın çadır dokusu G26'nınki (mip açık) | `ordugah/g26b_9_okcu` | temiz |
| miğferli Avrupalı asker | DÜZELDİ: `CAMP_PEOPLE` helm → börk | `ordugah/g26b_9_mutfak` (GDERI=0 ve 1) | temiz |
| arabalar kutu, tekerlek sekizgen | DÜZELDİ: ordugâh yerleşiminde (`Dressing` "camp" ve `camp_clutter`) `kagni2` (×0,85: 2,1 × 1,1 × 3,8 m) | `ordugah/g26b_9_meydan`, `_tepe` | temiz |
| topçu: insan boyunda şömine | DÜZELDİ: `urban_firin` (6 m) ocak batıda (FURNACE_C), `urban_kalip` dökümhane ortasında; Urban, örs, hatıra gülle, aşınma maskesi birlikte taşındı | `ordugah/g26b_9_topcu`, `_topcu2` | firin uzun kenarı +%51 (körük dahil): "yeniden üret"te |
| topçu: büyük top kutu/silindir | DÜZELDİ: `esya_bombard_namlu` (7,2 m, ekseni 1,3 m) + `esya_bombard_kizak` ×5 (5 × 2,9 m; tam koşu 1'de ×6 kızak 10b'de Urban'ı saklıyordu: VISAUDIT, küçültüldü); "Crack" ve falya namlu yüzeyinde (`yuzey_y`) | `ordugah/g26b_9_topcu` | temiz |
| gülleler köşeli | DÜZELDİ: `gulle_yigini2` | `ordugah/g26b_9_mutfak` | temiz |
| tepe: sekiz özdeş sancak | DÜZELDİ (yukarıdaki yol sırası) | `ordugah/g26b_9_tepe` | temiz |
| birlik karesi "muaf" sürüm | DEĞİŞMEDİ (G25b/G27 kadro işi; bu görevin dosyalarında değil) | — | — |

### Otağ içi (Bölüm 12; 10a/13 otağ sahnesi)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| fener zincirsiz, tavana yapışık | DÜZELDİ: alt ucu 2,5 m, zincir koniye | `ic/g26b_12_giris`, `_yan` | temiz |
| ibrik 60–70 cm havada; leğen yeniçerinin içinde | DÜZELDİ: ibrik 0,3 m sofranın üstünde (`yuzey_y`); leğen nöbetçinin dışına | `ic/g26b_12_sag` | temiz |
| Avrupa kanepeleri | DÜZELDİ: `sedir2` ×4 | `ic/g26b_12_yan`, `_sag` | temiz |
| harita masası dikenli dağlar | DÜZELDİ: `harita_masasi2` | `ic/g26b_12_yan` | temiz |
| beyaz figür tahtla iç içe | DÜZELDİ: taht 0,4 m geri (z −1,25) | `ic/g26b_12_taht` | temiz |
| iki üslup (düz duvar/halı/sarı direk) | DÜZELDİ: kumaş halka duvar (`otag_kumas`), desenli koni tavan (`otag_tavan`), ahşap döşeme, kilim halılar (`otag_ici_hali2` 0,2 m kalın: dörtgen + `kilim`, DÜZELTME 18), ahşap direkler | `ic/g26b_12_giris`, `_ust` | temiz |
| `sonra_12_ust` tavana bakıyor | yeniden çekildi | `ic/g26b_12_ust` | — |

### Bizans arşivi (10a)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| rulolar insan başı kadar | DÜZELDİ: `rulo_rafi2` (2,2 m; yuva başına 2 × 2) | `ic/g26b_10a_sol`, `_giris` | temiz |
| belge panosu rafın içinden | DÜZELDİ: rafsız duvar aralığında (FORM_AT x −8,8) | `ic/g26b_10a_pano` | temiz |
| masa ve üç renkli raf kutu | DÜZELDİ: masa `ordugah_tezgah`, oynanış rafları ahşap dokulu (renk bandı oyun işareti olarak kaldı) | `ic/g26b_10a_giris` | temiz |
| raflar alçak | DÜZELDİ: 2,2 m | `ic/g26b_10a_sol` | temiz |
| şamdan/mum dev, avize alçak | DÜZELDİ: şamdan 1,5 m, kandil 0,8 m zincirli (alt ucu 2,8 m) | `ic/g26b_10a_giris`, `_tepe` | temiz |
| (yeni) duvar/zemin düz renk | DÜZELDİ: `arsiv_duvar`, `arsiv_zemin`, ahşap tavan ve kirişler | `ic/g26b_10a_*` | tavan 90° döndürülmüş boyla arka duvarın üstünü açık bırakıyordu → düzeltildi, kare yeniden çekildi |

### Tünel (21o)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| 80 cm parlayan taş blok aplik | DÜZELDİ: `duvar_kandili2` gerçek (0,25 m, 1,375 m'de), ışık mumun ucunda | `ic/g26b_21o_kandil`, `_ileri` | temiz |
| turuncu şekilsiz topak, kutu kalaslar | DÜZELDİ: `lagim_toprak_yigini` çıktı; tünel moloz desenli, tavan kalası ahşap dokulu | `ic/g26b_21o_giris` | temiz |

### Kış ve dökümhane (34o)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| pembe mercan, aynı, güdük ağaçlar | DÜZELDİ: `kis_agaci_1..3` gerçek boy (6–8 m, çarpan boya göre 0,9–1,1); `kis_agaci_3` yalnız uzakta (katalog koşulu) | `ic/g26b_34o_agac`, `_agac2`, `_tepe` | temiz |
| iki özdeş minyatür şömine | DÜZELDİ: bir `urban_firin` + bir `urban_kalip` | `ic/g26b_34o_ocak` | temiz |
| uzakta bej silindir ve kutular | DEĞİŞMEDİ (Edirne avlusunun uzak dolgusu; model yok) | `ic/g26b_34o_tepe` | "hâlâ kötü"de |

### 1977 koridoru ve bodrum (1, 3, 8)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| duvarlar somon | SINANDI: sabit sis evresinde (0,5) GMODEL=0 ve 1 aynı şeftali → çekim (40 sn'lik mor↔camgöbeği sis döngüsü) farkı, renk değişikliği değil. Koridor duvarı yine de `buro_duvar_1977` (lambri petrol yeşili, üstü krem; KARARLARIM 7) | `ic/g26b_3_koridor` (sis 0,5), `ic/s0_3_*`/`s1_3_*` | temiz |
| bekleme koltuğu çift taraflı, gömük | DÜZELDİ: `bekleme_banki_1977` tek taraflı, duvar önünde, kapı açılma alanı dışında | `ic/g26b_3_bank` | temiz |
| tavanda çift armatür | DEĞİŞMEDİ | `ic/g26b_3_koridor2` | "hâlâ kötü"de |
| alet panosu "E=mc²"yi örtüyor | DÜZELDİ: pano 1,33 m | `ic/g26b_1_pano` | temiz |
| çay ocağı ve dükkân kutu | DÜZELDİ: `semaver_1977` tezgâhta, 2 `tahta_sandalye_1977`; dükkân rafları `dukkan_rafi_1977` sırt sırta | `ic/g26b_3_cay2`, `ic/g26b_8_dukkan`, `_dukkan2` | temiz |

### 1977 sokağı (5, 8)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| yeni lamba eskisinin önünde, eski direk duruyor | DÜZELDİ: tek lamba, eskisinin yerinde | `ic/g26b_5_sokak` | temiz |
| Viktorya gaz feneri; elektrik direği 1 m kalın | DÜZELDİ: pakette model yok (reddedildi) → prosedürel `Street2026.sokak_lambasi` (6,5 m çelik, kavisli kol, LED başlık) ve `elektrik_diregi` (8,5 m ahşap, travers, izolatör) | `ic/g26b_5_sokak`, `_sag` | temiz |
| Bölüm 5 minibüsü kutu | DÜZELDİ: `HardwareStore.build_van` (8'deki model) | `ic/g26b_5_araba` | temiz |
| "ZAMAN BÜROSU" yazısı camın içinde | DÜZELDİ: gövde panelinde (y 0,84 / 0,64) | `ic/g26b_8_minibus2` | temiz |
| `sonra_5_sag` karanlık | yeniden çekildi | `ic/g26b_5_sag` | — |

### Anıtlar (v2 şehri)
| madde | sonuç | kare | öz denetim |
|---|---|---|---|
| Tekfur: Rönesans palazzo, turuncu, kuleye giriyor, avlu duvarı diz boyu | DÜZELDİ: bileşik (KARARLARIM 10): `tekfur3` gövde (18 m), kuleden ve surdan ayrık; avlu duvarı, sur kesiti, kuleler eski kurucudan (`IstKbSaray.govdesiz`) | `anit/*tekfur*` | — |
| Bukoleon Rönesans palazzosu | DÜZELDİ: `bukoleon2b` (deniz cephesi −z) | `anit/*bukoleon*` | sura göre hafif açılı: "hâlâ kötü"de |
| Bukoleon yanında balkabağı kubbeli kilise, sura giriyor | KISMEN: o kilise Küçük Ayasofya (`sergios`); kubbesi tarihe uygun (KARARLARIM 9), rengi soldu (doygunluk 0,4); köşe ve yamukluk düzelmedi | `anit/*sergios*` | "hâlâ kötü"de |
| Ayasofya ve Aya İrini turuncu; Ayasofya küçük | DÜZELDİ: `ayasofya2` (82 m, minaresiz, kurşun gri kubbe), `aya_irini3` (boy 32,7 m) | `anit/*ayasofya*`, `*aya_irini*` | `aya_irini3` kısa kenarı +%94: "yeniden üret"te |
| aradaki küçük kubbeli yapı | prosedürel kaldı (modeli yok) | — | — |
| Köprü: kuru meydan, su silinmiş | DÜZELDİ (su geri geldi): `tas_kopru2` güvertesi kambur (ortada 2,1, uçta 1,0 m), 1,6 m'lik düz güverteye oturmuyor → köprü eski kurucuda, su şeridi ve rampalar yerinde | `anit/*kopru*` | model "yeniden üret"te |
| Sütun minareye dönmüş | DÜZELDİ: Çemberlitaş `anit_sutun` (mor somaki, tunç kuşaklı; yakın plan verilmedi); `arkadius` bugünkü hâlinde | `anit/*konstantin*` | Arkadios için model isteği |
| Polyeuktos tebeşir beyazı, yola taşıyor | DÜZELDİ: `polyeuktos3` parsele sığar (ayak 34 × 40) | `anit/*polyeuktos*` | temiz |

### Sur pilotu
Bu turda yok (KARARLARIM 1, G26c). Pilot `GMODEL_SUR` arkasında kapalı: `IstSurlar.gm_sur_bayrak()` yalnız `GMODEL_SUR=1`/`--gmodel_sur=1`
ile açık; sur dosyalarına dokunulmadı; varsayılan koşuda sur bölümünün `M26DOKUM`'unda `gm:sur_*` yok (`testler/denetim_kosu1/`).

## 2. Eşleme ve ölçü tablosu

Tam tablo (49 model; katalog gerçek ölçüsü, model kutusu, ölçekli kutu, eksen sapması, ön yön): `olcum.md`. Aşağıda yerleşim başına kural.
"Gerçek" = `GModel.gercek_hedef` (katalog `gercek[ref]` / kutu); "oyun" = oyunun bugünkü ölçüsü (DÜZELTME 33 istisna tablosu); "yuva" = şehir anıtının parseli.

| model | nerede (dosya) | kural | çıkan ölçü (m) | not |
|---|---|---|---|---|
| `otag3` | CampDay otağı, v2 otağı (`camp_day.gd`, `ordugah_cadir.gd` ×0,93, `ordugah_otag.gd`) | gerçek (uzun 14) | 13,5 × 11,6 × 14 | boy +%23; çarpışma r 7,05 / v2 6,6; alem ≈0,8 m tepede |
| `sancak2`, `tug2` | yol, otağ kapısı, Scenery (`camp_day.gd`, `scenery.gd`) | gerçek | 4,0 / 3,0 boy | yeşil sancak: doku kırmızısı `kirmizi=2f6a3a` |
| `asker_cadiri2` | Night.tent r ≤ 2,15, Scenery yuvarlak, v2 `can` (`night.gd`, `scenery.gd`, `ordugah_cadir.gd`, `ordugah_oba.gd`) | gerçek, çeşit [0,85; 1,15] | 4,0 uzun, 2,7 boy | iki bez tonu |
| `cadir_koni` | Night.tent r > 2,15 (`night.gd`), Scenery sivri | oyun (Night.tent yarıçapı) | ayak r·2,16 | Scenery çeşidi [0,85; 1,15] |
| `tas_grubu_gri` | Zemin.Ortu `m_tas1` (`zemin.gd`) | oyun (örtü) | boy 0,3 | |
| `saman_yigini2` | Dressing.hay, okçu meydanı, camp_clutter | gerçek ×1,1–1,15 | ≈1,3 çap, 0,5 boy | ton kuru ot sarısı |
| `ordugah_odun_yigini` (G26) | Dressing.firewood | G26 sığdırması | 1,15 × 0,75 | doygunluk 0,35 |
| `ordugah_tezgah` | mutfak, pazar ×5, arşiv masası (`camp_day.gd`, `chapter10a.gd`) | gerçek ×1,2 | 2,4 × 0,9 × 1,05 | üstü 0,9: mallar ve Kadri'nin tahtası yerinde |
| `kagni2` | Dressing.cart ("camp"), camp_clutter | gerçek ×0,85 | 2,1 × 1,1 × 3,8 | |
| `sandik`, `kazan` (onaylı eski katalog) | camp_clutter | ayak | 0,8 × 0,75; 1,1 × 0,65; 1,4 × 1,0 | sandık doygunluğu 0,3 |
| `ordugah_at_kazigi2` | Dressing.picket ("camp") | gerçek | 1,3 boy | |
| `esya_nisan_hedefi` | okçu meydanı | gerçek ×1,6 | 2,1 boy | hedef halkası oynanış boyunda |
| `esya_bombard_namlu` + `_kizak` | büyük top (`camp_day.gd`) | oyun (top) | namlu 7,2 (ekseni 1,3); kızak ×5: 5,0 × 1,5 × 2,9 | |
| `gulle_yigini2` | topçu | oyun | boy 1,3 | |
| `urban_firin`, `urban_kalip` | ordugâh dökümhanesi, Edirne (`camp_day.gd`, `edirne_yard.gd`) | gerçek | 6,0 boy (uzun 7,5); kalıp 5,0 uzun | çarpışma 3,4 × 3 × 6,6 ve 4,4 × 3 × 4,6 |
| `kis_agaci_1..3` | Edirne avlusu (`edirne_yard.gd`) | gerçek ×0,9–1,1 | 6–8 boy | 3 yalnız uzakta |
| `sedir2`, `harita_masasi2` | otağ içi (`otag_hall.gd`) | gerçek | 2,0 uzun; 1,4 × 0,4 | |
| `rulo_rafi2` | arşiv (`chapter10a.gd`) | oyun (raf yuvası) yuva başına 2 × 2 | 2,2 boy | |
| `duvar_kandili2` | 21o (`chapter21o.gd`) | gerçek | 0,25 boy | 1,375 m'de |
| `bekleme_banki_1977`, `semaver_1977`, `tahta_sandalye_1977` | Büro (`bureau.gd`) | gerçek | 1,8 uzun; 0,5; 0,85 | |
| `dukkan_rafi_1977` | hırdavatçı (`hardware_store.gd`) | gerçek | 2,0 boy | |
| `ayasofya2`, `aya_irini3`, `bukoleon2b`, `polyeuktos3`, `anit_sutun`, `tekfur3` | v2 şehri (`gmodel_esleme.gd`, `sehir.gd`) | yuva | `anit_olc` çıktısı `olcum.md` sonunda | |
| dokular (8) | `MekanDoku` (`mekan_doku.gd`) | karo m: kilim 2, ahşap 1,5, arşiv 2, Büro karo 1, otağ kumaşı 6 | | mip'li, kayıplı 0,9 |

Kullanılmayanlar: `otag2` (KARARLARIM 2), `otag_ici_hali2` (0,2 m kalın → dörtgen + `kilim`), `tas_kopru2` (güverte uymuyor),
`biz_kilise_kubbeli` (zorunlu değil; yerine geçeceği genel kilise yok), `edirne_saray_kapisi2` (G26'da yerine geçtiği bir yerleşim ve
denetimde bir madde yok; Edirne sarayının kapısı `edirne_palace.gd`'de, izinli dosyalar dışında), sur kiti (G26c).

<!-- BOLUM3 -->

## 5. Hâlâ kötü olanlar

- **Ordugâh mutfağı:** yalak ve çit ilkel (çubuk ve ince kutu); pazar tenteleri ve direkleri ilkel (ince donatı). Model yok.
- **Ordugâh odun yığını** (`ordugah_odun_yigini`, G26): soldurulmuş hâliyle de turuncumsu; yakın planda sırıtıyor (`ordugah/g26b_9_otagyakin` sağ alt).
- **Otağ (`otag3`):** boyu katalogdan %23 uzun (11,6 m), kapı ≈3 m; sahibin onayladığı ikinci üretim, yerinde bırakıldı.
- **Urban ocağı (`urban_firin`):** uzun kenarı körükle birlikte 7,5 m (gerçek 5 m'ye göre +%51); çarpışma modelin gövdesine göre.
- **Köprü:** `tas_kopru2` kullanılamadı (kambur güverte). Eski köprü ve su şeridi yerinde ama şerit kısa, kuru meydanın ortasında (`anit/yakin_kopru_tepe`).
- **Tekfur:** gövde modelli, avlunun dış duvarı eski kurucunun düz, dokusuz yüksek duvarı (`anit/yakin_tekfur_goz`).
- **Bukoleon** sura göre hafif açılı; **Küçük Ayasofya** (sergios) köşesi sura yakın ve yamuk (KARARLARIM 9'un "köşe/yamukluk" kısmı yapılmadı).
- **Aya İrini (`aya_irini3`):** kısa kenarı katalogdan %94 geniş; parselde sığıyor ama kütlesi iri.
- **Ayasofya ile Aya İrini arasındaki küçük kubbeli yapı** prosedürel (modeli yok).
- **34o:** uzaktaki bej silindir ve kutu yapılar (Edirne avlusunun uzak dolgusu) değişmedi.
- **Büro:** koridor tavanında çift armatür değişmedi; "somon" bir sis/çekim farkı (koridorun sıcak sis evresinde lambri yine kahveye kayıyor).
- **Arkadios sütunu** bugünkü hâlinde (KARARLARIM 9; model isteği 6'da).
- **v2 kara surları ve Boğaz'daki büyük toplar** (`land_walls.gd` "Carriage"/"Pivot", `edirne_yard.gd` "Shahi") G-modele çevrilmedi: CannonCrew/G28 düğümleri; bu turda dokunulmadı.
- **İzinli liste dışında dokunulan iki dosya:** `scripts/world/ist/kuzeybati_saray.gd` (yalnız `govdesiz` bayrağı: Tekfur bileşiği, KARARLARIM 10)
  ve `scripts/chapter5.gd`'de minibüsün yanında sokak lambası satırı (DÜZELTME 22: eski direğin yerine tek lamba). `siege_field.gd`'ye
  yapılan değişiklik izinli olmadığı için geri alındı; aynı süzgeç `scenery.gd`'de.

## 6. Yeniden üret / model iste

- `otag3` — boy 11,6 m (+%23), kapı ≈3 m — "Ottoman imperial round tent (otağ), 14 m diameter, cylindrical wall 4 m, conical roof to 9.5 m, door opening 2.5 × 1.6 m with closed embroidered curtain, two-pole porch; no finial (added in code)"
- `urban_firin` — uzun kenar 7,5 m (+%51), körükler gövdeden taşıyor — "15th-century bronze casting furnace, brick, 6 m tall, footprint 5 × 5 m INCLUDING bellows; bellows tucked against the body; furnace mouth facing +x"
- `tas_kopru2` — güverte kambur (ortada 2,1, uçlarda 1,0 m), oyundaki 1,6 m düz güverteye oturmuyor — "Byzantine stone footbridge over a 6 m canal, single round arch 3 m high, FLAT walkway deck exactly 1.6 m above ground along its whole 8 m length, low parapets, no ramps (ramps are separate)"
- `aya_irini3` — kısa kenar 62 m (+%94) — "Hagia Irene, Byzantine basilica, 100 × 32 m footprint, 35 m dome height, lead-grey domes, brick and stone bands, no minarets"
- `bukoleon2b` — boy +%21, deniz cephesi sura göre açılı oturuyor — "Boukoleon palace sea facade as a straight 60 m wall segment, 15 m tall, three-arched loggia windows, built to sit flush on a sea wall (back face flat)"
- `ordugah_odun_yigini` — doku turuncu (soldurulsa da) — "stack of split firewood logs, 1.1 × 0.9 m, 0.7 m high, natural grey-brown seasoned oak, no orange"
- `arkadius` (model iste) — minareye benziyor — "Column of Arcadius, Constantinople, 50 m marble column with spiral relief band winding to the top, square pedestal, no balcony, no minaret cap"
- `biz_kilise_kubbeli` yerine Küçük Ayasofya köşesi için (model iste) — sergios'un sura giren köşesi — "Little Hagia Sophia (Sts Sergius and Bacchus), octagonal domed church, 30 × 30 m, pumpkin dome, compact rectangular outer walls (no protruding corner)"
- `sokak_lambasi_1977`, `elektrik_diregi_1977`, `beton_direk_2026` — iki üretimde ince gövde arka plan rengiyle beyaz dokulandı; bu turda prosedürel — yeniden üretim gerekmiyor (prosedürel kalabilir); istenirse: "1970s Istanbul street lamp, 6.5 m steel pole, curved arm, sodium lamp head; dark grey painted; texture covers the whole pole"
- `kis_agaci_3` — dallar tümüyle beyaz (katalog notu); yalnız uzakta kullanıldı — "bare winter deciduous tree, 8 m, dark wet bark, only thin snow on upper sides of branches"
- `anit_sutun` — üst tamburlar soluk (katalog notu); yakın plan verilmedi — "Column of Constantine (Çemberlitaş), purple porphyry drums with bronze bands, 25 m, uniform porphyry texture to the top"


