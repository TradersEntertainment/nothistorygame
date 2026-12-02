# G29b durum: SÜRÜYOR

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
