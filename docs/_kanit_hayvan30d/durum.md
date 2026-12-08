# G30d durum: BİTTİ

Dal: `wip/hayvan30d` (taban `wip/hayvan30d-taban` = bc3ab7fb). Godot 4.4.1 (resmî paket), xvfb + `--rendering-driver opengl3`, 1600×900.
Önce kareleri: taban kodu (G30c teslimi), G30d araçlarıyla (aynı açılar + eksik bakışlar).
Araçlar: `tests/_hayvan30d/` — `studyo30d` (mod=takim,kosum,yat,deve,renk), `bolum_kare30d` (G30c açıları + 35o gece
konağı `yat=1`, bölüm 2 sabit at bakışı, 28o SURUKESISIM/KUTUARABA/BYRENK, 24 HAYVAN24 + sissiz), `olcu30d` (zeğlen, ok,
deve_ag, kuyruk, piksel), `yoke_probe30d`, `kagni_probe`.

İçe aktarma notu: `--import` yine bellek sızdırıp ~14 GB'da çekirdekçe öldürülüyor (G30c ile aynı); birden çok geçişte
tamamlandı. Godot'nun içe aktarırken değiştirdiği varlık dosyaları (`kol_tolga_kaftan…jpg`) ve ürettiği `.import`/`.uid`
dosyaları kaydedilmez (yalnız kendi dosyalarım tek tek eklenir).

## Faz 0: kusur → kök (önce kareleri `kare/{bolum,studyo}/*once_*`, ölçüler `testler/once_*.txt`)

| # | Kusur (denetim) | Kök (kodda doğrulanan) |
|---|---|---|
| 1 | Boyunduruk önden yüzü altıgen çerçeve gibi sarıyor; yandan alt çıta kanca; bölüm 2'de kemik beyazı | `hayvan_model.gd` `_boyunduruk_parcalar`: GLB'nin YASSI U kayışı `ek_w`/`ek_d` ile boyundan geniş açılıp gerdanın 5 cm altına (`BY_PAY_ALT`) iniyor: biçim sorunu (yassı levha, baştan geniş). Renk: `BY_TON` (1,45/1,55/1,62) kanalları > 1 açıyor + `BY_DOY` 0,45: güneşte kemik beyazı (G30c'nin ΔE 1,1'i yalnız 35o ışığındaydı). |
| 2 | 28o sürüsü çadırın kapısından/eteğinden çıkıyor, bir öküz gülle arabasının kasasında | `chapter28o.gd` sürü ızgarası (x −6 … −28,8, z HAUL_Z + 17 … +28,4) `siege_field._gunners_camp`'in çadırlarını (−22,146), (−9,149), (−34,142), gülle arabası 0'ı (−20,140; öküzleri z ≈ 134-136), yığınları (−14,137), (−28,138), (−4,152), ateş başını (−16,154) ve `Scenery.camp` çadırlarını saymıyor; ızgara aralığı (3,8 m) çiftin yönlü kutusu (3,0 × 2,8, yaw ±0,5) için sıkı: komşu çiftler de birbirine giriyor. |
| 3 | Gülle arabası kutu (turuncu levha, disk tekerlek, köşeli küre); öküzleri dokusuz/sivri/gölgesiz | `siege_field.gd:1253-1293` `d.box`/`d.cyl`/`d.ball` ilkelleri; öküzler köşe renkli birikim olarak Dressing ağına (Dressing ağı gölge düşürmez, doku taşımaz). |
| 4 | Ok uzantısı benekli, ek yerinde kırık açı, sağrıya saplanıyor gibi | `thrace_road.gd` `ok_uzat`: ayrı `CylinderMesh` + kağnı atlasının (döşenebilir değil) üç düzlemli eşlemesi (benek); uzantı `ok_ucu`'nun 25 cm gerisinde menteşe (kağnının oku yatay, uzantı yukarı: kırık açı); kağnının kendi okunun ucundaki ayak yerde kalıyor. |
| 5 | Kızak kütükleri yan yüzde enine şerit, alında benek; kızak yolu düz turuncu; kızak tabanı/çıtalar kutu; bölüm 2 kızak bağı damalı çubuk | `slipway.gd` `kutuk`: kağnı atlası + nesne uzayı üç düzlemli eşleme; `Props.bake_static` UV'yi atıyor. Kızak yolu kütükleri (`C_LOG`, 9 yer) düz `Props.cyl`; taban/çıta `Props.box`; 28o'da çapraz kalas yok. Kızak bağı `Stage.rope(…, 0.25, 0.028, 4a4d52)`: koyu burgu, sarkma açıklığın %7,5'i. |
| 6 | Yatan deve: gövdede kara üçgen boşluk, göğsün önünde kara yüzlü dik levha, yük altında sivri üçgen, bacak okunmuyor | `hayvan_pisir.gd` `_cok` süreksiz: menteşede bacak köşesi 2·r_alt + r yüksekte, komşu gövde köşesi yerde → dik gerilmiş üçgenler (levha, boşluk); bacak x'te 3 cm itiliyor (yırtık); karın çizgisinin altındaki bacak dışı köşeler yüksekliğin %4'üne eziliyor (sıfır kalınlık). |
| 7 | Yatan öküz kuyruğu dümdüz, ucu havada; diz kıvrımında kara çizgiler; somon-pembe | Kuyruk: `_yat_poz` yalnız zincirin İLK kemiğini çeviriyor. Kıvrım: ters dış hat kabuğu (`_kenar_ag` grow × COLOR.r) tam katlı dizde derinin dışına taşıyor. Renk: önce ölçülür (aşağıda YATRENK). |
| 8 | Kahve don turuncu; üç açık don aynı; açık donda doku görünmüyor; sürü tek ton | `don_carpan`: açmada kanal başına `1 + DON_PAY_UST` (1,2) kırpması: c8a878 / b89868 / f2e6d0 ham parlaklık oranları 1,51 / 1,38 / 1,96 → üçü de AYNI çarpan. Açık donda kıl deseni `tavan`'dan ÖNCE uygulanıyor (tavan deseni de sıkıştırıyor). Sürü: `chapter28o.gd:1118` dört don, :1171 × 0,75. |
| 9a | 35o gece konağı karesi yok | `bolum_kare30b` 240 sn'de kesiyor; bölüm `time_scale` 3. Araç: 35o'da `yat=1` iken ölçek 8, 900 oyun sn; varamazsa bölümün çekim yolunu araç çağırır (`KONAK_DOGRUDAN`). |
| 9b | Bölüm 2 at sırası başka bakış; atlar iç içe, çalıda; tek ton | Bakış: `bolum_kare30c` en yakın `AtPismis` düğümünü seçiyor (iki kodda başka at). Yer: `slipway.gd` iki at 1,3 m arayla (gerçek ölçülü at 0,7 m eninde ama baş/boyun yana dönük); çalı `slope_keep` at noktalarını saymıyor. Ton: `Kit._horse_pismis` bütün dokuyu `albedo_color` ile çarpıyor (eyer, koşum da). |
| 9c | 24 sisli, hayvan görünmüyor | `chapter24.gd` hayvan kurmuyor; sis 0,028/0,045. Araç: hayvan dökümü + yalnız araç karesinde sis kapalı. G30c'nin topçu arabası bakışları 24'te boş (ordugâh o konumda değil). |

## Faz 0: TAMAM
Önce kareleri `kare/{studyo,bolum}/*once_*` (taban kodu, G30d araçları; eksik bakışlar: 35o gece konağı, bölüm 2 sabit at
bakışı, 24 sissiz, ok üstten, önden ortografik), ölçüler `testler/log/once_*.log`. Kök tablosu yukarıda.

## Faz A: TAMAM
Boyunduruk (zeğlen + gırtlakta alt bağ, çivi kaydırma, yatışta −7,5 cm, renk kanalları ≤ 1), ok (kağnının kendi oku,
menteşeli, ayak atıldı), yatan deve (yay katlaması), yatan öküz (kuyruk kökü, yatışta bacak dış hattı), renk (don
sıkıştırma, don tavanı, kıl tavandan sonra). Ölçüler rapor §1; kalanlar rapor §4.

## Faz B: TAMAM
28o sürü yerleşimi (SURUKESISIM 28 → 0), gülle arabası (kağnı + gülle modeli, dokulu gölgeli öküzler, KUTUARABA 0), kütük/
kızak tek ahşap dili, bölüm 2 kızak ipi, 35o gece konağı karesi (KONAK_DOGRUDAN) ve odun yığını (ZeminOrtu m_dal süzgeci),
bölüm 2 at sırası, 24 dökümü + sissiz kare.

## Faz C: TAMAM
Sözleşme altılısı birebir; hayvanlı bölümler 97/97 (2 tur + HAYVAN=0); ZFIGHT 0; tam paket PASS=458 FAIL=1 (26o lose, yük
kararsızlığı; tek başına 2/2 PASS) + YUZTEST hata=27 (taban); check_keys hatası düzeltildi (b0ac9631). `rapor.md`, `model_iste.md`.
