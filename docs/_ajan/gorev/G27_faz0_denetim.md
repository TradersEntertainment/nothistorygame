# G27 Faz 0 görsel denetimi (1 Aralık 16:50; Fable 51 kare + benim bakışım)

Kareler: `wip/aa27` 845664475, `docs/_kanit_aa27/kare/faz0/`.

## Karar
- **Boy ve en: büyük ölçüde giderildi.**
  - Model tepesi bebek tepesinde; yeniçeri, mızrakçı ve Cenevizli bebekle aynı kütlede.
  - Nihat ve yeşil giysili Galata soyluları hâlâ ince görünüyor (bebek gövdesi çok geniş).
- **Kavrama: kısmen.**
  - Parmaklar kabzaya sarılıyor; muhafız kalkanından parmak çıkması düzeldi.
  - Ama eşya yönü bozuldu: dur/yürü/koş'ta meşale yüze giriyor, kılıç göbeğe yatıyor, sipahinin el kalkanı yok.

## Düzeltilecekler (öncelik sırasıyla)
1. **YÜKSEK — meşale** (`kavrama_sarikli_mesale_dur/yuru/kos`):
   - Kusur: meşale gövdenin önünden çapraz geçiyor, başı yüze/omza giriyor. Öncesinde dikti, yani kötüleşme.
   - Düzeltme: dik ya da öne-dışa eğik tutulsun, baş gövdeden ≥ 25 cm uzakta. Dövüş pozu doğru, onu örnek al.
2. **YÜKSEK — sipahi el kalkanı** (`kavrama_sipahi_kalkan_dur/yuru/kos`):
   - Kusur: sol eldeki kalkan kayboldu, el boş; dövüşte görünüyor.
   - Düzeltme: sırtta kalkan varken bile el kalkanı dövüş dışında da elde olmalı. Bilerek gizlendiyse bu karar da yanlış: asker kalkanı elinde taşır.
3. **ORTA — kılıç yönü** (yeniçeri, muhafız, sipahi; dur/yürü/koş):
   - Kusur: namlu karnın önüne yatık, ucu gövdede, yeniçeride kaftana giriyor.
   - Düzeltme: namlu 30–40° öne-aşağı ya da dışa; uç gövdeden uzak.
4. **ORTA — mızrakçı kolu** (`kavrama_mizrakci_*`, `olcek_mizrakci_capraz`, `olcek_galata_capraz`):
   - Kusur: dirsek yana-yukarı ("tavuk kanadı"), boştaki kol yana havada.
   - Düzeltme: el hedefi kalça–göğüs arası, dirsek gövdeye yakın, boştaki kol aşağıda.
5. **ORTA — saf aralığı** (`olcek_yeniceri_*`):
   - Kusur: genişleyen gövdelerde komşu askerlerin elleri iç içe.
   - Düzeltme: dizilim aralığı ×1,15. Oyun içi saflarda (Crowd, PoseCrew, Squad) aynı denetim.
6. **ORTA — ince siviller** (Nihat, Galata soyluları):
   - Kusur: hâlâ çok ince.
   - Düzeltme: sivil erkekte yatay çarpanı 1,25 ile dene; kare önce/sonra.
7. **ORTA — kalkan kavrama kanıtı** (sipahi, Ceneviz):
   - Kusur: yakın planlar kılıç elini gösteriyor.
   - Düzeltme: kalkan eli de ayrıca çekilsin.
8. **DÜŞÜK:**
   - Ceneviz kılıç kabzası okluğa giriyor (5–8 cm dışa).
   - Sarıklı meşalede bilek 90° kırık.
   - Okçu dövüşte parmaklar düz.
   - Mızrak dibi yerden yukarıda.
   - Demirci çekici başa değiyor.
   - Oturan imparatorun kucağında kara leke.
   - Diz çöken yeniçerinin baldırı gömülü.
   - Kalabalıkta yay turuncu ve küçük.
   - Azap kareleri hâlâ bebek (azap2 artık pakette).

## Sahibine gösterilebilecek kareler
`olcek_yeniceri_goz3m`, `olcek_mizrakci_goz3m` (kol düzelince), `kavrama_muhafiz_kalkan_dur`, `kavrama_yeniceri_kilic_dovus`.
