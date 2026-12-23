extends Node3D
## 33o'nun seti tek başına (Bogaz + bölümün rıhtımdaki kişileri): sabit kameralardan kare, çizim ve üçgen sayısı.
##   docs/_kanit_semt/s3/arac/kos.sh -s res://docs/_kanit_semt/s3/arac/bogazkesen/set.tscn out=KLASÖR [kare=1_basla,4_deniz] [isik=agustos,kasim]
##       [en=1920] [on=once_] [vekil=DOSYA] [gemi=1] [goz=x,y,z bak=x,y,z | kamera=DOSYA] [akis=1] [yalniz_kur=1] --semt=rumeli_hisari (yazılmazsa eski görünüş)
## vekil: semt_kit gelene dek parçayı okuyan geçici yükleyici (kit imzaları + kaynak(yol)). kamera.json sahnenin kendi metresidir.
const KAMERA := "res://docs/_kanit_semt/s3/arac/bogazkesen/kamera.json"
const OZEL := "res://scripts/world/ist/semt/ozel_bogazkesen.gd"
var ay := {}
var cam: Camera3D
var level: Bogaz


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	seed(33)
	var en := int(ay.get("en", "960"))
	get_window().size = Vector2i(en, en * 9 / 16)
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(-6.5, 2.7, -6.0)
	if ay.has("vekil") and ResourceLoader.exists(OZEL):
		load(OZEL).set("vekil", load(ay["vekil"]))
	var t0 := Time.get_ticks_msec()
	level = Bogaz.new()
	if not ay.has("akis"):
		level.set_meta("hemen", true)          # yeni görünüş ilk kareden önce biter (akis=1: oyundaki gibi karelere bölünür)
	add_child(level)
	print("BOGAZSET kurulum_ms=%d" % (Time.get_ticks_msec() - t0))
	_kisiler()
	_calis.call_deferred()


## chapter33o._build_people ile aynı yerler (yalnız resim)
func _kisiler() -> void:
	var kisi := func(coat: String, hat: String, yer: Vector3, yon: float, ek := {}) -> Person:
		var d := {"coat": Color(coat), "pants": Color("e8e0d0"), "hat": hat, "mustache": true, "skin": Color("c89070")}
		d.merge(ek, true)
		var p := Person.new(d)
		p.set_meta("gderi_tip", "osm_isci")
		add_child(p)
		p.position = yer
		p.rotation.y = yon
		return p
	kisi.call("8a7a60", "turban", Vector3(-6.0, Bogaz.QUAY_Y, -10.0), 0.0, {"beard": true, "hair": Color("b8b4a8")})
	kisi.call("6a5040", "bork", Vector3(-6.5, Bogaz.DECK2_Y, -19.6), PI)
	for sx: float in [-1.0, 1.0]:
		kisi.call("7a6a50", "turban", Bogaz.DRUM + Vector3(sx * 1.6, 0, 0), -sx * PI * 0.5)
	for k in 2:
		var u: Person = kisi.call("8a6a4a", "turban", Bogaz.TOWER + Vector3(-3.0 + k * 6.0, Bogaz.TOP_Y, Bogaz.TOWER_R - 2.6), 0.0)
		u.set_activity("hammer")
		u.give_tool("hammer")
		var blk := Props.box(self, Vector3(0.7, 0.62, 0.5), u.position + Vector3(0, 0.31, 0.66), Bogaz.C_STONE.darkened(0.04))
		Props.set_pattern(blk, Bogaz.C_STONE.darkened(0.14), "ashlar")
	if ay.has("gemi"):
		SeaBattle.fill_sails(SeaBattle.carrack(self, Vector3(-20.0, 0.0, 170.0), -PI * 0.5, 8, 3302), 1.0)


func _v(t: String) -> Vector3:
	var p := t.split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _calis() -> void:
	var out: String = ay["out"]
	DirAccess.make_dir_recursive_absolute(out)
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ay.get("kamera", KAMERA)))["33o"]
	if ay.has("goz"):
		K = {String(ay.get("ad", "serbest")): {"goz": Array(String(ay["goz"]).split_floats(",")), "bak": Array(String(ay["bak"]).split_floats(",")), "fov": 72.0}}
	var kare := String(ay.get("kare", "")).split(",", false)
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await get_tree().process_frame
	var yy := level.get_node_or_null("BogazkesenYeni")
	while yy != null and not yy.oldu:
		await get_tree().process_frame
	if ay.has("yalniz_kur"):                  # yalnız kurulum ölçüsü (ekransız da olur): kare çekilmez
		if yy != null:
			print("BOGAZSET yeni oldu=%s en_uzun_is=%.1f ms (%s) isler=%s" % [yy.oldu, yy.en_uzun, yy.en_uzun_ad, yy.get("agir")])
		get_tree().quit(0)
		return
	for isik: String in String(ay.get("isik", "agustos")).split(","):
		if isik == "kasim":
			level.make_november()
		for k: String in K:
			if not kare.is_empty() and not k in kare:
				continue
			var q: Dictionary = K[k]
			cam.fov = float(q["fov"])
			cam.global_position = Vector3(q["goz"][0], q["goz"][1], q["goz"][2])
			cam.look_at(Vector3(q["bak"][0], q["bak"][1], q["bak"][2]), Vector3.UP)
			for i in 3:
				await get_tree().process_frame
			await _cek(out.path_join("%s%s%s.jpg" % [ay.get("on", ""), k, "" if isik == "agustos" else "_" + isik]))
	var y := level.get_node_or_null("BogazkesenYeni")
	if y != null:
		print("BOGAZSET yeni oldu=%s en_uzun_is=%.1f ms (%s)" % [y.oldu, y.en_uzun, y.en_uzun_ad])
	print("BOGAZSET BITTI")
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
	print("BOGAZSET %s cizim=%d ucgen=%d ms=%d" % [yol.get_file(), dc, pr, Time.get_ticks_msec() - t0])
