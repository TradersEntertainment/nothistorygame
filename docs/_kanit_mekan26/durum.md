# G26 durum: SÜRÜYOR

Dal `wip/mekan26`, taban `wip/ist2-birlesik` = 023dfbc4.

## Faz 0: TAMAM
- Ölçüm turu: 154 model (sur, ordugah, ordugah_ornek, ortu, otag_ici, buro, edirne, arsiv, lagim, istanbul2026 ve DÜZELTME 2'deki 19 seri model), `tests/_mekan26/olc.tscn`; tablo `olcum.md`, paftalar `kare/olcum/`.
- Altyapı: `GModel` kabuk seçeneği (`kabuk`: dış hat + gölge, çarpışmasız, `no_walk`), `koy()` (bayrak + `var_mi` denetimli), `coklu()` (MultiMesh, hücreli, pişmiş ağa LOD), `pismis_ag()`, `birlik()`; `gmodel_kat` metası → GorselDil kategorisi; `World1453.bake` G-model istisnası (kök kopyalanır, pişmez).
- GorselDil kararı (KARAR 8) kareyle sınandı: v2 dışı dış mekânda yalnız modele uygulanınca çadırlar çevreden koyu kalıyor (`kare/birlik/`); varsayılan v2'de otomatik, v2 dışında `gd` ile elle.
