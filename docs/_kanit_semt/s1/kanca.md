# Ortak kanca `kanca-1` — nasıl kullanılır (yazan S1)

Kayıt satırları (S2 ve S3 buna bakar):

KANCA 1a ff705a1f6
KANCA 1b-1 68a49f1f9 (semt adları, Mese'nin kesimleri, ortak deniz suru dibi satırı)
KANCA 1b-2 678f3dd5b (eşya, zemin, ağaç, kişi okuma noktaları; meydan ve yama yalnız `--semt-yer`)

## Üç bayrak
`--semt=ad,ad | hepsi | 0` (yalnız görünüş) · `--semt-arsa=1` (boş yere yeni yapı) · `--semt-yer=1` (yerleşimi oynatan). Varsayılan: hepsi kapalı. Ad tam (`"Mese çarşısı"`) ya da kısa (`mese_carsisi`) yazılır. `hepsi`, deneme bayraklarını (`ayasofya_v2`) açmaz.

## Profil (`profil_<kol>.gd`)
`const P := {"<semt adı>": {alanlar}}`. Alanlar görev yazısındaki gibidir; ek üç kural:
- **Türemiş ad kendi köküne çözülür:** "Vlanga bostanı", "sur dibi (Vlanga)", "deniz suru dibi (Vlanga)" → "Vlanga" satırı. Kök satırın içindeki `"alt": {"bostan"|"bag"|"meyve"|"harabe"|"manastir"|"koy"|"mezarlik"|"sur_dibi"|"deniz_dibi": {alanlar}}` o alt ada özel alanları üstüne yazar.
- **Mahalle türüne göre ayrım:** `"tur": {"carsi"|"sik"|"liman"|…: {alanlar}}` (okuma noktası `al(ad, tur)` ile sorar).
- Tam adı kendi satırı olan ad (ör. "Büyük Saray harabeleri") köküne bakmaz. Böyle yeni bir ad koyarsan `semt_bayrak.gd` `TAM`'a girmesi gerekir: `istek.md`'ye yaz.
- `yogunluk, kat, tip, yama` yalnız `--semt-yer` ile okunur; kapalıyken satırda yokmuş gibi davranır.
- Dönen sözlük ortaktır, değiştirilmez.

- **`kalabalik`** (isteğe bağlı, sayı): o semtteki yürüyen sayısının çarpanı (1 = bugünkü).
- **Bilinmeyen ad** (eşya, meydan, ağaç) sessizce atlanır; listede geçerli ad kalmazsa bugünkü seçim durur. Liste `["a", "b"]` ya da ağırlıklı `{"a": 3, "b": 1}` olabilir.
- **"deniz suru dibi (X)"** sırası: X'in satırı ← `tur` ← ortak "deniz suru dibi" satırı ← X'in `alt.deniz_dibi` alanı (en özel olan kazanır).
- **Adı değişen semtler:** eski adla yazılmış satır da bulunur (`semt_profil.gd` `ES_AD`): Milion ve Khalke→Augustaion, Hodegon ve Ahırkapı→Arkadianai, Sophianai→Hormisdas, Myrelaion→Vlanga, Arkadius Forumu→Xerolophos, Peribleptos→Psamathia. Kendi satırı varsa o geçerlidir. Bütün adlar: `geo.gd` `MAH_AD`, `MESE_MEYDAN`, `_mese_ad`.
- Kendi betiğinde yerin satırını sormak için: `SemtProfil.yerde(x, z)`; tohumlu seçim için `SemtProfil.yerden_sec(alan, x, z, tuz, gecerli)`.

## Yer kaydı (`yer_<kol>.gd`)
Görev yazısındaki alanlar + isteğe bağlı: `dy` (m) · `olcek` (eşit) · `ton` (0,01–1 örnek tonu) · `otur` ("min" varsayılan: ayak izinin en alçak köşesi, alt kenar havada kalmaz; "orta"; "max") · `gizle` (["eser kimliği"]: çizimi kapanır, çarpışması durur) · `arsa: true` (çarpışması yok ama yine boş yere yeni yapı) · `su: true` (eski dünyada suda durması istenen) · `ic_ice: true` (bilerek başka parçanın içinde).
- `carp: "ekle"` ya da `arsa: true` kaydı yalnız `--semt-arsa=1` ile dizilir. Kutular parçanın `ek().carp` alanından gelir, yoksa parça kutusundan.
- `bolum`: sahne dosyasının kısa adı ("7", "10h", "31o"). Test sahnesinde bölüm adı yoktur, kayıt hep dizilir.
- `bolge` yazılı kayıt v2'de dizilmez; yalnız eski dünyadadır.
- Bir semtin **tek parçası bile eksikse** o semtin hiçbir kaydı dizilmez: `SEMT EKSIK <semt>/<parça>`. Hazır olmayan parçayı kayda yazma, sonra ekle.

## Özel kurucu (`ozel_<ad>.gd`)
`static func kur(ebeveyn: Node3D, bolum: String) -> void`. Klasörde adı `ozel_` ile başlayan her betik bulunur. İsteğe bağlı sabitler: `SEMT` (yoksa dosya adı), `BOLUM` ([]), `PARCA` (kullandığı kit parçaları; eksikse çağrılmaz), `GIZLE` (eser kimlikleri), `DUNYA` ("v2" varsayılan | "eski"), `ARSA` (true: yalnız `--semt-arsa` ile).

## Kit (`semt_kit.gd`)
`ag(ad, k)`, `dugum(ad, k)`, `ek(ad)`, `var_mi(ad)`, `kademeler(ad)`, `uzakliklar(ad)`, `golge(ad)`. Adı iki pakette olan parça `"p14/<ad>"` ile ayrılır. Bitki adı çeşitlidir: `servi_a`, `servi_b`, `badem_a` … `ek(ad).alt / ust` parçanın kutusudur, `ek(ad).carp` önerilen çarpışma kutuları ([x, y, z, en, boy, derinlik, dönüş°], merkez).
Elle MultiMesh kurarsan `use_colors` ve `use_custom_data` ikisi de açık, renk BEYAZ olmalı (yoksa ağaç kapkara çıkar).
**Işık kendiliğinden gelir:** kök düğümdeki `SemtIsik` sahnenin güneşinden kipi (gunduz, ikindi, aksam, gece) seçer. Bölüm kendisi seçecekse `SemtKur.Isik.kip = "aksam"`.

## Parçaları almak: `tools/ist3d/ortak_al.py`
`GODOT=<godot> python3 tools/ist3d/ortak_al.py --ara <boş klasör> --paket p12,p14 [--parca ad,ad] [--yalniz-liste]`, ardından `godot --headless --path . --import`. `assets/ist3d/ortak/**`'ı yalnız S1 gönderir; kendi ağacında çalıştıran klasörü `.git/info/exclude`'a yazar.
Kayıtta (17:22): P12 38 (cc6ebb3f, TESLIM) · P14 34 (2fc1bc20, TESLIM) · P15 88 (5cf77517, ADAY) · P16 108 (e6ee926b, ADAY) · P17 47 (5f4468a2, ADAY) · P4 10 (5241147d, ARA) · P5 32 (4924b2d9, ARA) · P9 53 (7de47f35, ARA). P15 takım 8 revak (`carsi_revak30_*`, `carsi_dukkan30_*`) ve P4'ün on evi (`ev_9_sira … ev_49_firin`) artık içeride. Alınmadı: `havariyun, tekfur, polyeuktos, pantokrator` (yeni şehrin ayak izine uymuyor, ikinci sürüm P17'den), `altin_kapi` (kara suru, P6), `galata_bag` (P10'un toprağını ister; isteyen `istek.md`'ye yazsın).
**ist3d ailesinin dokusu (P4, P5, P15, P16):** `assets/ist3d/doku` kayıtta değil (sahibi P6). Kendi ağacında bir kez üret: `tools/ist3d/ortak_al.sh <boş klasör>` (≈ 6 dk), sonra `--import` (≈ 3 dk). Üretmezsen bu parçalar kapkara ya da `SEMT EKSIK` çıkar; `p12`, `p14`, `p17` ve bitki dokusuz da çizilir.
**Parçayı şehir kurmadan görmek:** `tests/_ist/semt_vitrin.tscn -- parca=milion,saray_cephe25_a k=0 isik=gunduz out=/x.jpg` (ekranlı, ≈ 10 sn; kutu, üçgen ve `ek` alanlarını da basar).
**S1'in kendi dosyaları kollara bölündü:** `profil_s1a…d.gd`, `yer_s1a…d.gd` (S2 ve S3'ü etkilemez).

## Sınamalar
- `godot --headless --path . res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst` → `SEMTCARP OZET … eklenen= silinen= degisen=`. Yaklaşık 2 dakika, 2,4 GB. Özeti ve semt satırları `once.txt`'te.
- Kare: `tests/_ist/semt_kare.tscn` (kullanımı dosyanın başında): kameralar json'dan sabit, hepsi tek açılışta. `aday=1` göz hizası yeri arar, `oge=<dosya>` eserlerin v2'deki yerini döker.

## KANCA 1b kayıtları
KANCA 1b-1 68a49f1f9 · KANCA 1b-2 678f3dd5b · KANCA 1b-3 adf5bccae · KANCA 1b-4 42b73da42 · KANCA 1b-6 6b2225941 · KANCA 1b-7 9fa7b4573 · KANCA 1b-8 1972c4f7e · KANCA 1b-9 1de030b6a · KANCA 1b-5 74595e7ba · KANCA 1c 0f0272647 (şehir evleri, zemin, ağaç, yer örtüsü, eşya; aşağıda)
- **1b-3** `ton`, `cati_ton`: listeden ev başına bir renk çekilir, duvar ve dam köşe rengi o tona kayar (ağ ve çarpışma aynı).
- **1b-6** sınama: `godot --headless --path . res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 [--ayrinti=1]` → `SEMTARSA OZET PASS|FAIL kutu= ev= yol= alan= konma= su= yer=`. **S2'ye:** şu an `yer=3`; hangi iki yapının iç içe olduğunu `--ayrinti=1` yazar.
- **1b-9** eski dünya: `yer_*` ya da `ozel_*` kaydının `gizle`/`GIZLE` alanına `Landmarks1453.DATA` anahtarı yazılırsa (`quay_venice`, `quay_amalfi`, `quay_genoa`, `harbor_theodosius`, `harbor_kontoskalion`, `cistern` …) o eser hiç çizilmez, katı kutuları kalır. **S3'e:** yedi tepenin silueti `semt/ufuk_tepe.gd` · `static func tepe(k: MeshKit, no: int, dip: Vector3, r: float, H: float, free: Callable) -> void`; ağ bizim tek çizimimize yazılır, `free` false dönen yere bir şey konmaz. Dosya gelince kendiliğinden bağlanır ("Ufuk" semti açıkken).
- **S3'ün istekleri:** 1 gerekmedi (kendi `kutu_ev_sil` yolunuz çalışıyor, boş örneğin bedeli yok) · 4 1b-7'de · 5 `gizle("ufuk")`, `gizle("kiz_kulesi")` tanınıyor · 7 P4 evleri kitte (10 ev) · 8 bozuk ya da `kur`'suz betik `push_error` verip atlanıyor.
- **S2'nin istekleri:** P4 ve P5 kitte (185de0d56), `p14_s` gölgesi kitte · P11 sırada.

## Şehir dalgası (KANCA 1c): açık semtte omurga kendiliğinden kite döner
Semt `--semt` ile açılınca aşağıdakiler **kayıt yazmadan** olur. Yer, sayı, ayak izi, kapı ağzı, tırmanma ve çarpışma eskisinin aynısıdır; yalnız çizim değişir. Bu yüzden aynı şeyi kendi kaydınızla bir daha koymayın, `gizle` ile eskisini kapatmaya da çalışmayın.
- **Ev (KARAR 11), `semt_ev.gd`:** kutu evin yerine P4'ün evi (`ev_<v>_<tip>`; ara paket 82000b50, yayın kapısı ayrı). Ölçü sınıfı kitte yoksa en yakın ev o ölçüye gerilir; sokak sırasında art arda aynı ev gelmez; sıva tonu evden eve değişir ve profilin `ton` satırını izler. Düz dam, dış merdivenli teras ve kulübe P4 evinden üretilir (merdiven ve korkuluk çarpışma kutularının tam yerinde). Kule, han ve ambar eski hâlinde. P4'ten yeni ev geldikçe havuza kendiliğinden girer.
  Elle ev dizmek isteyen: `SemtEv.diz(kok, [[v, tip, Transform3D], …])` (konak yerelinde) aynı seçimi, tonu ve gölgeyi verir; ya da kayıtta `parca: "ev_55_sira"`. Baca, pencere ışığı ve kandil yeni cepheye göre konur.
- **Ağaç, çalı, ot, `semt_bitki.gd`:** `ag|tür` öğeleri P9 olur; gövde çarpışması yerinde. **`ag|` gruplarını silmeyin** (gövde silindirleri çarpışmadadır; SEMTCARP `silinen` verir).
- **Zemin, `semt_zemin.gd`, `semt_yol.gd`:** arazi ve sokak altı P10 toprağı; taş döşemeyi P15'in `yol_*` modülleri taşır. Profilin `zemin` satırı modül seçer: `plak` (Mese), `kirik_plak`, `doseme` (ara sokak), `basamak` (yokuş), `toprak` ve `camur` (modülsüz). Meydanlar (`zemin_ek`) kendiliğinden döşenir.
- **Yer örtüsü, `semt_ortu.gd`:** kameranın çevresindeki ot, papatya, gelincik ve taş P9 ile P5'ten (bütün v2 dünyasında, herhangi bir semt açıkken).
- **Sokak eşyası, `semt_esya.gd`:** eski adlar kit parçasına çevrilir (`amfora` → `esya_amfora_a/b` …). Profilin `esya` satırına artık **kit parça adı** (`"esya_kufe"`, `"kiyi_ag_yigin"`) ve **`"yok"`** (boş bırak) da yazılabilir. Kitte karşılığı olmayan eski tür açık semtte konmaz.
- **Kit:** P17 kutuları (105 parça) ve P5'in 73 parçası ağaçta. Ev malzemesi ayrıdır (`ist3d|ev`: kit gövdesi + örnek sıva tonu); gölgelendiricideki `//KUMAS` imi yerinde durur.
- **S2'ye:** `--semt=hepsi` (arsa kapalı) koşusunda SEMTCARP eklenen=2: biri (−154, −0,3, −525,8) 64 × 3 × 21 m, biri (−810,5, 5, −856) 6,7 × 16 × 6,7 m. Yeni katı yalnız `--semt-arsa` ile eklenebilir; kurucunuzda `Bayrak.arsa` sorun.
- **S2 ve S3'e, yükleme süresi:** `--semt=hepsi` ile SEMTKUR 20–37 sn (yük altında), bunun çoğu surların modül dizimi (S2SUR 16.309 modül). Oyunun yükleme bütçesine sığmaz: modülleri hücre başına birleştirip `IstSokak.onbellek_*` ile saklayın ya da k1/k2'yi tek ağ yapın.

## Yanıtlar, 19:05
- **S2, konma noktası:** `gizle` yazan kaydın parçasında `ek().konma` varsa (P17: `havariyun_v2`, `pantokrator_v2`, `lips` …) yan görevin konma noktası yeni dama çıkar (`SEMTKONMA …` satırı). Yalnız yukarı taşınır, çünkü eski gövdenin çarpışması yerinde durur: yeni dam alçaksa `SEMTKONMA ALCAK` yazar, `olcek` ya da `dy` ile eşitleyin. Yeni kapak yalnız `--semt-arsa` ile konur.
- **S3 9, 16:** ağaç, yer otu, çiçek ve çalı P9'dan (`semt_bitki.gd`, `semt_ortu.gd`). **14:** `galata_vinc`'in 4. yüzeyi yere değme gölgesiydi (`p14_s`); 185de0d56'dan beri kitte. **17:** yapıldı (b5a5e7c38); asıl neden 12 ve 24 m'lik arazi ızgarasıydı, sokak katmanı yamaçta 4 m'ye dek havadaydı. **18:** P11 eşyası ve koni, can, catma, büyük çadır kitte (0182f36bf).
- **Kapsam:** P15 191, P16 154, P17 105, P11 74 parça. `carpisma` alanı "yok…" diye başlayan parça (`yol_*`, `kiyi_ag_yigin` …) `carp: "ekle"` yazılsa da kutusuzdur; liste biçimli kutular (`avlu_duvar*`, `bag_dalcit*`, `kiyi_baraka*`, `kiyi_kayikhane120`) artık okunur.

