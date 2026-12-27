extends Node3D
## Figür denemesi (scripts/kum/birlik_figur.gd): pişirme süresi, satır sağlığı ve kareler.
## Ekransız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/birlik_figur_dene.tscn
## Kareli: bash C:/oyun/arac/kum_kare.sh birlik_figur res://tests/_cevre/birlik_figur_dene.tscn
const Figur := preload("res://scripts/kum/birlik_figur.gd")

const TANIM := [{"model": "asker_yeniceri_mavi", "silah": "kilic_kalkan"}, {"model": "fr_piyade", "silah": "tufek:fr_tufek+sungu"},
	{"model": "sipahi", "silah": "kilic", "at": {"don": "#5a3a22", "ortu": "#b3262d"}},
	{"model": "asker_yeniceri_mavi", "silah": "mizrak_kalkan"}, {"model": "asker_yeniceri_mavi", "silah": "yay"}]
const GOSTER := ["dur", "yuru", "kos", "kac", "savun", "vur_a", "vur_b", "nisan", "doldur", "comel", "irkil", "sevin", "soluk", "ol_a", "ol_b", "ol_c"]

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
		if not "isg_ao.y = 0.0" in f.malz.shader.code or (f.malz.get_shader_parameter("b_beyaz") as Vector2).x < 0.0:
			kusur.append("%s: eldeki eşyanın rengi ten sayılıyor" % t["model"])
		if yer != "":
			await _cek(f, str(t["silah"]).replace(":", "_"))
	printerr("FIGURTEST ", "PASS" if kusur.is_empty() else "FAIL %s" % [kusur])
	get_tree().quit()


## Her satır sonlu mu, gövde boyu ve yeri akla yakın mı, döngüler dikişsiz mi
func _sagla(f, ad: String) -> void:
	var atli: bool = f.at != null
	var im: Image = f.doku.get_image()
	if im == null:
		return
	im.convert(Image.FORMAT_RGBAF)
	var d := im.get_data().to_float32_array()
	var gen := im.get_width() * 4
	var liste := ""
	var ar: Array = f.aglar[0].surface_get_arrays(0)      # tam ağ (en seyrek ağın tabanı birkaç cm oynar, gerçek basışı göstermez)
	var kose: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var ke: PackedFloat32Array = ar[Mesh.ARRAY_CUSTOM0]
	var ag: PackedFloat32Array = ar[Mesh.ARRAY_CUSTOM1]
	var sec := _uclar(kose, ke)      # her kemiğin uç köşeleri yeter (hepsi dakikalar sürüyor)
	# Yere basış: ilk satırda gövdenin en alçak köşeleri (tam ağ)
	var a0: Array = f.aglar[0].surface_get_arrays(0)
	var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var k0: PackedFloat32Array = a0[Mesh.ARRAY_CUSTOM0]
	var w0: PackedFloat32Array = a0[Mesh.ARRAY_CUSTOM1]
	var alt := []
	for v in v0.size():
		if int(k0[v * 4]) >= f.govde:
			continue
		var y := 0.0
		for j in 4:
			if w0[v * 4 + j] > 0.0:
				var m := int(f.klip["dur"][0]) * gen + int(k0[v * 4 + j]) * 12 + 4
				y += (d[m] * v0[v].x + d[m + 1] * v0[v].y + d[m + 2] * v0[v].z + d[m + 3]) * w0[v * 4 + j]
		alt.append([snappedf(y, 0.001), int(k0[v * 4]), snappedf(w0[v * 4], 0.01), v0[v].snapped(Vector3.ONE * 0.01)])
	alt.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	liste += "govde kemik %d kose %d; en alcak: %s %s %s %s; " % [f.govde, alt.size(), alt[0], alt[5], alt[mini(40, alt.size() - 1)], alt[mini(300, alt.size() - 1)]]
	# Uzak ağların tabanı da yerde mi (ilk duruş)
	for l in [1, 2, 3]:
		var al: Array = f.aglar[l].surface_get_arrays(0)
		var ea := INF
		for v in (al[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			if int(al[Mesh.ARRAY_CUSTOM0][v * 4]) < f.govde:
				ea = minf(ea, _y(d, int(f.klip["dur"][0]) * gen, al[Mesh.ARRAY_VERTEX][v], al[Mesh.ARRAY_CUSTOM0], al[Mesh.ARRAY_CUSTOM1], v))
		liste += "[ag %d taban %.2f] " % [l, ea]
		if not atli and (ea > 0.06 or ea < -0.05):
			kusur.append("%s uzak ag %d yere basmiyor %.2f" % [ad, l, ea])
	for k: String in f.klip:
		var q: Array = f.klip[k]
		var ilk := PackedVector3Array()
		var kay := 0.0                        # yerinde duran klipte tabanın yerdeki kayması (m)
		var yer_en := Vector2(INF, -INF)      # her satırın en alçak gövde köşesi: en az, en çok
		var bozuk := 0
		var boylar := Vector2(INF, -INF)      # son satırda gövdenin yüksekliği
		var ayak := Vector2(INF, -INF)        # en alçak köşelerin z gezintisi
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
			for v: int in sec:
				var p := Vector3.ZERO
				for j in 4:
					var w := ag[v * 4 + j]
					if w > 0.0:
						var m := o + int(ke[v * 4 + j]) * 12
						var x := kose[v]
						p += Vector3(d[m] * x.x + d[m + 1] * x.y + d[m + 2] * x.z + d[m + 3], d[m + 4] * x.x + d[m + 5] * x.y + d[m + 6] * x.z + d[m + 7],
							d[m + 8] * x.x + d[m + 9] * x.y + d[m + 10] * x.z + d[m + 11]) * w
				simdi.append(p)
				var no := simdi.size() - 1
				if i > 0 and p.distance_to(once[no]) > en:
					en = p.distance_to(once[no])
					nerede = "satir %d kemik %d yer %s" % [i, int(ke[v * 4]), p.snapped(Vector3.ONE * 0.01)]
			once = simdi
			if i == 0:
				ilk = simdi
			for v in simdi.size():
				if ilk[v].y < 0.03 and int(ke[int(sec[v]) * 4]) < f.govde:
					kay = maxf(kay, Vector2(simdi[v].x - ilk[v].x, simdi[v].z - ilk[v].z).length())
			var al := PackedVector3Array()
			for v in simdi.size():
				if int(ke[int(sec[v]) * 4]) < f.govde:
					al.append(simdi[v])
			if i == int(q[1]) - 1:
				for p in al:
					boylar = Vector2(minf(boylar.x, p.y), maxf(boylar.y, p.y))
			if i == 0 or i == int(q[1]) / 2 or i == int(q[1]) - 1:
				# Yere basış bütün gövde köşelerinden (seyrek örnek en alçağı kaçırıyor)
				var ea := INF
				for v in kose.size():
					if int(ke[v * 4]) < f.govde:
						var y := 0.0
						for j in 4:
							if ag[v * 4 + j] > 0.0:
								var m := o + int(ke[v * 4 + j]) * 12 + 4
								y += (d[m] * kose[v].x + d[m + 1] * kose[v].y + d[m + 2] * kose[v].z + d[m + 3]) * ag[v * 4 + j]
						ea = minf(ea, y)
				yer_en = Vector2(minf(yer_en.x, ea), maxf(yer_en.y, ea))
			for p in al:
				if p.y < 0.12:
					ayak = Vector2(minf(ayak.x, p.z), maxf(ayak.y, p.z))
		liste += "%s:%d/%.2fs/%.2f%s " % [k, q[1], q[3], en, (" (" + nerede + ")") if en > 0.35 else ""]
		if yer_en.y > 0.06 or yer_en.x < -0.05:
			liste += "[yer %.2f..%.2f] " % [yer_en.x, yer_en.y]
			if not atli:
				kusur.append("%s %s yere basmiyor %.2f..%.2f" % [ad, k, yer_en.x, yer_en.y])
		if k in ["dur", "dur2", "dur3", "konus_r", "konus_l"]:
			liste += "[kayma %.3f] " % kay
			if kay > 0.05:
				kusur.append("%s %s ayak kayiyor %.3f" % [ad, k, kay])
		if k in ["yuru", "kos", "kac"]:
			liste += "[ayak izi %.2f] " % (ayak.y - ayak.x)
			if ayak.y - ayak.x < (0.4 if k == "yuru" else 0.6) and not atli:
				kusur.append("%s %s bacak oynamiyor %.2f" % [ad, k, ayak.y - ayak.x])
		if k.begins_with("ol_"):
			liste += "[son boy %.2f] " % (boylar.y - boylar.x)
			if boylar.y - boylar.x > 0.95 and not atli and boylar.y > 0.95:
				kusur.append("%s %s yere yatmiyor %.2f" % [ad, k, boylar.y - boylar.x])
		if bozuk > 0:
			kusur.append("%s %s bozuk sayi %d" % [ad, k, bozuk])
	printerr("  ", ad, " ", liste)


func _y(d: PackedFloat32Array, o: int, x: Vector3, ke: PackedFloat32Array, ag: PackedFloat32Array, v: int) -> float:
	var y := 0.0
	for j in 4:
		if ag[v * 4 + j] > 0.0:
			var m := o + int(ke[v * 4 + j]) * 12 + 4
			y += (d[m] * x.x + d[m + 1] * x.y + d[m + 2] * x.z + d[m + 3]) * ag[v * 4 + j]
	return y


## Her kemiğe bağlı köşelerin 26 yöndeki uçları: hangi duruşta olursa olsun en alçak nokta bunların içindedir
func _uclar(kose: PackedVector3Array, ke: PackedFloat32Array) -> Array:
	var en := {}
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				var yon := Vector3(x, y, z)
				if yon == Vector3.ZERO:
					continue
				for v in kose.size():
					var a := Vector4i(x, y, z, int(ke[v * 4]))
					var u := kose[v].dot(yon)
					if not en.has(a) or u > (en[a] as Array)[0]:
						en[a] = [u, v]
	var out := {}
	for a: Vector4i in en:
		out[(en[a] as Array)[1]] = true
	return out.keys()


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
