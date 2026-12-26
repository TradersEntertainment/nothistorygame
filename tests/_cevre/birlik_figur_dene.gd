extends Node3D
## Figür denemesi (scripts/kum/birlik_figur.gd): pişirme süresi, satır sağlığı ve kareler.
## Ekransız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/birlik_figur_dene.tscn
## Kareli: bash C:/oyun/arac/kum_kare.sh birlik_figur res://tests/_cevre/birlik_figur_dene.tscn
const Figur := preload("res://scripts/kum/birlik_figur.gd")

const TANIM := [{"model": "asker_yeniceri_mavi", "silah": "kilic_kalkan"}, {"model": "asker_yeniceri_mavi", "silah": "tufek:fr_tufek"},
	{"model": "sipahi", "silah": "kilic", "at": {"don": "#5a3a22", "ortu": "#b3262d"}},
	{"model": "asker_yeniceri_mavi", "silah": "mizrak_kalkan"}, {"model": "asker_yeniceri_mavi", "silah": "yay"}]
const GOSTER := ["dur", "yuru", "kos", "kac", "savun", "vur_a", "vur_b", "nisan", "ates", "doldur", "comel", "irkil", "sevin", "soluk", "ol_a", "ol_b", "ol_c"]

var yer := ""
var kam: Camera3D
var kusur: Array = []
var mmler: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kare="):
			yer = a.substr(5)
	Props.outlines = false
	# Kareli koşuda tek biletle üç deneme: tüfek hattı, savaş, figürler (tek=1 ise yalnız figürler)
	if yer != "" and not "tek=1" in OS.get_cmdline_user_args():
		for sahne: String in ["birlik_hat_dene", "birlik_dene"]:
			var d: Node = load("res://tests/_cevre/%s.tscn" % sahne).instantiate()
			add_child(d)
			await d.tamam
			await get_tree().process_frame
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
	pm.size = Vector2(120, 120)
	z.mesh = pm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color("8a8262")
	z.material_override = zm
	add_child(z)
	kam = Camera3D.new()
	add_child(kam)
	kam.current = true
	await get_tree().process_frame
	await get_tree().process_frame
	for t: Dictionary in TANIM:
		var t0 := Time.get_ticks_msec()
		var f = Figur.al(t)
		if f == null:
			kusur.append("figur yok: %s" % t)
			continue
		printerr("FIGUR %s  %d ms  ucgen %s  doku %dx%d" % [t, Time.get_ticks_msec() - t0, f.ucgen, f.doku.get_width(), f.doku.get_height()])
		_sagla(f, str(t["silah"]))
		if yer != "":
			await _cek(f, str(t["silah"]).replace(":", "_"))
	printerr("FIGURTEST ", "PASS" if kusur.is_empty() else "FAIL %s" % [kusur])
	get_tree().quit()


## Her satır sonlu mu, gövde boyu ve yeri akla yakın mı, döngüler dikişsiz mi
func _sagla(f, ad: String) -> void:
	var im: Image = f.doku.get_image()
	if im == null:
		return
	im.convert(Image.FORMAT_RGBAF)
	var d := im.get_data().to_float32_array()
	var gen := im.get_width() * 4
	var liste := ""
	var ar: Array = f.aglar[3].surface_get_arrays(0)
	var kose: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var ke: PackedFloat32Array = ar[Mesh.ARRAY_CUSTOM0]
	var ag: PackedFloat32Array = ar[Mesh.ARRAY_CUSTOM1]
	for k: String in f.klip:
		var q: Array = f.klip[k]
		var bozuk := 0
		var en := 0.0
		var nerede := ""
		var once := PackedVector3Array()
		for i in int(q[1]):
			var o := (int(q[0]) + i) * gen
			for j in gen:
				if not is_finite(d[o + j]) or absf(d[o + j]) > 6.0:
					bozuk += 1
			# Deriyi gerçekten yürüt: köşe sıçraması (m, iki satır arası)
			var simdi := PackedVector3Array()
			for v in kose.size():
				var p := Vector3.ZERO
				for j in 4:
					var w := ag[v * 4 + j]
					if w > 0.0:
						var m := o + int(ke[v * 4 + j]) * 12
						var x := kose[v]
						p += Vector3(d[m] * x.x + d[m + 1] * x.y + d[m + 2] * x.z + d[m + 3], d[m + 4] * x.x + d[m + 5] * x.y + d[m + 6] * x.z + d[m + 7],
							d[m + 8] * x.x + d[m + 9] * x.y + d[m + 10] * x.z + d[m + 11]) * w
				simdi.append(p)
				if i > 0 and p.distance_to(once[v]) > en:
					en = p.distance_to(once[v])
					nerede = "satir %d kemik %d yer %s" % [i, int(ke[v * 4]), p.snapped(Vector3.ONE * 0.01)]
			once = simdi
		liste += "%s:%d/%.2fs/%.2f%s " % [k, q[1], q[3], en, (" (" + nerede + ")") if en > 0.35 else ""]
		if bozuk > 0:
			kusur.append("%s %s bozuk sayi %d" % [ad, k, bozuk])
	printerr("  ", ad, " ", liste)


func _cek(f, ad: String) -> void:
	var adlar := []
	for k: String in GOSTER:
		if f.klip.has(k):
			adlar.append(k)
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = f.aglar[0]
	mm.instance_count = 6
	mm.custom_aabb = AABB(Vector3(-60, -3, -60), Vector3(120, 12, 120))
	mmi.multimesh = mm
	mmi.material_override = f.malz
	add_child(mmi)
	kam.global_position = Vector3(0, 1.5, 7.2)
	kam.look_at(Vector3(0, 0.95, 0))
	kam.fov = 42.0
	var sayfa := Image.create(1280, 0 + 1, false, Image.FORMAT_RGB8)
	var parcalar: Array[Image] = []
	for k: String in adlar:
		var buf := PackedFloat32Array()
		for i in 6:
			buf.append_array(Figur.satir(Vector3((i - 2.5) * 1.55, 0, 0), 0.5, f.klip_no[k], float(i) / 5.0 * (0.999 if f.klip[k][2] else 1.0)))
		mm.buffer = buf
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		parcalar.append(im.get_region(Rect2i(0, 130, 960, 290)))
	var sut := 2
	var sat := ceili(parcalar.size() / float(sut))
	sayfa = Image.create(960 * sut, 290 * sat, false, Image.FORMAT_RGB8)
	for i in parcalar.size():
		sayfa.blit_rect(parcalar[i], Rect2i(0, 0, 960, 290), Vector2i((i % sut) * 960, (i / sut) * 290))
	sayfa.save_jpg("%s/figur_%s.jpg" % [yer, ad], 0.9)
	print("KARE figur_", ad, " sira: ", adlar)
	# Basamaklar yan yana
	mmi.visible = false
	var gecici := []
	for j in f.aglar.size():
		var m2 := MultiMeshInstance3D.new()
		var q := MultiMesh.new()
		q.transform_format = MultiMesh.TRANSFORM_3D
		q.use_colors = true
		q.use_custom_data = true
		q.mesh = f.aglar[j]
		q.instance_count = 1
		q.custom_aabb = mm.custom_aabb
		q.buffer = Figur.satir(Vector3((j - 1.5) * 1.6, 0, 1.5), 0.4, f.klip_no["dur"], 0.3)
		m2.multimesh = q
		m2.material_override = f.malz
		add_child(m2)
		gecici.append(m2)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/basamak_%s.jpg" % [yer, ad], 0.9)
	for m in gecici:
		m.queue_free()
	mmi.queue_free()
