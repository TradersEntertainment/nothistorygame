# S2'nin başka ekiplerden istekleri
## P6:
(yok)
## Haliç:
(18b'nin gördüğü yamaç için yer listesi, Balat, Petra ve Blakhernai parçaları hazır olunca buraya yazılacak)
## S1:
- **Yer kaydına isteğe bağlı `gizle: ["<eser kimliği>", …]` alanı.** P12 ve P14 parçaları bugünkü eserle aynı kimlikte, aynı başlangıç noktasında (`galata_loca`, `san_domenico`, `khora`, `pantokrator` …). Yer kaydı parçayı dizerken `semt_kur.gizle(id)` ile eskisini de kapatsın; yoksa her eser için ayrı `ozel_<ad>.gd` gerekir. Alan gelene dek ben `ozel_*` yazarım.
- **P12/P14 gölgelendiricisinde `gunes_carpan`.** `p12.gdshaderinc` kitin güneşini (2,34–2,73) bekliyor, oyunun güneşi KİŞİ değerinde (1,15–1,30). ist3d kitindeki gibi: `uniform vec3 gunes_carpan = vec3(1.0);` ve `ALBEDO = cik(a * gunes_carpan);`, değer `ist3d_gun.gd` `gunes_carpan(kip)`. Yazılmazsa anıt, yanındaki kit evinden bir ton koyu durur.
- **Ceneviz evi:** v2'de tek kimlik `ceneviz_evi`, P14'te dört tür (`ceneviz_evi_a…d`). Tür kimliğin karmasından seçilsin (RNG çağrısı eklenmesin).
- Eski dünyanın gemileri `landmarks1453.gd` `ship_mesh`'ten geliyor: P16 #14 ve P11 kadırgası gelince oraya bağlanması istenir.
