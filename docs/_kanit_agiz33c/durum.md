# G33c durum: SÜRÜYOR

Dal `wip/agiz33c` (taban `wip/agiz33b` edfabb7f). Görev: konuşan ağız 3. tur — ağız GEOMETRİSİ (dudak kalınlığı, köşe,
diş yayı, dudak halkası).

## Faz 0: TAMAM

- G33b kanıtları okundu (rapor, durum, kare/sonra, inceleme, test). Önce şeritleri = G33b sonu: `kare/once/` (G33b
  `kare/sonra/` kopyası; aynı kırpım).
- **Kaynak bulgusu:** sığ klonda yüzsüz kaynak yok; olcu.json "kaynak" kayıtlarındaki eski sürümler (ör. Fatih "disk" →
  0.99.135) bugünkü modelden FARKLI ve G31'den sonra gövdeye/ele yapılan düzeltmeleri içermiyor. Bu yüzden yüzsüz kaynak
  bütün 156 modelde şimdiki yüzlü GLB'den `tools/yuz/yuzsuz.py` ile geri kuruluyor. yuzsuz.py'de iki hata düzeltildi:
  (1) `[:tri0]` G31'in dudak yolunu bölerken tri0'dan SONRA eklediği deri üçgenlerini de atıyordu (kaynakta kesik
  boyunca delik); artık yalnız ek alanlar (perde/diş/kapak/rulo/dil) atılır. (2) kaynaştırma anahtarında normal vardı;
  G31 alt dudak kopyalarının normali ters çevrildiği için kaynamıyordu (kesik kaynakta kalıyordu).
- **G31 normal hatası (yeni bulgu):** yuz.py yaz_glb ek köşelerin x>0 normalini çeviriyordu; alt dudak kopyaları (deri)
  de ek köşe sayıldığı için alt dudak kenarının normali GERİYE dönüyordu (G33b'nin "turuncu dudak iç yüzü" bulgusunun bir
  kökü). G33c'de yalnız etiketli ek köşeler çevrilir.
- **Ölçü araçları:** `tools/agiz/onizleme.py` (oyun pozlarıyla Python yakın kare: köşe normali aradeğerli ışık, cull
  kapalı gibi arka yüz normali; vizem şeridi; KÖŞE ÖLÇÜSÜ: r/W uç eğrilik yarıçapı / ağız genişliği, uç açısı, köşe
  çevresinde (0,15 W) gri/beyaz/turuncu/diş pikseli), `tools/agiz/kesik_olc.py` (kesik ↔ boyalı dudak: dokudan önden
  ışınla sütun profili; kırmızı alanın ortasına uzaklık / kalınlık, koyu çizgiye uzaklık).
- Önce ölçüleri (G33b GLB'leri, önemli 20 + 3 figüran): `test/kose_once.txt`, `test/kesik_once.txt`.
  Boyalı dudak kırmızısı Tripo dokularının çoğunda deriden ayırt edilemiyor (23 modelin 6'sında bulundu); bulunanlarda
  G33b kesiği kırmızının ortasından 0,11–0,56 kalınlık sapmış (lutfi 0,56, saniye 0,41, halil2 0,34, notaras 0,31).
  Köşe: nihat2 uç açısı 30–35°, köşe çevresinde yabancı renk 33/187 px; halil2 228/210, urban 274/220, huseyin 171/175,
  tolga_kaftan 161/252, saniye 127/113 (diş bandı uçları ve gri iç deri).
- **YUZTEST kısıtı:** `tests/_yuz31/yuz_denetim.gd` (dokunulamaz) üçgen eki ≤ 160 ve IFADE = 9 ister. Göz kapağı
  geometrisi (≈ 100 üçgen) oyunda hiç görünmüyor (`g_deri_yuz.gd KIRPMA=false`, 0.99.138'den beri); ağız bütçesi için
  G33c'de kurulmuyor (`YUZ_KAPAK=1` geri kurar). Dudak halkası pozları (F, m/b/p) IFADE dışında sürülür.
