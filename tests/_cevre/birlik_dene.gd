extends Node3D
## Birlik savaşı denemesi (scripts/kum/birlik.gd). Ekransız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/birlik_dene.tscn
## Kareli: bash C:/oyun/arac/kum_kare.sh birlik res://tests/_cevre/birlik_dene.tscn   → C:/oyun/kare/kum/birlik/
const KumBirlik := preload("res://scripts/kum/birlik.gd")
const KumSavas := preload("res://scripts/kum/birlik_savas.gd")
const Denetim := preload("res://scripts/kum/denetim.gd")

var yer := ""
var tur := ["yeniceri", "azap", "bizans_muhafiz", "bizans_okcu"]      # tur=a,b,c,d ile başka türler (ilk ikisi a tarafı)
var kam: Camera3D
var kusur: Array = []
var sonuc := {}


## Kamera baktığında birlik gerçekten asker çiziyor mu (en az yarısı görüşte)
func _cizildi(b: Node3D, ad: String) -> void:
	var n: int = Denetim.tabur_cizimi(b)
	printerr("CIZILEN %s %d" % [ad, n])
	if n < int(b.ayar["sayi"]) / 2:
		kusur.append("%s gorunmuyor (%d)" % [ad, n])


func kare(ad: String) -> void:
	if yer == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [yer, ad], 0.9)
	printerr("KARE ", ad)


func bak(c: Vector3, b: Vector3, fov := 60.0) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov


func sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kare="):
			yer = a.substr(5)
		if a.begins_with("tur="):
			tur = Array(a.substr(4).split(","))
	Props.outlines = false
	_dunya()
	kam = Camera3D.new()
	add_child(kam)
	kam.current = true
	bak(Vector3(4, 1.65, 6), Vector3(0, 1.4, -20))
	await get_tree().physics_frame
	var t0 := Time.get_ticks_msec()
	var cs := 1 if yer == "" else 0
	# Kare kare hazırlık: sinyaller gelir, tek kare uzun tutmaz
	var o := {"son": -1.0, "hazir": false}
	var kd := KumBirlik.kur(self, {"tur": "yeniceri", "sayi": 8, "yer": [0, 0, 80], "durgun": true, "cesit": cs, "kademeli": true})
	kd.hazirlaniyor.connect(func(x: float) -> void: o["son"] = x)
	kd.hazir.connect(func() -> void: o["hazir"] = true)
	var vardi: bool = kd._on != null
	var ust := 0
	var kare_n := 0
	var once := Time.get_ticks_msec()
	while kd._on == null and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		kare_n += 1
		ust = maxi(ust, Time.get_ticks_msec() - once)
		once = Time.get_ticks_msec()
	printerr("KADEMELI toplam %d ms, kare %d, en uzun kare %d ms, oran %.1f, sinyal %s, onbellekten %s" % [Time.get_ticks_msec() - t0, kare_n, ust, o["son"], o["hazir"], vardi])
	if kd._on == null or (not vardi and (not o["hazir"] or o["son"] < 1.0)):
		kusur.append("kademeli hazırlık bitmedi")
	kd.queue_free()
	# Pişerken silinen birlik hata vermez
	var sil := KumBirlik.kur(self, {"tur": "sipahi", "sayi": 6, "yer": [0, 0, 80], "durgun": true, "cesit": 1, "kademeli": true})
	await get_tree().process_frame
	await get_tree().process_frame
	sil.queue_free()
	await get_tree().process_frame
	t0 = Time.get_ticks_msec()
	var a := KumBirlik.kur(self, {"tur": tur[0], "taraf": "a", "sayi": 50, "yer": [-14, 0, 30], "yon": 180, "durgun": true, "cesit": cs})
	var a2 := KumBirlik.kur(self, {"tur": tur[1], "taraf": "a", "sayi": 50, "yer": [14, 0, 30], "yon": 180, "durgun": true, "cesit": cs})
	var b := KumBirlik.kur(self, {"tur": tur[2], "taraf": "b", "sayi": 60, "yer": [-12, 0, -30], "yon": 0, "durgun": true, "cesit": cs})
	var b2 := KumBirlik.kur(self, {"tur": tur[3], "taraf": "b", "sayi": 40, "yer": [14, 0, -30], "yon": 0, "durgun": true, "cesit": cs})
	printerr("KURULDU %d ms  ayak izi %s  yerel kutu %s" % [Time.get_ticks_msec() - t0, KumBirlik.ayak_izi(a.ayar), a.yerel_kutu()])
	await get_tree().process_frame
	bak(Vector3(-20, 1.65, 22), Vector3(-14, 1.0, 31), 55)
	await get_tree().process_frame
	_cizildi(a, "yeniceri")
	await kare("a0_dizili")
	bak(Vector3(-9, 1.65, -22), Vector3(-13, 1.0, -31), 55)
	await get_tree().process_frame
	_cizildi(b, "muhafiz")
	await kare("a1_dizili_karsi")
	b.durum_degisti.connect(func(e: String, y: String) -> void: printerr("  muhafiz ", e, " -> ", y))
	a.durum_degisti.connect(func(e: String, y: String) -> void: printerr("  yeniceri ", e, " -> ", y))
	a.bitti.connect(func(s: Dictionary) -> void: sonuc = s)
	KumSavas.oynat(self)
	var s: Node = KumSavas.bul(a)
	if KumSavas.bul(b2) != s:
		kusur.append("iki ayrı savaş açıldı")
	var bas := {"v": false}
	s.basladi.connect(func() -> void: bas["v"] = true)
	var bt := 0.0
	while not bas["v"] and bt < 20.0:
		await sn(0.1)
		bt += 0.1
	if not bas["v"]:
		printerr("BIRLIKTEST FAIL savaş başlamadı, birlik ", s.birlikler().size())
		_cik()
		return
	printerr("SAVAS basladi, birlik ", s.birlikler().size(), " alan ", s.cekirdek.alan.en, "x", s.cekirdek.alan.boy, " engelli ", s.cekirdek.alan.engelli)
	if yer == "":
		s.hiz(8.0)
		var t := 0.0
		while sonuc.is_empty() and t < 100.0:
			await sn(1.0)
			t += 1.0
	else:
		await _cek(s, a, b, a2, b2)
	var sy: Dictionary = s.sayim()
	printerr("SAYIM ", sy, " sonuc ", sonuc)
	var top := 0
	for k: String in sy:
		top += int(sy[k]["ayakta"]) + int(sy[k]["olu"]) + int(sy[k]["kacan"])
	if top != 200:
		kusur.append("sayi korunmadi %d" % top)
	if yer == "" and sonuc.is_empty():
		kusur.append("savas bitmedi")
	s.dur()
	await get_tree().process_frame
	if a.birim != null or not a._on.visible:
		kusur.append("durdur yerlesime donmedi")
	a.dur()
	printerr("BIRLIKTEST ", "PASS" if kusur.is_empty() else "FAIL %s" % [kusur])
	_cik()


func _cek(s: Node, a: Node, b: Node, a2: Node, b2: Node) -> void:
	# Yürüyüş: hattın yanından, göz hizası
	await sn(3.0)
	var y: Vector3 = a.yeri()
	bak(y + Vector3(-11, 1.65, -9), y + Vector3(2, 1.1, 0), 55)
	for i in 3:
		await sn(0.35)
		await kare("b%d_yuruyus" % i)
	y = b2.yeri()
	bak(y + Vector3(7, 1.65, 5), y + Vector3(-3, 1.2, -1), 55)
	for i in 4:
		await sn(0.5)
		await kare("c%d_okcu" % i)
	# Ok yağmuru altındakiler
	y = a2.yeri()
	bak(y + Vector3(5, 1.65, -8), y + Vector3(-1, 1.0, 1), 55)
	for i in 3:
		await sn(0.5)
		await kare("d%d_ates_alti" % i)
	var t := 0.0
	while (a.birim.temas < 5 and a2.birim.temas < 5) and t < 60.0:
		await sn(0.2)
		t += 0.2
	printerr("TEMAS ", t)
	for i in 6:
		var h: Node = a if a.birim.temas >= a2.birim.temas else a2
		y = h.yeri()
		var yan := 1.0 if i < 3 else -1.0
		bak(y + Vector3(7.0 * yan, 1.65, -3.5), y + Vector3(-1.0 * yan, 1.1, -1.8), 58)
		await sn(0.45)
		await kare("e%d_temas" % i)
		printerr("YUK fps %d, ucgen %d, cizim %d" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	t = 0.0
	while sonuc.is_empty() and t < 150.0:
		await sn(1.0)
		t += 1.0
		if int(t) in [6, 12]:
			y = b.yeri()
			bak(y + Vector3(9, 1.65, 9), y + Vector3(0, 1.0, 0), 62)
			await kare("f%d_sonrasi" % int(t))
			bak(Vector3(34, 14, 18), Vector3(0, 0, -4), 60)
			await get_tree().process_frame
			await kare("g%d_genel" % int(t))
	await sn(2.0)
	y = b.yeri() if str(sonuc.get("kazanan", "b")) == "b" else a.yeri()
	bak(y + Vector3(6, 1.65, 7), y + Vector3(0, 1.1, 0), 58)
	for i in 2:
		await sn(0.5)
		await kare("h%d_bitti" % i)
	# Atlılar ve topçu: dizili
	KumBirlik.kur(self, {"tur": "sipahi", "taraf": "a", "sayi": 12, "yer": [60, 0, 0], "yon": 180, "durgun": true, "cesit": 1})
	KumBirlik.kur(self, {"tur": "osmanli_topcu", "taraf": "a", "sayi": 12, "yer": [80, 0, 0], "yon": 180, "durgun": true, "cesit": 1})
	bak(Vector3(55, 1.65, -7), Vector3(61, 1.2, 0), 55)
	await sn(0.3)
	await kare("k0_atli")
	bak(Vector3(76, 1.65, -6), Vector3(80.5, 0.9, 0), 55)
	await sn(0.3)
	await kare("k1_topcu")


func _dunya() -> void:
	var w := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var gk := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color("5f86b5")
	pm.sky_horizon_color = Color("c9d3da")
	pm.ground_horizon_color = Color("b9b7a4")
	pm.ground_bottom_color = Color("7c775f")
	gk.sky_material = pm
	e.sky = gk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	w.environment = e
	add_child(w)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-38, 40, 0)
	g.light_color = Color("fff0d8")
	g.light_energy = 1.25
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 70.0
	add_child(g)
	var z := StaticBody3D.new()
	z.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 1, 400)
	cs.shape = bx
	cs.position.y = -0.5
	z.add_child(cs)
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(400, 400)
	m.mesh = pl
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("7d8152")
	mt.roughness = 1.0
	var ng := NoiseTexture2D.new()
	ng.noise = FastNoiseLite.new()
	ng.seamless = true
	ng.width = 512
	ng.height = 512
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color("8f8a68"), Color("c9c49a")])
	ng.color_ramp = gr
	mt.albedo_texture = ng
	mt.uv1_scale = Vector3(60, 60, 60)
	m.material_override = mt
	z.add_child(m)
	add_child(z)


signal tamam

## Tek başına koşuyorsa çıkar; toplu karede sıradaki denemeye bırakır
func _cik() -> void:
	if get_tree().current_scene == self:
		get_tree().quit()
	else:
		tamam.emit()
		queue_free()
