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
## P4 (ana oturum iletsin): Petrion caddesinin evleri — 39o'da 1–3 m'den, gece
Caddenin ölçüsü oynanışa bağlı (`scripts/level/petrion.gd`): ev boyu 8 m (gövde 7,85), derinlik 7, cephe x = ±4,5. Kapı cephenin tam ortasında (1,3 × 2,3 m, yüzden 2 cm dışarıda; kapıyı bölüm kendi çizer ve açar, evin kapı gözü boş ya da 12 cm derin olsun).
Bugünkü P4 evleri uymuyor: eni 4,0–8,1 m, kapı ortada değil. Gereken türler (ad önerisi `petrion_*`):
| Tür | Adet yeri | Ölçü | Not |
|---|---|---|---|
| `petrion_a`, `_b`, `_c` | iki katlı 9 ev | 7,85 × 7,0, saçak 6,4 | pencere z = ±2,4, y 3,9–4,9; biri kırmızı, bir kanadı kırık kepenkli |
| `petrion_d`, `_e` | tek katlı 4 ev (sağ, kapıdan ilk dört) | 7,85 × 7,0, dam 3,2, düz dam (üstünde yürünür) | pencere z = ±2,4, y 1,1–2,1 |
| `petrion_yangin` | sol, z = −34 | 7,85 × 7,0, saçak 6,4 | cumba açıklığı z +0,5…+2,7, y 3,0–5,6; indirme penceresi z −2,5…−1,5, y 3,5–4,7; üst kat döşemesi y 3,0; içi oda |
Dil: Petrion kimliği (bitişik sağlam taş-tuğla, dış yüz bakımlı, kapalı kepenk). Gece okunur; pencerelerin çoğu karanlık.
## S1: yer kaydına isteğe bağlı `dy` (metre)
v2'de kaydın kotu `IstGeo.h(merkez)` olur; yokuşta ev kapısı yola, temeli toprağa otursun diye merkeze göre fark gerekir (P14 evlerinin temeli 0,6 m). `dy` yoksa 0. Kot ya da farkı `yer_s2*.gd` üreteci (`arac/arsa.py`) ızgaradan hesaplar: hiçbir köşe havada kalmaz, hiçbir kapı gömülmez.
