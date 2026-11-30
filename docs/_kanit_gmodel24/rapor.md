# G24 rapor — İstanbul v2 anıtları G-modelle (ilk bağlama)

Dal: `wip/gmodel24` (taban `wip/ist2-birlesik` = acbae062). Kod: `scripts/world/gmodel.gd`, `scripts/world/gmodel_esleme.gd`,
`scripts/world/ist/sehir.gd`; `govdesiz` bayrağı: `forumlar.gd`, `hipodrom.gd`, `hipodrom_aug.gd`. Testler/araçlar:
`tests/_ist/gmodel24_kare.tscn` (yakın kare + sonda), `tests/_model/gmodel24_olc.tscn` (ölçüm, dört yan, tablo),
`tests/_ist/gmodel24_testler.sh` (bölüm ×2, denetim), `tests/_ist/gmodel24_gezi.txt` (şehir bakışları). Kareler `kare/`,
çıktılar `testler/`.

## 1. Hedef maddeleri

| Madde | Durum | Not |
|---|---|---|
| GModel katmanı (`var_mi`, `kur`, hedef: ayak/boy/olcek/on/yaw/ofs/gomme) | TAMAM | Şablon önbelleği (Props.model yalnız ilk yüklemede), dış hat ÷ ölçek, malzeme önbelleği (ad, ölçek, katman, gece, yuva) |
| Çarpışma (2–6 dışbükey, `no_climb`, katman 1, lod>0 yok, paylaşılan) | TAMAM | 4 çeyrek dışbükey kabuk, ölçek köşelere gömülü, model+ölçek+açı başına önbellek |
| LOD (`generate_lods`) | TAMAM | İçe aktarma ayarı paketle geldi (true). Kopuk parçası temizlenen 3 modelde (Sergios, Pantepoptes, Polyeuktos[çıktı]) ağ yeniden kurulduğu için LOD yok (2–3 bin üçgen) |
| Eşleme tablosu (elle, kareyle) | TAMAM | 41 tekil + 4 bileşik (6 parça) denendi; 4 tekil "kötü" diye çıkarıldı → 37 tekil + 6 parça = **43 model** |
| `onayli` denetimi | TAMAM | `GModel.var_mi`; denenen 47 ve kullanılan 43 modelin hepsi `onayli` |
| Bileşik anıtlar | KISMEN | Konstantin sütunu, Tauri takı, Augustaion sütunu, Hipodrom (dikilitaş, yılanlı, örme) TAMAM; **Eugenios kulesi YOK** (görev konması + merdiven + zincir ucu; kesildi) |
| Ayasofya gövdesi | TAMAM | `_make_aya` dalı; ×1,5 ölçek ve −103° korunur; ayak 64×74 (bugünkü gövde), kubbe 35,4 m; kapak model kubbesinde |
| v2 bağlama (`_build`), etek, havada/kutu yok | TAMAM | Kurucu yerine model + taş döşeme eteği (ayak izi + 1,2 m, üstü +0,12 m; kıyıda/derede etek yok); manastır avluları (Khora, Pammakaristos) kalır |
| Yükseklik (tutucu y aynı, ≥3 cm gömük) | TAMAM | Taban yerel −0,06 m (GMSONDA taban=-0.060) |
| Pişirme dışı | TAMAM | `_bakeable` ata `gmodel` metası; GMSONDA pismis=0, dokulu=1 |
| GorselDil kararı + gece | TAMAM | İki yol kareyle karşılaştırıldı (`kare/birlik/`); **karar: GorselDil modeli de kurala çeker** (bkz. §5); gece kareleri `kare/gece/` |
| ESER.palet / `_kursun` sonrası | TAMAM | Model bu geçişlerden SONRA eklenir |
| Uzak görünüş (lod 1/2 aynı GLB, dış hatsız, gölgesiz, çarpışmasız) | TAMAM | Silüet sıçraması yok (aynı ağ) |
| Bayrak `GMODEL=0` / `--gmodel=0` | TAMAM | `_place_v2`'den önce okunur (`GMODEL bayrak` satırı) |
| Konma (görsel yüzey ±0,3 m) | TAMAM | Konma noktası görsel yüzey ile çarpışma kabuğunun ±0,25 m uyuştuğu yerde; FLIGHTCHECK PASS 43/43 |
| `it["ust"]` elle (köşe gezmesi yok) | TAMAM | Tekil eşlemelerde modelden; bileşiklerde `_ust_nokta` (model ağı dahil) |
| Kanıt kareleri | KISMEN | Yakın kareler 45 anıt × (göz + tepe) önce/sonra TAMAM; bölüm bakışları **bölüm koşusundan değil**, aynı yerlerden v2 şehrine bakan gezi kareleriyle (bkz. §3 not) |
| Testler | bkz. §3 | |

## 2. Eşleme tablosu

Üçgen ve süre: `tests/_model/gmodel24_olc.tscn ucgen=1` (lod 0; kurma ms = kurucu çağrısı, model = önbellekli kurma;
parantezde ilk yükleme: GLB + malzeme dönüşümü + kopuk temizliği + çarpışma kabuğu, açılışta bir kez). Ham:
`testler/esleme_tablo.txt`. Ayak izi = bugünkü kurucunun GÖVDE izi (yüksekliği < 0,6 m parçalar hariç); ek yapıları
da sayan kurucularda elle küçültüldü (Havariyun 40×40, Pantokrator 42×42, Studios 30×44, Peribleptos 24×24, Milion 12×12).
Boy üst sınırı = bugünkü gövde boyu × 1,35 (Havariyun, Pantokrator, Polyeuktos × 1,5; Blakhernai harabesi × 1,6).
Ön yüz: modüllerin kuralı (kemer/güneybatı kiliseleri apsis +x, kuzeybatı ve Aya İrini apsis −z, Galata +z güney/deniz,
Marmara +z deniz) ile modelin dört yan karesinden bulunan giriş cephesi.

| v2 kimliği | model | uyum (hedef) | ön yüz | üçgen önce → sonra | kurma ms önce → sonra (ilk yükleme) | kare | karar |
|---|---|---|---|---|---|---|---|
| ayasofya | ayasofya | ayak 64.0×74.0 | +x | 36256 → 6534 | 144.0 → 0.31 (86) | kare/yakin/yakin_ayasofya.jpg | kabul |
| aya_irini | aya_irini | ayak 28.4×77.7 · boy ≤ 32.7 | +z | 3150 → 2656 | 134.0 → 0.26 (61) | kare/yakin/yakin_aya_irini.jpg | kabul |
| sergios | sergios | ayak 32.1×34.6 · boy ≤ 33.3 | -z | 2256 → 2969 | 11.4 → 0.31 (68) | kare/yakin/yakin_sergios.jpg | kabul |
| havariyun | havariyun | ayak 40.0×40.0 · boy ≤ 26.5 | -z | 10402 → 4130 | 100.6 → 0.26 (68) | kare/yakin/yakin_havariyun.jpg | kabul |
| pantokrator | pantokrator | ayak 42.0×42.0 · boy ≤ 27.8 | -z | 14682 → 4534 | 88.2 → 0.34 (71) | kare/yakin/yakin_pantokrator.jpg | kabul |
| khora | khora | ayak 20.6×25.5 · boy ≤ 20.8 | -z | 12628 → 2806 | 35.2 → 0.29 (54) | kare/yakin/yakin_khora.jpg | kabul |
| pammakaristos | pammakaristos | ayak 18.4×24.0 · boy ≤ 22.1 | -z | 13472 → 2866 | 25.4 → 0.19 (49) | kare/yakin/yakin_pammakaristos.jpg | kabul |
| lips | lips | ayak 16.2×22.6 · boy ≤ 20.0 | -z | 12268 → 3125 | 29.9 → 0.20 (51) | kare/yakin/yakin_lips.jpg | kabul |
| pantepoptes | pantepoptes | ayak 14.8×11.1 · boy ≤ 18.6 | -z | 6256 → 2280 | 17.4 → 0.18 (52) | kare/yakin/yakin_pantepoptes.jpg | kabul |
| kalenderhane | kalenderhane | ayak 19.9×16.5 · boy ≤ 22.8 | -z | 6304 → 3145 | 15.3 → 0.23 (60) | kare/yakin/yakin_kalenderhane.jpg | kabul |
| gul | gul | ayak 18.0×14.8 · boy ≤ 20.8 | -x | 6280 → 2786 | 16.2 → 0.20 (52) | kare/yakin/yakin_gul.jpg | kabul |
| vefa | vefa | ayak 12.4×9.4 · boy ≤ 17.0 | -x | 6220 → 2839 | 14.9 → 0.20 (49) | kare/yakin/yakin_vefa.jpg | kabul |
| myrelaion | myrelaion | ayak 14.2×18.3 · boy ≤ 18.9 | -x | 1520 → 2576 | 6.0 → 0.33 (53) | kare/yakin/yakin_myrelaion.jpg | kabul |
| andreas | andreas | ayak 17.6×15.8 · boy ≤ 16.2 | +z | 5264 → 2640 | 12.3 → 0.26 (67) | kare/yakin/yakin_andreas.jpg | kabul |
| diomedes | diomedes | ayak 11.3×10.9 · boy ≤ 8.4 | +z | 1206 → 2125 | 4.4 → 0.25 (58) | kare/yakin/yakin_diomedes.jpg | kabul |
| peribleptos | peribleptos | ayak 24.0×24.0 · boy ≤ 14.3 | -x | 6046 → 3858 | 145.5 → 0.22 (68) | kare/yakin/yakin_peribleptos.jpg | kabul |
| studios | studios | ayak 30.0×44.0 · boy ≤ 18.1 | +z | 11028 → 3345 | 23.7 → 0.16 (55) | kare/yakin/yakin_studios.jpg | kabul |
| petra | petra | ayak 16.2×23.4 · boy ≤ 13.4 | -z | 3516 → 2460 | 9.0 → 0.18 (48) | kare/yakin/yakin_petra.jpg | kabul |
| blakhernai_kilise | blakhernai_kilise | ayak 26.2×23.6 · boy ≤ 9.6 | -z | 2868 → 2900 | 8.4 → 0.29 (56) | kare/yakin/yakin_blakhernai_kilise.jpg | kabul |
| tekfur | tekfur | ayak 44.2×32.2 · boy ≤ 19.4 | -z | 6700 → 4060 | 51.1 → 0.26 (59) | kare/yakin/yakin_tekfur.jpg | çıkarıldı — kötü: model düz bir küp; surun kulelerine gömülüyor, bugünkü avlulu saray daha iyi okunuyor (yakin_tekfur_tepe) |
| bukoleon | bukoleon | ayak 42.1×28.7 · boy ≤ 18.2 | -x | 9948 → 4082 | 20.8 → 0.21 (64) | kare/yakin/yakin_bukoleon.jpg | çıkarıldı — kötü: model yalnız ince bir cephe dilimi; bugünkü 42 m'lik deniz sarayının yerinde küçük ve tek başına kalıyor (yakin_bukoleon_tepe) |
| galata_kulesi | galata_kulesi | boy 45.0 | -z | 2948 → 3486 | 10.4 → 0.18 (65) | kare/yakin/yakin_galata_kulesi.jpg | kabul |
| palazzo_comune | palazzo_comune | ayak 23.6×15.2 · boy ≤ 21.2 | -x | 2004 → 3141 | 5.6 → 0.21 (88) | kare/yakin/yakin_palazzo_comune.jpg | kabul |
| san_domenico | san_domenico | ayak 21.4×32.9 · boy ≤ 38.5 | +z | 1872 → 3256 | 7.3 → 0.20 (51) | kare/yakin/yakin_san_domenico.jpg | kabul |
| san_francesco | san_francesco | ayak 14.9×20.4 · boy ≤ 24.2 | +z | 1552 → 3327 | 6.1 → 0.29 (52) | kare/yakin/yakin_san_francesco.jpg | kabul |
| san_benedetto | san_benedetto | ayak 11.1×16.0 · boy ≤ 16.9 | +z | 1540 → 2599 | 6.6 → 0.21 (61) | kare/yakin/yakin_san_benedetto.jpg | kabul |
| san_michele | san_michele | ayak 9.6×16.0 · boy ≤ 13.0 | -z | 1228 → 2017 | 8.1 → 0.16 (54) | kare/yakin/yakin_san_michele.jpg | kabul |
| galata_loca | galata_loca | ayak 12.5×7.0 · boy ≤ 11.3 | +x | 1104 → 2432 | 4.5 → 0.23 (60) | kare/yakin/yakin_galata_loca.jpg | kabul |
| ceneviz_evi | ceneviz_evi | ayak 9.6×11.7 · boy ≤ 15.5 | -z | 982 → 1744 | 4.3 → 0.35 (56) | kare/yakin/yakin_ceneviz_evi.jpg | kabul |
| galata_ambar | galata_ambar | ayak 31.9×14.7 · boy ≤ 16.1 | -z | 1180 → 1690 | 5.2 → 0.18 (49) | kare/yakin/yakin_galata_ambar.jpg | kabul |
| anemodoulion | anemodoulion | boy 16.9 | -z | 1062 → 2805 | 3.4 → 0.19 (55) | kare/yakin/yakin_anemodoulion.jpg | kabul |
| arkadius | arkadius | boy 36.0 | -z | 4464 → 1834 | 7.0 → 0.22 (47) | kare/yakin/yakin_arkadius.jpg | kabul |
| markianos | markianos | boy 11.4 | -z | 1100 → 1544 | 3.2 → 0.21 (76) | kare/yakin/yakin_markianos.jpg | kabul |
| philadelphion | philadelphion | ayak 18.6×16.2 · boy ≤ 14.2 | -z | 1584 → 2627 | 5.0 → 0.18 (61) | kare/yakin/yakin_philadelphion.jpg | kabul |
| milion | milion | ayak 12.0×12.0 · boy ≤ 14.0 | -z | 980 → 1856 | 3.1 → 0.20 (57) | kare/yakin/yakin_milion.jpg | kabul |
| polyeuktos | polyeuktos | ayak 35.4×41.9 · boy ≤ 8.2 | -z | 3736 → 3007 | 16.5 → 0.19 (54) | kare/yakin/yakin_polyeuktos.jpg | çıkarıldı — kötü: harabe alanının döşemesi ve sütun tamburları kalkıyor, geniş boş bir arsanın ortasında küçük bir parça kalıyor (yakin_polyeuktos_tepe) |
| zeuksippos | zeuksippos | ayak 25.0×39.3 · boy ≤ 11.2 | -z | 5300 → 3252 | 17.0 → 0.26 (67) | kare/yakin/yakin_zeuksippos.jpg | kabul |
| nea | nea | ayak 24.7×45.0 · boy ≤ 28.1 | -z | 3868 → 3101 | 17.0 → 0.20 (61) | kare/yakin/yakin_nea.jpg | kabul |
| kopru | kopru | ayak 8.0×21.1 · boy ≤ 3.5 | -z | 408 → 1568 | 1.5 → 0.22 (54) | kare/yakin/yakin_kopru.jpg | çıkarıldı — kötü: model sarı-yeşil lekeli moloz yığını, köprü okunmuyor (yakin_kopru_tepe) |
| degirmen | degirmen | ayak 8.9×14.2 · boy ≤ 9.2 | -z | 836 → 2404 | 3.4 → 0.21 (58) | kare/yakin/yakin_degirmen.jpg | kabul |
| kayikhane | kayikhane | ayak 20.4×11.3 · boy ≤ 13.6 | -z | 980 → 1868 | 3.2 → 0.22 (46) | kare/yakin/yakin_kayikhane.jpg | kabul |

Bileşik parçalar (kurucu `govdesiz` bayrağıyla yalnız o parça olmadan; konum ve boy modülün ölçülerinden):

| v2 kimliği | parça → model | yer / boy | karar |
|---|---|---|---|
| konstantin | porfir sütun (kaide + basamak) → konstantin_sutun | (0, 0,1, 0); boy = `Y.sutun` tepesi | kabul (kare/yakin/yakin_konstantin.jpg) |
| tauri | zafer takı (orta + yan kemer) → tauri_tak | g düğümü (−wx·0,95); boy = kemer tepesi + 0,4 | kabul (yakin_tauri) |
| augustaion | Iustinianus sütunu (basamak, kaide, gövde, başlık, atlı) → augustaion_sutun | (0, 0,18, 0) | kabul (yakin_augustaion) |
| hipodrom | dikilitaş / yılanlı sütun / örme dikilitaş (kaideleriyle) | spina üstü (y 1,0), `_spina_z` | kabul (yakin_hipodrom) |
| halic_eugenios | kule → eugenios_kule | — | **kesildi** (görev konma noktası kulenin yürünür tepesinde, merdiven ve zincir ucu kurucuya bağlı) |

## 3. Testler

__TESTLER__

## 4. Başarım ve yükleme

__BASARIM__

## 5. Kararlar ve hâlâ kötü olanlar (dürüst)

- **GorselDil (DÜZELTME 2):** İki yol karşılaştırıldı (`kare/birlik/birlik_*.jpg`; sol muaf, sağ kurala çekilmiş). Muaf
  modeller ev dokusunun yanında fazla doygun turuncu duruyor (Havariyun), gece ay ışığı tabanı yok (kendi öz-ışık
  yaklaşımım gecede Aya İrini'yi neredeyse kara bıraktı). Kurala çekilen modeller boyalı dokusunu koruyor, karşıtlık ve
  doygunluk şehrinkine iniyor, gece tabanı GorselDil'den geliyor. **Karar: kurala çekilir** (tek görsel dil). Muaf yol
  `GMODEL_BIRLIK=0` ile duruyor.
- **Çıkarılanlar (kötü):** Bukoleon (ince bir cephe dilimi; 42 m'lik deniz sarayının yerine küçük bir parça), Tekfur
  (düz küp, kara surunun kulelerine gömülü), Lykos köprüsü (sarı-yeşil lekeli moloz yığını), Polyeuktos (harabe
  alanının döşemesi ve tamburları gidiyor, boş arsanın ortasında küçük parça). Kanıt `kare/yakin/yakin_<ad>.jpg`
  (sağ kare çıkarılmadan önceki hâl). Bugünkü kurucuları kalır.
- **Ölçek farkları:** Aya İrini'nin modeli kubbeli kısa bir kilise; bugünkü kurucu uzun bir bazilikaydı (gerçeği
  bazilika). Kayıkhane modeli kayık sundurması değil, küçük bir kulübe. Zeuksippos ve Nea harabe modelleri bugünküden
  derli toplu (yayılmış harabe alanı daha küçük). Petra'nın bugünkü avlu duvarı (kurucunun parçası) modelle gidiyor.
- **Görüntü uyumu:** Model ayrıntısı çevredeki prosedürel evlerden belirgin biçimde yüksek; GorselDil farkı azaltıyor
  ama kapatmıyor (evler ve sur kiti ayrı görevler).
- **Yön:** Kilise modellerinin çoğu dört yanda kapılı; giriş cephesi kareden seçildi, kesin değil (Sergios,
  Diomedes, Pantepoptes, Kalenderhane belirsiz).
- **Kamera:** Yakın karelerin bir kısmında göz hizası kamerası komşu yapının içine düşüyor (kara kare); tepe karesi
  her anıtta geçerli.
- **Bölüm kareleri:** Gerçek bölüm koşusundan (dialogshots) değil, aynı yerlerden v2 şehrine bakan gezi kareleri
  (yazılımla çizimde bölüm başına 20–40 dk; süre). Değişen yalnız v2 şehrinin anıtları olduğundan aynı görüntüyü verir;
  bölümün kendi sahnesi (hub, ByzCity) değişmedi.
- **24'teki Ayasofya:** 24'ün ilk yarısı byz_walls bölgesinde (ISTBAGLAMA temizle bolge=byz_walls sehir_oge=3: v2
  Ayasofya kalkmıyor, uzakta görünen v2'nin modeli); ikinci yarı ("aya" parçası) ByzCity'nin kendi `aya_exterior`'ı:
  bölümün kendi sahnesi, kapsam dışı (değişmedi).
- **Eugenios kulesi** kesildi (yukarıda).

## 6. Sonraki görevler için öneriler

- **Evler (binlerce):** GModel tek örnek başına MeshInstance kuruyor; evlerde MultiMesh şart (şablon ağı + örnek
  dönüşümleri; dış hat malzemesi ölçek başına değil, birim ölçekli ağ). Ayak izi damgası (`evler.gd:702`) değişmemeli.
- **Sur kiti:** Sözleşme altılısına bağlı; model yalnız görsel kabuk olmalı, çarpışma bugünkü kutularda kalmalı (sur
  oyununun noktaları kutulara göre ölçülüyor).
- **Eski dünya (World1453/CityPlan):** `World1453.bake` dokuyu ortalama renge indiriyor: modeller pişirme dışı kalmalı
  (aynı `gmodel` meta istisnası); uzak hub kopyası (`ByzCity.far_hub`) da aynı.
- **Kötü çıkan modeller** yeniden üretilmeli: Bukoleon (tam deniz cephesi, 3:1 uzun), Tekfur (avlulu saray), Lykos
  köprüsü (tek gözlü taş köprü), Polyeuktos (yayılmış harabe alanı + döşeme); Aya İrini için bazilika.
- **Kopuk parça:** üretici kimi modelde ana gövdeden ayrık kırıntı bırakıyor; GModel atıyor ama pakette düzeltilmeli.
