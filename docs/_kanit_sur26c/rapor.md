# G26c raporu — surlar modüler kitle, mekân kalanları

Dal `wip/sur26c` (taban `wip/ist2-birlesik` 359e2dac4; paket `wip/gmekan-paket` 2000ad5a2 → f51705a6 → 9aa70893 → f50af6c2
her faz başında birleştirildi). Kanıt: `docs/_kanit_sur26c/` (`olcum.md`, `ton.md`, `kare/`, `testler/`).

Özet: Bu turdaki paketle **yalnız Marmara kuleleri** ölçü, yol ve ton şartlarının hepsini tutuyor; orada model kuleler varsayılan
açık (181 kule, v2 şehri). Kara surları, Haliç geçitli kuleleri, Blakherna ve Galata için pakette oyunun çarpışmasına birebir
oturan parça yok (ölçü ±%10 dışı ya da sur yolu kapısı/teras korkuluğu/oda çarpışmayla çelişiyor); oralar tek üslup
prosedürel kalır, eski G26 pilotu (ret sebeplerinin kökeni) kaldırıldı, "model iste" listesi kesin ölçülerle aşağıda (§6).
Mekân kalanlarından Edirne camisi, 21o lağımı ve Büro tavanı yapıldı; otağ, Lykos, Tekfur, ordugâh meydanı, Bukoleon ve
Küçük Ayasofya yapılmadı (gerekçe §5). Sahibine on kare: `kare/sahip_01…10_*.jpg`.

## 1. Hedef tablosu

| madde | sonuç | kare / kanıt |
|---|---|---|
| Sur kiti: modüler parça, çarpışma/yol/oyun noktaları birebir | Kit (`scripts/world/ist/sur_kit.gd`): eksen başına host ölçeği (±%10), teras kotu çapası, yol şartı, tek ton, lod 0 `kur` / lod 1 `coklu`. Çarpışma kaynağın kutularında; sözleşme altılısı varsayılan ve `GMODEL_SUR=1` koşularında birebir (§3) | `olcum.md`, `testler/denetim_*` |
| Pilot (Mesoteikhion/Romanos) | Uyan model yok (kuleler: kapı/teras/oda çelişkisi; paneller: kalınlık −%26/−%29, dendan boşluğu yol düzeyinde). Pilot uyan tek kesime alındı: **Marmara (v2)** | `olcum.md` §2–3, `kare/marmara/` |
| Kesimler: kara (yeni set, v2, eski dünya) | Prosedürel (tek üslup); kit kuleleri eler, `SurKit.kalan` | `kare/ret/` |
| Kesimler: deniz | Marmara: model kule (AÇIK). Haliç geçitli kuleler: kurulmaz (model geçitsiz). Bölüm deniz setleri (`sea_walls.gd` vb.): kit bağlanmadı (bölüm başına kare/yol doğrulaması yapılmadı) | `kare/marmara/` |
| Blakherna, Galata | Prosedürel (Blakherna kulesi kapısız; Galata kulesi %43 oran dışı) | `olcum.md` §3 |
| Dilimler kesim uzunluğuna, kule tipleri kurucunun formülünden | Kule tipi `[0,1,0,2]`/büyük/dış `(sira+cx)%2` formülünden kit yuvasına (`surlar.gd` `_kit_ic/_kit_dis`); dilim/panel kurulmadı (ölçü dışı) | — |
| Birleşim, dendan kesintisiz, sur yolu kule geçidinden | Marmara: model teras = çarpışma teras (fark 0,001 m), yan yüz farkı 0,082 m (≤ 0,15), taban 0 (havada değil). Kule terası yürünmez (yan korkuluk çarpışması 1,6 m, merdiven ağzı yok); dendan sırası gövdede prosedürel, kule önünde kesik | `SURKITSONDA PASS`, `kare/marmara/sonra_d1_kiyi.jpg`, `sonra_d1_yol.jpg` |
| Gedik ve hasar | Kara surlarında model yok → gedik aşamaları prosedürel (değişmedi) | `kare/ret/07_gedikten.jpg`, `09_havadan_gedik.jpg` |
| Tek palet / iki renk yok | `SUR_TON` 0,78·0,71·0,635, `SUR_GECE` 0,9·0,8·0,55; ΔRGB gündüz %4,4, gece mutlak 0,000 (≤ %6) | `ton.md`, `kare/marmara/sonra_ton_*.jpg` |
| Uzak görünüş | Marmara lod 1 diş sırası (eskiden düz üst), lod 2 dişli uzak siluet (kutular yalnız çarpışma, ağları silindi; v2 uzak hücre pişirmesi gizli ağı da topluyordu) | `kare/marmara/sonra_d1_ova.jpg`, `uzak*.jpg` |
| Varsayılan açık ancak tek üslupsa | Kesim başına bayrak: `SurKit.KABUL = ["marmara"]`; `GMODEL_SUR=1` adayları açar (bugün kara/deniz seti/Blakherna/Galata adaylarında uyan model yok), `GMODEL_SUR=0` hepsini kapatır | §2 |
| Ret ölçütleri (G26 01–10) | Kara kesiminde model yok → asılı mazgal, dendansız perde, eğik levha, havada sandık, iki renk olamaz; aynı on açı `GMODEL_SUR=1` ile | `kare/ret/01…10` |
| Otağ çevre perdesi + çok bölmeli dış | YAPILMADI (§5) | — |
| Lağım tüneli (21o) | Toprak duvar (çarpışma yüzünün ardında eğri, kabarık; "dirt"), toprak taban, enine tavan kalasları + boyuna kirişler; yol ve uzunluk aynı | `kare/mekan/once_21o_*`, `sonra_21o_*` |
| Tekfur | YAPILMADI (§5) | — |
| Lykos köprüsü | YAPILMADI (§5) | — |
| Edirne (34o) camisi | Üç Şerefeli siluetiyle aynı ölçüde dokulu: beden ve minareler kesme taş, şerefeler mermer, kubbe ve külahlar kurşun; yeni saray kesme taş | `kare/mekan/once_34o_*`, `sonra_34o_*` |
| Ordugâh meydanı | YAPILMADI (§5) | — |
| Büro çift armatür | Kaynak: Bölüm 3 alarm çakarları floresanlarla aynı tavan hattında (z −8'de üst üste, −2/−14/−32'de 1 m yanında). Çakarlar duvara (3,1 m, lento/duvar bandı), sırayla iki yanda, floresan aralarına | `kare/mekan/once_3_tavan.jpg`, `sonra_3_tavan.jpg` |
| Bukoleon açısı, Küçük Ayasofya köşesi | YAPILMADI (§5) | — |

## 2. Kesim → parça → ölçü

| kesim | bayrak | parça | model | ölçü (oyun) | çarpan (x · y · z) | not |
|---|---|---|---|---|---|---|
| Marmara (v2, k = 1) | AÇIK | kule | `deniz_kule_kare` | 8,0 × 7,6, teras 14,5, dip −0,6 | u 1,085 × (1,027 · 0,986 · 0,974) → sapma %2,7 | 181 kule; lod 1 `coklu` |
| Marmara | AÇIK | gövde, korkuluk, diş, kapı | prosedürel (deniz suru kalemi) | — | — | `deniz_sur_dilim` boy −%24, şevli taban 1,4 m taşar |
| Kara (yeni set, v2, eski dünya) | KAPALI | iç kule tur 0/1/2 | `sur_ic_kule_kare3k` / `sekiz4k` | 9 × 11,15, teras 19, kapı 12,03 | ölçü uyar | teras korkuluğu içeride (1,35 / 0,75 m) ↔ çarpışma korkuluğu dışarıda (+0,46); oda 7,6 × 9,75 ↔ tünel 2,2 |
| Kara | KAPALI | büyük kapı kulesi | `sur_kapi_kulesi4` | 11,7 × 12,35 | %9,6 | kulenin içinden zemin geçidi (KARARLARIM 7) |
| Kara | KAPALI | dış kule | `sur_dis_kule3`, `sur_dis_kule_yarim4` | 4,5 × 6,6, teras 13 | %12,4 / %32,6 | teras ağzı yok |
| Kara | KAPALI | gövde | `sur_ic_panel4`, `sur_dis_panel4` | T 5 / OT 2,6 | kalınlık ×1,39 / ×1,63 | dendan boşluğu yol düzeyine iner (çarpışma korkuluğu sürekli) |
| Haliç (v2, 80 m modül) | KAPALI | kule | `deniz_kule_kare` | 7 × 7, teras 14 | %1,0 | sur yolu kulenin içinden (9 m) + teras kapısı; model geçitsiz |
| Blakherna | KAPALI | kule | `blakherna_kule` | 8 × 8 / 9 × 9 | %9,6 / %0,7 | sur yolu yan kapıları yok |
| Galata | KAPALI | burç | `galata_kule` | 7 × 8,6, teras 10 | %43,3 | — |

## 3. Testler

Çıktılar `docs/_kanit_sur26c/testler/`.

| test | koşu | sonuç |
|---|---|---|
| Parse | son kod | `PARSECHECK PASS scripts=388` |
| Sözleşme altılısı, varsayılan | `denetim_varsayilan/`, son kodla tekrar `denetim_son/` | `SURSOZLESME PASS kalem=13 kesim=8` · `SUROYUN nokta=519 havada=0 gomuk=0 katida=0` · `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` · `ESYATEST PASS` · `HALICSONDA OZET carp=661 karma=3854034809` · `MARMARASONDA OZET carp=1837 karma=2250736444` (birebir) |
| Sözleşme altılısı, `GMODEL_SUR=1` | `denetim_gmodel_sur1/` | aynı altı satır, birebir |
| Tam paket `tests/run_tests.sh` dört parça (`MAXFPS=20`, `GDERI=0`) | `tam_kosu1/` (ozet.txt) | 454 AUTOTEST PASS, FAIL 0, TIMEOUT 0, VISAUDIT 0, WALKTHRU 0, GORUNMEZZEMIN 0, YUKLEMEAUDIT_KESIN 0; CITYCHECK/STREETCHECK/WALKCHECK/FLIGHTCHECK/MAPCHECK/MENURETURN/WORLDCHECK/PLAYCHECK PASS. Bulgular: (1) ZFIGHT `chapter21o` (giriş kuyusu tabanı ↔ ilk tünel tabanı; G26b'nin ilk tam koşusunda da aynı satır) → düzeltildi; (2) SCRIPT ERROR "Nil → PackedVector3Array" iki kez (Bölüm 16 `late`, Bölüm 9 `cube`) |
| Düzeltme sonrası | `bolum_duzeltme_21o/`, `tekrar_script_error/`, `zfight/` | 21o dört çeşit PASS; Bölüm 16 `late`, 9 `cube`, 9 `fatih` PASS, SCRIPT ERROR 0; ZFIGHT taraması 62 sahne, bulgu 0 |
| Sur ve mekân bölümleri, `GMODEL_SUR=1` (varsayılan çeşit; DÜZELTME 14 listesi: 0 6 7 8y 10h 12b 13 17 17o 18b 19 19o 20 20o 21 21o 22 22o 23 24 25 26 26o 27 28o 29 29o 30 30o 31o 32o 33o 34o 36b 37o 38o 41o 42b 43o 3 9 10a 12) | `bolum_gmodel_sur1/` | `KOSU=43 PASS=43 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=0 WALKTHRU_HATA=0 GORUNMEZZEMIN=0 YUKLEME_KESIN=0` |
| Sonda / ton | `kare/marmara/` | `SURKITSONDA PASS teras_fark=0.001 yan_fark=0.082 taban=0.000`; SURKITTON gündüz %4,4 PASS, gece mutlak 0,000 PASS |

Sapmalar (dürüst kayıt):
- "Sur bölümleri bütün çeşitleriyle ×2" tam karşılanmadı: bütün çeşitler bir kez (tam paket, varsayılan bayrak), ikinci koşu
  yalnız varsayılan çeşitlerle ve `GMODEL_SUR=1` ile (43 koşu). Bayrak açıkken kara kesimindeki tek fark kitin elemesi (model
  kurulmuyor); Marmara iki koşuda da açık.
- SCRIPT ERROR "Nil → PackedVector3Array": tam paketin yük altında iki kez, ZFIGHT taramasında (sahne 6 sn'de değiştirilirken)
  Bölüm 3'te bir kez çıktı; tek başına ve dörtlü paralel 8 tekrarda çıkmadı, yığın izi yakalanamadı. G26b'nin ilk tam koşusunda
  (`docs/_kanit_mekan26b/testler/tam_kosu0_ilk/`) aynı satır var: önceden var olan, bölüm kapanırken yarım yüklenmiş kaynak
  yarışı. `GModel.pismis_ag/konma/yuzey_y`'ye G26b korumasının eşi eklendi (imza aynı); Bölüm 3'teki tekrar bu korumadan
  sonra olduğundan kaynak başka bir köşe dizisi okuması (adaylar: `World1453.bake` normal dizisi, `Dressing`, `Scenery`).
  Açık kalem.
- Tam paket sarmalayıcısı 2 saatlik arka plan sınırında durduruldu; dört parçanın bölüm koşuları ve paket sonu denetimleri
  (MENURETURN) tamamlanmıştı, ZFIGHT döngüsü 21o'da kesilmiş olabileceğinden ayrıca bütün sahnelerde koşuldu (`zfight/`).

## 4. Başarım ve yükleme

Marmara dilimi (v2, `marmara_suru_73`), aynı kamera, önce = taban kodu (`marmara_sur.gd` 359e2dac4), sonra = bu dal
(`tests/_sur26c/sur_kare.tscn`, 1600 × 900, opengl3):

| bakış | çizim önce → sonra | üçgen önce → sonra |
|---|---|---|
| ova (46 m) | 534 → 536 (+%0,4) | 2,68 M → 2,70 M (+%0,9) |
| kıyı | 770 → 778 (+%1,0) | 2,11 M → 2,20 M (+%4,4) |
| şehir yanı | 214 → 214 | 0,59 M → 0,60 M (+%1,7) |
| sur yolu | 632 → 646 (+%2,2) | 1,30 M → 1,39 M (+%6,7) |
| kule dibi | 158 → 162 (+%2,5) | 0,43 M → 0,44 M (+%2,4) |
| tepe 70 m | 257 → 255 | 0,56 M → 0,59 M (+%5,1) |
| uzak 420 m | 412 → 412 | 2,36 M → 2,39 M (+%0,9) |
| uzak 300 m | 500 → 502 | 2,46 M → 2,50 M (+%1,4) |

Bütçe (DÜZELTME 12: çizim ≤ önce + %15, üçgen ≤ 2×): tutuyor. Kule 181 örnek; lod 0 `kur` (kule başına bir ağ örneği), lod 1
hücreli `coklu`, lod 2 prosedürel dişli siluet (pişmiş uzak hücre).

Yükleme (`tests/load_time.tscn --only=chapter24`, iki koşu; makinede ZFIGHT taraması da koşuyordu): önce 43,6 / 43,7 s,
sonra 47,2 / 44,0 s (ilk koşuda modelin şablonu ve dokusu; ikinci koşuda +0,3 s). Tam pakette YUKLEMEAUDIT_KESIN 0.

## 5. Hâlâ kötü olanlar

- **Kara surları modelsiz.** Paketteki kara parçalarının hiçbiri çarpışmaya birebir oturmuyor (§2, §6). Kare ve sekizgen iç
  kulenin yuvaya oturtulmuş sürümleri (`*3k`, `*4k`) kapı bakımından doğru, ama teras korkuluğu gövdenin içinde: kule
  tepesindeki gülle/bayrak/kulübe korkuluğa gömülür, yürüyen oyuncu 1,35 m'ye dek duvarın içine girer.
- **Otağ (KARARLARIM 6) yapılmadı.** Çevre perdesi için uygun halka bulunamadı: Bölüm 25'in nöbetçi halkası r 10,6 (bütün çevre),
  dinleme yerleri r 7,7, sekiz çadır r 13 ± 2; perde r ≥ 16'ya düşüyor, orada Bölüm 25'in Ayasofya sahnesinde imparatorun
  yürüdüğü yol (otağa göre r 14–21) ve sancak sıraları (z −46) kesişiyor; perde çarpışmasız olursa içinden yürünür. Yan bölmeler
  (r 7,05 … 10,6 arası 3,5 m) nöbetçi halkasına çarpıyor. Öneri: perde r 16, ön ağız ±24°, Bölüm 25'in Ayasofya yolu perdenin
  dışından (kod değişikliği bölüm akışına dokunur: sahibinin kararı).
- **Lykos köprüsü** yapılmadı: dere suyu zemin düzeyinde düz şerit (`_water` y 0,04), köprü 1,6 m'lik dolu blok çarpışması; gerçek
  kemer için dere yatağı oyulmalı (arazi `IstGeo` yüksekliği) ya da kemer altı görünmez duvar kalır. `tas_kopru2` kamburu
  oyun güvertesine oturmuyor (G26b).
- **Tekfur Sarayı** yapılmadı (avlu duvarı ve kuleler kit parçalarından: kara kulesi modeli olmadığından anlamsız).
- **Ordugâh meydanı** (beyaz parçalar, yalak, çit, çadır dizilimi), **Bukoleon açısı**, **Küçük Ayasofya köşesi**: zaman
  yetmedi; dokunulmadı.
- **Bölüm deniz setleri** (`sea_walls.gd`, `horn.gd`, 18b, 38o): `deniz_kule_kare` yatayda uyuyor (%3,9) ama bölüm başına
  teras/yol ve kare doğrulaması yapılmadı; prosedürel kaldı.
- Marmara: kule terası modelde gövdeden 0,4–0,6 m içeride başlıyor; çarpışmada korkuluk iç yüzü daha dışarıda. Teras yürünmez
  (yan korkuluk 1,6 m, merdiven yolu yok), tepe noktası (`perches_msur`, kule ortası) modelin terasında (fark 0,001 m).
- Gece: bu açıda prosedürel Marmara suru (deniz yüzü) neredeyse siyah çiziliyor (önceden de); model ona eşitlendi.
- Edirne'de arka plandaki evler (`Scenery.house_mesh`) hâlâ küçük beyaz kutular (şehir evleri G29 kapsamı).

## 6. "Model iste" listesi

| ad | ölçü (m, k = 1) | tarif | neden |
|---|---|---|---|
| `sur_ic_kule_kare5` | gövde 9,0 (x) × 11,15 (z; şehir yüzü −2,65, ova +8,5), teras döşemesi 19,0 tam plan, korkuluk gövdenin DIŞINDA 0,46 m konsollu (iç yüzü gövde hattında), korkuluk 1,2 + dendan; iki x yüzünde sur yolu kapısı z −1,1…+1,1, y 12,03–15,03; içi oda 7,6 × 9,75 (duvar 0,7), oda tavanı 18,5; kaide −2'ye iner | Theodosius iç kulesi, kare (pahlı köşe 0,45) | `*3k` terası ve odası çarpışmayla çelişiyor |
| `sur_ic_kule_sekiz5` | aynı; plan `plan_ic` tur 1 (ön köşeler 2,7 pah) | sekizgen iç kule | aynı |
| `sur_ic_kule_alti5` | aynı; plan `plan_ic` tur 2 (ön uç ±2,34, yan kırık z 4,72) | altıgen iç kule | sekizgen altıgen yuvada 0,54–0,62 m plan farkı |
| `sur_kapi_kulesi5` | 11,7 × 12,35 (şehir −2,65 … ova +9,7), teras 19, korkuluk dışarıda; zemin DOLU (geçit kuleler arasında), sur yolu kapıları 12,03 | kapı yanı büyük kule | `*4`'te kulenin içinden geçit |
| `sur_dis_kule_kare5` | 4,5 (x) × 6,6 (z; dış surun şehir yüzü 17,5 … 24,1), taban dy − 2, teras 13 (OTH), korkuluk +0,3 dışarıda, iki x yanında z = 18,8'de 1,8 m korkuluk ağzı (sur yolundan basamakla çıkış) | dış sur kare kulesi | `sur_dis_kule3` oranı %12, ağız yok |
| `sur_dis_kule_u5` | aynı; ön yarım yuvarlak (r 2,25) | dış sur U kulesi | `yarim4` oranı %33 |
| `sur_ic_panel5` | 6 × 12 (yol 12,0) × 5,0; üstte 4,1 m yol, iki yanda 1,2 m sürekli korkuluk (0,45 kalın), dış yanda dendan 1,0 × 0,6 / 1,8 m adım | döşenebilir iç sur paneli | `panel4` kalınlık 3,7, dendan boşluğu yol düzeyinde |
| `sur_dis_panel5` | 6 × 8,5 × 2,6; 1,7 m yol, iki yanda 1,2 m korkuluk | döşenebilir dış sur paneli | `panel4` yol 0,6 m |
| `halic_kule5` | 7 × 7, teras 14 (9 + 5), sur yolu 9 m'de kulenin içinden z −0,9…0,9, 2,4 m geçit; terasa şehir yanında 2 m ağız | Haliç suru kulesi | `deniz_kule_kare` geçitsiz |
| `blakherna_kule5` | 8 × 8 (ve 9 × 9), sur yolu 12,03'te yan kapılar 2,2 × 3, teras 17 | Blakherna sekizgen kulesi | `blakherna_kule` kapısız |
| `galata_burc5` | 7 × 8,6, teras 10 (sur yolu düzeyinde), korkuluk 1,1 + Ghibellin dendan | Galata burcu | `galata_kule` %43 oran dışı |
