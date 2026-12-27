extends Node3D
## 33o rıhtımının taşıyıcıları (yalnız görüntü; class_name YOK, preload ile): sırık hamalı çift taşı istiften kağnının yanına
## indirir, sepetli hamal kayıktan kum çeker, iki halatçı kızakta blok çeker. Oyuncu 95 m'den uzaksa bekler. Taş ve kızak yalnız
## kimse bakmazken başa döner.

const Bogaz := preload("res://scripts/level/bogaz.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const Moloz := preload("res://scripts/level/moloz.gd")

const Y := Bogaz.QUAY_Y
# Sırık hamalları iki ucu yarım daire kapalı yolda yürür (dönerken sırık omuz değiştirmez): dolu gidiş +x, boş dönüş −x
const YOL_X0 := -56.4
const YOL_X1 := -47.6
const YOL_Z := -8.7      # dolu gidiş
const YOL_R := 1.25      # dönüş yarıçapı; boş dönüş z = YOL_Z + 2R
const ARA := 0.95        # sırığın ortasından adama
const OMUZ := Vector3(0.28, 1.48, 0.0)
const KIZAK0 := Vector3(58.0, Y, -7.4)
const KIZAK1 := 47.0

var _cift: Array[Person] = []
var _sirik: Node3D
var _tas: Node3D
var _ip: Array[MeshInstance3D] = []
var _s := 0.0            # yolda alınan mesafe
var _bekle := 1.5
var _dolu := false
var _iner := 1.0         # 1: taş yerde, 0: askıda
var _kizak: Node3D
var _halatci: Array[Soldier] = []
var _cek_t := 1.0
var _cek_v := 0.0
var _kumcu: Person
var _kum_faz := 0
var _kum_t := 1.0
var _kum_yol: Walker


func _ready() -> void:
	_sirik_kur()
	_kizak_kur()
	_kumcu = _isci("osm_isci", Color("8a6a4a"), 1)
	_kumcu.position = Vector3(-34.2, Y, -2.2)
	_kumcu.carry("earth")
	# Harç teknelerinin başında birer karıcı (Bogaz.HARC)
	for k in Bogaz.HARC.size():
		var h := _isci(["osm_deveci", "osm_isci"][k], [Color("6a5040"), Color("7a6a50")][k], k)
		h.position = (Bogaz.HARC[k] as Vector3) + Vector3(0.1, 0, 0.82)
		h.rotation.y = PI
		h.set_activity("stir")
		h.give_tool("paddle", {"aim": Vector3(-0.1, 0.42, 0.8)})


func _isci(tip: String, kaftan: Color, k: int) -> Person:
	var w := Person.new({"coat": kaftan, "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "beard": k % 2 == 0, "skin": [Color("c89070"), Color("b8805e")][k % 2]})
	w.set_meta("gderi_tip", tip)
	w.set_meta("no_talk", true)
	add_child(w)
	return w


func _sirik_kur() -> void:
	for k in 2:
		var w := _isci(["osm_azap", "osm_isci"][k], [Color("5a6a4a"), Color("8a6a4a")][k], k)
		w.set_meta("shoulder_load", true)
		w.rig.activity = "carry"
		_cift.append(w)
	_sirik = Node3D.new()
	add_child(_sirik)
	Mutfak.direkler(_sirik, [[Vector3(0, 0, -1.6), Vector3(0, 0.0, 1.6), 0.036]], Color("7b603f"), 41)
	for s: float in [-1.0, 1.0]:
		_ip.append(Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.016))
	_tas = Node3D.new()
	add_child(_tas)
	Kit.yontma(_tas, [[Vector3.ZERO, Vector3(0.44, 0.4, 0.68), 0.0, Bogaz.C_STONE.darkened(0.1)]], true)
	_tas.position = _yer(0.0)[0]
	_ciftle()


## Yolun s noktası: [yer, yön açısı]
func _yer(s: float) -> Array:
	var duz := YOL_X1 - YOL_X0
	var yay := PI * YOL_R
	s = fposmod(s, 2.0 * (duz + yay))
	if s < duz:
		return [Vector3(YOL_X0 + s, Y, YOL_Z), PI * 0.5]
	s -= duz
	if s < yay:
		var a := s / YOL_R
		return [Vector3(YOL_X1 + sin(a) * YOL_R, Y, YOL_Z + YOL_R - cos(a) * YOL_R), PI * 0.5 - a]
	s -= yay
	if s < duz:
		return [Vector3(YOL_X1 - s, Y, YOL_Z + 2.0 * YOL_R), -PI * 0.5]
	var a := (s - duz) / YOL_R
	return [Vector3(YOL_X0 - sin(a) * YOL_R, Y, YOL_Z + YOL_R + cos(a) * YOL_R), -PI * 0.5 - a]


func _ciftle() -> void:
	var o: Array = _yer(_s)
	var on := Vector3(sin(o[1]), 0, cos(o[1]))
	for k in 2:
		_cift[k].position = (o[0] as Vector3) + on * (ARA if k == 0 else -ARA)
		_cift[k].rotation.y = o[1]
	_sirik.transform = Transform3D(Basis(Vector3.UP, o[1]), (o[0] as Vector3)) * Transform3D(Basis.IDENTITY, OMUZ)
	if _dolu:
		_tas.transform = _sirik.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
		_tas.position.y = Y + 0.34 * (1.0 - _iner)
	for k in 2:
		_ip[k].visible = _dolu
		if _dolu:
			var s := -1.0 if k == 0 else 1.0
			Stage.rope_to(_ip[k], [_sirik.position + on * s * 0.05 + Vector3(0, 0.03, 0), _tas.transform * Vector3(0.0, 0.41, s * 0.3), _tas.transform * Vector3(0.0, 0.2, s * 0.35)])


func _goruluyor(p: Vector3) -> bool:
	var c := get_viewport().get_camera_3d()
	return c != null and c.is_position_in_frustum(to_global(p))


var _birikim: Array[float] = [0.0, 0.0]

func _process(delta: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	# Uzakta donmaz, seyrek güncellenir (95 m'de birden duruyorlardı): 95 m'ye dek her kare, 240 m'ye dek saniyede on iki
	for i in 2:
		var d := c.global_position.distance_to(to_global(Vector3(-50, Y, -8)) if i == 0 else _kizak.global_position)
		_birikim[i] += delta
		if d > 240.0:
			_birikim[i] = 0.0
			continue
		if d > 95.0 and _birikim[i] < 0.08:
			continue
		var dt := _birikim[i]
		_birikim[i] = 0.0
		if i == 0:
			_sirik_yuru(dt)
			_kum(dt)
		else:
			_kizak_cek(dt)


func _sirik_yuru(delta: float) -> void:
	var duz := YOL_X1 - YOL_X0
	var tur := 2.0 * (duz + PI * YOL_R)
	if _bekle > 0.0:
		_bekle -= delta
		if _dolu:      # kaldırırken askı gerilir, indirirken salınır
			_iner = move_toward(_iner, 0.0 if _s < duz * 0.5 else 1.0, delta * 1.3)
			_ciftle()
			if _bekle <= 0.0 and _iner > 0.9 and _s > duz * 0.5:
				_dolu = false
				_ciftle()
		elif _s < 0.1 and _bekle <= 0.0:
			var bas: Vector3 = _yer(0.0)[0]
			if _tas.position.distance_to(bas) > 1.0:      # bıraktıkları taş kimse bakmazken yeniden istifin dibinde
				if _goruluyor(_tas.position) or _goruluyor(bas):
					_bekle = 0.6
					return
				_tas.position = bas
			_dolu = true
			_iner = 1.0
			_bekle = 1.4
		return
	var once := _s
	_s += delta * (0.72 if _dolu else 0.95)
	if _dolu and once < duz and _s >= duz:
		_s = duz
		_bekle = 1.6
	elif _s >= tur:
		_s = 0.0
		_bekle = 1.2
	_ciftle()


## Kayıktan kum: dolu sepet harcın yanındaki yığına boşalır, boş sepetle döner
func _kum(delta: float) -> void:
	if _kum_yol != null:
		if is_instance_valid(_kum_yol) and not _kum_yol.is_queued_for_deletion():
			return
		_kum_yol = null
	_kum_t -= delta
	if _kum_t > 0.0:
		return
	var toprak := _kumcu.find_child("Toprak", true, false) as Node3D
	if _kum_faz == 0:
		if toprak != null:
			toprak.visible = true
		_kum_yol = Walker.go(_kumcu, to_global(Bogaz.KUM[0] + Vector3(-0.55, 0, 1.75)), 0.85)
	else:
		if toprak != null:
			toprak.visible = false
		_kum_yol = Walker.go(_kumcu, to_global(Vector3(-34.2, Y, -2.2)), 1.05)
	_kum_faz = 1 - _kum_faz
	_kum_t = 2.6


func _kizak_kur() -> void:
	_kizak = Node3D.new()
	add_child(_kizak)
	_kizak.position = KIZAK0
	Mutfak.direkler(_kizak, [[Vector3(-1.35, 0.2, -0.42), Vector3(1.2, 0.09, -0.42), 0.09], [Vector3(-1.35, 0.2, 0.42), Vector3(1.2, 0.09, 0.42), 0.09],
		[Vector3(-0.85, 0.24, -0.6), Vector3(-0.85, 0.24, 0.6), 0.06], [Vector3(0.0, 0.21, -0.6), Vector3(0.0, 0.21, 0.6), 0.06], [Vector3(0.85, 0.2, -0.6), Vector3(0.85, 0.2, 0.6), 0.06]], Color("6a4a2c"), 42)
	Kit.yontma(_kizak, [[Vector3(-0.1, 0.27, 0.0), Vector3(1.5, 0.62, 0.86), 2.0, Bogaz.C_STONE.darkened(0.14)], [Vector3(0.1, 0.89, 0.04), Vector3(0.9, 0.42, 0.7), -6.0, Bogaz.C_STONE.darkened(0.06)]], true)
	Mutfak.kati(_kizak, Vector3(2.4, 1.3, 1.1), Vector3(0, 0.65, 0))
	var hy: float = Soldier.HALAT_Y
	var a := Vector3(-1.3, 0.26, 0.0)
	var b := Vector3(-3.1, hy - 0.03, 0.0)
	var c := Vector3(-5.6, hy + 0.03, 0.0)
	Stage.rope(_kizak, Vector3(-1.0, 0.24, -0.42), a, 0.02, 0.03)
	Stage.rope(_kizak, Vector3(-1.0, 0.24, 0.42), a, 0.02, 0.03)
	var ip := Stage.rope(_kizak, a, c, 0.0, 0.032)
	Stage.rope_to(ip, [a, b, c, Vector3(-6.0, 0.55, 0.08), Vector3(-6.25, 0.05, 0.2), Vector3(-6.8, 0.03, 0.34)])
	for k in 2:
		var yan := 1.0 if k == 0 else -1.0
		var s := Soldier.new([Color("6a4a3a"), Color("8a6a4a")][k], "haul", ["azap", "turban"][k])
		s.set_meta("no_talk", true)
		s.rope = [b, c]
		_kizak.add_child(s)
		s.position = Vector3(-3.7 - k * 1.1, 0, yan * Soldier.HALAT_YAN)
		# Gövde halata yan döner (28o halatçısı gibi): u yük yönü (+x), ic halata doğru
		var don: float = Soldier.HALAT_DON
		var f := Vector3.RIGHT * cos(don) + Vector3(0, 0, -yan) * sin(don)
		s.rotation.y = atan2(f.x, f.z)
		s.set("_t", 3.7 * k)
		_halatci.append(s)


func _kizak_cek(delta: float) -> void:
	_cek_t -= delta
	if _kizak.position.x > KIZAK1:
		if _cek_t <= 0.0:
			_cek_t = randf_range(2.3, 3.0)
			_cek_v = 0.62
			for s in _halatci:
				s.heave = 1.0
		_cek_v = move_toward(_cek_v, 0.0, delta * 0.75)
		_kizak.position.x -= _cek_v * delta
	elif not _goruluyor(_kizak.position + Vector3(-2, 1, 0)) and not _goruluyor(KIZAK0 + Vector3(-2, 1, 0)):
		_kizak.position = KIZAK0
