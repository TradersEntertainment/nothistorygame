# G30d model isteği

## Öküz kuyruğu (okuz.glb): kemik zinciri
- **Neden:** DÜZELTME 16, yatan öküzün kuyruğunun kökten uca kıvrılmasını istiyor: ilk ve son parça arası ≥ 35°, uç yerde.
  Öküz modelinde kuyruk TEK adsız kemik (`bone_30`; `tests/_hayvan30d/kuyruk_dene` çıktısı `KUYRUKKEMIK ["bone_30"]`). Tek
  katı kemikte bükülme yapılamaz: yalnız kökün açısı ayarlanabildi (püskül yerden ≈ 1,4 cm, zemin altı 0; açı 0°).
- **İstenen:** okuz.glb'nin kuyruğunda kökten püsküle en az 4 kemiklik zincir (Tripo yeniden iskeletleme ya da elle),
  ağırlıklar zincir boyunca yumuşak geçişli; dokular ve öteki kemikler aynı.
- **Kod hazır:** `HayvanModel._yat_poz` `kuyruk_egri` (kökten uca artan bükülme) zincir gelince yalnız sayı vererek açılır.
