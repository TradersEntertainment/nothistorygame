**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/ev29b`) göndermek önceden onaylıdır.**

# G29b (Opus): Şehir evleri gerçek modellerle — modeli çarpışmaya oturt, katmanı AÇ

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/ev29` 83617819f** (G29'un bitmiş işi: `IstEvModel`, sonda, hücreli MultiMesh, ton, ayna, gece ışıkları; v2 bayrağı kural gereği KAPALI). Kendi dalın: `wip/ev29b` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`). Önce G29'un raporunu baştan sona oku: `docs/_kanit_ev29/rapor.md`, `durum.md`, `sonda.md`, `olcum.md`, `harita.md`.

## Neden
- Sahibi (1–2 Aralık): "her şey artık Tripo sayesinde gerçek", "tam bir AA çalışma", "GÖRSEL İNDİRİM YASAK", "oyundan eski karakterleri görmek istemiyorum". Karakterler 0.99.137'de her zaman gerçek modelle; şehir hâlâ prosedürel kutu evler. Gerçek insanın yanında oyuncak ev = iki üslup.
- G29 altyapıyı kurdu ama katman kapalı kaldı. İki neden:
  1. Sonda 140 örnekten yalnız 20'sini geçirdi. Tutmayanlar: üst kat (çıkma) yüzü 70, zemin cephesi 68, ekler 59, saçak 33, sırt 31. Ortanca farklar küçük (cephe +3 cm, üst kat −1 cm, saçak +4 cm); modellerin çoğu tolerans kıyısında, bir kısmında sırt +1,3 m, ekler (tente, sandık, sundurma) modelde eğik ya da yok.
  2. Kit eksikti (61/171 sınıf). Şimdi 171'in hepsi üretildi; paket dalına dalga dalga geliyor (aşağıda).

## Girdiler (paket dalı `wip/gmekan-paket`; HER FAZ BAŞINDA `git fetch origin wip/gmekan-paket` + birleştir; izlenmeyen `.import/.uid` çakışırsa yalnız çakışan yerel dosyaları sil)
- `ev3` kiti: `assets/models/g/ev3/ev3_NNN.glb`, katalog kategori `ev3`. Alanlar (G29'daki gibi): `sinif`, `uyeler`, `kaynak_v/tip`, `aabb`, `oran`, `yaw`. Oturtulmuş: taban ortası, zemin y≈0, cephe +z, evin `xf`'iyle ölçek 1.
  - Durum: dalda 110 model; kalan 61 bu gün içinde gelir (hepsi gelince katalogda 171 `ev3` satırı).
  - Kıyas sayfaları (prosedürel | model) `docs/_ajan/ev3/`.
- Ek parçalar (ev önü): katalogda hazır `sundurma`, `sandik`, `tezgah`, `fici` (kategori `seri`). Yeni üretilenler pakete gelir: `ek_tente_1`, `ek_tente_2` (düz bez tente, iki direk 2,2 m), `ek_tezgah_1` (meyve sepetli tezgâh, 1,0 m), `ek_sundurma_1` (düz kiremitli sundurma, iki direk 2,2 m). Gelmeden önce bu adlarla kodu yaz, model yoksa o ek prosedürel kalır.
- `GModel` (`scripts/world/gmodel.gd`), `EsyaModel`'in oturtma işlevleri: imzalarına dokunma.

## Hedef
1. **Model çarpışmaya oturur (asıl iş).** Çarpışma (`IstEvler.shapes`, tırmanma/tünek yükseklikleri) DEĞİŞMEZ; model ona uyar.
   - AABB'ye eksen başına oturtma yetmiyor. Yerine model başına (ve gerekirse üye (v, tip) başına) **düzlem tabanlı parçalı doğrusal eğme** uygula. Bölgeler:
     - z ekseni yükseklik bantlarıyla: zemin kat bandında ölçülen cephe düzlemi → çarpışma cephesi; üst kat bandında ölçülen çıkma yüzü → çarpışmanın çıkma yüzü; arka yüz → arka.
     - y ekseni: ölçülen saçak çizgisi → çarpışma saçağı; ölçülen sırt → çarpışma sırtı (kiremit: `H + 1,6` prizma); dam/teras yüzü → çarpışma üstü.
     - x ekseni: yan duvarlar → çarpışma yanları.
   - Ölçüm, sondanın kendi ölçüm kodundan gelsin (aynı tanım; G29 `tests/_ev29/sonda.gd`). Eğme sonrası sonda yeniden koşar; geçmesi gerekir.
   - Sınır: hiçbir bantta yerel ölçek düzeltmesi %20'yi aşmaz (aşan model o üyede kullanılmaz, raporda). Kapı ve pencere oranı bozulmasın (kare: önce/sonra aynı ev).
   - Ağ eğme ya araçla (`tools/ev3/`, Blender ya da Python; çıktı yeni GLB, paket dalına değil KENDİ dalına `assets/models/g/ev3e/`) ya da oyunda bir kez (önbellekli pişmiş ağ). Seçimini başarım ve yükleme ölçümüyle yap. Eğilmiş sonuç `GModel.pismis_ag` yolundan MultiMesh'e girer (G29 kalıbı).
2. **Ekler görünür ve doğru yerde.**
   - Kapsam: dükkân tentesi (2,2 m düz üst, tırmanma basamağı), tezgâh/sandık (1,0 m), sundurma (2,2 m) ve yanındaki 1,0 m sıra, dış taş merdiven (teras/kule).
   - Modelin kendi eki sondadan geçiyorsa o kalır. Geçmiyorsa:
     - modelin o eki eğmeyle yerine taşınır;
     - taşınamıyorsa ekin katalog modeli (yukarıdaki ek parçalar) prosedürel ekin kutusuna oturtulur ve modeldeki yanlış ek görünmez yapılır (bant kırpma ya da ayrı ağ parçası gizleme; kare kanıtı).
   - Dış taş merdiven: basamak ±5 cm tutmazsa prosedürel kalabilir. Ama dokusu ve rengi modelin taşıyla aynı karede uyumlu olmalı (ΔRGB ≤ %6, desen aynı dil). Kare + Fable gözü.
   - Görünmez çarpışma (GORUNMEZZEMIN) 0; havada ek 0; iç içe ek ve duvar 0.
3. **Bütün v2 şehri AÇIK.**
   - 171 sınıfın hepsi (paket tamamlanınca) eğilmiş model ve sondadan geçmiş olmalı. Hedef: örneklerin ≥ %97'si geçer.
   - Geçmeyen üye: aynı sınıfın başka modeli ya da en yakın sınıfın eğilmiş modeli (eğme sınırı içinde). Hiçbiri tutmazsa "model iste" (sınıf, temsilci (v, tip), sayı, neden). Ben üretirim.
   - v2 bayrağı kuralla (G29 Hedef 7) açılır: kapsama tam + sonda tutuyorsa AÇIK.
   - Ayrıca: `IstSehir._houses` (eski CityPlan listesinin v2 tarzı evleri; Bölüm 24'te ~4400 ev) aynı eşlemeye bağlanır.
4. **Hub ve eski dünya, ya hep ya hiç.** Aynı eğme yöntemiyle en yakın ev3 sınıfına (eğme sınırı içinde) bağlanırlar; tutmayan yer prosedürel kalır ve raporlanır:
   - `ByzCity._house` (hub meydanı; 6/7/10h/12b/13);
   - `CityHouses`/`CityPlan` (uzak şehir, `SiegeField`);
   - `galata.gd` (Latin evleri; ev3'te Latin sınıfı varsa);
   - `fallen_city.gd` + `chapter31o.gd` (yanık/harap);
   - `petrion.gd`, `horn_world.gd`.
5. **Yakın plan netliği.** 1024 dokulu cephe 0,5 m'den bulanık.
   - Yakın bantta (≤ 70 m) malzemeye ayrıntı katmanı: dünya uzayında döşenen sıva/taş/tuğla/ahşap ayrıntı dokusu. Türü model dokusunun rengine göre (maske ya da renk eşiği) ya da tek nötr "sıva+taş" ayrıntısı; yalnız parlaklık/normal kipi, renk modelin kendi dokusundan.
   - Mevcut dokular: `assets/textures/` ve `MekanDoku` dokuları.
   - Önce/sonra 0,5 m karesi; tek görsel dil, desen kaymasın, uzakta parıltı (moiré) yok.
6. **Çatı rotası parçaları (`c_*`).** Kalas, köprü, bakış kulesi, saman. Model evlerin çatısına oturuyor mu: sonda. Oturmuyorsa parçanın ayağı modelin çatı yüzüne indirilir (çarpışma aynı). Parçaların kendisi prosedürel kalabilir, ama katalogda uygun model varsa (`merdiven`, `sandik`, `fici` …) görüntü olarak oturtulur.

## Dışında
- Surlar ve kuleler (`surlar*.gd`, `sur_*`, `deniz_set.gd`, `blak_set.gd`, `galata_sur.gd`, `eski_sur.gd`), anıtlar ve mekânlar, karakterler (`scripts/npc/`), oyuncunun eli ve eşyaları (`scripts/player/`, `scripts/combat/`): dokunma.
- `sehir.gd`: G29'un izin verdiği işlevler ve onlardaki tek satırlık çağrılar dışında dokunma. `evler.gd`'ye eşleme yazılmaz (md5'i sokak önbelleği imzasında). `gmodel.gd` ve `katalog.json` düzenlenmez: eşleme, eğme tabloları ve ek tabloları ayrı dosyada.
- Tripo ya da başka model üretimi YASAK. Gereken model benden: "model iste" satırı (ad, ölçü, tarif, neden). Her faz başında paketi birleştir; geleni kullan.
- Replik, ses, müzik, denge, bölüm akışı değişmez.

## Kanıt (tam boy kareler, `docs/_kanit_ev29b/kare/`)
- Önce (G29 sonu, bayrak kapalı) / sonra aynı açıdan:
  - v2 sokağı göz hizasında (1,6 m), 0,5 m cephe, köşe başı, yamaç;
  - 70 m tepeden mahalle;
  - 300 m uzaktan (lod geçişi), gece aynı sokak.
- Yerler: hub meydanı (6, 13), Galata (27), 31o yanık ev sokağı, 23, 24 Ayasofya yolu, 43o drone bakışı (`WALLS_AT`).
- Sonda kareleri: dam/teras/sundurma/tente üstünde duran oyuncu; saçağa tutunma; dış merdivende çıkan oyuncu; çatı rotası köprüsü.
- Gerçekçi karakterle aynı karede (GDERI=1): kapı, pencere, kat yüksekliği insana göre.
- Eğme önce/sonra: aynı model, 3 açı (cephe düz, kapı/pencere oranı bozulmamış).
- `sahip_*`: sahibine 10 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS. Sözleşme altılısı birebir: SURSOZLESME 13/8, SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837.
- Sonda: bütün üyeler (`EV29SONDA_OZET`), hedef ≥ %97.
- Ev bölümleri bütün çeşitleriyle ×2 (`MAXFPS=20`): 6, 7, 8y, 10h, 12b, 13, 17o, 21o, 23, 24, 26, 27, 31o, 41o, 42b, 43o ve İstanbul gezisi.
- Ayrıca: CITYCHECK 24/31o, STREETCHECK, ISTBOS (şehir içi önceden kötü değil), FLIGHTCHECK, WALKCHECK, MAPCHECK, ZFIGHT 0, GORUNMEZZEMIN 0.
- Tam paket `tests/run_tests.sh` dört parça GDERI=0 ve GDERI=1; `GMODEL=0` ile ev bölümleri ×1 (eski kit bozulmadan).
- Başarım (G29 KARARLARIM 3 bütçesi aynı): bölüm başına çizim, üçgen, video belleği, `_cell_up`, yükleme (soğuk/ılık) önce|sonra.
- Disk: ek dosyalar (eğilmiş GLB'ler, ayrıntı dokuları) toplamı raporda; dışa aktarılan paket büyümesi ≤ 150 MB.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL; TARİH (1453; Galata'da Ceneviz evleri).
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretim isteği; ses üretimi; PR;
  - `pkill`/`killall` (yalnız `kill <pid>`);
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma, ölçüt gevşetme.
- Uzun koşuları arka planda başlatıp turunu bitirme: sonucu alana dek aynı turda kal ya da her fazın sonunda durum.md'ye yaz ve gönder (yazılmamış iş kaybolur).

## Fazlar (her biri `docs/_kanit_ev29b/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: paket birleştirme; G29 sondasının tutmayan ölçülerinin model başına dökümü; eğme yönteminin seçimi (araç mı oyun içi mi) ve 5 modelde pilot (önce/sonra sonda + kare).
- A: bütün ev3 modellerinde eğme + ekler; sonda ≥ %97; v2 bayrağı AÇIK; pilot mahalle kareleri + başarım.
- B: `IstSehir._houses`, hub, eski dünya, Galata, 31o, Petrion, Haliç (ya hep ya hiç) + gece ışıkları + çatı rotası.
- C: yakın plan ayrıntı katmanı.
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G29b durum: BİTTİ`.

## Rapor (`docs/_kanit_ev29b/rapor.md`)
1. Hedef tablosu (madde → sonuç → kare).
2. Model → eğme özeti (bant başına düzeltme, en büyük %) → sonda; yer → açık/kapalı.
3. Testler.
4. Başarım, yükleme, disk.
5. Hâlâ kötü olanlar.
6. "Model iste" listesi (ad, ölçü, tarif, neden).

## Süre
1,5–2 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

1. **Eğme yeri.** `GModel.pismis_ag` yalnız katı dönüşüm + tekdüze ölçek gömer (`gmodel.gd:284-305`, `756-778`); `_sablon_of` yalnız katalog `dosya`sını yükler. **Eğme `IstEvModel.ags` içinde, `pismis_ag` çıktısının köşelerine** uygulanır (vekil döngüsü kalıbı `ev_model.gd:366-392`). Depoya yalnız küçük eğme tablosu (JSON: model|sınıf → denetim düzlemleri) girer; GLB kopyası (`ev3e/`) YAZILMAZ. Disk sınırının tabanı: "171 ev3 dahil G29 sonu".
2. **Ölçüm aracı.** Sonda ölçümü `tests/_ev29/ev_kare.gd:206` `sonda_olc`'ta; `tests/*` dışa aktarılmaz. Ölçüm ve tablo üretimi Godot başsız araç (`tests/_ev29b/`); çalışma zamanı yalnız tabloyu okur. Blender seçeneği yok.
3. **Sağlam düzlem kestirimi.** Sondanın üç ölçüsü prosedürel evin kendisinde de tutmuyor: sırt x=0'da bacaya çarpıyor (+1,30 = baca tepesi; `evler.gd:463-465`), dükkân cephesi ışını tezgâha/tenteye (`ev_kare.gd:244-247`), ek ışını meyveye (`evler.gd:561-563`). Eğme düzlemleri: bant içinde normal·eksen > 0,8 üçgenlerin alan ağırlıklı kip değeri; ek kutularının x aralığı ve baca dışlanır; sırt birkaç x'in ortancası.
4. **Sonda sıkılaştırması (zorunlu):** yan duvar ±0,15, arka yüz ±0,15, teras/kule korkuluk üstü ±0,10 (`evler.gd:841-851`), ek kutusu üstünde 5 ışın.
5. **Bantlar.** Sıra: önce y (zemin → kat çizgisi → saçak → sırt), sonra y bandına göre z, sonra x. Bant sınırında 15–20 cm harmanlama (duvar yırtılmasın). Cephe düzleminin önündeki her şey (payanda, ek, saçak çıkıntısı) ölçeklenmez, cepheyle ötelenir; çatı z'de üst kat bandını izler. Saçak hedefi görünen saçak (H+0,19…0,27; `ev_kare.gd:235-243`). Normaller parça başına ters-devrikle (`ev_model.gd:387` kalıbı).
6. **Anahtar model × sınıf** (üye başına değil; sınıf üyelerinin gövde çarpışması aynı, `ev_model.gd:70-73`). Sundurma/tente/tezgâh/merdiven evin ağına gömülmez: hücre başına ayrı ek MultiMesh'i. Anahtar `sec()`'in dizgisinde taşınır (`ev_model.gd:263-274`); bütün tüketiciler eğilmiş ağı görür: `_yuzler`/`cephe_z`/`ust_y` (427-487), `isik_duzelt` (527), `uzak_ag` (801), `hazirla` (254), `hayat_veri.gd:323-421`. En yakın sınıf yolu (`SAPMA` ±%8, kimlik hedefi; `ev_model.gd:31, 133-147, 418-421`) eğmeyle yeniden tanımlanır.
7. **Başarım.** Tam kapsamada ~144 model açılışta pişer (`ev_model.gd:586-628`), model başına 4–6 ağ (hatlı/hatsız, duplicate, ayna, LOD). **Geometri tek:** dış hat ve ton `MultiMeshInstance3D.material_override` ile. Eğilmiş + LOD'lu ağ `user://ist_onbellek`'e yazılır (kalıp `evler.gd:763-801`, malzeme gömülmez); eğme ve ek tabloları `imza_parcalari`'na (`ev_model.gd:846`). `tests/_ev29/testler.sh` `yukleme` grubunun "sonra"sı kural kipine çevrilir (EVMODEL=1 değil).
8. **Yanlış ek: gizleme değil EZME.** ev3 GLB'leri tek ağ/tek doku; bant kırpma delik açar. Cephe düzleminin önündeki köşeler cephe+0,03'e çekilir; dükkân ağzına prosedüreldeki koyu levha (`evler.gd:550`); önüne ek modeli gelir. Katalogdaki `seri/sundurma` (eğik baraka) ve `seri/tezgah` (kendi tenteli) ölçütü tutmaz: KULLANILMAZ. `ek_tente_1/2`, `ek_tezgah_1`, `ek_sundurma_1` gelene dek ek prosedürel; gelince aynı eğme kodundan geçer (direkler sabit, orta açıklık x'te uzar), ek için sınır ±%35. Tente genişliği sınıfa göre 2,4–3,4 m (`evler.gd:546, 860-864`).
9. **Dış merdiven** (teras 1297 + kule 32 ev): sonda her basamak/korkuluk kutusunu ±5 cm ölçer; Tripo merdiveni geçemez. Ek ağları `IstEvler._dis_merdiven/_shop/_sundurma` (`evler.gd:545, 617, 630`) ile ayrı pişirilir (kalıp `_mesh_kur`, 804-820); modelin kendi merdiveni ezilir. Sonda bileşik yüzle (model + ekler; `sonda_olc` `yuz` parametresi). Taş rengi ΔRGB `model_renk` ile (`ev_model.gd:737`).
10. **Kural bayrağı.** `PROSEDUREL_BOLGE` (`ev_model.gd:170, 223-226`) hub bölgelerinde (6, 10h, 12b, 13, 23, 24) ve 31o'da kapatır: **Faz A pilotu İstanbul gezisinde** (bağlamasız v2). `DOKU_EVLERI` (`ev_model.gd:172, 218-220`): mahalle dokusunun 7×6×3,4 ve 4×4×2,2 evleri (`mahalle_doku.gd:1237, 1243`) `YENI`'de yok; en yakın sınıf + eğme ile bağlanır (`mahalle_doku.gd:1237-1243`'e tek satır izni) ya da açık "model iste".
11. **`IstSehir._houses`** (`sehir.gd:870`) `_layers`'ı (926) kullanır, `_layers2`'yi değil. `_houses` ve `_layers` izinli listeye eklenir; `_layers` sonunda tek satır `IstEvModel.katmanlar`. Gizli kırık: `_cell_up` (1029) v2'de `model_mi` doğruysa yakın ağı çizmez ama `katmanlar` yalnız `_layers2`'den çağrılır (3843): bayrak açılınca `_houses` evleri 0–70 m'de görünmez + çarpışmalı olabilir. `hazirla`'ya `_houses` anahtarları da girer (`sehir.gd:878-890`). Kabul: Bölüm 24'te `_houses` evinin dibinde kare + GORUNMEZZEMIN 0.
12. **Eski dünya** her kurucunun çarpışması ayrı: sondaya "kutu listesi + hedef düzlemler" alan genel giriş. Eski dünyada ölçüt: ayak izi ±0,15, toplam boy ±0,30. Kapsam KARARLARIM 3.
13. **Ayrıntı katmanı** GorselDil'de zaten var (`gorsel_dil.gd:785-788, 823-829`; 70 m'de söner). EvMM `gmodel_kat` taşımadığı için "yapi" kuralına düşüyor (`ev_model.gd:617-622`; `gorsel_dil.gd:435-507`: 128 px, 3,2 m, güç 0,10). EvMM'e `gmodel_kat="ev3"`; `KURAL`'a yalnız yeni bir satır (ORTAK gölgelendirici ve öteki kategoriler aynı). Yeni desen izotropik sıva+taş, ≥ 512 px, ~1,2 m, yalnız parlaklık. "Maske/renk eşiği/normal" yok (`b9_uygula` yalnız ALBEDO; `tex_karsit` 0,75 dokuyu ortalamaya çekiyor, `:706`). `gorsel_dil.gd` ortak dosya; `tests/_ist/birlik_denetim.tscn` teste eklenir.
14. **Testler.** Koşucu `tests/_ev29b/testler.sh` (kopya; çıktı `docs/_kanit_ev29b/`). Her paket birleştirmesinden sonra sıra: sonda → tabloyu kaydet (`res://scripts/world/ist/ev29_sonda.json` yalnız sonda aracıyla yazılır, imzada) → ılık ölçüm. CITYCHECK = `tests/city_check.tscn` (`CITYCHECK_CH=24|31o`); ISTBOS = `tests/_ist/gezi.tscn` bos=1; ZFIGHT = `-s tests/zfight_check.gd`. "Bütün çeşitleriyle" yalnız `run_tests.sh`'ta. Çatı rotası türleri `c_kalas, c_ayak, c_merd, c_dmerdL/R/0, c_kule, c_saman` (`cati.gd:505-572`); Hedef 6: dam üstü sonda ≤ 8 cm ise parça yerinde; `c_*` ayak noktasında model yüzey farkı ≤ 8 cm ölçülür (görüntüyü çarpışmadan ayırma yok).
15. **Dışında (ek):** `hayat_veri.gd` `rr` çekim sırası değişmez; `cati.gd`, `sokak.gd`, `props.gd`, `scripts/kum/`, `chapter*.gd`'ye dokunulmaz; baca çarpışmasızdır, eğme hedefi olmaz.

## KARARLARIM (en son söz bunlardır)
1. **Sonda tanımı:** prosedürel referansa göre kalibrasyon SERBEST (G29'un saçakta yaptığı gibi): sırt bacasız ortanca; cephe ek kutularının x'i dışında; tezgâh üstü "≥ üst−0,08, mal en çok +0,35". DÜZELTME 4'teki sıkılaştırmalar zorunlu. Raporda eski ve yeni tanımla iki sayı.
2. **Eğme sınırı:** %20 yalnız gövde bantlarında (zemin kat, üst kat, cephe–arka, yan–yan, bant ≥ 2 m). Kısa bantlarda (çıkma, saçak altı) mutlak ≤ 0,35 m. Çatı bandı (saçak→sırt) %45'e kadar serbest, kare kanıtıyla (çatı eğimi gözle doğal kalmalı).
3. **Faz B kapsamı:** `_houses` + ByzCity hub (6/13/23/24'te v2'nin ön koşulu) + mahalle dokusu evleri. CityHouses, galata, fallen_city/31o, petrion, horn_world için yalnız ölçüm tablosu + "model iste" (sonraki görev G29c).
4. **Hub tutmazsa:** kural gevşetilmez; hub bölümleri kapalı kalır, İstanbul gezisi ve bağlamasız v2 açık teslim edilir. **Faz 0'da** ByzCity için "model iste" satırlarını (ölçü, tarif, temsilci evin `ev_kare` karesi yolu) `docs/_kanit_ev29b/model_iste.md`'ye yaz ve HEMEN gönder: ben dalını okuyup üretirim, pakete gelince Faz B'de kullanırsın. Aynısı tutmayan her sınıf için (dosyaya eklemeye devam et, her eklemede gönder).
5. **Dal:** `wip/ev29b` hazır (taban wip/ev29 83617819f + bu yazı `docs/_ajan/gorev/G29b_ev.md`). Ayrıca 0.99.137 birleştirmesi (karakterler her zaman açık) ayrı dalda; ona dokunma, GDERI=1 karelerini `GDERI=1` ile çek.
