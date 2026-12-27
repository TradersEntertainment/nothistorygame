extends Node3D
## Kısa yakın kare için kurulan dünyanın ne kadarı kadraja giriyor: her üst parçanın kurulum süresi, kadrajdaki örnek sayısı, en yakın uzaklığı.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yakin_olc.tscn --kip=tam|yakin

class Olc extends CampDay:
	func _s(ad: String, t: int) -> void:
		print("YAKINOLC sure %s %d" % [ad, Time.get_ticks_msec() - t])
	func _build_ground() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("ground", t)
	func _build_kitchen() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("kitchen", t)
	func _build_chicken_yard() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("chicken", t)
	func _build_calligrapher() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("calligrapher", t)
	func _build_interpreter() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("interpreter", t)
	func _build_artillery() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("artillery", t)
	func _build_archery() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("archery", t)
	func _build_mess() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("mess", t)
	func _build_market() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("market", t)
	func _build_otag() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("otag", t)
	func _build_tents() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("tents+scenery", t)
	func _build_scenery() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("scenery", t)
	func _build_mud() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("mud", t)
	func _clutter() -> void:
		var t := Time.get_ticks_msec()
		super()
		_s("clutter", t)

var kam: Camera3D
var _say := {}


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	print("YAKINOLC bas")
	var c: CampDay = Olc.new()
	if "--kip=yakin" in OS.get_cmdline_user_args():
		c.kadraj = preload("res://scripts/level/kadraj.gd").kur(Vector3(-4.75, 0, -18.75), Vector3(-5.75, 0, -21.12), {"aci": 90.0, "uzak": 600.0})
	add_child(c)
	print("YAKINOLC kuruldu %d ms" % (Time.get_ticks_msec() - t0))
	var yer := func(x: float, z: float) -> Vector3: return Vector3(x, CampDay.height(x, z), z)
	kam = Camera3D.new()
	kam.fov = 72.0
	kam.far = 4000.0
	add_child(kam)
	kam.look_at_from_position(yer.call(-4.75, -18.75) + Vector3(0, 1.62, 0), (yer.call(-6.35, -20.9) + yer.call(-5.15, -21.35)) * 0.5 + Vector3(0, 1.22, 0))
	kam.make_current()
	for i in 90:
		await get_tree().process_frame
	print("YAKINOLC dugum %d ses %s" % [get_tree().get_node_count(), str(_sesler(self))])
	var pl: Array[Plane] = []
	var g := kam.global_transform
	var ty := tan(deg_to_rad(kam.fov * 0.5))
	var tx := ty * 16.0 / 9.0
	for n: Vector3 in [Vector3(1, 0, tx), Vector3(-1, 0, tx), Vector3(0, 1, ty), Vector3(0, -1, ty)]:      # dışarısı pozitif (yerel −z ileri)
		pl.append(Plane((g.basis * n).normalized(), g.origin))
	_tara(self, "", pl)
	var ad := _say.keys()
	ad.sort_custom(func(a: String, b: String) -> bool: return _say[a][4] > _say[b][4])
	print("YAKINOLC ad | kadrajda | disarida | en yakin m | en buyuk aci | kadraj disi")
	for a: String in ad:
		print("YAKINOLC %s | %d | %d | %.1f | %.4f" % [a, _say[a][0], _say[a][1], _say[a][2], _say[a][4]])
	get_tree().quit()


func _sesler(n: Node) -> Array:
	var o: Array = []
	for a in n.find_children("*", "AudioStreamPlayer3D", true, false):
		if (a as AudioStreamPlayer3D).playing:
			o.append("%s %.0f m %.0f dB" % [String(n.get_path_to(a)).left(60), (a as Node3D).global_position.distance_to(kam.global_position), (a as AudioStreamPlayer3D).volume_db])
	return o


func _etiket(n: Node) -> String:
	var y: Array = []
	var p := n
	while p != self and p != null:
		var s := (p.get_script() as Script).get_global_name() if p.get_script() else &""
		y.push_front(String(p.name).left(26) + ("<%s>" % s if s != &"" else ""))
		p = p.get_parent()
	return "/".join(y.slice(0, 4))


func _tara(n: Node, _u: String, pl: Array[Plane]) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	if n is GeometryInstance3D:
		var kt: Array = []
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			var m: MultiMesh = n.multimesh
			var ab := m.mesh.get_aabb()
			var say := m.visible_instance_count if m.visible_instance_count >= 0 else m.instance_count
			var xs: Array = n.get_meta("xforms", [])      # başsız sunucu örnek dönüşümlerini saklamaz
			for i in say:
				if i < xs.size():
					kt.append((n as Node3D).global_transform * (xs[i] as Transform3D) * ab)
			if xs.is_empty():
				kt.append(AABB(kam.global_position - g_ileri() * 3000.0, Vector3.ONE))
		else:
			kt.append((n as Node3D).global_transform * (n as VisualInstance3D).get_aabb())
		var e := _etiket(n)
		if not _say.has(e):
			_say[e] = [0, 0, INF, 0, 0.0]
		for b: AABB in kt:
			var d := _uzak(b)
			var gor := true
			for p in pl:
				if p.distance_to(b.get_support(-p.normal)) > 0.0:
					gor = false
					break
			var ve: float = (n as GeometryInstance3D).visibility_range_end
			if ve > 0.0 and d > ve:
				gor = false
			if gor:
				_say[e][0] += 1
				_say[e][2] = minf(_say[e][2], d)
				_say[e][4] = maxf(_say[e][4], b.size.length() / maxf(d, 0.5))
			else:
				_say[e][1] += 1
	for k in n.get_children():
		_tara(k, "", pl)


func g_ileri() -> Vector3:
	return -kam.global_basis.z


func _uzak(b: AABB) -> float:
	var o := kam.global_position
	return o.distance_to(o.clamp(b.position, b.end))
