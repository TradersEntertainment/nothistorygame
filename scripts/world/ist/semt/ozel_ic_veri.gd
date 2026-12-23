extends RefCounted
const DUNYA := "yok"
## İç semtlerin yer örtüsü (okuyan: ozel_ic.gd → ozel_koy.gd _zemin). Ölçü v2 dünya metresi: x, z.
## "alan": [x0, x1, z1], "v0": z0, "ad": köşe aralığı. "yer" fırçaları ozel_koy.gd _zemin'dekilerle aynıdır:
##   ["zemin", x, z, rx, rz, renk] · ["tarla", x0, z0, x1, z1, yön°, sıra aralığı, toprak, yeşilin gücü] · ["yol", en, renk, [x, z], …]
const KARA := "54442f"
const IC := {
	# dolmuş liman: dümdüz kara toprak, dikdörtgen tarhlar, aralarında ark
	"langa": {"alan": [-864, -736, 238], "v0": 150, "ad": 2.0, "yer": [
		["zemin", -824, 192, 42, 40, "6a573c"], ["zemin", -766, 192, 30, 30, "6a573c"],
		["tarla", -843, 162, -806, 208, 0, 1.3, KARA, 0.22], ["tarla", -862, 172, -846, 196, 0, 1.3, KARA, 0.35],
		["tarla", -779, 175, -738, 200, 0, 1.3, KARA, 0.22], ["tarla", -773, 201, -756, 213, 0, 1.6, "6f5b3d", 0.75]]},      # tarh, ark: P16 parçası (yer_s3)
	# çıplak sırt: açık renk sürülmüş toprak, aşağı inen omca sıraları
	"xerolophos": {"alan": [-1226, -1136, 264], "v0": 204, "ad": 2.0, "yer": [
		["zemin", -1184, 236, 40, 27, "b59d74"],
		["tarla", -1190, 238, -1170, 260, 4, 2.0, "a88f66", 0.85], ["tarla", -1220, 214, -1205, 234, -8, 2.0, "ab936b", 0.85],
		["tarla", -1213, 250, -1194, 262, 8, 2.0, "a88f66", 0.8]]},
	# denize inen bağ yamacı, üstünde seyrek çayır
	"psamathia": {"alan": [-1412, -1316, 314], "v0": 218, "ad": 2.0, "yer": [
		["zemin", -1392, 233, 19, 15, "7f8350"], ["zemin", -1350, 284, 32, 28, "a88f66"],
		["tarla", -1370, 286, -1340, 306, 86, 2.0, "9f8760", 0.85], ["tarla", -1340, 262, -1322, 284, 80, 2.0, "9f8760", 0.85]]},
	# servi altı çayırı ve patika
	"kyparission": {"alan": [-1244, -1092, -46], "v0": -188, "ad": 3.0, "yer": [
		["zemin", -1186, -136, 24, 22, "78804a"], ["zemin", -1228, -136, 15, 14, "808650"], ["zemin", -1142, -98, 12, 10, "78804a"],
		["zemin", -1168, -168, 24, 12, "808650"], ["zemin", -1116, -98, 11, 16, "78804a"], ["zemin", -1172, -72, 16, 14, "808650"],
		["yol", 1.6, "a08c68", [-1204, -150], [-1186, -138], [-1170, -126]]]},
	# çukurdaki dere yatağı: ıslak kara toprak
	"aksaray": {"alan": [-934, -794, 112], "v0": -34, "ad": 3.0, "yer": [
		["zemin", -868, 16, 24, 26, "594b3a"], ["zemin", -884, 64, 24, 20, "5d4f3d"], ["zemin", -846, 74, 22, 18, "594b3a"], ["zemin", -826, 20, 18, 26, "63543f"]]},
	# boyacı önü: ıslak taş, akan boya
	"vlanga": {"alan": [-566, -530, 154], "v0": 118, "ad": 0.75, "yer": [
		["zemin", -549, 136, 9, 7, "5c5145"], ["zemin", -552.5, 134, 1.7, 1.2, "3f5672"], ["zemin", -548.5, 137.5, 1.5, 1.1, "7a3a2e"], ["zemin", -545, 133.2, 1.3, 1.0, "9a7c34"],
		["yol", 0.45, "4c5c70", [-552.5, 134], [-548, 140], [-541, 146]], ["yol", 0.4, "74453a", [-548.5, 137.5], [-544, 143], [-539, 147]]]},
	# tersane önü: talaş, zift izi
	"kontoskalion": {"alan": [-396, -318, 226], "v0": 158, "ad": 1.5, "yer": [
		["zemin", -350, 176, 13, 9, "b0946a"], ["zemin", -366, 184, 7, 9, "a88d64"], ["zemin", -358, 213, 32, 9, "62543f"], ["zemin", -356, 184, 2.6, 2.0, "322c27"], ["zemin", -343, 179, 2.0, 2.4, "3a332c"]]},
	# yarı dolmuş havuzun çamuru
	"hormisdas": {"alan": [-236, -118, 268], "v0": 214, "ad": 2.0, "yer": [
		["zemin", -208, 244, 24, 20, "6b5d47"], ["zemin", -176, 256, 24, 10, "74664e"], ["zemin", -136, 256, 16, 9, "74664e"]]},
	"altin_kapi": {"alan": [-1714, -1622, 604], "v0": 540, "ad": 2.0, "yer": [
		["zemin", -1672, 562, 36, 24, "72603f"],
		["tarla", -1702, 548, -1684, 566, 0, 1.4, KARA, 0.9], ["tarla", -1680, 552, -1662, 570, 90, 1.4, "5d4c34", 0.9], ["tarla", -1658, 548, -1640, 562, 0, 1.4, KARA, 0.9]]},
	# manastır bahçesi: doğu yamacında sıra sıra tarh
	"studios": {"alan": [-1580, -1484, 506], "v0": 426, "ad": 2.0, "yer": [
		["zemin", -1510, 462, 22, 26, "7f6c49"],
		["tarla", -1522, 446, -1506, 462, 0, 1.4, "5f4d35", 0.9], ["tarla", -1512, 466, -1496, 484, 90, 1.4, "5f4d35", 0.9], ["tarla", -1564, 472, -1550, 490, 0, 1.4, "5f4d35", 0.9]]},
	# servi korusunun altı: ıslak çayır, ayazmanın çevresi çamur
	"pege": {"alan": [-1906, -1844, 172], "v0": 98, "ad": 2.0, "yer": [
		["zemin", -1874, 132, 24, 30, "737f49"], ["zemin", -1860, 140, 8, 9, "5c4c38"], ["yol", 1.6, "a08c68", [-1846, 146], [-1860, 140], [-1868, 134]], ["yol", 1.6, "a08c68", [-1866, 136], [-1882, 142], [-1902, 140]]]},
	# yokuştaki han avlusu: çiğnenmiş açık toprak
	"mese_gb": {"alan": [-1404, -1330, 344], "v0": 276, "ad": 2.0, "yer": [
		["zemin", -1364, 312, 15, 13, "9c8662"], ["zemin", -1388, 302, 11, 12, "7f7d4e"], ["zemin", -1350, 292, 10, 10, "7f7d4e"],
		["yol", 2.2, "a08c68", [-1394, 330], [-1372, 316], [-1352, 324], [-1344, 336]]]},
}
