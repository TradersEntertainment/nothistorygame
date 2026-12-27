**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/ev29`) göndermek önceden onaylıdır.**

# G29 (Opus): Şehir evleri gerçek modellerle (Tripo ev kiti)

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/ist2-birlesik` f5bbf0f74** (0.99.135 + G27 karakterleri + G26b mekânları + GModel korumaları; 0.99.136 adayı; G28 eşyaları birleşik dala sonra gelir, gerekirse birleştir). Kendi dalın: `wip/ev29` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`).

## Neden
- Sahibinin isteği (1 Aralık): "her şey artık Tripo sayesinde gerçek", "tam bir AA çalışma", "GÖRSEL İNDİRİM YASAK". Kişiler, eşyalar, anıtlar ve mekânlar gerçekçi modellere geçiyor. Şehrin binlerce evi hâlâ prosedürel kutu kiti (`IstEvler`); gerçekçi kişilerin yanında oyuncak gibi duruyor (iki üslup).
- Ev kiti üretildi ve paketlendi: 32 model, 1453 paleti (soluk kireçtaşı, solgun tuğla bandı, kızıl-kahve kiremit), `IstEvler`'in tipleriyle bire bir (sıra ev, dükkânlı ev, kule ev, kulübe, avlulu konak, han, fırın, demirci, ambar, Latin evi, harap, yanık, teras/düz dam).

## Girdiler (paket dalı `wip/gmekan-paket`; her faz başında `git fetch` + birleştir; izlenmeyen `.import/.uid` çakışırsa yalnız çakışan yerel dosyaları sil)
- **`ev3` kiti (v2 şehri için asıl girdi; dalga dalga gelir):** `assets/models/g/ev3/ev3_NNN.glb`, katalog kategori `ev3`. Her model şehrin bir ev SINIFINDAN türetildi:
  - sınıf = (cephe L, saçak H, derinlik D, taban tip, `over`, `cati`, `merdiven`) — `IstEvler.dims(v)` + `IstEvler.plan(...)`; çarpışma (`shapes`) bu alanlarla belirlenir;
  - üretim: sınıfın temsilcisi (v, tip) şehirdeki gibi (`IstSehir.v2 = true`) `IstEvler.mesh(v, tip, 0)` ile çekildi (`tests/_model/ev_kare.gd`, bu dalda yok, paketle gelir), resim "aynı biçim, gerçekçi" dönüştürüldü, 3B'ye çevrildi;
  - **oturtulmuş:** model, temsilci prosedürel evin AABB'sine eksen başına oturtuldu (Blender); köken ve eksenler oyunun ev yereli: taban ortası, zemin y≈0, cephe +z. Yani evin `xf`'iyle ölçek 1, dönüş 0 konur;
  - katalog alanları: `sinif` (anahtar metni), `uyeler` ([[v, tip], …]: bu modelin kullanılacağı bütün örnekler), `kaynak_v`, `kaynak_tip`, `aabb` (prosedürel AABB: konum + boyut), `oran` (oturtmada eksen başına düzeltme; 1,00'dan uzak olanlar raporlanır), `durum`;
  - kapsam: v2 önbelleğinde görülen 363 (v, tip) → 171 sınıf; şehirde kullanılan ama listede olmayan (v, tip) çıkarsa raporla ("model iste": v, tip, sınıf, sayı).
  - Kıyas sayfaları (prosedürel | model, aynı açılardan) paket dalıyla `docs/_ajan/ev3/` altında gelir.
- **`ev2` kiti (32 serbest model):** `assets/models/g/ev2/*.glb`, katalog `ev2` (`gercek` taban m, `kat`, `tur`, `istem`). Oranları istemdeki ölçüyü TUTMUYOR (ölçüm: kısa kenar −%26..+%94, boy −%22..+%134). v2 şehrinde kullanılmaz; yalnız eski dünya ve özel yerlerde (Hedef 6), oturduğu yerde.
- `GModel` (`scripts/world/gmodel.gd`): `coklu` (hücreli MultiMesh), `on_yukle`, ton/doygunluk. İmzalarına dokunma.

## Evler oyunda nerede (başlangıç haritası; Faz 0'da tamamla)
- **v2 şehri (en önemli; 13, 23, 24, 31o, hub bölümleri ve İstanbul gezisi):** `IstSehir` ev hücreleri `sehir.gd` `_mesh_for` → `IstEvler.mesh(v, tip, lod)`, çarpışma `IstEvler.shapes(v, tip)`; varyant tablosu `evler.gd` `YENI` ([cephe, derinlik, kat] × 3 biçim) ve eski `CityHouses` ölçüleri; `plan()`, disk önbelleği `_ob_mesh_oku/_ob_mesh_yaz`.
- Sokak ve mahalle dokusu: `sokak.gd`, `mahalle_doku.gd` (`IstEvler.ev(...)` doğrudan), `halic_mahalle.gd`, `guneybati.gd`, `cati.gd` (çatı parçaları "c_*").
- Gece pencere ışıkları ve sokak hayatı: `hayat_uzak_isik.gd`, `hayat_yakin.gd`, `hayat_veri.gd` (`IstEvler.plan` / `pencere_y` ile pencere ve kapı noktaları).
- Eski dünya: `scripts/world/city_houses.gd` (`CityHouses.build`) + `city_plan.gd` (`SiegeField` uzak şehri, `galata_view.gd`), `scripts/level/byz_city.gd` `_house` (hub meydanı, 6/7/10h/12b/13), `galata.gd` (Latin evleri), `fallen_city.gd` (31o yanık/harap evler), `petrion.gd`, `horn_world.gd`.
- Kum havuzu kataloğu `scripts/kum/katalog.gd` (`IstEvler.mesh/shapes` kullanır; aynı sonuç ona da geçer).

## Hedef
1. **Model eşlemesi (v2).** Her (v, tip) → katalogda `uyeler` listesinde olduğu `ev3` modeli; ölçek 1 (oturtulmuş). Bir (v, tip) birden çok modelde varsa (sonraki dalgalarda ikinci model gelebilir) seçim örnek konumundan tohumla. Listede olmayan (v, tip): aynı sınıf anahtarlı model; o da yoksa en yakın sınıf yalnız `over`, `cati`, `merdiven` aynıysa ve eksen başına fark ±%8 içindeyse; yoksa prosedürel + raporda "model iste".
2. **Oyun aynı kalır.** Çarpışma (`shapes`) ve tırmanma yükseklikleri (evler.gd başlığı: basamak 0,40; sundurma/saçak 2,2; saçak 3,4 / 5,8 / 8,4; teras korkuluğu 1,0) değişmez. Görünen model buna oturur:
   - Yürünen üst yüzeyler (dam, teras, sundurma, saçak tutamağı) ile çarpışma üstü farkı ≤ 8 cm; cephe düzlemi ile çarpışma yüzü farkı ≤ 15 cm (sonda karesi ve ölçüm satırı: `tests/_mekan26b/sonda.tscn` kalıbı).
   - Tutmuyorsa: çarpışmayı değil eşlemeyi değiştir (başka model ya da o varyant prosedürel).
   - Oyuncu modelin içinden geçmez, görünmez duvara çarpmaz; kapı ve pencere nişi düzlemin önüne taşan çarpışma yok.
3. **Işıklar ve hayat noktaları modele uyar.** Gece pencere ışıkları, kapı önü noktaları, duvar kandilleri modelin gerçek pencere/kapı yerlerinde (model başına ölçülmüş pencere/kapı tablosu). Havada asılı ya da duvarın ortasında parlayan ışık kalmaz. Ölçülemeyen modelde ışık kurulmaz, raporlanır.
4. **Çeşit.** 32 model binlerce evde: komşu iki ev özdeş olmaz (aynı sokak cephesinde aynı model ardışık değil); ayna (x) ve örnek başına hafif ton farkı (MultiMesh örnek rengi ya da ton parametresi, palet içinde ±%5). Prosedürel ekler (sundurma, sandık, merdiven, tente, ağaç) modelle çakışmıyorsa korunur; çakışan ek kurulmaz.
5. **Ayrıntı katmanları ve başarım.**
   - Yakın (lod 0) ve orta (lod 1): model (`coklu`, hücreli MultiMesh; orta katta `generate_lods` ya da azaltılmış ağ).
   - Uzak (lod 2): prosedürel düz renkli kütle kalabilir, ama GÖRÜNEN rengi modelin ortalama rengiyle aynı (evler.gd renk kuralı; ΔRGB ≤ %6, gündüz ve gece aynı karede ölçülür). Yakından uzağa geçişte sıçrama yok.
   - Bütçe (bölüm başına, önce|sonra): çizim çağrısı ≤ önce + %15, üçgen ≤ 2×, video belleği ≤ önce + 300 MB; yükleme süresi önceden kötü değil, `YUKLEMEAUDIT_KESIN` 0. Disk önbelleği anahtarı modeli de içerir (eski önbellek yanlış ev göstermesin).
6. **Eski dünya ve özel yerler.** `CityHouses`/`CityPlan` evleri (uzak şehir, Galata görünüşü), `ByzCity._house` (hub meydanı sıra evleri), `galata.gd` (Latin evleri), `fallen_city.gd` (31o: yanık/harap modelleri), `petrion.gd`, `horn_world.gd` aynı eşlemeyle. Ya hep ya hiç: aynı karede yarısı model yarısı kutu ev olmaz; olacaksa o yer prosedürel kalır ve raporlanır.
7. **Varsayılan.** Kabul edilen yer varsayılan AÇIK (yer başına bayrak; `GMODEL=0` hepsini kapatır, eski prosedürel kit bozulmadan çalışır). Son raporda yer → açık/kapalı tablosu.

## Dışında
- Surlar ve kuleler (G26c: `surlar*.gd`, `sur_*`, `deniz_set.gd`, `blak_set.gd`, `galata_sur.gd`, `eski_sur.gd`), anıtlar ve mekânlar (G26b/c), karakterler (G27, `scripts/npc/`), Tolga'nın eşyaları (G28: `scripts/player/`, `Items.build`, `cannon_crew.gd`): dokunma.
- `sehir.gd` ortak dosya (G26c uzak sur hücrelerinde çalışabilir): ev dışı satırlara dokunma, değişikliği küçük tut; asıl iş `evler.gd`, `city_houses.gd` ve yeni dosyalarda.
- `assets/models/g/` altında üretim yok; Tripo ya da başka model üretimi yasak. Gereken model benden: "model iste" satırı (ad, ölçü, tarif, neden).
- Replik, ses, müzik, denge ve bölüm akışı değişmez.

## Kanıt (tam boy kareler, `docs/_kanit_ev29/kare/`)
- Önce/sonra aynı açıdan:
  - v2 sokağı göz hizasında (1,6 m) ve 0,5 m yakından cephe; köşe başı; yamaç (kaide);
  - 70 m tepeden mahalle (özdeş kopya ve dizilim);
  - 300 m uzaktan şehir (lod geçişi, renk);
  - gece aynı sokak (pencere ışıkları);
  - hub meydanı (6, 13), Galata (27), 31o yanık ev sokağı, 24 Ayasofya yolu, 23, 43o drone bakışı (`WALLS_AT`).
- Sonda kareleri: dam/teras/sundurma üstünde duran oyuncu; tırmanma noktası (saçağa tutunma).
- Gerçekçi karakterle aynı karede (GDERI=1): kapı, pencere ve kat yüksekliği insana göre doğru.
- `sahip_*`: sahibine 10 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS. Sözleşme altılısı birebir: SURSOZLESME 13/8, SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837.
- Ev bölümleri bütün çeşitleriyle ×2 (`MAXFPS=20`): 6, 7, 8y, 10h, 12b, 13, 17o, 21o, 23, 24, 26, 27, 31o, 41o, 42b, 43o ve İstanbul gezisi; CITYCHECK 24/31o, STREETCHECK, ISTBOS %0, FLIGHTCHECK, WALKCHECK, MAPCHECK, ZFIGHT 0.
- Tam paket `tests/run_tests.sh` dört parça (GDERI=0) ve `GMODEL=0` ile ev bölümleri ×1 (eski kit). Fail 0, denetim 0 (`VISAUDIT`, `WALKTHRU`, `ZFIGHT`, `GORUNMEZZEMIN`).
- Başarım: bölüm başına çizim, üçgen, video belleği, yükleme süresi (soğuk ve ılık önbellek) önce|sonra tablosu.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL; TARİH (1453; Galata'da Ceneviz evleri).
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretim isteği; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma, ölçüt gevşetme.
- Uzun koşuları arka planda başlatıp turunu bitirme: sonucu alana dek aynı turda kal ya da her fazın sonunda durum.md'ye yaz ve gönder (önceki yardımcıların turları yarıda kesilince durdu; yazılmamış iş kaybolur).

## Fazlar (her biri `docs/_kanit_ev29/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: paket birleştirme; evlerin haritası (yer → kurucu → varyantlar → sayı); model ölçü tablosu (`olcum.md`: gerçek en/derin/boy, kapı yüzü, saçak/dam/teras yüksekliği, pencere ve kapı noktaları); varyant → model eşleme tablosu (eksen çarpanları); pilot planı.
- A: pilot (v2'de tek mahalle, ör. 24 Ayasofya yolu ya da 13 hub çevresi) + kanıt + sonda + başarım.
- B: bütün v2 şehri + mahalle dokusu + gece ışıkları.
- C: eski dünya ve özel yerler (CityHouses/CityPlan, ByzCity meydanı, Galata, 31o, Petrion, Haliç).
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G29 durum: BİTTİ`.

## Rapor (`docs/_kanit_ev29/rapor.md`)
1. Hedef tablosu (madde → sonuç → kare).
2. Varyant → model → ölçek tablosu; yer → açık/kapalı.
3. Testler.
4. Başarım ve yükleme.
5. Hâlâ kötü olanlar.
6. "Model iste" listesi (ad, ölçü, tarif, neden).

## Süre
1,5–2 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

1. **Sorun:** `ev2` modellerinin oranı istem ölçüsünü tutmuyor (32'nin 32'si en az bir eksende ±%12 dışında). **Düzeltme:** v2 şehri yalnız `ev3` (oturtulmuş, sınıftan türetilmiş) kullanır; `ev2` yalnız Hedef 6'da ve Faz 0 ölçümünde ±%12 tutan yerde.
2. **Sorun:** v2'de evler MultiMesh değil; üç katman hücre başına birleşik tek ağ: yakın `_cell_up`→`_merge_groups` (`sehir.gd:1024`, 3852; 48 m), orta `_layers2` (3835; 144 m hücre, 70–430 m, açılışta bütün şehir), uzak tek yüzey (3787-3811). `_mm` yalnız ağaç/eski yol (992). 8,3–9,2 bin ev × ~4 bin üçgen orta katmanda birleşirse ~35 M üçgen belleğe kopyalanır. **Düzeltme:** "`mesh(v,tip,lod)` modeli döndürsün" yolu YASAK. `_mergeable("ev|…")` model açıkken false; model evler yeni dosyadan (ör. `scripts/world/ist/ev_model.gd`) hücreli MultiMesh ile; çarpışma `_cell_col`'da kalır.
3. **Sorun:** `mesh()` → `_mesh_kur` → `World1453.bake` dokuyu ortalama renge indirir (`evler.gd:804-821`); `_ob_mesh_yaz` model ağını tanımaz. **Düzeltme:** model ağları disk önbelleğine girmez (GLB zaten içe aktarılmış). `_ob_imza` (`evler.gd:716`) ve `hayat_veri.gd:145` imzasına eşleme dosyası, `katalog.json` ve GMODEL bayrağı eklenir.
4. **Sorun:** çeşit kancası yok; anahtar `"ev|v|tip"` (`sehir.gd:3568`), tohum `v*7(+3)` (`evler.gd:675`). `GModel.coklu` örnek rengi kurmaz; gl_compatibility'de `use_colors` açılıp renk verilmezse siyah (`gulls.gd:118`); negatif ölçek MultiMesh'te sargıyı ters çevirir (doğrulanmadı). **Düzeltme:** ton için kendi MultiMesh'inde `use_colors` + `vertex_color_use_as_albedo` (palet içinde ±%5) ya da 2–3 kademeli ton. Ayna yalnız ayrı pişmiş ağla (sargı ters) ve yalnız simetrik çarpışmalı sınıfta (dış merdiven, sundurma, tente olanlarda ayna YASAK).
5. **Sorun:** `GModel.on_aci` ön yüzü −z'ye çevirir (`gmodel.gd:272-279`); taban `GOMME` 0,06 m gömer (`gmodel.gd:28`); ev zaten `yf − 0,04` (`sehir.gd:3566`). `GModel.kur` lod 0 kendi dışbükey çarpışmasını ekler. **Düzeltme:** `ev3` oturtulmuş: `GModel.koy/kur` ile KURMA; doğrudan MultiMesh (evin `xf`'i, ölçek 1), gömme yok, çarpışma yok (`shapes` zaten var).
6. **Sorun:** kiremit çatı çarpışması sabit prizma (sırt x ekseninde, `H + 1,6`; `evler.gd:848-855`); aynı varsayım `cati.gd:58-59`, `mahalle_doku.gd:841`, `hayat_veri.gd:7`, `perches` (`evler.gd:930`). **Düzeltme:** ölçüt KARARLARIM 2.
7. **Sorun (zor sınıflar):** teras/kule dış merdiven kutuları (+x, rise ≤ 0,30; `evler.gd:868-880`); konak/han çarpışması dolu kutu + çatı (828-830; avlulu modelde avlu görünmez katı); kulübe saçağı 2,2; çıkma +0,7 (831); dükkân tentesi 2,2 ve sandık 1,0 (856-860); mazgal korkulukları (834-837); 3 kat saçak 8,5 (yazı 8,4 diyor: `dims` `evler.gd:86` doğrudur); "sira~dam" (plan 292-298). **Düzeltme:** `ev3` bu öğeleri prosedürel evin resminden aldı; sonda (Hedef 2) her sınıfta. Tutmayan sınıf prosedürel kalır ve raporda; merdiven/sandık/tente modelde eksik ya da kaymışsa yalnız o öğe prosedürel olarak eklenebilir (çakışmıyorsa).
8. **Sorun:** tip `v`'den bağımsız (`sokak.gd:1238-1295`), `c_*` çatı parçaları aynı anahtar uzayında (`evler.gd:806`). **Düzeltme:** eşleme (v, tip) ve sınıf anahtarı üzerinden; `c_*` kapsam dışı (prosedürel kalır, ama çatı rotası köprüleri model evlerin çatısına oturuyor mu, sonda).
9. **Sorun:** ışık/hayat noktaları: `hayat_uzak_isik.gd:75`, `hayat_yakin.gd:298`, `hayat_veri.gd:301` yalnız `IstEvler.dims` kullanır; `pencere_y` yalnız `sehir.gd:3570-3573` (0,8×1,1 ışıklı levha, z = D/2 + OVER + 0,06) ve `evler.gd:362`. `hayat_veri.gd:376-399` kendi formülüyle (GF + UF·(kat+0,5), çıkma olmasa da +OVER) pencere ve kandil kurar; `hayat_uzak_isik.gd:77-79` cephenin 0,8 m önüne. `hayat_veri` tek sıralı `rr` (tohum 77): ev başına çekim sayısı değişirse bütün şehrin insan/baca/tavuk yerleşimi kayar. İkinci baca kutuları `H + RISE·0,45 + 0,55` (`hayat_veri.gd:320-342`). `ayrinti_sokak.gd:160-172` ev önü eşyası `dims`'ten. **Düzeltme:** `rr` çekim sırası korunur (önce çek, sonra model noktasına eşle); model evde prosedürel baca kurulmaz (modelde baca varsa); pencere levhası KARARLARIM 4.
10. **Sorun:** ev sayısı 8,3–9,2 bin (`ISTEVLER2 ev=8324…9156, hucre≈753`), 9–12 bin değil; 430 m'ye dek tam model milyonlarca üçgen; 32 × 1024² doku ~170 MB. **Düzeltme:** KARARLARIM 3; `_cell_up` işi ≤ 6 ms (`BUDGET_US` `sehir.gd:25`); ısınma `sehir.gd:1555-1562`'de model ön yüklemesiyle (`GModel.on_yukle`).
11. **Sorun:** eski dünya listesi eksik. `CityHouses.build` kendi MultiMesh'i (`city_houses.gd:55-121`); `IstSehir.houses` eski dünyada kapalı (`sehir.gd:829`, 834). Kurucular: `byz_city.gd:762` (10 ev, 5,5×5; 900-901), `fallen_city.gd:159`, `petrion.gd:92, 162`, `chapter31o.gd:419`, `scripts/level/galata.gd:196-222` (`Kit.house`) ve 341 (`house_face`), `horn_world.gd:178, 256, 1103, 1141`, `siege_field.gd:690`; ayrıca `ist/galata_yapi.gd:249`, `ist/halic_mahalle.gd:11`, `ist/guneybati.gd:625`, `IstEvler.build_harabe` (`sehir.gd:1206, 3638`), `mahalle_doku.gd:1237, 1243` (YENI dışı ölçüler), `kit.gd:362`, `city_stream.gd:279`, `scenery.gd:222`. `CityPlan` ev kutuları `in_house`'u besler; kum havuzu `mesh()` çağırır (`katalog.gd:397`). **Düzeltme:** Faz 0 haritası bu satırlarla başlar; hub karesinde ByzCity evleri + v2 evleri + `far_hub` birlikte görünür: "ya hep ya hiç" hub için üçünü kapsar.
12. **Sorun:** G26c (`wip/sur26c`) `katalog.json`'a satır ekledi; `sehir.gd`'de ev ve sur ısınması aynı işlevde (1555-1577); `_build` (288-382), `_bake_lod` ortak. **Düzeltme:** `sehir.gd` izni yalnız şu işlevlerde ve her biri yeni dosyaya tek satır çağrı: `_mesh_for`, `_mergeable`, `_merge_groups`, `_layers2`, `_cell_up`, 3570-3577, 1555-1562. `gmodel.gd` ve `katalog.json` düzenlenmez (eşleme ve nokta tabloları ayrı dosyada). Eşleme `evler.gd`'ye yazılmaz (`evler.gd` md5'i sokak önbelleği imzasında, `sokak.gd:478`).
13. **Sorun:** test adları. CITYCHECK tek sahne (`tests/city_check.tscn`, `CITYCHECK_CH=24|31o`); STREET/FLIGHT/WALK/MAPCHECK `tests/*.tscn`; ISTBOS = `tests/_ist/gezi.tscn` bos=1; ZFIGHT = `-s tests/zfight_check.gd -- res://scenes/<bölüm>.tscn`; altılı `tests/_ist/` altında; hazır koşucu `tests/_mekan26b/testler.sh:56-78`; `tests/_mekan26b/sonda.tscn` var. `WALLS_AT` yalnız `chapter43o.gd`/`eski_sur.gd`'de. `MID` = 430 (`sehir.gd:826`), `NEAR` = 70. **Düzeltme:** yeni betikler `tests/_ev29/`.

## KARARLARIM (danışmanın "karar gerekli" maddelerinin cevabı; en son söz bunlardır)
1. **Oran:** v2'de oran sorunu `ev3` ile çözüldü (oturtulmuş). `ev2` yalnız eski dünya/özel yerlerde, ±%12 içinde. `YENI`/`dims` değişmez.
2. **Çatı ve merdiven toleransı:** düz yüzeylerde (dam, teras, sundurma, saçak tutamağı) ≤ 8 cm; kiremitte saçak çizgisi ±15 cm, sırt ±30 cm; merdiven basamakları ±5 cm (tutmuyorsa basamak prosedürel eklenir). Cephe düzlemi ≤ 15 cm.
3. **Model mesafesi ve bütçe:** model yakın ve orta katmanda ≤ 200 m (48–64 m hücre MultiMesh); ötesi bugünkü prosedürel orta/uzak katman, GÖRÜNEN rengi modelin ortalamasına eşit (ΔRGB ≤ %6, gündüz ve gece aynı karede). Geçişte sıçrama karesi. Bütçe (bölüm başına, önce|sonra): çizim ≤ önce + 250, üçgen ≤ 3×, video belleği ≤ önce + 300 MB, `_cell_up` ≤ 6 ms, yükleme süresi ≤ önce + %10, `YUKLEMEAUDIT_KESIN` 0.
4. **Gece pencereleri:** `ev3` pencereleri prosedürel evin pencere yerlerinden türedi. Pilotta 6 sınıfta levha ile model penceresi arası ölçülür: ≤ 10 cm ise levhalar bugünkü yerinde kalır (yalnız z modelin cephe yüzüne çekilir); tutmayan sınıflarda yakında (≤ 200 m) model başına ölçülmüş pencere tablosu, uzakta bugünkü nokta ışıklar.
5. **Karışık görünüm:** v2'de bütün sınıflar `ev3`'le kaplanınca varsayılan açık. Eksik sınıf varken: aynı karede iki üslup olmasın diye v2 bayrağı kapalı kalır ve rapor eksik (v, tip) listesini verir; ben üretip paket dalına eklerim (dalga). Konak, han, kulübe, kule, teras, "~dam" de `ev3`'te var; sondadan geçmeyen prosedürel + raporda.
6. **Kesişim (G26c):** kara surları ve Marmara kulesi G26c'nin; ev hücreleri sur dibine kadar. Sur ile ev arasında iç içe yüz çıkarsa raporla, sur dosyasına dokunma.
