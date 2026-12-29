extends Node
## İPLİ PERDE: kuşatma perdesini (Mutfak.manto) arkasından tutan iki payandanın bağı. İki ip de kesilince payandalar tutmaz,
## tahtalar öne devrilir, kızak ve tekerler yerinde kalır. Yanmaz, kaybolmaz: yatan tahtalar "yatan" düğümündedir (ateş ona kurulur).
## Kur:  var ip := IpliPerde.kur(perde, 2.55, 2.1, tohum, "dayak_0", kati)      # perde: manto()nun kurulduğu düğüm, aynı en, boy, tohum
##       ip.dustu.connect(…)                     # tahtalar yere değdi
##       ip.kes(k)                                # k 0 ya da 1; etkileşim adları "dayak_0_0" ve "dayak_0_1"
##       ip.kapat()                               # perde başka yoldan gitti (yandı): ipler artık iş değil

signal dustu

const Mut := preload("res://scripts/level/mutfak.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const IP_RENK := Color("b89c6a")
const DUS := 0.72           # devrilme süresi (sn)

var yatan: Node3D
var _m: Node3D
var _w := 2.4
var _h := 2.0
var _tohum := 1
var _kati: Node
var _bag: Array = []        # [ip düğümü ya da null, etkileşim kutusu]


static func kur(perde: Node3D, w: float, h: float, tohum: int, ad: String, kati: Node = null) -> Node:
	var k := new()
	k.name = "IpliPerde"
	k._m = perde
	k._w = w
	k._h = h
	k._tohum = tohum
	k._kati = kati
	perde.add_child(k)
	for i in 2:
		k._bagla(i, "%s_%d" % [ad, i])
	return k


func _x(i: int) -> float:
	return (-1.0 if i == 0 else 1.0) * (_w * 0.5 - 0.2)


## Payandanın y yüksekliğindeki yeri (Mutfak.manto'nun payandası)
func _payanda(i: int, y: float) -> Vector3:
	var a := Vector3(_x(i), 0.32, 0.92)
	var b := Vector3(_x(i), 0.2 + _h * 0.84, 0.1)
	return a.lerp(b, (y - a.y) / (b.y - a.y))


func _bagla(i: int, ad: String) -> void:
	var ust := _payanda(i, 1.22)
	var alt := Vector3(_x(i), 0.55, 0.125)
	var n := Node3D.new()
	n.name = "DayakIpi%d" % i
	_m.add_child(n)
	var o := Ofis.new()
	var orta := (ust + alt) * 0.5 + Vector3(0, -0.012, 0)
	o.boru(ust, orta, 0.017, IP_RENK, "mat", 7)
	o.boru(orta, alt, 0.017, IP_RENK.darkened(0.06), "mat", 7)
	o.kur(n)
	_sargilar(i, ust)
	var kutu := Props.interactable(_m, ad, Vector3(0.75, 1.25, 0.8), Vector3(_x(i), 0.9, 0.5))
	_bag.append([n, kutu])


## Payandadaki dört sarım ve kuşaktaki düğüm: ip kesilince de yerinde kalır
func _sargilar(i: int, ust: Vector3) -> void:
	var n := Node3D.new()
	n.name = "DayakSargi%d" % i
	_m.add_child(n)
	var o := Ofis.new()
	var y := (_payanda(i, 1.9) - _payanda(i, 0.4)).normalized()
	var x := Vector3.RIGHT
	var z := x.cross(y)
	for s in 4:
		var c := ust + y * (s - 1.5) * 0.034
		for k in 10:
			var a0 := TAU * k / 10.0
			var a1 := TAU * (k + 1) / 10.0
			o.boru(c + (x * cos(a0) + z * sin(a0)) * 0.05, c + (x * cos(a1) + z * sin(a1)) * 0.05, 0.016, IP_RENK.darkened(0.1 * (s % 2)), "mat", 5)
	o.boru(Vector3(_x(i) - 0.07, 0.55, 0.12), Vector3(_x(i) + 0.07, 0.55, 0.12), 0.024, IP_RENK.darkened(0.12), "mat", 7)
	o.kur(n)


func kesik(i: int) -> bool:
	return i < 0 or i >= _bag.size() or _bag[i][0] == null


func yeri(i: int) -> Vector3:
	return _m.to_global((_payanda(i, 1.22) + Vector3(_x(i), 0.55, 0.125)) * 0.5)


func kapat() -> void:
	for b: Array in _bag:
		if is_instance_valid(b[1]):
			b[1].queue_free()
		b[1] = null


## İpi keser. İkincisinde perde devrilir
func kes(i: int) -> void:
	if kesik(i) or yatan != null:
		return
	(_bag[i][0] as Node3D).queue_free()
	_bag[i][0] = null
	if is_instance_valid(_bag[i][1]):
		_bag[i][1].queue_free()
	_bag[i][1] = null
	# Kopan iki uç: biri payandadan, biri kuşaktan sarkar
	var n := Node3D.new()
	n.name = "DayakUc%d" % i
	_m.add_child(n)
	var o := Ofis.new()
	var ust := _payanda(i, 1.22)
	o.boru(ust, ust + Vector3(0.02, -0.17, -0.05), 0.016, IP_RENK, "mat", 6)
	o.boru(ust + Vector3(0.02, -0.17, -0.05), ust + Vector3(-0.01, -0.33, -0.05), 0.014, IP_RENK, "mat", 6)
	o.boru(Vector3(_x(i), 0.55, 0.13), Vector3(_x(i) + 0.03, 0.4, 0.17), 0.016, IP_RENK, "mat", 6)
	o.boru(Vector3(_x(i) + 0.03, 0.4, 0.17), Vector3(_x(i) + 0.02, 0.26, 0.16), 0.014, IP_RENK, "mat", 6)
	o.kur(n)
	if kesik(0) and kesik(1):
		_devril()


func _devril() -> void:
	yatan = Node3D.new()
	yatan.name = "YatanPerde"
	_m.add_child(yatan)
	# Sarkan uçlar ve sargılar tahtayla birlikte altta kalır
	for i in 2:
		for ad: String in ["DayakUc%d", "DayakSargi%d"]:
			var u := _m.get_node_or_null(ad % i)
			if u:
				u.queue_free()
	if is_instance_valid(_kati):
		_kati.queue_free()
	# Kızak, dingil ve tekerler kalır; payandalar ayrı ayrı yatar (hepsi tek ağdı)
	var eski := _m.get_node_or_null("Direkler")
	if eski:
		eski.queue_free()
	var ds: Array = []
	for s: float in [-1.0, 1.0]:
		ds.append([Vector3(s * (_w * 0.5 - 0.2), 0.3, -0.12), Vector3(s * (_w * 0.5 - 0.2), 0.3, 1.0), 0.05])
		ds.append([Vector3(s * (_w * 0.5 + 0.02), 0.24, 0.55), Vector3(s * (_w * 0.5 + 0.12), 0.24, 0.55), 0.24])
	ds.append([Vector3(-_w * 0.5 - 0.17, 0.24, 0.55), Vector3(_w * 0.5 + 0.17, 0.24, 0.55), 0.038])
	Mut.direkler(_m, ds, Color("5e452e"), 40 + _tohum)
	var payanda: Array[Node3D] = []
	for i in 2:
		var a := Vector3(_x(i), 0.32, 0.92)
		var p := Node3D.new()
		p.position = a
		_m.add_child(p)
		Mut.direkler(p, [[Vector3.ZERO, Vector3(_x(i), 0.2 + _h * 0.84, 0.1) - a, 0.042]], Color("5e452e"), 60 + _tohum + i)
		payanda.append(p)
	var mil := Node3D.new()
	mil.position = Vector3(0, 0.2, 0)
	yatan.add_child(mil)
	var tahta := _m.get_node_or_null("Kalaslar") as Node3D
	if tahta:
		tahta.reparent(mil)
	Audio.sfx_at("wood_creak", _m, -4.0, 0.9)
	var yatir := func(k: float) -> void:
		mil.rotation.x = -PI * 0.5 * k
		mil.position = Vector3(0, lerpf(0.2, 0.05, k), lerpf(0.0, -0.16, k))
		for i in 2:
			payanda[i].rotation.x = -deg_to_rad([52.0, 56.0][i]) * clampf(k * 1.05 - 0.05, 0.0, 1.0)
	var dip := [0.05]
	var tw := _m.create_tween()
	tw.tween_method(yatir, 0.0, 1.0, 0.03 if Stage.fast() else DUS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Audio.sfx_at("kalas", _m, 1.0, 0.8)
		Vfx.dust(_m.get_parent(), _m.to_global(Vector3(0, 0.15, -1.3)), 1.5)
		if tahta:
			tahta.reparent(yatan)
			dip[0] = tahta.position.y
		dustu.emit())
	if not Stage.fast():
		tw.tween_method(func(k: float) -> void:
			if tahta:
				tahta.position.y = dip[0] + 0.05 * sin(k * PI), 0.0, 1.0, 0.16)
