# G30 Faz 0 — Hayvan envanteri (0.99.137, `wip/hayvan30-taban`)

Kaynak: `grep -rn "Horse.new|Ox.new|Goat.new|Chicken.new|Cat.new|CK.dugum|CK.mesh|CK.bld_ekle|CK.birikim"` ve DÜZELTME 10'daki ek yerler.
"Yakın" = eklemli düğüm (`CK.dugum`, sınıf); "çoklu" = pişmiş/MultiMesh/birleşik ağ.

## Yakın, sınıflı

| Yer | Sınıf / tür | Bölüm | Etkin H | Not |
|---|---|---|---|---|
| `chapter26.gd:1788,1848,3254` | `Horse` (e4e0d8) | 26, 26o | 1,66 | Sultan biner (DÜZ. 7) |
| `chapter28o.gd:144` | `Horse` (e4e0d8) | 28o | 1,66 | Sultan'ın atı |
| `chapter32o.gd:1265,1546` | `Horse` (e4e0d8) | 32o | 1,66 | |
| `chapter34o.gd:1116` | `Horse` ×2 (beyaz/kırmızı, doru/mavi) | 34o | 1,66 | |
| `chapter35o.gd:1161` | `Horse` (3a2a1a, mavi örtü) | 35o | 1,66 | |
| `chapter36b.gd:852` | `Horse` ×n (3 don, 2 örtü) | 36b | 1,66 | |
| `level/sea_battle.gd:437` | `Horse` (e4e0d8) | 29/29o (`ride_in`, at −1,15 m suda) | 1,66 | |
| `kum/katalog.gd:442` | `Horse` (10 don, 3 örtü) | kum (sandbox) | 1,66 | çarpışma görsel AABB'den (:447) |
| `level/thrace_road.gd:498` | `Ox` ×8 (gece kazıkta, `lie`) | 35o | 1,48 | `camp_oxen` yatma |
| `level/thrace_road.gd:536` | `Ox` ×12 (konvoy, 6 çift) | 35o | 1,48 | boyunduruk/araba `Props.box` |
| `chapter28o.gd:1067` | `Ox` ×4 (2 takım) | 28o | 1,48 | `_bake_ox` gövdeyi `bake_static` ile pişirir; boyunduruk kutu |
| `level/slipway.gd:2621` | öküz (`CK.dugum`, kendi `_tick_ox`) | 2 (kızak) | 1,5 | |
| `level/camp_day.gd:981` | `Goat` | 6,7,9,10,10b,10z,11,13,16,24o,25,43o (CampDay) | 0,72 | |
| `chapter8y.gd:749,965` | `Goat` ×2 | 8y | 0,72 | pazar |
| `chapter10.gd:208` | deve (`CK.dugum`) | 10 | 1,78 | çul + yular |
| `chapter16.gd:128` | kedi (`CK.dugum`) | 16 | 0,34 | |
| `level/galata.gd:523` | `Cat` | 10g, 13, 27 | 0,26 | |
| `chicken.gd` ×14 dosya | `Chicken` | 3,4,6,7,8y,10a,10b,11,15,16, camp_day, monday(15), hayat_yakin_govde, portrait_studio, trailer | — | hikâye karakteri |
| `hayat_yakin_govde.gd:246-291` | köpek, kedi, eşek (`CK.dugum`, `legs` metası) | İstanbul gezisi (yakın ≤ 26 m) | 0,56/0,26/1,08 | `animal_twin` pişmiş ikiz |
| `npc/thief_gull.gd:20` | martı | — | — | KAPSAM DIŞI (DÜZ. 11) |

## Çoklu / pişmiş

| Yer | Tür | Yöntem | Bölüm |
|---|---|---|---|
| `hayat_mesh.gd:68` `IstHayatMesh.hayvan(yuklu)` → `hayat.gd:80-82` | eşek ağı (tüm dört ayaklılar), yüklü, tavuk | MultiMesh 500/300/200, `ist_insan` gölgelendirici, köşe alfa kodu | İstanbul gezisi |
| `ordugah_yapi.gd:442` | öküz (boyunduruk) | `CK.bld_ekle` (Bld köşe renkli ağ) | ordugâh (17o, 28o, 24o …) |
| `ordugah_yapi2.gd:173,175` | deve, at | `CK.bld_ekle` | ordugâh |
| `ordugah_oba.gd:755,774,788` | deve (yatan), koyun, köpek | `CK.bld_ekle` | ordugâh |
| `ordugah_yerleske.gd:188` | koyun | `CK.bld_ekle` | ordugâh |
| `hipodrom.gd:412` | at, koyun (18) | `CK.mesh` lod 1, "hayvanlar" grubu | İstanbul gezisi (hipodrom) |
| `scenery.gd:219,412` `horse_mesh` | at (5×8 sıra) | `Scenery.scatter` MultiMesh | siege_field, camp, bogaz, horn, camp_day, 17o |
| `chapter28o.gd:1122` `_herd_pair_mesh` | öküz çifti ×28 | MultiMesh, lod 1 | 28o |
| `ayrinti_b.gd:52-95` (`ayrinti_set`, `mahalle_doku._agil`) | kedi, köpek, tavuk, keçi, eşek, at, öküz, koyun | kutu/küre durağan (üçüncü görsel dil) | İstanbul mahalle dokusu, setler |

## Testler
`tests/_canli/sonda_kare.gd`, `sonda_kit.gd`, `tests/_fizik/ayak_sahne.gd`, `ayak_gez.gd`, `tests/_denetim17/denetim17.gd` (hayvan denetimi).
