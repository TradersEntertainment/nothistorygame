extends RefCounted
## ÜRETİLDİ: tools/agiz35/yama.py (sekil.py DURUM, ayar.json). Elle düzenleme; aracı koşun.
## G35 ağız yaması: şekil sırası = karışım şekli (blend shape) sırası; cene: tam çene açısının payı; ic / dis: ağız içi ve
## diş aydınlığı (gölgelendirici). ACI: model başına tam çene açısı (rad).
const SIRA := ["M", "F", "A", "E", "I", "O", "U", "S", "SH", "T", "GUL", "UZ", "DUD"]
const CENE := [0.000, 0.130, 1.000, 0.620, 0.320, 0.660, 0.340, 0.100, 0.120, 0.200, 0.000, 0.000, 0.000]
const IC := [0.600, 0.600, 1.000, 1.000, 1.000, 0.950, 0.860, 1.000, 1.000, 1.000, 1.000, 1.000, 1.000]
const DIS := [1.000, 0.950, 1.000, 1.000, 0.920, 0.800, 0.720, 0.880, 0.860, 0.860, 1.000, 1.000, 1.000]
const ACI := {"hikmet": 0.2220, "nihat2": 0.2700, "fatih": 0.3600, "tolga2": 0.3600, "theodoros": 0.3300, "imparator": 0.4200, "giustiniani2": 0.4000}
const CENE_M := {"hikmet": {}, "nihat2": {}, "fatih": {}, "tolga2": {"I": 0.380}, "theodoros": {}, "imparator": {}, "giustiniani2": {}}
