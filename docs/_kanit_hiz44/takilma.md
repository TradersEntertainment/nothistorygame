# HIZ 44-B: takılma kareleri

Ölçüm: `tests/_hiz44/takilma.tscn`, başsız, `--fixed-fps 60`, bot ilerletir, denetimler oyuncudaki gibi kapalı (`takilma_kur.py`).
Birer koşu; makine üç ajanla ortak, süreler ±%20-25 oynuyor. Başsızda çizim, gölgelendirici ve GPU'ya yükleme ÖLÇÜLMEDİ.
12 ve 13:city'de aynı numaralı kare aynı olay. 20'de taban bile kendisiyle aynı gitmiyor (aynı kodla 1579 ve 1284 satır):
orada yalnız erken kareler (38, 84, 362, 395) karşılaştırıldı.

Önbellek: `person`, `rig`, `g_deri`, `kavrama` betiklerinden biri değişince `user://` ağ önbelleği geçersiz kalır; güncellemeden sonraki ilk
açılış SOĞUK koşar. 13 ve 26 tabanı soğuk, 12 ve 20 tabanı sıcaktı.
13 taban soğuk / sonra soğuk: 70 ms'yi aşan kare (70-265 arası) 66 / 46, kurulum sonrası toplam 22,8 / 15,5 sn. Sonra sıcak: 25 kare, 12,1 sn.
13 kurulum karesi 51-70 sn / 42-64 sn: gürültüden ayrılmıyor.

## Taban (perde altı kareler hariç)
| bölüm | kare | ortanca | p95 | p99 | >2x ortanca |
|---|---|---|---|---|---|
| 12:nihat | 534 | 17,6 | 70,0 | 294,9 | 38 (%7,1) |
| 13:city | 267 | 35,1 | 370,8 | 853,1 | 75 (%28,1) |
| 20 | 1576 | 78,7 | 114,3 | 165,2 | 16 (%1,0) |
| 26 (ilk 1199 kare) | 1199 | 92,7 | 116,2 | 181,0 | 10 (%0,8) |
| 43o | 1951 | 23,6 | 38,2 | 56,3 | 38 (%1,9) |

## Nedenler
| bölüm | kare | önce ms | sonra ms | neden işlev | sıklık | durum |
|---|---|---|---|---|---|---|
| 12 | 63, 79-89, 437-449 | 260-310 | en kötü 116 | `GDeri._oku_kart_ara` + `Kavrama.kart_poz` + `_el_derisi` baştan | kâğıt her el değiştirdiğinde 10-12 kare | giderildi |
| 13 | 117, 129 | 853, 874 (soğuk) | 131, 184 (soğuk); 59, 51 (sıcak) | `IstOrdugahYonetici._kur_item` → `IstOrdugahOba.build` → `Yer.bos` | ~40 öğe | giderildi (ızgara + perde altı) |
| 13 | 105 | 835 (soğuk) | 867 (soğuk); 114 (sıcak) | yakın halkın ilk kez pişmesi + kadro modeli yüklemesi (`IstHayatYakin`; işlev dökümü yok, düğüm izinden) | önbellek soğukken bir kez | AÇIK: 13'ün en kötü karesi |
| 13 | 113 | - | 197 (sıcak) | aynı yerde ilk model yüklemesi | bir kez | AÇIK |
| 13 | 65, 67 | 751, 446 | 425, 376 | `Person._crowd_talk` bütün ağacı tarıyor (148-218 ms'si) | kişi başına bir kez | tarama giderildi |
| 13 | 64-69 | 324-718 | 138-548 | `IstGemiler.filo_kur`/`kiyi_bilgi`, `Dressing._auto_run`, `GDeri._kur` | kurulumdan sonra ilk 6 kare | AÇIK (beyaz kart altında) |
| 20 | 395 | 581 | 73 | `Kavrama.model_tak`: `silah_kalkan_osm2.glb` 674 ms | bölümde bir | giderildi |
| 20 | 37, 84 | 224, 239 | 127, 183 | `SurSetSahne._kutudan_cikar` (131-176 ms); kalan `GedikOnarim.asama` | onarım aşaması başına | tarama giderildi |
| 20 | 38 | 683 | 557 | 39 askerin `GDeri._kur`'u aynı karede | hücum başına | AÇIK (yalnız yükleme gitti) |
| 20 | 362 | 335 (sıcak) | 293 (sıcak); 679 ve 1054 (soğuk) | 4 düellocu: `_kur`, `Kavrama._kabza_olc`, `CharKit.bake` | dalga başına | AÇIK |
| 26 | 9 | 693 (soğuk) | 375 (sıcak) | düellocuların kurulumu | dalga başına | BELİRSİZ: önbellek hâli farklı, kazancın ne kadarı düzeltmeden ayrılmadı |
| 26 | 823 | 538 | 620 (yüklü makine) | `chapter26._spawn_attackers`: 16-21 `Soldier._ready` + `CharKit.bake` | dalga başına | AÇIK, değişmedi |
| 26 | 868, 870 | 278, 201 | - | onarım aşaması; düellocu kurulumu | dalga başına | tarama 20'deki düzeltmeyle gitti, 26'da ayrı ölçülmedi |
| 26 | 1783, 2651, 3633 (profilli) | 1131, 4748, 549 | - | `GDeri._etek_kur` (ağ önbelleği soğuk), `_entry_stage_yeni`, 7 kişinin `_kur`'u | bir kez | AÇIK |
| 26 | ~109 karede bir | aktarım +60 | - | neden bulunamadı | düzenli | AÇIK |
| 43o | 3-16 | 80-560 | - | `siege_field`/`camp_day` kurulumunun kalanı | bir kez | AÇIK (oyuncuda perde yalnız ilk 2 kareyi örter) |
| 43o | 22, 62, 158-206 | 48-76 | - | `city_life` tek kişi doğuruyor (`Person._ready` + `_kur`) | kişi başına | AÇIK |

Betik dışı sıçrama ayrı: kaynak yükleme (yukarıda `silah_kalkan_osm2` ve kadro GLB'leri, 65-100 ms). Ses, gölgelendirici: ölçülmedi.

## Denetim yükü (aynı kod, denetimler kapalı / açık; birer koşu, açık koşular soğuk önbellekli)
| bölüm | ortanca | p95 | p99 | >2x ortanca |
|---|---|---|---|---|
| 12:nihat | 15,6 / 17,2 | 28,9 / 36,9 | 65,9 / 68,9 | 25 / 28 |
| 13:city | 34,1 / 34,4 | 113,9 / 176,7 | 547,8 / 854,1 | 35 / 58 |
| 43o (kapalı koşu taban kodu) | 23,6 / 23,5 | 38,2 / 46,9 | 56,3 / 88,5 | 38 / 96 |
| 20 | 82,8 / 73,4 | 158,8 / 121,8 | 224,7 / 186,6 | 44 / 25 (kapalı koşuda makine yüklü: karşılaştırılamaz) |
