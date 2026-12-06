# G30b durum: SÜRÜYOR

Dal: `wip/hayvan30b` (taban `wip/hayvan30b-taban`). Godot 4.4.1 (resmî paket), xvfb + `--rendering-driver opengl3`.
Önce kareleri: taban ağacının kopyası (`git archive wip/hayvan30b-taban`, aynı `.godot` içe aktarımı), `HAYVAN_TUM=1`.

## Faz 0: SÜRÜYOR
- İçe aktarma (ilk) bu makinede ~1 sa.
- Don kuralı tek işlevde: `HayvanModel.don_carpan` (doku × çarpan, kanal başına ±%35, hedef S ×0,7 ve ≤ 0,55); yakın
  (`hayvan_boya.gdshader`), pişmiş (`CanliKit._model_birikim`), İstanbul katmanı (`ist_hayvan.gdshader`, `hayat.gd`).
- Boyunduruk GLB ölçümü (`tests/_hayvan30b/yoke_probe.gd`): kiriş z ±0,5, kayış ortası ±0,329 (dış 0,225..0,449), kayış
  dibi −0,146, kirişin kayış üstündeki alt yüzü 0,13 (ortada 0,08), zincir |z| < 0,06 ve y < 0,06 (dibi −0,30). G30'un
  sabitleri (alt 0,19, dip −0,31) modelin kutusundan: kiriş boynun içine, kayışlar zincirin dibine ölçekleniyordu.
