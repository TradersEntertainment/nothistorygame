# G30 — Model isteği (sonraki üretime; kredi şu an yok)

Biçim: ad · ölçü · tarif · neden. Bu türler istek karşılanana dek prosedürelde (canli_kit) kalır.

| Ad | Ölçü | Tarif | Neden |
|---|---|---|---|
| `kedi` (yeniden iskelet) | cidago 0,26 m (Galata kedisi), 16. bölüm kedisi 0,34 m; boy 0,45 m | iskeletli kedi: yürüyüş + oturma animasyonu (iki ayrı klip), ayak tabanı y = 0, baş +Z | KARAR 2: mevcut `kedi.glb` iskeletsiz ve oturan pozda, y'de ortalı (ayak 0'da değil); yürüyen kedi yapılamaz |
| `tavuk` (yeniden iskelet) | boy 0,35 m | iskeletli tavuk: kanat kemikli (çırpma), boyun kemiği (gagalama), yürüyüş klibi; ayak y = 0 | KARAR 2: `Chicken` hikâye karakteri (`flapping`, `peck()`), kanat ayrı pivotta çırpar; iskeletsiz modelle yapılamaz |
| `esek` (yeniden iskelet) | cidago 1,08 m, heybeli (mevcut doku) | aynı model, dört bacak zinciri (sağ arka bacak iskelette yok) + yürüyüş | iskelette 3 bacak: eksik bacak yürürken kayıyor (adımda 6 cm; ölçüt 3) |
| `keci` (yeniden iskelet) | cidago 0,72 m, kara kıl keçisi (mevcut doku) | aynı model, dört bacak + boyun/kuyruk zinciri ayrı; yürüyüş ve kaçış (sekme) | bacak zincirleri karışık (bir "bacak" boyun, biri kuyruk): yürüyüşte gövde yumağa dönüyor |
| `kopek` (yeniden iskelet) | cidago 0,56 m | aynı model, dört bacak zinciri doğru; yürüyüş | bacak zincirleri karışık: yürüyüşte gövde bükülüyor |
| `deve` (yeniden iskelet) | cidago 1,78 m | aynı model; yürüyüş (oyunda şimdilik yalnız durağan) | bacak zincirleri karışık (biri kuyruk); yürüyüş adımda 50 cm kayıyor |
| `at_araba` | cidago 1,55 m | koşum takımlı (boyunduruk/hamut, kayış) araba atı, iskelet + yürüyüş | DÜZ. 16: araba atı yok (at_yuk heybeli yük atı; oyunda kullanılmıyor) |
