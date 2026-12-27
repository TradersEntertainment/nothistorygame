# KUM HAVUZU D1 raporu: mini editör

Dal `wip/kum_d1`, taban `wip/ist2-birlesik` 45c9bfa6. Godot 4.4.1, gl_compatibility.

Kısaca: gizli "yarat" menüsünde artık "Kum Havuzu (deneme)" kartı var. Düz ovada 15 varlık konuyor, taşınıyor, döndürülüyor,
siliniyor, geri alınıyor; adlı nokta ve tetik hacmi çiziliyor; `.kum` v1 dosyasına kaydedilip yükleniyor. Üç test (`KUMKATALOG`,
`KUMBELGE`, editör `--autotest`) geçiyor. Bulunan tek ciddi kusur (kule evin havada durması) düzeltildi ve testi yazıldı (aşağıda).

## 1. Hedef maddeleri

| Madde | Durum | Not |
|---|---|---|
| `KumKatalog` (`scripts/kum/katalog.gd`) | TAMAM | 15 kayıt; alanlar aşağıda; simge önizlemeden (SubViewport 128×128, başsızda atlanır) |
| `KumBelge` (`scripts/kum/belge.gd`), `.kum` v1 | TAMAM | yalnız JSON türleri; elle biçim, bayt bayt kararlı; bilinmeyen kayıt raporlanır ve belgede kalır; `goc` uygulanır |
| `KumSahne` (`scripts/kum/yukleyici.gd`) | TAMAM | `nokta(ad)`, `tetik(ad)` sinyali, `KUMREF eksik=ad`, `karma()` |
| Ova (`scripts/kum/ova.gd`, `KumOva`) | TAMAM | D0 ovası ortaklaştırıldı; `asker_olcum.gd` de kullanıyor, ölçüm `--autotest` PASS |
| RTS kamera (`scripts/kum/kamera.gd`, `KumKamera`) | TAMAM | WASD/oklar, tekerlek, Q/E, orta tuş sürükleme, F odak, G göz hizası (1,7 m, fareyle bakış, WASD yürür, Esc geri) |
| Palet (sol panel, kategoriye göre, simge + ad) | TAMAM | |
| Koy: hayalet, Shift ile art arda, zemine oturtma | TAMAM | hayalet `material_overlay` ile yarı saydam; çarpışması kapalı |
| Seç (AABB ışın testi), sürükle-taşı, R/Shift+R, Del | TAMAM | |
| Ctrl+Z / Ctrl+Y (≥ 50 adım) | TAMAM | 200 adım; test 55 adımı geri alıp belgeyi bayt bayt karşılaştırır |
| Sağ panel: tohum, ölçek, ayarlar | TAMAM | ayar adları ham (tur, renk…), çevrilmedi |
| Adlı nokta (4 tür, ad, direk + etiket yalnız editörde) | TAMAM | oyun kurulumunda `Label3D` yok (testli) |
| Tetik hacmi (iki tık ya da sürükle, yarı saydam çerçeve) | TAMAM | |
| F5 / F9, Farklı kaydet / Aç (dosya listesi), kaydedilmemiş değişiklik uyarısı | TAMAM | pencere kapatma (WM) sorulmuyor: yalnız editör içi çıkış ve yükleme |
| Esc ana menüye (kaydedilmemişse sorar) | TAMAM | Esc sırası: göz hizası → araç/seçim → çıkış |
| Menü kartı + kapak (1920×1080, editörün kendi karesi) | TAMAM | `creator_check` PASS |
| Dizeler `UI_KUM_ED_*` (TR + EN), yeniden içe aktarıldı | TAMAM | 47 satır, yalnız eklendi |
| `tests/_kum/katalog_denetim.tscn` → `KUMKATALOG` | TAMAM | |
| `tests/_kum/belge_gidisdonus.tscn` → `KUMBELGE` | TAMAM | |
| Editör `--autotest` → `KUMEDITOR PASS` + `AUTOTEST PASS chapter=kum_editor` | TAMAM | ×2 PASS (başsız) + pencereli kare koşusu PASS |
| `run_tests.sh` tek blok (parça 1) | TAMAM | üç test; `SCRIPT ERROR|Parse Error` aranır |
| Kareler, rapor, durum | TAMAM | `kare/` (41 tam boy JPG; `sahip_1..3`) |
| Kısa paket `QUICK=1` fail = 0 | KISMEN | 10 dakika sınırına sığmadı; koşulan dört parçada 0 FAIL (aşağıda) |

## 2. `.kum` v1 şeması

```
{
  "surum": 1,                       tamsayı
  "set": "ova",                     sabit harita/set adı
  "varliklar": [                    her satır bir varlık (kimlik sırasıyla değil, belge sırasıyla)
    {"kimlik": "v0001",             belge içinde tekil; editör en büyük + 1 verir
     "kayit": "cadir",              KumKatalog kimliği (göçten sonra)
     "konum": [x, y, z],            metre, mm'ye yuvarlak
     "yaw": 0.000,                  DERECE; editör [0, 360) aralığında tutar
     "olcek": 1.000,                ölçek kilitli kayıtlarda kurulurken 1 sayılır (belgede korunur)
     "tohum": 123,                  tamsayı
     "ayar": {}}                    yalnız JSON türleri; anahtarlar alfabetik; sayılar "%.3f"
  ],
  "noktalar": [{"ad": "baslangic", "tur": "baslangic|konusmaci|bakis|dogma", "konum": [..], "yaw": 0.000}],
  "tetikler": [{"ad": "kapi_onu", "konum": [..] (tabanın ortası), "boyut": [en, boy, derinlik], "yaw": 0.000}],
  "goc": {"eski_kayit": "yeni_kayit"}   boş da olsa okunur; KumKatalog.GOC ile birlikte (en çok 8 zincir) uygulanır
}
```

- Bayt kararlılığı: metin elle yazılır (`JSON.stringify` yalnız dize kaçışı için). Anahtar sırası sabit, `-0.000` → `0.000`, `surum`/`tohum` tamsayı. Okurken de yuvarlanır: bellekteki değer = yazılacak değer.
- `str_to_var` / `var_to_str` kullanılmıyor.
- Doğrulama: bilinmeyen kayıt, boş/yinelenen kimlik, boş/yinelenen nokta-tetik adı, geçersiz nokta türü, sonlu olmayan konum, ≤ 0 ölçek. Hata `KUMBELGE hata …` satırıyla basılır; yükleme sürer.
- Adlı nokta ve tetik adları ortak ad alanındadır (aynı ad ikisinde birden olamaz).

## 3. Katalog

**Alanlar:** `kimlik`, `ad {tr, en}`, `kategori` (yapi, bitki, esya, canli, savas), `sinif` (tekil, serpme, anit, baglam), `kurucu`
(sarmalanan işlev), `ayak_izi` (m), `yerlesme {zemine_otur, egim_sinir, gomme}`, `carpisma`, `carpisma_not` (bilinçli fark),
`lod`, `ayarlar {ad: {secenek, varsayilan}}`, `olcek_kilit`, `olcek_aralik`, `not`. Simge `KumKatalog.simge(host, kimlik)`.

**Kural:** bir varlık = kök `Node3D` (konum, yaw, ölçek) → `Gorsel` (görsel + varlığın kendi `StaticBody3D`'si). `Gorsel` yerleşme
kuralıyla oturtulur: görsel kutunun en alçak köşesi `y = -gomme`. Seçim kutusu kökte `kum_aabb`. Birleştirme/pişirme yok.

**15 kayıt** (`docs/_kanit_kum_d1/testler/katalog_denetim.txt`; kurma süresi ikinci kurulumdan, ilk kurulum ayrı):

| Kayıt | Kurucu (sarılan) | Üçgen | Çizim | Kurma ms (ilk) | Görsel kutu (m) | Çarpışma | Uyum |
|---|---|---|---|---|---|---|---|
| cadir | `OrdugahCadir.ekle` (büyük; tür ayarı: buyuk/pasa/catma/can/koni) | 818 | 1 | 0,2 (5,7) | 10,4 × 4,0 × 7,3 | kumaş gövde kutusu | 0,53 · ipler, kazıklar dışarıda |
| ev_sira | `IstEvler.mesh/shapes` (v2, sıra) | 556 | 6 | 0,2 (34) | 6,9 × 8,7 × 10,8 | şehirdeki şekiller | 0,66 · saçak, baca |
| ev_dukkan | `IstEvler.mesh/shapes` (dükkân) | 736 | 6 | 0,4 (5,5) | 8,9 × 5,3 × 12,0 | şehirdeki şekiller | 0,82 |
| ev_kule | `IstEvler.mesh/shapes` (kule) | 1 644 | 6 | 0,8 (106) | 7,1 × 11,8 × 11,6 | şehirdeki şekiller | 0,95 |
| ev_kulube | `IstEvler.mesh/shapes` (kulübe) | 386 | 6 | 0,5 (5,5) | 6,9 × 4,0 × 7,1 | şehirdeki şekiller | 0,69 · saçak |
| agac | `BitkiKit.dugum` (tür ayarı, 12 tür) | 258 | 1 | 0,2 (1,2) | 2,5 × 12,3 × 2,5 (servi) | gövde silindiri | 0,00 · taç çarpışmasız |
| fici | `Kit.prop_parts("Barrel")` + `Props.solid_model` | 824 | 4 | 0,2 (43) | 0,7 × 0,9 × 0,7 | model kutusu ×0,85 | 0,72 |
| sandik | `Kit.prop_parts("Crate_Wooden")` | 1 576 | 4 | 0,2 (2,1) | 0,8 × 0,9 × 0,9 | model kutusu | 0,72 |
| tezgah | `Kit.prop_parts("Stall_Empty")` | 1 496 | 6 | 0,1 (15) | 1,8 × 2,6 × 0,9 | model kutusu | 0,72 |
| el_arabasi | `Kit.prop_parts("Stall_Cart_Empty")` | 3 936 | 6 | 0,1 (3,2) | 3,0 × 2,6 × 1,1 | model kutusu | 0,72 |
| sancak | `Kit.prop_parts("Banner_1#renk")` | 448 | 6 | 0,1 (1,8) | 1,6 × 2,4 × 0,2 | model kutusu | 0,72 |
| at | `Horse.new(don, örtü)` | 2 042 | 40 | 9,9 (6,2) | 0,8 × 2,3 × 2,8 | gövde (kit.gd:215) + baş/boyun | 0,79 |
| merdiven | `Ladder.new(boy, 90°)` | 252 | 36 | 0,7 (0,8) | 0,9 × 0,1 × 6,0 | Ladder'ın ince gövdesi | 0,24 · yatık gövde |
| asker | `Crowd.ottoman/byzantine` + `Crowd.material()` | 21 767 | 2 | 0,1 (6,0; soğuk 116) | 1,1 × 3,3 × 0,6 | 0,5 × 1,75 × 0,44 | 0,17 · mızrak dışarıda |
| top | `arena.gd:349-362` kopyası (`scripts/kum/katalog.gd _kur_top`) | 252 | 10 | 0,3 (0,4) | 1,1 × 0,9 × 2,2 | kundak + namlu | 0,90 |

Denetimler (her kayıt, düz zeminde tek başına): en alçak gerçek köşe `-gomme ± 2 cm`; gövde tabanı (zemin izi büyük çarpışma
şekillerinin tabanı) `[-0,15, +0,05]`; çarpışma var; uyum (kutuların kesişim/birleşim hacmi) ≥ 0,70 ya da kayıtta `carpisma_not`;
aynı tohumla iki kurulum aynı karma. Bütçe aşımı (üçgen > 60 bin, kurma > 50 ms) satırı çıkmadı; ilk (soğuk) kurulumlar ayrıca
yazılıyor: kule ev 106 ms, asker ilk pişirme 116 ms (sonra disk önbelleğinden).

**Envanterden sapmalar ve gerekçeleri:**
- Çadır "iki tür" tek kayıt: `tur` ayarı beş tür sunuyor (büyük, paşa, çatma, çan, koni). `OrdugahCadir.mesh` değil `ekle` sarıldı (malzeme, kumaş nefesi, ölçek oyundakiyle aynı).
- Evler `build_*` değil, şehirde görünen pişmiş ağ `IstEvler.mesh(v, tip, lod)` + `IstEvler.shapes` (onlarca `Props.solid` yerine tek ağ + şehirdeki çarpışma). Örnek `v` şehir dizicisi gibi `IstEvler.ornekler(kat, en az cephe)` listesinden tohumla seçilir. `IstSehir.v2` sarmalayıcıda kurulup geri alınır. Ölçek dört evde de kilitli (şehir evleri ölçeklenmez).
- Ağaç tek kayıt, `tur` ayarı (12 tür). `catalog_all()` kullanılmadı.
- Eşya `Kit.prop` değil oyunun yolu `Kit.prop_parts` (Dressing ile aynı görünüş; sancak rengi `#renk`); çarpışma `Props.solid_model`.
- At `Kit.horse` (FBX) değil oyunun binek atı `Horse.new` (tek görsel dil).
- Asker yalnız donmuş `Crowd` figürü; tam `Soldier`/`Person` yok (D2'de birlik katmanıyla).

**Bilinçli gömmeler (kayıtta `gomme`):**
- Ağaç 0,25 m: bitki kitinin kök kuralı (yamaçta havada kalmasın).
- **Kule ev 1,6 m:** dış taş merdivenin ayağı ağ kökeninin 1,6 m altına iner (şehirde sur dibine). İlk sürümde "en alçak köşe zemine" kuralı bütün gövdeyi 1,6 m havaya kaldırmıştı; yakın karede görüldü (`kare/` eski koşu, düzeltildi). Şimdi gövde tabanı zeminde, merdiven ayağı zemin altında. Katalog testine "gövde tabanı" ölçütü eklendi: bu hata artık FAIL verir.

## 4. Testler (`docs/_kanit_kum_d1/testler/`)

| Test | Sonuç |
|---|---|
| `res://tests/parse_check.tscn` | `PARSECHECK PASS` |
| `tests/_kum/katalog_denetim.tscn` | `KUMKATALOG PASS kayit=15` |
| `tests/_kum/belge_gidisdonus.tscn` | `KUMBELGE PASS` (altın belge bayt bayt, iki kurulum karması, nokta/tetik arayüzü, KUMREF, bilinmeyen kayıt, göç, rastgele 200) |
| `scenes/kum/editor.tscn -- --autotest` ×2 | `KUMEDITOR PASS` + `AUTOTEST PASS chapter=kum_editor` |
| `scenes/kum/asker_olcum.tscn -- --autotest` | `AUTOTEST PASS chapter=kum_olcum` |
| `tests/creator_check.tscn` | `CREATORCHECK PASS cards=71` (yeni kart, kapak 1920×1080) |
| Sözleşme üçlüsü | `SURSOZLESME PASS kalem=13 kesim=8`; `SUROYUN nokta=519 havada=0 gomuk=0 katida=0`; `ESYATEST PASS` |
| `QUICK=1 tests/run_tests.sh` | **KISMEN**: aşağıya bakın |

**Kısa paket (KISMEN):** görev "arka plan işi ≤ 10 dakika" diyor. `QUICK=1` paketi bu kapta bu sınıra sığmadı:
- 8 ve 24 parçaya bölündü; her parça baştaki sabit denetimleri (parse, eşya, inline, ses kuralları, portre 200 sn, oyun testi kiti…) yeniden koşuyor;
- tek parça yüksüzken bile 590 sn'de kesildi (`testler/quick_s24_parca3.txt`).

Kesilene dek koşanlar, dört parça (`testler/quick_s24_parca0..3.txt`):
- 53 `AUTOTEST PASS` (bölüm, arena, merdiven);
- PARSECHECK, ESYATEST, INLINECHECK, VOICERULES, EXPORTREFS, FXCHECK, CAMCHECK, PORTRAITCHECK, PLAYTESTCHECK, UIFIT, SMOOTHCHECK, GUNCELLEMECHECK, WORLDCHECK, SNAPCHECK, ROUTECHECK, PLAYCHECK, ACHCHECK hepsi PASS;
- paket içindeki D1 bloğu: `KUMKATALOG PASS`, `KUMBELGE PASS`, `KUMEDITOR PASS`.

**FAIL, TIMEOUT ya da SCRIPT ERROR satırı: 0.** Tam paket sahibinin makinesinde ya da CI'da koşulmalı. Bu dal yalnız `scripts/kum`, kum testleri, menü kartı ve dizeler ekliyor; bölümlere dokunmuyor.

Editör testi gerçek girdi olaylarıyla (`Viewport.push_input`: fare hareketi, tık, sürükleme, tuşlar) çalışır: 15 varlığı paletten
seçip Shift ile art arda koyar, 2 nokta + 1 tetik (iki tık), fıçıyı sürükler, R / Shift+R, Del + Ctrl+Z, 55 adım geri al + yinele,
sahnenin belgeyle aynı olduğunu taze kurulumla karşılaştırır, F5 kaydeder (`user://kum/_oto_<pid>.kum`; `deneme.kum`'a dokunmaz),
temizler, F9 yükler, karmayı ve oyun kurulumunu (etiketsiz) karşılaştırır, dosyayı siler.

## 5. Değişen dosyalar

Yeni:
- `scripts/kum/katalog.gd`, `belge.gd`, `yukleyici.gd`, `nokta.gd`, `tetik.gd`, `ova.gd`, `kamera.gd`, `editor.gd` (+ `.uid`)
- `scenes/kum/editor.tscn`
- `tests/_kum/katalog_denetim.{gd,tscn}`, `tests/_kum/belge_gidisdonus.{gd,tscn}` (+ `.uid`), `tests/_kum/altin.kum`
- `assets/art/covers/kum_editor.png` (+ `.import`)
- `docs/_kanit_kum_d1/` (rapor, durum, testler, kareler)

Değişen:
- `scripts/kum/asker_olcum.gd`: `_dunya()` ortak `KumOva.kur` kullanır (davranış aynı).
- `scripts/ui/creator_menu.gd`: "kum" bölümünün sonuna kart.
- `i18n/strings.csv` (+47 `UI_KUM_ED_*` satırı), `i18n/strings.{tr,en}.translation`.
- `tests/run_tests.sh`: tek blok (parça 1).

Dokunulmayan: bölüm dosyaları, `scripts/world/*`, `scripts/level/*`, `scripts/npc/*`, `scripts/combat/*`, `Person`/`Duelist`/`Melee`/`Props`, `project.godot`, `VERSION`, `.github/*`, ses.

## 6. Hâlâ kötü olanlar (dürüst)

- **Asker pahalı:** tek donmuş asker 21,8 bin üçgen (pişmiş en ayrıntılı katman). Kum havuzunda yüzlerce asker konarsa ağır; D0 ölçümü de bunu söylüyor. Mızrak çarpışma kutusunun dışında.
- **Merdiven yalnız yere yatık.** Ovada yaslanacak yüzey yok; `egim` tek seçenek (90°). Ladder'ın ince gövdesi yatıkken 8 cm zemine giriyor (Ladder değiştirilmedi).
- **Tepeden bakış puslu:** ortak görünümün (Look) sisi 40 m üstünde ovayı soluklaştırıyor (`kare/10_tepeden.png`). Editöre özel sis ayarı yok.
- **Ağaçta tohum etkisiz** (ağ türe göre sabit); çeşitlilik yalnız yaw/ölçek.
- **Ev çeşidi:** `kat` ayarı + tohumla `ornekler` listesinden; hangi örneğin seçildiği panelde görünmüyor. Kulübenin damındaki tahta levha şehirdeki ağın kendisi.
- **Yerleşim denetimi yok:** üst üste koymayı, eğim sınırını (ova düz) denetlemiyor; hayalet her yerde "geçerli".
- **Geri al tam metin anlık görüntüsüyle** (200 adım). 15 varlıkta önemsiz; binlerce varlıkta bellek ve süre artar.
- **Ayar adları ham** (`tur`, `renk`, `don`…) ve seçenekler iç kimliklerle gösteriliyor; çevrilmedi.
- **Pencere kapatma** kaydedilmemiş değişikliği sormuyor (yalnız editör içi Çık/Esc/Yükle soruyor).
- **G göz önizlemesi** çarpışmasız: duvarların içinden geçilir.
- **Kaydet → yükle karesi** (`kare/10_tepeden` ↔ `kare/40_yuklendi_tepeden`): 2,07 milyon pikselin 950'si farklı (%0,05). Atın ve çadır kumaşının canlanmasından; sahne karması aynı.
- **Simgeler** her açılışta yeniden üretiliyor (15 SubViewport sırayla, bir iki saniye); başsızda yok.
- Çadır kumaşı nefes alır; seçim kutusu ve karma duran ağdan (nefes payı kutuda yok).

## 7. D2 / D3 için öneriler

- **D2:**
  - birlik katmanı (D0'ın koşan MultiMesh yolu) ve kameraya en yakın N tam karakter;
  - yaslanan merdiven için "yüzeye yasla" yerleşme kuralı (yüzey ışını + üst uç teması);
  - komut tabanlı geri al;
  - çoklu seçim, kopyala/yapıştır, ızgaraya oturtma;
  - üst üste binme denetimi (çarpışma kutularıyla).
- **D2:** `.kum`'a `set` başına zemin (eğim, yöre) ve göreli konum; sabit harita (İstanbul v2) parçası set olarak yüklensin.
- **D3:** ana menüye taşımadan önce:
  - ayar adlarının çevirisi;
  - pencere kapatma uyarısı;
  - simge önbelleği (`user://kum/simge/`);
  - editöre özel görüş (sis kapalı) seçeneği.
- **Katalog büyütme:** v2 kataloğunun 145 kaydı aynı kalıpla (kurucu sarmalayıcı + `yerlesme.gomme` + `carpisma_not`) eklenebilir. `KUMKATALOG` her yeni kaydı kendiliğinden sınar.
