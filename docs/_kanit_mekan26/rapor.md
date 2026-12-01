# G26 rapor — Surlar ve mekânlar yeni modellerle

Dal `wip/mekan26` (taban `wip/ist2-birlesik` = 023dfbc4; `wip/gsur-paket` 5ec9d207 birleştirildi). Kareler `kare/`, test
çıktıları `testler/`, ölçüm tablosu `olcum.md`. Araçlar `tests/_mekan26/`: `olc.tscn` (ölçüm, dört yan), `kare.tscn`
(bölümün gerçek akışında aynı noktadan önce/sonra tam boy kare + üçgen dökümü), `testler.sh` (tam / mekan / yukleme),
`olc_tablo.py`. "Önce" kareleri aynı araçla `GMODEL=0` (bayrak kapalı = bugünkü kurucu, aynı kod yolu) alındı.

## 1. Hedef tablosu

| Hedef | Durum | Not |
|---|---|---|
| Faz 0 ölçüm turu (DÜZELTME 1) | TAMAM | 165 model ölçüldü (10 kategori + DÜZELTME 2'deki 19 seri + gsur-paket 11); ön yüz dört yan karesinden; tablo `olcum.md` |
| GModel kabuk seçeneği (KARAR 7) | TAMAM | `hedef.kabuk`: lod 0 görünüş (dış hat + gölge), çarpışmasız, `no_walk`; `koy()` bayrak + `var_mi` denetimli (GMODEL=0 → bugünkü kurucu); `coklu()` MultiMesh (64 m hücre, pişmiş ağa LOD); `pismis_ag()`; `esne` (yalnız x, ±%15) |
| World1453.bake istisnası (KARAR 7) | TAMAM | `gmodel` metalı kök pişmez, yakın sürüme kopyalanır |
| GorselDil `kat` (KARAR 8) | TAMAM | `gmodel_kat` metası (kök ya da MultiMesh) kategori ad sezgisinden önce; gece payı önbellek anahtarında |
| GorselDil v2 dışı (KARAR 8) | KISMEN | `GModel.birlik()` hazır (`hedef.gd`). Kareyle sınandı: v2 dışı sahnede yalnız modele uygulanınca model çevresinden koyu kalıyor (`kare/birlik/`: krem çadırlar kahverengi). Bu yüzden v2 dışında kapalı bırakıldı; v2 içinde GorselDil kendisi uygular. Karar sahibine: bkz. §5 |
| B · Ordugâh (CampDay, Night.tent, Scenery.camp, Dressing, v2 obası) | TAMAM | ayrıntı §2; uzak katman bugünkü siluet (KARAR 9) |
| B · Zemin örtüsü | TAMAM | 13 tür, `Zemin.Ortu`'da ayrı rastgele dizi, yol maskesinde yok, çarpışmasız (KARAR 10) |
| C · Otağ içi | TAMAM | taht, fenerler, rahle, tuğ, 2 sedir, mangal, sandık, kılıç askısı, ibrik-leğen, harita sehpası, sofra |
| C · Büro | KISMEN | su sebili, saksı, 3 bekleme sırası, semaver, arşiv odasında 4 raf. Etkileşimli/hareketli eşya (çekmece, daktilo, saatler, pnömatik tüp, sıra makinesi) KARAR 11 gereği prosedürel |
| C · Edirne döküm yeri | TAMAM | 2 ocak, 2 körük, 3 kömür yığını, karlı ağaçlar; Urban'ın ordugâh ocağı da aynı model |
| C · Edirne sarayı (1444) | YAPILMADI | `edirne_saray_kapisi` çatısı karlı (dört yan karesi; KARAR 12) — konmadı |
| C · Arşiv (10a) | TAMAM | 14 tomar rafı, 2 şamdan (havada duran duvar mumlarının yerine), 2 tavan kandili, 2 ikona, kürsü, yazı masası, mühür presi, belge sandığı, kodeks yığını, 2 tomar sepeti, harita masası |
| C · Lağım (21o) | KISMEN | kandil nişleri, destek çerçeveleri, giriş eşyası; tünel kabuğu prosedürel (model içten görünüşe uygun değil); karşı lağım (21) YAPILMADI |
| C · İstanbul 2026 | KISMEN | sokak (5): otomobil, konteyner, elektrik direği, 2 lamba, motosiklet, kedi evi; hırdavatçı minibüsü (8); garaj alet panosu (1). Bölüm 5'in kendi minibüsü `chapter5.gd`'de (izinli dosya değil): kutu kaldı |
| A · Sur kiti | KISMEN (pilot) | Mesoteikhion pilotu (KARAR 1) yazıldı, bayraklı (`GMODEL_SUR=1`), varsayılan KAPALI: kareler kabul düzeyinde değil (§5) |
| A · G24 anıtları (KARAR 3) | TAMAM | bukoleon2, tekfur2, kopru2, polyeuktos2, aya_irini2 eşlendi (`kare/anit/`) |
| Deniz/Blakherna/Galata surları | KAPSAM DIŞI | KARAR 5; "model iste" §6 |
| D · Testler | bkz. §3 | |

## 2. Eşleme tablosu (kullanılan modeller)

Tam liste (kullanılmayanlar ve gerekçeleri dahil): `olcum.md`. Kareler önce/sonra çift olarak `kare/<bölge>/once_*` ve
`sonra_*` (aynı göz noktası, aynı araç).

| model | yer | kare (`kare/`) | karar |
|---|---|---|---|
| `cadir_can` | Night.tent (bütün bölümler), Scenery.camp yuvarlak, v2 "can" | ordugah/sonra_9_meydan, sonra_9_tepe | kabul |
| `cadir_koni` | Scenery.camp sivri, v2 "koni" | ordugah/sonra_9_tepe | kabul |
| `cadir_subay` | Scenery.camp sırtlı | ordugah/sonra_9_tepe | kabul |
| `ordugah_cadir_azap` | v2 "catma" | — | kabul |
| `ordugah_cadir_buyuk` | Scenery.camp köşk, v2 buyuk/pasa | ordugah/sonra_9_tepe | kabul |
| `otag` | CampDay otağı (9, 10, 11, 25), v2 otağ | ordugah/sonra_9_otag | kabul |
| `ordugah_tug` | otağ kapısı, otağ içi taht yanı, Scenery.camp | ordugah/sonra_9_otag | kabul |
| `sancak` | otağ yolu, Scenery.camp | ordugah/sonra_9_otag | kabul |
| `ordugah_mehter_davulu` | otağın sağı (CampDay) | ordugah/sonra_9_tepe | kabul |
| `ordugah_ok_hedefi` | talim alanı (CampDay) | ordugah/sonra_9_okcu | kabul |
| `ordugah_saman_yigini` | Dressing.hay (bütün bölümler) | ordugah/sonra_9_okcu | kabul |
| `ordugah_odun_yigini` | Dressing.firewood (bütün bölümler) | — | kabul |
| `kazan` | CampDay mutfak ocakları | ordugah/sonra_9_mutfak | kabul |
| `gulle_yigini` | CampDay topçu | — | kabul |
| `ortu_cali_1` | Zemin.Ortu (bütün arazi) | — | kabul |
| `ortu_kekik_calisi` | Zemin.Ortu | — | kabul |
| `ortu_devedikeni` | Zemin.Ortu | — | kabul |
| `ortu_kuru_ot_tutami` | Zemin.Ortu | — | kabul |
| `ortu_ot_tutami_1` | Zemin.Ortu | — | kabul |
| `ortu_ot_tutami_2` | Zemin.Ortu | — | kabul |
| `ortu_papatya_kumesi` | Zemin.Ortu | — | kabul |
| `ortu_gelincik_kumesi` | Zemin.Ortu | — | kabul |
| `ortu_tas_obegi_1` | Zemin.Ortu | — | kabul |
| `ortu_kutuk` | Zemin.Ortu | — | kabul |
| `ortu_dal_yigini` | Zemin.Ortu | — | kabul |
| `ortu_mantar_kumesi` | Zemin.Ortu | — | kabul |
| `ortu_sazlik_kumesi` | Zemin.Ortu (su kıyısı) | — | kabul |
| `otag_ici_taht` | OtagHall tahtı | ic/sonra_12_giris | kabul |
| `otag_ici_fener` | OtagHall fenerleri | ic/sonra_12_yan | kabul |
| `otag_ici_rahle` | OtagHall katip masası | — | kabul |
| `otag_ici_sedir` | OtagHall yan duvarlar | ic/sonra_12_giris | kabul |
| `otag_ici_mangal` | OtagHall | ic/sonra_12_yan | kabul |
| `otag_ici_hazine_sandigi` | OtagHall | — | kabul |
| `otag_ici_kilic_askisi` | OtagHall | — | kabul |
| `otag_ici_ibrik_legen` | OtagHall | — | kabul |
| `otag_ici_harita_sehpasi` | OtagHall | ic/sonra_12_yan | kabul |
| `otag_ici_sofra` | OtagHall | — | kabul |
| `buro_su_sebili` | Büro koridoru | ic/sonra_3_koridor2 | kabul |
| `buro_saksi` | Büro koridoru | — | kabul |
| `buro_bekleme_sirasi` | Büro koridoru (3 sıra) | ic/sonra_3_koridor | kabul |
| `buro_semaver` | Büro çay ocağı | ic/sonra_3_cay | kabul |
| `buro_arsiv_rafi` | Büro arşiv odası (4) | — | kabul |
| `arsiv_raf_tomarlar` | Bizans arşivi duvar rafları (14) | ic/sonra_10a_giris | kabul |
| `arsiv_samdan` | Bizans arşivi (havada duran duvar mumlarının yerine) | — | kabul |
| `arsiv_tavan_kandili` | Bizans arşivi (2) | ic/sonra_10a_giris | kabul |
| `arsiv_ikona` | Bizans arşivi arka duvar (2) | ic/sonra_10a_giris | kabul |
| `arsiv_kursu` | Bizans arşivi | — | kabul |
| `arsiv_yazi_masasi` | Bizans arşivi | — | kabul |
| `arsiv_muhur_presi` | Bizans arşivi | — | kabul |
| `arsiv_belge_sandigi` | Bizans arşivi | — | kabul |
| `arsiv_kodeks_yigini` | Bizans arşivi | — | kabul |
| `arsiv_tomar_sepeti` | Bizans arşivi (2) | — | kabul |
| `arsiv_harita_masasi` | Bizans arşivi | ic/sonra_10a_giris | kabul |
| `edirne_dokum_ocagi` | Edirne döküm yeri fırınları (2) | ic/sonra_34o_ocak, ordugah/sonra_9_topcu | kabul |
| `edirne_korukler` | Edirne fırın körükleri (2) | ic/sonra_34o_ocak | kabul |
| `edirne_komur_yigini` | Edirne kömür yığınları (3) | ic/sonra_34o_ocak | kabul |
| `edirne_karli_agac` | Edirne ağaçları (Ocak 1453, karlı: uygun) | ic/sonra_34o_agac | kabul |
| `lagim_kandil_nisi` | Lağım tüneli mum rafları | ic/sonra_21o_giris | kabul |
| `lagim_destek_cercevesi` | Lağım yeni destekleri | — | kabul |
| `lagim_kazma_kurek` | Lağım girişi | — | kabul |
| `lagim_toprak_sepeti` | Lağım girişi | — | kabul |
| `lagim_su_kovasi` | Lağım girişi | ic/sonra_21o_giris | kabul |
| `lagim_toprak_yigini` | Lağım girişi | — | kabul |
| `istanbul2026_eski_otomobil` | Sokak 2026 (Bölüm 5) | ic/sonra_5_sokak | kabul |
| `istanbul2026_cop_konteyneri` | Sokak 2026 | — | kabul |
| `istanbul2026_elektrik_direkleri` | Sokak 2026 | ic/sonra_5_sokak | kabul |
| `istanbul2026_sokak_lambasi` | Sokak 2026 (2) | ic/sonra_5_sokak | kabul |
| `istanbul2026_motosiklet` | Sokak 2026 | — | kabul |
| `istanbul2026_kedi_evi` | Sokak 2026 | — | kabul |
| `istanbul2026_gri_minibus` | Hırdavatçı (Bölüm 8) ve Bölüm 5 minibüsü | ic/sonra_8_minibus | kabul |
| `istanbul2026_alet_panosu` | Garaj (Bölüm 1) | ic/sonra_1_pano | kabul |
| `sur_dis_sur_dilim2` | Pilot: Mesoteikhion dış sur perdesi (GMODEL_SUR=1) | sur_pilot/* | pilot (kabul bekliyor) |
| `sur_dis_kule2` | Pilot: dış kuleler | sur_pilot/* | pilot: kule ayrıntıları (ahşap çıkma) havada kalıyor, korkuluk geçidi kapalı görünüyor |
| `sur_ic_kule_kare2` | Pilot: iç kuleler | sur_pilot/* | pilot: iç sur perdesi prosedürel kaldığı için iki üslup |
| `aya_irini2` | İstanbul v2 Aya İrini (G24 eşlemesi güncellendi) | anit/anit_aya_irini | kabul (kare/anit) |
| `bukoleon2` | İstanbul v2 Bukoleon | anit/anit_bukoleon | kabul (kare/anit) |
| `tekfur2` | İstanbul v2 Tekfur Sarayı | anit/anit_tekfur | kabul (kare/anit) |
| `kopru2` | İstanbul v2 Lykos köprüsü | anit/anit_kopru | kabul; not: eski kurucunun dere şeridi modelin altında görünmüyor |
| `polyeuktos2` | İstanbul v2 Polyeuktos harabesi | anit/anit_polyeuktos | kabul (kare/anit) |

Ortak kancalar (bütün bölümlere yayılır, tek görsel dil): `Night.tent` (14 dosyada 20 çağrı: ordugâh, Galata, Haliç,
kuşatma ovası...), `Scenery.camp` (yakın çadırlar + paşa köşkü + sancak/tuğ), `Dressing.hay/firewood` (rastgele sıra aynı:
ilkel çizilmez ama sayılar çekilir), `Zemin.Ortu` (her bölümün arazisi). Çarpışma her yerde bugünkü kutu/silindirde;
WorldWalk örnekleri (`xforms`) eski çoklu ağda kalır (çizilmez, `visible_instance_count = 0`).

## 3. Testler

Ham çıktılar `testler/` altında (dosya adları parantezde).

| Test | Sonuç |
|---|---|
| Parse (`res://tests/parse_check.tscn`) | PASS scripts=384 (son değişiklikten sonra yeniden) |
| Tüm bölümler, koşu 1 (`tests/run_tests.sh`, MAXFPS=20, 4 parça; `tam_kosu1/`) | 459 AUTOTEST PASS, 0 FAIL/TIMEOUT/SCRIPT ERROR. İki bulgu: Bölüm 11 VISAUDIT (yol sancağı yolu örtüyordu → tuğ ile değiştirildi) ve KUMKATALOG (tek çadır taban 0,12 → kök yüksekliği düzeltildi). İkisi de yeniden koşuda PASS (`yeniden/c11.txt`, KUMKATALOG PASS kayit=15) |
| Tüm bölümler, koşu 2 (`tam_kosu2/`) | 459 PASS (114+115+115+115), 0 FAIL/TIMEOUT/SCRIPT ERROR/YUKLEMEAUDIT_KESIN. 1 VISAUDIT: 26o `turgut` Mesoteikhion StaticBody'si arkasında (sur çarpışması; bu görevde değişmedi). Aynı bölüm iki kez yeniden koşuldu: ikisi de temiz (`yeniden/c26o_turgut_1/2.txt`) → oynak, model kaynaklı değil |
| Mekân bölümleri ×2 (22 bölüm: 1 3 4 5 8 9 10 10a 11 12 13 14 17 20 21 21o 22 25 26 26o 34o 43o; `mekan_kosu1/`, `mekan_kosu2/`) | İki koşuda da 22/22 PASS, SCRIPT_ERROR 0, VISAUDIT 0, YUKLEMEAUDIT_KESIN 0 |
| Sözleşme altılısı (`gmodel24_testler.sh denetim mekan26`; `denetim_mekan26/`) | SURSOZLESME PASS (13/8), SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST PASS (kayit=18), HALICSONDA 661 karma 3854034809, MARMARASONDA 1837 karma 2250736444 — tabanla birebir |
| Sur pilotu açıkken (`GMODEL_SUR=1`; `sur_pilot_acik/`) | SURSOZLESME çarpışma karması aynı (0a707cc62857), SUROYUN 519/0/0/0, WALKTHRU 7/7 |
| CITYCHECK 24 / 31o | PASS / PASS (havada=0 suda=0 kopuk=0) |
| STREETCHECK, WALKCHECK, FLIGHTCHECK (43/43), MAPCHECK | PASS |
| Menüye dönüş (MENURETURN) 24, 31o, 26, 20o | PASS |
| ZFIGHT | Satır üretmedi (denetim yalnız kutu yüzlerine bakar; model yüzleri için göz kareleri) |
| ISTBOS | Başsız koşmuyor (pencereli gezi aracı) — **ölçülmedi** |
| `perf_run.sh` | Koşulmadı; `docs/PERF.md` dokunulmadı (draw/üçgen ölçümü §4'te kare aracıyla) |
| Karakter modelleriyle kareler (`GDERI=1`) | `kare/gderi/` (§4 sonunda) |

## 4. Başarım ve yükleme

**Yükleme** (`tests/load_time.tscn --only=chapterX`, toplam ms soğuk / ılık; önce = `GMODEL=0` aynı kod; `testler/yukleme_once`,
`yukleme_sonra` = önden yüklemesiz, `yukleme_sonra2` = son hâl, modeller `GModel.on_yukle` ile iş parçacıklarında önden):

| Bölüm | Önce | Sonra (ilk) | Sonra2 (son) | Fark (son, ort.) | KARAR 14 (≤ +%15) |
|---|---|---|---|---|---|
| 3 Büro | 1308 / 1434 | 1459 / 1412 | 1336 / 1236 | −6 % | uyar |
| 5 Sokak 2026 | 451 / 536 | 761 / 753 | 671 / 613 | +30 % (+150 ms) | **aşıyor** |
| 9 Ordugâh | 9949 / 10551 | 10268 / 10355 | 10685 / 9939 | +1 % | uyar |
| 10a Arşiv | 422 / 476 | 934 / 920 | 697 / 611 | +46 % (+205 ms) | **aşıyor** |
| 12 Otağ | 491 / 492 | 1034 / 978 | 721 / 929 | +68 % (+330 ms) | **aşıyor** |
| 21o Lağım | 587 / 830 | 886 / 783 | 703 / 843 | +9 % | uyar |
| 34o Edirne | 1172 / 1326 | 1789 / 1613 | 1406 / 1633 | +22 % (+270 ms) | **aşıyor** |
| 26 Kuşatma | 8056 / 7998 | 8761 / 8799 | 7909 / 9470 | +8 % | uyar |

Ölçüm gürültüsü büyük (yazılımla çizim, aynı bölümde ılık koşu ±%20 oynuyor). Küçük iç mekânlarda bütçe göreli olarak
aşılıyor, mutlak olarak +0,15–0,35 sn. Kaynak: `Props.model` model başına ≈ 45 ms (ilk örnek: içe aktarılan sahnenin
açılması, kopuk temizliği ≈ 5 ms, malzeme hazırlığı); önden iş parçacıklı yükleme bunun ~%30–40'ını gizledi. Kalan kısım
ana iş parçacığında (sahne örnekleme). Öneri: modellerin `.scn`/`.res` olarak önceden pişirilmesi (ayrı iş; `assets/models/g/`
altına yazmak bu görevde yasak).

**Başarım** (kare aracı, göz hizası, `cizim` = draw call, `ucgen` = üçgen; önce → sonra):

| Kare | Önce | Sonra |
|---|---|---|
| 9 mutfak | 2537 / 5,08 M | 2866 / 6,14 M |
| 9 meydan | 3247 / 5,22 M | 3215 / 6,20 M |
| 9 otağ önü | 1324 / 2,96 M | 1503 / 3,62 M |
| 9 okçu | 2050 / 4,14 M | 2139 / 5,01 M |
| 9 topçu | 2591 / 4,21 M | 2903 / 5,27 M |
| 9 tepe | 3283 / 2,67 M | 2689 / 2,99 M |
| 12 otağ içi | ≈ 750 / 0,48 M | ≈ 740 / 0,52 M |
| 10a arşiv giriş | 701 / 112 k | 355 / 154 k |
| 34o ocak | 309 / 498 k | 150 / 575 k |
| 21o lağım | ≈ aynı | ≈ aynı |
| 5 sokak | 1101 / 117 k | 1271 / 176 k |
| 8 minibüs | 92 / 1,7 k | 68 / 8 k |
| 1 garaj pano | 240 / 83 k | 228 / 87 k |

Bölüm 9'da ilk sürüm 14,5 M üçgene çıkmıştı (kuşatma ovasındaki bütün çadırlar model); yakın/uzak ayrımı (≤ 140 m),
64 m hücreli MultiMesh ve `ImporterMesh.generate_lods` ile 6,1 M'ye indirildi. İç mekânlarda çizim çağrısı çoğunlukla
düştü (çok parçalı kutu eşyalar tek modelle değişti), üçgen arttı.

## 5. Hâlâ kötü olanlar (dürüst)

- **Sur kiti (en önemli hedef) kabul düzeyinde değil; pilot kapalı.** Mesoteikhion pilotu (`GMODEL_SUR=1`, kareler
  `kare/sur_pilot/`, sol bugünkü, sağ pilot) üç sorun gösteriyor: (1) iç sur perdesi için uygun model yok (bkz. §6), bu
  yüzden iç sur prosedürel `sur_doku` taşıyla kalıyor ve model kulelerin açık bantlı taşının yanında aynı karede iki üslup
  oluşuyor; (2) kule kurucusunun görünür ağı gizlenince ona bağlı ahşap çıkma/ayrıntı parçaları (IstSurlarAyrinti) havada
  kalıyor (06_peribolostan sağ üst); (3) dış kulelerde sur yolunun geçtiği korkuluk geçidi ve iç kulelerin üst oda kapıları
  model kabuğunda kapalı görünüyor (oyuncu geçidin içinden geçerken modelin içinde kalır). Çarpışma kaynakta değişmediği
  için sözleşme ve yürüyüş testleri pilot açıkken de koşuldu (§3); görünüş kabul edilmeden şehre yayılmadı (KARAR 1).
- **GorselDil v2 dışında (KARAR 8):** kural yalnız modellere uygulanınca model çevresinden koyu ve kahverengi kalıyor
  (`kare/birlik/birlik_9_meydan_kurala_cekilmis.jpg` ile `..._muaf.jpg`): v2'nin güneş/ortam ayarı o sahnelerde yok, çevredeki
  prosedürel parçalar kurala girmiyor. Bu yüzden v2 dışında modeller muaf (çevreyle aynı ışık); v2 dünyasında GorselDil
  modelleri kendisi kurala çeker. Karar sahibinin: ya bu hâl, ya v2 dışı sahnelerin tamamı kurala alınır (ayrı iş).
- **Bölüm 9 başarımı:** göz hizasında üçgen +%20–25, çizim +%5–13 (yakın çadır modelleri ~1,5 bin üçgen; bugünkü çadır
  ağı ~100). Uzak çadırlar bugünkü ağda (≤ 140 m kuralı), hücreli MultiMesh ve LOD ile 14 M'den 6,1 M'ye indirildi (§4).
- **Karlı ağaç modeli (Edirne)** karlı bembeyaz zeminde somon/pembe tonlu okunuyor (doku rengi); bugünkü ince kara
  çubuk ağaçlardan zengin ama renk tartışmalı (`kare/ic/sonra_34o_agac.jpg`).
- **Taş öbeği (örtü)** pembe-gri dokulu; sıklık ve boy düşürüldü, yine de çiğnenmiş toprakta göze çarpıyor.
- **Bölüm 5 minibüsü** `chapter5.gd`'de kendi kutu kurucusuyla duruyor (izinli dosya değil); aynı karede model otomobil
  ve kutu minibüs. Öneri: `HardwareStore.build_van(out, …)` tek satırı.
- **Lykos köprüsü (kopru2)** modeli bugünkü kurucunun dere şeridini örtüyor; köprü kuru zeminde duruyor gibi okunuyor.
- **Ok hedefi, mehter davulu, tuğ** dışında ordugâhın birçok modeli (ahır sundurması, at kazığı, barut çadırı, yığınlar,
  siperler, su arabası, seyyar fırın, saha mutfağı) oynanış alanında yol/bot dikdörtgenleri dışında boş yer bulunamadığından
  kullanılmadı; v2 ordugâhında (lod 0/1) yalnız çadır türleri modelle.
- **v2 ordugâhı ve gece ordugâhı (Bölüm 4)** için kod yolu (oba çadırları, tek çadırlar) testlerde koştu ama ayrı göz
  karesi alınmadı (yazılımla çizimde v2 bölümü başına 20–40 dk); Bölüm 4 gece kampı `Night.tent`/`Scenery.camp` ile aynı
  kancalardan geçer.
- **Karakter modelleriyle aynı kare** (`GDERI=1`, `kare/gderi/`, 10 kare): modelli adlı kişiler Theodoros ve Nihat (10a),
  Saniye (3), Urban (34o, 9), Zağanos (21o), Lütfi ve topçubaşı (9), yeniçeriler. Mekân modelleri karakter modelleriyle
  aynı ölçek ve dış hat dilinde okunuyor. Görülen: Bölüm 12'de Fatih ve vezirler henüz eski bebekte (G25 kapsamı), Bölüm 3'te
  bekleme salonunda eski bebeklerle model karışık; Bölüm 21o girişi model kandilleriyle bile çok karanlık.
- **Yükleme bütçesi (KARAR 14)** küçük iç mekânlarda (5, 10a, 12, 34o) hâlâ aşılıyor (+0,15–0,35 sn mutlak), §4.
- **İzin listesi dışı iki dosya:** `scripts/world/ist/ordugah_oba.gd` ve `ordugah_cadir.gd` (v2 ordugâhının çadır görünüş
  kancaları; ordugâh görünüşü kapsamında sayıldı, kişi/asker satırlarına dokunulmadı).
- **GMSONDA** yeni anıt modelleri (`*2`) için `dokulu=0` yazıyor: sonda eski adlarla doku arıyor, görünüşte doku var
  (`kare/anit/`); sonda aracına dokunulmadı.
- **ZFIGHT** modele kör (yalnız kutu yüzleri); model yüzleri için göz kontrolü kareleri `kare/ordugah`, `kare/ic`.
- **ISTBOS** başsız koşmuyor (pencereli gezi); ölçülmedi.

## 6. "Yeniden üret" / "model iste" listesi

**Yeniden üret** (ad · sorun · kare):

| Model | Sorun | Kare |
|---|---|---|
| `sur_ic_sur_dilim` (yeni: uçsuz düz iç sur dilimi) | İki ucunda kule var; kule aralığına döşenince fazladan kule. Gereken: düz perde, kesit kalınlık/boy ≈ 0,42 (T 5 / HW 12, korkuluk dahil 13,4), iki yüzünde diş, üstü 5 m yürüme yolu | `kare/olcum/sur_01.jpg` |
| `sur_dis_kule2` | En/boy 0,51 (bugünkü dış kule 4,5 / 13 = 0,35); sur yolunun geçtiği korkuluk geçidi yok | `kare/sur_pilot/once_pilot_01_ovadan.jpg` |
| `sur_ic_kule_kare2` | Üst odaya sur yolundan giren iki yan kapı yok (oyuncu kulenin içinden geçiyor) | `kare/sur_pilot/once_pilot_06_peribolostan.jpg` |
| `gulle_yigini` | Turuncu doku, taş gülle değil portakal yığını gibi | `kare/ordugah/sonra_9_topcu.jpg` (çıkarılmadan önce) |
| `ortu_tas_obegi_2` | Turuncu doku, toprakta ekmek somunu gibi | `kare/olcum/ordugah_ortu_seri_07.jpg` |
| `otag_ici_buyuk_hali` | Kutu yüksekliği uzunluğun %29'u (halı eğik/kıvrık) | `kare/olcum/otag_00.jpg` |
| `lagim_tunel_dilimi` | Dışarıdan görünüş bloğu; iç geçit oyun tünelinden dar (≈ 1,3 × 1,5 / 2,6 × 2,4) | `kare/olcum/lagim_01.jpg` |
| `edirne_saray_kapisi` | Çatısı karlı: 1444 saray sahnesine konamıyor (karsız sürüm) | `kare/olcum/edirne_02.jpg` |
| `ordugah_at_kazigi` | Kazık boyu 2 m (gerçek ≈ 1,3) | `kare/olcum/ordugah_ortu_seri_02.jpg` |

**Model iste** (KARAR 5; pakette yok):

| Parça | Adet (ilk set) | Ölçü (k = 1) |
|---|---|---|
| Deniz suru perdesi (Marmara/Haliç), iki yüzünde diş, rıhtım tarafı düz | 1 tileable dilim | boy ≈ 10–12 m, kalınlık ≈ 3 m, dilim ≈ 20 m |
| Deniz suru kulesi (kare + yarım yuvarlak) | 2 | taban 8 × 8, boy ≈ 16 m |
| Deniz kapısı (kemerli, kanatsız çerçeve) | 1 | açıklık 4 × 5 m |
| Blakherna suru dilimi ve kulesi | 1 + 1 | boy 14–18 m |
| Galata suru dilimi ve kulesi (Ceneviz, kırlangıç dişli) | 1 + 1 | boy ≈ 10 m |
