# S1 durum (saatler UTC, 23 Aralık)

KANCA-1A HAZIR ff705a1f6

## DEVİR · 19:45'te DUR.md üzerine durduruldu (sürdüren önce burayı okusun)

**Nerede kaldı.** Kol A: kanca-1a ve 1b'nin dokuzu bitti; şehir dalgası (P10 toprağı, P15 döşemesi, P9 bitki, P4 evleri, sokak öğeleri) kodda.
Kol B: dört öbeğin semt dosyaları dalda, genişlik turu yarım. **Hiçbir semt bitmedi, hiçbir kör puan alınmadı.** Bayraklar kapalıyken çarpışma birebir aynı.
Not: buradaki kareler son kodu göstermez; `a69d2f8af`'taki sokak öğeleri, avlu duvarı, küçük kilise, uzak ev ağı ve siyah ot düzeltmesinin görüntüsüne hiç bakılmadı.

**Son ölçülen**
| Sınama | Sonuç | Hangi kodda |
|---|---|---|
| PARSECHECK | PASS 557 (S1+S2+S3 dosyaları birlikte) | a69d2f8af; A'nın son iki düzeltmesi (`ozel_saray_hub.gd` 477–478, 586–597) belirsiz, yeniden koş |
| SEMTCARP kapalı | carp=153163 karma=cec978542f63, fark 0/0/0 | a69d2f8af'ın uzak ev ağından önceki hâli |
| SEMTCARP `--semt=hepsi --semt-arsa=1` | carp=156955 karma=74150bf9023c eklenen=3792 silinen=0 degisen=0 | aynı; koşu bittikten sonra çıkışta bir kez "corrupted size" ile düştü (CIKIS 134), nedeni aranmadı |
| semt_arsa | B PASS (yer=0) · D FAIL yer=3 (iki moloz silindi, yeniden koşulmadı) · S2'nin üç çifti FAIL | |
| Bölüm testleri | hub: 23, 24, 10h, 13 city, 6 byz, 6 byzclimb, 7 byz/byzniko/byzcell PASS · B: 42b, 42b=lose, 12b, 10h PASS | ikisi de son düzeltmelerden önce; 8y, 26, 6b, 7b bitmedi |
| Hiç koşulmadı | IST3DKAPSAM, birlik_denetim, VISAUDIT, teslim satırlarının tamamı, yeni uçuş ölçümü | |

**Kör puan tablosu:** boş. İki kör eleştirmen turu başlamadı. Eldeki sayılar yalnız yapanın kendi gözü (D öbeği, g1 / g2 / t60):
| Mese çarşısı | Konstantin | Tauri | Philadelphion | Hipodrom | Büyük Saray |
|---|---|---|---|---|---|
| 7 / 5,5 / 7 | 7 / 5,5 / 7 | 6,5 / 6,5 / 6 | 5,5 / 6,5 / 6,5 | 7 / 6,5 / 7 | 5,5 / 6,5 / 7 |

Ana gözün P4 evli karelere (`kare_ara/ev1`) bakışı: Mese, Chalkoprateia, Ayasofya çevresi 7,5–8. Yük bütçenin üstünde: lykos_g1 7,78 M, mese_carsisi_g1 4,79 M, romanos_ici_g1 4,54 M üçgen (kare sınırı 5 M, şehir payı 1,3 M).

**Sıradaki üç adım**
1. Son kodu doğrula: PARSECHECK, SEMTCARP (kapalı, hepsi, hepsi+arsa), semt_arsa; sonra kareler (`pay=1` ile üçgen dökümü) ve zemin denemesi (`deney=`).
   ```
   git fetch origin wip/semt-omurga && git checkout wip/semt-omurga && git pull
   G=<godot 4.4.1>; $G --headless --path . --import
   $G --headless --path . res://tests/parse_check.tscn
   O=--once=docs/_kanit_semt/s1/semt_carp_once.zst
   $G --headless --path . res://tests/_ist/semt_carp.tscn -- $O
   $G --headless --path . res://tests/_ist/semt_carp.tscn -- --semt=hepsi --semt-arsa=1 $O
   $G --headless --path . res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1
   xvfb-run -a $G --rendering-driver opengl3 --audio-driver Dummy --resolution 960x540 --path . res://tests/_ist/semt_kare.tscn -- \
     kamera=res://docs/_kanit_semt/s1/arac_s1/kam_zemin.json durgun=1 pay=1 deney=res://docs/_kanit_semt/s1/arac_s1/deney1.json out=/tmp/k1 --semt=hepsi --semt-arsa=1
   ```
   Bir ekranlı koşuda en çok 6 kamera (8'de bellek 7 GB'ı geçti, çekirdek öldürdü); aynı anda tek ekranlı, en çok iki başsız Godot.
2. Bekleyen kancalar (hiçbiri uygulanmadı ve denenmedi; dosyalar S1'in, 42b satırı P6'nın):
   - `scripts/level/byz_city.gd` 224'ten sonra `load("res://scripts/world/ist/semt/ozel_saray_hub.gd").hub(self)`; 242 ve 284'teki `Rect2(-34.0, -25.0, 10.0, 22.0)` yerine
     `load("res://scripts/world/ist/semt/ozel_saray_hub.gd").salon_alani()`; `set_wet` gövdesinin ilk satırı `load("res://scripts/world/ist/semt/ozel_saray_hub.gd").islat(k)`.
     Üçünü `arac_s1/is_a/is_a_kanca.py` ekler. **Bu üç satır yoksa hub'ın (23, 24, 10h) yeni görünüşü hiç kurulmaz.** `_RESERVED` genişletilmez: sayı dizisi kayar, evlerin yeri değişir.
   - `scripts/world/ist/sehir.gd` ~2128, `bos.append`'ten önce: `meydan_aya` için 12 × 11 noktalı daire dizisi (plaklar meydan levhasına biniyor):
     `if oid == "meydan_aya": for a in 132: var q := ainv * Vector3(op.x + (a % 12) * 5.0 - 27.5, op.y, op.z + (a / 12) * 5.0 - 25.0); bos.append([Vector2(q.x, q.z), 3.6])` ve `continue`.
   - `scripts/world/ist/semt/semt_esya.gd` 19–20: `saman_balyasi` ve `ot_demeti` karşılığı `[]` (siyah çalı).
   - `scripts/world/world1453.gd` 551: `st.set_color(c3)` köşe rengini atıyor, çitler bembeyaz; `c3 * (arr[Mesh.ARRAY_COLOR][i] …)` öneriliyor.
   - `kamera.json` lykos_g1 (önü evle kapalı): `"e": -4277.1, "n": 980.0, "yon": 300.0`.
   - P6: `scripts/chapter42b.gd` 97'nin altına `preload("res://scripts/world/ist/semt/ozel_surici42b.gd").meydan(self, yard)` (`istek.md`). O olmadan 42b dosyası çalışmaz.
3. Genişlik turunu bitir (semt başına g1 gündüz, t60 gündüz, g1 gece), 7,5'i bulunca iki taze kör eleştirmen. Sıra KARAR 11'deki gibi: hub → Mese → Romanos → kalan.
   Öbeklerin kendi araçları ve kameraları `arac_s1/is_a … is_d`; kareleri `kare_ara/`.

**Bilinen kusurlar**
- Şehir: sokak toprağı fazla çakıllı ve sarı (`cakil_pay`, `ipucu` denenecek); üç katlı evler P4 paketi gelene dek ×1,4 gerilmiş, P4 kapısı 8'e çıkmadı (`yer_tutucu`); ev gövdesinin ayna çeşidi yok;
  yamaç kaideleri ve `set_ayin_alayi` takımı eski dilde; `mahalle_doku.gd _tarhlar` düz yeşil kutuları açık semtte duruyor; yükleme 84 sn, SEMTKUR 28 sn; `_kilise_yerleri` `kilise` alanı (sokak.gd:1809) boş.
- Hub (A): KARAR 12'ye göre salon alanı ve kapı önü boşaltıldı, resmî cadde kuruldu; `kapi_g1` ve gece hiç çekilmedi. Kilisenin uç duvarında siyah levha, kançılarya saçağında turuncu şerit. Mangala masası bizde (`_mangala`):
  F2 kendininkini koyarsa sil. Döşeme salonun altından geçiyor (y 0), F2'ninkiyle çakışabilir. "Uzak zemin" levhası byz_city.gd:1549 hub'da kapatıldı, aynısı 1553 ve 1557'de.
- B: `semt_oge.gd` artık bostan tarhını kendisi diziyor, `ozel_lykos.gd`'nin `yama_degis`'iyle çift tarh olmasın. `ozel_lykos/deuteron/romanos_ici` `arac_s1/is_b/*.sablon`'dan `yaz.py`, `romanos.py` ile üretilir; `.gd` elle değiştirilmez.
  `kare_ara/is_b_4a` geçersizdir (B'nin dosyaları yüklenmeden çekildi). Romanos g1'in ortası boş.
- C: P12 Ayasofya, Aya İrini ve P17 `ahirkapi` v2'deki gövdeye uymuyor (konma 2–13 m alçalıyor), yer kaydı yazılmadı. meydani_g1 kamerası bir parçanın içinde. Eski dünya (byz_aya) döşemesinin karesi yok.
- D: Hipodrom'un kuzeyindeki yeşil şerit gizlendi ama karede doğrulanmadı; `koy_ahir` han yerine sığmıyor; mese_3_0'ın batı yarısı zeminin 1–2,4 m altında (eskiden var).
- Üçgen fazlası: ayasofya_g2 4,17 M, tauri_g1 3,86 M, buyuk_saray_g2 3,94 M.

**Paket payı:** kit 739 parça, ağ 52,7 MB, içe aktarılmış doku 51,6 MB.

S1: KALAN bütün semtler (kör puan yok)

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
