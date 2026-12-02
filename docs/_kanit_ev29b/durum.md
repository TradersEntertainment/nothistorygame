# G29b durum: BİTTİ

Dal `wip/ev29b` (taban `wip/ev29` 83617819f + görev yazısı). Araç: Godot 4.4.1 başsız.

## Faz 0: TAMAM
- Paket birleştirildi: önce `wip/gmekan-paket` e2645cb0 (110 ev3), sonra **24b1b655 "ev3 kiti tamam: 171 sınıfın hepsi"** (171 ev3). `ek_tente_1/2`, `ek_tezgah_1`, `ek_sundurma_1` pakette henüz YOK → ekler prosedürel (DÜZELTME 8).
- Bölüm 24'ün 144 sınıfının hepsinin kendi ev3 modeli var (kit 171 = 363 (v, tip)); `tests/_ev29b/vtip.json` = Bölüm 24'ün 299 (v, tip)'si (ev sayılı) + katalog `uyeler`'in kalan 64'ü.
- G29 sondasının tutmayan ölçülerinin model başına dökümü: `faz0_dokum.md` (üst kat 70, cephe 64, ek 59, sırt 31, saçak 31, dam 6).
- **Eğme yöntemi: oyun içi** (DÜZELTME 1–2: GLB kopyası yazılmaz). `scripts/world/ist/ev_egme.gd` (`IstEvEgme`): tablo `ev29b_egme.json` ("ad!sınıf" → denetim noktaları; "v|tip" → adaylar), `GModel.pismis_ag` çıktısının köşelerine parçalı doğrusal eğme (ezme → y → y bandına göre z, 0,2 m harmanlama → x; cephe önündeki her şey ötelenir; normaller köşegen Jacobi ters-devriğiyle), LOD yeniden üretilir. Tablo başsız araçla: `tests/_ev29b/egme.tscn` (ölçüm `olc.gd`: bant içi normal·eksen > 0,8 üçgenlerin alan ağırlıklı kipi, ek x aralığı dışlanır, sırt 4 x'in ortancası (baca dışı); ardından sondanın kendi ışınlarıyla 2 tur kalıntı düzeltmesi), 4 paralel parça (`egme_kos.sh`).
- Sınır (KARARLARIM 2) araçta: gövde bantları %20, kısa bantlar (çıkma, kat çizgisi–saçak < 2 m) 0,35 m, çatı bandı %45. Kat çizgisi y denetimi önce denenir; sınırı aşarsa yalnız z harmanlamasında kullanılır.
- Ekler (DÜZELTME 8–9): modelin cephe önüne > 0,25 m taşan zemin kat parçaları ve (merdivenli evde) yan duvar dışındaki parçaları ezilir; yerine `IstEvModel.ek_ag` (prosedürel evin ek kutularına değen lod 0 düğümleri: dükkân ağzı levhası, tente, tezgâh ve malı, sundurma, sıra, dış merdiven + korkuluk) hücre başına birleşik ağ. Merdiven taşı modelin duvar rengine boyanır.
- Sonda yeni tanım (`olc.gd sonda2`, KARARLARIM 1 + DÜZELTME 4): sırt bacasız ortanca ±0,30; saçak görünen prosedürele ±0,15; cephe ek x'leri dışında (4 x × 3 y ortanca) ±0,15; üst kat ±0,15; **yan duvarlar ±0,15, arka ±0,15, teras/kule korkuluk üstü ±0,10, ek kutusu 5 ışın** (düz üst ±0,08, tezgâh −0,08…+0,35, basamak ±0,05). Eski tanım da (G29 `sonda_olc`, bileşik yüz) raporlanır.
- İlk pilot (110 model ile, kesildi): 5 m sıra evi sınıfları (`5.0|3.4|6.0|sira|0.7|duz/kiremit`) ev3_037 / ev3_038 / ev3_084 ile GEÇTİ; dükkân 4×3,4×8 sınıfında kısa bant (0,08 m çıkma bandı → 0,59 m) sınırı aşıyor → o model o sınıfta kullanılmaz.
- ByzCity "model iste" satırları `model_iste.md`'ye yazıldı ve gönderildi (KARARLARIM 4).
- **Pilot 5 model (önce/sonra sonda + kare)**, 171'lik kitle: `kare/egme/<model>_<v>_<tip>_{cephe,ucceyrek,yan}.jpg` (sol ham ev3, orta eğilmiş + prosedürel ek, sağ prosedürel ev = çarpışmanın görüntüsü).

| model → sınıf | eğmesiz sonda (yeni tanım) | eğme (bant düzeltmesi, en büyük gövde %) | eğilmiş sonda |
|---|---|---|---|
| ev3_038 → 5.0\|3.4\|6.0\|sira\|0.7\|kiremit (46/sira) | cephe +0,18, sırt +0,31, üst kat +0,23 | x −1 %, z −3,5/−5,1 %, çatı −19 % (kat çizgisi y'de yok) | GEÇTİ (hepsi 0,00) |
| ev3_103 → 6.0\|5.8\|7.0\|dukkan (58/dukkan) | cephe −0,20, ek (tente) yok/0,18 | 8,5 % | GEÇTİ (ek 0,00) |
| ev3_068 → 5.0\|5.8\|7.0\|sira (55/sira, sundurmalı) | ek yok (sundurma), sırt +0,31 | 5,1 % | GEÇTİ |
| ev3_077 → 6.0\|3.4\|7.0\|demirci (49/demirci) | açık atölye ağzı: cephe ölçümü içe düşüyordu | 12,2 % | GEÇTİ (cephe −0,13) |
| ev3_060 → 4.0\|3.4\|8.0\|teras (7/teras) | cephe −1,56, dam −0,44 (ham), merdiven | 17 % | GEÇTİ (dam +0,01, korkuluk −0,04/+0,01, basamaklar 0,00) |

- Bulgular (ölçüm düzeltmeleri, hepsi aynı tanımla): (1) prosedürel `ev()` sundurma GÖRÜNTÜSÜNÜ pencere rng'si ilerledikten sonraki x'e koyuyor, çarpışması `_sundurma_x`'te (bugünkü oyunda görünmez sundurma + havada görüntü); model evlerde ek ağı artık çarpışmanın yerinde (`IstEvModel.ek_kur`). (2) Girintili dükkân/atölye ağzında kip iç duvara düşüyordu → bant içinde en dıştaki güçlü tepe (≥ %30). (3) Merdivenli modelde sağ yan ölçümü korkuluğa düşüyordu → merdiven bandı dışlandı. (4) Model tentesinin altı kat çizgisi sanılıyordu → kat çizgisi yalnız cephe–çıkma derinliğinde aranır.

## Faz A: TAMAM (v2 bayrağı kural gereği KAPALI: 14 sınıf modelsiz)
- Eğme tablosu `scripts/world/ist/ev29b_egme.json` (`tests/_ev29b/egme_kos.sh`, 4 parça): 176 hedef (B24'ün 144 sınıfı + kitin öteki 27'si + 5 doku ölçüsü), **162 sınıf eğilmiş modelle**, 324 (model, sınıf) eğme kaydı. Bölüm 24 evlerinin **7897 / 8324'ü (%94,9)** modelli (`egme_sinif.json`).
- Sonda (çalışma zamanı yolu: `IstEvModel.ags` eğilmiş ağ + `ek_ag`; `tests/_ev29b/sonda.tscn` → `ev29_sonda.json`): **717 / 717 eşlenen örnek GEÇTİ** (yeni tanım); eski G29 tanımıyla 452 / 713 (tutmayanlar: ek 95 (tek ışın meyveye/payandaya), sırt 82 (x=0 bacaya), üst kat 69, cephe 60 (dükkân ağzında ışın), dam 24 (teras çardağı), saçak 3 — hepsi KARARLARIM 1 kalibrasyon kalemleri). `testler/sonda_kosu1/`.
- Hedef ≥ %97: **eşlenen örneklerde %100, ev kapsamasında %94,9 → TUTMADI**. Eksik 14 sınıf (427 ev; en büyükleri 7×3,4×7 dükkân 182, 5×3,4×9 teras 118, 4×3,4×8 dükkân 47) + doku 7×6×3,4 düz kulübe + 4×4×2,2 kiremit kulübe: `model_iste.md` (model, ölçü, neden). Kural (G29 Hedef 7): kapsama tam değil → **v2 bayrağı KAPALI** (kural gevşetilmedi). `EVMODEL=1` ile açılınca modelsiz 22 anahtar prosedürel kalır.
- Pilot mahalle (İstanbul gezisi dünyası, Ayasofya yolu, aynı ev v=55 sira~dam; `EVMODEL=1`): `kare/pilot/{once,sonra}_*.jpg`; `basarim/pilot_*.txt`. Renk ΔRGB 0,033–0,040 (eşik 0,06) TUTAR.
- Başarım (önce = EVMODEL=0 | sonra, ılık; çizim / üçgen / video MB): sokak göz 424/0,88M/757 → 450/1,08M/1021; cephe 523/1,27M/765 → 554/1,48M/1029; köşe 449 → 460; 70 m 589/1,05M/781 → 610/1,10M/1046; 200 m 571/1,27M/786 → 731/1,69M/1049; 300 m 539/1,22M/785 → 650/1,48M/1049. Bütçe (çizim ≤ +250, üçgen ≤ ×3, video ≤ +300 MB): **TUTAR** (en çok +160 çizim, ×1,33, +264 MB). Video +840 MB'tan +264'e: ev3 dokuları kayıpsız (compress/mode=0, `detect_3d` yalnız düzenleyicide tetiklenir) → VRAM sıkıştırmalı (S3TC/ETC2) içe aktarım (`*.jpg.import`).
- Yükleme (ev_kare dünya kuruluşu, ms): önce 34 359; sonra soğuk 66 218 (eğme + LOD üretimi ve diske yazma, model katmanı 12,8 sn) → ılık 39 807 (diskten 394 ağ; katman 2,75 sn, `pismis_ag` 4,0 sn). Geometri tek (DÜZELTME 7): dış hat yakın bantta `material_override`; eğilmiş + LOD'lu ağ (ve aynası) `user://ist_onbellek/ev3e/`.
- Ezme kanıtı: modelin kendi tentesi +0,03'e çekilince cephede lacivert bez şeridi kalıyordu → cephenin 0,06 arkasına (kare `pilot/sonra_sokak_goz.jpg`).

## Faz B: TAMAM (kapsam KARARLARIM 3)
- `IstSehir._houses` (DÜZELTME 11): `_layers` sonunda tek satır `IstEvModel.katmanlar_houses`; anahtarları `hazirla`'dan önce gelirse kurala girer, sonra gelirse hemen (modelsiz anahtar prosedürel kalır, görünmez ev olmaz); `_layers`'ın orta MultiMesh'i model evlerde MODEL_M'den başlar (çift çizim yok). Bulgu: Bölüm 24 v2 dünyasında `_houses` çağrılmıyor (ISTEVLER satırı yok; `EV29B anahtar` listesi = `_layers2`'nin 299 anahtarı) — kabul karesi o yüzden alınamadı; kod yolu eski dünyada (SiegeField + v2 attach) çalışır.
- Mahalle dokusu evleri (DÜZELTME 10): `mahalle_doku.gd` iki satır (`IstEvModel.doku_ev`): prosedürel ev kurulur (çarpışma aynı), gövde görüntüsü gizlenir, dış merdiveni kalır, yerine eğilmiş model. Tabloda: 7×6×3,4 teras ✓, 7×6×3,4 kiremit kulübe ✓, 4×4×2,2 düz kulübe ✓; 7×6×3,4 düz kulübe ve 4×4×2,2 kiremit kulübe ✗ (model iste).
- ByzCity hub: model yok → KARARLARIM 4: hub bölümleri (6, 10h, 12b, 13, 23, 24) KAPALI (`PROSEDUREL_BOLGE`), "model iste" Faz 0'da gönderildi.
- CityHouses, galata, fallen_city/31o, petrion, horn_world: yalnız ölçüm tablosu `eski_dunya_olcum.md` (en yakın ev3 sınıfı ve %20 sınırı; CityHouses 5/7, ByzCity 2/4, fallen 4/9, galata 2/6, petrion 2/2) → G29c.
- Gece ışıkları: G29 yolu (pencere levhaları ve hayat_veri noktaları `_yuzler` üstünden eğilmiş ağa ışınla).
- Çatı rotası (`c_*`): v2'de `model_mi` c_* için yanlış (DÜZELTME 8 G29) → parçalar prosedürel; ayak noktası ölçümü Faz D.

## Faz C: TAMAM
- `GorselDil.KURAL["ev3"]` (yalnız yeni satır; ORTAK gölgelendirici aynı): `gmodel_kat="ev3"` EvMM/doku model düğümlerinde; ayrıntı `assets/textures/ev3_ayrinti.res` (512 px döşenebilir izotropik sıva + taş derzi + ince tane, ortalama 0,5, std 0,10, mip'li; kaynak `tools/ev3/ayrinti_doku.py`, `tests/_ev29b/ayrinti_res.gd`), 1,2 m, güç 0,22, yalnız parlaklık, 70 m'de söner (b9_d1). Renk sınırları "yapi" ile aynı (renk kuralı bozulmaz: ΔRGB 0,040).
- Kareler `kare/ayrinti/`: `ayrintisiz_*` (G29B_AYRINTI=0) / `ayrintili_*`, yakın kırpım `kiyas_kose_yakin.jpg`. Ortalama piksel farkı: köşe 0,84/255, 300 m 0,83/255 (uzakta parıltı yok: ayrıntı söner).

## Faz D: TAMAM
- Son eğme tablosu: 164 / 176 sınıf, 339 kayıt; Bölüm 24 evlerinin 7647 / 8324'ü (%91,9). Sonda (`testler/sonda_son/`): **745 / 745** (yeni tanım), eski tanım 483. Hedef %97 (ev kapsaması) TUTMADI → v2 bayrağı kural gereği KAPALI; `model_iste.md` (10 v2 sınıfı, 677 ev + 2 doku ölçüsü).
- Son düzeltmeler: demirci açık ağzına prosedürel koyu levha (cephe bileşik yüzde ölçülür); ezme düzlemi ölçülen cephede kalır (kalıntı düzeltmesiyle kaymaz); ince (< 1 m) üst bantta yan/arka ışını yok; kalıntı turları salınırsa geçen tur.
- Testler (`testler/`): parse PASS; sözleşme altılısı birebir (SURSOZLESME 13/8, SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837); CITYCHECK 24/31o, STREETCHECK, WALKCHECK, FLIGHTCHECK, MAPCHECK PASS; ISTBOS şehir içi %0,9; BIRLIK kategorisiz 0; bölümler ×2 16/16 + 16/16; GMODEL=0 16/16; ZFIGHT 0; tam paket GDERI=0 457 PASS / 0 FAIL, GDERI=1 459 PASS / 0 FAIL (rc=1'ler: önceden var ch21o ZFIGHT; GDERI=0'da yük altında ch19 VISAUDIT ve parça 1'de çıktısız iki koşu — tek başına PASS).
- Yükleme (kural kipi) önce/sonra aynı; model katmanı açıkken ılık +5 sn, soğuk +32 sn (`rapor.md` §4).
- Rapor: `rapor.md`.
