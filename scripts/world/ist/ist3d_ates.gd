extends RefCounted
## IST3D ateşi ve dumanı (P6). Tablo ve doku P5'in: assets/ist3d/duman.json (türler: ates, kivilcim, ocak_dumani, tutme, sutun, uzak; gün
## satırları), doku/{alev,puf_a,puf_b}.png. Yerler oyunun: FallenCity'nin bugünkü ateşleri (cadde) ve tüten yanık evleri; `tutme` P5'in yanık
## izlerinin üstünde. Parçacıklar CPU'da (Compatibility).

const KOK := "res://assets/ist3d/"
static var _tablo := {}
static var _mal := {}
static var _ag: QuadMesh
static var _lamba: Array = []            # canlı ateş lambaları (saat değişince enerjileri değişir)
static var _kip := "gunduz_duman"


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
	for y in eski:
		no += 1
		if y.y < 1.0:
			koy(kok, "ates", Vector3(y.x, 0.16, y.z), 0.95 + 0.05 * (no % 3), no)
		else:                                                              # çatısız yanık evin içinden yükselen sütun
			koy(kok, "sutun", Vector3(y.x, 0.0, y.z), 0.9, no)
	for q: Dictionary in tablo().get("yer", []):
		if q["tur"] == "tutme" and q["yer"][2] > -34.0:
			no += 1
			koy(kok, "tutme", _v(q["yer"]), q["olcek"], no)


static func koy(kok: Node3D, tur: String, yer: Vector3, olcek := 1.0, no := 0) -> void:
	var T: Dictionary = tablo()["tur"][tur]
	if T.has("alev"):
		_alev(kok, T, yer, olcek, no)
	else:
		_parcacik(kok, tur, T, yer, olcek, no)
	for b: String in T.get("birlikte", []):
		koy(kok, b, yer, olcek, no + 40)


## Bir ateşin bütün levhaları tek çizim (çoklu ağ)
static func _alev(kok: Node3D, T: Dictionary, yer: Vector3, olcek: float, no: int) -> void:
	if _ag == null:
		_ag = QuadMesh.new()
		_ag.size = Vector2(T["en_boy"], 1.0)
		_ag.center_offset = Vector3(0, 0.5 - float(T["dip_gomme"]), 0)
	var L: Array = T["alev"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _ag
	mm.instance_count = L.size()
	for i in L.size():
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(L[i]["boy"]) * olcek), _v(L[i]["yer"]) * olcek))
		mm.set_instance_custom_data(i, Color(float(L[i]["faz"]) + no * 1.7, float((i + no) % 2), 0, 0))
	var a := MultiMeshInstance3D.new()
	a.name = "Ist3dAlev"
	a.multimesh = mm
	a.material_override = _m("alev")
	a.position = yer
	a.custom_aabb = AABB(Vector3(-0.9, -0.2, -0.9) * olcek, Vector3(1.8, 1.4, 1.8) * olcek)
	_isaret(a)
	kok.add_child(a)
	var I: Dictionary = T["isik"]
	var l := OmniLight3D.new()
	l.name = "Ist3dAtesIsigi"
	l.light_color = Color(String(I["renk"]))
	l.light_energy = _tablo["gun"][_kip]["isik_enerji"]
	l.omni_range = I["menzil"]
	l.omni_attenuation = I["sonum"]
	l.position = yer + Vector3(0, float(I["yukseklik"]), 0)
	_isaret(l)
	kok.add_child(l)
	_lamba.append(l)


static func _deger(e: Array, t: float) -> float:
	for i in e.size() - 1:
		if t <= float(e[i + 1][0]):
			return lerpf(e[i][1], e[i + 1][1], (t - float(e[i][0])) / maxf(float(e[i + 1][0]) - float(e[i][0]), 1e-5))
	return e[-1][1]


static func _parcacik(kok: Node3D, ad: String, T: Dictionary, yer: Vector3, o: float, no: int) -> void:
	var dl: Array = T["doku"] if T["doku"] != null else []
	var pay_a := 0.0                                                       # puf_a'nın payı (gerisi puf_b); ikisi tek sistemde
	for i in dl.size():
		if dl[i] == "puf_a.png":
			pay_a += float(T["doku_payi"][i])
	var c := CPUParticles3D.new()
	c.name = "Ist3d_%s_%d" % [ad, no]
	c.position = yer + Vector3(0, float(T["yukseklik"]) * o, 0)
	c.amount = maxi(1, int(T["amount"]))
	c.anim_offset_max = 1.0                                                # INSTANCE_CUSTOM.z: hangi puf
	c.lifetime = T["lifetime"]
	c.preprocess = T["preprocess"]
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = float(T["emission_sphere_radius"]) * o
	# ev dibindeki ateşin dumanı duvarın içine değil sokağa yatar (31o'da sokak ekseni x = 0)
	var yat := Vector3(-1, 1, 1) if yer.x > 2.0 and ad in ["ocak_dumani", "kivilcim"] else Vector3.ONE
	c.direction = _v(T["direction"]) * yat
	c.spread = T["spread"]
	c.initial_velocity_min = T["initial_velocity"][0]
	c.initial_velocity_max = T["initial_velocity"][1]
	c.gravity = _v(T["gravity"]) * yat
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
