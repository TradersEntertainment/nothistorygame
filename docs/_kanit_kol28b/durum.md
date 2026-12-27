# G28b durum: BİTTI

Görev: `docs/_ajan/gorev/G28b_kol.md` (taban `wip/aa27fix` 3d594709). Dal: `wip/kol28b`.

## Faz 0: TAMAM

- Paket birleştirildi: `wip/gmekan-paket` 24a40d09 (5 kol modeli `assets/models/g/kol/`, ev3 dalgaları).
- Ölç-ve-düzelt (DÜZELTME 1): `tools/kol/olc.py` + `tools/kol/iskelet.py`. Ağ birim kutuda ve eğik geliyor
  (PCA ana ekseni `kol_tolga`'da YZ çaprazı, `kol_tolga_pijama`'da üç eksende eğik: doğrulandı). El ucu: kesit yarıçapı
  küçük uç. Parmaklar: dirsek ağzından jeodezik uzaklığın birleşme ağacı (her parmak bir yaprak, ölüm köşesi parmak arası
  ağ; kalıcılık eşiği gürültü tümseklerini eler). Başparmak: ağı en derinde olan yaprak. Avuç normali: el bölgesinin
  eksene dik PCA'sı; avuç yanı başparmak ucunun sarktığı yan. Sağ/sol: başparmak −X'te değilse aynalanır.
  - Sonuç: `kol_tolga`, `kol_tolga_pijama`, `kol_nihat` modelde SOL el çıktı (aynalandı); `kol_hikmet` ve
    `kol_tolga_kaftan` sağ el (görev yazısındaki "Hikmet +X, Nihat −X" gözlemi eğik eksenden; ölçülen budur).
  - **`kol_tolga_kaftan` ALTI parmaklı** (Tripo hatası: serçenin dışında ikinci bir serçe). İskelette ayrı zincir
    `Altinci1..3`, serçe düğümlerini izler. Model iste.
  - `kol_hikmet`: bilekteki koli bandının çıkıntısı sahte bir "parmak" yaprağı veriyordu; yapraklar el ucundaki %30'la
    sınırlandı. Avuçtaki koyu leke kumaş sayılıyordu; manşet ağzı kesitte kumaş oranının %50'yi geçtiği yer.
- Gerçek ölçek: avuç eni (işaret–serçe MCP'leri ± bir parmak yarıçapı, boğumun hemen bilek tarafındaki deri kesiti;
  başparmak ve tenar hariç) = `PALM_W` 0,078 m.
- Ölçüler (m; HandRig sabitleriyle):

| Ölçü | HandRig | kol_tolga | kol_tolga_pijama | kol_tolga_kaftan | kol_hikmet | kol_nihat |
|---|---|---|---|---|---|---|
| avuç eni | 0.078 | 0.078 (ölçek ×0.400) | 0.078 (ölçek ×0.229) | 0.078 (ölçek ×0.426) | 0.078 (ölçek ×0.405) | 0.078 (ölçek ×0.397) |
| avuç boyu bilek→MCP | 0.082 | 0.099 | 0.063 | 0.078 | 0.081 | 0.084 |
| avuç kalınlığı | 0.026 | 0.051 | 0.050 | 0.053 | 0.056 | 0.052 |
| avuç iç yüzü y | −0.013 | −0.0284 | −0.0219 | −0.0280 | −0.0351 | −0.0282 |
| işaret boğumları | 0.036+0.034 | 0.030+0.028+0.012 | 0.036+0.021+0.011 | 0.041+0.024+0.014 | 0.045+0.032+0.010 | 0.043+0.028+0.016 |
| orta | 0.040+0.036 | 0.043+0.039+0.015 | 0.030+0.033+0.013 | 0.038+0.022+0.014 | 0.045+0.030+0.018 | 0.051+0.038+0.017 |
| yüzük | 0.038+0.034 | 0.041+0.029+0.012 | 0.048+0.021+0.010 | 0.048+0.027+0.010 | 0.059+0.018+0.016 | 0.043+0.017+0.012 |
| serçe | 0.030+0.028 | 0.032+0.023+0.009 | 0.022+0.017+0.009 | 0.025+0.015+0.006 | 0.041+0.019+0.021 | 0.033+0.014+0.010 |
| başparmak | 0.034+0.030 | 0.068+0.044+0.012 | 0.044+0.031+0.008 | 0.043+0.035+0.009 | 0.058+0.029+0.014 | 0.063+0.051+0.016 |
| ön kol bilek→dirsek | 0.18 (kolluk) | 0.253 | 0.174 | 0.269 | 0.229 | 0.226 |

  Üçüncü sayı uç boğumu (DIP → parmak ucu köşesi). Pijama elinin avucu modelde geniş-kısa: kural avuç eni olduğundan
  pijamalı Tolga'nın eli redingotlu Tolga'nınkinden kısa (raporda).
- Doku yoğunluğu (el yüzeyi, doku px/cm, G28 KARAR 3 yöntemi: UV alanı × doku² / dünya alanı):

| kol | 4096 | 2048 |
|---|---|---|
| kol_tolga | 93,0 | 46,5 |
| kol_tolga_pijama | 126,4 | 63,2 |
| kol_tolga_kaftan | 79,8 | 39,9 |
| kol_hikmet | 88,7 | 44,4 |
| kol_nihat | 105,9 | 52,9 |

  Hedef ≥ 15: 2048 her kolda ≥ 39,9 → KARARLARIM 4: türev 2048 (G28'in eski elinde 3,6 idi).
- Hikmet (DÜZELTME 16): kadro modeli (`assets/models/g/kadro/hikmet.glb`) kahve ceket/hırka + pijama altı → `kol_hikmet`
  (kahve örgü hırka + pijama manşeti) uyumlu. Hikmet model el kullanır; bugünkü mavi prosedürel kol (5b7fb3) eskimiş.
- İskelet planı (KARARLARIM 1, numpy): `Kol` (dirsek, kök) → `El` (bilek, orijin) → `Isaret/Orta/Yuzuk/Serce 1..3`
  (MCP, PIP, DIP) ve `Bas1..3` (CMC, MCP, IP); kaftanda `Altinci1..3`. Eklemler: halka eninin yerel en küçüğü (DIP/PIP
  penceresinde belirginlik ≥ %1), tutmazsa ölçülen serbest boy (uç → ağ) ve falanks oranı 1:0,63:0,45 (hangisi
  kullanıldı `olcu.json`'da `yontem`). MCP: yanal yer ağ aralarının ortası; derinlik ortak ağ gerisi (P1'in %40'ı).
  Ağırlık: kumaş (doku rengi kümeleri) → Kol; parmak köşeleri yalnız kendi zinciri + avuç (komşu parmak ağırlığı = 0,
  ölçüldü: 5 kolda 0,00); bilek geçişi ±1,2 cm; boğum yakını avuç iki komşu kök kemiği arasında. Avuç dönüşü burulma
  (bütün ön kol) + bükülme (bilek) olarak ayrılır (DÜZELTME 4). Dirsek ucunda 0,30 m kol borusu (KARARLARIM 3), dokusu
  kolun son bandından aynalı tekrar.

## Faz A: TAMAM

- İskelet: `tools/kol/iskelet.py --doku=2048` → `assets/models/g/kol/iskeletli/<kol>.glb` (5 kol; 17 kemik, kaftanda 20;
  `JOINTS_0/1` + `WEIGHTS_0/1`: 8 etki — 4'e kırpmak komşu köşelerde farklı kemik düşürüp ağda süreksizlik yapıyordu).
  Ağırlık: parmak kümeleri kendi zincirine sabit, kumaş ve bilek gerisi Kol'a, avuç çekirdeği El'e; arası harmonik
  (Laplace). Parmak MCP'leri ortak eksende (doğrusal deri karışımı ağda yırtılmasın). Ölçüm (`tools/kol/poz_dene.py`,
  Godot'daki deri hesabıyla birebir aynı çıktı: 6,05/4,59/6,22): komşu parmak ağırlığı 0,00 (5 kol); bilek kesiti z 180
  tutuşlarında ≥ %98 (ölçüt ≥ %85; burulma bütün ön kola). Kenar uzaması: en büyük 2,5–12× (yalnız başparmak–işaret ağı
  ve parmak araları; yüzde 99'luk 1,9–3,4×) — ölçüt 1,5× TUTMADI, raporda "hâlâ kötü".
- Dirsek uzantısı (KARARLARIM 3): kolun dirseğe yakın son 6,3 cm'lik dış bandının kendi üçgenleri aynalı kopyalarla
  0,30 m uzatılır (doku adası bozulmaz; ilk denemede boru + en yakın UV doku adalarını karıştırıyordu).
- `HandRig` model kipi (`scripts/player/hand_rig.gd`): `palm/socket/fingers/thumb` düğümleri ve `GRIPS` aynen; model
  kemikleri her karede düğümlerden (`_senkron`, `process_priority` 100). `GRIPS_MODEL` kol başına yalnız `at`, `fingers`,
  `thumb` farkı (`s`, `grip` yok). Sol el: aynalı ağ + bağ pozları + rest'ler çalışma anında bir kez (önbellek), model
  düğümü x −1 ile HandRig'in aynasını götürür (küresel determinant +1). GMODEL=0: prosedürel el aynı (`tutus()` GRIPS'i
  döndürür, model yok).
- Tutuş uydurma ölçümü (`tests/_kol28b/el_galeri.gd --uydur --olc`): soket avuç normali boyunca (avuç ya da açık el
  ≤ 1 mm, iki kuraldan puanı iyi olan), parmaklar dışbükey kabuğa ≤ 1,5 mm girene kadar (anatomik sınır kök 105°, uç
  110°), başparmak yönü 7×7 ızgara. Sonuç (5 kol × 11 tutuş): iç içe en çok 1,9 mm (ölçüt ≤ 2) — hepsi TUTTU. Uç–yüzey:
  temas eden parmaklarda ≤ 4 mm; eşyaya erişemeyen parmaklar (çakmakta yüzük/serçe, selfie çubuğunda serçe vb.)
  yumrukta "boşta" (listesi raporda).
- Oyuncu: `rig.kol`/`free_rig.kol` = `_kol_adi()` (tolga/pijama/kaftan, hikmet, nihat), `_kol_guncelle()` pijama
  değişiminde ve 4 Hz `_kol_denetle` (autotest'te de; kaftan kancası DÜZELTME 3). Model kolda FreeSleeve/BothSleeve gizli.
  Tolga'nın üç kolu bölüm başında iş parçacığında ön yüklenir.
- Kanıt: `kare/tutus/<kol>_<tutuş>.jpg` (önce prosedürel | sonra model; üst oyuncu kamerası 1920×1080 72°, alt 0,3 m
  yan), `kare/sol/<kol>_sol.jpg` (açık, kulaç, tutunma, yumruk).
- Test: parse PASS; garaj `--autotest` GMODEL=1 ve 0 PASS (ilk koşuda yakalanan `_prosedurel` serbest bırakılmış nesne
  hatası düzeltildi).

## Faz B: TAMAM

- Beş kol × 11 tutuş uyduruldu ve tabloyla yeniden ölçüldü (Faz A satırı): iç içe ≤ 1,9 mm her yerde (kaftanın altıncı
  parmağı ilk turda 7,4 mm'ydi: serçeyle birlikte denetlenince 1,4). İlk kurulum 17–59 ms (galeri), kareler
  `kare/tutus/`, `kare/sol/`.
- Kıyafet geçişleri (`KOLDEGIS`, autotest): Bölüm 1 pijama 33,4 ms, takım 0,7 ms; Bölüm 12 kaftan 24,4 ms (ölçüt ≤ 50).
  Tolga'nın üç kolu bölüm başında iş parçacığında ön yüklenir; Hikmet ve Nihat tek kol.
- Kol salınımı: bugünkü el hareketi (player.gd `_hand_t`/`_bob`) model kola aynen uygulanır (yalnız el düğümü oynar,
  baş dönmez). `kare/oyun/salinim_b2_6kare.jpg` (Bölüm 2 koşu, 6 ardışık kare).
- Tırmanma, tutunma, kulaç, savrulma: `_animate_free_hand` sol modeli sürer (`kare/sol/`). `ladder_test` PASS (GMODEL
  1 ve 0).
- Nihat (KARARLARIM 2): `kol_nihat` + Paradoks Tarayıcısı modeli (`esya_paradoks_tarayici`; eksen eşlemesi ölçüldü:
  ekran modelin +X yüzünde, anten +Y'de; boy gövde eninden 10 cm), `scanner_screen` modelin ekran oyuğunda (üst yüzün en
  alçak düz yeri ölçülür), tutuş `GRIPS_MODEL.kol_nihat.scanner` (uydurma: iç içe 1,5 mm). İki el tutarken tarayıcı
  cepte. `kare/oyun/nihat_b3_tarayici.jpg`, `kare/tutus/kol_nihat_scanner.jpg`. Bölüm 3 autotest PASS.
- Hikmet: `kare/oyun/hikmet_b5.jpg`, Bölüm 5 autotest PASS.
- Testler: 1, 6, 12, 8y autotest PASS (GMODEL açık); garaj GMODEL=0 PASS.

## Faz C: TAMAM

- Fitilli tüfek (`handgun.gd`): model açıkken tüfek `esya_fitilli_tufek` (prosedürel kundak + namlu kutusuna oturur;
  modelin horozu sabit, prosedürel horozun demirleri gizli, yanan fitil ve dumanı kalır). Tutan iki el oyuncunun kol
  modeli (`HandRig`, ölçekli `_vm`'nin DIŞINDA, `_arms` altında): sağ el kundağın bileğini sağdan sarar, sol el namlunun
  altında avuç yukarı; `HandRig.yerlestir(P, kol, hedef)` avuç çerçevesini, soketi ve ön kol doğrultusunu kurar (sol elde
  aynalı çerçeve). Top eller ve silindir kollar gizli. Doldurmada eller eski yollarında (boynuz, harbi: kalan).
- Düello (`duel.gd`): kılıç `silah_kilic` / `silah_spathion` (eksen eşlemesi kavrama.gd'nin uç/yan verisiyle; tahta
  talim kılıcı prosedürel), tutan el model (pivotun içinde, ölçeği 1/0,62: küresel 1). Ön kol her karede kamera uzayında
  sağ omza doğru (ilk denemede savuruşta kameraya dönüp ekranı kapatıyordu). Kalkan eli: kalan.
- İki el tutuşları (gülle, harbi; `cannon_crew` hold_both): iki model el (`kare/oyun/top_iki_el_once_sonra.jpg`).
- Gölge (`shadow_body.gd`, DÜZELTME 17): model kolda bilek noktası modelin bileği (rig.palm), el kemiği model elin boyu
  (`KOL_OLCU.boy` 0,144–0,189 m; prosedürel 0,10), kol değişince gölge ağı yeniden kurulur.
- Kanıt: `kare/oyun/tufek_arena.jpg`, `gece_b20.jpg` (Bölüm 20 gece), `duello_arena.jpg`, `top_iki_el_once_sonra.jpg`,
  `ic_buro_b3.jpg`.
- Testler: arena `""` ve `=gun` GMODEL 1 ve 0 PASS; arena `=cannon` bot PASS (karelerle).

## Faz D: TAMAM

- Tam paket dört parça (GDERI=0): parça 1/2/3 `BITTI fail=0`, parça 0 140 PASS + paket sonu denetimleri temiz; dört
  parçada SCRIPT ERROR, TIMEOUT, FAIL ve düşüren denetim satırı 0.
- Hedefli koşular MAXFPS=20: varsayılan 51/51, GMODEL=0 51/51 PASS (liste rapor §3).
- Başarım (`tests/_kol28b/basarim.gd`): rapor §4.
- Rapor: `rapor.md`. Sahibine 10 kare: `kare/sahip_*.jpg`.
