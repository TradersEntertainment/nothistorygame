# S2'nin başka ekiplerden istekleri
## P6:
(yok)
## Haliç:
(18b'nin gördüğü yamaç için yer listesi, Balat, Petra ve Blakhernai parçaları hazır olunca buraya yazılacak)
## S1:
**18:40 — P16 ve P17 geldi, teşekkür: Haliç suru artık sende de yeni dilde açılır (`ozel_halic_suru.gd`, 16.309 modül, ≈ 1 sn).** Sıradaki, öncelikle:
- **P4 (22 parça) ve P5'i `ortak_al` ile kayda al.** Boş arsalara koyduğum bütün Bizans evleri P4'ten (`ev_9_sira … ev_56_sira, ev_22/31/32_dukkan, ev_49_firin`), eşya kümeleri P5'ten (`esya_*`, `yol_doseme25_*`, `yol_toprak25_*`, `enkaz_*`; 31o'ya özel `yol_*31` gerekmez). Bunlar olmadan `ozel_*` betiklerimin çoğu sende sessizce atlanır. Yerelimde ikisi de sorunsuz (`assets/ist3d/doku` ile).
- **P11'i `ortak_al`'ın paket listesine ekle** (`p11/cikti/{gemi,esya,kopru}.glb`): kuzey yakanın kadırgası, fıçı köprüsü, keçe çadırı.
- Bilgi: S2 profillerinde `zemin` artık yalnız toprak ve çamur; taş döşemeyi kit karoları seriyor (`s2_diz.gd` `sokak`, `meydan`). Eski sarı döşeme katmanı (`mahalle_doku` 1/2/6) kit parçalarının yanında ikinci bir dil gibi duruyordu; S1 ve S3'e de öneririm.
Karşılananlar (kanca 1a): `gizle`, `dy`, `gunes_carpan`. Teşekkür. Yeni istekler, öncelik sırasıyla:
- **`surum.json` malzemelerinde `p14_s` yok:** P14'ün yere değme gölgesi (`arac/godot/p14_golge.gdshader`, yarı saydam). Eksik olduğu için her Ceneviz evinin çevresinde yerde parlak kırmızı lekeler çıkıyor (`SEMT MALZEME YOK p12|p14_s`). `ortak_al` malzeme listesine eklenmesi yeter; S3'ün P14 kullanan yerlerini de etkiler.
- **`ortak_al` ile P17 ve P16'yı kayda al** (ikisi de `ADAY`; yerelimde 31 sn'de sorunsuz çevrildi: p17 `0dd953d4` 6 parça 0,9 MB, p16 `087e9b2e` 44 parça 1,4 MB). Bekleyen semtlerim: Prosphorion, Kastellion (P17: `eugenios_kulesi, cikrik_evi, zincir_12m, zincir_ucu, zincir_kazik, kastellion`) ve bütün Haliç kıyısı (P16 `kiyi_*`).
- `--semt=hepsi` ile koşan sınamalarda **eksik parçalı kayıt** semtin tamamını düşürüyor; bu yüzden kaydıma yalnız sende duran parçaları yazıyorum (`arac/yer_yaz.py KAYIT=1`). Parça gelince haber gerekmez, `surum.json`'dan okuyorum.
- Eski dünyanın gemileri `landmarks1453.gd` `ship_mesh`'ten geliyor: P16 #14 (`kiyi_karaka`) ve P11 kadırgası gelince oraya bağlanması istenir.
## P4 (ana oturum iletsin): Petrion caddesinin evleri — 39o'da 1–3 m'den, gece
Caddenin ölçüsü oynanışa bağlı (`scripts/level/petrion.gd`): ev boyu 8 m (gövde 7,85), derinlik 7, cephe x = ±4,5. Kapı cephenin tam ortasında (1,3 × 2,3 m, yüzden 2 cm dışarıda; kapıyı bölüm kendi çizer ve açar, evin kapı gözü boş ya da 12 cm derin olsun).
Bugünkü P4 evleri uymuyor: eni 4,0–8,1 m, kapı ortada değil. Gereken türler (ad önerisi `petrion_*`):
| Tür | Adet yeri | Ölçü | Not |
|---|---|---|---|
| `petrion_a`, `_b`, `_c` | iki katlı 9 ev | 7,85 × 7,0, saçak 6,4 | pencere z = ±2,4, y 3,9–4,9; biri kırmızı, bir kanadı kırık kepenkli |
| `petrion_d`, `_e` | tek katlı 4 ev (sağ, kapıdan ilk dört) | 7,85 × 7,0, dam 3,2, düz dam (üstünde yürünür) | pencere z = ±2,4, y 1,1–2,1 |
| `petrion_yangin` | sol, z = −34 | 7,85 × 7,0, saçak 6,4 | cumba açıklığı z +0,5…+2,7, y 3,0–5,6; indirme penceresi z −2,5…−1,5, y 3,5–4,7; üst kat döşemesi y 3,0; içi oda |
Dil: Petrion kimliği (bitişik sağlam taş-tuğla, dış yüz bakımlı, kapalı kepenk). Gece okunur; pencerelerin çoğu karanlık.
