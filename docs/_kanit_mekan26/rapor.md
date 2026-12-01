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

TESTLER

## 4. Başarım ve yükleme

BASARIM

## 5. Hâlâ kötü olanlar (dürüst)

KOTU

## 6. "Yeniden üret" / "model iste" listesi

URET
