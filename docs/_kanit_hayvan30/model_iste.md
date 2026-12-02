# G30 — Model isteği (sonraki üretime; kredi şu an yok)

Biçim: ad · ölçü · tarif · neden. Bu türler istek karşılanana dek prosedürelde (canli_kit) kalır.

| Ad | Ölçü | Tarif | Neden |
|---|---|---|---|
| `kedi` (yeniden iskelet) | cidago 0,26 m (Galata kedisi), 16. bölüm kedisi 0,34 m; boy 0,45 m | iskeletli kedi: yürüyüş + oturma animasyonu (iki ayrı klip), ayak tabanı y = 0, baş +Z | KARAR 2: mevcut `kedi.glb` iskeletsiz ve oturan pozda, y'de ortalı (ayak 0'da değil); yürüyen kedi yapılamaz |
| `tavuk` (yeniden iskelet) | boy 0,35 m | iskeletli tavuk: kanat kemikli (çırpma), boyun kemiği (gagalama), yürüyüş klibi; ayak y = 0 | KARAR 2: `Chicken` hikâye karakteri (`flapping`, `peck()`), kanat ayrı pivotta çırpar; iskeletsiz modelle yapılamaz |
