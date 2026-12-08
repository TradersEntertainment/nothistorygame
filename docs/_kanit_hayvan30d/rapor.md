# G30d — Hayvanlar dördüncü tur: rapor

Dal `wip/hayvan30d` (taban `wip/hayvan30d-taban` = bc3ab7fb, G30c teslimi). Godot 4.4.1 resmî paket, xvfb +
`--rendering-driver opengl3`, 1600×900. Önce kareleri taban kodla (`git checkout bc3ab7fb -- scripts assets/shaders`, kayıt
yapılmadan geri alındı), G30d araçlarıyla, aynı açılardan.
Araçlar `tests/_hayvan30d/`: `studyo30d` (takim, kosum, yat, deve, renk+stud), `bolum_kare30d` (G30c açıları + 35o gece
konağı `yat=1`, bölüm 2 sabit at bakışı, 28o SURUKESISIM / KUTUARABA / SURUDON, BYRENK, 35o ok/zeğlen/ışın seçimi, 24
HAYVAN24 + sissiz kare), `olcu30d` (zeğlen, ok, deve_ag, kuyruk, piksel), `yoke_probe30d`, `kagni_probe`, `kuyruk_dene`.
Ölçü dökümleri `testler/log/{once,sonra}_*.log`; kareler `kare/{studyo,bolum}/*{once,sonra}_*`.

## 1. Madde → yapılan → ölçü → kare

| # | Madde | Yapılan | Ölçü (önce → sonra) | Kare |
|---|---|---|---|---|
| 1 | Boyunduruk | `HayvanModel._boyunduruk_parcalar`: GLB'nin yassı U kayışları atıldı; her boyun için iki yuvarlak ZEĞLEN (8 kenar, r 2,4→2,1 cm) + gırtlağın altından ALT BAĞ (r 1,3 cm, 2,5 cm sarkık), kayışın doku üçgeninden UV, kayışın malzemesi; çiviler (zeğlen başları) zeğlenin x'ine kayar. Bağ GIRTLAKTA: yeni ölçüm `boyun_girtlak` (kesitin yan şeritleri, gerdan sarkığı sayılmaz). Çıktı sözleşmesi aynı (Kiris/KayisL/KayisR, tek yüzey, metalar). Yatışta kök −7,5 cm (`BY_YAT_KALK`, G30c +4 cm). Renk `BY_TON` 0,96/0,90/0,82 (hiçbir kanal > 1), `BY_DOY` 0,55 | zeğlen çapı – → 4,5 cm; bağ çapı 16,2 (alt çıta) → 2,6 cm; çerçeve 77 → 72 cm (baş 89 cm); kanca −4,5 → −31,5 cm (önde değil); kayış girmesi 0,2 → 0,0 cm; yatışta bağ yerden 3,3 → 8,3 cm, kiriş–boyun 12,1 → 0,6 cm; 28o rengi L* 71,8 → 53,8, ton 30 → 28°, S 0,33 → 0,57, kızağa ΔE 13 → 10,7 | `studyo/*_takim_{on,kol_on,bag_yan,34}`, `*_onorto_*`, `*_kosum_yat_*`, `bolum/2_*_hayvan1_34`, `28o_*_hayvan0_34`, `35o_*_kagni_zincir`, `*_byrenk` |
| 2 | 28o iç içe | `chapter28o.gd`: rng akışı aynı (28 çift, 56 öküz, tohum 2808); çakışan çift önce yaw/sapma yarıya, sonra ızgaranın boş ucundaki yuvalara (yarım hücre kaydırmalı). Engeller: siege_field çadırları, gülle arabası 0 + öküzleri (yaw ±0,4 kapsayan kutu), yığınlar, ateş başı, canlı takım yolu, sahneden okunan `Scenery.camp` çoklu ağ örnekleri; çiftler birbirinden 0,5 m (iki yönlü) | SURUKESISIM 28 (çadır 15, çift 8, araba 2, ateş 2, yığın 1) → 0 | `bolum/28o_*_suru`, `_suru_yakin` |
| 3 | Gülle arabası | `siege_field._gunners_camp` (yalnız 1252-1294): `kagni2` (G26b kalıbı, ×0,85 gerçek, kabuk) + `gulle_yigini2`; ilkeller `_sessiz` (rng aynı). Öküzler ve boyunduruk Dressing kökünün çocuğu (`ThraceRoad.gulle_arabasi_kos`): sürüyle AYNI dokulu pişmiş ağ (`HayvanPisir.ag` katman 0, `HP.malzeme`, don_carpan × 0,75), gölgeli; kağnının kendi oku halkaya (madde 4). HAYVAN=0/GMODEL=0: ilkel yol aynen | KUTUOKUZ 0 → 0; KUTUARABA – → 0; sözleşme altılısı birebir | `bolum/28o_*_topcu_araba_{o0,o1,o2,yakin}`, `_suru` |
| 4 | Ok | `ThraceRoad.ok_uzat`: silindir ve üç düzlemli eşleme kalktı; kağnının kendi ok üçgenleri (model biriminde z > 0,13, \|x\| < 0,04; `kagni_probe`) gövdeden ayrılır, kökte menteşeli düğüm, boy ekseninde ölçek, her karede halkaya döner; ucundaki ayak (z 0,38-0,435, y < −0,112: 108 üçgen) atılır. Yalnız en arkadaki çift | ağ 1, üç düzlemli 1 → 0, malzeme kağnınınki false → true; doğrusallık sapması 2,5 cm (kağnının kendi okunun eğriliği; kırık açı yok); kalınlık oranı 1,06; uç–halka 0,0; öküze en yakın 20,8 → 13,8 cm (≥ 5) | `bolum/35o_*_kagni_zincir`, `_ok_ust`, `studyo/*_takim_ok`, `*_takim_ok_ust` |
| 5 | Kütük/kızak | `Slipway.kutuk/kutuk_xf/kalas_xf`: gerçek UV'li ağ, bir kez üretilen tek paylaşılan doku (768×256: boyuna lifli kabuk / yıllık halkalı alın / rendelenmiş tahta), ebeveyn başına TEK ağ ("Kutukler", no_bake). Kızak `Slipway.kizak_kur` (bölüm 2 ve 28o aynı; 28o'ya çapraz kalaslar geldi); açık çıtalar → kütüklerin üstünden dolanan ip; kızak yolunun 9 `C_LOG` kütüğü aynı yoldan. Bölüm 2 kızak bağı kenevir (`b89a6a`), sarkma açıklığın %13'ü, üst ucu her karede boyunduruk halkasında. GMODEL=0: ilkel yol | 28o kızak ahşabı ile boyunduruk ΔE 10,7 | `bolum/2_*_kizak_{on,yan,arka}`, `28o_*_hayvan{0,1}_*`, `*_byrenk` |
| 6 | Yatan deve | `HayvanPisir._cok_yay`: bacak eğri boyunca bükülür (kalçada R1 çeyrek yay, dizde yana U dönüşü; kesit korunur), menteşede gövde ile aynı nokta (bant içinde gövde kalkar), sütun yanındaki köşeler de katlanır (uzun diken kalktı), sarkan yük ezilmez, zemin çizgisinden dışa yatar | arka yüzü görünen piksel (yan/34/ön) 2703/2797/1571 → 1232/1229/665; zemin altı 0; ters/yoz 0; bacak lekesi 7/3/5; katman 0 kenar uzaması 9,5 → 12,6 (kötü, §4) | `studyo/*_yat_deve_*`, `*_tani_{arka,bacak}_deve_*` |
| 7 | Yatan öküz | Kuyruk: model TEK kemik (`bone_30`; `kuyruk_dene`): bükülme kodu (`kuyruk_egri`) hazır, kök 0,72 → 0,60; dış hat: `_kenar_ag` COLOR.g bacak ağırlığı + gölgelendirici `instance uniform yat` (yatışta bacakta dış hat 0) | püskül 8,3 → 1,4 cm, zemin altı 0; açı 0° (§4, `model_iste.md`); dış hat iç pikseli (magenta tanı) yan 3,0 → 0,5 %, 3/4 3,0 → 1,1 %, koşumlu yan 2,9 → 0,5 %; yatan/ayaktaki aynı don ΔE 5,4 → 5,9 (§4) | `studyo/*_yat_okuz_*`, `*_tani_kivrim_*`, `*_kosum_yat_*` |
| 8 | Renk | `don_carpan`: açmada kırpma yerine parlaklık oranı doğrusal sıkışır (A 0,45), kanal oranları %30 korunur; açık sığırda tavan don parlaklığıyla ölçeklenir (`don_tavan_k`, (V/0,95)^1,5); koyu kırmızı payı yalnız çok koyu donda (0,14); kıl deseni tavandan SONRA (gölgelendirici). Sürü: dört don 8a5a36 / c8a878 / 4a3a2a / 9a6a40 | ton 8a5a36 25,9 → 26,1°, 6a4a2a 29,5 → 31,9°, 4a3a2a 29,7 → 30,7°; S 0,50/0,54/0,46 → 0,49/0,49/0,44; 4a3a2a L* 30,5 → 30,7; c8a878–b89868 ΔE ≈ 1 → 5,3; f2e6d0–öbürleri ≈ 2 → 12,8 / 17,6; L95 ≤ 85,9; c8a878 doku sapması / 8a5a36 %60 → %103; sürüde 4 don | `studyo/*_renk_okuz_*`, `bolum/28o_*_suru_yakin` |
| 9a | 35o gece konağı | araç: ölçek 8, 900 oyun sn; varamadı (faz `mud`) → bölümün çekim yolu (`KONAK_DOGRUDAN`): 12 koşumlu öküz yatık. Odun yığını: kaynak `zemin.gd` ZeminOrtu `m_dal` (`ortu_dal_yigini`); `thrace_road.gd`'de örtüye `tut` süzgeci (konvoy şeridi \|x\| < 1,6, kazık sırası; atlanan örnekten sonra örtü örnekleri kayar, yalnız görsel) | yığın karede yok | `bolum/35o_*_yat_*`, `35o_sonra_kagni_zincir` |
| 9b | Bölüm 2 at sırası | aralık 1,3 → 2,1 m (rng aynı), çalı/ot at noktalarının 2,4 m çevresine konmaz, pişmiş at `hayvan_boya` G30 at kuralıyla (eyer/koşum post maskesi dışında), bakış sabit (ilk atın çerçevesinden: iki kodda aynı) | atlar ayrık, çalı içinde değil; eyer kırmızı ayrı | `bolum/2_*_at_sirasi_sabit` |
| 9c | 24 | araç dökümü: en yakın hayvan 536-1714 m (yaşam katmanı `Canli_*`): 24'te oyuncu yolunda hayvan yok; sissiz kareler verildi | — | `bolum/24_*_hayvan_sissiz_*` |

## 2. Başarım (aynı bakış, önce → sonra; `testler/log/*_b*.log` HAYVANBOLUMKARE)
Tavan çizim +%20, üçgen +%10. 28o: oyuncu 623 → 635 (+1,9 %) / +3,1 %; öküz 3/4 +0,2 % / +1,1 %; sürü +0,4 % / +0,8 %; 70 m
+2,0 % / +3,3 %; topçu arabası o0-o2 +0,6-0,7 % / +0,8-1,1 %. Bölüm 2: oyuncu −3,3 % / −5,2 %; kızak ön −7,4 % / −4,9 %; at
sırası −1,0 % / −1,3 %. 35o: kağnı/zincir 0 / −1,3 %; boyunduruk yan 0 / −0,3 %; gece önden +5,4 % / +2,9 %. 24'ün satırları
karşılaştırılamaz (bakış hayvanın o anki yerine göre: iki koşuda başka yer; 24 bu turun kodunu kullanmıyor).

## 3. Testler (`testler/`)
- Sözleşme altılısı BİREBİR: `SURSOZLESME PASS kalem=13 kesim=8` · `SUROYUN nokta=519 havada=0 gomuk=0 katida=0` ·
  `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` · `ESYATEST PASS` · `HALICSONDA OZET carp=661 karma=3854034809` ·
  `MARMARASONDA OZET carp=1837 karma=2250736444` · `PARSECHECK PASS scripts=395`.
- Hayvanlı bölümler (97 koşu: G30c'nin 84'ü + sur seti 7, 11, 12b, 20, 20o, 21, 22, 22o, 25, 31o, 37o, 41o, 42b), max-fps 20, PAR 4:
  - 1. tur `PASS=97 KOSU=97 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=1`: 35o `slip` (aşağıda).
  - 2. tur: `PASS=97 KOSU=97 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=0`
  - `HAYVAN=0`: `PASS=97 KOSU=97 FAIL=0 VISAUDIT=15` — 15'i de 26/26o prosedürel at (`Horse/Canli_at`, G30b tabanı); yeni satır 0.
- ZFIGHT (2, 4, 10, 16, 17o, 24, 26, 28o, 35o, 20o, 41o): hepsi 0.
- Tam paket (`tam_kosu1/`, 4 parça aynı anda, MAXFPS 20, GDERI 1): `AUTOTEST PASS=458 FAIL=1 TIMEOUT=0 SCRIPT_ERROR=0
  VISAUDIT=0`; bölüm dışı denetimler (STREETCHECK dahil) PASS; ZFIGHT 62 sahnede 0. Ayrıntı `tam_kosu1/ozet.txt`:
  - **G30d'nin hatası, düzeltildi:** `check_keys.py` dört parçada `EKSIK DON_DENE` verdi (ayar ortam değişkeninin adı çeviri
    anahtarı kalıbına uyuyordu). Ad `HAYVAN_DON_DENE` (b0ac9631); ön denetimler yeniden hepsi geçti. Düzeltme parça 0 sürerken
    yapıldı (görev kuralı ihlali; değişken tanımlı değilken davranış aynı).
  - `26o lose` FAIL (parça 3, bot yağdan kaçtı): tek başına 2/2 PASS, bölüm koşularında da PASS — yük altında kararsızlık.
  - `YUZTEST FAIL hata=27`: karakter yüzü çene ölçütü, G30c tam koşusundakiyle aynı (taban).
  - Parça 0 iki saatlik arka plan sınırında ZFIGHT adımında durdu; o adım ayrı koşuldu (`parca0_zfight_tekrar.txt`).

## 4. Hâlâ kötü olanlar
- **Boyunduruk önden:** zeğlenler boyun kesitinin (yarı genişlik + 3,9 cm) yanında olduğu için önden bakışta başın yanından
  görünür; ortografik ölçüde zeğlen + bağ piksellerinin silüet dışı oranı sol/sağ 0,29/0,18 (ölçüt ≤ 0,15; G30c'nin yassı
  kayışında 0,19/0,10 — ince çubukta oran payda küçüldüğü için yükseliyor). "Çene altında görünen bağ" ölçüsü gölge farkı
  karıştığından güvenilir değil (7000+ px, önce/sonra aynı mertebe). Bakış: `studyo/sonra_onorto_*`, `sonra_takim_kol_on`.
- **Boyunduruk rengi 35o:** L* 60,3 / kağnıya ΔE 22,5: kağnı modelinin kendi ahşabı 35o ışığında L* ≈ 78; L* ≤ 55 ile ΔE ≤ 15
  birlikte tutturulamıyor (kağnı modeli değişmedi). 28o'da ikisi de tutuyor. Bölüm 2'de bakış kalabalıkta kapanıyor: ölçü otu
  karıştırıyor (geçersiz). Stüdyo KOLRENK ΔE 17.
- **Yatan deve:** kara levha/delik azaldı (arka yüz pikseli yarıya) ama sıfır değil; katman 0 (1181 üçgen) kenar uzaması
  12,6 (ölçüt 2,5); gövde yakından köşeli. Kök: model katman 0 seyrek; yay katlaması kalça bandında gövdeyi geriyor.
- **Kuyruk açısı:** öküz modelinde kuyruk TEK kemik; ilk–son parça açısı 0° (ölçüt ≥ 35°). `model_iste.md`.
- **Yatan/ayaktaki aynı don** ΔE 5,9 (ölçüt 5; önce 5,4): yatan hayvanın sırtı göğe döner, daha çok ışık alır (kod yolunda yatışa
  özel renk yok).
- **35o `slip` VISAUDIT 1** (1. tur): sürüklenen öküz zeminden 53 cm havada (`Ox/Model`, ThraceRoad arazisi). 2. tur: tekrarlamadı (VISAUDIT 0): kararsızlık.
- **24:** oyuncu yolunda hayvan yok (en yakın 536 m); sissiz kareler yine verildi.
- **Gece konağı karesi** bölüm akışıyla değil, bölümün kendi çekim yoluyla (`KONAK_DOGRUDAN`): otomatik oyun 113 sn'de (×8)
  çamur evresinde.

## 5. Model iste
`model_iste.md`: öküz kuyruğuna kemik zinciri. Gülle modeli katalogda vardı (`gulle_yigini2`).
