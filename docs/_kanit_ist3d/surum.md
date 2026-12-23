# Oyundaki parçaların sürümü (tek liste, P6 tutar)
| Ekip | Depo dalı | Kayıt | Oyunda ne |
|---|---|---|---|
| P1 | `wip/ist3d-p1` | 55592ab0 | üç gölgelendirici (gölge ekleri gövdede), `ist_ince`, `ist_makro`, palet |
| P2 | `wip/ist3d-p2` | 42d2f0c8 | sur, kule, kemer çevresi, sur dibi (`_dip`), kuşatma yarası (`_yara`) |
| P3 | `wip/ist3d-p3` | c313d0d8 | kapı (kapandı, işleri P6'da) |
| P4 | `wip/ist3d-p4` | 3adf4b03 **kaynağı** (paket değil) | eğri evler. P4'ün kendi üreticisi (`arac/paketle.py`) P6'nın ortamında çalıştırıldı, uzak sayfa P1 55592ab0 katmanlarıyla `sayfa_pisir.py`'den; çıktı depoda yok. **P4 kendi paketini çıkarınca onunla değişir** |
| P5 | `wip/ist3d-p5` | 25f5bf8b | döşeme, eşya, duman tablosu; yığınlardaki 18 cm'den iri taş P6'nın (`moloz.yenile`) |
| P5 ışık | aynı | fc2d2165 | yalnız `gun.json` (IŞIK KİLİTLENDİ, 23 Ara): `gunduz_duman` sekme 0,56/0,48/0,37, akşam satırı |
| P8 | `wip/ist3d-p8` | ca89e851 | gökyüzü (kilitli) |
| P9 | `wip/ist3d-p9` | 7de47f35 | kapının dışındaki dut ve iki servi (`varis.py` çevirir) |
| P11 | `wip/ist3d-p11` | c3434d53 | kapının dışındaki beş çadır (`varis.py` çevirir) |

Oyuna alma: `tools/ist3d/golgelendirici.py` (yalnız `YAMA`, `UZAK`, `ISCI` ekleri), `doku.py`, `bolge.py`, `cevir.gd`.
