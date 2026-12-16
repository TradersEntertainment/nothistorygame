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
