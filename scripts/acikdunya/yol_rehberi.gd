extends "res://scripts/npc/yoldas.gd"
## Uzun yolda önden götüren kişi (yol.gd _yoldas_yurut). npc/yoldas.gd'den farkı: kimin önde olduğuna sıradaki dönemece uzaklıktan
## değil, İZ BOYUNDAN bakar. Oyuncu birkaç dönemeç öne geçince kişi onu geride sanıp ordugâhta bekliyor, durağa hiç gelmiyordu.
##   · oyuncu öndeyse beklemez, "hizli" yürür; arayı açtıysa ve ikisi de görünmüyorsa oyuncunun ardından, iz üstünden yetişir
##   · önü kapanınca bütün noktaları atlayıp yolun başında "vardı" saymaz: görünmediği an izin üstünde birkaç adım ilerden sürer
## Sınama: tests/_cevre/yol_rehberi_dene.tscn (görüntüsüz)

const KOP := 15.0            # oyuncu bu kadar öndeyse yetişme yeri aranır
const ARDINDA := 7.0
const DENEME := 8

var _iz: Array = []          # kişinin kalktığı yer + noktalar
var _boy := PackedFloat32Array()
var _denet := 0.0
var _hiz0 := 1.9
var _geri0 := 6.0
var _takildi := 0            # önü kaç kez kapandı
var _atla := false
var yetisti := 0             # deneme ve kayıt


static func gotur(k: Node3D, o: Player, noktalar: Array, opts := {}) -> Node:
	var y = load("res://scripts/acikdunya/yol_rehberi.gd").new()
	_eskiyi_birak(k, y)
	y.kisi = k
	y.oyuncu = o
	y.yol = noktalar.duplicate()
	y.hiz = float(opts.get("hiz", 2.6))
	y.hizli = float(opts.get("hizli", 4.6))
	y.geri = float(opts.get("geri", 11.0))
	y.yakin = float(opts.get("yakin", 6.0))
	y._hiz0 = y.hiz
	y._geri0 = y.geri
	y._iz = [k.global_position] + noktalar
	y._boy.append(0.0)
	for i in range(1, y._iz.size()):
		y._boy.append(y._boy[i - 1] + _duz(y._iz[i], y._iz[i - 1]))
	y.name = "Yoldas"
	k.get_parent().add_child(y)
	y._basla()
	return y


func _physics_process(delta: float) -> void:
	_denet -= delta
	if _denet <= 0.0 and not bitti and not yol.is_empty() and is_instance_valid(kisi) and is_instance_valid(oyuncu) \
			and kisi.is_inside_tree() and oyuncu.is_inside_tree() and not Stage.fast():
		_denet = 0.25
		_bak()
	super(delta)


func _bak() -> void:
	var sk := yeri(kisi.global_position)
	var so := yeri(oyuncu.global_position)
	var onde := so > sk + 1.5
	geri = INF if onde else _geri0
	hiz = hizli if onde else _hiz0
	if onde and bekliyor:
		bekliyor = false
		_git(true)
	if onde and _duz(kisi.global_position, oyuncu.global_position) > KOP:
		_koy(maxf(so - ARDINDA, sk))
	elif _atla:
		_koy(minf(sk + 5.0, _boy[-1]))


## Kişi izin s'inci metresinden sürer; ne kalktığı yer ne konduğu yer ekranda olmalı
func _koy(s: float) -> void:
	var q := noktasi(s)
	if _gorunur(kisi.global_position) or _gorunur(q) or _duz(q, oyuncu.global_position) < 3.5:
		return
	var y := Unclip.floor_y(kisi, Vector3(q.x, oyuncu.global_position.y, q.z), 2.5, 6.0)
	if is_nan(y):
		return
	_birak()
	kisi.global_position = Vector3(q.x, y, q.z)
	_i = _sonraki(s)
	_en = INF
	_tik = 0.0
	_atla = false
	yetisti += 1
	_git(true)


func _gorunur(q: Vector3) -> bool:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return false
	return kam.is_position_in_frustum(q + Vector3(0, 0.3, 0)) or kam.is_position_in_frustum(q + Vector3(0, 1.7, 0))


func _var() -> void:
	if not bitti and not yol.is_empty() and is_instance_valid(kisi) and _duz(kisi.global_position, yol[-1]) > 4.0 and _takildi < DENEME and not Stage.fast():
		_takildi += 1
		_birak()
		_i = _sonraki(yeri(kisi.global_position))
		_en = INF
		_tik = 0.0
		_atla = true
		return
	super()


func _sonraki(s: float) -> int:      # "yol"daki sıra (iz'inkinden bir eksik)
	for i in range(1, _boy.size()):
		if _boy[i] > s + 0.6:
			return i - 1
	return yol.size() - 1


## Noktanın izdeki yeri (m)
func yeri(q: Vector3) -> float:
	var en := INF
	var s := 0.0
	var p := Vector2(q.x, q.z)
	for i in range(1, _iz.size()):
		var a := Vector2(_iz[i - 1].x, _iz[i - 1].z)
		var b := Vector2(_iz[i].x, _iz[i].z)
		var y := Geometry2D.get_closest_point_to_segment(p, a, b)
		var u := y.distance_squared_to(p)
		if u < en:
			en = u
			s = _boy[i - 1] + a.distance_to(y)
	return s


func noktasi(s: float) -> Vector3:
	for i in range(1, _boy.size()):
		if s <= _boy[i] or i == _boy.size() - 1:
			return (_iz[i - 1] as Vector3).lerp(_iz[i], clampf((s - _boy[i - 1]) / maxf(_boy[i] - _boy[i - 1], 0.01), 0.0, 1.0))
	return _iz[-1]
