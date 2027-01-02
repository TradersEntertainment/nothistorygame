class_name Vfx
## Çizgi film efektleri: patlama (ateş topu, duman mantarı, moloz, flaş ışığı), toz bulutu, duman halkası.
## Hepsi CPUParticles3D (GL Compatibility'de güvenilir) ve kendini birkaç saniye sonra siler.


static func _mat(color: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if emission > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	return m


static func _burst(parent: Node, pos: Vector3, amount: int, mesh: Mesh, color_ramp: Gradient, life: float,
		speed: Vector2, spread: float, gravity: Vector3, scale: Vector2, direction := Vector3.UP) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = life
	p.mesh = mesh
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = gravity
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.scale_amount_min = scale.x
	p.scale_amount_max = scale.y
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	if mesh.has_meta("puf"):            # topak fırıldak gibi dönmez: her biri başka açıyla doğar, ağır ağır kıvrılır
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -22.0
		p.angular_velocity_max = 22.0
	p.color_ramp = color_ramp
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.4))
	sc.add_point(Vector2(0.25, 1.0))
	sc.add_point(Vector2(1.0, 0.7))
	p.scale_amount_curve = sc
	parent.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(life + 0.5, false).timeout.connect(p.queue_free)
	return p


## KÖZ / KIVILCIM: kameraya dönen, ortası parlak kenarı sönen küçük ışık noktası; kameranın dibinde söner (köşeli turuncu
## daireler göz önünden geçince ekranı kaplıyordu: 31o yanan ev). r: parlak çekirdeğin yarıçapı
static var _koz_doku: GradientTexture2D
static var _koz_ag := {}
static func koz(r: float, renk := Color.WHITE, guc := 1.6) -> QuadMesh:
	var anahtar := "%.4f|%s|%.2f" % [r, renk.to_html(), guc]
	if _koz_ag.has(anahtar):
		return _koz_ag[anahtar]
	if _koz_doku == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.22, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		_koz_doku = GradientTexture2D.new()
		_koz_doku.gradient = g
		_koz_doku.width = 64
		_koz_doku.height = 64
		_koz_doku.fill = GradientTexture2D.FILL_RADIAL
		_koz_doku.fill_from = Vector2(0.5, 0.5)
		_koz_doku.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _koz_doku
	m.albedo_color = Color(renk.r * guc, renk.g * guc, renk.b * guc, renk.a)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.35
	m.distance_fade_max_distance = 1.5
	m.disable_receive_shadows = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 5.0
	q.material = m
	_koz_ag[anahtar] = q
	return q


static func _sphere(r: float, mat: Material, seg := 8) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(4, seg / 2)
	m.material = mat
	return m


## TOZ, DUMAN, BUĞU TOPAĞI (Hızır'ın vuruş karesi: kan buğusu "köşeli büyük kırmızı top"). KÖK: bulutlar 8 dilimli yarı saydam
## kürelerdi; kenarı köşeli, içi düz cam topu gibi duruyordu (17e su sıçramasında 0.99.139'da giderilen kusurun aynısı). Yerine
## kameraya dönen yumuşak topak: kenarı lobludur, kabartısı (normal) küre gibi ışık alır, renk ve saydamlığı eskisinden gelir.
## r: eski kürenin yarıçapı. GDERI_PUF0=1: eskisi
static var _puf_doku: Array = []


## ASCI 44: uzak duman sütununun topağı. puf()'un belirgin lobları açık gökte üst üste binen daireler gibi okunuyordu;
## burada kenar gürültüyle dağılır, yoğunluk ortadan dışa yavaşça söner (ışıksız, tek renk).
static var _duman_doku: Texture2D


static func duman(r: float, renk: Color, isikli := false) -> Mesh:
	if OS.has_environment("GDERI_PUF0"):
		return _sphere(r, _mat(renk))
	if _duman_doku == null:
		var n := 128
		var nz := FastNoiseLite.new()
		nz.seed = 44
		nz.frequency = 0.021
		nz.fractal_octaves = 4
		var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var q := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var g := nz.get_noise_2d(x, y)
				var d := q.length() + g * 0.42
				var al := pow(1.0 - smoothstep(0.05, 0.92, d), 1.35) * (1.0 - smoothstep(0.8, 1.0, q.length()))
				var v := clampf(0.86 + g * 0.5 - q.y * 0.12, 0.0, 1.0)      # üstü açık, altı koyu
				im.set_pixel(x, y, Color(v, v, v, al))
		im.generate_mipmaps()
		_duman_doku = ImageTexture.create_from_image(im)
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.albedo_texture = _duman_doku
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if isikli else BaseMaterial3D.SHADING_MODE_UNSHADED      # isikli: gece parlamaz
	if isikli:
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.roughness = 1.0
		m.metallic_specular = 0.0
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * r * 3.1
	qm.material = m
	qm.set_meta("puf", true)
	return qm


static func puf(r: float, renk := Color.WHITE, isikli := true) -> Mesh:
	if OS.has_environment("GDERI_PUF0"):
		return _sphere(r, _mat(renk))
	if _puf_doku.is_empty():
		var n := 96
		var rn := RandomNumberGenerator.new()
		rn.seed = 1453
		var top: Array[Vector3] = [Vector3(0, 0, 0.5), Vector3(-0.2, 0.17, 0.44), Vector3(0.24, 0.1, 0.42), Vector3(0.02, -0.26, 0.43)]    # x, y, yarıçap
		for i in 9:
			var a := TAU * i / 9.0 + rn.randf_range(-0.2, 0.2)
			var u := rn.randf_range(0.42, 0.56)
			top.append(Vector3(cos(a) * u, sin(a) * u, rn.randf_range(0.27, 0.38)))
		var gz := FastNoiseLite.new()
		gz.seed = 12
		gz.frequency = 0.045
		gz.fractal_octaves = 3
		var ren := Image.create(n, n, true, Image.FORMAT_RGBA8)
		var nor := Image.create(n, n, true, Image.FORMAT_RGB8)
		for y in n:
			for x in n:
				var q := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var h := 0.0
				var al := 0.0
				var nn := Vector3(0, 0, 1)
				for t in top:
					var d := q - Vector2(t.x, t.y)
					var k := 1.0 - d.length_squared() / (t.z * t.z)
					if k <= 0.0:
						continue
					al = 1.0 - (1.0 - al) * (1.0 - smoothstep(0.0, 1.0, k) * 0.9)
					var z := sqrt(k) * t.z
					if z > h:
						h = z
						nn = Vector3(d.x, -d.y, z + 0.08).normalized()
				nn = (nn + Vector3(q.x, -q.y, 0.35) * 0.9).normalized()     # loblar bütünün yuvarlağına yatar
				# kenar gürültüyle dağılır (ASCI 44: keskin loblar sabun köpüğü gibi okunuyordu)
				var gg := gz.get_noise_2d(x, y)
				al *= smoothstep(1.0, 0.45, q.length() + gg * 0.5)
				al *= smoothstep(0.98, 0.66, q.length() + gg * 0.12)      # karenin kenarına varmadan söner (yakındaki bulut düz çizgiyle kesiliyordu)
				var g := lerpf(0.62, 0.88, smoothstep(0.05, 0.6, h)) + gg * 0.12       # lob araları koyu: üst üste binince düz lekeye dönmez
				ren.set_pixel(x, y, Color(g, g, g, al))
				nor.set_pixel(x, y, Color(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, nn.z * 0.5 + 0.5))
		ren.generate_mipmaps()
		nor.generate_mipmaps()
		_puf_doku = [ImageTexture.create_from_image(ren), ImageTexture.create_from_image(nor)]
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.albedo_texture = _puf_doku[0]
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	if isikli:
		m.normal_enabled = true
		m.normal_texture = _puf_doku[1]
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.roughness = 1.0
		m.metallic_specular = 0.0
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q2 := QuadMesh.new()
	q2.size = Vector2.ONE * r * 2.5
	q2.material = m
	q2.set_meta("puf", true)
	return q2


static func _grad(colors: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		offs.append(float(i) / float(maxi(1, colors.size() - 1)))
		cols.append(colors[i])
	g.offsets = offs
	g.colors = cols
	return g


static var _alev_ag := {}


## Kare dizisini oynayan alev parçacığı (1 m kare; ömrü boyunca bir kez oynar)
static func _alev_parcacik(ad: String) -> QuadMesh:
	if _alev_ag.has(ad):
		return _alev_ag[ad]
	var yol := "res://assets/art/vfx/" + ad + ".png"
	if not GModel.dosya_var(yol):
		return null
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/alev_parcacik.gdshader")
	m.set_shader_parameter("doku", load(yol))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.3
	q.material = m
	q.set_meta("puf", true)
	_alev_ag[ad] = q
	return q


## Kırık taş parçacığı (kutu değil: moloz.gd'nin yontma taş ağı, birim boy); boyu parçacık ölçeği verir
static var _kirik_ag := {}
static func _kirik(i: int) -> Mesh:
	const MOL := preload("res://scripts/level/moloz.gd")
	# Molozun taş dokusu bölümde kuruluysa uçan parça da onu giyer (düz gri çokyüzlü yüzün önünden geçiyordu); değilse düz renk
	var dokulu := MOL._kirik_m is BaseMaterial3D
	var ad := i + (10 if dokulu else 0)
	if not _kirik_ag.has(ad):
		# yontma taş ağı havada küp gibi okunuyordu: köşeleri kopmuş, biçimsiz parça
		var g := (MOL.kiriklar()[i % 3] as ArrayMesh).duplicate() as ArrayMesh
		var m: BaseMaterial3D = MOL._kirik_m.duplicate() if dokulu else _mat(Color.WHITE)
		if dokulu:
			m.albedo_color = Color(0.72, 0.7, 0.67)      # gece duvardan parlak durmasın
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER      # kameraya değen parça ekranı kapatmaz
		m.distance_fade_min_distance = 0.4
		m.distance_fade_max_distance = 1.0
		g.surface_set_material(0, m)
		_kirik_ag[ad] = g
	return _kirik_ag[ad]


## Uçan güllenin ardında kısa, dağılan duman izi (düğümle birlikte gider)
static func iz(n: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.8
	p.local_coords = false
	p.mesh = puf(0.3, Color(1, 1, 1, 0.5))
	p.color_ramp = _grad([Color(0.62, 0.58, 0.54, 0.55), Color(0.72, 0.7, 0.68, 0.25), Color(0.75, 0.74, 0.72, 0.0)])
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_max = 0.5
	p.spread = 180.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	n.add_child(p)


## Top patlamasının dokuları ve gölgelendiricileri perde altında hazırlanır (ilk top atışında 8 MB doku oyun içinde açılıyor, kare 40-60 ms uzuyordu).
## d: sahnedeki herhangi bir düğüm; sahne başına bir kez
static func hazirla(d: Node) -> void:
	const ILK := preload("res://scripts/level/ilk_kullanim.gd")
	var adlar := ["patlama_buyuk", "patlama_kucuk"]
	ILK.iste(d, "patlama", adlar.map(func(a: String) -> String: return "res://assets/art/vfx/" + a + ".png"), func(kok: Node3D) -> void:
		for a: String in adlar:
			var q := _alev_parcacik(a)      # doku bununla elde kalır: sheet() de aynısını önbellekten alır
			if q != null:
				kok.call("ornek", q.material, true)
				var m := ShaderMaterial.new()
				m.shader = preload("res://scripts/level/alev_levha.gdshader")
				m.set_shader_parameter("doku", (q.material as ShaderMaterial).get_shader_parameter("doku"))
				kok.call("ornek", m))


## Patlama. size 1 = top patlaması.
static func explosion(parent: Node3D, pos: Vector3, size := 1.0) -> void:
	sheet(parent, pos + Vector3(0, 1.2 * size, 0), "patlama_buyuk" if size >= 1.0 else "patlama_kucuk", 8, 8, 6.0 * size, 1.25)      # ASCI 44: siyah çizgili çizgi film yıldızıydı
	# Ateş topu: kabaran alev öbekleri (her parçacık kare dizisini kendi hızında oynar), altında kısa bir ışıma
	var fire := Flame.particle_mesh("glow", 2.2)
	_burst(parent, pos, 8, fire, _grad([Color(1.0, 0.9, 0.6, 0.55), Color(1.0, 0.6, 0.2, 0.4), Color(0.7, 0.2, 0.05, 0.15), Color(0.3, 0.1, 0.05, 0.0)]),
		0.7, Vector2(1.5, 4.0) * size, 180.0, Vector3(0, 1.0, 0), Vector2(2.4, 4.2) * size)
	var alev := _alev_parcacik("patlama_buyuk" if size >= 1.0 else "patlama_kucuk")
	if alev:
		var yer := _zemin_alti(parent, pos)
		if not is_nan(yer):      # her patlamanın yeri başka: ağ ve malzeme bu patlamaya özel
			alev = alev.duplicate()
			alev.material = alev.material.duplicate()
			(alev.material as ShaderMaterial).set_shader_parameter("zemin", yer)
			(alev.material as ShaderMaterial).set_shader_parameter("erime", 0.6 * size)
		for k: Array in [[7, 0.95, Vector2(2.0, 5.0), Vector2(2.4, 3.6)], [9, 1.35, Vector2(4.5, 8.5), Vector2(1.5, 2.8)]]:
			var ap := _burst(parent, pos + Vector3(0, 0.4 * size, 0), k[0], alev, _grad([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.8)]),
				k[1], (k[2] as Vector2) * size, 120.0, Vector3(0, 1.8, 0), (k[3] as Vector2) * size)
			ap.anim_speed_min = 0.9
			ap.anim_speed_max = 1.15
			ap.damping_min = 4.0
			ap.damping_max = 7.0
			ap.explosiveness = 0.86
	var smoke := puf(0.9 * size, Color(1, 1, 1, 0.92))
	_burst(parent, pos + Vector3(0, 0.5, 0), 22, smoke, _grad([Color("5a5048"), Color("7a7068"), Color(0.55, 0.52, 0.5, 0.0)]),
		3.2, Vector2(2.0, 5.0) * size, 70.0, Vector3(0, 1.6, 0), Vector2(1.2, 2.8))
	# savrulan toprak ve taş (kutu değil: kırık kaya ağı)
	_burst(parent, pos, 30, _kirik(3), _grad([Color("6a4a2c"), Color("8a6a40"), Color("3a2a1e")]),
		2.2, Vector2(7.0, 15.0) * size, 75.0, Vector3(0, -12.0, 0), Vector2(0.09, 0.24) * size)
	var spark := koz(0.04 * size)
	_burst(parent, pos, 40, spark, _grad([Color("fff4c0"), Color("ffb040"), Color(1, 0.4, 0.1, 0.0)]),
		1.4, Vector2(8.0, 18.0) * size, 180.0, Vector3(0, -6.0, 0), Vector2(0.8, 1.2))
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 1.0, 0)
	light.light_color = Color("ffb050")
	light.light_energy = 9.0
	light.omni_range = 26.0 * size
	parent.add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 1.4)
	tw.tween_callback(light.queue_free)


## pos'un altındaki zeminin dünya yüksekliği (yoksa NAN)
static func _zemin_alti(parent: Node, pos: Vector3) -> float:
	var p3 := parent as Node3D
	if p3 == null or not p3.is_inside_tree():
		return NAN
	var g := p3.global_transform * pos
	var q := PhysicsRayQueryParameters3D.create(g + Vector3(0, 0.3, 0), g - Vector3(0, 30.0, 0))
	var v := p3.get_world_3d().direct_space_state.intersect_ray(q)
	return NAN if v.is_empty() else (v["position"] as Vector3).y + 0.02


## Bulut karesi yere girdiği yerde eriyerek biter (zeminle kesiştiği yerde cetvelle çizilmiş gibi kesiliyordu). Zemin, pos'tan
## aşağı bir ışınla bulunur; d: erime yüksekliği (m). Motorun kendi "proximity fade"i bu çizicide bulutu bütünüyle siliyor.
static var _puf_yer: Shader
## disari: duvarın dışa bakan yönü (parent'a göre). Verilirse bulut duvarın yüzünde de eriyerek biter (surun taşında keskin
## üçgenlerle kesiliyordu).
static func _yere_eri(ag: Mesh, d: float, parent: Node, pos: Vector3, disari := Vector3.ZERO) -> void:
	var m := (ag as QuadMesh).material as StandardMaterial3D if ag is QuadMesh else null
	var p3 := parent as Node3D
	if m == null or p3 == null or not p3.is_inside_tree() or _puf_doku.is_empty():
		return
	var yer := _zemin_alti(p3, pos)
	var dn := Vector3(disari.x, 0, disari.z)
	var duvar := dn.length() > absf(disari.y) * 1.1      # daha çok yukarı bakan isabet (moloz tepesi, yer) duvar değildir
	if is_nan(yer):
		if not duvar:
			return
		yer = -100000.0
	if _puf_yer == null:
		_puf_yer = Shader.new()
		_puf_yer.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 renk : source_color = vec4(1.0);
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ndoku : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float zemin = -100000.0;
uniform float erime = 0.8;
uniform vec4 duvar = vec4(0.0, 0.0, 0.0, -1000.0);      // dışa bakan yön, düzlemin yeri
varying vec3 wp;
void vertex() {
	float a = INSTANCE_CUSTOM.x;
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	w = w * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	w = w * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	wp = (w * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 t = texture(doku, UV) * renk * COLOR;
	ALBEDO = t.rgb;
	NORMAL_MAP = texture(ndoku, UV).rgb;
	ROUGHNESS = 1.0;
	ALPHA = t.a * smoothstep(zemin, zemin + erime, wp.y) * smoothstep(0.0, erime, dot(duvar.xyz, wp) - duvar.w) * smoothstep(0.5, 1.7, length(VERTEX));      // kameraya değen toz ekranı kapatmaz
}
"""
	var s := ShaderMaterial.new()
	s.shader = _puf_yer
	s.set_shader_parameter("renk", m.albedo_color)
	s.set_shader_parameter("doku", _puf_doku[0])
	s.set_shader_parameter("ndoku", _puf_doku[1])
	s.set_shader_parameter("zemin", yer)
	s.set_shader_parameter("erime", d)
	if duvar:
		var dg := (p3.global_transform.basis * dn).normalized()
		s.set_shader_parameter("duvar", Vector4(dg.x, dg.y, dg.z, dg.dot(p3.global_transform * pos)))
	(ag as QuadMesh).material = s


## Gülle surun taşına çarpar: yontulmuş taş parçaları ve harç tozu fışkırır, kireç bulutu yükselir.
static func masonry(parent: Node3D, pos: Vector3, size := 1.0, out := Vector3.BACK) -> void:
	var b := _burst(parent, pos, 26, _kirik(0), _grad([Color("b8ac98"), Color("8a8070"), Color("6a6054")]),
		2.6, Vector2(6.0, 14.0) * size, 55.0, Vector3(0, -14.0, 0), Vector2(0.22, 0.62) * size, out.normalized())
	b.explosiveness = 1.0
	_burst(parent, pos, 40, _kirik(1), _grad([Color("c8bca8"), Color("9a9080")]),
		1.8, Vector2(8.0, 18.0) * size, 80.0, Vector3(0, -12.0, 0), Vector2(0.07, 0.15) * size, out.normalized())
	var puff := puf(1.1 * size, Color(1, 1, 1, 0.85))
	_yere_eri(puff, 1.3 * size, parent, pos + out.normalized() * 0.15, out)
	_burst(parent, pos, 18, puff, _grad([Color("e8e0d0"), Color("c8bca8"), Color(0.75, 0.72, 0.66, 0.0)]),
		4.0, Vector2(1.5, 4.5) * size, 70.0, Vector3(0, 0.8, 0), Vector2(1.2, 3.0), out.normalized())


## Kılıç kılıca: kısa, parlak kıvılcım saçılması (savuşturulan darbe).
static func sparks(parent: Node, pos: Vector3, size := 1.0) -> void:
	if parent == null:
		return
	var s := koz(0.013 * size)
	var p := _burst(parent, pos, 14, s, _grad([Color("fffbe0"), Color("ffd060"), Color(1.0, 0.5, 0.1, 0.0)]),
		0.35, Vector2(2.5, 5.5) * size, 70.0, Vector3(0, -9.0, 0), Vector2(0.6, 1.2))
	# 0.99.141: kıvılcım küçülerek söner (saydam olmayan malzemede alfa işlemez): karede havada asılı disk kalmaz
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = sc


## Suya düşen: köpüklü sıçrama sütunu ve halka hâlinde yayılan damlalar.
static func splash(parent: Node, pos: Vector3, size := 1.0) -> void:
	if parent == null:
		return
	# 0.99.139: damla ve köpük yuvarlak (yeterli dilim), saydam; kameraya 1,5 m'den yakın olan solar. Düşen oyuncunun
	# önünde metre boyunda köşeli beyaz kürelerin ekranı kaplıyordu (17e havuza düşüş karesi)
	var dm := _mat(Color(0.92, 0.96, 1.0, 0.55))
	_yakin_sol(dm)
	# 0.99.140: damla gerçek boyunda (≈1-3 cm): 5-7 cm'lik damlalar 1,6 m'deki kamerada hâlâ yumruk büyüklüğünde köşeli küre
	var drop := _sphere(0.012 * size, dm, 10)
	_burst(parent, pos, 90, drop, _grad([Color("f4f8ff"), Color("c8dcea"), Color(0.8, 0.88, 0.95, 0.0)]),
		1.2, Vector2(3.0, 7.5) * size, 28.0, Vector3(0, -12.0, 0), Vector2(0.7, 1.4))
	var fm := _mat(Color(1, 1, 1, 0.32))
	_yakin_sol(fm)
	var foam := _sphere(0.03 * size, fm, 12)
	_burst(parent, pos + Vector3(0, 0.1, 0), 22, foam, _grad([Color("ffffff"), Color("dfeaf2"), Color(0.85, 0.9, 0.95, 0.0)]),
		1.6, Vector2(0.8, 2.2) * size, 85.0, Vector3(0, -0.5, 0), Vector2(1.0, 1.8))


## Kameraya yakın parçacık solar (piksel saydamlığı: 0,6 m'de görünmez, 2,4 m'de tam).
static func _yakin_sol(m: StandardMaterial3D) -> void:
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.6
	m.distance_fade_max_distance = 2.4


## Mazgaldan atlayan, merdivenden çıkan: kenardan dökülen birkaç küçük taş ve harç tozu (gülle izi değil, hafif).
static func ledge(parent: Node, pos: Vector3, out := Vector3.BACK, size := 1.0) -> void:
	if parent == null:
		return
	_burst(parent, pos, 16, _kirik(2), _grad([Color("c8bca8"), Color("9a9080")]),
		1.6, Vector2(1.5, 4.0) * size, 50.0, Vector3(0, -12.0, 0), Vector2(0.06, 0.11) * size, (out.normalized() + Vector3(0, 0.6, 0)).normalized())
	var puff := puf(0.35 * size, Color(1, 1, 1, 0.8))
	_burst(parent, pos, 8, puff, _grad([Color("e0d6c4"), Color("c0b49e"), Color(0.75, 0.72, 0.66, 0.0)]),
		1.8, Vector2(0.6, 1.8) * size, 70.0, Vector3(0, 0.4, 0), Vector2(0.9, 1.8))


## Yere düşen gülle ya da insan: toz bulutu. parent düz bir Node da olabilir (sahne kökü; konum o zaman dünyada).
static func dust(parent: Node, pos: Vector3, size := 1.0, disari := Vector3.ZERO) -> void:
	var puff := puf(0.5 * size, Color(1, 1, 1, 0.85))
	_yere_eri(puff, 0.5 * size, parent, pos, disari)
	_burst(parent, pos, 14, puff, _grad([Color("c8b090"), Color("a89070"), Color(0.6, 0.55, 0.45, 0.0)]),
		1.6, Vector2(1.5, 4.0) * size, 80.0, Vector3(0, 0.6, 0), Vector2(0.8, 1.8))


## Öksürükten çıkan duman halkası: yavaşça yükselir, büyür, kaybolur.
static func smoke_ring(parent: Node3D, pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.07
	tm.outer_radius = 0.13
	tm.rings = 12
	tm.ring_segments = 6
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.28, 0.26, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	ring.position = pos
	ring.rotation_degrees = Vector3(90, 0, 0)
	parent.add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "position", pos + Vector3(0, 0.9, 0), 2.2)
	tw.tween_property(ring, "scale", Vector3(3, 3, 3), 2.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 2.2)
	tw.chain().tween_callback(ring.queue_free)


## Karakterin yüzüne is lekesi (Person ve Soldier +Z'ye bakar, kafa ≈1,55 m).
## Lekeler kafanın yüzeyine yapışık, yassı ve yarı saydam isli izlerdir (yüzden taşan top değil); kafaya bağlanır,
## kafa döndükçe onunla oynar. hair: saçlar da diken diken olur (patlamadan sonra).
static func soot(person: Node3D, head_y := 1.55, hair := true) -> void:
	var rig = person.get("rig")
	var head: Node3D = rig.head if rig != null and rig.get("head") is Node3D else null
	var hs := Vector3(1.0, 1.06, 0.98)
	var fs = person.get("face_spec")
	if fs is Dictionary and (fs as Dictionary).has("head"):
		hs = fs["head"]
	var rad := hs * 0.2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.08, 0.07, 0.78)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Yanak, alın, burun yanı, çene: yüz ön yarısında birkaç leke (gözleri kapatmaz)
	var spots := [[Vector2(-0.12, -0.04), 0.06], [Vector2(0.06, 0.12), 0.05], [Vector2(0.13, -0.02), 0.045],
		[Vector2(-0.04, 0.14), 0.035], [Vector2(-0.02, -0.14), 0.04]]
	var made: Array[Node3D] = []
	for sp in spots:
		var p2: Vector2 = sp[0]
		var r: float = sp[1]
		var q := 1.0 - pow(p2.x / rad.x, 2) - pow(p2.y / rad.y, 2)
		if q <= 0.05:
			continue
		var loc := Vector3(p2.x, p2.y, rad.z * sqrt(q))
		var n := Vector3(loc.x / (rad.x * rad.x), loc.y / (rad.y * rad.y), loc.z / (rad.z * rad.z)).normalized()
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		sm.material = m
		mi.mesh = sm
		mi.name = "Soot"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var bx := up.cross(n).normalized()
		var by := n.cross(bx)
		mi.transform = Transform3D(Basis(bx * 1.35, by * 0.85, n * 0.14), loc + n * 0.004)
		made.append(mi)
	if hair:
		for i in 5:
			var a := -0.5 + i * 0.25
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.015
			cm.bottom_radius = 0.015
			cm.height = 0.22
			cm.radial_segments = 4
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color("1a1410")
			cm.material = hm
			c.mesh = cm
			c.transform = Transform3D(Basis(Vector3.BACK, a * 0.8), Vector3(sin(a) * 0.1, 0.24 * hs.y / 1.06, cos(a) * 0.02))
			made.append(c)
	var host: Node3D = head
	var off := Vector3.ZERO
	if host == null:
		host = person
		off = Vector3(0, head_y, 0)
	# Kafa şu an dönmüş/eğilmiş olabilir: yerel koordinatla eklenir, kafayla birlikte döner
	for n in made:
		n.position += off
		host.add_child(n)


## Kazandan yükselen buhar: sürekli yayar; çağıran queue_free() ile durdurur.
## sure > 0: bir kerelik buhar (sönen ateş, dökülen su): süre dolunca yeni bulut çıkmaz, havadakiler dağılınca silinir.
## 0: sürekli (kazan, çay, mangal); düğümü çağıran siler.
static func steam(parent: Node3D, pos: Vector3, yumusak := false, sure := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 14
	p.lifetime = 1.8
	p.mesh = puf(0.18, Color(1, 1, 1, 0.55))
	p.direction = Vector3.UP
	p.spread = 18.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.8
	p.color_ramp = _grad([Color(1, 1, 1, 0.6), Color(0.95, 0.95, 0.95, 0.0)])
	if yumusak:      # yangına dökülen suyun buharı: yayılarak büyüyen yumuşak bulut (tek tek duran parlak toplar değil)
		p.mesh = duman(0.42, Color(0.92, 0.92, 0.92, 0.5), true)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.45
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.spread = 35.0
		p.color_ramp = _grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(0.95, 0.95, 0.95, 0.0)])
	parent.add_child(p)
	p.emitting = true
	if sure > 0.0 and p.is_inside_tree():
		var tw := p.create_tween()
		tw.tween_interval(sure)
		tw.tween_callback(p.set_emitting.bind(false))
		tw.tween_interval(p.lifetime + 0.3)
		tw.tween_callback(p.queue_free)
	return p


## Tüten yıkıntı (kalıcı): yavaş yükselen gri duman sütunu ve arada kıvılcım. Gedikler, yanık kalıntılar için.
static func smolder(parent: Node3D, pos: Vector3, size := 1.0, embers := true, yumusak := false) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var sm := CPUParticles3D.new()
	sm.amount = int(18 * size)
	sm.lifetime = 7.0
	sm.preprocess = 7.0
	sm.mesh = puf(0.5 * size, Color(1, 1, 1, 0.5))
	if yumusak:      # aralıksız yumuşak sütun (açık gökte tek tek duran toplar gibi görünmez)
		sm.amount = int(26 * size)
		sm.mesh = duman(0.72 * size, Color(1, 1, 1, 0.62), true)
		sm.angle_min = -180.0
		sm.angle_max = 180.0
		sm.angular_velocity_min = -10.0
		sm.angular_velocity_max = 10.0
	sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sm.emission_sphere_radius = 1.2 * size
	sm.direction = Vector3(0.25, 1, 0)
	sm.spread = 14.0
	sm.initial_velocity_min = 0.5
	sm.initial_velocity_max = 1.1
	sm.gravity = Vector3(0.12, 0.15, 0)
	sm.scale_amount_min = 1.0
	sm.scale_amount_max = 2.6
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.5))
	sc.add_point(Vector2(1.0, 1.6))
	sm.scale_amount_curve = sc
	sm.color_ramp = _grad([Color(0.32, 0.3, 0.28, 0.0), Color(0.36, 0.34, 0.32, 0.45), Color(0.55, 0.53, 0.5, 0.0)])
	root.add_child(sm)
	sm.emitting = true
	if embers:
		var em := CPUParticles3D.new()
		em.amount = int(10 * size)
		em.lifetime = 1.6
		em.preprocess = 2.0
		em.mesh = koz(0.018, Color("ffb050"))
		em.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		em.emission_sphere_radius = 0.9 * size
		em.direction = Vector3.UP
		em.spread = 30.0
		em.initial_velocity_min = 0.8
		em.initial_velocity_max = 2.0
		em.gravity = Vector3(0.2, 0.4, 0)
		em.color_ramp = _grad([Color(1.0, 0.75, 0.3, 1.0), Color(1.0, 0.4, 0.1, 0.0)])
		root.add_child(em)
		em.emitting = true
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3a")
		l.light_energy = 0.9 * size
		l.omni_range = 4.0 * size
		l.position = Vector3(0, 0.3, 0)
		root.add_child(l)
	return root


## Kalıcı ateş (yakılana dek sürer): katmanlı alev dilleri (sarı çekirdek, turuncu, kırmızı uç), sıçrayan közler,
## tavana yayılan is dumanı (smoke_dir yönünde sürüklenir) ve titreyen ışık. size ile büyütülür (tween'le yanar).
## Dönen düğümün "light" meta'sı ışıktır.
static func fire(parent: Node3D, pos: Vector3, size := 1.0, smoke_dir := Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# Alev dilleri: kameraya dönen, titreyen yumuşak alev (Flame; eskiden turuncu koniler)
	var tongue := Flame.particle_mesh("flame", 1.4)
	Flame.add(root, Vector3.ZERO, 0.9 * size, 1.5 * size, 4.0 * size)
	for layer in [[Color("fff2b0"), Color("ffc040"), 0.45, 14], [Color("ffb040"), Color("ff6a1a"), 0.75, 16], [Color("ff5a1a"), Color("a8281a"), 1.05, 12]]:
		var f := CPUParticles3D.new()
		f.amount = int(layer[3])
		f.lifetime = layer[2]
		f.preprocess = 1.0
		f.mesh = tongue
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 0.55 * size
		f.direction = Vector3.UP
		f.spread = 12.0
		f.initial_velocity_min = 1.2 * size
		f.initial_velocity_max = 2.4 * size
		f.gravity = Vector3(0, 1.5, 0)
		f.scale_amount_min = 0.5 * size
		f.scale_amount_max = 1.1 * size
		var sc := Curve.new()
		sc.add_point(Vector2(0.0, 0.6))
		sc.add_point(Vector2(0.3, 1.0))
		sc.add_point(Vector2(1.0, 0.1))
		f.scale_amount_curve = sc
		f.color_ramp = _grad([layer[0], layer[1], Color(layer[1].r, layer[1].g, layer[1].b, 0.0)])
		root.add_child(f)
		f.emitting = true
	# 0.99.141 (Fable 17e c28: ateşten metrelerce uzakta havada asılı düz turuncu diskler): kıvılcımlar küçük, kısa ömürlü,
	# ateşin üstünde kalır ve küçülerek söner (saydam olmayan malzemede rengin alfası işlemez; boy eğrisi sıfıra iner)
	var em := CPUParticles3D.new()
	em.amount = int(24 * size)
	em.lifetime = 1.1
	em.preprocess = 0.8
	em.mesh = koz(0.013, Color("ffc060"))
	em.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	em.emission_sphere_radius = 0.45 * size
	em.direction = Vector3.UP
	em.spread = 28.0
	em.initial_velocity_min = 1.0
	em.initial_velocity_max = 2.4
	em.gravity = Vector3(0, -1.2, 0) + smoke_dir * 0.4
	var esc := Curve.new()
	esc.add_point(Vector2(0.0, 1.0))
	esc.add_point(Vector2(0.6, 0.7))
	esc.add_point(Vector2(1.0, 0.0))
	em.scale_amount_curve = esc
	em.color_ramp = _grad([Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.45, 0.1, 1.0), Color(0.6, 0.2, 0.05, 0.0)])
	root.add_child(em)
	em.emitting = true
	var sm := CPUParticles3D.new()
	# Küçük ateşin dumanı da küçük: topak boyu sabit 1,4 m idi, kazan ateşinden gökte tek başına kara bir leke yükseliyordu
	var ku := clampf(size, 0.3, 1.0)
	sm.amount = int(30 * size) if size >= 1.0 else 26
	sm.lifetime = lerpf(2.2, 5.5, ku)
	sm.preprocess = 2.0
	# 0.99.141: yumuşak kenarlı billboard (buhurdan dumanı gibi); düşük çokyüzlü küreler yakında köşeli gri toplar gibiydi
	var smq := QuadMesh.new()
	smq.size = Vector2(1.4, 1.4) * ku
	# Işık alır: ışıksız açık gri duman gece gökyüzünde parlıyordu; gündüz gökten, gece yalnız ateşin kendi ışığından aydınlanır
	var smm := _soft_mat(Color(1, 1, 1, 1))
	smm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	smm.billboard_keep_scale = true      # doğmamış parçacık görünmez (_soft_mat)
	smq.material = smm
	sm.mesh = smq
	sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sm.emission_sphere_radius = 0.5 * size
	sm.position = Vector3(0, 1.0 * size, 0)
	sm.direction = (Vector3.UP + smoke_dir).normalized()
	sm.spread = 9.0
	sm.initial_velocity_min = 1.1
	sm.initial_velocity_max = 2.1
	sm.gravity = Vector3(0, 0.3, 0) + smoke_dir * 0.8
	sm.angle_min = -180.0
	sm.angle_max = 180.0
	sm.damping_min = 0.3
	sm.damping_max = 0.6
	# Yumuşak billboard ışıksız: koyu rampa simsiyah küme gibi duruyordu (0.99.141 Fable) — açık gri, yarı saydam
	# Açık gri de ateşin ve ayın ışığında beyaz-pembe pamuk gibi parlıyordu: odun isi koyu, ince; yükseldikçe seyrelir
	var ic := 1.0 - ku      # odun ateşinin ince dumanı: küçükte daha açık ve seyrek
	sm.color_ramp = _grad([Color(0.13, 0.115, 0.1, 0.0), Color(0.15, 0.135, 0.125, 0.42).lerp(Color(0.42, 0.40, 0.38, 0.14), ic), Color(0.2, 0.19, 0.18, 0.24).lerp(Color(0.5, 0.48, 0.46, 0.07), ic), Color(0.26, 0.25, 0.245, 0.0)])
	root.add_child(sm)
	sm.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color("ff8a3a")
	l.light_energy = 4.0 * size
	l.omni_range = 9.0 * size
	l.shadow_enabled = false
	l.position = Vector3(0, 0.8 * size, 0)
	root.add_child(l)
	root.set_meta("light", l)
	# Titreyen ışık
	var tw := l.create_tween().set_loops()
	for k in 6:
		tw.tween_property(l, "light_energy", (3.0 + randf() * 2.2) * size, 0.07 + randf() * 0.08)
	return root


## Patlamış leblebi yağmuru: bej taneler havaya fırlar, yere döküler.
static func popcorn(parent: Node3D, pos: Vector3) -> void:
	sheet(parent, pos + Vector3(0, 0.4, 0), "leblebi_burst", 4, 4, 1.8, 0.9)
	var m := _sphere(0.07, _mat(Color.WHITE))
	_burst(parent, pos, 90, m, _grad([Color("f0e2b8"), Color("d8c090"), Color("c8a868")]),
		3.0, Vector2(4.0, 10.0), 60.0, Vector3(0, -9.8, 0), Vector2(0.8, 1.4))


## Kimi'nin çizgi film sprite sheet'i (assets/art/vfx/): kameraya bakan tek kare dizisi, bir kez oynar ya da döner.
## Dosya yoksa sessizce hiçbir şey yapmaz (parçacık efektleri zaten görünür).
static func sheet(parent: Node3D, pos: Vector3, file: String, cols: int, rows: int, height: float, seconds: float,
		loops := 1) -> Sprite3D:
	var path := "res://assets/art/vfx/" + file + ".png"
	if not GModel.dosya_var(path):
		return null
	var s := Sprite3D.new()
	s.texture = load(path)
	s.hframes = cols
	s.vframes = rows
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.pixel_size = height / float(s.texture.get_height() / rows)
	s.render_priority = 1
	parent.add_child(s)
	s.position = pos      # öteki etkiler gibi ebeveynin yerelinde (dünya konumu yazılınca saray 3 km öteye düşüyordu)
	if file.begins_with("patlama"):      # ASCI 44: ateş topu düzlemi surun içine girip kesiliyordu: kameraya doğru bir adım
		var kam := s.get_viewport().get_camera_3d() if s.is_inside_tree() else null
		if kam and kam.global_position.distance_to(s.global_position) > height * 0.8:
			s.global_position += s.global_position.direction_to(kam.global_position) * height * 0.3
		var yer := _zemin_alti(parent, pos)
		if not is_nan(yer):
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/level/alev_levha.gdshader")
			m.render_priority = 1
			m.set_shader_parameter("doku", s.texture)
			m.set_shader_parameter("zemin", yer)
			m.set_shader_parameter("erime", height * 0.14)
			s.material_override = m
	var frames := cols * rows
	var tw := s.create_tween().set_loops(loops)
	tw.tween_property(s, "frame", frames - 1, seconds).from(0)
	s.get_tree().create_timer(seconds * loops + 0.05, false).timeout.connect(s.queue_free)
	return s


## Başın üstünde dönen sersemlik yıldızları (inişten sonra).
static func stars(parent: Node3D, pos: Vector3) -> void:
	sheet(parent, pos, "dizzy_stars", 4, 2, 0.9, 0.6, 4)


## Donan kare için patlama heykeli (Bölüm 0 ve fragmanın soğuk açılışı): parçacıklar donduğunda henüz küçük ve
## dağınık oluyordu. Bu, tepe anını elle kurar: katmanlı ateş topu (beyaz çekirdek → sarı → turuncu → kızıl),
## üstünde is taçlı mantar, yerde toz halkası ve şok dalgası, ışınlar boyunca havada asılı taş/tahta parçaları ve
## kıvılcım çizgileri, yerde kararmış iz. `grow` süresinde küçükten tam boya açılır (donmadan hemen önce).
static func frozen_blast(parent: Node3D, pos: Vector3, size := 1.0, grow := 0.14, face := Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var solid := func(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		return m
	var s := size
	# ASCI 44: ateş topu düz turuncu balon kürelerdi. Artık kameraya dönük, tek kare pişirilmiş alev katmanları
	# (donuk_ates.png; her biri başka açıda ve aynalı), arkada yumuşak ışıma, üstte ve kenarda is, yerde toz.
	var bak := face if face.length() > 0.1 else Vector3.BACK
	var yon := Basis.looking_at(-bak, Vector3.UP)
	var levha := func(mat: Material, p: Vector3, boy: Vector2, don: float, sira: int, one := 0.0) -> void:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = boy * s
		mi.mesh = qm
		var m2 := mat.duplicate() as StandardMaterial3D
		m2.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		m2.cull_mode = BaseMaterial3D.CULL_DISABLED
		m2.render_priority = sira
		mi.material_override = m2
		mi.transform = Transform3D(yon * Basis(Vector3.BACK, don), p * s + bak * one * s)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var ates := StandardMaterial3D.new()
	ates.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ates.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ates.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ates.albedo_texture = load("res://assets/art/vfx/donuk_ates.png")
	levha.call(_soft_mat(Color(1.0, 0.46, 0.12, 0.55), true), Vector3(0, 2.4, 0), Vector2(15, 13), 0.0, -4, -0.6)
	var is_m := puf(1.0, Color(1, 1, 1, 0.94)).surface_get_material(0) as StandardMaterial3D
	for k in 26:      # is tacı: alevin arkasında ve üstünde kabaran kara duman
		var a := lerpf(-0.35, PI + 0.35, k / 25.0) + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(2.2, 3.7)
		var m3 := is_m.duplicate() as StandardMaterial3D
		m3.albedo_color = Color("2a2420").lerp(Color("5c5048"), rng.randf())
		m3.albedo_color.a = 0.92
		levha.call(m3, yon * Vector3(cos(a) * r * 1.05, 2.5 + sin(a) * r * 1.05, 0), Vector2.ONE * rng.randf_range(2.3, 3.6), rng.randf() * TAU, -3, rng.randf_range(-0.5, -0.1))
	for k: Array in [[Vector2(0.0, 2.7), 7.6, 0.0, 1.0], [Vector2(-1.5, 1.7), 5.0, 1.9, -1.0], [Vector2(1.7, 2.0), 4.8, 3.6, 1.0], [Vector2(0.2, 3.9), 4.4, 5.1, -1.0], [Vector2(0.1, 1.6), 4.6, 2.7, 1.0]]:
		var pk: Vector2 = k[0]
		var km := ates.duplicate() as StandardMaterial3D
		km.uv1_scale = Vector3(k[3], 1, 1)
		levha.call(km, yon * Vector3(pk.x, pk.y, 0), Vector2.ONE * float(k[1]), k[2], -2, 0.15 + 0.2 * absf(pk.x))
	levha.call(_soft_mat(Color(1.0, 0.86, 0.55, 0.75), true), Vector3(0, 2.3, 0), Vector2(5.5, 5.0), 0.0, -1, 0.8)
	for k in 22:      # yerde toz eteği: halka halinde yayılan yumuşak bulut, alevden kızarmış
		var a := k * TAU / 22.0 + rng.randf() * 0.2
		var rr := rng.randf_range(2.4, 4.2)
		var m4 := is_m.duplicate() as StandardMaterial3D
		m4.albedo_color = Color("7c6248").lerp(Color("b08a62"), rng.randf())
		m4.albedo_color.a = 0.85
		levha.call(m4, Vector3(cos(a) * rr, 0.55, sin(a) * rr), Vector2(rng.randf_range(2.0, 3.2), rng.randf_range(1.3, 1.9)), rng.randf_range(-0.3, 0.3), -1, 0.0)
	# Kararmış yer: kenarı yumuşak is lekesi (sert kenarlı disk ve kâğıt gibi duran halka kalktı)
	var iz := _soft_mat(Color(0.05, 0.035, 0.025, 0.9))
	iz.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	iz.render_priority = -5
	var izq := MeshInstance3D.new()
	var izm := QuadMesh.new()
	izm.size = Vector2.ONE * 8.5 * s
	izm.orientation = PlaneMesh.FACE_Y
	izm.material = iz
	izq.mesh = izm
	izq.position = Vector3(0, 0.05, 0)
	izq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(izq)
	# Havada asılı parçalar ve arkalarında hareket izi; kıvılcım çizgileri
	var stone: StandardMaterial3D = solid.call(Color("7a6a58"))
	var wood: StandardMaterial3D = solid.call(Color("6a4a2c"))
	var parca := func(sz: Vector3, p: Vector3, dir: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = preload("res://scripts/level/moloz.gd").kiriklar()[root.get_child_count() % 3]      # ASCI 44: kutu değil kırık parça
		mi.material_override = mat
		root.add_child(mi)
		var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		mi.transform = Transform3D(Basis.looking_at(dir, up) * Basis.from_scale(sz), p)
	# hareket izi ve kıvılcım: uçları sönen, incelen çizgi (köşe renkli iki üçgen şerit, kameraya dönük)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cizgi := func(p: Vector3, dir: Vector3, boy: float, en: float, bas: Color, kuy: Color) -> void:
		var yan := dir.cross(bak).normalized() * en * 0.5
		if yan.length() < 0.0001:
			return
		var bs := p + dir * boy * 0.18
		var ku := p - dir * boy * 0.82
		for u: Array in [[bs, bas, p + yan, bas, p - yan, bas], [p + yan, bas, ku, kuy, p - yan, bas]]:
			for i in 3:
				st.set_color(u[i * 2 + 1])
				st.add_vertex(u[i * 2])
	for k in 34:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.15, 1.1), rng.randf_range(-1, 1)).normalized()
		var dist := rng.randf_range(2.4, 5.8) * s
		var p := Vector3(0, 0.8 * s, 0) + dir * dist
		var sz := Vector3(rng.randf_range(0.10, 0.30), rng.randf_range(0.08, 0.20), rng.randf_range(0.12, 0.36)) * s
		var mi_dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		parca.call(sz, p, mi_dir, wood if k % 3 == 0 else stone)
		cizgi.call(p, dir, rng.randf_range(0.9, 1.9) * s, sz.x * 0.8, Color(0.42, 0.33, 0.26, 0.42), Color(0.42, 0.33, 0.26, 0.0))
	for k in 90:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 1.2), rng.randf_range(-1, 1)).normalized()
		var dist := rng.randf_range(1.8, 7.5) * s
		var sicak := rng.randf()
		var bas := Color(1.0, 0.93, 0.70).lerp(Color(1.0, 0.55, 0.16), sicak)
		cizgi.call(Vector3(0, 1.2 * s, 0) + dir * dist, dir, rng.randf_range(0.25, 1.3) * s, rng.randf_range(0.018, 0.045) * s, bas, Color(1.0, 0.35, 0.05, 0.0))
	var cz := MeshInstance3D.new()
	cz.mesh = st.commit()
	var czm := StandardMaterial3D.new()
	czm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	czm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	czm.vertex_color_use_as_albedo = true
	czm.cull_mode = BaseMaterial3D.CULL_DISABLED
	czm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	czm.render_priority = 1
	cz.material_override = czm
	cz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cz)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.6 * s, 0)
	light.light_color = Color("ffa850")
	light.light_energy = 6.0
	light.omni_range = 18.0 * s
	root.add_child(light)
	if grow > 0.0:
		root.scale = Vector3.ONE * 0.35
		root.create_tween().tween_property(root, "scale", Vector3.ONE, grow).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	return root


## Şahi topunun ateşi (gece): namludan kör edici sarı-turuncu parlama, ufku ve surları/yüzleri aydınlatan güçlü
## ışık (light_at: ikinci ışık, sura yakın), ardından ovayı kaplayan, yere yayılan yoğun kara-gri barut bulutu ve
## yükselen duman sütunu. Duman küreleri pürüzsüz (köşeli değil) ve yavaş dağılır.
static func gun_blast(parent: Node3D, pos: Vector3, size := 1.0, light_at := Vector3.INF, day := false) -> void:
	var s := size
	# Namlu parlaması: beyaz-sarı çekirdek, turuncu hale; bir an büyür ve söner
	# ASCI 44: parlama kenarı keskin iki küreydi (cam top gibi, sönerken gri diske dönüyordu): yumuşak, katmanlı ışık lekesi
	for k: Array in [[2.6, Color(1.0, 0.95, 0.78), 1.7, 0.3], [5.2, Color(1.0, 0.56, 0.16, 0.8), 1.9, 0.26], [1.3, Color(1, 1, 1), 1.5, 0.2]]:
		var gm := _soft_mat(k[1], true)
		gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		gm.billboard_keep_scale = true
		var gq := QuadMesh.new()
		gq.size = Vector2.ONE * float(k[0]) * 1.5 * s
		gq.material = gm
		var gi := MeshInstance3D.new()
		gi.mesh = gq
		gi.position = pos + Vector3(0, 0.2 * s, 0)
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(gi)
		var tw := gi.create_tween().set_parallel(true)
		tw.tween_property(gi, "scale", Vector3.ONE * float(k[2]), 0.12)
		tw.tween_property(gm, "albedo_color:a", 0.0, float(k[3])).set_delay(0.07)
		tw.chain().tween_callback(gi.queue_free)
	for lp: Vector3 in [pos + Vector3(0, 3.0 * s, 0), light_at]:
		if lp == Vector3.INF:
			continue
		var l := OmniLight3D.new()
		l.position = lp
		l.light_color = Color("ffc070")
		l.light_energy = 22.0
		l.omni_range = 90.0 * s
		l.omni_attenuation = 0.6
		parent.add_child(l)
		var lt := l.create_tween()
		lt.tween_property(l, "light_energy", 0.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		lt.tween_callback(l.queue_free)
	# Yere yayılan kara barut bulutu (ovayı kaplar) ve yükselen sütun
	# Işıktan etkilenmeyen koyu duman: gece gökyüzüne karşı kara bir bulut (ışıkta beyazlaşmasın)
	var smoke := puf((1.9 if day else 2.6) * s, Color(1, 1, 1, 0.92), false)
	# Gündüz kara barut dumanı kirli beyaz-gri (güneşte koyu kahverengi küreler gibi duruyordu); gece kara bulut
	var low_g := _grad([Color("f2ede2"), Color("cfc8bc"), Color("aaa49a"), Color(0.62, 0.6, 0.56, 0.0)]) if day else \
		_grad([Color("5a4030"), Color("1e1c1a"), Color("2a2826"), Color(0.2, 0.19, 0.18, 0.0)])
	var col_g := _grad([Color("e8e2d6"), Color("b8b2a8"), Color(0.6, 0.58, 0.55, 0.0)]) if day else \
		_grad([Color("6a4a30"), Color("24211e"), Color(0.22, 0.21, 0.2, 0.0)])
	var low := _burst(parent, pos + Vector3(0, 1.0 * s, 0), 28 if day else 36, smoke, low_g,
		9.0, Vector2(3.0, 7.0) * s, 80.0, Vector3(0, 0.25, 0), Vector2(1.0, 2.2), Vector3(0, 0.15, -1).normalized())
	low.explosiveness = 0.75
	low.damping_min = 2.5
	low.damping_max = 4.0
	var col := _burst(parent, pos + Vector3(0, 3.0 * s, 0), 16 if day else 22, smoke, col_g,
		7.0 if day else 10.0, Vector2(2.0, 5.0) * s, 25.0, Vector3(0, 0.6, 0), Vector2(1.2, 2.6))
	col.explosiveness = 0.5
	for bulut: CPUParticles3D in [low, col]:      # görüşü örten bulut kendini tanıtır (tespit_cam.gd dağılmasını bekler)
		bulut.add_to_group("duman_bulutu")
		bulut.set_meta("dogum", Time.get_ticks_msec())
		bulut.set_meta("yaricap", 4.5 * s)
	# Kıvılcımlar
	var spark := koz(0.055 * s)
	_burst(parent, pos, 40, spark, _grad([Color("fff4c0"), Color("ffb040"), Color(1, 0.4, 0.1, 0.0)]),
		1.2, Vector2(12.0, 26.0) * s, 35.0, Vector3(0, -6.0, 0), Vector2(0.8, 1.4), Vector3(0, 0.2, -1).normalized())


# ---------------------------------------------------------------- su, ıslaklık, sualtı, hava (Bölüm 2 tur 2; ortak)

static var _ring_mesh: ArrayMesh
static var _ring_n := 0
static var _drop_mesh: SphereMesh
static var _sway_mat: ShaderMaterial
static var _shaft_mat: ShaderMaterial
static var _foot_mesh: ArrayMesh
static var _dot_tex: GradientTexture2D
static var _bubble_tex: GradientTexture2D
static var _bubble_mat: StandardMaterial3D


## Yumuşak yuvarlak leke dokusu (merkezde dolu, kenara doğru saydamlaşan): zerre, toz, duman, kabarcık billboard'ları.
## Kare billboard'lar artık havada kutucuk gibi görünmez.
static func _soft_dot() -> GradientTexture2D:
	if _dot_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_dot_tex = GradientTexture2D.new()
		_dot_tex.gradient = g
		_dot_tex.fill = GradientTexture2D.FILL_RADIAL
		_dot_tex.fill_from = Vector2(0.5, 0.5)
		_dot_tex.fill_to = Vector2(1.0, 0.5)
		_dot_tex.width = 32
		_dot_tex.height = 32
	return _dot_tex


## Billboard parçacık malzemesi: yumuşak yuvarlak doku, köşe (parçacık) rengi, saydam, gölgesiz.
## Doğmamış parçacığın boyu sıfır, rengi motorda opak siyahtır; bu malzeme boyu okumazsa yayıcının üstünde tam boy kara daire
## çizilir (yeni yanan ateşte 3,5 sn). Parçacığı birden doğmayan yayıcı billboard_keep_scale açar; o zaman scale_amount işler.
static func _soft_mat(color: Color, additive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = _soft_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Sualtı kabarcığı: kenarı parlak, içi saydam yuvarlak halka (billboard); kabarcık sütunu ve dalış.
static func _bubble() -> StandardMaterial3D:
	if _bubble_mat == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 0.92, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		_bubble_tex = GradientTexture2D.new()
		_bubble_tex.gradient = g
		_bubble_tex.fill = GradientTexture2D.FILL_RADIAL
		_bubble_tex.fill_from = Vector2(0.5, 0.5)
		_bubble_tex.fill_to = Vector2(1.0, 0.5)
		_bubble_tex.width = 32
		_bubble_tex.height = 32
		_bubble_mat = StandardMaterial3D.new()
		_bubble_mat.albedo_color = Color(0.88, 0.98, 1.0, 0.75)
		_bubble_mat.albedo_texture = _bubble_tex
		_bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_bubble_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bubble_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_bubble_mat.billboard_keep_scale = true      # doğmamış parçacık görünmez (_soft_mat)
		_bubble_mat.vertex_color_use_as_albedo = true
		_bubble_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _bubble_mat


## Yükselen kabarcıklar (dalış, sudan çıkan nefes): küçük, yuvarlak, yarı saydam; yüzeye varmadan
## söner. Tek seferlik (seconds boyunca yayar, sonra kendini siler). Örnek: Vfx.bubbles(self, ağız, 1.2, 1.5)
static func bubbles(parent: Node3D, pos: Vector3, seconds := 1.2, rise := 1.5, amount := 22) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	q.material = _bubble()
	p.mesh = q
	p.amount = amount
	p.lifetime = clampf(rise / 0.9, 0.6, 4.0)
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, 0.5, 0)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.color_ramp = _grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	p.set_meta("transient", true)
	p.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var tree := parent.get_tree()
	tree.create_timer(seconds, false).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false)
	tree.create_timer(seconds + p.lifetime + 0.2, false).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())
	return p


## Küçük, yumuşak, hızla dağılan toz (yuvarlanan kütük, düşen yük, sıçrayan asker): yere yakın, birkaç avuç. Eski
## dust() tuğla kadar iri bej küreler bırakıyordu. size 1: ~30 cm'lik pufçuklar, 0,7 sn'de söner.
static func dust_puff(parent: Node, pos: Vector3, size := 1.0, color := Color(0.78, 0.68, 0.52, 0.5)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3) * size
	q.material = _soft_mat(color)
	q.material.billboard_keep_scale = true      # doğmamış parçacık görünmez (_soft_mat)
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = 10
	p.one_shot = true
	p.explosiveness = 0.85
	p.lifetime = 0.75
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25 * size
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 0.4 * size
	p.initial_velocity_max = 1.3 * size
	p.damping_min = 2.0
	p.damping_max = 3.5
	p.gravity = Vector3(0, 0.25, 0)
	p.color_ramp = _grad([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	p.set_meta("transient", true)
	p.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(1.3, false).timeout.connect(p.queue_free)


## Sürekli toz izi (sürüklenen kızak, kayan gemi, koşan sürü): who'ya bağlı kutudan (yerel extents) küçük, yumuşak toz
## pufçukları kalkar, dünyada kalıp hızla dağılır. emitting ile açılıp kapanır (yalnız hareket ederken açın).
## Örnek: var t := Vfx.dust_trail(gemi, Vector3(0, 0.2, -9), Vector3(3, 0.1, 1)); t.emitting = hız > 0.8
static func dust_trail(who: Node3D, pos: Vector3, extents: Vector3, color := Color(0.8, 0.7, 0.55, 0.42)) -> CPUParticles3D:
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	q.material = _soft_mat(color)
	q.material.billboard_keep_scale = true      # doğmamış parçacık görünmez (_soft_mat)
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = 26
	p.lifetime = 0.9
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.gravity = Vector3(0, 0.3, 0)
	p.color_ramp = _grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
	p.position = pos
	p.emitting = false
	p.set_meta("transient", true)
	who.add_child(p)
	return p


## Sürekli ince duman (ocak, kor, mangal): dipte küçük, yükseldikçe genişleyen, rüzgârla eğilen ve kaybolan tek sütun
## (yumuşak yuvarlak billboard'lar). Eski smolder'ın havada asılı duran iri gri topları yerine. Döndürür: parçacık düğümü.
## Örnek: Vfx.smoke_wisp(self, ateş + Vector3(0, 0.3, 0), 2.5)
static func smoke_wisp(parent: Node3D, pos: Vector3, height := 2.5, drift := Vector3(0.25, 0, 0.1)) -> CPUParticles3D:
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 0.32)
	q.material = _soft_mat(Color(0.82, 0.8, 0.78, 0.5))
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = 18
	p.lifetime = clampf(height / 0.75, 1.5, 6.0)
	p.preprocess = p.lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.06
	p.direction = Vector3.UP
	p.spread = 6.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 0.85
	p.gravity = drift
	p.damping_min = 0.05
	p.damping_max = 0.15
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.35))
	sc.add_point(Vector2(1.0, 3.2))
	p.scale_amount_curve = sc
	p.color_ramp = _grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
	p.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	return p


## Suyun yüzünde genişleyip sönen ince köpük halkası: yüzücünün kulacı, kayığın izi, suya giren pala, ok, yüzen kütük.
## water_y: suyun yüksekliği (dünya). Aynı anda en çok 60 halka (fazlası atlanır). parent: sahne kökü ya da bölüm.
## Örnek: Vfx.water_ring(self, el.global_position, su_y, 0.1, 0.8, 0.9, 0.55). Bölüm 2, 17, 19O (kürek), Haliç sahneleri.
static func water_ring(parent: Node, pos: Vector3, water_y: float, r0 := 0.4, r1 := 2.0, life := 1.4, alpha := 0.5) -> void:
	if parent == null or not parent.is_inside_tree() or _ring_n > 60:
		return
	if _ring_mesh == null:
		_ring_mesh = _soft_ring_mesh()
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	var m := StandardMaterial3D.new()
	# Işıksız malzeme: gece bembeyaz parlıyordu; köpük gecenin ışığına iner
	m.albedo_color = Color(Color(0.27, 0.35, 0.52).lerp(Color(0.95, 0.98, 1.0), Flame._day), alpha)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring.material_override = m
	ring.rotation.y = pos.x * 7.3 + pos.z * 3.1
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = Vector3(pos.x, water_y + 0.06, pos.z)
	ring.scale = Vector3(r0, 0.08, r0)
	_ring_n += 1
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(r1, 0.08, r1), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		_ring_n -= 1
		ring.queue_free())


## Yumuşak köpük halkası ağı (tur 4): düz halka, iki kenarı köşe rengiyle saydamlaşır, ortası dolu. Eskiden üç kenarlı simit
## kesiti (TorusMesh) sivri beyaz üçgenler gibi görünüyordu.
static func _soft_ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii := [0.7, 0.86, 1.0]
	var alphas := [0.0, 1.0, 0.0]
	var n := 56
	# Köpük yer yer kopuk, kenarı kıvrımlı (pergelle çizilmiş gibi kusursuz halkaydı)
	var kop := func(a: float) -> float: return clampf(0.62 + 0.34 * sin(a * 3.0 + 0.6) + 0.3 * sin(a * 7.0 + 2.1) + 0.2 * sin(a * 13.0), 0.08, 1.0)
	var kiv := func(a: float) -> float: return 1.0 + 0.022 * sin(a * 5.0 + 1.0) + 0.016 * sin(a * 11.0)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for r in 2:
			var pts: Array = []
			for q: Array in [[r, a0], [r + 1, a0], [r, a1], [r, a1], [r + 1, a0], [r + 1, a1]]:
				var rr: float = radii[q[0]] * float(kiv.call(q[1]))
				pts.append([Vector3(cos(q[1]) * rr, 0.0, sin(q[1]) * rr), float(alphas[q[0]]) * float(kop.call(q[1]))])
			for p: Array in pts:
				st.set_color(Color(1, 1, 1, p[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(p[0])
	return st.commit()


## Su damlaları: küçük (yarıçap r), yarı saydam, yer çekimiyle düşer; su yüzeyinin hemen üstünden sıçrar.
## Suya giren el ya da pala, ok. Örnek: Vfx.water_drops(self, pala_ucu, su_y, 7). Kameranın önüne konmaz.
static func water_drops(parent: Node, pos: Vector3, water_y: float, n := 8, up := 2.2, r := 0.022) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := _drop_particles(parent, n, r)
	p.global_position = Vector3(pos.x, water_y + 0.04, pos.z)
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.75
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, -9.8, 0)
	p.initial_velocity_min = up * 0.5
	p.initial_velocity_max = up
	p.emitting = true
	p.get_tree().create_timer(1.3, false).timeout.connect(p.queue_free)


## Sudan çıkanın üstünden damlayan su (giysiden; head verilirse saçtan da, gözün ÖNÜNE değil yanlarına): küçük, yarı
## saydam, yer çekimiyle düşen damlalar, seconds sn. who: oyuncu ya da karakter (gövdesine bağlanır).
static func drip(who: Node3D, seconds := 6.0, head: Node3D = null) -> void:
	if who == null or not who.is_inside_tree():
		return
	var parts: Array = []
	var body := _drop_particles(who, 14, 0.012)
	body.position = Vector3(0, 0.8, 0.02)
	body.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	body.emission_box_extents = Vector3(0.24, 0.3, 0.08)
	body.direction = Vector3.DOWN
	body.spread = 5.0
	body.gravity = Vector3(0, -9.8, 0)
	body.initial_velocity_max = 0.2
	body.lifetime = 0.5
	body.emitting = true
	parts.append(body)
	if head:
		for sx: float in [-0.24, 0.24]:
			var hair := _drop_particles(head, 2, 0.006)
			hair.set_meta("transient", true)      # kameradaki geçici efekt: elde kalan eşya sayılmaz (HELDAUDIT)
			hair.position = Vector3(sx, 0.02, 0.06)     # kulakların yanında: görüşün dışında, kamera önünde değil
			hair.direction = Vector3.DOWN
			hair.spread = 3.0
			hair.gravity = Vector3(0, -7.0, 0)
			hair.initial_velocity_max = 0.05
			hair.lifetime = 0.6
			hair.emitting = true
			parts.append(hair)
	who.get_tree().create_timer(seconds, false).timeout.connect(func():
		# Türsüz döngü: bölüm değişince damlalar sahneyle silinmiş olabilir; türlü değişkene silinmiş nesne atanamaz
		for p in parts:
			if is_instance_valid(p):
				(p as CPUParticles3D).emitting = false)
	who.get_tree().create_timer(seconds + 1.2, false).timeout.connect(func():
		for p in parts:
			if is_instance_valid(p):
				(p as Node).queue_free())


static func _drop_particles(parent: Node, n: int, r: float) -> CPUParticles3D:
	if _drop_mesh == null:
		_drop_mesh = SphereMesh.new()
		_drop_mesh.radius = 1.0
		_drop_mesh.height = 2.6       # damla biçimi: dikine uzun
		_drop_mesh.radial_segments = 8
		_drop_mesh.rings = 4
		var m := StandardMaterial3D.new()
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # göze değen damla köşeli beyaz bir lekeydi: 20 cm'de solar
		m.distance_fade_min_distance = 0.2
		m.distance_fade_max_distance = 0.7
		m.albedo_color = Color(0.85, 0.93, 1.0, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_drop_mesh.material = m
	var p := CPUParticles3D.new()
	p.mesh = _drop_mesh
	p.amount = maxi(1, n)
	p.scale_amount_min = r * 0.7
	p.scale_amount_max = r * 1.2
	p.local_coords = false
	parent.add_child(p)
	return p


const ISLAK_KOYU := 0.66      # ıslak yerin koyuluğu

## Islak iz: ayak biçimli koyu, yarı saydam leke (yaw yönünde, sol/sağ ayak aynası), seconds içinde kurur. Sudan
## çıkanın izleri, dökülen su. Zemin eğimine yatmaz: kumsal, güverte, taş gibi düz yerlere. size 1: 27 cm'lik taban.
## Örnek: Vfx.wet_mark(self, nokta, yon, sol_mu, 40.0).
static func wet_mark(parent: Node, pos: Vector3, yaw: float, left := false, seconds := 30.0, size := 1.0, puddle := false,
		normal := Vector3.UP) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _footprint_mesh() if not puddle else _puddle_mesh()
	var m := StandardMaterial3D.new()
	# Islak yer hiçbir ışıkta açılmaz: ışıksız siyah + saydamlık (ışıklı malzeme gece ay ışığında süt gibi açık mavi
	# lekeydi). Kenarı köşe rengiyle (saydam) yumuşak
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0, 0, 0, ISLAK_KOYU)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + normal.normalized() * 0.02
	# Eğime oturur (normal): yamaçta iz havada ya da gömülü kalmaz
	var b := Basis(Vector3.UP, yaw)
	var n := normal.normalized()
	var ax := Vector3.UP.cross(n)
	if ax.length() > 0.001:
		b = Basis(ax.normalized(), Vector3.UP.angle_to(n)) * b
	mi.global_transform.basis = b * Basis.from_scale(Vector3(-size if left else size, 1.0, size))
	var tw := mi.create_tween()
	tw.tween_interval(seconds * 0.55)
	tw.tween_property(m, "albedo_color:a", 0.0, seconds * 0.45)
	tw.tween_callback(mi.queue_free)


## Çıplak ayak izi ağı (+Z ileri, sağ ayak; sol için x aynalanır): topuk, dış kenarı dolu içi oyuk taban kemeri, ön
## taban ve beş parmak ucu (başparmak iri, içte). Köşe rengi: içi dolu (a=1), kenarı saydam (a=0): kenar yumuşak.
## Boy ~26 cm. Tur 3: eskiden iki yuvarlak nokta, ayak gibi okunmuyordu.
static func _footprint_mesh() -> ArrayMesh:
	if _foot_mesh:
		return _foot_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sole: Array[Vector2] = [Vector2(0.0, -0.125), Vector2(0.028, -0.117), Vector2(0.041, -0.092), Vector2(0.039, -0.055),
		Vector2(0.036, -0.018), Vector2(0.044, 0.018), Vector2(0.05, 0.05), Vector2(0.041, 0.075), Vector2(0.016, 0.088),
		Vector2(-0.018, 0.09), Vector2(-0.044, 0.077), Vector2(-0.052, 0.047), Vector2(-0.04, 0.014), Vector2(-0.021, -0.022),
		Vector2(-0.019, -0.055), Vector2(-0.03, -0.09), Vector2(-0.024, -0.116)]
	_soft_poly(st, Vector2(0.006, -0.01), sole, 0.78)
	for toe: Array in [[Vector2(-0.031, 0.113), 0.018], [Vector2(-0.006, 0.12), 0.012], [Vector2(0.013, 0.116), 0.011],
			[Vector2(0.03, 0.106), 0.0095], [Vector2(0.043, 0.091), 0.0085]]:
		var ring: Array[Vector2] = []
		for i in 8:
			var a := TAU * i / 8.0
			ring.append(toe[0] + Vector2(cos(a), sin(a) * 1.2) * float(toe[1]))
		_soft_poly(st, toe[0], ring, 0.55)
	_foot_mesh = st.commit()
	return _foot_mesh


## Yumuşak kenarlı yassı çokgen (y = 0, yukarı bakar): merkezden yelpaze; iç halka (pay inner) dolu, dış halka saydam.
## Ayak izi, ıslak leke, çamur ve yağ yaması (Nature) bununla kurulur: kenarı zemine geçişli, düz levha gibi durmaz.
static func _soft_poly(st: SurfaceTool, c: Vector2, ring: Array[Vector2], inner := 0.75, y := 0.0, mid_y := 0.0) -> void:
	var n := ring.size()
	var cv := Vector3(c.x, mid_y, c.y)
	var on := Color(1, 1, 1, 1)
	var off := Color(1, 1, 1, 0)
	for i in n:
		var p0: Vector2 = ring[i]
		var p1: Vector2 = ring[(i + 1) % n]
		var i0 := Vector3(c.x + (p0.x - c.x) * inner, y, c.y + (p0.y - c.y) * inner)
		var i1 := Vector3(c.x + (p1.x - c.x) * inner, y, c.y + (p1.y - c.y) * inner)
		var o0 := Vector3(p0.x, y, p0.y)
		var o1 := Vector3(p1.x, y, p1.y)
		for v: Array in [[cv, on], [i1, on], [i0, on], [i0, on], [i1, on], [o1, off], [i0, on], [o1, off], [o0, off]]:
			st.set_color(v[1])
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])


static var _puddle: ArrayMesh
static func _puddle_mesh() -> ArrayMesh:
	if _puddle:
		return _puddle
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for i in 44:      # birkaç dalganın toplamı: köşesiz, yayvan kenar (13 köşeli leke uzaktan çokgen görünüyordu)
		var a := TAU * i / 44.0
		var rr := 0.43 + 0.035 * sin(a * 2.0 + 0.7) + 0.025 * sin(a * 3.0 + 2.1) + 0.012 * sin(a * 7.0)
		pts.append(Vector2(cos(a) * rr, sin(a) * rr * 0.8))
	_soft_poly(st, Vector2.ZERO, pts, 0.72)
	_puddle = st.commit()
	return _puddle


## Sualtında sürekli yükselen kabarcık sütunu (dipteki çatlaktan, batıktan, dalgıçtan): height kadar yükselip söner.
## Sahne bitene dek kalır (döndürülen düğüm silinince biter). Tek çizim. Örnek: Vfx.bubble_column(self, dip, 4.0).
static func bubble_column(parent: Node3D, pos: Vector3, height := 4.0, amount := 14) -> CPUParticles3D:
	# Yuvarlak, kenarı parlak, içi saydam kabarcık (billboard; eskiden düz beyaz çokgen küreler)
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	q.material = _bubble()
	p.mesh = q
	p.amount = amount
	p.local_coords = true
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.0
	p.lifetime = height / 1.1
	p.color_ramp = _grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
	parent.add_child(p)
	p.emitting = true
	return p


## Sualtı ışık huzmeleri: yüzeyden aşağı inen, eğik, uca doğru solan yarı saydam koniler; tek çoklu ağ (tek çizim),
## yavaşça kıpırdar. center: alanın ortası (dünya), size: alan, top_y: su yüzeyi. Yalnız sualtındayken görünür yapın.
## Örnek: var h := Vfx.light_shafts(self, merkez, Vector2(60, 60), 30, su_y, 6.0, 7); h.visible = sualti
static func light_shafts(parent: Node3D, center: Vector3, size: Vector2, count: int, top_y: float, length := 6.0, seed := 7,
		tilt := Vector3(12, 0, 8)) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 7
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var xs: Array = []
	for i in count:
		var p := center + Vector3(rng.randf_range(-size.x, size.x) * 0.5, 0, rng.randf_range(-size.y, size.y) * 0.5)
		var w := rng.randf_range(0.5, 1.3)
		var b := Basis.from_euler(tilt * (PI / 180.0)) * Basis.from_scale(Vector3(w, length * rng.randf_range(0.7, 1.1), w))
		xs.append(Transform3D(b, Vector3(p.x, top_y, p.z) + b * Vector3(0, -0.5, 0)))
	if _shaft_mat == null:
		_shaft_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform vec4 tint : source_color = vec4(0.55, 0.85, 0.8, 1.0);
uniform float strength = 0.16;
varying float fy;
void vertex() { fy = VERTEX.y + 0.5; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float flick = 0.75 + 0.25 * sin(TIME * 0.9 + NODE_POSITION_WORLD.x * 0.3);
	ALBEDO = tint.rgb;
	ALPHA = strength * fy * fy * edge * flick;
}"""
		_shaft_mat.shader = sh
	var mi := Scenery.scatter(parent, cm, xs, [], _shaft_mat)
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	return mi


## Salınan bitki malzemesi (yosun, sazlık, uzun ot): köşe rengi × örnek rengi; köşe yüksekliğiyle (y / boy) artan,
## dünyada dalga gibi ilerleyen salınım. Sualtında yavaş ve geniş (under = true), karada rüzgâr. Tek paylaşılan.
## Örnek: Scenery.scatter(self, Nature.seaweed_mesh(), xs, cs, Vfx.sway_material(true))
static func sway_material(under := true) -> ShaderMaterial:
	if under and _sway_mat:
		return _sway_mat
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float amp = %s;
uniform float speed = %s;
uniform float height = 2.5;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float k = clamp(VERTEX.y / height, 0.0, 1.0);
	float s = sin(TIME * speed + w.x * 0.45 + w.z * 0.3 + VERTEX.y * 1.3);
	float c = cos(TIME * speed * 0.7 + w.z * 0.5 + VERTEX.y * 0.9);
	VERTEX.x += s * amp * k * k;
	VERTEX.z += c * amp * 0.6 * k * k;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 1.0;
}""" % ["0.35" if under else "0.08", "0.9" if under else "1.8"]
	m.shader = sh
	if under:
		_sway_mat = m
	return m


## Havada süzülen zerreler (toz, talaş, polen, kıvılcımsız kül): who'nun çevresinde (yerel kutu extents), güneşte
## parlayan küçük açık lekeler; tek çizim. Kızak, harman, atölye, savaş alanı. who hareket etse de zerreler dünyada
## kalır (local_coords false). Örnek: Vfx.motes(kamera, Vector3(6, 2, 8), 60, Color(1, 0.92, 0.75, 0.7))
static func motes(who: Node3D, extents := Vector3(6, 2, 8), amount := 60, color := Color(1.0, 0.93, 0.78, 0.7)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	# Yuvarlak, kenarı yumuşak, eklemeli (güneşte ışıldayan) zerre: eski düz renkli kare billboard havada krem kutucuk
	# gibi okunuyordu (Bölüm 2 tur 3)
	q.size = Vector2(0.022, 0.022)
	q.material = _soft_mat(color, true)
	p.mesh = q
	p.amount = amount
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.3, 0.2, 0)
	p.spread = 180.0
	p.gravity = Vector3(0, -0.05, 0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.set_meta("transient", true)
	who.add_child(p)
	p.emitting = true
	return p


# ---------------------------------------------------------------- su teması (yayma P0)

## Kameradan uzaksa (bütçe) su efekti atlanır.
static func _far_from_cam(node: Node, p: Vector3, limit := 45.0) -> bool:
	var vp := node.get_viewport() if node and node.is_inside_tree() else null
	var cam := vp.get_camera_3d() if vp else null
	return cam != null and cam.global_position.distance_to(p) > limit


static func _fx_root(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	var cs := node.get_tree().current_scene
	return cs if cs else node.get_tree().root


## Tekne izi: teknenin (kayık, kadırga, gemi) hızından kıçta aralıklı genişleyen köpük halkaları, pruvanın iki
## yanında V çizen küçük halkalar, pruvada ince köpük; tekne durunca seyrek, sönük halkalar (yalpa). Döner: tekneye
## bağlı "Wake" düğümü (tekneyle silinir; queue_free ile durur). opts: "stern" / "bow" (teknenin yerelinde, varsayılan
## (0,0,-2) / (0,0,2)), "width" (1.2), "parent" (halkaların düğümü; varsayılan sahne kökü), "far" (45 m'den uzakta
## üretmez). Örnek: Vfx.wake(kayik, SU_Y, {"stern": Vector3(0, 0, -1.6), "bow": Vector3(0, 0, 1.8), "width": 0.9})
static func wake(boat: Node3D, water_y: float, opts := {}) -> Node3D:
	var w := Node3D.new()
	w.name = "Wake"
	boat.add_child(w)
	load("res://scripts/level/donanma.gd").su_izi(boat, water_y)
	var stern: Vector3 = opts.get("stern", Vector3(0, 0, -2))
	var bow: Vector3 = opts.get("bow", Vector3(0, 0, 2))
	var width: float = opts.get("width", 1.2)
	var far: float = opts.get("far", 45.0)
	var st := {"last": Vector3.INF, "t_stern": 0.0, "t_v": 0.0, "t_idle": randf() * 2.0, "spd": 0.0, "n": 0}
	w.set_meta("wake", st)
	var tw := w.create_tween().set_loops()
	tw.tween_interval(0.1)
	tw.tween_callback(func():
		if not is_instance_valid(boat) or not boat.is_inside_tree() or not boat.is_visible_in_tree():
			return
		var dt := 0.1
		var gp := boat.global_position
		if st["last"] == Vector3.INF:
			st["last"] = gp
		var v: Vector3 = (gp - (st["last"] as Vector3)) / dt
		st["last"] = gp
		v.y = 0.0
		if v.length() > 40.0:
			v = Vector3.ZERO        # ışınlanma
		st["spd"] = lerpf(float(st["spd"]), v.length(), 0.5)
		var spd: float = st["spd"]
		if _far_from_cam(boat, gp, far):
			return
		var par := opts.get("parent", _fx_root(boat)) as Node
		var sp := boat.to_global(stern)
		var bp := boat.to_global(bow)
		var side := boat.global_transform.basis.x.normalized()
		if spd > 0.25:
			st["t_stern"] = float(st["t_stern"]) - dt * clampf(spd, 0.6, 4.0)
			if float(st["t_stern"]) <= 0.0:
				st["t_stern"] = 0.55
				var k := clampf(spd / 3.0, 0.25, 1.0)
				water_ring(par, sp, water_y, width * 0.35, width * (1.2 + k * 0.9), 1.5 + k * 0.6, 0.32 + k * 0.2)
				st["n"] = int(st["n"]) + 1
			if spd > 0.6:
				st["t_v"] = float(st["t_v"]) - dt
				if float(st["t_v"]) <= 0.0:
					st["t_v"] = clampf(0.9 - spd * 0.12, 0.35, 0.8)
					for sg: float in [-1.0, 1.0]:
						water_ring(par, bp + side * sg * width * 0.45 - v.normalized() * 0.3, water_y, 0.12, width * 0.7, 0.9, 0.38)
					water_ring(par, bp, water_y, 0.08, width * 0.35, 0.5, 0.45)
					st["n"] = int(st["n"]) + 3
		else:
			# Durgun: yalpada gövdenin çevresinde seyrek, sönük halka
			st["t_idle"] = float(st["t_idle"]) - dt
			if float(st["t_idle"]) <= 0.0:
				st["t_idle"] = randf_range(2.2, 3.6)
				water_ring(par, (sp + bp) * 0.5, water_y, width * 0.6, width * 1.3, 2.4, 0.18)
				st["n"] = int(st["n"]) + 1)
	return w


## Suya giriş (insan, fıçı, gülle, ok): köpüklü sıçrama, iki genişleyen halka (ikincisi gecikmeli), damlalar, ses.
## size: 0,3 ok/taş, 1 insan, 1,5 fıçı/gülle. Yumuşak, yuvarlak parçacıklar (levha yok). parent: sahne kökü ya da bölüm.
## Örnek: Vfx.water_entry(self, oyuncu.global_position, SU_Y, 1.0)
static func water_entry(parent: Node, at: Vector3, water_y: float, size := 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := Vector3(at.x, water_y, at.z)
	splash(parent, p + Vector3(0, 0.05, 0), 0.55 * size)
	water_ring(parent, p, water_y, 0.25 * size, 1.6 * size, 1.4, 0.55)
	water_drops(parent, p, water_y, int(6 + 6 * size), 1.6 + size, 0.02 + 0.01 * size)
	parent.get_tree().create_timer(0.35, false).timeout.connect(func():
		if is_instance_valid(parent) and parent.is_inside_tree():
			water_ring(parent, p, water_y, 0.5 * size, 2.6 * size, 1.9, 0.35))
	var snd := Node3D.new()
	parent.add_child(snd)
	snd.global_position = p
	Audio.sfx_at("splash", snd, -10.0 + 4.0 * clampf(size - 1.0, -1.0, 1.0))
	parent.get_tree().create_timer(3.0, false).timeout.connect(func():
		if is_instance_valid(snd):
			snd.queue_free())


## Sudan çıkış: kişinin (oyuncu ya da NPC) giysisinden damla (drip), ayağının altında birikinti, sonraki adımlarında
## kuruyan ıslak ayak izleri (seconds boyunca, 0,45 m'de bir). ground: Callable(x, z) -> y (verilmezse kişinin y'si).
## head: saçtan da damlasın (oyuncuda kamera değil, başın yanında). Örnek: Vfx.water_exit(oyuncu, _ground_y, 6.0)
static func water_exit(who: Node3D, ground := Callable(), seconds := 6.0, head: Node3D = null) -> void:
	if who == null or not who.is_inside_tree():
		return
	drip(who, seconds, head)
	var root := _fx_root(who)
	# İz yalnız bastığı yerde kalır: ground çıkış anının yüksekliğidir; kenardan yeniden atlayanın, merdivene çıkanın izleri o
	# yükseklikte gökte asılı kalıyordu (33o). Ayağın altındaki yüzey ışınla sorulur ([yer, eğim]); yoksa iz konmaz
	var haric: Array[RID] = []
	if who is CollisionObject3D:
		haric.append((who as CollisionObject3D).get_rid())
	var gy := func(q: Vector3) -> Array:
		var h := who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.45, 0), q - Vector3(0, 0.4, 0), 1, haric))
		if not h.is_empty() and (h["normal"] as Vector3).y > 0.5:
			return [(h["position"] as Vector3) + Vector3(0, 0.01, 0), h["normal"]]
		var y := float(ground.call(q.x, q.z)) if ground.is_valid() else q.y
		return [Vector3(q.x, y + 0.01, q.z), Vector3.UP] if not (who is CharacterBody3D) and absf(y - q.y) < 0.45 else []
	var p0 := who.global_position
	var iz: Array = gy.call(p0)
	if not iz.is_empty():
		wet_mark(root, iz[0], who.global_rotation.y, false, seconds * 6.0, 0.8, true, iz[1])
	var st := {"last": p0, "left": false, "left_t": seconds}
	var tw := who.create_tween().set_loops(int(seconds / 0.15) + 1)
	tw.tween_interval(0.15)
	tw.tween_callback(func():
		if not is_instance_valid(who) or not who.is_inside_tree():
			return
		var q := who.global_position
		var d := q - (st["last"] as Vector3)
		d.y = 0.0
		if d.length() < 0.45:
			return
		st["last"] = q
		st["left"] = not st["left"]
		var yaw := atan2(d.x, d.z)
		var off := Vector3(cos(yaw), 0, -sin(yaw)) * (0.1 if st["left"] else -0.1)
		var fp := q + off
		var i2: Array = gy.call(fp)
		if not i2.is_empty():
			wet_mark(root, i2[0], yaw, st["left"], seconds * 4.0, 1.0, false, i2[1]))
