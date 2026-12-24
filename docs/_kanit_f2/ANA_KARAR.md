# F2 açılış kararları (ana oturum, 23 Aralık 17:20 UTC): görev yazısı ya da F_ORTAK ile çelişirse bu geçerli
**Neden şimdi:** oyunun sahibi az önce 23. bölümün ilk karesini yolladı (`docs/_kanit_f2/girdi/sahip_23.jpg`) ve yazdı: "çevre çok kötü burada ya, bunları gördün mü, buralara gelmedin herhalde daha". Haklı. **İlk işin bu kare.**

1. **Dalın `wip/f2-bizans44`**, temeli `wip/birlesik44` (en yeni karakterler, ışık). `wip/f2-bizans` eski, kullanma. "Önce" kareni bu tabandan çek.
2. **İş bölümü (yeni).** `byz_city.gd _build_palace` ve önünde duran her şey **bütünüyle senindir**: cephe, sütunlar, taht, sancaklar, kürsüler, mangala masası, avlunun o parçasının döşemesi, 10h ile 23'ün kendi eşyası (halı, şamdan, bayrak). Kançılarya, zindan, konsey ve 10a arşivi de sende. S1 (`wip/semt-omurga`) meydanı, caddeyi, evleri (`_house`, `_build_street`, `_build_fill`, `_build_ground`) ve uzak eşi yapar; saray cephesini artık o koymayacak, haberi var.
3. **Cephe parçaları hazır geliyor:** P15 (`mstrbought` `wip/ist3d-p15`, `devir/ist3d/p15/`) bugün saray takımının ilk hâlini yaptı: 2,5 m cephe modülleri, `saray_sutun30_a/b`, avlu dilimi, `saray_govde25`, dilekçe kürsüsü, kâtip masası, kandil. Tekfur'un onaylı dili `wip/ist3d-p12`'de. **Aynı parçayı ikinci kez yapma**; P15'in parçası bu karede kötü duruyorsa `durum.md`'ye `P15'E: …` satırı yaz, ben iletirim. Parça gönderilene dek yerleştirme betiğini ve kendi parçalarını (taht, sancak, halı, masa) yap.
4. **Sahibinin karesinde gözümle gördüklerim** (soldan sağa; hepsi ilk turda bitsin):
   - Cephe: dev kırmızı-beyaz baklava, duvar kâğıdı gibi düz; üstte ölçeği üç kat büyük tuğla; pencereler duvara yapışık siyah kutu + küre. İstenen: 4–5 sıra tuğla + 3–4 sıra taş, desen yalnız kemer aralarında ve küçük, pencereler 25–40 cm derin, saçak kirpi tuğla, eskime ve onarım.
   - Sütunlar: beyaz düz boru, kaidesiz, patlamış. Damarlı mermer, kaide, başlık, dibinde gölge ve kir.
   - Sancak: duvara yapışık düz mor kutu, üstünde altın **boru** haç. Askısı, kıvrımı, sırma işlemesi olan ağır ipek.
   - Osmanlı elçisinin arkasındaki **kahverengi kutu** (mangala masası): KUTU YASAĞI. Oyma ahşap masa, tabure.
   - Halı: tek renk kırmızı levha, iki sarı şerit. Dokuma desen, kalınlık, saçak, ayak izi, hafif buruşma.
   - Şamdanlar düz silindir; taht düz mor kutu.
   - Işık: gök düz mavi, sahne eşit aydınlık. Sütunların gölgesi avluya ve cepheye düşsün, revak altı serin, halı ve İmparator ışıkta (KARAR 7 güneşi; Haliç göğü `wip/halic39` `assets/models/g/halic/gok/`).
   - **Oyuncunun burnunun dibinde duran kadın:** `hayat_yakin` yürüyeni törenin ortasına, konuşan Theodoros'la oyuncunun arasına girmiş; "E · Konuş: Kadın" yazısı da Nihat'ın repliğinin üstünde. 10h ile 23'te tören alanı yürüyenlere kapalı olsun (yer ayır, doğanı dışarıda doğur); replik sürerken yabancıyla konuşma ipucu çıkmasın. Aynı hatayı öteki tören ve saray sahnelerinde de ara (6b, 7b, 13, 24, 12b).
   - Pelerinli muhafızın miğferinin tepesinde siyah, kırık tel halka duruyor (`girdi/sahip_23_yakin.jpg` sol üst): karakter kusuru, B44'e ben ilettim; sen dokunma.
5. **Sıra:** huzur avlusu ve 23'ün karesi → 10h (aynı yer, gece ve heyetin bayrağı) → kançılarya → zindan ve konsey → arşiv.
6. **Kanıt kareleri:** görev yazısındaki sekiz kare + **0 numara: sahibin karesi** (23, `D23_N_01` anı, aynı duruş ve bakış, arayüz kapalı). 0 numara iki eleştirmenden de 8 almadan öbür yerlere geçme.
7. **Puanı okuma:** `docs/_kanit_f2/girdi/KARAR_10.md` ve beş ölçü karesi `girdi/capa/` (c1 8,5 · c2 8 · c3 8 · c4 7 · c5 3); her eleştirmene adsız ve karışık. Geçen kare dondurulur. İki turda ilerlemeyen kusur bırakılır.
8. **Ekran kartı var:** bir pişirmen burada bir saati aşacaksa `durum.md`'ye `PİŞİRME İSTEĞİ: <betik> <parametre> <girdi yolu>` yaz ve beklemeden sıradaki işe geç (masaüstünde RTX 3090).
9. `docs/.gdignore` duruyor, silme. Aynı anda tek ekranlı Godot. `byz_city.gd`'yi S1 ve B44 de değiştiriyor: içine yalnız kanca satırı koy, yeni kod `scripts/world/ist/bizans_ic_kit.gd`'de.
10. Durum: `docs/_kanit_f2/durum.md`. Notlarım `docs/_kanit_f2/GOZ_*.md` olarak gelir; her adımdan önce dalını çek. İlk görünen adımı (cephe ve sütun yerinde) erken gönder.
