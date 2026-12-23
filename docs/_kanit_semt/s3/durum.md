# S3 · durum (Marmara, batı tepeleri, dış kıyılar, ufuk)

Biçim: UTC saat · ne bitti · A/B puanı · hâlâ kötü olan. Ölçülmeyen "ölçülmedi" diye yazılır.

## Kararlar
- **Işık (kareler):** `Ist3dGun.ortama(kip)` + gündüzde KARAR 7 güneşi (−46, 130 · 2,46). Pusu v2'nin kendi `_pus`'u yazar; gölge menzili uzak bakış için 400 m.
- **Kit gelene dek:** kurucular (`ozel_*.gd`) S1'in `semt_kit.gd` imzalarına (ag, dugum, ek, var_mi) göre yazılır; parçaları benim makinemde geçici bir yükleyici okur (depoda yok). Kanca dosyalarına dokunulmadı.
- **Kendi ağlarımız** `assets/ist3d/s3/` altında durur (`assets/ist3d/ortak/**` S1'in).

## Günlük
- 16:27 · Kurulum: Godot 4.4.1, bpy, `mstrbought` p1 p4 p9–p12 p14 salt okunur. KANCA-1A yok (`wip/semt-omurga` 16:07'de açıldı). P15, P16, P17'de parça yok. Kare aracı (`arac/kare.gd`, `kos.sh`) ve göz kamerası arayan araç (`arac/kamera_sec.gd`) yazıldı, daha koşulmadı.
- 16:54 · Köyler (sekiz yer, ortak kurucu), 16 profil satırı, 32 semtin kameraları gönderildi. Tam şehirde 16 kare çekildi, gözle bakıldı, puanlanmadı.
- 17:05 · `KANCA-1A HAZIR` geldi; `wip/semt-omurga` e6e92f24e (1a + 1b) birleştirildi (45f10678a). İlk deneme "unrelated histories" dedi: neden sığ klondu, dal bir kayıt derinleştirilince ortak ata (2c4e03b) bulundu, zorlama kullanılmadı. Tek çakışma `profil_s3.gd` boş şablonuydu, benim satırlarım kaldı.
- 17:05 · Taban ölçüsü `once.txt`'de. Hâlâ kötü: köylerin yıkık kilisesi tam şehirde beyaz çıkıyor (gölgelendiricisi `birlik` ekiyle bozuluyor, işaret kondu, yeni kare yok); kuzguncuk 16, khalkedon 15, ortaköy 14, beylerbeyi 13 çizim (sınır 12); P4 evleri kite girmeden köyler oyunda kurulmaz.
- 17:35 · Bayraklar açık çarpışma ölçüsü yalnız kayıtlı koddan kurulan ayrı kopyada koşulur: çalışma ağacındaki ilk ölçü 0/0/0 demişti ama yardımcının yarım betiği kancayı yarıda kesmişti, geçersiz sayıldı. `SEMTKUR` satırı olmayan ölçü sayılmaz. Temiz kopyada (07da10a58) eklenen=0 silinen=0 degisen=0.
- 17:35 · Köy zemini arazinin kademesine uyuyor (24 m hücrede köşelerin %18–21'i yamanın üstüne çıkıyordu); köy başına ≤ 12 çizim, toplam 81 ev, 73.902 üçgen.
- 17:50 · Sur dışı ağaçları P9 (`ozel_kir_agaci.gd`). İlk hâli üçgeni üçe katladı (573 bin → 2,29 M), uzak öbek 14 üçgenlik karta indirildi (toplam uzakta 284 bin). O indirimin ilk karesinde taç hiç çizilmiyordu, düzeltildi; yeni karesi bekleniyor.
- 17:55 · İç semtlerde bugünkü profilin etkisi küçük: `duvar`, `ton`, `cati_ton` daha okunmuyor (S1'in 3. adımı), `meydan` ve `yama` yalnız `--semt-yer`. Onun için semt işaretleri `yer_s3.gd` + `ozel_ic*.gd` ile diziliyor.
- 18:00 · Semt planı ve dizici (`arac/plan/`): plan çarpışma tabanından ve sokak eksenlerinden çizilir; `ic.py`'deki rol, kitte o an varsa kurala uygun boş yere ya da duvar dibine konur. 13 yer, 1.966 kayıt (çoğu P9 bitkisi). Kitte olmayan roller: tarh, su dolabı, omca, ağ sehpası, baraka, deri gergisi, boya küveti, ipte kumaş, fıçı, zift, mezar taşı, kuyu … (P15 takım 4, 6, 7, 9, 10; P16 takım 1, 2, 4, 6, 8, 10–12). Gelince `diz.py` yeniden koşulur.
- Havada denetimi (başsız, ekran istemiyor): bayraklar kapalı ve açık aynı: `HAVADA pencere=0 esya=0 cati=0`.
- 17:54 · **Bütün yerler en az bir kez dizildi** (ed6cb31dc): Marmara suru (`ozel_marmara_suru.gd`, çarpışma eski), Mese güneybatı, Pege, Trakya'nın üç boş köyü, iki hisarın v2 silueti. Khalkedon, Diplokionion, Kandilli, Haydarpaşa P16'nın köy evlerine geçti. Dizim 15 yer, 2.374 kayıt. Kareleri daha görülmedi, puan yok.
- 17:54 · **Pege'nin yeri değişti:** tahminî (−5120, −250) hendek kenarına ve hücum alanına düşüyordu; siperle çadırlar arasındaki boş cebe, (−5345, −370) alındı (kapıdan ~330 gerçek m; kaynak yalnız "sur dışında" der). Batarya, siper ve çadır yerleri değişmedi.
- 17:54 · Birlik denetimi (yeni kitle dizimden önce): kapalı `malzeme=626 kategorisiz=0 doygunluk_asan=0 duz_buyuk_yuzey=0 saf_beyaz=0`; açık `malzeme=642 … duz_buyuk_yuzey=1` (`galata_vinc`'in dokusuz yüzeyi, istek 14). Yeniden ölçülecek.
- 18:13 · **`semt_arsa` PASS** (619e91cb2): `kutu=211 ev=0 yol=0 alan=0 konma=0 su=0 yer=0`. İlk ölçü yolda 9, konma noktasında 1 veriyordu; dizici artık yol hücresi maskesini ve 6 m konma kuralını okuyor. Aynı kayıtta PARSECHECK 471, `SEMTCARP eklenen=211 silinen=0 degisen=0`.
- 18:13 · Yeni kitle: Studios'a avlu duvarı ve hücreler, Kyparission'a mezarlık, Hormisdas ve Kontoskalion'a batık tekne, Psamathia'ya balık sergisi; Sergios, Peribleptos, Andreas, Diomedes, Arkadius P17'nin parçasıyla (çarpışma eski). Haydarpaşa'ya at sürüsü, Kandilli'ye gözcü kulübesi ve ateş direği, Diplokionion'a çift sütun.
- 18:13 · Göz kameraları yeniden seçildi (`arac/plan/kamera_ara.py`: kimlik parçalarını en çok gören, önü açık nokta) ve her göz karesinin önüne semtin mesleğini anlatan küme kondu (balıkçı, kalafat, boyacı, bağcı, keşiş, bostancı, arabacı, saka). 1920'lik ilk turdan önce yapıldı; sonrası değişmez.
- 18:13 · Gözle bakılan (960, puansız): iki hisar, Pege, Trakya'nın yanık köyü yazısız tanınıyor. Hâlâ kötü: iç semtlerde yakın kutu evler, düz yüzlü ağaç ve neon ot (istek 9, 16), Mermer Kule'nin denize uzanan eski sur kolu (çizimi yeni dille örüldü, karesi yok).
- 18:13 · Bayraklar açık denetim takımı koşuyor: MARMARASONDA (carp=1837) ve WALKTHRU (7/7) geçti. `city_check` tek satırda kaldı: `24 v2 kalabalığın kare süresi 2378 µs > 1500`; süre ölçüsü ve makinede aynı anda beş işlem vardı, sakin makinede kapalı ve açık yeniden koşulacak (sınır değişmedi).
- 18:55 · Yeni kitle dizim 2.741 kayıt. `8b336117c`: PARSECHECK 474 PASS; SEMTCARP eklenen=408 silinen=0 degisen=0; SEMTARSA OZET PASS kutu=408 (duvar sıraları köşede iç içe girmiyor).
- 18:55 · Bölüm otomatik koşuları, `--semt=hepsi --semt-arsa=1`: 7 (10 dal), 11 (10 dal), 24, 31o: 22/22 AUTOTEST PASS, SCRIPT ERROR 0, VISAUDIT 0. 21'inde `YUKLEMEAUDIT_KESIN` (5,3–7,9 sn, hep `parca_ordugah`) düştü. (Buradaki "makinede beş işlem vardı" açıklaması YANLIŞTI; bkz. 19:20.)
- 18:55 · 33o Boğazkesen: görünüş hazır, çarpışma dökümü kapalı/açık aynı (sekil=360 md5=4b3aa27c…), üç dal PASS. Kitte P11 eşyası ve halic39'un dokuz dosyası olmadığı için oyunda AÇILMAZ (istek 18, 19); "açık" ölçüler geçici vekille alındı, parçalar gelince vekilsiz tur şart. Tek iş ≤ 6 ms tutmuyor (ilk yüklemeler 9–27 ms, yüklü makinede).
- 18:55 · Karar: köy ve iç semt yamaları artık arazinin 6 m'lik karesine hizalı (aynı köşegen); "çokgen kenar" kusuru buradan geliyordu. Langa'nın pembe düz bostanı `ozel_langa.gd` ile yeni dilde; katı şekil, konma ve tırmanma aynı.
- 18:55 · Karar: iki hisar, Kandilli ve Arnavutköy'ün g1'i aynı noktadan (oyuncunun varabildiği en yakın yer, 1,4–2,3 km) çekildiği için tek "Boğaz" karesi sayılır. Bütün uzak köylere kıyının 50 m açığından kayık gözüyle g2 eklendi (kimlik karesi).
- 18:55 · Mermer Kule'nin denize uzanan kolu çekildi (GOZ_S3_2 md. 3): yeni dille örülü, delik yok; 1920'lik karesi genişlik turunda.
- 19:05 · Ufuk bitti (`040a5187b`): v2 sırtları, Adalar, Samanlı ve Uludağ; 19'un Ege adaları; 35o'nun Trakya sırtı ve köyleri. 19, 35o, 35o=slip bayrak açık ve kapalı altısı da PASS. Ağlar 445 KB. Bayrak adı `--semt=ufuk_ve_bogaz_sirtlari`. Açık: v2 bölümünde oyuncu kamerasıyla (yer ve uçuş) kesilme ve titreme bakılmadı (istek 21, 22).
- 19:20 · DÜZELTME, yükleme boşluğu: 18:55'te `parca_ordugah` boşluğunu makine yüküne bağlamıştım, yanlış. Aynı kopya (8b336117c), tek şerit, `en_uzun_bosluk_ms`:
  | Bölüm | Bayrak kapalı | `--semt=hepsi --semt-arsa=1` |
  |---|---|---|
  | 7 | 1.280 GEÇTİ | 8.705 KALDI |
  | 11 | 1.306 GEÇTİ | 6.588 KALDI |
  | 24 | 1.616 GEÇTİ | 5.899 KALDI |
  Neden: `SemtKur.kur` (`sehir.gd:1559`) bütün işini (`SEMTKUR ms=8778–9897`) hiç nabız vermeden yapıyor, denetim boşluğu bir sonraki nabzın adıyla yazıyor. Yani açık bayrakla bölümler bu denetimden KALIYOR ve payın bir bölümü S3'ün: `S3KIR` 2,2–2,4 sn, iç semtler toplam 1,6–2,0 sn, Marmara suru (ölçülecek). Yapılan: S3 kurucuları kısalıyor ve kendi içinde nabız veriyor; ana döngünün nabzı S1'in (istek 24). Sınır değiştirilmez.
- 19:20 · Birleşmiş kod (d3dcecf6b), açık: PARSECHECK PASS 484; SEMTCARP eklenen=815 silinen=0 degisen=0; SEMTARSA **FAIL** su=2 (`Uskudar_kati`, e=2882 n=1974 ve e=2841 n=1969; Üsküdar ajanının işi, düzeltilecek), öbür satırlar 0.
- 19:20 · AÇIK SORU: iki başsız sınama sonucunu yazdıktan sonra ÇIKARKEN yığın bozulmasıyla çöktü (`rc=134`, "corrupted size vs. prev_size", "malloc_consolidate"). 8b336117c'de aynı ikisi `rc=0` ile bitmişti. S3'ten önce de bir örneği var (`docs/_kanit_yuz31/test/bolumler_gderi.txt`, bölüm 3 `rc=134`). Kaynağı bilinmiyor.
