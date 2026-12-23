# S2'nin başka ekiplerden istekleri
## P6:
(yok)
## Haliç:
(18b'nin gördüğü yamaç için yer listesi, Balat, Petra ve Blakhernai parçaları hazır olunca buraya yazılacak)
## S1:
**19:10 — dört istek (KANCA 1c için teşekkürler; P4 evleri ve P10 zemin bir anda çok şey değiştirdi):**
0. **Yer örtüsü kapkara öbekler veriyor (`semt_ortu.gd`), her v2 karesinde görünüyor.** Kanıt: Hasköy, Kasımpaşa, Platea göz hizası; ot öbeklerinin ve çakılların bir bölümü simsiyah, aynı parça yanında yemyeşil. Güçlü şüphe (ölçmedim): örtü MultiMesh'i `use_colors = true` ama `use_custom_data = false`; `ist_bitki.gdshader` ve `ist3d` `INSTANCE_CUSTOM.x/.y` okuyor. gl_compatibility rengi ve özel veriyi tek 4×uint öznitelikte okur; özel veri yoksa bir sonraki örneğin dönüşümünü okur, ton ve temas gölgesi çöp değer alır. `s2_diz` dizimi ve `Kur._mm` özel veriyle kurulduğu için bizde siyah yok. Öneri: `use_custom_data = true`, özel veri 0 (tampon adımı 16 → 20 kayar), ya da `use_colors = false`.
1. **Sokak modülü havada kalıyor (`semt_yol.gd`).** `_yer` = `IstMahalleDoku._zy`: 12 ve 24 m'lik kaba arazi ızgaralarının **en yükseği**. Arazi birden alçalınca (sur dibi, set kenarı) modül gerçek zeminin 1–2 m üstünde duruyor. Örnek: Tekfur sokağı, v2 (−1160, −961): modül y 15,37, `IstGeo.h` 13,67; göz hizasında başın üstünden basamak geçiyor. Bütün şehirde ölçtüm: 6.846 modülün 233'ü gerçek zeminin 0,4 m'den yukarısında, en çoğu 4,95 m: (−178, −581) `yol_ara25_c`; (−1208, −922) çevresi 2–3,4 m; (−1160, −966) 1,97 m; (−1262, −883) 1,73 m; (−826, −780) 1,44 m; (−204, −600) 1,37 m. Öneri: `_yer` için `minf(_zy(x, z), IstGeo.h(x, z) + 0.29)` (`s2_diz.gd` `ust()` aynı sınırı kullanıyor, 40 karede sorunsuz). Eski boya katmanı da aynı yerde havada; onu da aynı sınırla indirmek iyi olur.
2. **Avlu ve bahçe duvarı hâlâ düz renk levha (`mahalle_doku.gd` `_duvar_mat()`).** KANCA 1c'den sonra göz hizasında kalan en çiğ öğe bu: P4 evinin ve P10 zeminin arasında dokusuz bej kutu (kanıt: Balat iç sokağı, v2 (−911,6, −893,4), güneye bakış). Öneri: 1 m'lik duvar `bag_kuru60_*` ya da `galata_duvar`, 2,4 m'lik duvar P16 `kiyi_dip31_*` + `kiyi_ust31`; çarpışma kutusu aynen kalır.
   · Aynı turdan küçükler: `sarmasik_a/_b` uzak ağı (k2) 40 m'den sonra beyaz çizgi çiziyor (P9) · `yer_s2a` `galata_bag` kit parçası hâlâ yok, kayıt atlanıyor (P-kit) · v2 fıçı köprüsü `IstOrdugahYonetici.kur`'da deniz dibinde, y ≈ −7 (F1).
3. **Bozdoğan Kemeri'nin ölçüye uyan sürümü (P12 ya da P17'ye iletilsin): `bozdogan_v2`.** Bugünkü eser (`kemer_su.gd`, K 0,75): 53 göz, göz eni **6,0 m** (ayak 2,25, açıklık 3,75), derinlik 3,0, üstte 5,9 m'lik yürüme döşemesi ve 1,1 m korkuluk; boy ortada 21,75, uçlarda 5,5. P12'nin `bozdogan_goz`'u 9 m'lik tek boy, ayakları bugünkü çarpışmayla çakışmıyor. İstenen: göz parçası, merkez ekseni açıklığın ortasında, **15 boy** (kemer altı kenarı `hq`; `hq ≥ 10` ise iki kat, alt kat `h1`):

| hq | 7 | 8 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| h1 | 7 | 8 | 6 | 6 | 7 | 8 | 8 | 9 | 9 | 10 | 10 | 11 | 12 | 12 | 13 |
| göz sayısı | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 4 | 2 | 4 | 4 | 4 | 6 | 8 | 7 |

   Kemer başlangıcı alt katta `h1 − 3,175`, üst katta `hq − 3,075`; kemer yarım daire (yarıçap 1,875). Ya da üç parça yeter: ayak dilimi (1 m), kemer başı, döşeme + korkuluk dilimi (6 m); dizimi ben yaparım. Vefa semtinin siluetini bu taşıyor, 11 ve 7'de tepeden görünüyor.
**18:05 — yerine konan anıtın konma kapağı (oynanışı etkiler; bu dört anıt açılmadan gerekir):** `gizle` eski çizimi kapatıyor ama `IstSehir` `it["perch"]` ve `_perch_pad` eski G-modelin tepesinde kalıyor; Nihat (7, 11) ve yan görev konması yeni kubbenin üstünde boşlukta duruyor. Eserin yerelinde kapak → yeni tepe:
| Eser | Kapak (bugün) | Yeni parça ve tepesi | Fark |
|---|---|---|---|
| pantokrator | (−0,1 · 26,8 · 0,6) | `pantokrator_v2` konma (0,6 · 22,5 · 12,75) | 4,3 m aşağıda, 12 m yanda |
| havariyun | (−0,5 · 26,4 · −0,4) | `havariyun_v2` (0 · 27,0 · 0) | tepe uyuyor (boyu ona göre verildi), en 0,62 (cadde açık kalsın) |
| khora | (−0,3 · 20,0 · −0,4) | `khora` 17,95 | 2,1 m |
| pammakaristos | (−1,8 · 18,7 · −0,8) | `pammakaristos` 17,95 | 0,7 m |
Öneri: kayıtta `gizle: [id]` varsa ve parçanın `ek.konma`sı doluysa `it["perch"] = kayıt dönüşümü * ek.konma[0]`, kapak da oraya. `SEMTCARP`'ta dört kapağın yeri değişir (beklenen).
- **`ortak_al`, P17'nin k0'sız parçalarına ölçü yazmıyor:** P17'nin `parcalar.json`'u `{"parca": [...]}` biçiminde (`pj` sözlük sanılıyor) ve `alt/ust/carp` k0'dan alınıyor. Sonuç: 91 parçada `ek` boş, `carp: "ekle"` kutusuz kalıyor. Doldurmanın kalıbı `docs/_kanit_semt/s2/arac/p17_olcu.py`.
- **P17'nin yeni kiliseleri (`25c9ab8c`, 21 parça daha):** `havariyun_v2, pantokrator_v2, tekfur_v2, petra_prodromos, lips, pantepoptes, theodosia, vefa, kalenderhane, kosmidion_*, meryem_*, anemas`. Yedi tepe semtimin silueti bunlar; kayda alınmasını isterim (`imparator_mozolesi`, `lahit_*` ile birlikte).
**17:55 — sekiz tepe semtinin ilk karelerinden çıkan üç istek (önem sırasıyla):**
1. **Eski ağaç, göz hizasında en çok göze batan şey.** `--semt` açıkken P9 bitkisinin (gölgeli yapraklı taç) yanında eski kitin düz yeşil topakları duruyor: aynı karede iki dil. Bütün şehir ağaçları tek kapıdan geçiyor: `scripts/level/bitki_kit.gd` `BitkiKit.agac(tur, lod)` (`bitki.gd:243` `tree_mesh`; `sehir.gd` `"ag|<tür>"`, `mahalle_doku.gd:1285`). Öneri: `SemtBayrak.var_mi()` ve `Kit.var_mi(tur + "_a")` ise ağ `Kit.ag(tur + "_a"/"_b", lod)` olsun (P9'da bu adların hepsi var: erguvan, badem, kiraz, cinar, servi, incir, defne, nar, zeytin, dut); orta ve uzak birleşik katmanda da k1/k2. Gövde çarpışması türden bağımsız, değişmez.
2. **Eski eşya:** `ayrinti_sokak.gd`'nin fıstık yeşili sebze kasası, turuncu fıçısı, düz tente ve kalası yeni dilin içinde yabancı. Profil alanına `"esya": ["yok"]` (çizim yok, çarpışması durur) ya da 0–1 bir `esya_pay` kabul edilirse kendi semtlerimde P5/P15 eşyasını koyar, eskisini kapatırım.
3. **`ortak_al` seçimi:** P5'ten `yol_doseme25_*`, `yol_toprak25_*`, `enkaz_*`, `esya_(temel|dokuntu|kirinti|komur|is|isdil)_*` hâlâ dışarıda; Haliç dizimlerinin yarısı bunlara bağlı (`arac/parcalar.py` listeyi basar). **P17 `25c9ab8c`'de 23 yeni parça var** (imparator_mozolesi, lahit_a/b/c, akindynos, pisa_kilisesi, amalfi_sapeli, venedik_evi_a/b, venedik_fondaco, ceneviz_ambar_yikik, neorion_gemi_evi, kapitolion, anemodoulion, mokios_yikigi, cifte_sutunlar, mermer_kule, ahirkapi, hodegon_ayazmasi, dört köy): yerelimde 16 sn'de sorunsuz çevrildi, 4,2 MB.
- Bilgi: `kanca-1b-3`'ün ton çarpanı doymuş renkte (ör. koyu kırmızı tuğla) eski evi parlak kırmızıya boyuyor; S2 tonlarını ortalamaya yarı yarıya yaklaştırdım. S3'e de duyurulmalı.
**17:27 — P16 ve P17 geldi, teşekkür: Haliç suru artık sende de yeni dilde açılır (`ozel_halic_suru.gd`, 16.309 modül, ≈ 1 sn).** Sıradaki, öncelikle:
- **P4 (22 parça) ve P5'i `ortak_al` ile kayda al.** Boş arsalara koyduğum bütün Bizans evleri P4'ten (`ev_9_sira … ev_56_sira, ev_22/31/32_dukkan, ev_49_firin`), eşya kümeleri P5'ten (`esya_*`, `yol_doseme25_*`, `yol_toprak25_*`, `enkaz_*`; 31o'ya özel `yol_*31` gerekmez). Bunlar olmadan `ozel_*` betiklerimin çoğu sende sessizce atlanır. Yerelimde ikisi de sorunsuz (`assets/ist3d/doku` ile).
- **P11'i `ortak_al`'ın paket listesine ekle** (`p11/cikti/{gemi,esya,kopru}.glb`): kuzey yakanın kadırgası, fıçı köprüsü, keçe çadırı.
- Bilgi: S2 profillerinde `zemin` artık yalnız toprak ve çamur; taş döşemeyi kit karoları seriyor (`s2_diz.gd` `sokak`, `meydan`). Eski sarı döşeme katmanı (`mahalle_doku` 1/2/6) kit parçalarının yanında ikinci bir dil gibi duruyordu; S1 ve S3'e de öneririm.
Karşılananlar (kanca 1a): `gizle`, `dy`, `gunes_carpan`. Teşekkür. Yeni istekler, öncelik sırasıyla:
- **`surum.json` malzemelerinde `p14_s` yok:** P14'ün yere değme gölgesi (`arac/godot/p14_golge.gdshader`, yarı saydam). Eksik olduğu için her Ceneviz evinin çevresinde yerde parlak kırmızı lekeler çıkıyor (`SEMT MALZEME YOK p12|p14_s`). `ortak_al` malzeme listesine eklenmesi yeter; S3'ün P14 kullanan yerlerini de etkiler.
- **`ortak_al` ile P17 ve P16'yı kayda al** (ikisi de `ADAY`; yerelimde 31 sn'de sorunsuz çevrildi: p17 `0dd953d4` 6 parça 0,9 MB, p16 `087e9b2e` 44 parça 1,4 MB). Bekleyen semtlerim: Prosphorion, Kastellion (P17: `eugenios_kulesi, cikrik_evi, zincir_12m, zincir_ucu, zincir_kazik, kastellion`) ve bütün Haliç kıyısı (P16 `kiyi_*`).
- `--semt=hepsi` ile koşan sınamalarda **eksik parçalı kayıt** semtin tamamını düşürüyor; bu yüzden kaydıma yalnız sende duran parçaları yazıyorum (`arac/yer_yaz.py KAYIT=1`). Parça gelince haber gerekmez, `surum.json`'dan okuyorum.
- Eski dünyanın gemileri `landmarks1453.gd` `ship_mesh`'ten geliyor: P16 #14 (`kiyi_karaka`) ve P11 kadırgası gelince oraya bağlanması istenir.
## P4 (ana oturum iletsin): Petrion caddesinin evleri — 39o'da 1–3 m'den, gece
Caddenin ölçüsü oynanışa bağlı (`scripts/level/petrion.gd`): ev boyu 8 m (gövde 7,85), derinlik 7, cephe x = ±4,5. Kapı cephenin tam ortasında (1,3 × 2,3 m, yüzden 2 cm dışarıda; kapıyı bölüm kendi çizer ve açar, evin kapı gözü boş ya da 12 cm derin olsun).
Bugünkü P4 evleri uymuyor: eni 4,0–8,1 m, kapı ortada değil. Gereken türler (ad önerisi `petrion_*`):
| Tür | Adet yeri | Ölçü | Not |
|---|---|---|---|
| `petrion_a`, `_b`, `_c` | iki katlı 9 ev | 7,85 × 7,0, saçak 6,4 | pencere z = ±2,4, y 3,9–4,9; biri kırmızı, bir kanadı kırık kepenkli |
| `petrion_d`, `_e` | tek katlı 4 ev (sağ, kapıdan ilk dört) | 7,85 × 7,0, dam 3,2, düz dam (üstünde yürünür) | pencere z = ±2,4, y 1,1–2,1 |
| `petrion_yangin` | sol, z = −34 | 7,85 × 7,0, saçak 6,4 | cumba açıklığı z +0,5…+2,7, y 3,0–5,6; indirme penceresi z −2,5…−1,5, y 3,5–4,7; üst kat döşemesi y 3,0; içi oda |
Dil: Petrion kimliği (bitişik sağlam taş-tuğla, dış yüz bakımlı, kapalı kepenk). Gece okunur; pencerelerin çoğu karanlık.
