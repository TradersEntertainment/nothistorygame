# BÜRO 2 · EK 2 (22 Aralık 18:25 UTC, ana oturumdan) — ÖNEMLİ KÖK: "yastık gibi" düz yüzler

**Ölçüldü:** ortak çantanın pahlı kutuları (`kit.py` `ekle(... use_smooth)`) düz yüzün köşe normallerini pahla ortalıyordu. Alan ağırlıklı köşe–yüz sapması: büro eşyası 35°, büro odası ~25°, yatak odası 23°,
kaldırım 47°. Düz parke tahtası dışbükey ayna gibi davranıyor: her tahtada ayrı pencere lekesi, "kabarık parke", yumuşak kutu görünüşü bundan. Kabartma dokusu telafi etmiyor (ilişki −0,2…−0,5).

**Çözüm (kanıt: `docs/_kanit_buro2/girdi/ek2_yatak_once.jpg` → `ek2_yatak_sonra.jpg`, aynı kamera):**
1. `docs/_ajan/blender/agirlikli_bl.py` → `uygula(o)`: alan × açı ağırlıklı köşe normali, 50°'den keskin kenar sert. `pisir2.py` artık UV açılımından sonra, **pişirmeden önce** çağırır ve sapmayı basar
   (`NORMAL <grup> sapma a -> b derece`). Sınandı: tahta 28,9 → 2,5; küp 54,7 → 0; küre 0,90 → 0,90. Blender'ın hazır `WEIGHTED_NORMAL` değiştiricisini KULLANMA: bpy 5.3.1'de sapmayı büyütüyor (30,6 → 44,3).
2. `docs/_ajan/blender/agirlikli_normal.py <gir.glb> <çık.glb>`: pişmiş GLB'yi yerinde düzeltir. Bu daldaki dört mekânın 50 GLB'si böyle düzeltildi. **Pişmiş ışık (`_is0..2`) hâlâ eski normalle:** büroyu yeniden
   pişirirken ışığı da yeni normalle pişir; ışık içindeki "yastık" da gider.
3. `mekan_model.gd`: ayna payı ayrı ve sakin normalle okunur (tahta dalgası pencereyi parçalamıyor, mat boya kumlanmıyor).

**Kabul ölçütün:** her yeni grupta `sapma` ≤ 5° (kumaş, küre, torna hariç); günlük satırını `durum.md`'ye yaz.
Ek 1'deki 2. madde (beyaz kıymıklar) büyük ölçüde bu kökten; önce bunu al, sonra yeniden bak.
