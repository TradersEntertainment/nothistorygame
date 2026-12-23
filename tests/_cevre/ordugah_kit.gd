extends Node3D
## ordugah_kit.tscn -- out=<dizin> : ordugâh kitinin parçaları tek başına (F1): düz toprak, ordugâhın göğü ve güneşi. Bölüm yüklemeden saniyeler
## içinde kare. Ortam: SAHNE=dokum|akis|mutfak|meydan|pazar|esir|siper|parca · KAM="px,py,pz>hx,hy,hz@fov;…" · PARCA="küme/parça@x,y,z,don;…"
const KIT := preload("res://scripts/world/ist/ordugah_yakin_kit.gd")
const HAVA := preload("res://scripts/world/ist/ordugah_hava.gd")


func _ready() -> void:
	var out := "user://ordugah_kit"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	seed(1453)
	var g := (load("res://scripts/level/camp_day.gd") as GDScript).new() as Node3D      # yalnız göğü ve güneşi: ağaca eklenmez, _ready koşmaz
	g._build_sky()
	for n in g.get_children():
		g.remove_child(n)
		add_child(n)
	var gunes: DirectionalLight3D = g._sun
	var yer := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	yer.mesh = pm
	var ym := StandardMaterial3D.new()
	ym.albedo_color = Color("8a7050")
	ym.roughness = 0.95
	yer.material_override = ym
	add_child(yer)
	var hv := Node3D.new()
	add_child(hv)
	HAVA.gok(hv, "gunduz", gunes)
	var s := OS.get_environment("SAHNE")
	if s in ["dokum", "akis"]:
		var y: Dictionary = KIT.dokumhane(self, Vector3.ZERO)
		if s == "akis":
			_akis(y)
	elif s == "keci":
		var kc := Goat.new()
		kc.set_process(false)
		add_child(kc)
		kc.rotation.y = 0.9
		KIT.kil_giydir(kc)
	elif s != "" and s != "parca" and s != "iz":
		(load("res://scripts/world/ist/ordugah_yakin_kit.gd") as GDScript).call(s, self)
	if s == "iz":
		var l: Array = []
		var hf := func(_x: float, _z: float) -> float: return 0.0
		KIT.iz_yolu(l, [Vector3(-0.5, 0, 4), Vector3(-0.2, 0, -8), Vector3(3, 0, -20)], 0, hf, 0.52, 0.12, 622)
		KIT.iz_yolu(l, [Vector3(1.0, 0, 4), Vector3(0.7, 0, -8), Vector3(-3, 0, -20)], 1, hf, 0.62, 0.10, 640)
		var g := Vector3(gunes.transform.basis.z.x, 0, gunes.transform.basis.z.z).normalized()
		(KIT.izler(self, l).material_override as ShaderMaterial).set_shader_parameter("gunes", g)
		(KIT.tekerlek_izi(self, [Vector3(-2.2, 0, 4), Vector3(-2.0, 0, -8), Vector3(-6, 0, -20)], hf).material_override as ShaderMaterial).set_shader_parameter("gunes", g)
	if OS.has_environment("PARCA"):
		var l: Array = []
		for q in OS.get_environment("PARCA").split(";"):
			var v := q.split("@")
			var ad := v[0].split("/")
			var k := v[1].split_floats(",") if v.size() > 1 else PackedFloat64Array([0, 0, 0, 0])
			l.append([ad[0], ad[1], KIT.yer(k[0], k[1], k[2], k[3] if k.size() > 3 else 0.0)])
		KIT.kur(self, l, "Parca")
	var cam := Camera3D.new()
	cam.far = 4000.0
	add_child(cam)
	cam.make_current()
	var i := 0
	for q in OS.get_environment("KAM").split(";"):
		var f := q.split("@")
		var u := f[0].split(">")
		var a := u[0].split_floats(",")
		var b := u[1].split_floats(",")
		cam.fov = float(f[1]) if f.size() > 1 else 72.0
		cam.look_at_from_position(Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2]))
		for k in 14:
			for c in get_tree().root.find_children("*", "CanvasLayer", false, false):
				(c as CanvasLayer).visible = false
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, s, i], 0.93)
		print("KARE ", s, "_", i, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " ", Time.get_ticks_msec() / 1000.0, " sn")
		i += 1
	get_tree().quit()


func _akis(y: Dictionary) -> void:
	for i in 2:
		var t := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.32
		c.bottom_radius = 0.32
		c.height = 0.02
		t.mesh = c
		t.material_override = KIT.tunc_yuzu(0.32, i * 3.1, 0.8 if i == 0 else 0.0)
		add_child(t)
		t.position = Vector3(-1.4 + i * 1.4, 0.80, 1.4)
		if i == 1:
			(t.material_override as ShaderMaterial).set_shader_parameter("vurus", 1.0)
	var ak := MeshInstance3D.new()
	ak.mesh = KIT.akis_ag()
	ak.material_override = KIT.akis_malzeme()
	add_child(ak)
	ak.position = Vector3(0, 1.10, 1.4)
	ak.scale = Vector3(1, 0.60, 1)
	for a: String in ["isik", "kivilcim", "isi"]:
		var n := y.get(a) as Node3D
		if n == null:
			continue
		n.visible = true
		n.position = Vector3(0, 0.95, 1.4)
		if n is OmniLight3D:
			(n as OmniLight3D).light_energy = 1.7
		if n is CPUParticles3D:
			(n as CPUParticles3D).emitting = true
