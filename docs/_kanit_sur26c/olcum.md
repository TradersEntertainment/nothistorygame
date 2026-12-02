# G26c Faz 0 — ölçü tablosu, kurucu haritası, pilot planı

Taban `wip/ist2-birlesik` 359e2dac4 + paket `wip/gmekan-paket` 2000ad5a2 (sur4 kuleleri). Paneller (`sur_ic_panel4`,
`sur_dis_panel4`) pakette YOK (2 Aralık 03:15'teki son kayıt 2000ad5a2) → KARARLARIM 1'in yedek yolu: dilim gövdeleri
`sur_doku`'lu prosedürel kalır; yalnız ölçüye ve yola uyan kuleler model.

Ölçüm aracı: `tests/_sur26c/glb_olc.py` (Godot'suz; GLB'nin üçgenleri numpy ile: kesit eni/derinliği, yatay ışınla geçit
taraması, dikey ışınla teras kotu). Ham çıktı `olcum_ham.txt`. Uyum tablosu `tests/_sur26c/uyum_tablo.py`.

## 1. Kurucu haritası (kesim → kurucu → parça tipi → model adayı)

| kesim | kurucu (görünen) | çarpışma | parça tipi | model adayı |
|---|---|---|---|---|
| Kara surları, yeni set (Bölüm 6, 7, 8y, 10h, 12b, 13, 17o, 19, 20, 20o, 21, 22, 22o, 23, 24, 25, 26, 26o, 27, 28o, 0) | `SurSet`/`SurSetSahne`/`SurOyun` → `IstSurlar._run_ic` (`surlar.gd`), k = 1 | `_s` kutuları, `KULE._carp_*` | iç sur gövdesi, dış sur gövdesi, korkuluk + diş (`_parapet_x`, `KULE.disler_ag`), iç kule (`KULE.ic_kule` tur 0/1/2), dış kule (`KULE.dis_kule` tur 0/1), kapı (`IstSurlarKapi`), gedik (`_gedik`, `_yikik_kule`, `GedikOnarim`) | gövde: panel yok; iç kule tur 0 `sur_ic_kule_kare3`, tur 1 `sur_ic_kule_sekiz4`, tur 2 `sur_ic_kule_alti4`; büyük kapı kulesi `sur_kapi_kulesi4`; dış kule tur 0 `sur_dis_kule3`, tur 1 `sur_dis_kule_yarim4` |
| Kara surları, v2 şehri | `sehir.gd` `K_SUR` = 1 → `IstSurlar.build_*` → `_run_ic` | aynı | aynı + uzak hücre (`_hat_far_add`, `_bake_lod`) | aynı |
| Kara surları, eski dünya | `EskiSur.kur` (`eski_sur.gd`, K = 1) → `_run_ic`; `SiegeField` (LandWalls'ın 100 m'lik alanı dışı) | aynı | aynı (lod 0 ≤ 120 m, öte lod 1) | aynı |
| LandWalls (arena, başlık arka planı, `--eskisur`) | `land_walls.gd` | — | — | KARARLARIM 4: kapsam dışı |
| Deniz surları, Marmara (v2) | `marmara_sur.gd` `build_run` (k = `K_SUR` = 1) → `_yeni_gorunus` → `DENIZ.govde/korkuluk/disler/kule/kapi_kemer` | `_S` kutuları (gizli) | gövde, korkuluk, diş, kule (kare, pahsız), kapı | kule `deniz_kule_kare`; gövde `deniz_sur_dilim` |
| Deniz surları, Haliç (v2) | `halic_sur.gd` → `DENIZ.*` | `_S` kutuları (gizli) | kule (gecit 9 m + teras kapısı) | `deniz_kule_kare` |
| Deniz surları, bölüm setleri | `sea_walls.gd` (Bölüm 4, 17, 19, 19o, 29, 29o), `horn.gd`, `chapter18b.gd`, `chapter38o.gd` → `DENIZ.kule` | bölümün kutuları | kule (pahlı kare, şevli) | `deniz_kule_kare` |
| Blakherna | `blak_set.gd` (`BLAK.kule` → `KULE.ic_kule`), `blachernae.gd`, `horn_world.gd` | `BLAK` kutuları | tek sur, kule (yan kapılı) | `blakherna_kule`, `blakherna_dilim` |
| Galata | `galata_sur.gd` (kutu kalemi: `O.sol`), `galata_kule.gd` | `O.sol` | sur, burç | `galata_kule`, `galata_dilim` |

## 2. Model ölçüleri (katalog gerçek boyunda; gövde = tepe konsolu/dendan taşması dışında kesit)

| model | katalog kutusu (m) | gövde en × derinlik | teras kotu | açıklık (ışın taraması) |
|---|---|---|---|---|
| `sur_ic_kule_sekiz4` | 10,60 × 19,00 × 10,52 | 10,00 × 9,93 | 16,99 | yok (yan kapı yok) |
| `sur_ic_kule_alti4` | 12,15 × 18,00 × 12,15 | 11,90 × 11,90 | 15,29 | 11–13,5 m dört yüzde girinti; içinden geçen yok |
| `sur_ic_kule_kare3` | 7,41 × 19,00 × 9,50 | 6,90 × 9,20 | 17,21 | ön/arka yüzde 8,5–12,5 m girinti; yan yüzde 9,5–10,5 ve 13,5–14 m pencere; yan kapı YOK |
| `sur_kapi_kulesi4` | 10,38 × 22,00 × 12,27 | 10,00 × 11,90 | 19,50 | zeminde x boyunca 0,25–7,75 m tam geçit (kapı kemeri kulenin içinden) |
| `sur_dis_kule_yarim4` | 6,50 × 12,00 × 7,40 | 6,46 × 7,35 | 10,61 | x boyunca 4,75–8,0 m geçit (tarifteki "8 m'de geçit": taban 4,75) |
| `sur_dis_kule3` | 5,16 × 13,00 × 3,23 | 5,11 × 3,23 | 11,78 | z boyunca 6,5–9,0 m geçit (sur yönüne dik) |
| `deniz_kule_kare` | 7,42 × 16,00 × 7,42 | 7,18 × 7,20 | 14,12 | yok; teras korkuluğu dört yanda kapalı |
| `deniz_kule_yuvarlak` | 9,61 × 16,00 × 10,24 | 9,55 × 10,24 | 14,07 | yok |
| `deniz_sur_dilim` | 4,34 × 8,41 × 20,00 | taban 4,31 → tepe 2,43 kalınlık (şevli) | yol 7,67 | — (boy 11 yerine 8,41: −%24) |
| `deniz_kapi` | 2,23 × 8,85 × 12,00 | 2,2 | 7,07 | kapı 0,25–4,75 m |
| `blakherna_kule` | 11,15 × 22,00 × 11,24 | 10,70 × 10,85 | 19,20 | yok (yan kapı yok) |
| `blakherna_dilim` | 20,00 × 10,68 × 1,76 | kalınlık 1,76 (tarif 4: −%56) | 10,43 | — (boy 16 yerine 10,68: −%33) |
| `galata_kule` | 5,72 × 15,00 × 5,72 | 4,90 × 5,05 | 12,06 | yok |
| `galata_dilim` | 1,68 × 10,22 × 20,00 | 1,4–1,6 (tarif 2,5: −%40) | 8,5–10,0 | — |

## 2b. Döşenebilir paneller (paket f51705a6, Faz A başında geldi)

| model | katalog (boy) | uzunluk (z) | kalınlık (x) | sur yolu kotu | korkuluk | gereken çarpan (oyun) | karar |
|---|---|---|---|---|---|---|---|
| `sur_ic_panel4` | 12 | 11,39 | 3,59 (hedef 5) | 10,86 (oyun HW 12) | dış: yalnız dendan 10,87→11,95, aralar yol düzeyine iner; iç: alçak 11,6 | kalınlık 1,393, boy 1,104 → sapma %12,3 | UYMAZ + çarpışma korkuluğu sürekli 1,2 m (dendan aralığında görünmez duvar) |
| `sur_dis_panel4` | 8,5 | 7,10 | 1,60 (hedef 2,6) | ≈ 6,97, yol eni ≈ 0,6 m (oyun 1,7) | dendan 7,64–8,46 | kalınlık 1,63 | UYMAZ |

## 2c. Yuvaya oturtulmuş iç kuleler (paket 9aa70893, Faz B başında geldi)

`sur_ic_kule_kare3k`, `sur_ic_kule_sekiz4k` (ölçek 1, köken oyunun kule yereli). Işın taramasıyla doğrulandı:

| model | gövde x | gövde z | teras | sur yolu kapısı (x yüzleri) | teras korkuluğu | oyun yuvası | sonuç |
|---|---|---|---|---|---|---|---|
| `sur_ic_kule_kare3k` | ±4,45…4,54 | −2,56…8,46 | 19,00 | 12,03–15,03, z ±1,1: kulenin içinden geçen tünel (ışın iki yandan geçiyor) | gövdenin ÜSTÜNDE, içe 1,35 m (teras x ±3,0, z −1,4…7,0) | teras bütün plan (9 × 11,15), korkuluk DIŞARIDA konsollu (+0,46; `KULE._carp_oda`) | UYMAZ |
| `sur_ic_kule_sekiz4k` | ±4,47 | −2,62…8,47 | 18,88 (−0,12) | aynı | içe 0,75 m (teras x ±3,6, z −1,4…7,4) | aynı | UYMAZ |

Neden kurulmaz (DÜZELTME 6: "görünen model üstü ile çarpışma üstü ≤ 5 cm, yol eni ≤ 10 cm"; HAVADA/GÖMÜK eşya):
- Teras: çarpışmada yürünür alan gövdenin tamamı, korkuluk dışarıda; modelde korkuluk içeride. Kule tepesi eşyaları
  (`surlar_ayrinti.gd`: gülleler z1 − 1,3 = 7,35, bayrak z0 + 1,1, kulübe) model korkuluğunun içine gömülür; yürüyen oyuncu
  1,35 m'ye dek korkuluğun içine girer. Eşya noktaları SUROYUN sözleşmesinde (519), kaydırılamaz.
- Oda: modelde 2,2 m'lik tünel, çarpışmada 7,6 × 9,75 m'lik oda (`_carp_oda`, iç yüz 0,7 m içeride): odada yana yürüyen
  oyuncu tünel duvarının içinden geçer.
- Sekizgen modeli altıgen yuvaya (tur 2) koymak ön köşelerde 0,54–0,62 m plan farkı verir (±0,15 sınırı).
Model iste: aynı gövde, teras korkuluğu gövdenin dışında 0,46 m konsollu (iç yüzü gövde hattında), içi 7,6 × 9,75 oda
(0,7 m duvar, iki yan kapı 2,2 × 3, tavan 18,5).

## 3. Uyum (eksen başına gereken çarpan; DÜZELTME 2 ±%10, DÜZELTME 4 sabit kule ölçeği, DÜZELTME 9 ±0,15 m)

Tekdüze ölçek u serbest (modelin kendi oranı korunur), eksen başına host ölçeği kalan farkı karşılar; sapma = √(max r / min r) − 1.

| yuva (k = 1) | oyun en × derin × teras | model | eksen çarpanları (x, z, y) | sapma | ölçü | yol şartı | karar |
|---|---|---|---|---|---|---|---|
| kara iç kule tur 0 kare | 9,0 × 11,15 × 19,0 | `sur_ic_kule_kare3` | 1,087 · 1,010 · 0,920 (u 1,200) | 8,7 % | UYAR | sur yolu x yüzlerinden 12,03 m'de 2,2 × 3 m kapıyla geçer; modelde kapı yok | **kurulmaz** (oyuncu model duvarının içinden geçerdi) → model iste |
| kara iç kule tur 1 sekizgen | 9,0 × 11,15 × 19,0 | `sur_ic_kule_sekiz4` (90°) | 0,900 · 1,108 · 1,111 | 11,1 % | UYMAZ | kapı yok | kurulmaz → model iste |
| kara iç kule tur 2 altıgen | 9,0 × 11,15 × 19,0 | `sur_ic_kule_alti4` | 0,780 · 0,967 · 1,282 | 28,2 % | UYMAZ | kapı yok | kurulmaz → model iste |
| kara büyük kapı kulesi | 11,7 × 12,35 × 19,0 | `sur_kapi_kulesi4` | 1,096 · 0,972 · 0,913 | 9,6 % | UYAR | kulenin içinden zeminde x boyunca geçit (kapı yolu kuleler ARASINDA; çarpışma dolu) | KARARLARIM 7: **kurulmaz** |
| kara dış kule tur 0 / 1 | 4,5 × 6,6 × 13,0 | `sur_dis_kule3` (90°) | 1,124 · 1,042 · 0,890 | 12,4 % | UYMAZ | yol 8,5'ten basamakla 13'teki terasa, teras korkuluğunda x yanlarında 1,8 m ağız; modelde ağız yok | kurulmaz → model iste |
| kara dış kule tur 0 / 1 | 4,5 × 6,6 × 13,0 | `sur_dis_kule_yarim4` | 0,754 · 0,972 · 1,326 | 32,6 % | UYMAZ | aynı (geçit 4,75'te, yol 8,5'te) | kurulmaz → model iste |
| Marmara kulesi (v2) | 8,0 × 7,6 × 14,5 | `deniz_kule_kare` (90°) | 1,040 · 0,991 · 0,961 (u 1,068) | 4,0 % | UYAR | teras yol değil; korkuluk üç yanda 1,6 m, şehir yanında 1,0 m (kapalı) = modelin kapalı korkuluğu | **kurulur (pilot)** |
| Marmara kulesi (v2) | 8,0 × 7,6 × 14,5 | `deniz_kule_yuvarlak` | 0,871 · 0,887 · 1,149 | 14,9 % | UYMAZ | — | kurulmaz |
| Haliç kulesi | 7,0 × 7,0 × 14,0 | `deniz_kule_kare` | 0,993 · 0,990 · 1,010 | 1,0 % | UYAR | sur yolu 9 m'de kulenin İÇİNDEN geçit + teras kapısı; modelde yok | kurulmaz → model iste |
| deniz seti kulesi (bölümler) | 6,0 × 6,5 × (bölüme göre) | `deniz_kule_kare` | ≤ 3,9 % (yatayda) | — | bölüme göre | geçitsiz/kapısız kuleler: Faz B'de ölçülür |
| Blakherna seti / bölüm kulesi | 8,0 × 8,0 × 17,0 / 9 × 9 | `blakherna_kule` | 9,6 % / 0,7 % | UYAR | sur yolu 12,03'te yan kapılarla geçer; modelde kapı yok | kurulmaz → model iste |
| Galata burcu | 7,0 × 8,6 × 10,0 | `galata_kule` | 1,202 · 1,433 · 0,698 | 43,3 % | UYMAZ | — | kurulmaz → model iste |
| dilimler | — | `deniz_sur_dilim`, `blakherna_dilim`, `galata_dilim` | boy −%24…−%40, kalınlık −%40…−%56 | — | UYMAZ | — | kurulmaz; `sur_*_dilim3` KARARLARIM 1 gereği kullanılmaz |

Özet: kara surları (yeni set, v2, eski dünya) için ölçüye VE yola birlikte uyan tek kule modeli yok. Tek temiz eşleşme Marmara
kulesi ↔ `deniz_kule_kare` (sapma %4; teras korkuluğu çarpışma gibi kapalı; geçit/kapı istemiyor).

## 4. Eksen başına çarpan (host `scale`, DÜZELTME 2; `gmodel.gd` imzaları değişmez)

Model `GModel.kur(h, ad, {"uyum": "olcek", "olcek": u·s_kat, "on": …, "kabuk": true, "ton": SUR_TON})`; `h.scale = (fx, fy, fz)`.
`s_kat` katalog ölçeği (gerçek boy / model kutusu y), u ve f yukarıdaki tablodan; çalışma anında kurucunun verdiği ölçülerden
yeniden hesaplanır (`SurKit.uyum`), ±%10'u aşan yuva prosedürel kalır.

## 5. Pilot planı (KARARLARIM 5: kesim başına bayrak)

- Görev metnindeki pilot (Mesoteikhion/Romanos) için uyan model yok (yukarıdaki tablo): kara surları bu turda prosedürel kalır,
  `surlar.gd`'deki eski pilot (`*2` adları, `_gm_perde`/`_gm_kule`: G26 ret kökeni) DÜZELTME 1 gereği kaldırılır ve kapı yeni
  kite (`SurKit`) çevrilir; kit kara kulesi tiplerini uyum + yol şartıyla sınar, hepsi "kalan"a yazılır.
- Pilot kesim **Marmara (v2)**: kule görünüşü `deniz_kule_kare` (eksen başına ölçek, teras kotu = TH, ayak izi plan ±0,15 m);
  gövde, korkuluk, dişler prosedürel (`sur_doku`), tek `SUR_TON`/doygunluk sabitiyle model tonu prosedüre eşitlenir
  (ΔRGB ≤ %6, gündüz ve gece aynı karede ölçülür). Çarpışma `_S` kutuları birebir (MARMARASONDA karması değişmez).
- lod 2 (KARARLARIM 3): Marmara'nın uzak katmanı bugün düz kutu (`marmara_sur.gd` lod ≥ 2: `IstMk.S` gövde + kule kutuları);
  dişli uzak siluet olacak (aynı ton). Kara surlarının lod 2'si zaten dişli (`_uzak_disler`, `_disler_orta`).
- Kabul kareleri: Marmara kıyısı ovadan/kıyıdan, sur yolundan, kule dibinden, 70 m tepeden; önce/sonra; gece; ret ölçütleri
  (asılı/havada parça, dendan, eğik levha, iki renk) kare ve sonda ile.
