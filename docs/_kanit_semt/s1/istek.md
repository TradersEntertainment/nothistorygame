# S1'in başka ekiplerden istediği (dosya:satır · istenen · neden)

P6:
- `assets/ist3d/doku/*` (ist_renk, ist_nrk, ist_ince, ist_isci, ist_makro, ist_palet, uzak_renk, uzak_nrk): dalda yok, `ist3d.gd` `malzeme()` onları yükler. P4, P5, P15 ve P16'nın `.i3d` parçaları (ev, sokak eşyası, köy) o doku olmadan çizilemez. Aynı nedenle temiz çekilen dalda `IST3DCARP` ve `IST3DYUZ` "kit kurulmadı" diye düşer.
- P6: `scripts/chapter42b.gd` 97 (`yard.rotation.y = PI`) altına tek satır: `preload("res://scripts/world/ist/semt/ozel_surici42b.gd").meydan(self, yard)`. Bayrak kapalıyken hiçbir şey kurmaz; satır yoksa 42b semt görünüşü almaz.
