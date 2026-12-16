# G33f durum: SÜRÜYOR

Dal `wip/agiz33f` (taban `03ba6da0` = birleşik ağaç: el-kol W19 + ayak G34d + G33d + G33e). Görev: konuşan ağız 6. tur —
sakallı ağız "çıkartma" görünüşü, O/U, diş, YUZTASMA. `wip/aa27fix` G33f_ek.md: yok (Faz 0).

## Faz 0: TAMAM

- G33e kanıtları okundu (`rapor.md`, `durum.md`, `faz_c_puan.txt`, harita, şeritler C787 Fatih / C275 Hikmet tam boy).
- **Yeni araç** `tests/_agiz33f/poz.gd` (+ `izgara.py`): gerçek bölüm sahnesi ve ışığında (43o) konuşan bulunur, cek.gd
  yakın kamerası, yüz ağırlıkları vizem pozlarına sabitlenir (oyundaki `_hedefler` dönüşümü), poz başına ağız ortalı
  360×270 kare. Tur başına ≈ 1 dk (video çekimi ≈ 7 dk): görünüş ayarı bununla yapıldı.
- **Fatih kökleri (oyun içi poz karesi, 43o ışığı; Python sınıf çizimi):**
  1. **Dişler "ortada küçük beyaz leke":** sınıf çizimi (önden, A/E/O) üst diş yayının ortadaki ~%25'i dışında CEBİN üst
     yüzeyinin (rulo 3. sıra → derin sıra) ARKASINDA kaldığını gösterdi: derin sıra YUZTASMA kademesiyle sığ (dişlerin
     önünde). Ayrıca kesici uçları kesiğin 0,095 ipd altında, DudakUst açılışta yalnız 0,03 kalkıyor; yay yanlarda
     0,23 ipd geri kaçıyor ve yanları (s ≥ 0,4) köşe rengiyle 0,13–0,26'ya koyulaşıyor.
  2. **İç "köşeli yamalar":** rulo/cep üçgenlerinin saklı normalleri sıra başına farklı yöne (kıvrım): toon ışıkta her
     üçgen ayrı bir düz ton → sert kenarlı yamalar; renk derinliği yalnız ön/dip (üst/alt ayrımı derin sırada keskin).
  3. **"Çıkartma" halkası:** açıklığın çevresindeki dudak = dokudaki G33e biyik2 boyası: üst dudakta (bıyık altında)
     0,06 ipd soluk lila şerit (açıkken üst kenarda açık çizgi), alt dudak da aynı soluk lila ve köşeye dek eşit kalın
     (açıklık düz bir halka ile çevrili). Köşede gölge yok: keskin uç.
  4. **O/U:** Fatih kose_o 0,60 (YUZTASMA): O/U köşesi az içe gelir, açıklık "küçük A" okunur.
- Ölçü: Fatih YUZTASMA vizem 31 (G33e). Toplam 3 091: roma_lejyoner 1 359, macar_elci 426, asker_yeniceri_mavi 195,
  baltaoglu 123, osm_kalpak 65, theodoros 58, buro_riza 58, imparator 51 … (`docs/_kanit_agiz33e/test/tasma_vz_sonra.txt`).

## Faz A: TAMAM (Fatih ara kontrolde 6/6/6 · 4/4/3: ≥ 7 OLMADI; kural gereği kök yazıldı, en iyisiyle sürüldü)

- **Fatih dudak** `boya_sil.py kip=biyik3` (G33c dokusundan, `BOYA_KAYNAK_GLB`): üst dudak bıyığın altında (kıl kesiğe
  dek iner, kesiğe yakın gölge; soluk üst şerit yok), alt dudak dolgun sıcak rulo (kesikte koyu, ortası dolgun, altı
  gölgeli, kıl alt kenara biner), köşe gölgesi (köşe sert uç okunmasın).
- **Ağız içi** `tools/agiz/sakal33f.py` (yeni): rulo/cep ışık normali tek yön (toon ışıkta köşeli yamalar yok), renk kesik
  kenarına uzaklıkla ve üst/alt arasında sürekli koyulaşır (köşede koyu); cebin derin sırası 0,14 ipd geri (üst cep
  yüzeyi dişlerin önüne düşmesin); diş yayı yanlarda az geri kaçar (× 0,35), %10 geniş, kesici ucu 0,03 ipd aşağı;
  diş rengi ortadaki %50'de düz, kirli fildişi, yana yumuşak koyulaşır.
- **Poz:** `agiz_ac` DudakUst 0,03 → 0,06 (açılışta üst dişler görünür); `agiz_f` alt dudak geri gitmez (x −0,05 → 0:
  diş ucu dudak önüne çıkıp YUZTASMA veriyordu; F görünüşü dudak üst dişe). `g_deri_yuz.gd` POZ ve `tools/yuz/sayfa.py`
  aynı.
- YUZTASMA (vizem) Fatih 31 → 27.
- Ara kontrol (`inceleme/faz_a_puan.txt`): Fatih 43o önce 6/7/3 · 6/6/4 → sonra 6/6/6 · 4/4/3. Kök: (1) şerit kare
  seçiminde 0,67 sn ünlü parçası etikette "·" (etiket sınırı) → (a)/(b) cezası; (2) (c) bir inceleyicide "dişler sıra
  hâlinde, dudak ve köşe okunuyor, iç hâlâ düz koyu, alt dudak ince", ötekinde "sakala oyulmuş koyu oval". Sonrasında
  iç biraz açıldı (V 0,52/0,38/0,30), alt dudak kalınlaştı (0,14 ipd), diş ucu F değişikliğiyle korunur.
- O/U: kose_o yükseltme Faz B'de (YUZTASMA azalınca kose_sinir.py yeniden).

## Faz B: TAMAM

- **sakal33f 133 G33c modeli** (`tools/agiz/sakal33f_toplu.py`, kayıt `sakal33f_toplu.txt`, Fatih `sakal33f_fatih.txt`):
  model başına kademe (cep derin sırası geri 0,14/0,12/0,08, diş ucu −0,015, yan geri kaçış × 0,35–0,7, yay × 1,0–1,1,
  yan diş köşe kemiği bağı 0,5/0,9), tabanın YUZTASMA'sını 2 pikselden çok artırmayan ilk (en güçlü) kademe. İç normal =
  ağız çevresi derisinin ortalama normali (iç, yüzle aynı ışığı alır), iç renk V 0,52/0,40/0,30, doygunluk ≤ 0,28 (12b gün
  batımında doymuş kırmızı okunmasın), diş kirli fildişi, ortada düz.
- **Rulo içe** (`rulo_ince33f.py`, `rulo_ince.txt`) ve **kısa ızgara** (`tasma_ara33f.py`, `tasma_ara.txt`): rulo köşede
  dudak çokgeninden taşıyordu (asker_yeniceri_mavi 192 → 0), yan dişler O/U'da köşeyle daralır (macar_elci 433 → 0).
- **G31 ağızlı 23 model** (`perde_geri33f.py`, `perde_geri.txt`): G31 cebi dinlenmede derinin önündeydi; ağız içi
  köşeleri kademeli geri (roma_lejyoner 1 550 → 0, sokrates 25 → 0, leon 12 → 0). Nirengi yeniden kurulmadı (elle
  nirengi gerektiriyor; bu turda yapılmadı) — ağız G31 biçiminde kalır, yalnız taşma giderildi.
- **F pozu**: alt dudak geri gitmez (diş ucu dudak önüne çıkıyordu): toplam taşmayı ≈ 450 piksel düşürdü.
- **Köşe çarpanı artışları** (`kose_sinir.py` yeniden, yalnız ARTIŞ yazılır: `kose_artir33f.py`, `kose_artir.txt`):
  41 model (Theodoros kose_o 0,6 → 1,0, kose_e 0,45 → 1,0; İmparator kose_e 0,6 → 1,0; Giustiniani2, Tolga2, osm_ulema
  kose_o → 1,0; Nihat2 0,6 → 0,8 / kose_e 1,0). Artışın getirdiği taşma kısa ızgarayla 0'a indirildi. Fatih için
  kose_sinir 0,30 önerdi: AZALTILMADI (0,6 kalır).
- **YUZTASMA (vizem, tasma_vz tanımı): 3 091 → 55** (lutfi 26, Fatih 21, rehber_2187b 4, venedik_denizci 2, baltaoglu 1,
  biz_muhafiz 1). Fatih'te ızgara 20 verdi ama diş ucunu kaldırıyordu: kullanılmadı. lutfi'de hiçbir ayar inmedi.
- **I/U çenesi** (`lip_sync.gd`): I 0,52 → 0,58, U 0,56 → 0,62 (Theodoros/İmparator i/ı/ü ağırlıklı satırlar; açıklık
  tablosu yalnız büyüdü); `statik_poz.json` yenilendi.
- **Figüran sohbeti** (`g_deri_yuz.gd`): SOHBET_CENE 0,35–0,75 → 0,10–0,55, kare dağılım (çoğu hece küçük), %18 hece
  neredeyse kapalı. osm_ulema köşedeki beyaz nokta: yan dişler yanda koyulaşır + köşe bağı (videoda denetlenir).
- **Malzeme** (`g_deri_yuz.gd` gölgelendirici): ağız içi/diş en az aydınlık (albedo × 0,15 / 0,10 ışıma; ışık arkadan
  gelince iç simsiyah olmasın, gecede parlamayacak kadar küçük).
- İçe aktarma: GLB değişince Godot izlenen `theodoros_Color_*.jpg`'yi yeniden ayıklayıp yazdı (aynı görüntü, farklı JPEG
  kodlaması): `git checkout` ile geri alındı (yen dokusu korunur; GLB'nin gömülü dokusu değişmedi, piksel farkı 0).
- Testler: gövde bit denetimi 156/156 (`govde_faz_b.txt`), YUZTEST PASS hata=0 (`test/yuztest.log`), PARSECHECK PASS.

## Ek (G33f_ek.md, Faz C öncesi okundu) uygulandı

- Ek 1 (kenar "kontur"): `sakal33f.py KENAR_DUDAK=0,8`: rulonun önü (kesiğe < 0,06 ipd) alt dudakta dokudaki alt dudak
  rengi (ışık alan dudak üst yüzü), üstte bıyık/üst dudak rengi × 0,62 (pay 0,5); köşeye doğru söner (u 0,3–0,7). İç
  degrade bunun arkasında başlar. Bıyık "saçağı" (üst rulo önü sütun sütun aşağı, `BIYIK_SACAK`) denendi: dişlerin
  üstünde koyu kırık üçgenler okundu → KULLANILMADI. Alt dişler koyulaştı (× 0,42: köşede beyaz şerit okunuyordu).
- Ek 3 (genlik): Fatih `cene_a` 0,962 → 0,75 (−%22; `olcu.json cene_a_g33e` eski değer). Dişler görünür kalır (poz karesi).
- Ek 2 (biçim) ve 4 (zamanlama): köşe çenesi profili ve vizem zarfı bu turda değişmedi (köşeler kose_o/kose_e
  artışıyla; 0,67 sn karesi dolgu33e'nin 0,67–0,72 E parçası, çizelge sınırından 1 ms önce: ONDEN/birlikte söyleme).
- Renk değişiklikleri bütün kadroya `sakal33f_yeniden.py` ile (aynı kademe → geometri ve YUZTASMA aynı).
