extends Node
## ELİ İŞİN ÜSTÜNE KOYAR: masaya dayanan, yazıyı gösteren ya da çocuğunun elini tutan kişi (kol açıları "yaklaşık" varıyor, el havada
## kalıyordu). Derinin son yazımından sonra çalışır (el_ik.gd). class_name YOK: preload ile.
##   var e := preload("res://scripts/level/el_sabit.gd").new(); parent.add_child(e)
##   e.dayan(kisi, "r", nokta, parmak_yonu, 0.25)      # avuç aşağı, nokta parmak dibinin altı
##   e.el_ele(anne, "r", cocuk, "l")
## Kol adı: "sag" / "sol" kişinin gerçek kolu (yeni kodda bunu kullan); "r" / "l" bebeğin harfi ("r" = +x yanı = kişinin SOLU)

const Ik := preload("res://scripts/level/el_ik.gd")
const UZAK := 24.0

var _is: Array = []
var _w := {}
var _dt := 0.0
var _kare := 0


func dayan(kisi: Node3D, yan: String, nokta: Vector3, parmak: Vector3, bukum := 0.2, kosul := Callable()) -> void:
	_is.append({"tur": "dayan", "a": kisi, "ya": yan, "n": nokta, "f": parmak.normalized(), "b": bukum, "k": kosul})


func el_ele(a: Node3D, ya: String, b: Node3D, yb: String) -> void:
	_is.append({"tur": "ele", "a": a, "ya": ya, "b2": b, "yb": yb})


func _process(dt: float) -> void:
	_dt += dt
	if not _is.is_empty() and not RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.connect(_son, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.disconnect(_son)


func _agir(i: int, tut: bool, dt: float) -> float:
	_w[i] = move_toward(float(_w.get(i, 0.0)), 1.0 if tut else 0.0, dt * 1.6)
	return smoothstep(0.0, 1.0, float(_w[i]))


func _durur(p) -> bool:
	return is_instance_valid(p) and p.is_visible_in_tree() and p.get("rig") != null and p.rig.speed < 0.2


func _son() -> void:
	var dt := minf(_dt, 0.1)
	_dt = 0.0
	if not is_inside_tree():
		return
	_kare += 1
	var kam := get_viewport().get_camera_3d()
	for i in _is.size():
		var s: Dictionary = _is[i]
		var p = s["a"]
		if not is_instance_valid(p) or not p.is_inside_tree() or (kam and kam.global_position.distance_to(p.global_position) > UZAK):
			continue
		var k := Ik.kol(p.get_node_or_null("GDeri"), Ik.taraf(p, s["ya"]))
		if k.is_empty():
			continue
		if s["tur"] == "dayan":
			var kos: Callable = s["k"]
			var w := _agir(i, _durur(p) and (not kos.is_valid() or bool(kos.call())), dt)
			if w <= 0.0:
				continue
			var f: Vector3 = s["f"]
			var n := Vector3.DOWN
			n = (n - f * n.dot(f)).normalized()
			_el(k, p, i, (s["n"] as Vector3) - f * 0.085 - n * 0.028, f, n, (-p.global_transform.basis.z + Vector3.UP * 0.35).normalized(), w, float(s["b"]))
			Ik.bitir(k)
			continue
		var q = s["b2"]
		if not is_instance_valid(q) or not q.is_inside_tree():
			continue
		var k2 := Ik.kol(q.get_node_or_null("GDeri"), Ik.taraf(q, s["yb"]))
		if k2.is_empty():
			continue
		var o1 := Ik.omuz(k)
		var o2 := Ik.omuz(k2)
		var w1 := _agir(i, _durur(p) and _durur(q) and Vector2(o1.x - o2.x, o1.z - o2.z).length() < 0.7, dt)
		if w1 <= 0.0:
			continue
		var ic: Vector3 = ((p.global_transform.basis.z + q.global_transform.basis.z) * Vector3(1, 0, 1)).normalized()
		var yon := ((o2 - o1) * Vector3(1, 0, 1)).normalized()
		var alt := minf(o1.y, o2.y)
		var ust := maxf(o1.y, o2.y)
		var m := (o1 + o2) * 0.5 + ic * 0.12
		m.y = clampf(ust - 0.50, alt - 0.34, alt + 0.02)
		var buyuk_a := o1.y >= o2.y
		for t in 2:      # büyüğün avucu aşağı-içe, küçüğün eli yukarı uzanır
			var kk: Dictionary = k if t == 0 else k2
			var y := yon if t == 0 else -yon
			var kisi: Node3D = p if t == 0 else q
			var asagi := (t == 0) == buyuk_a
			var f := ((Vector3.DOWN * 0.9 + y * 0.35) if asagi else (Vector3.UP * 0.35 + y * 0.75 + ic * 0.25)).normalized()
			var n := -ic if t == 0 else ic
			n = (n - f * n.dot(f)).normalized()
			_el(kk, kisi, i * 1000 + t, m - f * 0.07 - n * 0.018, f, n, Vector3.DOWN * 0.7 - ic * 0.7, w1, 1.0)
			Ik.bitir(kk)


func _el(k: Dictionary, p: Node3D, no: int, bilek: Vector3, f: Vector3, n: Vector3, kutup: Vector3, w: float, bukum: float) -> void:
	var sol := (Ik.omuz(k) - p.global_position).dot(p.global_transform.basis.x) > 0.0
	Ik.uygula(k, bilek, kutup, f, n.cross(f) if sol else f.cross(n), w)
	if w > 0.4 and _kare - int(_w.get("p%d" % no, -999)) > 45:
		_w["p%d" % no] = _kare
		for ad: String in ["Index", "Middle", "Ring", "Pinky"]:
			Ik.buk(k, ad, [0.75 * bukum, 0.95 * bukum, 0.55 * bukum], n)
		Ik.buk(k, "Thumb", [0.35 * bukum, 0.45 * bukum], (n + f * 0.2).normalized())
