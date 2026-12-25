extends Node3D
## AÇIK DÜNYA · GÖK CİSİMLERİ: gun_akisi.gd kurar ve sürer. Güneş ve ay oyunun SkyBody'sidir; ayın aydınlık yüzü gerçek güneşe bakar
## (evre kendiliğinden doğru çıkar), tutulmada yerin gölgesi gerçek yönünden girer. Yıldızlar gök kutbunun çevresinde döner;
## alacada ufkun yalnız güneş tarafı kızarır. Arayüz: kur(kubbe) · yaz(gok, yıldız Basis'i, {yildiz, ay, kubbe, hale, renk}) · kamera(far)
## · yildiz_hazir(): yıldız ağı bir kez, iş parçacığında hesaplanır; gölgelendiriciler de bütün oyunda birer kez derlenir

const Yildiz := preload("res://scripts/level/star_field.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")

const GUNES_KOD := "shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, ambient_light_disabled;
uniform vec3 renk : source_color = vec3(1.0);
uniform float al = 0.0;
void fragment() {
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
	if (d.y < -0.002) discard;
	float k = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 c = mix(renk, renk * vec3(1.0, 0.62, 0.36), al * (1.0 - smoothstep(0.0, 0.06, d.y)));
	ALBEDO = c * mix(0.82, 1.0, smoothstep(0.0, 0.5, k));
	EMISSION = c * mix(1.6, 0.7, al);
}"

const KUBBE_KOD := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;
uniform vec3 gunes = vec3(1.0, 0.0, 0.0);
uniform vec3 renk : source_color = vec3(1.0, 0.5, 0.25);
uniform float guc = 0.0;
uniform float hale = 0.0;
varying vec3 d;
void vertex() { d = VERTEX; }
void fragment() {
	vec3 n = normalize(d);
	float yan = dot(normalize(n.xz + vec2(1e-5)), normalize(gunes.xz + vec2(1e-5))) * 0.5 + 0.5;
	float ust = smoothstep(-0.05, 0.03, n.y);
	float y = max(n.y, 0.0);
	float kusak = pow(yan, 4.0) * (0.62 * exp(-y * 9.0) + 0.38 * exp(-y * 3.2)) * ust * guc;
	float h = (exp(-(1.0 - dot(n, gunes)) * 26.0) * 0.55 + exp(-(1.0 - dot(n, gunes)) * 180.0) * 0.45) * hale * ust;
	float g = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	ALBEDO = max(mix(renk, renk * vec3(0.9, 0.55, 0.75), smoothstep(0.05, 0.45, y)) * kusak + mix(renk, vec3(1.0, 0.95, 0.85), 0.35) * h + g / 200.0 * step(0.004, kusak + h), vec3(0.0));
}"

var _tasi_g: DirectionalLight3D      # görünmez: yalnız güneşin / ayın yönünü taşır
var _tasi_a: DirectionalLight3D
var _gunes: SkyBody
var _ay: SkyBody
var _ay_m: ShaderMaterial
var _gunes_m: ShaderMaterial
var _hale_m: ShaderMaterial
var _yildiz: MultiMeshInstance3D
var _yildiz_m: ShaderMaterial
var _kubbe: MeshInstance3D
var _kubbe_m: ShaderMaterial
var _uzak := 0.0
var _yg := -1.0


static var _sh := {}
static var _yildiz_mm: MultiMesh
static var _yildiz_is := -1
static var _yildiz_buf := PackedFloat32Array()


static func _malz(kod: String) -> ShaderMaterial:
	if not _sh.has(kod):
		_sh[kod] = Shader.new()
		_sh[kod].code = kod
	var m := ShaderMaterial.new()
	m.shader = _sh[kod]
	return m


## Yıldızlar göğe konmaya hazır mı (hesap bittiyse ağı kurar)
func yildiz_hazir() -> bool:
	if _yildiz_mm == null:
		if _yildiz_is >= 0 and WorkerThreadPool.is_task_completed(_yildiz_is):
			WorkerThreadPool.wait_for_task_completion(_yildiz_is)
			_yildiz_is = -1
		if _yildiz_is < 0 and not _yildiz_buf.is_empty():
			_yildiz_mm = MultiMesh.new()
			_yildiz_mm.transform_format = MultiMesh.TRANSFORM_3D
			_yildiz_mm.use_colors = true
			_yildiz_mm.mesh = QuadMesh.new()
			@warning_ignore("integer_division")
			_yildiz_mm.instance_count = _yildiz_buf.size() / 16
			_yildiz_mm.buffer = _yildiz_buf
			_yildiz_mm.custom_aabb = AABB(Vector3.ONE * -430.0, Vector3.ONE * 860.0)
			_yildiz_buf = PackedFloat32Array()
	if _yildiz_mm == null:
		return false
	if _yildiz.multimesh == null:
		_yildiz.multimesh = _yildiz_mm
	return true


func _exit_tree() -> void:
	if _yildiz_is >= 0:      # oyun kapanırken yarım iş kalmasın; hesabı sonraki kullanır
		WorkerThreadPool.wait_for_task_completion(_yildiz_is)
		_yildiz_is = -1


func _tasiyici(ad: String) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = ad
	l.set_meta("sky_body_only", true)
	l.visible = false
	l.light_energy = 0.0
	add_child(l)
	return l


func kur(kubbe: bool) -> void:
	_tasi_g = _tasiyici("GunesYon")
	_tasi_a = _tasiyici("AyYon")
	_gunes = SkyBody.attach(self, _tasi_g, false)
	_ay = SkyBody.attach(self, _tasi_a, true)
	if _gunes._core != null:
		_gunes_m = _malz(GUNES_KOD)
		_gunes._core.material_override = _gunes_m
	if _ay._ay_mat != null:
		_ay_m = _malz(ay_kodu())
		_ay_m.render_priority = -99
		_ay._ay_mat = _ay_m
		_ay._core.material_override = _ay_m
		_hale_m = _malz(hale_kodu())
		_hale_m.set_shader_parameter("oran", SkyBody.HALE)
		_ay._hale_mat = _hale_m
		(_ay.get_child(1) as MeshInstance3D).material_override = _hale_m
	_yildiz = MultiMeshInstance3D.new()
	_yildiz.name = "Yildizlar"
	_yildiz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yildiz.ignore_occlusion_culling = true
	if _yildiz_mm == null and _yildiz_is < 0 and _yildiz_buf.is_empty():
		_yildiz_is = WorkerThreadPool.add_task(_yildiz_hesap)
	yildiz_hazir()
	_yildiz_m = _malz(yildiz_kodu())
	_yildiz_m.render_priority = -100
	_yildiz.material_override = _yildiz_m
	_yildiz.visible = false
	add_child(_yildiz)
	if kubbe:
		_kubbe = MeshInstance3D.new()
		_kubbe.name = "AlacaKubbe"
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 48
		s.rings = 24
		_kubbe.mesh = s
		_kubbe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kubbe.ignore_occlusion_culling = true
		_kubbe_m = _malz(KUBBE_KOD)
		_kubbe_m.render_priority = -101
		_kubbe.material_override = _kubbe_m
		_kubbe.visible = false
		add_child(_kubbe)


## SkyBody'nin ay yüzü; ek olarak: güneşin aydınlattığı yarı, gölgenin gerçek yeri, ufkun altı, gündüzün solgun ayı
static func ay_kodu() -> String:
	return SkyBody.AY_KOD.replace("uniform float tutulma = 0.0;", "uniform float tutulma = 0.0;\nuniform vec3 gunes = vec3(0.0, 0.0, 1.0);\nuniform vec2 golge_yer = vec2(9.0, 0.0);\nuniform float guc = 1.0;") \
		.replace("vec2 gm = mix(vec2(-3.45, 1.35), vec2(-0.42, 0.20), tutulma);", "vec2 gm = golge_yer;") \
		.replace("float ic = 2.6 - length(p - gm);", "float ic = 2.72 - length(p - gm);") \
		.replace("	ALBEDO = c;", "	float ls = smoothstep(-0.06, 0.16, dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), gunes));
	vec3 yonu = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
	ALBEDO = mix(vec3(0.30, 0.34, 0.44), c, ls);
	ALPHA = clamp(mix(0.02, 1.0, ls) * guc, 0.0, 1.0) * smoothstep(-0.006, 0.006, yonu.y);")


## SkyBody'nin halesi: diskin içine binmez (hilalin karanlık yüzü gökten açık duruyordu), aydınlık yüzün tarafında güçlü
static func hale_kodu() -> String:
	return SkyBody.HALE_KOD.replace("uniform float oran = 7.0;", "uniform float oran = 7.0;\nuniform float pay = 1.0;\nuniform vec2 yan = vec2(0.0);\nuniform float evre = 1.0;") \
		.replace("	float n = fract(", "	a *= pay * smoothstep(0.92, 1.06, d) * mix(clamp(0.5 + 0.7 * dot(normalize(UV * 2.0 - 1.0 + vec2(1e-5)), yan), 0.0, 1.0), 1.0, evre);\n	float n = fract(")


static func yildiz_kodu() -> String:
	return Yildiz.KOD.replace("varying float v_e; varying float v_uf;", "varying float v_e; varying float v_uf;\nuniform float guc = 1.0;\nuniform vec3 ay = vec3(0.0, -1.0, 0.0);") \
		.replace("v_e = fract(dot(normalize(o - k), vec3(127.1, 311.7, 74.7)));", "v_e = fract(float(INSTANCE_ID) * 0.6180339);\n	v_uf *= guc * (1.0 - smoothstep(0.9984, 0.99905, dot(normalize(o - k), ay)));")


## Göz alan gerçek yıldızlar ve aralarında solgun olanlar (bütün küre: gök dönünce yenileri doğar). İş parçacığında koşar
static func _yildiz_hesap() -> void:
	var y := Takvim.yildizlar()
	var n := 2100 + y.size()
	var o := PackedFloat32Array()
	o.resize(n * 16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for i in n:
		var d := Vector3.ZERO
		var c := Color("fffbf0")
		var b := 1.0
		if i < y.size():
			var par := clampf((4.2 - float(y[i][1])) / 5.0, 0.0, 1.0)
			d = y[i][0]
			b = lerpf(3.0, 6.4, par)
			c.a = lerpf(0.7, 1.0, sqrt(par))
		else:
			var z := rng.randf_range(-1.0, 1.0)
			var a := rng.randf() * TAU
			d = Vector3(cos(a) * sqrt(1.0 - z * z), sin(a) * sqrt(1.0 - z * z), z)
			var par := pow(rng.randf(), 5.0)
			b = lerpf(1.9, 3.9, par)
			c = c.lerp([Color("b4ccff"), Color("ffd8a8")][i % 2], rng.randf() * 0.6)
			c.a = lerpf(0.3, 0.9, sqrt(par)) * rng.randf_range(0.7, 1.0)
		var j := i * 16      # üç satır dönüşüm, sonra renk
		o[j] = b
		o[j + 3] = d.x * 420.0
		o[j + 5] = b
		o[j + 7] = d.y * 420.0
		o[j + 10] = b
		o[j + 11] = d.z * 420.0
		o[j + 12] = c.r
		o[j + 13] = c.g
		o[j + 14] = c.b
		o[j + 15] = c.a
	_yildiz_buf = o


static func yone(l: DirectionalLight3D, d: Vector3) -> void:      # ışık d yönünden gelir
	if d.length_squared() > 0.5:
		l.global_basis = Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.999 else Vector3.RIGHT)


## g: {gunes, ay, golge (sahne takımında), gunes_y, ay_y, tutulma}
func yaz(g: Dictionary, yildiz_don: Basis, o: Dictionary) -> void:
	var gy: float = g["gunes_y"]
	var gg := gy > -1.6
	_gor(_gunes, gg)
	if gg:
		yone(_tasi_g, g["gunes"])
		_tasi_g.light_color = o["renk"]
		if _gunes_m:
			_gunes_m.set_shader_parameter("renk", Color(1.0, 0.97, 0.88).lerp(o["renk"], 0.45 if gy < 12.0 else 0.25))
			_gunes_m.set_shader_parameter("al", 1.0 - smoothstep(1.0, 14.0, gy))
	var ag: float = o["ay"]
	var av: bool = ag > 0.01 and float(g["ay_y"]) > -2.6
	_gor(_ay, av)
	if av:
		yone(_tasi_a, g["ay"])
		if _ay_m:
			_ay_m.set_shader_parameter("gunes", g["gunes"])
			_ay_m.set_shader_parameter("guc", ag)
			var b := _ay.global_basis.orthonormalized()
			var s: Vector3 = g["golge"]
			_ay_m.set_shader_parameter("golge_yer", Vector2(s.dot(-b.x), s.dot(b.y)) if s.length() < 6.0 else Vector2(9.0, 0.0))
		_ay._eclipse = clampf(float(g["tutulma"]), 0.0, 1.0) * 0.8
		if _hale_m:      # hale ayın ışığı kadar: ince hilalin çevresi parlamaz, gündüz ayının halesi yok
			var e: float = g["evre"]
			var hb := _ay.global_basis.orthonormalized()
			var gd: Vector3 = g["gunes"]
			_hale_m.set_shader_parameter("pay", lerpf(0.25, 1.0, e) * smoothstep(0.45, 1.0, ag))
			_hale_m.set_shader_parameter("evre", smoothstep(0.35, 0.95, e))
			_hale_m.set_shader_parameter("yan", Vector2(gd.dot(hb.x), -gd.dot(hb.y)).normalized())
	var yg: float = o["yildiz"]
	_yildiz.visible = yg > 0.01
	if _yildiz.visible:
		_yildiz.basis = yildiz_don * Basis.from_scale(Vector3.ONE * maxf(1.0, _uzak * 0.93 / 420.0))
		if absf(yg - _yg) > 0.01:
			_yg = yg
			_yildiz_m.set_shader_parameter("guc", yg)
		_yildiz_m.set_shader_parameter("ay", g["ay"] if av else Vector3.DOWN)
	if _kubbe:
		_kubbe.visible = o["kubbe"] > 0.004 or (gg and o["hale"] > 0.004)
		if _kubbe.visible:
			_kubbe_m.set_shader_parameter("gunes", g["gunes"])
			_kubbe_m.set_shader_parameter("guc", o["kubbe"])
			_kubbe_m.set_shader_parameter("hale", o["hale"] if gy > -3.0 else 0.0)
			_kubbe_m.set_shader_parameter("renk", o["kubbe_renk"])


func _gor(b: SkyBody, on: bool) -> void:
	if b.visible != on:
		b.visible = on
		b.set_process(on)


## Kamerayla birlikte taşınır; cisimler görüş sınırının hemen içinde (uzak tepeler önde kalır)
func kamera(cam: Camera3D) -> void:
	if cam == null:
		return
	var p := cam.global_position
	if absf(cam.far - _uzak) > 1.0:
		_uzak = cam.far
		for b: SkyBody in [_gunes, _ay]:
			b.dist = maxf(_uzak * 0.9, 300.0)
			b.scale = Vector3.ONE * b.dist / 700.0
		_yildiz.basis = _yildiz.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(1.0, _uzak * 0.93 / 420.0))
		if _kubbe:
			_kubbe.scale = Vector3.ONE * _uzak * 0.94
	if _yildiz.visible:
		_yildiz.global_position = p
	if _kubbe and _kubbe.visible:
		_kubbe.global_position = p
