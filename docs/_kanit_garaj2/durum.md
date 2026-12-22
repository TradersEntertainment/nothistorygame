# GARAJ2 — durum

| UTC | Ne bitti | Eleştirmen (iki puan) | Hâlâ kötü |
|---|---|---|---|
| 22.12 18:55 | Blender 5.3.1 + Godot 4.4.1 kuruldu; küçük proje (`docs/_ajan/blender/garaj/kucuk/`) bugünkü altı kareyi verdi (`0_dogrulama/`). Geometri eleştirmenin gördüğüyle aynı; benim karelerim ~%25 daha parlak (deneme projesinde EXR sıkıştırmasız, teslimde BPTC) — farkın sebebi sınanıyor. Bugünkü yük: oyuncu 137 çizim / 1,38 M üçgen, sağ 610 / 2,35 M, kapı 525 / 2,25 M. | — (girdi: 5,6) | hepsi |
| 22.12 19:15 | Parlaklık farkının sebebi bulundu: floresan `garage.gd`'de titriyor (enerji 1,3 ↔ 0,35); eleştirmenin kareleri sönük ana denk gelmiş. BPTC ile sıkıştırmasız EXR aynı (48,3 dB). Yeni ışık iki hâlde de çalışmalı, kareler iki hâlde alınacak. Basılı yüzeyler (`baski.py`: patent, levha, takvim, on not, çerçeve içi, 40 etiket; TR + EN) hazır. | — | model daha yeni |
