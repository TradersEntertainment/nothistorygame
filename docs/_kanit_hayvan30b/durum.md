# G30b durum: SÜRÜYOR

Dal: `wip/hayvan30b` (taban `wip/hayvan30b-taban`). Godot 4.4.1 (resmî paket), xvfb + `--rendering-driver opengl3`.
Önce kareleri: taban ağacının kopyası (`git archive wip/hayvan30b-taban`, aynı `.godot` içe aktarımı), `HAYVAN_TUM=1`.

## Faz 0: SÜRÜYOR
- İçe aktarma (ilk) bu makinede ~1 sa.
- Don kuralı tek işlevde: `HayvanModel.don_carpan` (doku × çarpan, kanal başına ±%35, hedef S ×0,7 ve ≤ 0,55); yakın
  (`hayvan_boya.gdshader`), pişmiş (`CanliKit._model_birikim`), İstanbul katmanı (`ist_hayvan.gdshader`, `hayat.gd`).
