# HIZ 44 ölçü

Makine: 4 çekirdekli bulut (Xeon), Godot 4.4.1 resmî sürüm, `--headless --fixed-fps 60`. 16 kişi, 8 ayrı model, kamera 5 m (hepsi yakın: `_seyrek` 1), bot ve denetim kapalı.
Araçlar: `tests/_hiz44/hiz.tscn` (süre, profil penceresi, poz dökümü), `profil.py` (Godot'un betik profilcisi, editörsüz), `tablo.py` (parçalara toplar), `kiyas.py` (iki dökümü kemik kemik karşılaştırır).

## Taban (3a561406), profilcisiz gerçek süre
"kare": karenin bütün betiği (process_frame'den son `_process`'e). "aktarım": `GDeri._tum`.

| senaryo | kare ortanca (ms) | aktarım ortanca (ms) | kişi başı (ms) | p95 | en kötü |
|---|---:|---:|---:|---:|---:|
| dur | 11.111 | 7.513 | 0.6944 | 14.888 | 24.051 |
| yuru | 12.627 | 8.300 | 0.7892 | 16.500 | 18.523 |
| kos | 20.932 | 13.582 | 1.3082 | 31.026 | 33.503 |
| konus | 14.684 | 10.316 | 0.9178 | 16.458 | 22.401 |
| yurukon | 12.361 | 8.082 | 0.7726 | 15.933 | 16.632 |
| esya | 13.382 | 9.201 | 0.8364 | 16.694 | 21.162 |
| oku | 10.846 | 7.576 | 0.6779 | 12.819 | 14.136 |
| tasi | 12.316 | 8.621 | 0.7697 | 15.355 | 20.689 |

Aynı anda iki koşu alındı: mutlak sayı %10 oynar; önce/sonra kıyasları aynı düzende yinelenir. Görevdeki gerçek makine ölçüsü (i9-11900K): kişi başı ~0,9 ms.

## Taban, parça parça (profilci; işlevin KENDİ süresi, motor çağrıları içinde)
| parça (kendi süresi, µs/kişi/kare) | dur | yürü | koş | konuş | eşya | otur | iş |
|---|---:|---:|---:|---:|---:|---:|---:|
| ayak kilidi / yere basma (g_ayak, _ayak34*) | 166 | 205 | 178 | 145 | 160 | 22 | 88 |
| sarkık kol (_kol_sark3, _sark_*, _bilek, _goz) | 96 | 133 | 144 | 139 | 69 | 13 | 14 |
| kol salınımı, göğüs (_kol_salla, _gogus) | 10 | 41 | 38 | 10 | 14 | 10 | 10 |
| kavrama, eşya, parmak | 17 | 16 | 27 | 69 | 91 | 47 | 53 |
| aktarım, IK, burulma (_son_ic, _ik) | 91 | 83 | 84 | 157 | 152 | 139 | 147 |
| animasyon okuma ve seçimi (_isle, _animasyon) | 60 | 64 | 62 | 48 | 49 | 11 | 28 |
| yüz (g_deri_yuz*, lip_sync) | 33 | 23 | 32 | 33 | 33 | 32 | 31 |
| yen ve kumaş | 0 | 0 | 0 | 1 | 0 | 0 | 2 |
| rig.gd (bebek pozu, jest) | 35 | 30 | 29 | 59 | 39 | 30 | 29 |
| ayak.gd (bebek ayağı) | 20 | 38 | 38 | 19 | 25 | 4 | 12 |
| person.gd (karar, yol verme) | 27 | 46 | 43 | 27 | 30 | 23 | 23 |
| öbür g_deri | 4 | 4 | 7 | 9 | 11 | 6 | 13 |
| öbür (unclip, stage, ...) | 6 | 13 | 16 | 6 | 6 | 2 | 5 |
| **toplam** | **564** | **695** | **699** | **721** | **681** | **338** | **455** |

Okuma:
- **Süre düz yayılmış.** Kare başına ~100 ayrı işlev; en pahalısı (`_kol_sark3`) toplamın %6-9'u, ilk on işlev toplamın yarısından az. Üç beş sıcak döngüyü taşımak 4 kat vermez: bedel, betik sanal makinesinin adım başına yükü.
- İlk üç: ayak kilidi (%21-30), sarkık kol (%10-20), aktarım/IK/burulma (%12-22). Animasyon okuma dördüncü; içinde `AnimationPlayer.advance` (motor) var.
- Kişinin kendi kararı (person.gd), bebeğin pozu (rig.gd) ve bebeğin ayağı (ayak.gd) birlikte ~%15; yüz %5.

## Belirlenimcilik
Aynı senaryonun iki koşusu (karma: dur, yürü, koş, dön, konuş, eşya, otur, taşı; 8 kişi, 1100 kare) **bit bit aynı** (1100/1100 kare). Eşdeğerlik kapısı bu yüzden "sınırın içinde" değil "aynı bit" olarak uygulanabilir.
