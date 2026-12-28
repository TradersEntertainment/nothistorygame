extends Node3D
## KOŞAN KALABALIK denemesi (npc/kosu_agi.gd): pişen klipler film şeridi (yandan ve çaprazdan) ve koşan sıra (ardışık kare, ayak kayması)
##   kosu_film.tscn kayit=<önek> model=azap3a silah=mizrak [klip=kos,hucum] [kip=serit|sira|olc]
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const Figur := preload("res://scripts/kum/birlik_figur.gd")
var ar := {}
var N := 12


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			ar[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var w := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9bccb")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d2dc")
	e.ambient_light_energy = 0.7
	w.environment = e
	add_child(w)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 35, 0)
	g.light_energy = 1.2
	g.shadow_enabled = true
	add_child(g)
	var z := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	z.mesh = pm
	var zm := StandardMaterial3D.new()
	zm.albedo_texture = _dama()
	zm.uv1_scale = Vector3(150, 150, 1)
	z.material_override = zm
	add_child(z)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 30.0
	await _bekle(4)
	if str(ar.get("kip", "serit")) == "serit":
		await _serit(kam)
	elif str(ar["kip"]) == "yatan":
		await _yatan(kam)
	else:
		await _sira(kam)
	print("KOSU bitti")
	get_tree().quit()


func _dama() -> Texture2D:
	var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
	for x in 64:
		for y in 64:
			im.set_pixel(x, y, Color("8a8262") if (x < 32) == (y < 32) else Color("7a7254"))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _serit(kam: Camera3D) -> void:
	for model: String in str(ar.get("model", "azap3a")).split(","):
		for silah: String in str(ar.get("silah", "mizrak")).split(","):
			var t := {"model": model, "silah": silah if silah != "yok" else ""}
			var t0 := Time.get_ticks_msec()
			KosuAgi.hazirla([t])
			var h: Dictionary = KosuAgi._figur[KosuAgi._anahtar(t)]
			var f = h["f"]
			print("KOSU figur %s %d ms ucgen %s klip %s" % [t, Time.get_ticks_msec() - t0, f.ucgen, f.klip])
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = f.aglar[int(ar.get("basamak", "0"))]
			mm.instance_count = 1
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = KosuAgi._malz(f.malz)
			add_child(mmi)
			var uc := MeshInstance3D.new()
			uc.mesh = SphereMesh.new()
			(uc.mesh as SphereMesh).radius = 0.06
			(uc.mesh as SphereMesh).height = 0.12
			add_child(uc)
			uc.visible = silah == "mesale"
			var klipler := str(ar.get("klip", "kos,hucum,kac,bak,sendele,dus,dus2")).split(",")
			for a: Array in [["yan", Vector3(6.2, 1.0, 0.0)], ["capraz", Vector3(3.3, 1.9, 5.2)]]:
				var tuval := Image.create(N * 170, klipler.size() * 240, false, Image.FORMAT_RGB8)
				kam.global_position = a[1]
				kam.look_at(Vector3(0, 0.98, 0))
				for s in klipler.size():
					var q: Array = f.klip[klipler[s]]
					kam.global_position = a[1] + Vector3(0, 0, 0.9 if klipler[s] == "dus" else 0.0)
					for i in N:
						var faz := float(i) / (N if q[2] else N - 1) * (0.5 if s < 4 and N <= 12 and klipler[s] != "sendele" and not str(klipler[s]).begins_with("dus") else 1.0)
						mm.buffer = Figur.satir(Vector3.ZERO, 0.0, f.klip_no[klipler[s]], faz)
						uc.position = h["uc"][int(q[0]) + int(faz * (int(q[1]) - 1))]
						await _bekle(1)
						var im := get_viewport().get_texture().get_image()
						im.convert(Image.FORMAT_RGB8)
						var by := im.get_height()
						var gen := int(by * 170.0 / 240.0)
						im = im.get_region(Rect2i((im.get_width() - gen) / 2, 0, gen, by))
						im.resize(170, 240, Image.INTERPOLATE_LANCZOS)
						tuval.blit_rect(im, Rect2i(0, 0, 170, 240), Vector2i(i * 170, s * 240))
				tuval.save_jpg("%s_%s_%s_%s.jpg" % [ar.get("kayit", "C:/oyun/kare/savas30/K1/serit"), model, silah, a[0]], 0.9)
			mmi.queue_free()
			uc.queue_free()


## Düşüşün SON karesi iri: yere oturuyor mu (yandan, göz yerden 0,5 m)
func _yatan(kam: Camera3D) -> void:
	var m := str(ar.get("model", "azap3a")).split(",")
	kam.fov = 24.0
	var tuval := Image.create(2 * 800, m.size() * 320, false, Image.FORMAT_RGB8)
	for i in m.size():
		var t := {"model": m[i], "silah": str(ar.get("silah", "mizrak"))}
		KosuAgi.hazirla([t])
		var f = KosuAgi._figur[KosuAgi._anahtar(t)]["f"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = f.aglar[0]
		mm.instance_count = 1
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = KosuAgi._malz(f.malz)
		add_child(mmi)
		for j in 2:
			mm.buffer = Figur.satir(Vector3.ZERO, PI * 0.5 * j, f.klip_no[["dus", "dus2"][j]], 1.0)
			var z := 1.4 if j == 0 else 0.0
			kam.position = Vector3(5.6, 0.5, z)
			kam.look_at(Vector3(0, 0.3, z))
			await _bekle(2)
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var by := im.get_width() * 320 / 800
			im = im.get_region(Rect2i(0, (im.get_height() - by) / 2, im.get_width(), by))
			im.resize(800, 320, Image.INTERPOLATE_LANCZOS)
			tuval.blit_rect(im, Rect2i(0, 0, 800, 320), Vector2i(j * 800, i * 320))
		mmi.queue_free()
	tuval.save_jpg("%s.jpg" % ar["kayit"], 0.92)


## Gerçek kullanım: karışık bir sıra koşar, kaçar, düşer; 0,1 sn arayla kare
func _sira(kam: Camera3D) -> void:
	var agi := KosuAgi.new()
	add_child(agi)
	var say := int(ar.get("say", "24"))
	var renk := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("8a6a4a"), Color("6a4a3a"), Color("c98a3a")]
	var d: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in say:
		var no: int = agi.ekle({"side": "O" if i % 7 != 6 else "B", "coat": renk[i % 6] if i % 7 != 6 else Color("7a2a24"), "hat": ["azap", "bork", "turban", "helmet"][i % 4], "arm": ["spear", "spear", "torch", "spear_shield"][(i / 2) % 4]})
		d.append({"x": (i % 12) * 1.5 - 8.0 + r.randf_range(-0.4, 0.4), "z": -10.0 - (i / 12) * 2.2 + r.randf_range(-0.8, 0.8), "h": r.randf_range(2.8, 5.0), "geri": false})
	var t0 := Time.get_ticks_msec()
	agi.kur()
	print("KOSU kur %d ms, figur %d" % [Time.get_ticks_msec() - t0, agi._tur.size()])
	var sn := {"t": 0.0}
	agi.adimla = func(no: int, dt: float) -> void:
		var q: Dictionary = d[no]
		if agi.dususuyor(no):
			agi.koy(no, Vector3(q["x"], 0, q["z"]), 0.0 if not q["geri"] else PI)
			return
		q["z"] += float(q["h"]) * dt * (-1.0 if q["geri"] else 1.0)
		agi.koy(no, Vector3(q["x"], 0, q["z"]), PI if q["geri"] else 0.0, "kac" if q["geri"] else "kos")
	kam.position = Vector3(9.0, 2.0, 6.0) if ar.get("kip") == "sira" else Vector3(5, 1.7, 2)
	kam.look_at(Vector3(-1, 1.0, -4))
	kam.fov = 60
	var k := 0
	var son := Time.get_ticks_usec()
	var kare := -1
	while k < int(ar.get("kare", "40")):
		await get_tree().process_frame
		var s := Time.get_ticks_usec()
		sn["t"] += minf((s - son) / 1e6, 0.1)
		son = s
		if int(sn["t"] / 0.1) > kare:
			kare = int(sn["t"] / 0.1)
			if kare == 22:
				for i in range(0, say, 5):
					agi.vur(i, i % 2 == 0)
			if kare == 26:
				for i in say:
					d[i]["geri"] = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%03d.jpg" % [ar.get("kayit", "C:/oyun/kare/savas30/K1/sira"), k], 0.85)
			k += 1
