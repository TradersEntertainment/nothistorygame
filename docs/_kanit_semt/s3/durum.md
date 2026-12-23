# S3 · durum (Marmara, batı tepeleri, dış kıyılar, ufuk)

Biçim: UTC saat · ne bitti · A/B puanı · hâlâ kötü olan. Ölçülmeyen "ölçülmedi" diye yazılır.

## Kararlar
- **Işık (kareler):** `Ist3dGun.ortama(kip)` + gündüzde KARAR 7 güneşi (−46, 130 · 2,46). Pusu v2'nin kendi `_pus`'u yazar; gölge menzili uzak bakış için 400 m.
- **Kit gelene dek:** kurucular (`ozel_*.gd`) S1'in `semt_kit.gd` imzalarına (ag, dugum, ek, var_mi) göre yazılır; parçaları benim makinemde geçici bir yükleyici okur (depoda yok). Kanca dosyalarına dokunulmadı.
- **Kendi ağlarımız** `assets/ist3d/s3/` altında durur (`assets/ist3d/ortak/**` S1'in).

## Günlük
- 16:27 · Kurulum: Godot 4.4.1, bpy, `mstrbought` p1 p4 p9–p12 p14 salt okunur. KANCA-1A yok (`wip/semt-omurga` 16:07'de açıldı). P15, P16, P17'de parça yok. Kare aracı (`arac/kare.gd`, `kos.sh`) ve göz kamerası arayan araç (`arac/kamera_sec.gd`) yazıldı, daha koşulmadı.
- 16:54 · Köyler (sekiz yer, ortak kurucu), 16 profil satırı, 32 semtin kameraları gönderildi. Tam şehirde 16 kare çekildi, gözle bakıldı, puanlanmadı.
- 17:05 · `KANCA-1A HAZIR` geldi; `wip/semt-omurga` e6e92f24e (1a + 1b) birleştirildi (45f10678a). İlk deneme "unrelated histories" dedi: neden sığ klondu, dal bir kayıt derinleştirilince ortak ata (2c4e03b) bulundu, zorlama kullanılmadı. Tek çakışma `profil_s3.gd` boş şablonuydu, benim satırlarım kaldı.
- 17:05 · Taban ölçüsü `once.txt`'de. Hâlâ kötü: köylerin yıkık kilisesi tam şehirde beyaz çıkıyor (gölgelendiricisi `birlik` ekiyle bozuluyor, işaret kondu, yeni kare yok); kuzguncuk 16, khalkedon 15, ortaköy 14, beylerbeyi 13 çizim (sınır 12); P4 evleri kite girmeden köyler oyunda kurulmaz.
