extends RefCounted
## UFUK (S3): veri sınırının ötesindeki sırtlar, Adalar, Samanlı ve karlı Uludağ (v2); Ege adaları (Bölüm 19); Trakya sırtları (35o).
## Ağlar docs/_kanit_semt/s3/arac/ufuk/uret.py ile pişer; ışık ve uzaklık pusu gölgelendiricinin içinde, rengi göğün ufkundan gelir.
## Çarpışma yok, rastgele sayı kullanılmaz.
## Kanca sözleşmesi (docs/_kanit_semt/s1/kanca.md): v2'de semt_kur kur()'u çağırır. 19 ve 35o kendi sahnesindedir, ege() ve trakya()'yı kendileri çağırır.
const SEMT := "Ufuk ve Boğaz sırtları"
const PARCA := []
const DUNYA := "v2"
const YER := "res://assets/ist3d/s3/"
const BAYRAK := "res://scripts/world/ist/semt/semt_bayrak.gd"
## v2'nin en uzak noktası 23 km ötede (Uludağ); oyuncu kamerası Godot varsayılanı 4000 m'de keser
const UZAK_V2 := 40000.0


## 19 ve 35o'nun anahtarı: S1'in bayrağı. Dosya yoksa kapalı: eski ufuk aynen çizilir
static func acik() -> bool:
	return ResourceLoader.exists(BAYRAK) and bool(load(BAYRAK).call("acik", SEMT))


static func _mal(ad: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(YER + ad + ".gdshader")
	return m


static func _dugum(ebeveyn: Node3D, ag: Mesh, ad: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = ag
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("birlik_yok", true)          # gorsel_dil.gd gölgelendiriciyi kopyalamasın: renkler her gün kipinde yeniden yazılır
	mi.set_surface_override_material(0, _mal("ufuk"))
	if ag.get_surface_count() > 1:
		mi.set_surface_override_material(1, _mal("ufuk_serit"))
	ebeveyn.add_child(mi)
	return mi


## v2: eski şerit ve koniler gizlenir (layers = 0), yerlerine pişmiş ufuk konur
static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if not ResourceLoader.exists(YER + "ufuk.res"):
		push_error("SEMT EKSIK ufuk/ufuk.res")
		return
	var n: Node = ebeveyn
	while n != null:
		var eski := n.get_node_or_null("Ufuk") as MeshInstance3D
		if eski != null:
			eski.layers = 0
			break
		n = n.get_parent()
	var mi := _dugum(ebeveyn, load(YER + "ufuk.res"), "S3_Ufuk")
	mi.position = Vector3(IstGeo.OX, 0.0, IstGeo.OZ)
	var t := Ton.new(mi)
	t.uzak = UZAK_V2
	mi.add_child(t)


static func _ekle(mi: MeshInstance3D, d0: float, boy: float, en_az: float, en_cok: float, sabit: Dictionary) -> void:
	for i in mi.mesh.get_surface_count():
		for a: String in sabit:
			(mi.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter(a, sabit[a])
	var t := Ton.new(mi)
	t.d0 = d0
	t.boy = boy
	t.en_az = en_az
	t.en_cok = en_cok
	mi.add_child(t)


## Bölüm 19, açık deniz: kuru Ege adaları. Bayrak kapalıysa ya da ağ yoksa false (çağıran eski adaları çizer)
static func ege(ebeveyn: Node3D) -> bool:
	if not acik() or not _var("ufuk_ege.res"):
		return false
	_ekle(_dugum(ebeveyn, load(YER + "ufuk_ege.res"), "S3_Ufuk"), 420.0, 170.0, 0.34, 0.60, {"desen": 11.0, "pus_koyu": 0.86})
	return true


## 35o, Trakya: vadinin üstünde kat kat sırt, tarla, koru çizgisi, köyler; yakın ağaçlar ortak kitten. Bayrak kapalıysa ya da
## bir parça eksikse false (çağıran eski ufku çizer). yer(x, z): sahnenin zemin yüksekliği
static func trakya(ebeveyn: Node3D, yer: Callable) -> bool:
	if not acik() or not _var("ufuk_trakya.res"):
		return false
	var kit: GDScript = load("res://scripts/world/ist/semt/semt_kit.gd")
	if kit.eksik(SEMT, AGAC) != "":
		return false
	var mi := _dugum(ebeveyn, load(YER + "ufuk_trakya.res"), "S3_Ufuk")
	mi.position = Vector3(0, 0, 60)
	_ekle(mi, 300.0, 420.0, 0.22, 0.84, {"yay": 260.0, "yapili": 1.0, "pus_koyu": 0.93, "pus_mavi": Vector3(0.92, 0.98, 1.05)})
	_agaclar(ebeveyn, yer, kit)
	ebeveyn.add_child((load("res://scripts/world/ist/semt/semt_kur.gd") as GDScript).get_script_constant_map()["Isik"].new())
	return true


static func _var(ad: String) -> bool:
	if ResourceLoader.exists(YER + ad):
		return true
	push_error("SEMT EKSIK ufuk/" + ad)
	return false


## 35o'nun yakın ağaçları: dere boyunda çınar, yamaçta ıhlamur öbekleri, köy yanında dut ve erik. [tür, x, z, saçılma, sayı]
const AGAC := ["cinar_a", "cinar_b", "ihlamur_a", "ihlamur_b", "dut_a", "dut_b", "erik_a", "cali_a", "cali_b"]
const OBEK := [["cinar", -58, 15, 7, 3], ["cinar", 62, -16, 8, 3], ["cinar", -92, -15, 9, 4], ["cinar", 104, 16, 10, 4],
	["ihlamur", -46, 62, 9, 4], ["ihlamur", 55, 98, 10, 5], ["ihlamur", -66, 118, 12, 5], ["ihlamur", 44, 158, 9, 3], ["ihlamur", 78, -60, 13, 6],
	["ihlamur", -62, -52, 9, 4], ["ihlamur", -104, 20, 12, 5], ["ihlamur", 108, 110, 12, 5], ["ihlamur", 46, -118, 10, 4], ["ihlamur", -40, -138, 10, 4],
	["dut", -72, -74, 9, 4], ["dut", -76, 150, 9, 4], ["dut", 76, 38, 8, 3], ["dut", 60, -140, 8, 3], ["erik", -98, -104, 9, 6], ["erik", 100, 66, 9, 6], ["erik", -106, 186, 9, 6],
	["cali", -38, 30, 14, 9], ["cali", 40, 60, 16, 10], ["cali", -50, 90, 18, 10], ["cali", 48, -34, 14, 8], ["cali", 60, 130, 18, 9]]

static func _agaclar(ebeveyn: Node3D, yer: Callable, kit: GDScript) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3508
	var liste := {}
	for o: Array in OBEK:
		var dolu: Array[Vector2] = []
		var acik_m := 1.6 if o[0] == "cali" else (4.0 if o[0] == "erik" else 6.5)
		for i in int(o[4]) * 8:
			if dolu.size() >= int(o[4]):
				break
			var p := Vector2(float(o[1]), float(o[2])) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(o[3])
			if absf(p.x) < 27.0 or absf(p.y) < 12.5 or dolu.any(func(q: Vector2) -> bool: return q.distance_to(p) < acik_m):
				continue
			dolu.append(p)
			var ad: String = o[0] + ("_a" if o[0] == "erik" or rng.randf() < 0.5 else "_b")
			var k := 1 if absf(p.x) < 84.0 else 2
			var s := rng.randf_range(0.78, 1.12) * (0.62 if o[0] == "cinar" or o[0] == "ihlamur" else 1.0)
			var h := minf(minf(yer.call(p.x - 0.4, p.y), yer.call(p.x + 0.4, p.y)), yer.call(p.x, p.y))
			var t := "%s|%d" % [ad, k]
			if not liste.has(t):
				liste[t] = []
			liste[t].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.1), s)), Vector3(p.x, h, p.y)), rng.randf()])
	for t: String in liste:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = kit.ag(t.get_slice("|", 0), int(t.get_slice("|", 1)))
		mm.instance_count = liste[t].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, liste[t][i][0])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(liste[t][i][1], 0, 0, 0))
		var g := MultiMeshInstance3D.new()
		g.name = "S3_" + t.replace("|", "_k")
		g.multimesh = mm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.set_meta("birlik_yok", true)
		ebeveyn.add_child(g)


## Göğü, güneşi ve sisi izler; değişince (gün kipi, uçuş sisi, bölümün gecesi) malzemenin renklerini yeniler.
class Ton extends Node:
	var mi: MeshInstance3D
	var uzak := 0.0                # > 0: etkin kameranın far değeri en az bu olur
	var d0 := 4600.0               # dikiş uzaklığı: burada pus motorun sisiyle eşit
	var boy := 6500.0
	var en_az := 0.50
	var en_cok := 0.82
	var _imza := []
	var _gunes: DirectionalLight3D
	var _ara := 0

	func _init(m: MeshInstance3D) -> void:
		mi = m
		name = "Ton"
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_process(0.0)

	func _process(_dt: float) -> void:
		var vp := get_viewport()
		var cam := vp.get_camera_3d()
		if uzak > 0.0 and cam != null and cam.far < uzak:
			cam.far = uzak
		var w := vp.find_world_3d()
		var e: Environment = w.environment if w != null else null
		if e == null:
			return
		_ara -= 1
		if _ara <= 0 or not is_instance_valid(_gunes) or not _gunes.is_inside_tree():
			_ara = 90
			_gunes = null                                        # yalnız bu 3B dünyanın ışığı (portre stüdyosu ve telefonun kendi ışıkları var)
			for l: DirectionalLight3D in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				if l.is_visible_in_tree() and l.get_world_3d() == w and (_gunes == null or l.light_energy > _gunes.light_energy):
					_gunes = l
		var sm: Material = e.sky.sky_material if e.sky != null else null
		var im := [sm, e.fog_enabled, e.fog_density, e.fog_mode, e.ambient_light_color, e.ambient_light_energy, e.tonemap_exposure, e.background_energy_multiplier]
		if sm is ProceduralSkyMaterial:
			im.append((sm as ProceduralSkyMaterial).sky_horizon_color)
		if _gunes != null:
			im.append_array([_gunes.shadow_enabled, _gunes.light_color, _gunes.light_energy, _gunes.global_basis.z])
		if im == _imza:
			return
		_imza = im
		_boya(e, sm)

	static func _v(c: Color) -> Vector3:
		var l := c.srgb_to_linear()
		return Vector3(l.r, l.g, l.b)

	func _boya(e: Environment, sm: Material) -> void:
		var d := {"pus_d0": d0, "pus_L": boy}
		if sm is ShaderMaterial and (sm as ShaderMaterial).get_shader_parameter("pus") != null:      # P8 göğü
			var s := sm as ShaderMaterial
			d["g_ufuk"] = s.get_shader_parameter("ufuk")
			d["g_pus"] = s.get_shader_parameter("pus")
			d["g_hale"] = s.get_shader_parameter("hale_renk")
			d["g_ates"] = s.get_shader_parameter("ufuk_ates")
			d["g_haleg"] = s.get_shader_parameter("hale")
			var tv := s.get_shader_parameter("tavan") as float
			if tv > 0.0:                                        # fırtına: göğün tavanı ufku karartır
				d["g_ufuk"] *= lerpf(1.0, 0.62, tv)
				d["g_pus"] *= lerpf(1.0, 0.62, tv)
			d["g_isi"] = s.get_shader_parameter("ufuk_isi")
		else:
			var u := e.fog_light_color
			if sm is ProceduralSkyMaterial:
				u = (sm as ProceduralSkyMaterial).sky_horizon_color
			d["g_ufuk"] = _v(u) * e.background_energy_multiplier
			d["g_pus"] = d["g_ufuk"]
			d["g_ates"] = 0.0
			d["g_haleg"] = 0.0
			d["g_isi"] = 0.0
		var gy := Vector3(0.4, 0.6, 0.5)
		var gr := Vector3.ZERO
		if _gunes != null:
			gy = _gunes.global_basis.z
			gr = _v(_gunes.light_color) * _gunes.light_energy
		d["gunes_yon"] = gy
		d["gece"] = 1.0 if _gunes != null and _gunes.light_color.b > _gunes.light_color.r and _gunes.light_energy < 0.8 else 0.0      # SemtKur.Isik ile aynı ölçüt
		d["gunes"] = gr
		d["golgeli"] = 1.0 if _gunes != null and _gunes.shadow_enabled else 0.0
		var o := _v(e.ambient_light_color) * e.ambient_light_energy
		if e.ambient_light_source == Environment.AMBIENT_SOURCE_SKY or e.ambient_light_source == Environment.AMBIENT_SOURCE_BG:
			o = (d["g_ufuk"] as Vector3) * e.ambient_light_energy
		d["ortam"] = o
		var k := en_az
		if e.fog_enabled:
			k = 1.0 - exp(-d0 * e.fog_density) if e.fog_mode == Environment.FOG_MODE_EXPONENTIAL else e.fog_density
		d["pus_k"] = clampf(k, en_az, en_cok)
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			for a: String in d:
				m.set_shader_parameter(a, d[a])
