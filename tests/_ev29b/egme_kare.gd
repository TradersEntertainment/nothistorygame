extends Node3D
## G29b eğme önce/sonra kareleri: aynı model üç kez yan yana — (sol) ham ev3 modeli, (orta) çarpışmaya eğilmiş model +
## prosedürel ekler, (sağ) prosedürel ev (çarpışmanın görüntüsü). Üç açı: cephe düz, 3/4, yan.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_ev29b/egme_kare.tscn -- --out=KLASÖR --anahtar="ad!sınıf" --vt=v,tip [--anahtar=… --vt=…]
## Satır: EGMEKARE dosya

var out := "user://egme_kare"
var isler: Array = []
var cam: Camera3D


func _ready() -> void:
	IstSehir.v2 = true
	var an := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--anahtar="):
			an = a.substr(10)
		elif a.begins_with("--vt="):
			var q := a.substr(5).split(",")
			isler.append([an, int(q[0]), q[1]])
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.7, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var yer := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 40)
	yer.mesh = pm
	var ym := StandardMaterial3D.new()
	ym.albedo_color = Color(0.45, 0.42, 0.38)
	yer.material_override = ym
	add_child(yer)
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	for is_: Array in isler:
		await _is(String(is_[0]), int(is_[1]), String(is_[2]))
	print("EGMEKARE BITTI")
	get_tree().quit(0)


func _is(an: String, v: int, tip: String) -> void:
	var kok := Node3D.new()
	add_child(kok)
	var d := IstEvler.dims(v)
	var ara := maxf(d.x, 6.0) + 4.0
	var ad := IstEvModel.taban(an)
	var ham := GModel.pismis_ag(ad, IstEvModel.hedef(ad), true)
	var egik := IstEvModel.ags(an, true)
	var pros := IstEvler.mesh(v, tip, 0)
	var ekm := IstEvModel.ek_ag(v, tip, an)
	for m: Mesh in ham:
		_koy(kok, m, Vector3(-ara, 0, 0))
	for m: Mesh in egik:
		_koy(kok, m, Vector3.ZERO)
	if ekm:
		_koy(kok, ekm, Vector3.ZERO)
	if pros:
		_koy(kok, pros, Vector3(ara, 0, 0))
	var mer := Vector3(0, d.y * 0.55, 0)
	var uz := ara * 2.6
	var bakis := {"cephe": Vector3(0, d.y * 0.5, uz), "ucceyrek": Vector3(uz * 0.55, d.y * 0.9, uz * 0.8), "yan": Vector3(uz, d.y * 0.6, 2.0)}
	var dosya := ("%s_%d_%s" % [ad, v, tip]).validate_filename()
	for b: String in bakis:
		cam.global_position = mer + bakis[b]
		cam.look_at(mer, Vector3.UP)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var yol := out.path_join("%s_%s.jpg" % [dosya, b])
		img.save_jpg(yol, 0.88)
		print("EGMEKARE ", yol)
	kok.queue_free()
	await get_tree().process_frame


func _koy(kok: Node3D, m: Mesh, p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	kok.add_child(mi)
