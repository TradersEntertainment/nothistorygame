# G29 rapor: şehir evleri gerçek modellerle (ev3 kiti)

Dal `wip/ev29`. Taban `wip/ist2-birlesik` 17301c64 (f5bbf0f7 + görev yazısı). Paket: `wip/gmekan-paket` eaf4f88c (ev3 ilk iki dalga: 27 model; ev2 32 model).
Durum ve faz kayıtları: `docs/_kanit_ev29/durum.md`. Ölçüler `olcum.md`, harita `harita.md`, sonda `sonda.md`, başarım `basarim/`.

**Özet.** Model ev altyapısı bütün v2 şehri için kuruldu ve gerçek ev3 modelleriyle sınandı; ancak ev3 kiti henüz 171 sınıfın 27'sini (yalnız sıra evler) taşıyor ve bunların sondadan (Hedef 2) geçen örnekleri az (60 örnekten 16). Kural gereği (KARARLARIM 5: eksik sınıf varken aynı karede iki üslup olmasın) **v2 bayrağı varsayılan KAPALI**; oyun bugünkü prosedürel kitle aynı. Eski dünya ve özel yerler (Faz C) **prosedürel** kaldı: ev2 modellerinin hiçbiri bir yerin bütün ev ölçülerini ±%12 içinde karşılamıyor. Eksik/tutmayan modeller §6'da.

## 1. Hedef tablosu

| hedef | sonuç | kanıt |
|---|---|---|
| 1. Model eşlemesi (v2) | `scripts/world/ist/ev_model.gd` (`IstEvModel`): katalog `uyeler` → aynı sınıf (kaynak örneğin sınıfı) → en yakın sınıf (tip/over/çatı/merdiven aynı, eksen ±%8) → prosedürel + `EV29 model_iste`. Birden çok aday: konum tohumlu + sokak sırası bilinçli seçim. Ölçek 1, dönüş 0, gömme yok (`GModel.pismis_ag` + kimlik hedefi). Sondadan geçmeyen (model, v, tip) eşlenmez (`ev29_sonda.json`). | §2, `harita.md`, `basarim/ev3.txt` (`modelli=340` / 8420 ev, EVMODEL=1) |
| 2. Oyun aynı (çarpışma) | `IstEvler.shapes`/`_cell_col`/`climbs`/`perches` değişmedi. Sonda (`tests/_ev29/sonda.tscn`): dam/teras, kiremit saçak ve sırtı, zemin ve üst kat cephesi, ekler (sundurma/tente/sandık üstü, merdiven basamağı). 60 örnekten 16'sı geçer; geçmeyen prosedürel kalır. | `sonda.md`, `kare/ev3/` |
| 3. Işıklar ve hayat noktaları | Gece pencere levhaları (`sehir.gd`) ve `hayat_veri.gd` pencere/kandil/ikinci baca/fırın-demirci bacası model yüzeyine ışınla oturur; değmezse kurulmaz; `rr` çekim sırası aynı. Levha–model cephe farkı sondada (`levha_z_fark`). Uzak nokta ışıkları bugünkü gibi (KARARLARIM 4). | `kare/gece/`, `kare/ev3/ev3gece_*` |
| 4. Çeşit | Örnek başına 3 kademeli ton (±%5, MultiMesh örnek rengi + `vertex_color_use_as_albedo`); sınıfta ≥ 2 model varsa sokak sırasında ardışık aynı model önlenir. Ayna YAPILMADI (ayrı pişmiş ağ gerekir; şimdilik sınıf başına tek model). Ardışık aynı (sınıf başına tek modelle, vekil ölçüm): 818 / 8420. | `basarim/d_varsayilan.txt` (`EV29ARDISIK`) |
| 5. Ayrıntı ve başarım | 64 m hücre MultiMesh; yakın bant 0–70 m gölgeli+dış hatlı, orta 70–200 m sade; 200–430 m aynı hücrede prosedürel tek yüzeyli ağ, 430 m ötesi bugünkü uzak katman; ikisi de modelin ölçülen ortalama çatı/duvar rengine boyanır. Geçiş aynı düğümden: delik/çift yok. Renk: gerçek ev3 gündüz ΔRGB 0,018, gece 0,014 (eşik 0,06). Bütçe (vekil, tam şehir model): çizim +78…+94, üçgen ×1,0…×1,6, video +100…+120 MB. | §4, `kare/ev3/ev3*_renk_*`, `kare/ayar/` |
| 6. Eski dünya ve özel yerler | ev2 ±%12 hiçbir yerde "hep" tutmuyor → CityHouses/CityPlan, ByzCity, Galata, fallen_city/31o, petrion, Haliç (horn_world) prosedürel. Hub (`byz_walls`) ve 31o (`fallen31o`) bağlama bölgelerinde v2 evleri de modelsiz (ya hep ya hiç). | `olcum.md` |
| 7. Varsayılan | Yer başına bayrak: v2 = kural (bütün kullanılan sınıflar + doku evleri sondadan geçmiş ev3 modeliyle kaplıysa ve bölge prosedürel listede değilse AÇIK); `EVMODEL=0` kapatır, `EVMODEL=1` eksik varken zorla (kıyas); `GMODEL=0` hepsini kapatır. | §2 |

## 2. Varyant → model → ölçek; yer → açık/kapalı

| model | sınıf (kit) | (v, tip) | sonda | ölçek |
|---|---|---|---|---|
| ev3_004 | 10.0\|5.80\|8.0\|sira\|0.70\|kiremit\|false | 6/sira | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 0.99, 'z_y': 1.051}) |
| ev3_010 | 4.0\|3.40\|6.0\|sira\|0.70\|kiremit\|false | 4/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.961, 'z_y': 1.05}) |
| ev3_020 | 4.0\|3.40\|8.0\|sira\|0.70\|kiremit\|false | 7/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.038, 'z_y': 1.093}) |
| ev3_020 | 4.0\|3.40\|8.0\|sira\|0.70\|kiremit\|false | 8/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.038, 'z_y': 1.093}) |
| ev3_020 | 4.0\|3.40\|8.0\|sira\|0.70\|kiremit\|false | 9/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.038, 'z_y': 1.093}) |
| ev3_022 | 4.0\|5.80\|6.0\|sira\|0.00\|kiremit\|false | 0/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.956, 'z_y': 0.987}) |
| ev3_025 | 4.0\|5.80\|8.0\|sira\|0.70\|duz\|false | 25/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.014, 'z_y': 1.088}) |
| ev3_025 | 4.0\|5.80\|8.0\|sira\|0.70\|duz\|false | 26/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.014, 'z_y': 1.088}) |
| ev3_025 | 4.0\|5.80\|8.0\|sira\|0.70\|duz\|false | 27/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.014, 'z_y': 1.088}) |
| ev3_026 | 4.0\|5.80\|8.0\|sira\|0.70\|kiremit\|false | 25/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.065, 'z_y': 1.155}) |
| ev3_026 | 4.0\|5.80\|8.0\|sira\|0.70\|kiremit\|false | 26/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.065, 'z_y': 1.155}) |
| ev3_026 | 4.0\|5.80\|8.0\|sira\|0.70\|kiremit\|false | 27/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.065, 'z_y': 1.155}) |
| ev3_037 | 5.0\|3.40\|6.0\|sira\|0.70\|duz\|false | 46/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 0.986, 'z_y': 0.991}) |
| ev3_037 | 5.0\|3.40\|6.0\|sira\|0.70\|duz\|false | 47/sira~dam | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.986, 'z_y': 0.991}) |
| ev3_037 | 5.0\|3.40\|6.0\|sira\|0.70\|duz\|false | 48/sira | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 0.986, 'z_y': 0.991}) |
| ev3_037 | 5.0\|3.40\|6.0\|sira\|0.70\|duz\|false | 48/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 0.986, 'z_y': 0.991}) |
| ev3_038 | 5.0\|3.40\|6.0\|sira\|0.70\|kiremit\|false | 46/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.963, 'z_y': 1.019}) |
| ev3_038 | 5.0\|3.40\|6.0\|sira\|0.70\|kiremit\|false | 47/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.963, 'z_y': 1.019}) |
| ev3_047 | 5.0\|3.40\|8.0\|sira\|0.70\|duz\|false | 10/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.106, 'z_y': 1.019}) |
| ev3_047 | 5.0\|3.40\|8.0\|sira\|0.70\|duz\|false | 11/sira~dam | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.106, 'z_y': 1.019}) |
| ev3_047 | 5.0\|3.40\|8.0\|sira\|0.70\|duz\|false | 12/sira | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.106, 'z_y': 1.019}) |
| ev3_047 | 5.0\|3.40\|8.0\|sira\|0.70\|duz\|false | 12/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.106, 'z_y': 1.019}) |
| ev3_048 | 5.0\|3.40\|8.0\|sira\|0.70\|kiremit\|false | 10/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.013, 'z_y': 1.116}) |
| ev3_048 | 5.0\|3.40\|8.0\|sira\|0.70\|kiremit\|false | 11/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.013, 'z_y': 1.116}) |
| ev3_058 | 5.0\|3.40\|9.0\|sira\|0.00\|kiremit\|false | 15/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.985, 'z_y': 1.067}) |
| ev3_059 | 5.0\|3.40\|9.0\|sira\|0.70\|kiremit\|false | 13/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.996, 'z_y': 1.052}) |
| ev3_059 | 5.0\|3.40\|9.0\|sira\|0.70\|kiremit\|false | 14/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.996, 'z_y': 1.052}) |
| ev3_063 | 5.0\|5.80\|10.0\|sira\|0.00\|kiremit\|false | 45/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.99, 'z_y': 1.061}) |
| ev3_064 | 5.0\|5.80\|10.0\|sira\|0.70\|kiremit\|false | 43/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.01, 'z_y': 1.088}) |
| ev3_064 | 5.0\|5.80\|10.0\|sira\|0.70\|kiremit\|false | 44/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.01, 'z_y': 1.088}) |
| ev3_067 | 5.0\|5.80\|7.0\|sira\|0.70\|duz\|false | 55/sira~dam | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.041, 'z_y': 1.042}) |
| ev3_067 | 5.0\|5.80\|7.0\|sira\|0.70\|duz\|false | 56/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.041, 'z_y': 1.042}) |
| ev3_067 | 5.0\|5.80\|7.0\|sira\|0.70\|duz\|false | 57/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.041, 'z_y': 1.042}) |
| ev3_068 | 5.0\|5.80\|7.0\|sira\|0.70\|kiremit\|false | 55/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.028, 'z_y': 1.087}) |
| ev3_068 | 5.0\|5.80\|7.0\|sira\|0.70\|kiremit\|false | 56/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.028, 'z_y': 1.087}) |
| ev3_068 | 5.0\|5.80\|7.0\|sira\|0.70\|kiremit\|false | 57/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.028, 'z_y': 1.087}) |
| ev3_071 | 5.0\|5.80\|9.0\|sira\|0.00\|kiremit\|false | 30/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.964, 'z_y': 1.043}) |
| ev3_072 | 5.0\|5.80\|9.0\|sira\|0.70\|kiremit\|false | 28/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.987, 'z_y': 1.071}) |
| ev3_072 | 5.0\|5.80\|9.0\|sira\|0.70\|kiremit\|false | 29/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.987, 'z_y': 1.071}) |
| ev3_074 | 5.0\|8.50\|10.0\|sira\|0.70\|kiremit\|false | 61/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.013, 'z_y': 1.043}) |
| ev3_074 | 5.0\|8.50\|10.0\|sira\|0.70\|kiremit\|false | 62/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.013, 'z_y': 1.043}) |
| ev3_074 | 5.0\|8.50\|10.0\|sira\|0.70\|kiremit\|false | 63/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.013, 'z_y': 1.043}) |
| ev3_084 | 6.0\|3.40\|7.0\|sira\|0.70\|kiremit\|false | 49/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.974, 'z_y': 1.009}) |
| ev3_084 | 6.0\|3.40\|7.0\|sira\|0.70\|kiremit\|false | 50/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.974, 'z_y': 1.009}) |
| ev3_084 | 6.0\|3.40\|7.0\|sira\|0.70\|kiremit\|false | 51/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.974, 'z_y': 1.009}) |
| ev3_093 | 6.0\|3.40\|9.0\|sira\|0.70\|duz\|false | 16/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.008, 'z_y': 0.954}) |
| ev3_093 | 6.0\|3.40\|9.0\|sira\|0.70\|duz\|false | 17/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.008, 'z_y': 0.954}) |
| ev3_093 | 6.0\|3.40\|9.0\|sira\|0.70\|duz\|false | 18/sira | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.008, 'z_y': 0.954}) |
| ev3_093 | 6.0\|3.40\|9.0\|sira\|0.70\|duz\|false | 18/sira~dam | GEÇTİ → model | 1 (oturtulmuş; kit oranı {'x_y': 1.008, 'z_y': 0.954}) |
| ev3_094 | 6.0\|3.40\|9.0\|sira\|0.70\|kiremit\|false | 16/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.989, 'z_y': 1.057}) |
| ev3_094 | 6.0\|3.40\|9.0\|sira\|0.70\|kiremit\|false | 17/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.989, 'z_y': 1.057}) |
| ev3_100 | 6.0\|5.80\|10.0\|sira\|0.70\|kiremit\|false | 34/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.028, 'z_y': 1.139}) |
| ev3_100 | 6.0\|5.80\|10.0\|sira\|0.70\|kiremit\|false | 35/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.028, 'z_y': 1.139}) |
| ev3_100 | 6.0\|5.80\|10.0\|sira\|0.70\|kiremit\|false | 36/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.028, 'z_y': 1.139}) |
| ev3_102 | 6.0\|5.80\|6.0\|sira\|0.70\|kiremit\|false | 1/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.932, 'z_y': 0.994}) |
| ev3_106 | 6.0\|5.80\|7.0\|sira\|0.00\|kiremit\|false | 60/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.958, 'z_y': 0.931}) |
| ev3_107 | 6.0\|5.80\|7.0\|sira\|0.70\|duz\|false | 58/sira~dam | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.08, 'z_y': 1.074}) |
| ev3_107 | 6.0\|5.80\|7.0\|sira\|0.70\|duz\|false | 59/sira~dam | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 1.08, 'z_y': 1.074}) |
| ev3_108 | 6.0\|5.80\|7.0\|sira\|0.70\|kiremit\|false | 58/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.963, 'z_y': 1.028}) |
| ev3_108 | 6.0\|5.80\|7.0\|sira\|0.70\|kiremit\|false | 59/sira | tutmadı → prosedürel | 1 (oturtulmuş; kit oranı {'x_y': 0.963, 'z_y': 1.028}) |

Yer → açık/kapalı (bugün):

| yer | durum | neden |
|---|---|---|
| v2 şehri (13, 23, 24, İstanbul gezisi; bağlamasız v2) | KAPALI (kural) | 299 (v, tip)'nin ~285'inde sondadan geçmiş model yok; mahalle dokusu evleri modelsiz |
| v2 hub bölümleri (6, 10h, 12b, 13, 23, 24 `byz_walls`) | KAPALI | ByzCity meydan evleri prosedürel (ya hep ya hiç) |
| 31o (`fallen31o`) | KAPALI | fallen_city evleri prosedürel |
| CityHouses / CityPlan (uzak şehir, Haliç, Galata görünüşü, Khalkedon) | KAPALI (prosedürel/Kit) | ev2 2/7 ölçü |
| ByzCity._house | KAPALI | ev2 0/4 |
| galata.gd | KAPALI | ev2 3/10 |
| fallen_city.gd, chapter31o yanık ev | KAPALI | ev2 4/6; oyun odası |
| petrion.gd | KAPALI | ev2 1/2; yangın odası |
| kum havuzu katalogu | prosedürel | `IstEvler.mesh` kullanır (değişmedi) |

## 3. Testler

TESTLER_YER

## 4. Başarım ve yükleme

BASARIM_YER

## 5. Hâlâ kötü olanlar

- ev3 kapsaması: 27 model yalnız sıra evleri; dükkân, kulübe, teras, kule, konak, han, fırın, demirci, ambar, Latin evi, harap sınıfları yok. Bölüm 24 dünyasında 8420 evin 340'ı model alabiliyor (EVMODEL=1).
- Sonda: 27 modelin yalnız 3'ü bütün üyelerinde geçiyor. En sık tutmayan: üst kat (çıkma) yüzü (22), kiremit sırtı (19; ör. ev3_022/038/068/072/102 sırtı +1,3 m: model sırtı çarpışmadan çok yüksek), zemin kat cephesi (18; ör. ev3_020 +0,44), saçak (13), sundurma (aynı sınıfın sundurmalı üyesinde modelde sundurma yok).
- Sınıf anahtarında sundurma yok (tohuma bağlı): aynı sınıfın üyeleri sundurmalı/sundurmasız olabilir; tek model ikisini birden karşılayamaz.
- Ayna (Hedef 4) yapılmadı; sınıf başına tek modelde ardışık aynı ev kalıyor (ton farkı var).
- 200–430 m prosedürel katman dokusuz tek yüzey (lod2) — dokulu orta ağ 64 m hücrede çizim bütçesini aşıyordu (+200…+270). Renk kuralı ölçümle tutuyor.
- `_cell_up` en uzun dilim önce de 6 ms üstünde (13,7 ms); model katmanı kurulum maliyeti açılışta (1–3 sn, 8420 örnek; 340 örnekle 0,12 sn).
- Hub bölümlerinde (24 dahil) v2 evlerinin modele geçmesi ByzCity meydan evlerinin modeline bağlı (§6).
- `IstSehir._houses` (eski CityPlan listesinin v2 tarzı evleri; Bölüm 24'te ~4400 ev, çoğu uzakta) model eşlemesine bağlanmadı.

## 6. "Model iste" listesi

### 6a. v2 sınıfları: modeli yok ya da modeli sondadan geçmedi (Bölüm 24 dünyası, EVMODEL=1 koşusu)

Tarif: sınıfın temsilci prosedürel evi (`tests/_model/ev_kare.gd`) "aynı biçim, gerçekçi", oturtulmuş (taban ortası, cephe +z, prosedürel AABB). Neden: v2 bayrağı bütün sınıflar kaplanınca açılır.

| sınıf (cephe\|saçak\|derin\|tip\|over\|çatı\|merdiven) | (v, tip) | ev sayısı (Bölüm 24 dünyası) |
|---|---|---|
| 4.0\|2.2\|5.0\|kulube\|0.0\|kiremit\|- | 70/kulube 71/kulube | 1042 |
| 5.0\|3.4\|6.0\|sira\|0.7\|kiremit\|- | 46/sira 47/sira | 464 |
| 4.0\|2.2\|5.0\|kulube\|0.0\|duz\|- | 72/kulube | 461 |
| 5.0\|3.4\|6.0\|teras\|0.0\|teras\|m | 46/teras 47/teras 48/teras | 349 |
| 6.0\|5.8\|7.0\|dukkan\|0.7\|kiremit\|- | 58/dukkan 59/dukkan 60/dukkan | 316 |
| 5.0\|3.4\|6.0\|dukkan\|0.7\|kiremit\|- | 46/dukkan 47/dukkan 48/dukkan | 252 |
| 4.0\|3.4\|8.0\|sira\|0.7\|kiremit\|- | 7/sira 8/sira 9/sira | 248 |
| 4.0\|5.8\|8.0\|sira\|0.7\|kiremit\|- | 25/sira 26/sira 27/sira | 245 |
| 5.0\|5.8\|7.0\|sira\|0.7\|kiremit\|- | 55/sira 56/sira 57/sira | 226 |
| 7.0\|3.4\|7.0\|dukkan\|0.7\|kiremit\|- | 52/dukkan 53/dukkan 54/dukkan | 182 |
| 6.0\|3.4\|7.0\|teras\|0.0\|teras\|m | 49/teras 50/teras 51/teras | 180 |
| 5.0\|3.4\|8.0\|teras\|0.0\|teras\|m | 10/teras 11/teras 12/teras | 176 |
| 6.0\|5.8\|9.0\|dukkan\|0.7\|kiremit\|- | 31/dukkan 32/dukkan 33/dukkan | 171 |
| 6.0\|3.4\|7.0\|sira\|0.7\|kiremit\|- | 49/sira 50/sira 51/sira | 154 |
| 6.0\|3.4\|7.0\|dukkan\|0.7\|kiremit\|- | 49/dukkan 50/dukkan | 133 |
| 5.0\|3.4\|9.0\|teras\|0.0\|teras\|m | 13/teras 14/teras 15/teras | 132 |
| 7.0\|3.4\|7.0\|teras\|0.0\|teras\|m | 52/teras 53/teras 54/teras | 132 |
| 6.0\|3.4\|9.0\|teras\|0.0\|teras\|m | 16/teras 17/teras 18/teras | 130 |
| 6.0\|3.4\|9.0\|dukkan\|0.7\|kiremit\|- | 16/dukkan 17/dukkan 18/dukkan | 122 |
| 6.0\|5.8\|7.0\|sira\|0.7\|kiremit\|- | 58/sira 59/sira | 120 |
| 7.0\|5.8\|10.0\|dukkan\|0.7\|kiremit\|- | 37/dukkan 38/dukkan 39/dukkan | 117 |
| 5.0\|3.4\|8.0\|sira\|0.7\|kiremit\|- | 10/sira 11/sira | 114 |
| 6.0\|5.8\|9.0\|sira\|0.7\|kiremit\|- | 31/sira 32/sira 33/sira | 100 |
| 8.0\|5.8\|11.0\|dukkan\|0.7\|kiremit\|- | 40/dukkan 41/dukkan 42/dukkan | 99 |
| 7.0\|3.4\|7.0\|sira\|0.7\|kiremit\|- | 52/sira 53/sira | 94 |
| 5.0\|5.8\|9.0\|sira\|0.7\|kiremit\|- | 28/sira 29/sira | 90 |
| 7.0\|3.4\|10.0\|teras\|0.0\|teras\|m | 19/teras 20/teras 21/teras | 89 |
| 7.0\|3.4\|10.0\|sira\|0.7\|kiremit\|- | 19/sira 20/sira 21/sira | 88 |
| 6.0\|5.8\|10.0\|sira\|0.7\|kiremit\|- | 34/sira 35/sira 36/sira | 84 |
| 6.0\|3.4\|9.0\|sira\|0.7\|kiremit\|- | 16/sira 17/sira | 82 |
| 8.0\|3.4\|10.0\|dukkan\|0.7\|kiremit\|- | 22/dukkan 23/dukkan 24/dukkan | 82 |
| 8.0\|3.4\|10.0\|teras\|0.0\|teras\|m | 22/teras 23/teras 24/teras | 80 |
| 7.0\|3.4\|10.0\|dukkan\|0.7\|kiremit\|- | 19/dukkan 20/dukkan | 77 |
| 5.0\|3.4\|9.0\|sira\|0.7\|kiremit\|- | 13/sira 14/sira | 73 |
| 6.0\|5.8\|10.0\|dukkan\|0.7\|kiremit\|- | 34/dukkan 35/dukkan | 72 |
| 6.0\|3.4\|7.0\|dukkan\|0.0\|duz\|- | 51/dukkan | 68 |
| 7.0\|5.8\|10.0\|sira\|0.7\|kiremit\|- | 37/sira 38/sira 39/sira | 66 |
| 5.0\|5.8\|10.0\|sira\|0.7\|kiremit\|- | 43/sira 44/sira | 66 |
| 6.0\|5.8\|7.0\|sira\|0.0\|kiremit\|- | 60/sira | 65 |
| 7.0\|3.4\|7.0\|sira\|0.7\|duz\|- | 54/sira | 63 |
| 6.0\|5.8\|10.0\|dukkan\|0.0\|kiremit\|- | 36/dukkan | 60 |
| 8.0\|5.8\|11.0\|sira\|0.7\|kiremit\|- | 40/sira 41/sira 42/sira | 53 |
| 4.0\|3.4\|8.0\|dukkan\|0.7\|kiremit\|- | 7/dukkan 8/dukkan | 51 |
| 4.0\|3.4\|8.0\|teras\|0.0\|teras\|m | 7/teras 8/teras 9/teras | 43 |
| 5.0\|5.8\|9.0\|sira\|0.0\|kiremit\|- | 30/sira | 40 |
| 8.0\|3.4\|10.0\|sira\|0.7\|kiremit\|- | 22/sira 23/sira | 38 |
| 5.0\|3.4\|6.0\|harap\|0.7\|kiremit\|- | 46/harap 47/harap 48/harap | 38 |
| 5.0\|5.8\|10.0\|sira\|0.0\|kiremit\|- | 45/sira | 36 |
| 4.0\|3.4\|8.0\|dukkan\|0.7\|duz\|- | 9/dukkan | 28 |
| 7.0\|8.5\|12.0\|dukkan\|0.7\|kiremit\|- | 67/dukkan 68/dukkan 69/dukkan | 27 |
| 7.0\|3.4\|10.0\|dukkan\|0.0\|duz\|- | 21/dukkan | 25 |
| 6.0\|3.4\|7.0\|firin\|0.0\|kiremit\|- | 49/firin 51/firin | 25 |
| 7.0\|3.4\|7.0\|demirci\|0.0\|duz\|- | 52/demirci 54/demirci | 25 |
| 7.0\|3.4\|7.0\|firin\|0.0\|duz\|- | 52/firin 54/firin | 25 |
| 6.0\|3.4\|7.0\|demirci\|0.0\|kiremit\|- | 49/demirci 51/demirci | 22 |
| 8.0\|3.4\|10.0\|sira\|0.7\|duz\|- | 24/sira | 20 |
| 6.0\|8.5\|11.0\|dukkan\|0.7\|kiremit\|- | 64/dukkan 65/dukkan | 20 |
| 10.0\|5.8\|12.0\|konak\|0.7\|kiremit\|- | 79/konak 80/konak | 20 |
| 6.0\|3.4\|9.0\|demirci\|0.0\|duz\|- | 16/demirci 18/demirci | 18 |
| 4.0\|3.4\|8.0\|harap\|0.7\|kiremit\|- | 7/harap 8/harap 9/harap | 18 |
| 4.0\|5.8\|8.0\|harap\|0.7\|kiremit\|- | 25/harap 26/harap 27/harap | 17 |
| 6.0\|3.4\|9.0\|firin\|0.0\|duz\|- | 16/firin 18/firin | 16 |
| 5.0\|3.4\|6.0\|demirci\|0.0\|duz\|- | 46/demirci 48/demirci | 15 |
| 6.0\|8.5\|11.0\|dukkan\|0.0\|kiremit\|- | 66/dukkan | 15 |
| 7.0\|3.4\|10.0\|firin\|0.0\|kiremit\|- | 19/firin 21/firin | 14 |
| 5.0\|3.4\|6.0\|firin\|0.0\|duz\|- | 46/firin 48/firin | 14 |
| 6.0\|3.4\|7.0\|demirci\|0.0\|duz\|- | 50/demirci | 14 |
| 5.0\|5.8\|7.0\|harap\|0.7\|kiremit\|- | 55/harap 56/harap 57/harap | 14 |
| 5.0\|8.5\|10.0\|sira\|0.7\|kiremit\|- | 61/sira 62/sira 63/sira | 14 |
| 8.0\|3.4\|10.0\|firin\|0.0\|duz\|- | 22/firin 24/firin | 13 |
| 5.0\|5.8\|10.0\|harap\|0.7\|kiremit\|- | 43/harap 44/harap 45/harap | 13 |
| 10.0\|5.8\|12.0\|konak\|0.0\|kiremit\|- | 81/konak | 13 |
| 5.0\|3.4\|8.0\|dukkan\|0.7\|kiremit\|- | 10/dukkan 11/dukkan 12/dukkan | 12 |
| 5.0\|3.4\|8.0\|harap\|0.7\|kiremit\|- | 10/harap 11/harap 12/harap | 11 |
| 6.0\|3.4\|7.0\|kule\|0.0\|mazgal\|m | 49/kule 50/kule 51/kule | 11 |
| 6.0\|5.8\|7.0\|harap\|0.7\|kiremit\|- | 58/harap 59/harap 60/harap | 11 |
| 6.0\|3.4\|9.0\|firin\|0.0\|kiremit\|- | 17/firin | 10 |
| 7.0\|3.4\|10.0\|demirci\|0.0\|duz\|- | 20/demirci | 10 |
| 5.0\|3.4\|6.0\|demirci\|0.0\|kiremit\|- | 47/demirci | 10 |
| 5.0\|5.8\|7.0\|latin\|0.0\|kiremit\|- | 55/latin 56/latin 57/latin | 10 |
| 5.0\|8.5\|10.0\|latin\|0.0\|kiremit\|- | 61/latin 62/latin 63/latin | 10 |
| 7.0\|3.4\|10.0\|demirci\|0.0\|kiremit\|- | 19/demirci 21/demirci | 9 |
| 5.0\|5.8\|9.0\|harap\|0.7\|kiremit\|- | 28/harap 29/harap 30/harap | 9 |
| 7.0\|5.8\|10.0\|harap\|0.7\|kiremit\|- | 37/harap 38/harap 39/harap | 9 |
| 6.0\|3.4\|7.0\|harap\|0.7\|kiremit\|- | 49/harap 50/harap 51/harap | 9 |
| 7.0\|3.4\|7.0\|firin\|0.0\|kiremit\|- | 53/firin | 9 |
| 6.0\|5.8\|7.0\|latin\|0.0\|kiremit\|- | 58/latin 59/latin 60/latin | 9 |
| 7.0\|8.5\|12.0\|kule\|0.0\|mazgal\|m | 67/kule 68/kule 69/kule | 9 |
| 7.0\|8.5\|12.0\|sira\|0.7\|kiremit\|- | 67/sira 68/sira 69/sira | 9 |
| 5.0\|3.4\|6.0\|firin\|0.0\|kiremit\|- | 47/firin | 8 |
| 6.0\|3.4\|7.0\|firin\|0.0\|duz\|- | 50/firin | 8 |
| 7.0\|3.4\|7.0\|demirci\|0.0\|kiremit\|- | 53/demirci | 8 |
| 5.0\|5.8\|10.0\|latin\|0.0\|kiremit\|- | 43/latin 44/latin 45/latin | 7 |
| 6.0\|8.5\|11.0\|kule\|0.0\|mazgal\|m | 64/kule 65/kule 66/kule | 7 |
| 4.0\|3.4\|8.0\|demirci\|0.0\|kiremit\|- | 7/demirci 9/demirci | 7 |
| 4.0\|3.4\|8.0\|firin\|0.0\|kiremit\|- | 7/firin 9/firin | 7 |
| 12.0\|5.8\|12.0\|konak\|0.0\|kiremit\|- | 84/konak | 7 |
| 5.0\|3.4\|9.0\|harap\|0.7\|kiremit\|- | 13/harap 14/harap 15/harap | 6 |
| 6.0\|3.4\|9.0\|demirci\|0.0\|kiremit\|- | 17/demirci | 6 |
| 8.0\|3.4\|10.0\|demirci\|0.0\|duz\|- | 22/demirci 24/demirci | 6 |
| 8.0\|3.4\|10.0\|demirci\|0.0\|kiremit\|- | 23/demirci | 6 |
| 4.0\|5.8\|8.0\|latin\|0.0\|kiremit\|- | 25/latin 26/latin 27/latin | 6 |
| 6.0\|5.8\|9.0\|harap\|0.7\|kiremit\|- | 31/harap 32/harap 33/harap | 6 |
| 6.0\|5.8\|9.0\|latin\|0.0\|kiremit\|- | 31/latin 32/latin 33/latin | 6 |
| 7.0\|3.4\|7.0\|harap\|0.7\|kiremit\|- | 52/harap 53/harap 54/harap | 6 |
| 12.0\|5.8\|12.0\|konak\|0.7\|kiremit\|- | 82/konak 83/konak | 6 |
| 8.0\|3.4\|10.0\|firin\|0.0\|kiremit\|- | 23/firin | 5 |
| 6.0\|5.8\|10.0\|harap\|0.7\|kiremit\|- | 34/harap 35/harap | 5 |
| 6.0\|5.8\|10.0\|latin\|0.0\|kiremit\|- | 34/latin 35/latin 36/latin | 5 |
| 7.0\|5.8\|10.0\|ambar\|0.0\|kiremit\|- | 37/ambar 38/ambar 39/ambar | 5 |
| 4.0\|3.4\|8.0\|demirci\|0.0\|duz\|- | 8/demirci | 5 |
| 5.0\|3.4\|9.0\|dukkan\|0.7\|kiremit\|- | 13/dukkan 14/dukkan | 4 |
| 6.0\|3.4\|9.0\|harap\|0.7\|kiremit\|- | 16/harap 18/harap | 4 |
| 7.0\|3.4\|10.0\|firin\|0.0\|duz\|- | 20/firin | 4 |
| 8.0\|3.4\|10.0\|harap\|0.7\|kiremit\|- | 22/harap 23/harap | 4 |
| 6.0\|8.5\|11.0\|latin\|0.0\|kiremit\|- | 64/latin 65/latin | 4 |
| 6.0\|8.5\|11.0\|sira\|0.7\|kiremit\|- | 64/sira 65/sira 66/sira | 4 |
| 4.0\|3.4\|8.0\|firin\|0.0\|duz\|- | 8/firin | 4 |
| 5.0\|3.4\|9.0\|dukkan\|0.7\|duz\|- | 15/dukkan | 3 |
| 7.0\|3.4\|10.0\|harap\|0.7\|kiremit\|- | 20/harap 21/harap | 3 |
| 8.0\|5.8\|11.0\|ambar\|0.0\|kiremit\|- | 40/ambar 41/ambar | 3 |
| 5.0\|3.4\|6.0\|kule\|0.0\|mazgal\|m | 46/kule 47/kule | 3 |
| 6.0\|5.8\|7.0\|sira\|0.7\|duz\|- | 58/sira~dam 59/sira~dam | 3 |
| 7.0\|8.5\|12.0\|latin\|0.0\|kiremit\|- | 67/latin 69/latin | 3 |
| 5.0\|3.4\|8.0\|firin\|0.0\|duz\|- | 10/firin 12/firin | 2 |
| 5.0\|5.8\|9.0\|latin\|0.0\|kiremit\|- | 28/latin 29/latin | 2 |
| 7.0\|5.8\|10.0\|latin\|0.0\|kiremit\|- | 38/latin | 2 |
| 8.0\|5.8\|11.0\|harap\|0.7\|kiremit\|- | 42/harap | 2 |
| 7.0\|3.4\|7.0\|kule\|0.0\|mazgal\|m | 52/kule 54/kule | 2 |
| 4.0\|3.4\|8.0\|kule\|0.0\|mazgal\|m | 7/kule 8/kule | 2 |
| 10.0\|5.8\|12.0\|han\|0.0\|kiremit\|- | 80/han 81/han | 2 |
| 5.0\|3.4\|8.0\|firin\|0.0\|kiremit\|- | 11/firin | 1 |
| 5.0\|3.4\|8.0\|demirci\|0.0\|duz\|- | 12/demirci | 1 |
| 5.0\|3.4\|9.0\|kule\|0.0\|mazgal\|m | 13/kule | 1 |
| 7.0\|3.4\|10.0\|kule\|0.0\|mazgal\|m | 20/kule | 1 |
| 8.0\|5.8\|11.0\|latin\|0.0\|kiremit\|- | 42/latin | 1 |
| 5.0\|3.4\|6.0\|ambar\|0.0\|kiremit\|- | 47/ambar | 1 |
| 7.0\|3.4\|7.0\|ambar\|0.0\|kiremit\|- | 54/ambar | 1 |

### 6b. Var olan ev3 modelleri: düzeltme (sonda tutmadı)

| model | (v, tip) | tutmayan ölçü (m; + model dışarıda/yukarıda) |
|---|---|---|
| ev3_010 | 4/sira | cephe 0.17, ust_kat 0.2 |
| ev3_020 | 7/sira | cephe 0.44, ust_kat -0.26 |
| ev3_020 | 8/sira | cephe 0.44, ust_kat -0.26 |
| ev3_020 | 9/sira | cephe 0.44, ust_kat -0.26 |
| ev3_022 | 0/sira | cephe -0.2, sacak 0.17, sirt 1.3, ust_kat -0.23 |
| ev3_026 | 25/sira | cephe 0.31, sacak 0.2, ust_kat 0.22 |
| ev3_026 | 26/sira | cephe 0.31, sacak 0.2, ust_kat 0.22 |
| ev3_026 | 27/sira | cephe 0.31, sacak 0.2, ust_kat 0.22 |
| ev3_037 | 47/sira~dam | ek yok |
| ev3_038 | 46/sira | cephe 0.18, sirt 1.29, ust_kat 0.23 |
| ev3_038 | 47/sira | cephe 0.18, ek yok, sirt 1.29, ust_kat 0.23 |
| ev3_047 | 11/sira~dam | ek yok |
| ev3_048 | 10/sira | cephe 0.25, ust_kat 0.3 |
| ev3_048 | 11/sira | cephe 0.25, ek yok, ust_kat 0.3 |
| ev3_058 | 15/sira | ek 0.1 |
| ev3_059 | 13/sira | cephe 0.28, ust_kat 0.36 |
| ev3_059 | 14/sira | cephe 0.28, ust_kat 0.36 |
| ev3_063 | 45/sira | sacak 0.4, sirt 0.7 |
| ev3_064 | 43/sira | ek yok, ust_kat -0.26 |
| ev3_064 | 44/sira | ust_kat -0.26 |
| ev3_067 | 55/sira~dam | ek yok |
| ev3_068 | 55/sira | ek yok, sirt 0.31 |
| ev3_068 | 56/sira | sirt 0.31 |
| ev3_068 | 57/sira | sirt 0.31 |
| ev3_071 | 30/sira | sacak 0.32, sirt 0.42 |
| ev3_072 | 28/sira | cephe 0.15, sacak 0.23, sirt 0.39 |
| ev3_072 | 29/sira | cephe 0.15, sacak 0.23, sirt 0.39 |
| ev3_074 | 61/sira | sirt 1.3 |
| ev3_074 | 62/sira | sirt 1.3 |
| ev3_074 | 63/sira | ek yok, sirt 1.3 |
| ev3_084 | 49/sira | ust_kat 0.24 |
| ev3_084 | 50/sira | ust_kat 0.24 |
| ev3_084 | 51/sira | ek yok, ust_kat 0.24 |
| ev3_094 | 16/sira | sirt 1.3, ust_kat 0.19 |
| ev3_094 | 17/sira | sirt 1.3, ust_kat 0.19 |
| ev3_100 | 34/sira | sacak 0.21 |
| ev3_100 | 35/sira | ek yok, sacak 0.21 |
| ev3_100 | 36/sira | sacak 0.21 |
| ev3_102 | 1/sira | cephe 0.4, sirt 1.3 |
| ev3_106 | 60/sira | cephe -0.27, sirt 0.44, ust_kat -0.32 |
| ev3_107 | 58/sira~dam | dam -0.18 |
| ev3_107 | 59/sira~dam | dam -0.18, ek yok |
| ev3_108 | 58/sira | sacak 0.29, sirt 1.3 |
| ev3_108 | 59/sira | ek yok, sacak 0.29, sirt 1.3 |

### 6c. YENI dışı ve özel yerler

| ad | ölçü | tarif | neden |
|---|---|---|---|
| mahalle dokusu çiftlik evi | 7 × 6 m, saçak 3,4 (teras ya da kulübe çatısı) | `mahalle_doku.gd` `ciftlik` (IstEvler.ev 7,0×6,0×3,4 "teras"/"kulube") | v2 ya hep ya hiç |
| mahalle dokusu bağ kulübesi | 4 × 4 m, saçak 2,2 | `kulube_bag` | v2 ya hep ya hiç |
| ByzCity meydan evi ×4 | cephe 5,5, derinlik 5 (+0,7 cumba), saçak 6,2 / 6,6 / 7,0 / 7,4, sırt +1,8 | `byz_city.gd:762` `_house`: taş zemin kat tuğla bantlı, sıvalı cumbalı üst kat, kiremit | hub bölümlerinde (6, 10h, 12b, 13, 23, 24) v2 model evleri buna bağlı |
| fallen_city evi (is/yanık/çökük) | cephe 5–7,5, derinlik 6, saçak 6–7,6 | `fallen_city.gd:159`; yanıkta çatısız | 31o |
| CityHouses ×7 | `city_houses.gd` VARIANTS (cephe 4–10, derinlik 6–8, 1–3 kat × 3,12) | Kit evi yerine | uzak şehir / Haliç (isteğe bağlı) |
