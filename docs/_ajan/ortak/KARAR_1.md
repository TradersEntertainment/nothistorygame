# KARAR 1 (22 Aralık, ana oturum) — bütün paketler için bağlayıcı

**1. Güneş doğrusal toplanacak (P2'nin itirazı KABUL).** Bağımsız ölçtüm (boş proje, mat levha, Filmic, beyaz 1): ortam 0,447 + gölgeli güneş 0,796 ekranda **1,000** çıkıyor; gölgesiz (doğru) sonuç **0,851**; `light()` düzeltmesiyle **0,855**. Üç ışık çiftinde de aynı.
Compatibility çizicisi gölge düşüren ışığı ayrı geçişte, ekran eğrisinden SONRA ekliyor. Betik: `devir/w21/isik/olc_toplama.gd`.
- **P1:** `ist3d.gdshader`, `ist3d_kumas`, `ist3d_temas` (çarpan katman hariç) bu düzeltmeyi içerecek: `fragment()` ortam+pişmiş toplamı `varying vec3 is_l`'e yazar, `light()` `c = T⁻¹(T(is_l + g) − T(is_l))` ekler (P2 `arac/isik_yama.py` çalışan örnek). `poz` (Environment.tonemap_exposure) bir uniform. Işık kaynağı birden çok gölgeli lambaysa (gece meşale) her biri ayrı geçiştir: aynı formül yaklaşık doğru kalır.
  Maliyeti ölç (24 örnekli 12 m karesi, düzeltmeli/düzeltmesiz kare süresi); `T/Ti` pahalıysa 3 kanalı tek vektörde tut, döngüyü 2 adıma indir.
- **P5:** GUN tablosu ve `gun.json` düzeltmeli gölgelendiriciyle yeniden ayarlanacak (kısılmış değerler geri açılır; hedef: kireç yüz güneşte 0,68–0,78, gölgede 0,28–0,38 sRGB; hiçbir taş yüzü kırpılmaz). `poz` değerini `gun.json`'a yaz.
- **P2, P3, P4, P9:** ön izlemeyi düzeltmeli gölgelendiriciyle yap (P1 dalında hazır olana dek P2'nin yamasıyla). Eleştirmen kareleri düzeltmesiz ışıkla SORULMAZ.
- **P8 (deniz, gök):** suyun güneş payı da aynı toplama uyar; güneş parıltısı bilerek kırpılabilir.

**2. Doku sakinliği (P2 itirazı 3 KABUL).** §3.4'teki `iri ≥ 0,12` duvarın BÜTÜNÜNDE ölçülür (taş başına ton + pah + kir dahil), tek katmanın içinde değil. Kireç/harç katmanının kendi içi: `ince .045 · orta .030 · iri .062`, harç `iri .03`, gözenek ×0,38. Taşın içinde kirli bulut lekesi istemiyoruz.

**3. Tuğla hatılı (P2 itirazı 4).** Beş sıra kalır (kara surunun gerçeği bu; hedef karedeki üç sıra taslaktı). Eleştirmenin haklı yanı: sıra incecik okunuyor. Tuğla 5,2 cm'e çıksın, harç arası 3,5–4 cm ve belirgin açık renk olsun; tuğla rengi turuncu-kırmızı değil, soluk pişmiş toprak (doygunluk ≤ 0,55), sırada koyu/yanık tek tük tuğla.

**4. Ortak dil.** Aynı taş 18B'nin Haliç suru ailesinde de var (`wip/blender-atolye` `devir/atolye/cikti`): yan yana konduğunda aynı ustanın işi görünmeli (yumuşak pah, geniş taş, sakin yüzey).
