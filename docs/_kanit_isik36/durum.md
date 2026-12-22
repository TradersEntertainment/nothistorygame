# G36 durum: SÜRÜYOR

| Saat (UTC) | Ne bitti | Puan | Hâlâ kötü / sıradaki |
|---|---|---|---|
| 17:00 | **Kök kendi koşumla doğrulandı** (`olc_toplama.gd`): ortam 0,447, gölgeli güneş 0,796 → ekranda 1,000; doğrusu 0,851; düzeltmeyle 0,855. Motorun sahne gölgelendiricisi (ikilinin içindeki metin) okundu: ek geçiş `specular` ve `diffuse`'u 0'dan başlatıyor. | – | – |
| 17:05 | **Geçiş ayrımı kanıtlandı** (`olc_gecis.gd`): `fragment()` `RADIANCE`'a küçük pozitif değer yazarsa `light()` içinde `SPECULAR_LIGHT.x > 0` yalnız taban geçişinde doğru. Güneş, omni, spot: gölgesizken hepsi tabanda (0,796 / 0,690 / 0,612; ek 0,000), gölgeliyken hepsi ek geçişte. | – | – |
| 17:06 | **Dosyalara dokunmadan çeviri yolu** (`olc_rid.gd`): `RenderingServer.material_set_shader` ile malzeme nesnesi aynı kalır, sonradan yapılan `albedo_color` değişikliği çalışır; özellik değişirse motora döner. | – | – |
| 17:20 | Tek merkez `scripts/level/isik.gd` + `scripts/shaders/isik.gdshaderinc`. Küre sınaması (`olc_kureler.gd`): bizim gölgeli = bizim gölgesiz (fark ≤ 0,004), geri dönüş = motor (birebir). | – | Oyunda dene; ten/kumaş, örtme, denge |

## Notlar ve kararlar
- **10a'da açık hava yok.** Bölümün iki yeri arşiv ve otağ içi; ikisinde de gölgeli güneş yok (yalnız gölgesiz lambalar, tabanda doğrusal). Pilot Nihat bu yüzden iki yerde çekilir: 10a (oyuncunun gördüğü iç ışık) ve güneşli bir bölümde (kökün göründüğü yer).
- `GDERI_ISIK0=1`: hiçbir malzeme bağlanmaz, yayınlanmış görünüş (çizgi film ışığı) birebir. Kanıt karelerinde "önce", aynı karede çalışırken geri dönerek alınır; ayrıca ayrı koşuyla sağlaması yapılır.
