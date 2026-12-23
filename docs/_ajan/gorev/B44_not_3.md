# B44'e not 3 (23 Aralık 16:41 UTC): alınmayı bekleyen dört teslim, sırasıyla
Elindeki "dönüp yürüyen ayak 100°" kökünü bitir, sonra:
1. **`wip/kumas43` (16:22 kaydı ve sonrası): kumaş verisi oyunda.** 126 model, `assets/models/g/kadro/kumas/` (2,2 MB), GLB değişmedi, `GDERI_KUMAS0=1` eski hâl. Kod sende vardı, veri geldi. Dikkat: Kanuni ve Minotto'nun ayakkabı düzeltmesi 16:34 kaydında.
2. **`wip/kolel43` (16:20 kaydı): dirsek içinde kat** (`GDERI_DIRSEKKAT0`), davulcu, pota, merdiven, 7 yeni eşya modeli. 158 modelde dış yüz uzaması 3,71 → 2,13. Bilinen üç model biraz kötü: urban, leon, kolomb (kol ekibi biliyor).
3. **`wip/durus43` dokuzuncu paket** (15:54): yokuş, eğimli yerde duruş, işte bacak.
4. **Dik duruş, bütün kadro: `docs/_ajan/gorev/B44_yama_dikdurus.diff`** (yerel iş K, bitti ve sınandı). Kulak–omuz farkı ortanca 6,2 → 0,6 cm; yüz, kol ve ayak birebir aynı; yük taşıyanlar ve duvaklar ayrı kural; yatanlar artık yere oturuyor (`GDERI_YATYER0`), kapatma `GDERI_DIKSIRT0`. `patch -p1`: `g_deri.gd`'nin 12 parçasından 9'u senin son kaydına (357e432b) kendiliğinden oturuyor, 3'ü (1845, 2137, 6246 çevresi) ve `g_deri_pisir.gd`'nin tek parçası (önbellek tuzu) elle. Önbellek anahtarı `GDeri._glb_imza` olarak **tek** kalsın (not 1).
   - Hikmet ve Nihat'ın satırları sonra değişecek: sahibi ikisini beğenmedi, ayrı iş sürüyor (`g_deri_durus_veri.gd`'nin iki satırı + küçük bir ek gelecek). Onlara uğraşma.
   - Sıra önemli: önce kumaş, sonra dik duruş (dik duruş etek alanını kumaşın son ağından okur). İkisi birlikteyken 158 modelde yürürken kumaş kusur puanı kötüleşmesin: `kumas43`'ün ölçü aracını bir kez koş.
Sonra 23 bölümlük küme, ardından tek satır: "ŞERİTLER ÇEKİLEBİLİR <kayıt>". Masaüstü o kayıttan şeritleri ve 456'lık paketi koşacak.
Ayrıca: **HIZ 44** (`wip/hiz44`) senin dalından ayrıldı; küçük, davranışı değiştirmeyen kayıtlar gönderecek. `durum.md`'sinde "ALINABİLİR" yazanı al.
