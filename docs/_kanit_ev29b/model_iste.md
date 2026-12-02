# G29b "model iste" (dosyaya eklenerek büyür; her eklemede gönderilir)

Biçim: ad · ölçü · tarif · temsilci · neden. Oturtma kuralı ev3 ile aynı (taban ortası, zemin y≈0, cephe +z, ölçek 1).

## Faz 0 — ByzCity meydan evleri (hub: 6, 10h, 12b, 13, 23, 24; KARARLARIM 4)

Kaynak: `scripts/level/byz_city.gd:762` `_house(pos, length=5.5, depth=5.0, height, front, idx)`, `_build_street` (`:898`) `heights = [6.2, 7.0, 6.6, 7.4]`, cadde boyunca iki sıra × 4 ev.
Çarpışma: zemin kat kutusu 5,5 (cephe) × 3,0 × 5,0; üst kat kutusu cumbalı (+0,7 sokağa) 5,5 × (H−3,0) × 5,7; kiremit prizma H → H+1,8 (sırt cephe+cumba ortasında). Saçak çıkıntısı 0,5 (görüntü).
Neden: ev3'te 5,5 m cepheli sınıf yok; en yakın ev3 sınıfı `5.0|5.8|…`/`6.0|5.8|…` üst kat bandı 2,8 m — 7,0/7,4 m evlerde üst bant 4,0/4,4 m (eğme %20 sınırını aşar: +%43/+%57). 6,2 ve 6,6 m evler sınırda (+%7/+%21). Hub'da ya hep ya hiç: dört yükseklik de gerekli.

| ad | ölçü (cephe × derinlik × saçak; sırt) | tarif | temsilci |
|---|---|---|---|
| byz_ev_62 | 5,5 × 5,0 (+0,7 cumba) × 6,2; sırt 8,0 | taş zemin kat (kesme taş, iki tuğla bant), sıvalı cumbalı üst kat (ahşap payandalı, 2 kemerli kepenkli pencere), saçaklı oluklu kiremit beşik, mahya cepheye paralel; sokak kapısı zeminde ortada | `byz_city.gd` idx 0 (sol sıra, z=10) |
| byz_ev_66 | 5,5 × 5,0 (+0,7) × 6,6; sırt 8,4 | aynı dil, sıva rengi farklı (gül kurusu) | idx 2 |
| byz_ev_70 | 5,5 × 5,0 (+0,7) × 7,0; sırt 8,8 | aynı dil, üst kat 4,0 m (iki pencere sırası değil, yüksek tek kat) | idx 1 |
| byz_ev_74 | 5,5 × 5,0 (+0,7) × 7,4; sırt 9,2 | aynı dil, üst kat 4,4 m, cumbada üç pencere | idx 3 |

Kare: `ev_kare` temsilci karesi hub sahnesinde alınamadı (ev_kare yalnız v2 dünyası kurar); ölçü yukarıdaki kod satırlarından. Faz B'de pakete gelirse aynı eğme koduyla bağlanır.
