extends Node3D
## ORTAK PARÇA · YOL KENARI: bir yolun iki yanına ağaç öbekleri, ot ve çiçek serer; yolun üstü boş kalır.
## Kurulur:  YolKenari.kur(host, PackedVector2Array([yolun noktaları (x, z), host yerelinde]), {"cicek": [["gelincik", 46]]})
## Ayarlar:  zemin (x, z) → y, dünya (YerSor; verilmezse bölümün zemini, o da yoksa düz) · bos Callable(x, z, pay) → bool (başka eşyanın yeri; verilmezse her yer boş)
##           agac (BitkiKit türü, "" = yok), agac_ara (m, en az–en çok), agac_yan (m, yolun ekseninden), agac_olcek, agac_en_az_y (su payı)
##           cicek [[Kir.cicek_ag türü, 34 m'deki sayı]…] · cicek_yan (m) · parlak (gece ağaç rengi çarpanı) · tohum
##           gor_agac, gor_cicek (m: bu uzaklıktan ötesi çizilmez)

const Kir := preload("res://scripts/level/kir_esya.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")
const BITKI := preload("res://scripts/level/bitki_kit.gd")
const AYAR := {"agac": "erguvan", "agac_ara": Vector2(26.0, 44.0), "agac_yan": Vector2(8.5, 24.0), "agac_olcek": Vector2(0.62, 0.95), "agac_en_az_y": -INF,
	"cicek": [["ot", 150], ["gelincik", 46], ["papatya", 40]], "cicek_yan": Vector2(2.4, 9.0), "parlak": 1.0, "tohum": 1, "gor_agac": 340.0, "gor_cicek": 75.0}
const PARCA := 34.0      # m: çiçekler bu boyda parçalara bölünür (uzak parça hiç çizilmez)
const YOL_YARI := 1.75   # m: tekerlek izinin üstünde ot bitmez

var ayar := {}
var cizgi := PackedVector2Array()
var _boy := PackedFloat32Array()


static func kur(host: Node3D, p_cizgi: PackedVector2Array, p_ayar := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/acikdunya/yol_kenari.gd") as GDScript).new()
	n.name = "YolKenari"
	var a := AYAR.duplicate(true)
	a.merge(p_ayar, true)
	n.set("ayar", a)
	n.set("cizgi", p_cizgi)
	n.set_meta("no_walk", true)
	host.add_child(n, true)
	return n


func _ready() -> void:
	if cizgi.size() < 2:
		return
	_boy.append(0.0)
	for i in range(1, cizgi.size()):
		_boy.append(_boy[-1] + cizgi[i].distance_to(cizgi[i - 1]))
	var rn := RandomNumberGenerator.new()
	rn.seed = int(ayar["tohum"])
	if String(ayar["agac"]) != "":
		_agaclar(rn)
	_cicekler(rn)


## Yol boyunca s metre ileride, yolun yan metre sağında (yan < 0 solunda) (x, z)
func _nokta(s: float, yan: float) -> Vector2:
	var i := clampi(_boy.bsearch(s) - 1, 0, cizgi.size() - 2)
	var a := cizgi[i]
	var y := (cizgi[i + 1] - a).normalized()
	return a + y * (s - _boy[i]) + Vector2(y.y, -y.x) * yan


func _y(q: Vector2) -> float:
	var f := YerSor.bic(ayar.get("zemin", Callable()))
	if not f.is_valid():
		return 0.0
	var p := global_transform * Vector3(q.x, 0, q.y)
	return float(f.call(p.x, p.z)) - global_position.y


func _bos(q: Vector2, pay: float) -> bool:
	var f: Callable = ayar.get("bos", Callable())
	return not f.is_valid() or bool(f.call(q.x, q.y, pay))


## Yolun herhangi bir yerine en yakın uzaklık (kıvrımda öbür kolun üstüne ağaç düşmesin)
func _yola(q: Vector2) -> float:
	var en := INF
	for i in cizgi.size() - 1:
		en = minf(en, q.distance_to(Geometry2D.get_closest_point_to_segment(q, cizgi[i], cizgi[i + 1])))
	return en


func _agaclar(rn: RandomNumberGenerator) -> void:
	var yn: Vector2 = ayar["agac_yan"]
	var ara: Vector2 = ayar["agac_ara"]
	var ol: Vector2 = ayar["agac_olcek"]
	var xf: Array = []
	var rk: Array = []
	var s := 14.0
	while s < _boy[-1] - 8.0:
		var m := rn.randf_range(yn.x, yn.y) * (1.0 if rn.randf() < 0.35 else -1.0)
		for i in rn.randi_range(1, 3):
			var q := _nokta(clampf(s + rn.randf_range(-4.0, 4.0), 0.0, _boy[-1]), m + rn.randf_range(-3.5, 3.5))
			var y := _y(q)
			if y < float(ayar["agac_en_az_y"]) or _yola(q) < 6.0 or not _bos(q, 3.0):
				continue
			xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(ol.x, ol.y)), Vector3(q.x, y - 0.1, q.y)))
			var a := rn.randf_range(0.9, 1.12) * float(ayar["parlak"])
			rk.append(Color(a, a, a))
			Mutfak.kati(self, Vector3(0.4, 3.0, 0.4), Vector3(q.x, y + 1.5, q.y))
		s += rn.randf_range(ara.x, ara.y)
	if xf.is_empty():
		return
	var mi := Scenery.scatter(self, Scenery.AgacKume.kit_ag(ayar["agac"], BITKI.tanim(ayar["agac"]), 1), xf, rk)
	mi.name = "Agac"
	mi.visibility_range_end = ayar["gor_agac"]
	mi.set_meta("no_walk", true)


func _cicekler(rn: RandomNumberGenerator) -> void:
	var yn: Vector2 = ayar["cicek_yan"]
	var bas := 4.0
	while bas < _boy[-1] - 4.0:
		var son := minf(bas + PARCA, _boy[-1] - 2.0)
		for t: Array in ayar["cicek"]:
			var xf: Array = []
			var o := Vector2.ZERO
			for i in int(float(t[1]) * (son - bas) / PARCA):
				if i % 8 == 0:      # öbek öbek
					o = Vector2(rn.randf_range(yn.x, yn.y) * (1.0 if rn.randf() < 0.45 else -1.0), rn.randf_range(bas, son))
				var yan := o.x + rn.randfn(0.0, 0.8)
				var s := o.y + rn.randfn(0.0, 1.3)
				if absf(yan) < YOL_YARI or s < 0.0 or s > _boy[-1]:
					continue
				var q := _nokta(s, yan)
				xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(0.85, 1.45)), Vector3(q.x, _y(q) - 0.015, q.y)))
			if xf.is_empty():
				continue
			var mi := Scenery.scatter(self, Kir.cicek_ag(t[0]), xf, [], Kir.cicek_mat())
			mi.name = "Cicek_" + String(t[0])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = ayar["gor_cicek"]
			mi.set_meta("no_walk", true)
			mi.set_meta("no_bake", true)
		bas = son
