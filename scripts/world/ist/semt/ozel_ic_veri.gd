extends RefCounted
const DUNYA := "yok"
## İç semtlerin yer örtüsü (okuyan: ozel_ic.gd → ozel_koy.gd _zemin). Ölçü v2 dünya metresi: x, z.
## "alan": [x0, x1, z1], "v0": z0, "ad": köşe aralığı. "yer" fırçaları ozel_koy.gd _zemin'dekilerle aynıdır:
##   ["zemin", x, z, rx, rz, renk] · ["tarla", x0, z0, x1, z1, yön°, sıra aralığı, toprak, yeşilin gücü] · ["yol", en, renk, [x, z], …]
const KARA := "7a6344"
const IC := {
	# dolmuş liman: dümdüz kara toprak, dikdörtgen tarhlar, aralarında ark
	"langa": {"alan": [-922, -736, 238], "v0": 150, "ad": 2.0, "duman": {"bostan_kulube": [9.0, 0.45, "b9b4aa", 0.3, 2.7]}, "yer": [
		["zemin", -890.3, 211.5, 53, 41, "826b4a"], ["zemin", -824, 192, 42, 40, "826b4a"], ["zemin", -766, 192, 30, 30, "826b4a"],
		["tarla", -843, 162, -806, 208, 0, 1.3, KARA, 0.22], ["tarla", -862, 172, -846, 196, 0, 1.3, KARA, 0.35],
		["tarla", -779, 175, -738, 200, 0, 1.3, KARA, 0.22], ["tarla", -773, 201, -756, 213, 0, 1.6, "846c48", 0.75]]},      # tarh, ark: P16 parçası (yer_s3)
	# çıplak sırt: açık renk sürülmüş toprak, aşağı inen omca sıraları
	"xerolophos": {"alan": [-1226, -1136, 264], "v0": 204, "ad": 2.0, "yer": [
		["zemin", -1184, 236, 40, 27, "b59d74"],
		["tarla", -1190, 238, -1170, 260, 4, 2.0, "a88f66", 0.85], ["tarla", -1220, 214, -1205, 234, -8, 2.0, "ab936b", 0.85],
		["tarla", -1213, 250, -1194, 262, 8, 2.0, "a88f66", 0.8]]},
	# denize inen bağ yamacı, üstünde seyrek çayır
	"psamathia": {"alan": [-1412, -1316, 314], "v0": 218, "ad": 2.0, "duman": {"kiyi_baraka34": [9.0, 0.5, "a9a49a", 0.34, 3.4], "kiyi_baraka42": [9.0, 0.5, "a9a49a", 0.34, 3.4]}, "yer": [
		["zemin", -1392, 233, 19, 15, "878b55"], ["zemin", -1350, 284, 32, 28, "a88f66"],
		["tarla", -1370, 286, -1340, 306, 86, 2.0, "9f8760", 0.85], ["tarla", -1340, 262, -1322, 284, 80, 2.0, "9f8760", 0.85]]},
	# servi altı çayırı ve patika
	"kyparission": {"alan": [-1244, -1092, -46], "v0": -188, "ad": 2.0, "yer": [
		["zemin", -1186, -136, 24, 22, "818a50"], ["zemin", -1228, -136, 15, 14, "868c54"], ["zemin", -1142, -98, 12, 10, "818a50"],
		["zemin", -1168, -168, 24, 12, "868c54"], ["zemin", -1116, -98, 11, 16, "818a50"], ["zemin", -1172, -72, 16, 14, "868c54"],
		["yol", 1.6, "a08c68", [-1204, -150], [-1186, -138], [-1170, -126]]]},
	# çukurdaki dere yatağı: ıslak kara toprak
	"aksaray": {"alan": [-934, -794, 112], "v0": -34, "ad": 2.0, "yer": [
		["zemin", -868, 16, 24, 26, "7c6851"], ["zemin", -884, 64, 24, 20, "7d6a52"], ["zemin", -846, 74, 22, 18, "7c6851"], ["zemin", -826, 20, 18, 26, "7f6c51"]]},
	# boyacı önü: ıslak taş, akan boya
	"vlanga": {"alan": [-566, -530, 154], "v0": 118, "ad": 0.75, "yer": [
		["zemin", -549, 136, 9, 7, "7d6e5e"], ["zemin", -552.5, 134, 1.2, 0.8, "56626e"], ["zemin", -548.5, 137.5, 1.0, 0.7, "7a5548"], ["zemin", -545, 133.2, 0.9, 0.7, "8d7a50"],
		["yol", 0.3, "5f6a74", [-552.5, 134], [-548, 140], [-541, 146]], ["yol", 0.28, "7a5c50", [-548.5, 137.5], [-544, 143], [-539, 147]]]},
	# tersane önü: talaş, zift izi
	"kontoskalion": {"alan": [-396, -318, 226], "v0": 158, "ad": 1.5, "duman": {"zanaat_yag_kazani": [15.0, 1.0, "3a3632", 0.62, 0.9]}, "yer": [
		["zemin", -350, 176, 13, 9, "b0946a"], ["zemin", -366, 184, 7, 9, "a88d64"], ["zemin", -358, 213, 32, 9, "7f6d52"], ["zemin", -356, 184, 2.6, 2.0, "6e6156"], ["zemin", -343, 179, 2.0, 2.4, "716355"]]},
	# yarı dolmuş havuzun çamuru
	"hormisdas": {"alan": [-236, -118, 268], "v0": 214, "ad": 2.0, "duman": {"kiyi_baraka34": [9.0, 0.5, "a9a49a", 0.34, 3.4]}, "yer": [
		["zemin", -208, 244, 24, 20, "827156"], ["zemin", -176, 256, 24, 10, "86755a"], ["zemin", -136, 256, 16, 9, "86755a"]]},
	"altin_kapi": {"alan": [-1714, -1622, 604], "v0": 540, "ad": 2.0, "duman": {"bostan_kulube": [9.0, 0.45, "b9b4aa", 0.3, 2.7]}, "yer": [
		["zemin", -1672, 562, 36, 24, "857049"],
		["tarla", -1702, 548, -1684, 566, 0, 1.4, KARA, 0.9], ["tarla", -1680, 552, -1662, 570, 90, 1.4, "7d6646", 0.9], ["tarla", -1658, 548, -1640, 562, 0, 1.4, KARA, 0.9]]},
	# manastır bahçesi: doğu yamacında sıra sıra tarh
	"studios": {"alan": [-1580, -1484, 506], "v0": 426, "ad": 2.0, "yer": [
		["zemin", -1510, 462, 22, 26, "8a754f"],
		["tarla", -1522, 446, -1506, 462, 0, 1.4, "7e6646", 0.9], ["tarla", -1512, 466, -1496, 484, 90, 1.4, "7e6646", 0.9], ["tarla", -1564, 472, -1550, 490, 0, 1.4, "7e6646", 0.9]]},
	# servi korusunun altı: ıslak çayır, ayazmanın çevresi çamur
	"pege": {"alan": [-1906, -1844, 172], "v0": 98, "ad": 2.0, "yer": [
		["zemin", -1874, 132, 24, 30, "7d8a4f"], ["zemin", -1860, 140, 8, 9, "7d674c"], ["yol", 1.6, "a08c68", [-1846, 146], [-1860, 140], [-1868, 134]], ["yol", 1.6, "a08c68", [-1866, 136], [-1882, 142], [-1902, 140]]]},
	# yokuştaki han avlusu: çiğnenmiş açık toprak
	"mese_gb": {"alan": [-1404, -1330, 344], "v0": 276, "ad": 2.0, "yer": [
		["zemin", -1364, 312, 15, 13, "9c8662"], ["zemin", -1388, 302, 11, 12, "8a8754"], ["zemin", -1350, 292, 10, 10, "8a8754"],
		["yol", 2.2, "a08c68", [-1394, 330], [-1372, 316], [-1352, 324], [-1344, 336]]]},
}
