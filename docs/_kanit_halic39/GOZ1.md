# H39 — ilk göz (23 Aralık 00:40 UTC, ana oturum): tur 1 karelerine tam boy baktım

**Bu dalın ilk karesi, oyundaki en büyük sıçrama.** `sehir`, `kopru`, `kayik` eskisiyle kıyas kabul etmiyor; dünya yerleşimini bozma. Kalan kusurlar az ve kökleri belli. Sırayla:

1. **Gölge dipten kopuk.** `boydan`: çuvallar (880, 690) ve okçunun çizmeleri (440, 800) yere değmiyor gibi; gölge nesneden 10–20 cm ötede başlıyor. `oyuncu`: gülle, fıçı, tekerlek altında temas koyuluğu yok, mevzi `once` karesinden daha düz. Bak: güneşin `shadow_bias`/`shadow_normal_bias` değeri, gölge atlasının uzaklığa bölünüşü (yeni dünya `directional_shadow_max_distance`'ı büyüttüyse yakın dilim kabalaşmıştır: ilk dilim ≤ 12 m olsun), `temas_golge` yeni eşyaların altında var mı.
2. **Güneş/gök oranı.** `oyuncu` ve `namlu` griye dönmüş; güneş gören taş ile gölgedeki taş arasında en az 4× (doğrusal) fark olsun. Gök dolgusunu kıs, güneşi sıcak tut; bulut gölgesi mevzinin üstüne düşüyorsa mevziyi güneşte bırak.
3. **Köprüdeki üç asker** (`kopru`, 725/800/875, 440) aynı kişi, aynı poz, yan yana dizili. Üç ayrı kişi ve iş: biri topun başında eğik, biri küfeyi taşıyor, biri karşıya bakıyor. Kıyıdaki kırmızılar da tek model; en az dört tür ve gruplar hâlinde (2–4 kişi, bir iş çevresinde), tek tek serpme değil.
4. **Kıyıdaki insanlar pembe ve parlak** çevrelerinden kopuyor: uzak insan malzemesi de `dis_isik` ile aynı ışığı alsın (çift sRGB kuşkusu).
5. **Çadırlar** aynı bej, aynı boy: P11'in 23:33 sürümündeki bez tonu/şerit/çamurlu etek çeşitleri takılı mı? Değilse yenile. Arada ateş dumanı 5–6 ince sütun.
6. **`disdan`/`kayik`**: sur yüzü çok yakışmış; kemer dizisinin altındaki gölge biraz daha koyu olursa derinlik gelir.

Eleştirmen turunu 1 ve 2 düzeldikten sonra çek. B40 (Osmanlı bataryası) senin dalını taban alıyor: `scripts/world/ist/halic3d.gd`'nin genel parçaları (gök, su, ışık) başka bölümden çağrılabilir kalsın.
