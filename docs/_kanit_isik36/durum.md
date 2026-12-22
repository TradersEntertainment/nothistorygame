# G36 durum: SÜRÜYOR

| Saat (UTC) | Ne bitti | Puan | Hâlâ kötü / sıradaki |
|---|---|---|---|
| 17:00 | **Kök kendi koşumla doğrulandı** (`olc_toplama.gd`): ortam 0,447, gölgeli güneş 0,796 → ekranda 1,000; doğrusu 0,851; düzeltmeyle 0,855. Motorun sahne gölgelendiricisi (ikilinin içindeki metin) okundu: ek geçiş `specular` ve `diffuse`'u 0'dan başlatıyor. | – | – |
| 17:05 | **Geçiş ayrımı kanıtlandı** (`olc_gecis.gd`): `fragment()` `RADIANCE`'a küçük pozitif değer yazarsa `light()` içinde `SPECULAR_LIGHT.x > 0` yalnız taban geçişinde doğru. Güneş, omni, spot: gölgesizken hepsi tabanda (0,796 / 0,690 / 0,612; ek 0,000), gölgeliyken hepsi ek geçişte. | – | – |
| 17:06 | **Dosyalara dokunmadan çeviri yolu** (`olc_rid.gd`): `RenderingServer.material_set_shader` ile malzeme nesnesi aynı kalır, sonradan yapılan `albedo_color` değişikliği çalışır; özellik değişirse motora döner. | – | – |
| 17:20 | Tek merkez `scripts/level/isik.gd` + `scripts/shaders/isik.gdshaderinc`. Küre sınaması (`olc_kureler.gd`): bizim gölgeli = bizim gölgesiz (fark ≤ 0,004), geri dönüş = motor (birebir). | – | Oyunda dene; ten/kumaş, örtme, denge |
| 17:25 | Ek 1 ve 6. madde (glow + ayar açıkken yalnız sRGB'de toplama) kendi koşumla doğrulandı (`olc_son.gd` tablosu birebir). | – | – |
| 17:55 | **Oyunda ilk çiftler** (aynı an, aynı kamera): 10a Nihat + Fatih, 43o ordugâh, 3 terzi. Kendi gölgesi (`kisi_ao.gd`, model başına ≈ 0,3 sn iş parçacığında), ayak altı temas gölgesi (`temas_golge.gd`, tek çizim), güneş/ortam dengesi. Ölçü kartı 43o: güneşte açık taş 0,76–0,79, gölgede 0,28–0,33; güneşte ten rengi kart 0,68–0,71 (en parlak kanal 0,88). | – | Gece dolgusu fazla (kişi kendi kendine parlıyor), devetüyü ceket ten sayılıyor |
| 18:15 | Taş ve toprak pasa/tuğlaya dönüyordu (18b, 13): renksiz yüzey yansıması + gündüz renk ayarı (`_renk_ayari`), kişiye bastığı yerin rengi (`is_zem`), suya ayrı kural, döşemenin ayrıntı katmanı da çevrildi. `parse_check` PASS scripts=408. | – | Başarım, testler, eleştirmen |
| 18:30 | **Kör tur 1** (iki eleştirmen, dört çift, yeni/eski): 10a Nihat 6,5-6 / 6-6,5; yakın 7-6,5 / 6,5-7; 43o 7-7 / 6-5; Fatih yakın 7,5-7,5 / 5-5. Kök ve düzeltme: (1) 10a'da ayak altında hiç gölge yoktu: zemin kutusunun ağı gizli olduğundan `floor_hit` boş dönüyordu → tabanı tam o yüzeyde duran ayak için yedek ışın; lambalı yerde gövdenin yöne düşen yumuşak gölgesi. (2) Oda tek kehribar ton → lamba rengi %35 beyaza çekilir, renksiz yüzey payı içeride düşük (raf içi derin). (3) Gündüz gölgede kalan otağ/çadır/kürk koyu → düşey yüzlerin ortam payı, yaprak geçirgenliği, kumaş kenarı. | 6–7,5 | Taze eleştirmenle tur 2 |

## Notlar ve kararlar
- **10a'da açık hava yok.** Bölümün iki yeri arşiv ve otağ içi; ikisinde de gölgeli güneş yok (yalnız gölgesiz lambalar, tabanda doğrusal). Pilot Nihat bu yüzden iki yerde çekilir: 10a (oyuncunun gördüğü iç ışık) ve güneşli bir bölümde (kökün göründüğü yer).
- `GDERI_ISIK0=1`: hiçbir malzeme bağlanmaz, yayınlanmış görünüş (çizgi film ışığı) birebir. Kanıt karelerinde "önce", aynı karede çalışırken geri dönerek alınır; ayrıca ayrı koşuyla sağlaması yapılır.
- 108 modelin içe aktarılması ilk turda eksik kalmıştı; oyun bu yüzden 43o'yu eski bebeklerle çiziyordu (adlı kişilerden biri eksikse bütün sahne eski kalır). Tamamlandı; kareler modelli.
- Gölge haritası payı (`PAY`, `PAY_N`) büyütüldü: doğru toplamada zeminde kumaş dokusu gibi ince tarama görünür olmuştu (eskide de vardı, yanan güneş örtüyordu).
- Güneşin rengi yarı yarıya beyaza çekilir (`gunes_ak`): renkler sRGB'de üst üste binip solan toplamaya göre seçilmişti, doğrusal çarpımda toprak turuncu oluyordu.
- **Nihat oyunda hiçbir yerde bedeniyle güneşte durmuyor** (26'da yalnız sesi duyuluyor, 43o'da hayalet, 12/15/27'de içeride). Güneş altındaki pilot kişi bu yüzden 43o'daki Fatih; Nihat 10a'nın iç ışığında çekilir.
- **Çekim aracı tuzağı**: oyun duraklatılınca `GDeri._tum` sürüyor; yürüyen kişinin kökü durduğu hâlde kalçası yürüyor, uzun çekimde gövde metrelerce kayıp havada parçalanmış görünüyordu (13'te görüldü). Işıkla ilgisi yok; `kare.gd` çekim boyunca pozu dondurur. Oyunun duraklatma menüsü uzun açık kalırsa aynı kayma orada da olabilir (bu dalın işi değil, not).
- Duvara düşen kişi gölgesi eklenmedi: görünmez sınır duvarı ile ağı gizli gerçek duvar ayırt edilemiyor, gölge havada kalabilirdi.
