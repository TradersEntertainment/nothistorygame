extends "res://tests/_kumas43/poz_dok.gd"
## KUMAŞ 43 oyun karesi (pencereli; xvfb + opengl3): poz dökümüyle aynı zaman çizgisi, seçilen karelerde oyun durdurulup kişi başına
## istenen yönlerden kare alınır. Işık oyunun kendi gölgelendiricileri (scripts/level/isik.gd).
##   -- cikti=<klasör> modeller=a,b kareler=dur:3,yuru:3,kos:8 yonler=0,45,90 en=420 boy=640 ek=once
const KD := preload("res://scripts/level/isik.gd")
var _sec := {}
var _y: Array = []


func _ready() -> void:
	_arg.merge({"kareler": "dur:3,yuru:3,yuru:11,kos:8", "yonler": "0,45,90", "en": "420", "boy": "640", "ek": "", "uzak": "3.1"}, true)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sk := Sky.new()
	sk.sky_material = ProceduralSkyMaterial.new()
	e.sky = sk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-48, 32, 0)
	g.light_energy = 1.0
	g.shadow_enabled = true
	add_child(g)
	var z := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	z.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.6, 0.56)
	z.material_override = m
	add_child(z)
	KD.kur(self)
	super._ready()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kam.fov = 34.0
	for k in str(_arg["kareler"]).split(",", false):
		var p := k.split(":")
		if not _sec.has(p[0]):
			_sec[p[0]] = []
		(_sec[p[0]] as Array).append(int(p[1]))
	_arg["hareketler"] = ",".join(PackedStringArray(_sec.keys()))
	for y in str(_arg["yonler"]).split(",", false):
		_y.append(float(y))
	get_window().size = Vector2i(int(_arg["en"]), int(_arg["boy"]))


func _kare_bitti(ad: String, i: int) -> void:
	if not _sec.has(ad) or not i in _sec[ad]:
		return
	get_tree().paused = true
	var iz := _kam.global_transform
	for e: Dictionary in _k:
		var s: Node3D = e["k"]
		for y: float in _y:
			for q: Dictionary in _k:
				(q["k"] as Node3D).visible = q == e
			var yon := Basis(Vector3.UP, deg_to_rad(y)) * Vector3(0, 0, 1)     # kişi +Z'ye bakar: 0 = önden
			_kam.global_position = s.global_position + yon * float(_arg["uzak"]) + Vector3(0, 1.35, 0)
			_kam.look_at(s.global_position + Vector3(0, 0.86, 0))
			for t in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.save_png(str(_arg["cikti"]).path_join("%s_%s%d_y%d%s.png" % [e["ad"], ad, i, int(y), _arg["ek"]]))
	for q: Dictionary in _k:
		(q["k"] as Node3D).visible = true
	_kam.global_transform = iz
	get_tree().paused = false


func _bitir(e: Dictionary) -> void:
	print("CEK ", e["ad"])
