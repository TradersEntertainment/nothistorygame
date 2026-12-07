# G30b durum: BİTTİ

Dal: `wip/hayvan30b` (taban `wip/hayvan30b-taban`). Godot 4.4.1 (resmî paket), xvfb + `--rendering-driver opengl3`.
Önce kareleri: taban ağacının kopyası (`git archive wip/hayvan30b-taban`, aynı `.godot` içe aktarımı), `HAYVAN_TUM=1`.

## Faz 0: TAMAM
- İçe aktarma (ilk) bu makinede ~1 sa.
- Don kuralı tek işlevde: `HayvanModel.don_carpan` (doku × çarpan, kanal başına ±%35, hedef S ×0,7 ve ≤ 0,55); yakın
  (`hayvan_boya.gdshader`), pişmiş (`CanliKit._model_birikim`), İstanbul katmanı (`ist_hayvan.gdshader`, `hayat.gd`).
- Boyunduruk GLB ölçümü (`tests/_hayvan30b/yoke_probe.gd`): kiriş z ±0,5, kayış ortası ±0,329 (dış 0,225..0,449), kayış
  dibi −0,146, kirişin kayış üstündeki alt yüzü 0,13 (ortada 0,08), zincir |z| < 0,06 ve y < 0,06 (dibi −0,30). G30'un
  sabitleri (alt 0,19, dip −0,31) modelin kutusundan: kiriş boynun içine, kayışlar zincirin dibine ölçekleniyordu.
- Önce kareleri (taban): `kare/studyo/once_*`, `kare/bolum/{2,28o,35o}_once_*` — bulgular yeniden üretildi (2: başlar
  göğe, kara zincir; 28o: kutu boyunduruk yedekte değil model, ama G30 sabitleriyle kiriş boynun içinde; 35o: hörgüçte
  kiriş, 12 cm halka; yatan öküz −49,7 cm gömük; don düz turuncu/krem).
- Don kuralı öküzde (stüdyo `boya` ve 35o kareleri): `olcum_boya.txt`.

## Faz A: TAMAM
- Boyunduruk parçalı model (kiriş/kayış ayrı ölçek, GLB zinciri atılır, boynun en ince yeri, boyun kemiğini izler, baş
  ±15°), her yerde: kızak (2), 28o takımlar ve uzak sürü (köşe renkli), 35o konvoy; yedeklerde boru boyunduruk;
  Dressing'deki yerdeki boyunduruk yuvarlak. Zincir 5 cm halka, sarkık. 35o Şahi model (namlu + iki yatak).
- Ayrıntı kitaplığında öküz/koyun/at canli_kit.

## Faz B: TAMAM
- Yatış tablosu (öküz, koyun), karın çizgisi, kuyruk; deve çökmesi pişmiş ağda. Koyunda yün. `GIT_138`: öküz, deve, koyun.

## Faz C: TAMAM
- Testler (rapor §3): sözleşme altılısı birebir; hayvanlı bölümler 66/66 ×2 ve HAYVAN=0 66/66; tam paket 4 parça
  459 PASS / 0 FAIL; ZFIGHT 0.
- Rapor: `rapor.md`.
