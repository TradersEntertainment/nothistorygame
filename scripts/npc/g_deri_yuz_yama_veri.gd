extends RefCounted
## ÜRETİLDİ: tools/agiz35/yama.py (sekil.py DURUM, ayar.json). Elle düzenleme; aracı koşun.
## G35 ağız yaması: şekil sırası = karışım şekli (blend shape) sırası; cene: tam çene açısının payı; ic / dis: ağız içi ve
## diş aydınlığı (gölgelendirici). ACI: model başına tam çene açısı (rad).
const SIRA := ["M", "F", "A", "E", "I", "O", "U", "S", "SH", "T", "GUL", "UZ"]
const CENE := [0.000, 0.130, 1.000, 0.620, 0.340, 0.660, 0.340, 0.100, 0.120, 0.280, 0.000, 0.000]
const IC := [0.600, 0.600, 1.000, 1.000, 1.000, 0.800, 0.660, 1.000, 1.000, 1.000, 1.000, 1.000]
const DIS := [1.000, 0.950, 1.000, 1.000, 0.950, 0.720, 0.500, 1.000, 0.900, 1.000, 1.000, 1.000]
const ACI := {"hikmet": 0.1682}
const CENE_M := {"hikmet": {}}
