extends RefCounted
## IST3D ateşi ve dumanı (P6). Tablo ve doku P5'in: assets/ist3d/duman.json (türler: ates, kivilcim, ocak_dumani, tutme, sutun, uzak; gün
## satırları), doku/{alev,puf_a,puf_b}.png. Yerler oyunun: FallenCity'nin bugünkü ateşleri (cadde) ve tüten yanık evleri; `tutme` P5'in yanık
## izlerinin üstünde. Parçacıklar CPU'da (Compatibility).

const KOK := "res://assets/ist3d/"
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
static var _tablo := {}
static var _mal := {}
static var _ag: QuadMesh
static var _lamba: Array = []            # canlı ateş lambaları (saat değişince enerjileri değişir)
static var _kip := "gunduz_duman"
## Ateş başına duman: [ömür, hız, duvardan uzaklaşma, caddeye boyuna yatma, puf boyu] çarpanı. Boylar ayrı, rüzgâr tek (sancakların yönü, −x).
const OCAK_CESIT := [[1.0, 1.0, 1.0, 1.0, 1.0], [0.72, 0.78, 0.8, 0.5, 0.86], [1.25, 1.12, 1.3, 1.7, 1.1], [0.88, 0.92, 0.9, 0.8, 0.95]]
const ALEV_EN := 1.45              # levhanın en çarpanı: gövde dolgun


static func tablo() -> Dictionary:
	if _tablo.is_empty() and FileAccess.file_exists(KOK + "duman.json"):
		_tablo = JSON.parse_string(FileAccess.get_file_as_string(KOK + "duman.json"))
	return _tablo


static func _m(ad: String) -> ShaderMaterial:
	if not _mal.has(ad):
		var m := ShaderMaterial.new()
		m.resource_name = "ist3d_" + ad
		m.shader = load("res://scripts/world/ist/%s.gdshader" % ("ist3d_alev" if ad == "alev" else "ist3d_duman"))
		for k: String in (["alev"] if ad == "alev" else ["puf_a", "puf_b"]):
			m.set_shader_parameter(k, load(KOK + "doku/" + k + ".png"))
		m.render_priority = 1 if ad == "alev" else 0                       # bütün alevler tek düğüm: uzaklık sıralaması tutmaz, dumandan sonra çizilir
		_mal[ad] = m
	return _mal[ad]


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func saat(kip: String) -> void:
	_kip = kip
	if tablo().is_empty():
		return
	var g: Dictionary = _tablo["gun"][kip]
	_m("duman").set_shader_parameter("isik", _v(g["isik"]))
	_m("duman").set_shader_parameter("golge", _v(g["golge"]))
	_m("duman").set_shader_parameter("alev_kat", g["alev_kat"])
	_m("duman").set_shader_parameter("ates_guc", maxf(float(g["isik_enerji"]) - 0.5, 0.0) / 2.1)      # gündüz ≈ 0,1 · akşam ≈ 0,5 · gece 1
	_m("alev").set_shader_parameter("alev_kat", g["alev_kat"])
	var d: Vector2 = Gun.GUN[kip]["gunes_donus"]
	_m("duman").set_shader_parameter("gunes_yon", Basis.from_euler(Vector3(deg_to_rad(d.x), deg_to_rad(d.y), 0.0)) * Vector3(0, 0, 1))
	_lamba = _lamba.filter(func(l): return is_instance_valid(l))
	for l: OmniLight3D in _lamba:
		l.light_energy = g["isik_enerji"]


static func _isaret(n: Node3D) -> void:
	n.set_meta("ist3d", "ates")
	n.set_meta("no_bake", true)
	n.set_meta("birlik_yok", true)
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bölgenin bütün ateşleri. eski: FallenCity.fires (kok'un çerçevesine çevrilmiş yerler)
static func kur(kok: Node3D, eski: Array[Vector3]) -> void:
	var no := 0
	var ates: Array = []
	var tutme: Array = []
	for y in eski:
		no += 1
		if y.y < 1.0:
			ates.append([Vector3(y.x, 0.16, y.z), 0.95 + 0.05 * (no % 3), no])
		else:                                                              # çatısız yanık evin içinden yükselen sütun
			_parcacik(kok, "sutun", [[Vector3(y.x, 0.0, y.z), 0.9, no]])
	for q: Dictionary in tablo().get("yer", []):
		if q["tur"] == "tutme" and q["yer"][2] > -34.0:
			no += 1
			tutme.append([_v(q["yer"]), float(q["olcek"]), no])
	# Çizim sayısı: alevlerin hepsi, tütenlerin hepsi ve sokağın bir yanındaki kıvılcımlar tek çizim. Ocak dumanı ateş başına ayrı kalır:
	# motor pufun yerini rastgele seçer, birleşince sütunda boşluk açılırdı.
	if not ates.is_empty():
		_alev(kok, ates)
		for i in ates.size():
			_parcacik(kok, "ocak_dumani", [ates[i]], OCAK_CESIT[i % OCAK_CESIT.size()])
		for yan: Array in [ates.filter(func(q): return q[0].x > 2.0), ates.filter(func(q): return q[0].x <= 2.0)]:
			if not yan.is_empty():
				_parcacik(kok, "kivilcim", yan)
	if not tutme.is_empty():
		_parcacik(kok, "tutme", tutme)


## L: [[yer, ölçek, numara], …]. Bütün ateşlerin bütün levhaları tek çizim (çoklu ağ); lamba ateş başına
static func _alev(kok: Node3D, L: Array) -> void:
	var T: Dictionary = tablo()["tur"]["ates"]
	if _ag == null:
		_ag = QuadMesh.new()
		_ag.size = Vector2(T["en_boy"], 1.0)
		_ag.center_offset = Vector3(0, 0.5 - float(T["dip_gomme"]), 0)
	var V: Array = T["alev"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _ag
	mm.instance_count = V.size() * L.size()
	var I: Dictionary = T["isik"]
	var kutu := AABB()
	for j in L.size():
		var yer: Vector3 = L[j][0]
		var o: float = L[j][1]
		var no: int = L[j][2]
		for i in V.size():
			mm.set_instance_transform(j * V.size() + i, Transform3D(Basis().scaled(Vector3(ALEV_EN, 0.88, ALEV_EN) * float(V[i]["boy"]) * o), yer + _v(V[i]["yer"]) * o))
			mm.set_instance_custom_data(j * V.size() + i, Color(float(V[i]["faz"]) + no * 1.7, float((i + no) % 2), 0, 0))
		var b := AABB(yer + Vector3(-0.9, -0.2, -0.9) * o, Vector3(1.8, 1.4, 1.8) * o)
		kutu = b if j == 0 else kutu.merge(b)
		var l := OmniLight3D.new()
		l.name = "Ist3dAtesIsigi%d" % j
		l.light_color = Color(String(I["renk"]))
		l.light_energy = _tablo["gun"][_kip]["isik_enerji"]
		l.omni_range = I["menzil"]
		l.omni_attenuation = I["sonum"]
		l.position = yer + Vector3(0, float(I["yukseklik"]), 0)
		_isaret(l)
		kok.add_child(l)
		_lamba.append(l)
	var a := MultiMeshInstance3D.new()
	a.name = "Ist3dAlev"
	a.multimesh = mm
	a.material_override = _m("alev")
	a.custom_aabb = kutu
	_isaret(a)
	kok.add_child(a)


static func _deger(e: Array, t: float) -> float:
	for i in e.size() - 1:
		if t <= float(e[i + 1][0]):
			return lerpf(e[i][1], e[i + 1][1], (t - float(e[i][0])) / maxf(float(e[i + 1][0]) - float(e[i][0]), 1e-5))
	return e[-1][1]


## L: [[yer, ölçek, numara], …]; birden çoksa tek sistem hepsinden doğurur (doğum noktaları önceden seçilir)
static func _parcacik(kok: Node3D, ad: String, L: Array, cs: Array = OCAK_CESIT[0]) -> void:
	var T: Dictionary = tablo()["tur"][ad]
	var yer := Vector3.ZERO
	var o := 0.0
	for q: Array in L:
		yer += q[0] / float(L.size())
		o += q[1] / float(L.size())
	var no: int = L[0][2]
	var dl: Array = T["doku"] if T["doku"] != null else []
	var pay_a := 0.0                                                       # puf_a'nın payı (gerisi puf_b); ikisi tek sistemde
	for i in dl.size():
		if dl[i] == "puf_a.png":
			pay_a += float(T["doku_payi"][i])
	var c := CPUParticles3D.new()
	c.name = "Ist3d_%s_%d" % [ad, no]
	c.position = yer + Vector3(0, float(T["yukseklik"]) * o, 0)
	c.amount = maxi(1, roundi(float(T["amount"]) * float(cs[0]))) * L.size()
	c.anim_offset_max = 1.0                                                # INSTANCE_CUSTOM.z: hangi puf
	c.lifetime = float(T["lifetime"]) * float(cs[0])
	var yatis := Vector3(cs[2], 1.0, cs[3])
	o *= float(cs[4])
	c.preprocess = T["preprocess"]
	if L.size() == 1:
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = float(T["emission_sphere_radius"]) * o
	else:
		var zar := RandomNumberGenerator.new()
		zar.seed = 1453 + no
		var nk := PackedVector3Array()
		for q: Array in L:
			for i in 40:
				var y := Vector3(zar.randfn(), zar.randfn(), zar.randfn()).normalized() * zar.randf()
				nk.append(q[0] - yer + y * float(T["emission_sphere_radius"]) * float(q[1]))
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		c.emission_points = nk
	# Rüzgâr −x (sancaklarla bir). Batı evinin dibindeki ateşte duman önce duvardan açılır, rüzgâr onu ancak saçak boyunda çevirir
	var yat := Vector3(-0.9, 1, 1) if yer.x < -2.0 and ad in ["ocak_dumani", "kivilcim"] else Vector3.ONE
	c.direction = _v(T["direction"]) * yat * yatis
	c.spread = T["spread"]
	c.initial_velocity_min = float(T["initial_velocity"][0]) * float(cs[1])
	c.initial_velocity_max = float(T["initial_velocity"][1]) * float(cs[1])
	c.gravity = _v(T["gravity"]) * Vector3(0.7 if yat.x < 0.0 else 1.0, 1, 1) * yatis
	c.scale_amount_min = float(T["scale"][0]) * o
	c.scale_amount_max = float(T["scale"][1]) * o
	c.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	c.use_fixed_seed = true
	c.seed = 100 * no
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	c.mesh = q
	var g := Gradient.new()
	var of := PackedFloat32Array()
	var co := PackedColorArray()
	if T["doku"] == null:                                              # kıvılcım
		c.lifetime_randomness = 0.6
		for e: Array in T["renk_ucu"]:
			of.append(e[0])
			co.append(Color(e[1][0], e[1][1], e[1][2], e[1][3]))
		if not _mal.has("kivilcim"):
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.billboard_keep_scale = true
			m.vertex_color_use_as_albedo = true
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.disable_receive_shadows = true
			var gt := GradientTexture2D.new()                          # yuvarlak, sönen nokta: düz levha yakında kare görünüyordu
			gt.fill = GradientTexture2D.FILL_RADIAL
			gt.fill_from = Vector2(0.5, 0.5)
			gt.fill_to = Vector2(0.98, 0.5)
			gt.width = 32
			gt.height = 32
			gt.gradient = Gradient.new()
			gt.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
			gt.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
			m.albedo_texture = gt
			m.render_priority = 1
			_mal["kivilcim"] = m
		c.material_override = _mal["kivilcim"]
	else:
		var cu := Curve.new()
		cu.max_value = 100.0
		for e: Array in T["scale_curve"]:
			cu.add_point(Vector2(e[0], e[1]), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
		c.scale_amount_curve = cu
		for j in 21:
			var t := j / 20.0
			of.append(t)
			co.append(Color(_deger(T["koyuluk"], t), _deger(T["yangin_payi"], t), (0.9 * pay_a + (1.0 if T.get("yangin_alt", false) else 0.0)) / 2.0, _deger(T["alfa"], t)))
		c.angle_min = T["angle"][0]
		c.angle_max = T["angle"][1]
		c.angular_velocity_min = T["angular_velocity"][0]
		c.angular_velocity_max = T["angular_velocity"][1]
		c.material_override = _m("duman")
	g.offsets = of
	g.colors = co
	c.color_ramp = g
	_isaret(c)
	kok.add_child(c)
	if ad == "ocak_dumani" and c.is_inside_tree():
		_m("duman").set_shader_parameter("ates_y", c.global_position.y)
	c.emitting = true
