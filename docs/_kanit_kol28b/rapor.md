# G28b raporu: birinci şahıs kollar gerçek modelle (parmak iskeletli)

Dal `wip/kol28b` (taban `wip/aa27fix` 3d594709 + `wip/gmekan-paket` 946d3653). Ayrıntılı günlük: `durum.md`.
Kareler `kare/` altında (önce = prosedürel `HandRig`, sonra = model kol).

## 1. Hedef tablosu

| Madde | Sonuç | Kare |
|---|---|---|
| 1. Kol iskeleti (numpy, KARARLARIM 1) | TAMAM: 5 kol, 17 kemik (kaftanda 20: altıncı parmak), 8 etki, harmonik ağırlık; komşu parmak ağırlığı 0; bilek kesiti ≥ %98. Kenar uzaması ölçütü (≤ 1,5×) TUTMADI (ağ bölgeleri, §5) | `tutus/*`, `sol/*` |
| 1. Ölç-ve-düzelt (DÜZELTME 1) | TAMAM: PCA + birleşme ağacı + sağ/sol + avuç eni → 0,078 m. 3 kol sol el çıktı, aynalandı | `durum.md` Faz 0 |
| 2. HandRig model kipi | TAMAM: düğümler ve GRIPS aynen, kemikler düğümlerden; `GRIPS_MODEL` kol başına fark (`at`, `fingers`, `thumb`); GMODEL=0 prosedürel aynı | `tutus/*` |
| 2. Kıyafet/kişi → kol | TAMAM: tolga/pijama/kaftan, hikmet, nihat; 4 Hz denetim (autotest'te de); değişim ≤ 33,4 ms (ölçüt 50) | `oyun/hikmet_b5.jpg`, `oyun/nihat_b3_tarayici.jpg` |
| 2. Sol el aynası | TAMAM: çalışma anında aynalı ağ/bağ/rest (önbellek), negatif ölçek modelde yok | `sol/*` |
| 2. Soket ve tutuş (≤ 4 mm / ≤ 2 mm) | iç içe ≤ 1,9 mm: 5 kol × 11 tutuş + tarayıcı TUTTU. Uç ≤ 4 mm: eşyayı saran parmaklarda tuttu; eşyaya erişemeyen parmaklar yumrukta (liste §5) | `tutus/*` |
| 2. Işık ve renk | TAMAM: EsyaModel `_malzeme` kalıbı (dokulu toon, dış hatsız, `birlik_yok`), gölgesiz; gece ve iç mekânda doğru | `oyun/gece_b20.jpg`, `oyun/ic_buro_b3.jpg` |
| 3. Kol hareketi | TAMAM: bugünkü el salınımı model kola; tırmanma/tutunma/kulaç/savrulma sol modelde; tekmede el aynı | `oyun/salinim_b2_6kare.jpg`, `sol/*` |
| 4. Fitilli tüfek | TAMAM (tutan iki el + model tüfek); doldurma elleri kalan (KARARLARIM 5) | `oyun/tufek_arena.jpg`, `oyun/gece_b20.jpg` |
| 4. Düello kılıcı | TAMAM (silah_kilic / silah_spathion + tutan model el); kalkan eli kalan | `oyun/duello_arena.jpg` |
| 4. İki el (gülle, harbi) | TAMAM (hold_both iki model el) | `oyun/top_iki_el_once_sonra.jpg` |
| 5. Gölge | TAMAM (daraltılmış, DÜZELTME 17): bilek model bileği, el kemiği model boyu | — |
| Nihat (KARARLARIM 2) | TAMAM: kol_nihat + `esya_paradoks_tarayici`, `scanner_screen` modelin ekran oyuğunda | `oyun/nihat_b3_tarayici.jpg`, `tutus/kol_nihat_scanner.jpg` |
| Kesik kol ucu (KARARLARIM 3, DÜZELTME 5) | TAMAM: dirsekten 0,30 m uzantı (kolun kendi son bandı, aynalı kopyalar); çekilen hiçbir karede kesik uç görünmedi | bütün oyun kareleri |
| Doku (KARARLARIM 4) | 2048 (el 39,9–63,2 doku px/cm; ölçüt ≥ 15), VRAM sıkıştırmalı, LOD kapalı. Oyuncu bakışında (el ~0,45 m, FOV 72°, 1080 satır) ~16,5 ekran px/cm: bir doku pikseli ekran pikselinden küçük (G28'in eski elinde 3,6 doku px/cm, 1 doku pikseli ≈ 5×5 ekran pikseli) | `durum.md` Faz 0 |
| GorselDil kuralı | Model kol "ayrı" (eşyalar gibi `birlik_yok`, dokulu toon); prosedürel el `hand_rig.gd` kişi listesinde kalır | — |

## 2. Kol → iskelet → ölçü; tutuş → soket

Ölçüler (m), `assets/models/g/kol/iskeletli/olcu.json`:

| | HandRig | kol_tolga | pijama | kaftan | hikmet | nihat |
|---|---|---|---|---|---|---|
| sağ/sol (model) | — | sol→ayna | sol→ayna | sağ | sağ | sol→ayna |
| ölçek (birim → m) | — | 0,400 | 0,229 | 0,426 | 0,405 | 0,397 |
| avuç boyu bilek→MCP | 0,082 | 0,099 | 0,063 | 0,078 | 0,081 | 0,084 |
| avuç kalınlığı | 0,026 | 0,051 | 0,050 | 0,053 | 0,056 | 0,052 |
| avuç iç yüzü y | −0,013 | −0,028 | −0,022 | −0,028 | −0,035 | −0,028 |
| orta parmak (3 boğum) | 0,040+0,036 | 0,043+0,039+0,015 | 0,030+0,033+0,013 | 0,038+0,022+0,014 | 0,045+0,030+0,018 | 0,051+0,038+0,017 |
| başparmak | 0,034+0,030 | 0,068+0,044+0,012 | 0,044+0,031+0,008 | 0,043+0,035+0,009 | 0,058+0,029+0,014 | 0,063+0,051+0,016 |
| ön kol bilek→dirsek (+ 0,30 uzantı) | 0,18 | 0,253 | 0,174 | 0,269 | 0,229 | 0,226 |
| el boyu (gölge) | 0,10 | 0,189 | 0,144 | 0,159 | 0,180 | 0,179 |

Kemikler: `Kol` (dirsek; avucun Z burulması) → `El` (bilek; bükülme) → `Isaret/Orta/Yuzuk/Serce 1..3` (MCP, PIP, DIP)
ve `Bas1..3` (CMC, MCP, IP); kaftanda `Altinci1..3` serçe düğümlerini izler. Eşleme: kök boğum ← `fingers[i][0]`, orta ←
`fingers[i][1]`, uç = orta × 0,67; `Bas1` ← `thumb[0]`'ın nötrden (−20, 10, −30) farkı, `Bas2/3` ← `thumb[1/2]`.

Tutuş → soket (`HandRig.GRIPS_MODEL`, uydurma `tests/_kol28b/el_galeri.gd --uydur`): her kolda 11 tutuşun `at`'ı
(avuç normali boyunca), parmak ve başparmak açıları. Örnek kol_tolga: kumanda `at` (0, −0,053, −0,06) (GRIPS −0,042),
telefon (0, −0,027, −0,11) (−0,016), termos (0, −0,051, −0,058) (−0,037). `s` ve `grip` hiçbir tutuşta değişmez.

## 3. Testler

(Faz D sonuçları aşağıda; çıktı satırları `durum.md`.)

- Parse: `PARSECHECK PASS scripts=389`. ESYATEST: `ESYATEST PASS` (her parçada). `ladder_test`: PASS (GMODEL 1 ve 0).
  `traversal_test`: PASS (`checks=16`, iki kipte).
- Tam paket `GDERI=0 SHARD=k SHARDS=4 tests/run_tests.sh` (dört parça, 103'er koşu + paket testleri):
  - parça 1: `SHARD 1/4 BITTI fail=0` (143 PASS satırı)
  - parça 2: `SHARD 2/4 BITTI fail=0` (140)
  - parça 3: `SHARD 3/4 BITTI fail=0` (140)
  - parça 0: 140 PASS satırı; paket sonu denetimleri (menü dönüşü 2 × `MENURETURN PASS`, 62 bölümde z-titreşme: `ZFIGHT` satırı 0); hata işareti 0 (bu parça betiğin sonunda "BITTI" basmaz)
  Denetimler: `VISAUDIT`, `HELDAUDIT`, `ESYAAUDIT` (sorunlu sınıflar), `ALETAUDIT`, `HAREKETAUDIT`, `WALKTHRU`, `ARMAUDIT`,
  `YUKLEMEAUDIT_KESIN`: dört parçada 0 satır. `YUKLEMEAUDIT_ADAY` satırları (dört parça aynı anda, CPU paylaşımlı) dünya
  kurulumundan (`horn.north_shore` vb.), kolla ilgisiz.
- Hedefli koşular `MAXFPS=20`, varsayılan (GMODEL açık) ve `GMODEL=0`: garaj (`--autotest`, `=kick`, `=red`, `=next`),
  0, 2, 3, 5, 6, 8y, 10a, 11, 12, 13, 14, 17o ×4, 18b ×2, 19o, 20 ×9 (7 değişke + zorluk 0/2), 20o, 22o, 26, 26o, 28o,
  29, 29o, 30, 30o, 32o, 33o, 34o, arena (`""`, `=osm`, `=cannon`, `=osm_cannon`, `=gun`, `=osm_gun`), traversal,
  ladder: varsayılan 51/51 PASS, GMODEL=0 51/51 PASS; SCRIPT ERROR 0, TIMEOUT 0, denetim satırı 0. Bilgi: iki kipte de
  `VISAUDIT_ADAY float` Bölüm 26/26o'daki at (sur set sahnesi; kolla ilgisiz, aday sınıfı düşürmez).
- Kıyafet değişimi (`KOLDEGIS`, autotest): ≤ 33,4 ms.
- Kol ölçüleri: `tools/kol/poz_dene.py` (numpy, Godot'daki deri hesabıyla birebir) ve `tests/_kol28b/el_galeri.gd --olc`
  (5 kol × 11 tutuş + sol el 4 duruş; iç içe ≤ 1,9 mm).

## 4. Başarım

| | çizim (iki el) | üçgen (iki el) | ilk kurulum (iki el, diskten) | kıyafet değişimi (önden yüklü) |
|---|---|---|---|---|
| prosedürel | 42 | 4 680 | 5,2 ms | — |
| kol_tolga | 2 | 108 040 | 50,8 ms | 0,5 ms |
| kol_tolga_pijama | 2 | 120 664 | 53,2 ms | 0,5 ms |
| kol_tolga_kaftan | 2 | 88 032 | 32,6 ms | 0,4 ms |
| kol_hikmet | 2 | 109 676 | 42,6 ms | — |
| kol_nihat | 2 | 85 520 | 29,1 ms | — |

Kare başına kemik eşleme (`_senkron`, iki el): 27 µs. Oyunda (autotest) değişim: pijama 33,4 ms (bölüm başı, ilk
kurulum), takım 0,7 ms, kaftan 24,4 ms. Üçgenin yarısına yakını dirsek uzantısı (kolun son bandının kopyaları).

## 5. Hâlâ kötü olanlar

- Kenar uzaması (DÜZELTME 14b, ölçüt 1,5×): en büyük değer 2,5–12× (curl −85 ve tutuşlar), yalnız başparmak–işaret ağında
  ve parmak aralarında birkaç kenar; yüzde 99'luk 1,9–3,4×. Doğrusal deri karışımının sınırı (çift dörtey ya da
  düzeltici şekil yok). Blender yedeği (KARARLARIM 1) aynı doğrusal karışımla bunu çözmez; denenmedi.
- Eşyaya erişemeyen parmaklar yumrukta (uç > 4 mm): çakmak (yüzük, serçe; pijama/kaftanda orta da), selfie çubuğu
  (yüzük/serçe), powerbank (işaret), küp (tolga işaret 6,4, serçe 6,2), kitap (hikmet işaret 9,6), nihat leblebi/küp/
  powerbank serçe, termos/kolonya kaftan serçe (altıncı parmak sığmıyor).
- Avuç-yukarı tutuşlarda (telefon, kitap, küp: GRIPS `rig` x 50) bilek 50° bükük: model kolda yandan belirgin.
- Pijama kolunun eli modelde geniş-kısa (avuç boyu 0,063): pijamalı Tolga'nın eli takımlıdan kısa.
- `kol_tolga_kaftan` altı parmaklı (model hatası).
- Dirsek uzantısında kopya eklerinde küçük çentikler (kadraj dışında kalıyor).
- Tüfek doldurma (boynuz, gülle, harbi) elleri eski yollarında, model el tutuş pozunu korur; nişan alırken sağ el
  kameraya yakın ve büyük.
- Düelloda kalkan eli yok (kalkan prosedürel kalkan pivotunda).
- Tekme bacağı prosedürel (DÜZELTME 18).
- Hikmet'in koli bandı ve Nihat'ın kol düğmesi iki elde de görünür (ayna; DÜZELTME 12 kabulü).
- Test galerisinin ışığı (gün) açık; oyun içi kareler gerçek görünüşü verir.

## 6. "Model iste"

- `kol_tolga_kaftan` beş parmaklı yeniden üretim (bugünkü altı parmaklı).
- Dirsek + üst kol (KARARLARIM 3): beş kıyafet için omza uzanan kol (uzantı bugün ön kol bandının kopyası).
- `kol_tolga_pijama`: avuç oranı öteki Tolga kollarıyla aynı olacak biçimde.
- Tekme bacağı (pantolon + ayakkabı, birinci şahıs; DÜZELTME 18).
- Kalkan tutan sol el pozu için kalkan kayışı (kalkan modelinde kayış yok).
- Barut boynuzu ve harbi tutuşu için tüfek doldurma ara parçaları (boynuz modeli).
