extends Node3D
## Hafif sınama sahnesi: yalnız arazi + düz su + gök + ozel_<ad>.gd (şehir YOK). Tasarım turu içindir; kabul kareleri kare.gd ile çekilir.
##   kos.sh -s res://docs/_kanit_semt/s3/arac/hafif.tscn kamera=… out=… ozel=koy sec=… [kare=…] [isik=…] [en=960] [kit=…]
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const SEMT := "res://scripts/world/ist/semt/"
var ay := {}
var cam: Camera3D
var gunes: DirectionalLight3D
var we: WorldEnvironment


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	if ay.has("kit"):
		load(SEMT + "ozel_s3.gd").set("kit", load(ay["kit"]))
	get_window().size = Vector2i(int(ay.get("en", "960")), int(ay.get("en", "960")) * 9 / 16)
	cam = Camera3D.new()
	cam.far = 40000.0
	cam.near = 0.1
	add_child(cam)
	gunes = DirectionalLight3D.new()
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = 400.0
	add_child(gunes)
	we = WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.sky = Sky.new()
	add_child(we)
	for ad: String in String(ay.get("ozel", "")).split(",", false):
		var kok := Node3D.new()
		add_child(kok)
		load(SEMT + "ozel_%s.gd" % ad).call("kur", kok, "kare")
	var su := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16000, 16000)
	su.mesh = pm
	su.position = Vector3(500, 0, -500)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.19, 0.24)
	m.roughness = 0.25
	su.material_override = m
	add_child(su)
	_calis.call_deferred()


func _yer(q: Array) -> Vector3:
	var p := IstGeo.w2(float(q[0]), float(q[1]))
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + float(q[2]), p.y)


var _ar := {}
func _arazi(m: Vector2, r: float, ad: float) -> void:
	var c := Vector2i(roundi(m.x / 150.0), roundi(m.y / 150.0))
	if _ar.has(c):
		return
	_ar[c] = true
	var n := int(r * 2.0 / ad) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			var x := c.x * 150.0 - r + i * ad
			var z := c.y * 150.0 - r + j * ad
			var y := IstGeo.h(x, z)
			st.set_color(Color(0.20, 0.21, 0.09).lerp(Color(0.27, 0.22, 0.13), 0.5 + 0.5 * sin(x * 0.03) * cos(z * 0.023)))
			st.add_vertex(Vector3(x, y, z))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			for q: int in [a, a + 1, a + n + 1, a, a + n + 1, a + n]:
				st.add_index(q)
	st.generate_normals()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = 1.0
	mt.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mt
	add_child(mi)


func _calis() -> void:
	var out: String = ay["out"]
	DirAccess.make_dir_recursive_absolute(out)
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ay["kamera"]))
	var sec := String(ay.get("sec", "")).split(",", false)
	var kare := String(ay.get("kare", "")).split(",", false)
	for semt: String in K:
		if not sec.is_empty() and not semt in sec:
			continue
		for k: String in K[semt]:
			if not kare.is_empty() and not k in kare:
				continue
			var q: Dictionary = K[semt][k]
			cam.fov = float(q.get("fov", 70.0))
			cam.global_position = _yer(q["goz"])
			cam.look_at(_yer(q["bak"]), Vector3.UP)
			var b := _yer(q["bak"])
			_arazi(Vector2(b.x, b.z), 420.0, 6.0)
			for kip: String in String(ay.get("isik", "gunduz")).split(","):
				Gun.ortama(kip, we, gunes)
				we.environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
				we.environment.fog_density = 0.00012
				if kip == "gunduz":
					gunes.rotation_degrees = Vector3(-46, 130, 0)
				gunes.directional_shadow_max_distance = 400.0
				load(SEMT + "ozel_s3.gd").call("isik", kip)
				for i in 3:
					await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.save_jpg(out.path_join("%s_%s_%s.jpg" % [semt, k, kip]), 0.88)
				print("HAFIF %s_%s_%s" % [semt, k, kip])
	get_tree().quit()
