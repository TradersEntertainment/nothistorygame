# S1 durum (saatler UTC, 23 Aralık)

KANCA-1A HAZIR ff705a1f6

## Kol A · omurga
- 18:55 · **KARAR 11 kuruldu** (0f0272647): açık semtte 8.372 ev P4 parçasıyla çizilir (8.534 örnek; ölçeği 1,0 olan 6.486, en çok 1,4). Çarpışma: kapalı eklenen=0 silinen=0 degisen=0 · hepsi+arsa eklenen=2.986 silinen=0 degisen=0. Üç katlı 130 ev, P4'ün uygun evi gelene dek boyuna ×1,46 gerilir. Göz denetimi sürüyor; yayın kapısı (`yer_tutucu: true`) kapalı.
- 18:55 · 1b-5 74595e7ba: sur dibindeki beyaz etek, malzemesi iki kez çevrilip derlenmediği için beyazdı; düzeltmeden sonraki karede yok.
- 18:55 · Kit: 696 parça, ağ 50,5 MB, doku 51,6 MB (P4 15, P5 73, P9 53, P12 38, P14 34, P15 191, P16 154, P17 105 …). `--semt-yer` ana oturumun kararıyla kapalı.
- 17:46 · **1b-3, 4, 6, 7, 8, 9 gönderildi** (adf5bccae, 42b73da42, 6b2225941, 9fa7b4573, 1972c4f7e, 1de030b6a). 1b-5 (sur dibindeki beyaz parça) aranıyor: arazi, etek ve dilim ağlarının hiçbiri delik değil, beyaz çıkan bir malzeme.
- 17:46 · SEMTCARP, S2 ile S3'ün o andaki gerçek dosyalarıyla (13 semt, 224 kayıt, 11 özel kurucu): `--semt=hepsi` → eklenen=0 silinen=0 degisen=0 · `--semt=hepsi --semt-arsa=1` → eklenen=295 silinen=0 degisen=0.
- 17:46 · **`--semt-yer=1` ölçüsü (kapalı kalır, ana oturumun kararı):** çarpışma satırı 153.163 → 140.650 (−%8,2) ama eklenen=106.183 silinen=118.696 degisen=2.837. Net azalma istenen seyrelme; kalanın nedeni sokak ve ev diziminin tek rastgele sıradan akması: Mese'nin batı kesimi bir ev eksilince ondan sonraki bütün evler yer değiştiriyor. Açılırsa WALKTHRU, cati_sehir ve sur23 tabanları yeniden alınmalı. Önerim: 31o ve dondurma günü bitene dek kapalı.
- 17:46 · Uçuş (24 kare, 20–90 m; aynı kamera, önce → sonra ortalaması): 485 → 593 çizim, 1,13 → 1,10 M üçgen; en çok 659 çizim, 1,32 M (bütçe 791 / 2,2 M). Artış 1b-4'ün 48 m'lik orta ağlarından: yakın ev ağı kurulana dek boşluk kalmıyor.
- 17:46 · 1b-8'de seçilen hâl: `enabled` ve `v2` yalnız v2 şehri ağaçtayken açık, bölümden çıkınca kapanır. `SEMTENABLED PASS`.
- 17:46 · 1b-6 kapısı `tests/_ist/semt_arsa.tscn`: yeni yapı eve, yola, alana, konma noktasına, suya ve birbirine girmez. S2 ve S3 kayıtlarıyla: ev=0 yol=0 alan=0 konma=0 su=0, **yer=3** (S2'nin üç çifti birbirine giriyor; S2'nin düzeltmesi gerekir).
- 17:46 · Paket payı: kit ağlarının gerçek `.res/.scn` baytı 39.584.921 (410 parça).
- 16:56 · 1a kapısı: çarpışma aynı (aşağıda). Aynı kameradan kare (3 kamera, 960×540, yürüyenler ve gölgelendirici saati durdurulmuş), kancasız koda göre fark eden piksel (518.400'de; konstantin_g1 · lykos_t60 · ayasofya_t60): kapalı 1·43·141, açık (veri boş) 1·47·611, yeniden kapalı 2·5·10.217, **kancasız kodun ikinci koşusu 1·1·588**. Bayt bayt aynı değil. Ayasofya karesindeki 10.217, aynı kodun önceki iki koşusunda da görüldü (12.239): meydanda üst üste binen iki plaktan hangisinin çizildiği koşudan koşuya değişiyor (bugünkü oyunun kusuru; Ayasofya öbeğinde düzeltilecek).
- 16:56 · 1b-1 (adlar) 68a49f1f9 ve 1b-2 (okuma noktaları) 678f3dd5b: bayraklar kapalı ve S2 ile S3'ün 34 gerçek satırıyla `--semt=hepsi` → eklenen=0 silinen=0 degisen=0.
- 16:42 · kanca-1a kuruldu: sözleşme dosyaları (`scripts/world/ist/semt/`), altı önbellek imzası, `ortak_al`, `semt_carp`, `semt_kare`. PARSECHECK 424 betik temiz.
- Çarpışma sınaması: taban (kancasız kod) 153.163 satır, karma cec978542f63. Kancalı kod kapalıyken ve `--semt=hepsi --semt-arsa=1` ile (veri boş): eklenen=0 silinen=0 degisen=0.
- Kit kayıtta: P12 38 parça, P14 33, P9 53 bitki; ağların toplamı 24,6 MB (.res/.scn), dokuların içe aktarılmış S3TC hâli 87 MB (atlaslar P12, P14 ve P9'un; S1'in kendi ağı şimdilik 0).
- Taban satırlarından ikisi bu dalda baştan düşük: `IST3DCARP OZET FAIL kit kurulmadı`, `IST3DYUZ OZET FAIL kit kurulmadı` (`assets/ist3d/doku` ve bölge ağları dalda yok; `istek.md`).

## Kol B · merkez semtleri
- 17:46 · Dört öbek yan yana sürüyor: saray hub'ı (GOZ_SARAY_1 önce: sol evler ve avlu zemini; saray cephesi F2'nin, dokunulmaz) · Romanos, Lykos, Deuteron, 42b · Ayasofya ve birinci tepe · Mese, forumlar, Hipodrom.
- 17:46 · **Eve bağlı:** P4'ün evi kendi son turunda 6,3 (kapı: iki gözden ≥ 8). Şehir evleri çoğaltılmadı; yalnız GOZ_SARAY_1'in istediği kadrajda P4 evi var. Şehir dalgasının zemin yarısı (P10 toprağı, P15 döşemesi) eve bağlı değil, ona başlandı.
