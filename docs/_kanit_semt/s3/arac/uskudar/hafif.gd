extends Node3D
## Hafif sınama sahnesi: v2'nin arazisi, denizi, göğü ve karşı kıyıları (IstSehir YOK: birkaç saniyede açılır) + ozel_<ad>.gd kurucuları.
##   docs/_kanit_semt/s3/arac/kos.sh -s res://docs/_kanit_semt/s3/arac/uskudar/hafif.tscn kamera=DOSYA out=KLASÖR kit=DOSYA ozel=uskudar,kiz_kulesi
##       [sec=…] [kare=…] [isik=gunduz,aksam,gece] [en=960] [galeri=1] [duzle=1] [eski=1] [denet=1: yer denetimi; kare= verilmişse sonra kareleri de çeker] [dok=1] [horn=1: eski dünya, kamera x y z]
## kamera.json biçimi kare.gd ile aynı. Işık satırı kare.gd'nin _isik'i ile aynı.
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const SEMT := "res://scripts/world/ist/semt/"
var cam: Camera3D
var dunya: Node3D
var ay := {}
var S3: GDScript


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	S3 = load(SEMT + "ozel_s3.gd")
	if ay.has("kit"):
		S3.set("kit", load(ay["kit"]))
	var en := int(ay.get("en", "960"))
	get_window().size = Vector2i(en, en * 9 / 16)
	cam = Camera3D.new()
	cam.far = 40000.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	cam.global_position = _yer([2900, 1900, 40.0])
	var t0 := Time.get_ticks_msec()
	IstDunya.butce_us = 250000
	IstDunya.sehir_bagla = false
	if ay.has("duzle"):
		var o := IstGeo.w2(2900.0, 1900.0)
		IstGeo.duzle(o, 9.0, IstGeo.h(o.x, o.y), 13.0)
	dunya = IstDunya.build(self, String(ay.get("isik", "gunduz")).begins_with("gece"), cam.global_position)
	dunya.izle = cam
	print("HAFIF dunya_ms=%d" % (Time.get_ticks_msec() - t0))
	if not ay.has("eski"):
		for ad: String in String(ay.get("ozel", "")).split(",", false):
			var kok := Node3D.new()
			kok.name = "Ozel_" + ad
			dunya.add_child(kok)
			var t1 := Time.get_ticks_msec()
			load(SEMT + "ozel_%s.gd" % ad).call("kur", kok, "kare")
			print("HAFIF ozel=%s ms=%d dugum=%d" % [ad, Time.get_ticks_msec() - t1, kok.find_children("*", "GeometryInstance3D", true, false).size()])
	if ay.has("horn"):      # eski dünya: Haliç dünyası tek başına (dunya gizli kalır, gök ve güneş onun)
		var h := HornWorld.new()
		h.region_name = "land_walls"
		h.night = String(ay.get("isik", "gunduz")).begins_with("gece")
		h.position = Vector3(0, 300, 0)
		add_child(h)
		h.build()
		var k := Node3D.new()
		k.position = h.position
		add_child(k)
		load(SEMT + "ozel_kiz_kulesi_eski.gd").call("kur", k, "")
		ay["horn_y"] = 300.0
		print("HAFIF horn kuruldu, kule=%s" % (k.get_child_count() > 0))
	if ay.has("denet"):
		load("res://docs/_kanit_semt/s3/arac/uskudar/denet.gd").call("kos", dunya)
		if not ay.has("kare"):
			get_tree().quit()
			return
	if ay.has("galeri"):
		load("res://docs/_kanit_semt/s3/arac/uskudar/galeri.gd").call("kur", dunya, S3)
	_calis.call_deferred()


func _yer(q: Array) -> Vector3:
	if ay.has("horn_y"):      # e, n, h yerine doğrudan eski dünya x, y, z
		return Vector3(q[0], float(q[1]) + 300.0, q[2])
	var p := IstGeo.w2(float(q[0]), float(q[1]))
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + float(q[2]), p.y)


func _isik(kip: String) -> void:
	var we: WorldEnvironment = dunya.find_child("Gok", true, false)
	Gun.ortama(kip, we, dunya._sun)
	we.environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	if kip == "gunduz":
		dunya._sun.rotation_degrees = Vector3(-46, 130, 0)
	dunya._sun.directional_shadow_max_distance = 400.0
	we.environment.glow_enabled = true
	we.environment.adjustment_enabled = true
	dunya._pus_y = INF
	S3.call("isik", kip)


func _calis() -> void:
	await get_tree().process_frame
	var out: String = ay["out"]
	DirAccess.make_dir_recursive_absolute(out)
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ay["kamera"]))
	var sec := String(ay.get("sec", "")).split(",", false)
	var kare := String(ay.get("kare", "")).split(",", false)
	for semt: String in K:
		if not sec.is_empty() and not semt in sec:
			continue
		for k: String in K[semt]:
			if not kare.is_empty() and not k in kare or not K[semt][k] is Dictionary:
				continue
			var q: Dictionary = K[semt][k]
			cam.fov = float(q.get("fov", 70.0))
			cam.global_position = _yer(q["goz"])
			cam.look_at(_yer(q["bak"]), Vector3.UP)
			RenderingServer.render_loop_enabled = false
			IstDunya.butce_us = 3000000
			for i in 6:
				await get_tree().process_frame
			IstDunya.butce_us = 2000
			for kip: String in String(ay.get("isik", "gunduz")).split(","):
				_isik(kip)
				await _cek(out.path_join("%s_%s_%s.jpg" % [semt, k, kip]))
	print("HAFIF BITTI")
	get_tree().quit(0)


func _cek(yol: String) -> void:
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg(yol, 0.9)
	RenderingServer.render_loop_enabled = false
	print("HAFIF %s cizim=%d ucgen=%d ms=%d konum=%s" % [yol.get_file(), dc, pr, Time.get_ticks_msec() - t0, cam.global_position])
	for c in dunya.get_children():
		if String(c.name).begins_with("Ozel_"):
			print("  SAYIM %s %s" % [c.name, _say(c)])


## Bu karede çizilen düğüm ve üçgen (gölge geçişi hariç): görüş uzaklığı + görüş hacmi. [yüzey çizimi, üçgen, hacim dışı dahil çizim, üçgen]
func _say(k: Node) -> Array:
	var fr := cam.get_frustum()
	var o := [0, 0, 0, 0]
	for g: GeometryInstance3D in k.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.layers == 0:
			continue
		var ab := g.global_transform * g.get_aabb()
		var u := ab.get_center().distance_to(cam.global_position)
		if u < g.visibility_range_begin or (g.visibility_range_end > 0.0 and u >= g.visibility_range_end):
			continue
		var m: Mesh = null
		var n := 1
		if g is MeshInstance3D:
			m = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D:
			m = (g as MultiMeshInstance3D).multimesh.mesh
			n = (g as MultiMeshInstance3D).multimesh.instance_count
		if m == null:
			continue
		var uc := 0
		for s in m.get_surface_count():
			var ix: int = m.surface_get_array_index_len(s) if m is ArrayMesh else 0
			uc += (ix if ix > 0 else (m.surface_get_array_len(s) if m is ArrayMesh else 6)) / 3
		o[2] += m.get_surface_count()
		if ay.has("dok"):
			print("    DOK %s yuzey=%d ucgen=%d ornek=%d" % [g.name, m.get_surface_count(), uc * n, n])
		o[3] += uc * n
		var ic := true
		for p: Plane in fr:
			var c := ab.position + Vector3(ab.size.x if p.normal.x < 0 else 0.0, ab.size.y if p.normal.y < 0 else 0.0, ab.size.z if p.normal.z < 0 else 0.0)
			if p.is_point_over(c):
				ic = false
		if ic:
			o[0] += m.get_surface_count()
			o[1] += uc * n
	return o
