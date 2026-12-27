extends Node
## HALAYDA EL ELE: komşu iki kişinin avuçları aralarındaki tek noktada buluşur, parmaklar kapanır; kollar vuruşla öne arkaya salınır.
## (Rig'in "halay" kolu sabit açılıydı: bilek bileğe geçiyor, kimse kimseyi tutmuyordu.) class_name YOK: preload ile
##   var h := preload("res://scripts/level/halay_el.gd").new();  h.bolum = self;  wedding.add_child(h)
## Sıra bolum._halay: 0 halaybaşı; i'nin "r" eli i+1'in "l" elini tutar. Sondakinin boş eli yanında, Tolga girince ona uzanır.

const Ik := preload("res://scripts/level/el_ik.gd")
const UZAK := 26.0
var _bpm := 0.0

var bolum: Node = null
var _w := {}            # kişi kimliği + yan → ağırlık
var _pk := {}           # parmakları en son yazılan kare
var _t := 0.0
var _dt := 0.0
var _kare := 0


func _ready() -> void:
	name = "HalayEl"


func _process(dt: float) -> void:
	_dt += dt
	# Halayın ortak saati: ayaklar (Rig) ve eller aynı vuruşta; müzik yavaşlayınca hız bir saniyede iner, vuruş kesilmez
	var bas = (bolum.get("_halay") as Array)[0] if is_instance_valid(bolum) and not (bolum.get("_halay") as Array).is_empty() else null
	if is_instance_valid(bas) and bas.get("rig") != null:
		var h := float(bas.rig.halay_bpm)
		_bpm = h if _bpm <= 0.0 else move_toward(_bpm, h, dt * 16.0)
		Rig.halay_faz = fposmod(Rig.halay_faz + minf(dt, 0.1) * TAU * _bpm / 60.0 * 0.5, TAU * 2.0)
		Rig.halay_kare = Engine.get_process_frames()
	if is_instance_valid(bolum) and not RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.connect(_son, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.disconnect(_son)


func _kol(p: Node3D, yan: String) -> Dictionary:
	return Ik.kol(p.get_node_or_null("GDeri"), yan)


func _tutar(p) -> bool:
	return is_instance_valid(p) and p.is_visible_in_tree() and p.get("rig") != null and String(p.rig.activity).begins_with("halay")


func _son() -> void:
	var dt := minf(_dt, 0.1)
	_dt = 0.0
	if not is_instance_valid(bolum) or not is_inside_tree():
		return
	_t += dt
	_kare += 1
	var sira: Array = bolum.get("_halay")
	var kam := get_viewport().get_camera_3d()
	var bit := {}
	for i in sira.size():
		var p = sira[i]
		if not _tutar(p) or (kam and kam.global_position.distance_to(p.global_position) > UZAK):
			continue
		var kr := _kol(p, "r")
		if kr.is_empty():
			continue
		var ic: Vector3 = (p.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
		var sal := sin(Rig.halay_faz)
		var s: Node3D = sira[i + 1] if i + 1 < sira.size() and _tutar(sira[i + 1]) else null
		var kl := _kol(s, "l") if s else {}
		var o1 := Ik.omuz(kr)
		if not kl.is_empty():
			var o2 := Ik.omuz(kl)
			var ara := o2 - o1
			var yakin := ara.length() < 0.98
			var w1 := _agir(p, "r", yakin, dt)
			var w2 := _agir(s, "l", yakin, dt)
			if w1 <= 0.0:
				continue
			var ic2: Vector3 = (ic + (s.global_transform.basis.z * Vector3(1, 0, 1)).normalized()).normalized()
			var yon := (ara * Vector3(1, 0, 1)).normalized()
			var m := (o1 + o2) * 0.5 + Vector3.DOWN * (0.34 - 0.02 * absf(sal)) + ic2 * (0.10 + 0.07 * sal)
			_el(kr, p, "r", m, yon, -ic2, ic2, w1)
			_el(kl, s, "l", m, -yon, ic2, ic2, w2)
			bit[kr["skel"]] = kr
			bit[kl["skel"]] = kl
		else:
			# Sıranın sonu: el Tolga'ya uzanır ya da rahatça yanda durur
			var w := _agir(p, "r", true, dt)
			var dis: Vector3 = (p.global_transform.basis.x * Vector3(1, 0, 1)).normalized()
			if bolum.get("_tolga_in_halay"):      # açık avuç, parmaklar Tolga'ya (yumruk gibi kapalı, bileği kırık duruyordu)
				_el(kr, p, "r", o1 + dis * 0.50 + Vector3.DOWN * (0.25 - 0.02 * absf(sal)) + ic * (0.12 + 0.04 * sal), dis, Vector3.UP * 0.8 + ic * 0.5, ic, w, true)
			else:
				_el(kr, p, "r", o1 + dis * 0.13 + Vector3.DOWN * 0.50 + ic * (0.05 + 0.05 * sal), dis, -dis, ic, w)
			bit[kr["skel"]] = kr
	for k: Dictionary in bit.values():
		Ik.bitir(k)


func _agir(p: Node3D, yan: String, tut: bool, dt: float) -> float:
	var ad := "%d%s" % [p.get_instance_id(), yan]
	_w[ad] = move_toward(float(_w.get(ad, 0.0)), 1.0 if tut else 0.0, dt * 1.6)
	return smoothstep(0.0, 1.0, float(_w[ad]))


## m: iki avucun buluştuğu nokta; yon: komşuya; aya: avucun baktığı yön
func _el(k: Dictionary, p: Node3D, yan: String, m: Vector3, yon: Vector3, aya: Vector3, ic: Vector3, w: float, acik := false) -> void:
	var f := ((Vector3.DOWN * 0.22 + yon * 0.95 + ic * 0.22) if acik else (Vector3.DOWN * 0.80 + yon * 0.50 + ic * 0.12)).normalized()
	var n := (aya - f * aya.dot(f)).normalized()
	# Serçeden işarete: kişinin kendi sağ elinde f×n, solunda n×f (yerel +x kişinin solu)
	var sol := (Ik.omuz(k) - p.global_position).dot(p.global_transform.basis.x) > 0.0
	var a := n.cross(f) if sol else f.cross(n)
	Ik.uygula(k, m - f * 0.078 - n * 0.020, Vector3.DOWN * 0.6 - ic * 0.8 - yon * 0.15, f, a, w)
	var ad := "%d%s" % [p.get_instance_id(), yan]
	if w > 0.4 and _kare - int(_pk.get(ad, -999)) > 45:      # parmak kemikleri animasyonsuz: yazılan poz kalır
		_pk[ad] = _kare
		for q: String in ["Index", "Middle", "Ring", "Pinky"]:
			Ik.buk(k, q, [0.16, 0.24, 0.16] if acik else [0.75, 0.95, 0.55], n)
		Ik.buk(k, "Thumb", [0.08, 0.12] if acik else [0.35, 0.45], (n + f * 0.2).normalized())
