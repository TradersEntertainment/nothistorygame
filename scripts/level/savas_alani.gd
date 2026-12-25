extends RefCounted
## SAVAŞ ALANI: günlerdir dövülen kuşatma toprağının ortak parçaları (class_name YOK; preload ile). Topun çevresi, siper
## ardı ve hendek kıyısı temiz çayır gibi duruyordu (kör eleştirmen: 20o seyir alanı 5/5, batarya 4,5/4). Hepsi tek ağ ya
## da MultiMesh; kişi, gölge ve efekt kısmaz.
##   isik(walls)                       barut ve toz sinmiş kuru gün ışığı (make_day'den SONRA)
##   zemin(kok, topun x-z'si, tohum)   çiğnenmiş toprak, çamur, ağız önünde barut isi, teker izi
##   cukurlar / enkaz / pus            gülle çukurları, kırık kalas + taş serpintisi, yerde sürünen duman

const Zemin := preload("res://scripts/level/zemin.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")


## walls: SurSetSahne / LandWalls (env, moon). guc 0…1
static func isik(walls: Node, guc := 1.0) -> void:
	var we := walls.get("env") as WorldEnvironment
	var gun := walls.get("moon") as DirectionalLight3D
	if we == null or we.environment == null or gun == null:
		return
	var e := we.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = sm.sky_top_color.lerp(Color("6487ad"), guc)
	sm.sky_horizon_color = sm.sky_horizon_color.lerp(Color("dccfb6"), guc)
	sm.ground_horizon_color = sm.ground_horizon_color.lerp(Color("a89474"), guc)
	e.ambient_light_color = e.ambient_light_color.lerp(Color("c6bfb4"), guc)
	e.ambient_light_energy = lerpf(e.ambient_light_energy, 0.74, guc)
	e.fog_light_color = e.fog_light_color.lerp(Color("cfc0a4"), guc)
	e.fog_density = lerpf(e.fog_density, 0.0046, guc)
	gun.light_color = gun.light_color.lerp(Color("ffe6bc"), guc)
	gun.light_energy = lerpf(gun.light_energy, 1.32, guc)
	gun.rotation_degrees = Vector3(lerpf(gun.rotation_degrees.x, -34.0, guc), gun.rotation_degrees.y, 0)


## Topun çevresi: günlerdir çiğnenen toprak. c: topun x-z'si, namlu -z'ye bakar. Maske bölümün kendi maskesidir (bir çizim
## bile eklemez).
static func zemin(kok: Node, c: Vector2, tohum := 7, yari := Vector2(24, 22)) -> void:
	var a: Dictionary = Zemin._sahne_al(Zemin._kok(kok), Rect2(c - Vector2(60, 60), Vector2(120, 120)))
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	# Çiğnenmiş alan: ortası çıplak, kenarı ota düzensiz karışır
	for i in 260:
		var u := Vector2(rng.randfn(0.0, 0.46), rng.randfn(0.0, 0.46))
		var g := clampf(1.25 - u.length() * 0.75, 0.25, 1.0)
		Zemin.asinma_daire(a, c + u * yari + Vector2(0, 5), rng.randf_range(1.6, 4.6), Zemin.YOL, g * rng.randf_range(0.7, 1.0))
	# Çamur: insan ve kova gidip gelen yerler, küçük küçük
	for i in 230:
		var p := c + Vector2(rng.randfn(0.0, 9.5), rng.randfn(4.0, 7.5))
		Zemin.asinma_daire(a, p, rng.randf_range(0.6, 2.5), Zemin.CAMUR, rng.randf_range(0.45, 0.92))
	# Arabaların ve kızağın getirdiği derin teker izleri: ordugâhtan topa, topun iki yanından
	for yol: Array in [[Vector2(-3.5, 46), Vector2(-4.6, 28), Vector2(-6.4, 14), Vector2(-7.0, 1)], [Vector2(15, 44), Vector2(9.5, 26), Vector2(7.4, 13), Vector2(8.2, -1)],
			[Vector2(-20, 19), Vector2(-7, 17.5), Vector2(6, 18.4), Vector2(22, 17)]]:
		for k in yol.size() - 1:
			var p0: Vector2 = c + yol[k]
			var p1: Vector2 = c + yol[k + 1]
			var yan := (p1 - p0).normalized().orthogonal() * 0.72
			for s: float in [-1.0, 1.0]:
				Zemin.asinma_cizgi(a, p0 + yan * s, p1 + yan * s, 0.34, Zemin.CAMUR, 0.8)
	# Barut isi: ağzın önünde yelpaze, kuyruğun dibinde falya isi
	for i in 26:
		var u := rng.randf()
		Zemin.asinma_daire(a, c + Vector2(rng.randfn(0.0, 0.8 + u * 2.6), -6.5 - u * 7.0), rng.randf_range(0.7, 2.0), Zemin.IS, (1.0 - u * 0.6) * rng.randf_range(0.4, 0.85))
	Zemin.asinma_daire(a, c + Vector2(0.4, 5.6), 1.3, Zemin.IS, 0.45)
	Zemin.asinma_uygula(a)


## Gülle çukurları: [[Vector3 yer, yarıçap], …]; tek çizim
static func cukurlar(parent: Node3D, liste: Array, tohum := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var xf: Array = []
	for l: Array in liste:
		var r: float = l[1]
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, r * 0.95, r)), l[0]))
	var mi := Scenery.scatter(parent, Mutfak.cukur_ag(), xf, [], Mutfak.cukur_mat())
	mi.set_meta("no_walk", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kırık kalas, kıymık ve taş serpintisi. yerler: [[Vector3 orta, yarıçap, kalas sayısı, taş sayısı], …]
static func enkaz(parent: Node3D, yerler: Array, tohum := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var kl: Array = []
	var ts: Array = []
	for y: Array in yerler:
		var o: Vector3 = y[0]
		for i in int(y[2]):
			var a := rng.randf() * TAU
			var q := o + Vector3(cos(a), 0, sin(a)) * float(y[1]) * sqrt(rng.randf())
			var uz := rng.randf_range(0.25, 1.5)
			var en := rng.randf_range(0.05, 0.17)
			var ka := rng.randf_range(0.025, 0.06)
			var eg := rng.randf_range(-9.0, 9.0)
			q.y += ka * 0.5 + absf(sin(deg_to_rad(eg))) * uz * 0.5 - 0.012
			kl.append([Mutfak.kalas_xf(Vector3(uz, ka, en), q, Vector3(0, rng.randf() * 360.0, eg)), Color("6e5236").darkened(rng.randf() * 0.4)])
		for i in int(y[3]):
			var a := rng.randf() * TAU
			ts.append([o + Vector3(cos(a), 0, sin(a)) * float(y[1]) * sqrt(rng.randf()), 0.035 + 0.14 * pow(rng.randf(), 2.2), false])
	if not kl.is_empty():
		var m := Mutfak.kalaslar(parent, kl)
		m.set_meta("no_walk", true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not ts.is_empty():
		Moloz.serp(parent, ts, rng, "Tas_Savas")


## Yerde sürünen barut dumanı ve toz: kutu içinde ağır ağır yelle kayan büyük, soluk puflar. Tek parçacık düğümü.
static func pus(parent: Node3D, orta: Vector3, yari: Vector3, adet := 12, renk := Color(0.86, 0.8, 0.7, 0.2), boy := 3.2, yel := Vector3(0.9, 0.05, 0.25)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "BarutPusu"
	p.position = orta
	p.amount = adet
	p.lifetime = 16.0
	p.preprocess = 16.0
	p.randomness = 0.6
	p.mesh = Vfx.duman(boy, Color.WHITE)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = yari
	p.direction = yel.normalized()
	p.spread = 14.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = yel.length() * 0.6
	p.initial_velocity_max = yel.length() * 1.3
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.7
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([Color(renk, 0.0), renk, Color(renk, renk.a * 0.8), Color(renk, 0.0)])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_to_group("barut_pusu")
	parent.add_child(p)
	return p


## Işıksız malzeme günün saatini bilmez: akşam ve gece dumanı o saatin rengine çeker (yoksa gece ak ak parlar)
static func pus_renk(tree: SceneTree, renk: Color) -> void:
	for p in tree.get_nodes_in_group("barut_pusu"):
		(p as CPUParticles3D).color = renk


## Gece: taşçı çekici, er küreği bırakmış, işin başında oturuyor
static func gece(tree: SceneTree) -> void:
	pus_renk(tree, Color(0.17, 0.2, 0.32, 0.8))
	for n in tree.get_nodes_in_group("topcu_isci"):
		if n is Person:
			(n as Person).set_activity("sit_ground")
		elif n is Soldier:
			(n as Soldier).rig.activity = "sit_ground"


## Hendek dolgusu, dibi ve kıyısı ovanın kendi toprağıyla (Zemin): taş yığını dokusu eğimde mermer damarı gibi uzuyor, kıyı
## açık gri kalas gibi duruyordu. Yalnız malzeme değişir. kok: sur sahnesi
static func hendek(kok: Node) -> void:
	for e: Array in [["HendekToprak", Color("7a6a50")], ["HendekRampa", Color("9a8562")], ["Toprak_HendekKiyi", Color("655a42")]]:
		for m in kok.find_children(e[0], "MeshInstance3D", true, false):
			Zemin.kutu_zemin(m, e[1], "kusatma", {"c_kaya": Color("574a3a")})      # dik yüz açık kaya rengine dönüp beyaz akıntı gibi duruyordu
	# Surlar arası (peribolos), teras ve sur dibi etekleri: uzak arazi malzemesi yakından bulanık kum lekesiydi
	var em: Material = load("res://scripts/world/ist/sur_oturtma_ag.gd").etek_malzeme()
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == em:
			# Sur dibi eteğinin köşe rengi teras zemininden açık: iki etek arasında kalan zemin düz kenarlı koyu bir yama gibi
			# duruyordu. Eteğin ipucu aynı tona indirilir
			var etek := String(m.name).begins_with("SurDibiEtek")
			Zemin.kutu_zemin(m, Color("aca489") if etek else Color("cfc09c"), "kusatma", {"c_kaya": Color("6a5c48")})
	# Hendek dibindeki birikintiler düz gri çokgen levhaydı: kenarı çamura karışan, göğü az yansıtan su
	for m: MultiMeshInstance3D in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var sm := m.material_override as StandardMaterial3D
		if sm and (sm.albedo_color.is_equal_approx(Color("4a4a3e")) or sm.albedo_color.is_equal_approx(Color("4e4a3c"))):
			m.material_override = _birikinti()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _su: ShaderMaterial
static func _birikinti() -> ShaderMaterial:
	if _su == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode depth_draw_never, specular_disabled;
varying float ust;
varying vec2 l;
varying vec2 w;
float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	l = VERTEX.xz;
	ust = NORMAL.y;      // ağ yassı bir silindir: yalnız üst yüzü su
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float r = length(l) * 2.0;
	float n = gn(w * 0.9) * 0.6 + gn(w * 2.7) * 0.4;
	float k = smoothstep(0.92, 0.55, r + (n - 0.5) * 0.6);
	float ic = smoothstep(0.62, 0.35, r + (n - 0.5) * 0.6);
	vec3 camur = vec3(0.085, 0.066, 0.046);
	vec3 su = vec3(0.046, 0.046, 0.042);
	ALBEDO = mix(camur, su, ic);
	// Göğün solgun yansıması elle: motorun yansıması gece bembeyaz bir levha gibi patlıyordu
	float yat = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += vec3(0.10, 0.12, 0.15) * yat * ic;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
	ALPHA = k * mix(0.75, 0.93, ic) * step(0.5, ust);
}
"""
		_su = ShaderMaterial.new()
		_su.shader = sh
	return _su


## Havada savrulan tek toprak keseği ya da taş (beş köşeli düz top değil: Moloz'un kırık taş ağı). Çağıran uçurur, siler.
static func kesek(parent: Node3D, r: float, renk := Color("5a4630")) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Moloz.taslar()[randi() % 4]
	var m: StandardMaterial3D = _kesek_mat.get(renk)
	if m == null:
		m = Moloz.tas_mat().duplicate()
		m.albedo_color = renk
		_kesek_mat[renk] = m
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.basis = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0)).scaled(Vector3(1.0, 0.8, 0.9) * r * 2.0)
	return mi


## Gece ışıklı Bizans penceresi: alçı kafese oturmuş küçük yuvarlak camlar, arkada mum ışığı (düz beyaz levha gibi parlıyordu).
## Desen dünya konumundan: birleşik ağda UV istemez.
static var _cam: ShaderMaterial
static func gece_cami() -> ShaderMaterial:
	if _cam == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec2 u = vec2(abs(wn.x) > 0.6 ? wp.z : wp.x, wp.y) / 0.17;
	u.x += 0.5 * mod(floor(u.y), 2.0);
	vec2 c = floor(u);
	vec2 f = fract(u) - 0.5;
	float r = length(f);
	float w = fwidth(r) + 0.02;
	float cam = 1.0 - smoothstep(0.40 - w, 0.40 + w, r);
	float t = h21(c);
	float tit = 0.9 + 0.1 * sin(TIME * 2.3 + floor(wp.x * 0.3) * 1.7 + sin(TIME * 5.1));
	vec3 kehribar = mix(vec3(0.95, 0.50, 0.14), vec3(1.0, 0.70, 0.30), t);
	kehribar = mix(kehribar, vec3(0.45, 0.55, 0.22), step(0.93, t));
	kehribar *= (0.62 + 0.38 * t) * (1.0 - 0.35 * r) * tit;
	vec3 alci = vec3(0.17, 0.10, 0.06);
	float uzak = clamp(fwidth(u.x) * 1.6 - 0.35, 0.0, 1.0);
	ALBEDO = mix(mix(alci, kehribar, cam), vec3(0.72, 0.40, 0.14) * tit, uzak);
}
"""
		_cam = ShaderMaterial.new()
		_cam.shader = sh
	return _cam


## kok altındaki parlak düz pencere ağlarına gece camı takar
static func pencereler(kok: Node) -> void:
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		var sm := m.get_active_material(0) as StandardMaterial3D
		if sm and sm.emission_enabled and sm.emission_energy_multiplier > 1.0 and sm.emission.r > 0.7 and m.mesh.get_surface_count() == 1:
			m.material_override = gece_cami()


static var _kesek_mat := {}
static var _kagit_ag: ArrayMesh


## Uçuşan yazılı kâğıt: kenarları kıvrık yaprak, üstünde satırlar (düz ince kutuydu). Tek ağ paylaşılır.
static func kagit(parent: Node3D, pos: Vector3, derece: Vector3) -> MeshInstance3D:
	if _kagit_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var yy := func(u: float, v: float) -> float: return 0.018 * pow(absf(u), 3.0) + 0.012 * maxf(v, 0.0) * maxf(u, 0.0) + 0.003
		var n := 8
		for j in n:
			for i in n:
				for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := (i + e.x) / float(n) * 2.0 - 1.0
					var v := (j + e.y) / float(n) * 2.0 - 1.0
					st.set_color(Color("efe9d8"))
					st.add_vertex(Vector3(u * 0.105, yy.call(u, v), v * 0.145))
		for k in 11:      # yazı satırları
			var v0 := -0.78 + k * 0.15
			var son := 0.72 if k % 4 != 3 else 0.1
			for i in 6:
				var a := lerpf(-0.74, son, i / 6.0)
				var b := lerpf(-0.74, son, (i + 1) / 6.0)
				for e: Vector2 in [Vector2(a, v0), Vector2(b, v0), Vector2(b, v0 + 0.045), Vector2(a, v0), Vector2(b, v0 + 0.045), Vector2(a, v0 + 0.045)]:
					st.set_color(Color("6a6660"))
					st.add_vertex(Vector3(e.x * 0.105, float(yy.call(e.x, e.y)) + 0.0012, e.y * 0.145))
		st.generate_normals()
		_kagit_ag = st.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		_kagit_ag.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = _kagit_ag
	mi.position = pos
	mi.rotation_degrees = derece
	parent.add_child(mi)
	return mi


static func _model(k: Node3D, ad: String, p: Vector3, yaw: float, ayak: Vector2, boy: float, kat := "ahsap", kati := Vector3.ZERO, ton := Color(0.74, 0.74, 0.7), doy := 0.72) -> void:
	GModel.koy(k, ad, p, yaw, {"uyum": "ayak", "ayak": ayak, "boy": boy, "kat": kat, "ton": ton, "doygunluk": doy})
	if kati != Vector3.ZERO:
		Mutfak.kati(k, kati, p + Vector3(0, kati.y * 0.5, 0), yaw)


static func _er(k: Node3D, coat: Color, hat: String, p: Vector3, yaw: float, is_: String) -> Soldier:
	var s := Soldier.new(coat, "stand", hat)
	s.position = p
	s.rotation.y = yaw
	k.add_child(s)
	s.rig.activity = is_
	return s


## Büyük topun çevresindeki iş yeri (topun yereli, namlu -z): gülle yontan taşçı, su arabası, kalas ve saman yığını, devrik
## sepet, boş sepete toprak atan er, sepet duvarının dibine çökmüş yorgun topçular, çit ardında kazan başı. Oyuncunun
## doldurma ve nişan yolu (|x| < 6) boş kalır.
static func topcu_yeri(top: Node3D) -> Node3D:
	var k := Node3D.new()
	k.name = "TopcuYeri"
	k.set_meta("no_bake", true)
	top.get_parent().add_child(k)
	k.transform = top.transform
	cukurlar(k, [[Vector3(7.2, 0.0, 9.2), 1.0], [Vector3(-8.6, 0, 9.6), 1.15], [Vector3(-5.5, 0, 15.8), 0.9], [Vector3(16, 0, 9), 1.7], [Vector3(-16, 0, 3), 1.6],
		[Vector3(13.5, 0, -10), 2.0], [Vector3(-12, 0, -12), 1.8], [Vector3(3, 0, -13), 1.5]])
	enkaz(k, [[Vector3(7.2, 0, 9.2), 1.9, 5, 22], [Vector3(-8.6, 0, 9.6), 2.0, 6, 20], [Vector3(6.4, 0, -4.6), 1.6, 8, 14], [Vector3(-5.8, 0, -4.4), 1.5, 6, 12],
		[Vector3(0, 0, 9.8), 4.2, 7, 12], [Vector3(9.0, 0, 1.8), 1.5, 2, 46], [Vector3(-9, 0, -1.5), 1.4, 5, 8]])
	pus(k, Vector3(0, 0.9, -14), Vector3(26, 0.7, 5), 16)
	pus(k, Vector3(-4, 0.5, 4), Vector3(12, 0.4, 8), 9, Color(0.84, 0.78, 0.68, 0.10), 1.7)
	_model(k, "ordugah_kalas_yigini", Vector3(9.7, 0, -3.2), 84.0, Vector2(2.6, 2.1), 1.2, "ahsap", Vector3(2.4, 1.1, 1.9))
	_model(k, "ordugah_su_arabasi", Vector3(-9.4, 0, 3.4), 24.0, Vector2(2.7, 2.4), 2.0, "ahsap", Vector3(2.4, 1.7, 1.6), Color(0.72, 0.78, 0.76), 0.6)
	_model(k, "ordugah_saman_yigini", Vector3(-9.6, 0, 7.2), 10.0, Vector2(1.8, 1.7), 1.1, "bitki", Vector3(1.4, 0.9, 1.3), Color(0.7, 0.7, 0.72), 0.5)
	# Taşçı: iki takozun üstünde yontulan gülle, yerde yonga, yanında bitmiş gülleler
	Mutfak.kalaslar(k, [[Mutfak.kalas_xf(Vector3(0.95, 0.24, 0.24), Vector3(9.0, 0.12, 1.55), Vector3(0, 8, 0)), Color("6a5034")],
		[Mutfak.kalas_xf(Vector3(0.95, 0.24, 0.24), Vector3(9.04, 0.12, 2.0), Vector3(0, -5, 0)), Color("5c462e")]])
	for g: Array in [[Vector3(9.0, 0.53, 1.78), 0.34], [Vector3(10.2, 0.34, 0.5), 0.34], [Vector3(10.5, 0.33, 1.2), 0.33], [Vector3(9.9, 0.3, -0.3), 0.3]]:
		EsyaModel.gulle(Props.ball(k, g[1], g[0], Color("7a766c"), Vector3.ONE, 10))
	var usta := Person.new({"coat": Color("7a6a52"), "pants": Color("4a3c2c"), "hat": "turban", "mustache": true, "beard": true, "hair": Color("6a6258"), "apron": Color("5a4230")})
	usta.position = Vector3(9.0, 0, 2.62)
	usta.rotation.y = PI
	k.add_child(usta)
	usta.set_activity("hammer")
	usta.give_tool("hammer")
	usta.add_to_group("topcu_isci")
	# Devrik sepet, dökülen toprağı; yanındaki boş sepeti dolduran er
	Mutfak.sepetler(k, [Transform3D(Basis.from_euler(Vector3(deg_to_rad(88.0), deg_to_rad(62.0), 0)) * Basis.from_scale(Vector3(0.6, 1.3, 0.6)), Vector3(8.7, 0.52, 6.0))])
	Moloz.dolgu(k, Vector3(10.1, 0, 6.6), 0.95, 0.42, Color("5e4a34"), 26, 11)
	Mutfak.kati(k, Vector3(1.4, 1.0, 1.2), Vector3(9.2, 0.5, 6.2), 30.0)
	var kaz := _er(k, Color("8a6a4a"), "turban", Vector3(11.0, 0, 7.4), -PI * 0.75, "dig")
	kaz.give_tool("shovel")
	kaz.add_to_group("topcu_isci")
	# Yorgun topçular: sepet duvarının dibinde oturan, uyuklayan
	_er(k, Color("6a4a3a"), "turban", Vector3(-10.1, 0, 0.6), PI * 0.5 + 0.25, "sit_ground")
	_er(k, Color("3a6b3a"), "azap", Vector3(-10.0, 0, -0.7), PI * 0.5 - 0.3, "sit_ground")
	# Çitin ardı: topçuların kazanı, başında üç kişi
	Mutfak.kazan(k, Vector3(6.2, 0, 19.5), 0.9)
	_er(k, Color("8a6a4a"), "azap", Vector3(5.0, 0, 20.1), PI * 0.5 + 0.4, "sit_ground")
	_er(k, Color("2f5fa8"), "turban", Vector3(7.4, 0, 20.3), -PI * 0.5 - 0.5, "sit_ground")
	var asci := _er(k, Color("6a5040"), "turban", Vector3(6.3, 0, 18.55), 0.0, "stir")
	asci.give_tool("ladle")
	_model(k, "ordugah_odun_yigini", Vector3(8.8, 0, 21.0), 30.0, Vector2(1.6, 1.4), 0.9)
	return k


# ---------------------------------------------------------------- yere sinmiş leke, tehlike işareti

static var _leke_doku: ImageTexture
static var _leke_mat: StandardMaterial3D
static var _isaret_mat: StandardMaterial3D


## Kuru kan ve is lekesi: kenarı düzensiz, toprağa karışan (eskiden kenarı keskin koyu çokgen kapaklardı). liste:
## [[Vector3 ebeveyn yereli, yarıçap], …]; hepsi tek çizim
static func lekeler(parent: Node3D, liste: Array, renk := Color(0.17, 0.07, 0.05, 0.8), tohum := 4) -> void:
	if liste.is_empty():
		return
	if _leke_mat == null:
		var n := 96
		var nz := FastNoiseLite.new()
		nz.seed = 31
		nz.frequency = 0.045
		nz.fractal_octaves = 4
		var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var q := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var g := nz.get_noise_2d(x, y)
				var a := 1.0 - smoothstep(0.42, 0.72, q.length() + g * 0.55)
				var v := clampf(0.92 + g * 0.5, 0.0, 1.0)
				im.set_pixel(x, y, Color(v, v, v, a * clampf(0.8 + g * 0.9, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, q.length()))))
		im.generate_mipmaps()
		_leke_doku = ImageTexture.create_from_image(im)
		_leke_mat = StandardMaterial3D.new()
		_leke_mat.albedo_texture = _leke_doku
		_leke_mat.vertex_color_use_as_albedo = true
		_leke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_leke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_leke_mat.roughness = 0.75
		_leke_mat.metallic_specular = 0.25
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var xf: Array = []
	var rk: Array = []
	for l: Array in liste:
		var r: float = float(l[1]) * 1.5
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 1.0, r * rng.randf_range(0.7, 1.0))), (l[0] as Vector3) + Vector3(0, 0.018 + rng.randf() * 0.006, 0)))
		rk.append(renk.lightened(rng.randf() * 0.06))
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	var mi := Scenery.scatter(parent, pm, xf, rk, _leke_mat)
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ok ya da taş düşecek yer: toprağın üstünde yumuşak kızıl halka (gece keskin kenarlı siyah kapak gibi okunuyordu).
## Çağıran siler.
static func isaret(parent: Node3D, pos: Vector3, r: float) -> MeshInstance3D:
	if _isaret_mat == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 0.78, 0.88, 1.0])
		g.colors = PackedColorArray([Color(1, 0.25, 0.1, 0.16), Color(1, 0.25, 0.1, 0.24), Color(1, 0.42, 0.2, 0.85), Color(1, 0.3, 0.12, 0.4), Color(1, 0.2, 0.1, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_isaret_mat = StandardMaterial3D.new()
		_isaret_mat.albedo_texture = t
		_isaret_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_isaret_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_isaret_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * r * 2.4
	mi.mesh = pm
	mi.material_override = _isaret_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.position = pos + Vector3(0, 0.045, 0)
	parent.add_child(mi)
	return mi


## Hücumun geçtiği ova: binlerce ayağın çiğnediği çamur yollar (sıralardan hendeğe), gülle çukurları, kırık kalas ve taş.
## y: ova düzeyi; alan: Rect2 (x, z), hendek -z yanında; kac: Callable(Vector3) -> bool (true: oraya bir şey koyma)
static func hucum(parent: Node3D, y: float, alan: Rect2, tohum := 9, kac := Callable()) -> void:
	var a: Dictionary = Zemin._sahne_al(Zemin._kok(parent), alan.grow(12.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	for i in int(alan.size.x / 3.2):
		var x := alan.position.x + rng.randf() * alan.size.x
		var p := Vector2(x, alan.end.y)
		while p.y > alan.position.y:
			var q := p + Vector2(rng.randf_range(-1.1, 1.1), -rng.randf_range(1.0, 2.2))
			Zemin.asinma_cizgi(a, p, q, rng.randf_range(0.5, 1.5), Zemin.CAMUR, rng.randf_range(0.4, 0.85))
			p = q
	for i in int(alan.get_area() / 7.0):
		var k := rng.randf()
		Zemin.asinma_daire(a, alan.position + Vector2(rng.randf(), k * k) * alan.size, rng.randf_range(0.5, 2.2), Zemin.CAMUR if i % 3 else Zemin.YOL, rng.randf_range(0.4, 0.9))
	var ck: Array = []
	var en: Array = []
	for i in int(alan.get_area() / 60.0):
		var p := Vector3(alan.position.x + rng.randf() * alan.size.x, y, alan.position.y + rng.randf() * alan.size.y)
		if kac.is_valid() and bool(kac.call(p)):
			continue
		if i % 3 == 0:
			var r := rng.randf_range(0.6, 1.5)
			ck.append([p, r])
			Zemin.asinma_daire(a, Vector2(p.x, p.z), r * 1.5, Zemin.IS, 0.45)
			en.append([p, r * 1.9, 3, 9])
		else:
			en.append([p, rng.randf_range(1.0, 2.6), rng.randi_range(1, 5), rng.randi_range(2, 7)])
	Zemin.asinma_uygula(a)
	cukurlar(parent, ck, tohum)
	enkaz(parent, en, tohum)


## Sur yolunda haftaların izi: atılmaya hazır taş yığınları (dişlerin dibinde), saplı ve kırık oklar, kopmuş taş kırığı,
## tahta parçası, is ve kuru kan. Yalnız görünüş; yolun ortası boş kalır. x0..x1 boyunca, z0 iç kenar, z1 dış kenar.
static func yuruyus_izi(parent: Node3D, y: float, x0: float, x1: float, z0: float, z1: float, bos := [], tohum := 11) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var acik := func(x: float, pay: float) -> bool:
		for b: float in bos:
			if absf(x - b) < pay:
				return false
		return true
	var leke: Array = []
	var en: Array = []
	var ok: Array = []
	var yigin: Array = []
	var n := int((x1 - x0) / 2.4)
	for i in n:
		var x := lerpf(x0, x1, (i + rng.randf_range(0.2, 0.8)) / n)
		leke.append([Vector3(x, y + 0.012, rng.randf_range(z0 + 0.5, z1 - 0.6)), rng.randf_range(0.18, 0.6)])
		en.append([Vector3(x, y, z1 - rng.randf_range(0.15, 0.5)), 0.5, 0 if i % 3 else 1, rng.randi_range(3, 7)])
		if i % 2 == 0:
			en.append([Vector3(x + 0.8, y, z0 + 0.45), 0.4, 0, rng.randi_range(2, 5)])
		if i % 4 == 1 and acik.call(x, 1.6):
			for q: Vector3 in [Vector3(-0.27, 0, 0), Vector3.ZERO, Vector3(0.27, 0, 0), Vector3(-0.13, 0, -0.24), Vector3(0.14, 0, -0.23), Vector3(-0.13, 0.21, -0.1), Vector3(0.13, 0.21, -0.1)]:
				yigin.append(Vector3(x, y + 0.125, z1 - 0.32) + q)
		for k in rng.randi_range(0, 2):      # ovadan dik inen oklar: temren taş arasına girmiş, ya da yerde yatan
			var p := Vector3(x + rng.randf_range(-1.2, 1.2), y, rng.randf_range(z0 + 0.4, z1 - 0.5))
			if rng.randf() < 0.4:
				var yon := Vector3(rng.randf_range(-0.35, 0.35), -1.0, -rng.randf_range(0.35, 0.9)).normalized()
				ok.append(Transform3D(Basis.looking_at(-yon, Vector3.RIGHT), p - yon * 0.44))
			else:
				ok.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.022, 0)))
	lekeler(parent, leke, Color(0.1, 0.075, 0.06, 0.6), tohum)
	enkaz(parent, en, tohum)
	if not ok.is_empty():
		var m := Scenery.scatter(parent, Assault.arrow_mesh(), ok, [], Scenery._vc_mat())
		m.set_meta("no_walk", true)
	if not yigin.is_empty():
		load("res://scripts/world/ist/surlar_ayrinti.gd")._gulleler(parent, yigin, 0.13)
