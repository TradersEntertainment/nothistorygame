extends Node3D
## Yerde yem arayan küçük kuş sürüsü (güvercin, karga, martı). Eşinir, seker, etrafına bakar; oyuncu ya da biri
## yaklaşınca kanat çırpıp havalanır, ortalık sakinleşince yerine konar. class_name yok, preload ile kullanılır:
##   KUS.kur(ebeveyn, [Vector3, …], {"tur": "karga", "kacis": Vector3(1, 0, 0), "seed": 3})
## Model canli_kit'ten (kesit halkalı gövde); kit kuşu 0,86 m boyunda çizer, burada gerçek boyuna indirilir.

const CK := preload("res://scripts/world/ist/canli_kit.gd")
const BOY := {"guvercin": 0.4, "karga": 0.56, "marti": 0.7}
const KAPALI_L := Vector3(0, -1.3, 0.1)      # kanat gövdeye yatık (canli_kit.poz "dur")
const KAPALI_R := Vector3(0, 1.3, -0.1)
const GORUS := 55.0
const BELIR := 0.5         # belirirken ve kaybolurken büyüme/küçülme süresi (gökte birden var ya da yok olmasın)

var ur := 4.2              # kaçma uzaklığı (oyuncu)
var kacis := Vector3.ZERO  # verilirse hep bu yöne havalanır (duvarın içinden geçmesin)
var _k: Array = []
var _rng := RandomNumberGenerator.new()
var _bak := 0.0
var _ses := 0.0


static func kur(parent: Node, yerler: Array, opt := {}) -> Node3D:
	var s: Node3D = (load("res://scripts/level/kus_suru.gd") as GDScript).new()
	s.name = "KusSuru"
	parent.add_child(s)
	s.call("_kur", yerler, opt)
	return s


func _kur(yerler: Array, opt: Dictionary) -> void:
	var tur: String = opt.get("tur", "guvercin")
	_rng.seed = int(opt.get("seed", 1453))
	ur = float(opt.get("ur", ur))
	kacis = opt.get("kacis", Vector3.ZERO)
	var renkler: Array = {"karga": [Color("26262b"), Color("2c2b30")], "marti": [Color("f4f2ec")],
		"guvercin": [Color("8a8e98"), Color("767b88"), Color("9c978f"), Color("a9a7a4")]}[tur]
	for i in yerler.size():
		var kd: Dictionary = CK.dugum("marti" if tur == "marti" else "guvercin", {"lod": 1, "golge": false, "renk": renkler[i % renkler.size()]})
		var n: Node3D = kd["root"]
		add_child(n)
		n.position = yerler[i]
		n.rotation.y = _rng.randf() * TAU
		var b := float(BOY[tur]) * _rng.randf_range(0.92, 1.06)
		n.scale = Vector3.ONE * b
		for m in n.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visibility_range_end = GORUS
		var d := {"n": n, "p": kd["p"], "ev": yerler[i], "b": b, "hal": 0, "t": _rng.randf() * 3.0, "faz": _rng.randf() * TAU,
			"yem": _rng.randf_range(0.6, 3.0), "v": Vector3.ZERO, "bekle": 0.0, "adim": 0.0}
		_kanat(d, 0.0, 0.0)
		_k.append(d)


## ac: 0 kapalı, 1 açık; vur: kanat vuruşu (radyan)
func _kanat(d: Dictionary, ac: float, vur: float) -> void:
	var p: Dictionary = d["p"]
	if p.has("kanat_l"):
		(p["kanat_l"] as Node3D).rotation = KAPALI_L.lerp(Vector3(0, 0, -vur), ac)
	if p.has("kanat_r"):
		(p["kanat_r"] as Node3D).rotation = KAPALI_R.lerp(Vector3(0, 0, vur), ac)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _k.is_empty():
		return
	var goz := cam.global_position
	if goz.distance_to(to_global(_k[0]["ev"])) > GORUS + 12.0:
		return
	_ses = maxf(_ses - dt, 0.0)
	_bak -= dt
	if _bak <= 0.0:
		_bak = 0.3
		_urkut(goz)
	for d: Dictionary in _k:
		match int(d["hal"]):
			0: _yerde(d, dt)
			1: _havada(d, dt)
			2: _in(d, dt)


func _yakinda(at: Vector3, goz: Vector3, r: float, kisiler: Array[Node]) -> Vector3:
	if Vector2(at.x - goz.x, at.z - goz.z).length() < r and absf(goz.y - at.y) < 4.0:
		return goz
	for o in kisiler:
		var k := o as Node3D
		if k and k.global_position.distance_squared_to(at) < r * r * 0.16 and k.is_visible_in_tree():
			return k.global_position
	return Vector3.INF


func _urkut(goz: Vector3) -> void:
	var kisiler := get_tree().get_nodes_in_group("persons")      # kuş başına değil, bir kez
	for d: Dictionary in _k:
		var n: Node3D = d["n"]
		if int(d["hal"]) == 0 and float(d["bekle"]) <= 0.0:
			var kim := _yakinda(n.global_position, goz, ur, kisiler)
			if kim != Vector3.INF:
				# biri havalanınca yakınındakiler de kalkar
				for e: Dictionary in _k:
					if int(e["hal"]) == 0 and float(e["bekle"]) <= 0.0 and (e["n"] as Node3D).position.distance_to(n.position) < 3.2:
						e["bekle"] = 0.02 + _rng.randf() * 0.45
						e["v"] = _yon((e["n"] as Node3D).global_position, kim)
				return
		elif int(d["hal"]) == 1 and float(d["t"]) > 14.0 and not n.visible and _yakinda(to_global(d["ev"]), goz, ur * 2.2, kisiler) == Vector3.INF:
			var bas := (d["ev"] as Vector3) + Vector3(_rng.randf_range(-5, 5), 13.0, _rng.randf_range(-5, 5)) - (kacis if kacis != Vector3.ZERO else Vector3.ZERO)
			if _goruluyor(to_global(bas)):      # bakılan gökte belirmez: başka yana bakılınca döner
				continue
			d["hal"] = 2
			d["t"] = 0.0
			n.visible = true
			n.scale = Vector3.ONE * float(d["b"]) * 0.02
			n.position = bas
			d["v"] = n.position


## Oyuncunun ekranında mı (kenarına az pay): nokta kameranın önünde, bakış konisinde ve görünme sınırının içinde
func _goruluyor(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var v := p - cam.global_position
	var en := get_viewport().get_visible_rect().size
	var yari := atan(tan(deg_to_rad(cam.fov) * 0.5) * Vector2(en.x / maxf(en.y, 1.0), 1.0).length())
	return v.length() < GORUS and (-cam.global_transform.basis.z).angle_to(v) < yari + 0.12


func _yon(at: Vector3, kim: Vector3) -> Vector3:
	var y := kacis if kacis != Vector3.ZERO else at - kim
	y.y = 0.0
	y = y.normalized() if y.length() > 0.05 else Vector3.BACK
	return y.rotated(Vector3.UP, _rng.randf_range(-0.5, 0.5)) * _rng.randf_range(2.6, 3.8) + Vector3.UP * _rng.randf_range(2.6, 3.6)


func _yerde(d: Dictionary, dt: float) -> void:
	var n: Node3D = d["n"]
	var p: Dictionary = d["p"]
	if float(d["bekle"]) > 0.0:
		d["bekle"] = float(d["bekle"]) - dt
		if float(d["bekle"]) <= 0.0:
			d["hal"] = 1
			d["t"] = 0.0
			n.remove_from_group("hayvanlar")      # havada: zemin denetimi sayılmaz
			if _ses <= 0.0:
				_ses = 0.5
				Audio.sfx_at("kanat", n, -2.0, 1.24)
		return
	d["t"] = float(d["t"]) + dt
	var t: float = d["t"]
	# yem gagalama: kısa kısa eğilir; arada başını kaldırıp bakınır, iki sekişle yer değiştirir
	var e := 0.0
	if t > float(d["yem"]):
		var u := (t - float(d["yem"])) * 3.2
		if u >= 3.0:
			d["t"] = 0.0
			d["yem"] = _rng.randf_range(0.5, 2.6)
			if _rng.randf() < 0.45:
				d["adim"] = 1.0
				var ev: Vector3 = d["ev"]
				var hd := ev + Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6)) - n.position
				if hd.length() > 0.1:
					n.rotation.y = atan2(hd.x, hd.z)
		else:
			e = absf(sin(u * PI))
	(p["govde"] as Node3D).rotation.x = e * 0.5
	if p.has("bas"):
		(p["bas"] as Node3D).rotation = Vector3(e * 0.9, sin(t * 1.3 + float(d["faz"])) * 0.5 * (1.0 - e), 0)
	if float(d["adim"]) > 0.0:
		d["adim"] = maxf(float(d["adim"]) - dt * 2.4, 0.0)
		var on := n.transform.basis.z.normalized() * dt * 0.32
		n.position = Vector3(n.position.x + on.x, (d["ev"] as Vector3).y + absf(sin(float(d["adim"]) * TAU)) * 0.025, n.position.z + on.z)


func _havada(d: Dictionary, dt: float) -> void:
	var n: Node3D = d["n"]
	d["t"] = float(d["t"]) + dt
	var t: float = d["t"]
	if not n.visible:
		return
	# Görünme sınırını geçene dek uçar; sınıra gelirken küçülür (6 sn sonra havada siliniyordu)
	var cam := get_viewport().get_camera_3d()
	var uz := cam.global_position.distance_to(n.global_position) if cam else GORUS
	var kal := clampf((GORUS - uz) / 4.0, 0.0, 1.0) if t < 30.0 else clampf(1.0 - (t - 30.0) / BELIR, 0.0, 1.0)
	if kal <= 0.0:
		n.visible = false
		n.scale = Vector3.ONE * float(d["b"])
		return
	n.scale = Vector3.ONE * float(d["b"]) * maxf(kal, 0.02)
	var v: Vector3 = d["v"]
	v = Vector3(v.x, v.y, v.z) * (1.0 + minf(t, 1.5) * 0.45)
	n.global_position += v * dt
	n.rotation.y = lerp_angle(n.rotation.y, atan2(v.x, v.z) - global_rotation.y, minf(dt * 7.0, 1.0))
	(d["p"]["govde"] as Node3D).rotation.x = lerpf((d["p"]["govde"] as Node3D).rotation.x, -0.45, minf(dt * 6.0, 1.0))
	_kanat(d, minf(t * 7.0, 1.0), 0.15 + sin(t * 44.0 + float(d["faz"])) * 0.85)


func _in(d: Dictionary, dt: float) -> void:
	var n: Node3D = d["n"]
	d["t"] = float(d["t"]) + dt / 3.4
	var t := minf(float(d["t"]), 1.0)
	var ev: Vector3 = d["ev"]
	var bas: Vector3 = d["v"]
	var g := ease(t, -1.6)
	n.scale = Vector3.ONE * float(d["b"]) * clampf(t * 3.4 / BELIR, 0.02, 1.0)
	n.position = bas.lerp(ev, g)
	n.rotation.y = atan2(ev.x - bas.x, ev.z - bas.z)
	(d["p"]["govde"] as Node3D).rotation.x = -0.3 * (1.0 - t)
	_kanat(d, clampf((1.0 - t) * 8.0, 0.0, 1.0), 0.2 + sin(t * 110.0 + float(d["faz"])) * 0.6)
	if t >= 1.0:
		n.position = ev
		n.scale = Vector3.ONE * float(d["b"])
		n.add_to_group("hayvanlar")
		d["hal"] = 0
		d["t"] = 0.0
