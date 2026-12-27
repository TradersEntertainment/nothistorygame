extends RefCounted
## ASCI 44: 1453 lağımı (Bölüm 10L). Elle kazılmış tünel: at nalı kesitli, dalgalı duvarlar, kazma izleri ve gömülü taşlar,
## kandil oyukları, yontulmamış kütük destekler ve tavan tahtaları, gün ışığı sızan ahşap kasalı kuyu, Bizans'ın karşı lağım
## odası (surun temel taşları, su tası ve nohutlu davulla dinleme köşesi). Çarpışma Bölüm 10L'deki kutular; class_name YOK.
const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const DOKU := "res://assets/art/desen/lagim.webp"

const KOD := """shader_type spatial;
uniform sampler2D doku : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 koyu : source_color = vec3(0.31, 0.225, 0.155);
uniform vec3 acik : source_color = vec3(0.67, 0.54, 0.385);
uniform vec3 kizil : source_color = vec3(0.70, 0.56, 0.43);
uniform float guc = 1.0;
uniform vec4 gedik = vec4(0.0);      // yan duvarda açılan delik: x yanı (±1), y, z, 1 = açık
varying vec3 dp; varying vec3 dn;
void vertex() { dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; dn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec3 n = normalize(dn) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w = pow(abs(n), vec3(6.0)); w /= (w.x + w.y + w.z);
	vec2 ux = vec2(dp.z, -dp.y) * 0.5, uy = dp.xz * 0.5 + 0.37, uz = vec2(dp.x, -dp.y) * 0.5 + 0.71;
	vec3 t = texture(doku, ux).rgb * w.x + texture(doku, uy).rgb * w.y + texture(doku, uz).rgb * w.z;
	vec2 b = texture(doku, dp.zx * 0.11 + dp.y * 0.07).rg;
	if (gedik.w > 0.5 && dp.x * gedik.x > 0.6 && length(vec2((dp.y - gedik.y) / 0.80, (dp.z - gedik.z) / 0.74)) < 0.90 + (t.r - 0.5) * 0.9) discard;
	vec3 nx = texture(nrm, ux).xyz * 2.0 - 1.0, ny = texture(nrm, uy).xyz * 2.0 - 1.0, nz = texture(nrm, uz).xyz * 2.0 - 1.0;
	// doku yönleri: x yüzü (z, -y), y yüzü (x, z), z yüzü (x, -y); yeşil kanal yukarı
	vec3 e = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
	n = normalize(n + e * 1.25 * guc);
	float ton = clamp((t.r - 0.5) * 1.5 + 0.5 + (b.r - 0.5) * 0.9, 0.0, 1.0);
	vec3 c = mix(koyu, acik, ton);
	c = mix(c, c * kizil / max(max(kizil.r, kizil.g), 0.001) * 1.15, clamp((t.g - 0.46) * 1.6 + (b.g - 0.5) * 1.1, 0.0, 0.60));
	c *= mix(0.45, 1.05, t.b);
	c *= COLOR.r;                             // değme ve oyuk gölgesi
	c = mix(c, vec3(0.012, 0.010, 0.009), COLOR.g);      // kandil isi
	ALBEDO = c;
	float nem = COLOR.b * smoothstep(0.35, 0.65, b.r);
	ALBEDO *= 1.0 - 0.35 * nem;
	ROUGHNESS = mix(0.96, 0.42, nem); SPECULAR = mix(0.18, 0.5, nem);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
"""
static var _mal: ShaderMaterial
static var _nz: FastNoiseLite


static func acik() -> bool:
	return load("res://scripts/level/buro_model.gd").acik() and ResourceLoader.exists(DOKU)


static func mat() -> ShaderMaterial:
	if _mal == null:
		var sh := Shader.new()
		sh.code = KOD
		_mal = ShaderMaterial.new()
		_mal.shader = sh
		_mal.set_shader_parameter("doku", load(DOKU))
		_mal.set_shader_parameter("nrm", load("res://assets/art/desen/lagim_n.webp"))
	return _mal


static func _g(p: Vector3, sik := 1.0) -> float:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.seed = 1453
		_nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_nz.frequency = 0.55
		_nz.fractal_octaves = 3
		_nz.fractal_gain = 0.5
	return _nz.get_noise_3dv(p * sik)


# ---------------------------------------------------------------- yüzey ağı

## yer(u, v) -> Vector3, renk(p, u, v) -> Color (r: gölge, g: is, b: nem); normaller sonlu farktan (parçalar dikişsiz birleşir)
static func _ag(parent: Node3D, nu: int, nv: int, yer: Callable, renk: Callable, ad: String, delik := Callable(), ters := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := 0.004
	for i in nu + 1:
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var p: Vector3 = yer.call(u, v)
			var a: Vector3 = (yer.call(u + e, v) as Vector3) - (yer.call(u - e, v) as Vector3)
			var b: Vector3 = (yer.call(u, v + e) as Vector3) - (yer.call(u, v - e) as Vector3)
			var n := (a.cross(b) if ters else b.cross(a)).normalized()
			if n.length_squared() < 0.5:      # yelpaze ortası: komşusunun yönü
				a = (yer.call(u + e, v + 0.04) as Vector3) - (yer.call(u - e, v + 0.04) as Vector3)
				b = (yer.call(u, v + 0.05) as Vector3) - (yer.call(u, v + 0.03) as Vector3)
				n = (a.cross(b) if ters else b.cross(a)).normalized()
			st.set_color(renk.call(p, u, v))
			st.set_normal(n if n.length_squared() > 0.5 else Vector3.UP)
			st.add_vertex(p)
	for i in nu:
		for j in nv:
			if delik.is_valid() and delik.call((i + 0.5) / nu, (j + 0.5) / nv):
				continue
			var k := i * (nv + 1) + j
			for q: int in ([k, k + 1, k + nv + 2, k, k + nv + 2, k + nv + 1] if ters else [k, k + nv + 2, k + 1, k, k + nv + 1, k + nv + 2]):
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = mat()
	mi.set_meta("no_walk", true)
	mi.set_meta("birlesik", true)      # içi boş kabuk: görüş denetimi kutusuna değil üçgenlerine bakar
	parent.add_child(mi)
	return mi


## At nalı kesit: t 0 (sol dip) → 1 (sağ dip); en: yarı en, h: yükseklik
static func _kesit(t: float, en: float, h: float) -> Vector2:
	var a := PI * (1.0 - t)
	var c := cos(a)
	var s := maxf(sin(a), 0.0)
	return Vector2(en * signf(c) * pow(absf(c), 0.42), h * pow(s, 0.50) - 0.03)


## Kandil oyukları: tünelin sol/sağ duvarında, desteklerin arasında (z, yan)
static func _oyuk(p: Vector3, oyuklar: Array) -> float:
	var d := 0.0
	for o: Vector3 in oyuklar:
		var q := p - o
		var r := Vector2(q.z / 0.17, (q.y - 0.05) / (0.21 if q.y > 0.05 else 0.16)).length()
		if q.x * signf(o.x) > -0.4:
			d = maxf(d, 1.0 - smoothstep(0.62, 1.05, r))
	return d


## Tünel gövdesi: z0 → z1 (z1 < z0), eksen x = 0. Kapalı ağ, içeriden görünür
static func govde(parent: Node3D, z0: float, z1: float, en: float, h: float, oyuklar: Array = [], guc := 1.0) -> void:
	var nv := maxi(4, int((z0 - z1) / (0.09 if not oyuklar.is_empty() else 0.17)))
	var yer := func(u: float, v: float) -> Vector3:
		var z := lerpf(z0, z1, v)
		var k := _kesit(clampf(u, 0.0, 1.0), en, h)
		var p := Vector3(k.x, k.y, z)
		var dis := Vector3(k.x / en, (k.y - 0.9) / h * 0.9, 0).normalized()
		p += dis * (guc * (_g(p) * 0.13 + _g(p + Vector3(7, 3, 1), 3.4) * 0.035) + 0.02)
		p += Vector3(signf(k.x) * 0.24, 0, 0) * _oyuk(p, oyuklar)
		return p
	var renk := func(p: Vector3, _u: float, _v: float) -> Color:
		var g := lerpf(0.42, 1.0, smoothstep(0.0, 0.40, p.y)) * lerpf(1.0, 0.70, smoothstep(1.9, h, p.y))
		var is_ := 0.0
		var oy := 0.0
		for o: Vector3 in oyuklar:
			if signf(p.x) == signf(o.x):
				var q := p - o
				var yu := q.y - 0.12
				is_ = maxf(is_, exp(-pow(q.z / (0.07 + 0.09 * maxf(yu, 0.0)), 2.0)) * smoothstep(-0.02, 0.10, yu) * (1.0 - smoothstep(0.35, 1.0, yu)) * 0.88)
		oy = _oyuk(p, oyuklar)
		return Color(g * (1.0 - 0.30 * oy), is_, clampf(_g(p, 0.6) * 2.0 + 0.2, 0.0, 1.0) * (1.0 - smoothstep(0.5, 1.6, p.y)))
	_ag(parent, 46, nv, yer, renk, "LagimGovde")


## Zeminin (x, z) noktasındaki yüksekliği (yere konan eşya buna oturur)
static func zemin_y(x: float, z: float, kenar := 1.25) -> float:
	var k := smoothstep(kenar * 0.58, kenar, absf(x))
	return 0.006 + _g(Vector3(x, 0, z), 2.6) * 0.022 + k * (0.10 + _g(Vector3(x, 5, z), 1.7) * 0.10)


## Zemin: ortası çiğnenmiş, kenarı döküntülü toprak
static func zemin(parent: Node3D, x0: float, x1: float, z0: float, z1: float, kenar := 1.25) -> void:
	var yer := func(u: float, v: float) -> Vector3:
		var x := lerpf(x0, x1, u)
		var z := lerpf(z0, z1, v)
		return Vector3(x, zemin_y(x, z, kenar), z)
	var renk := func(p: Vector3, _u: float, _v: float) -> Color:
		return Color(lerpf(0.80, 0.45, smoothstep(kenar * 0.75, kenar * 1.05, absf(p.x))), 0.0, clampf(0.35 + _g(p, 0.7) * 1.8, 0.0, 1.0))
	_ag(parent, maxi(8, int((x1 - x0) / 0.12)), maxi(4, int(absf(z1 - z0) / 0.14)), yer, renk, "LagimZemin", Callable(), true)


## Kütük: hafif eğri, budaklı; Props'un ağaç dokusuyla
static func kutuk(parent: Node3D, a: Vector3, b: Vector3, r: float, renk := Color("7d5c3a")) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var m := Props.cyl(parent, r * 1.06, a.distance_to(b), Vector3.ZERO, renk, Vector3.ZERO, 14, r * 0.94)
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


## Destek takımı: iki dikme, taşıyıcı kütük, takozlar, üstünde boydan boya tavan tahtaları (düğüm tabanı y = 0)
static func destek(s: Node3D, z: float, tohum: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum * 31 + 7
	for t: float in [-1.0, 1.0]:
		var e := r.randf_range(-0.03, 0.05)
		kutuk(s, Vector3(t * (1.03 + e), -0.05, z + r.randf_range(-0.03, 0.03)), Vector3(t * 0.99, 2.12, z), 0.088 + r.randf() * 0.014, Color("7d5c3a").darkened(r.randf() * 0.18))
		Props.box(s, Vector3(0.20, 0.05, 0.16), Vector3(t * 0.98, 2.145, z), Color("93703f"), Vector3(r.randf_range(-4, 4), r.randf_range(-12, 12), t * 5))
		kutuk(s, Vector3(t * 0.99, 1.74, z), Vector3(t * 0.62, 2.16, z), 0.042, Color("6d4e30"))
	kutuk(s, Vector3(-1.22, 2.255 + r.randf_range(-0.02, 0.02), z), Vector3(1.22, 2.255 + r.randf_range(-0.02, 0.02), z + r.randf_range(-0.03, 0.03)), 0.095, Color("735234"))
	var l: Array = []
	for k in 6:
		var x := -0.78 + k * 0.31 + r.randf_range(-0.03, 0.03)
		l.append([Vector3(0.20 + r.randf() * 0.07, 0.034, 1.30 + r.randf() * 0.5), Vector3(x, 2.375 - 0.10 * x * x, z + r.randf_range(-0.12, 0.12)), Color("7a5a38").darkened(r.randf() * 0.30),
			Vector3(r.randf_range(-1.5, 1.5), r.randf_range(-3, 3), -x * 9.0)])
	Mutfak.kalaslar(s, l)


## Kandil: yassı toprak yağ kandili, fitil, alev; ışığı istenirse
static func kandil(parent: Node3D, p: Vector3, yaw: float, isik := 1.0, menzil := 4.2) -> void:
	var o := Ofis.new()
	var B := Basis(Vector3.UP, yaw)
	var kil := Color("8a4e2e")
	o.torna(Transform3D(B, p), [[0.0, 0.0], [0.030, 0.0], [0.050, 0.014], [0.052, 0.024], [0.040, 0.036], [0.020, 0.040], [0.016, 0.036], [0.0, 0.034]], kil, 18)
	o.torna(Transform3D(B * Basis(Vector3.BACK, -1.25), p + B * Vector3(0.036, 0.018, 0)), [[0.017, 0.0], [0.014, 0.030], [0.008, 0.036]], kil.darkened(0.25), 10)
	o.boru(p + B * Vector3(-0.045, 0.012, 0), p + B * Vector3(-0.078, 0.034, 0), 0.007, kil, "mat", 7)
	o.kur(parent)
	alev(parent, p + B * Vector3(0.070, 0.036, 0), 1.0, isik, menzil)


static func alev(parent: Node3D, p: Vector3, k := 1.0, isik := 1.0, menzil := 4.2) -> OmniLight3D:
	var f := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.0, -0.004], [0.0062, 0.004], [0.0078, 0.012], [0.0058, 0.026], [0.0024, 0.041], [0.0, 0.050]]
	for a in prof.size() - 1:
		for i in 10:
			var t0 := TAU * i / 10.0
			var t1 := TAU * (i + 1) / 10.0
			var q := [Vector3(cos(t0) * prof[a][0], prof[a][1], sin(t0) * prof[a][0]), Vector3(cos(t1) * prof[a][0], prof[a][1], sin(t1) * prof[a][0]),
				Vector3(cos(t1) * prof[a + 1][0], prof[a + 1][1], sin(t1) * prof[a + 1][0]), Vector3(cos(t0) * prof[a + 1][0], prof[a + 1][1], sin(t0) * prof[a + 1][0])]
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[j])
	f.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.9, 1.25, 0.55)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	f.material_override = m
	f.position = p
	f.scale = Vector3.ONE * k
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(f)
	var h := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.42) * k
	h.mesh = qm
	h.material_override = Vfx._soft_mat(Color(1.0, 0.55, 0.20, 0.34), true)
	h.position = p + Vector3(0, 0.02, 0)
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(h)
	if isik <= 0.0:
		return null
	var l := OmniLight3D.new()
	l.name = "KandilIsik"
	l.set_meta("kandil_isigi", true)
	l.position = p + Vector3(0, 0.10, 0)
	l.light_color = Color("ffa650")
	l.light_energy = isik
	l.omni_range = menzil
	l.omni_attenuation = 1.25
	l.set_meta("guc", isik)
	parent.add_child(l)
	return l


## Işık titremesi: çağıran _process'ten; her kandil kendi yerinden faz alır
static func titret(kok: Node) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for l in kok.get_tree().get_nodes_in_group("lagim_kandil"):
		var f: float = l.get_meta("faz", 0.0)
		l.light_energy = l.get_meta("guc") * (1.0 + 0.09 * sin(t * 9.0 + f) + 0.07 * sin(t * 15.7 + f * 2.3) + 0.05 * sin(t * 3.1 + f))


static func _kaydet(kok: Node3D) -> void:
	for l in isiklar(kok):
		if not l.is_in_group("lagim_kandil"):
			l.add_to_group("lagim_kandil")
			l.set_meta("faz", l.position.z * 3.7 + l.position.x)


## Bir tünel bölümü: z0'dan SEG boyunca; tek sayılı bölümlerde oyukta kandil
static func bolum(tunel: Node3D, i: int, seg: float, z1 := INF, titrek := true) -> void:
	var z0 := -i * seg
	var zs := z0 - seg if z1 == INF else z1
	var yan := -1.0 if i % 4 < 2 else 1.0
	var oy: Array = [] if i % 2 == 1 or zs > z0 - 1.5 else [Vector3(yan * 1.22, 1.42, z0 - 0.42)]
	govde(tunel, z0, zs, 1.27, 2.47, oy)
	zemin(tunel, -1.42, 1.42, z0, zs)
	var r := RandomNumberGenerator.new()
	r.seed = 40 + i
	for o: Vector3 in oy:
		kandil(tunel, Vector3(o.x + yan * 0.09, o.y - 0.085, o.z), 0.0 if yan < 0.0 else PI, 1.15, 4.6)
	# sepeti kızakla çeken yol: iki kalas; diplerde dökülmüş kesek ve taş
	var l: Array = []
	for t: float in [-0.24, 0.24]:
		if r.randf() < 0.86:
			l.append([Vector3(0.20, 0.030, minf(seg, z0 - zs) - 0.10 + r.randf() * 0.12), Vector3(t + r.randf_range(-0.03, 0.03), 0.030, (z0 + zs) * 0.5), Color("6d5236").darkened(r.randf() * 0.30), Vector3(0, r.randf_range(-2.0, 2.0), r.randf_range(-2, 2))])
	Mutfak.kalaslar(tunel, l)
	var y: Array = []
	for k in 16:
		var s := -1.0 if r.randf() < 0.5 else 1.0
		y.append([Vector3(s * r.randf_range(0.72, 1.12), 0.03, lerpf(z0, zs, r.randf())), 0.03 + 0.11 * pow(r.randf(), 2.5), false])
	Moloz.serp(tunel, y, r, "LagimTas")
	if titrek:
		_kaydet(tunel)


## Tünelin kör ucu: at nalı kesitte dalgalı toprak. yon: +1 yüzü −z'ye (girişin ardı), −1 yüzü +z'ye (dip)
static func kapak(parent: Node3D, z: float, yon: float, en := 1.27, h := 2.47) -> void:
	var yer := func(u: float, v: float) -> Vector3:
		var q := _kesit(clampf(u, 0.0, 1.0), en + 0.26, h + 0.20)
		return Vector3(q.x * v, q.y * v, z + _g(Vector3(q.x * v, q.y * v, z), 1.5) * 0.12 + _g(Vector3(q.x * v, q.y * v, z + 8.0), 4.0) * 0.04 + yon * 0.04)
	_ag(parent, 40, 12, yer, func(p: Vector3, _u: float, v: float) -> Color: return Color(lerpf(0.42, 1.0, smoothstep(0.0, 0.5, p.y)) * lerpf(1.0, 0.6, smoothstep(0.75, 1.0, v)), 0.0, 0.4), "LagimKapak", Callable(), yon < 0.0)


## Kopan toprak parçası (yıkılan yüz, çöken tavan): kırık köşeli, toprak renkli
static func topak(parent: Node3D, boy: Vector3, p: Vector3, koyu := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Nature.rock(randi() % 5)      # yontma taş kalıbı kare kutu gibi duruyordu (21'deki toprağın örgüsü)
	m.material_override = mat_topak(koyu)
	m.scale = boy
	parent.add_child(m)
	m.global_position = p
	return m


static func mat_topak(koyu: float) -> StandardMaterial3D:
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color("86694a").darkened(koyu)
	mm.uv1_triplanar = true
	mm.uv1_scale = Vector3.ONE * 0.7
	mm.normal_enabled = true
	mm.normal_texture = load("res://assets/art/desen/lagim_n.webp")
	mm.roughness = 1.0
	return mm


## Gövdeyi direğe bağlayan halat: üç dolam, önde düğüm. c halkanın ortası, rx/rz yarı eksenleri
static func dolama(parent: Node3D, c: Vector3, rx: float, rz: float, dolam := 3) -> Node3D:
	var n := Node3D.new()
	n.position = c
	parent.add_child(n)
	var o := Ofis.new()
	var renk := Color("a88f60")
	for t in dolam:
		for i in 28:
			var a0 := TAU * i / 28.0
			var a1 := TAU * (i + 1) / 28.0
			var y0 := (t + i / 28.0) * 0.026 + 0.012 * sin(a0 * 2.0 + t)
			var y1 := (t + (i + 1) / 28.0) * 0.026 + 0.012 * sin(a1 * 2.0 + t)
			o.boru(Vector3(sin(a0) * rx, y0, cos(a0) * rz), Vector3(sin(a1) * rx, y1, cos(a1) * rz), 0.0125, renk.darkened(0.12 * (i % 2)), "mat", 7)
	o.boru(Vector3(0.03, -0.01, rz + 0.006), Vector3(-0.03, 0.09, rz + 0.012), 0.016, renk, "mat", 7)
	o.boru(Vector3(-0.02, 0.0, rz + 0.012), Vector3(-0.05, -0.13, rz + 0.010), 0.010, renk, "mat", 6)
	o.kur(n)
	return n


## Bölümün ışıkları: çağıran kendi titretir (21, 21o)
## İmle aranır: aynı düğüme eklenen ikinci kandilin adını motor değiştiriyor, adıyla arayınca yalnız ilki bulunuyordu
static func isiklar(kok: Node) -> Array:
	return kok.find_children("*", "OmniLight3D", true, false).filter(func(l: Node) -> bool: return l.has_meta("kandil_isigi"))


## Yan duvarda çökmüş gedik (baskın): kırık ağızlı koyu oyuk, dökülen toprak. yan: −1 sol
const TABAN_BOY := 3.4      # deliğin arkasındaki görünmeyen taban (m); tünelin zemini y 0
static func gedik(parent: Node3D, p: Vector3, yan := -1.0) -> void:
	var yer := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := 1.0 + _g(Vector3(cos(a) * 2.0, sin(a) * 2.0, 5.0), 1.4) * 0.35
		var de := v * v
		k *= 1.22
		# Dibi tünelin tabanıyla düz iner (huni gibi yükseliyordu: gelenin bacakları toprağın içinden geçiyor, havada görünüyordu)
		return p + Vector3(yan * (de * 0.85 + 0.06), sin(a) * 0.82 * k * (1.0 - 0.42 * v if sin(a) > 0.0 else 1.0), cos(a) * 0.76 * k * (1.0 - 0.42 * v))
	_ag(parent, 34, 8, yer, func(_p: Vector3, _u: float, v: float) -> Color: return Color(lerpf(0.75, 0.05, smoothstep(0.0, 0.7, v)), 0.0, 0.4), "Gedik").material_override = _iki_yuz()
	var dip := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.7)
	dip.mesh = q
	dip.position = p + Vector3(yan * 0.88, -0.2, 0)
	dip.rotation.y = -yan * PI * 0.5
	var km := StandardMaterial3D.new()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.albedo_color = Color("060403")
	dip.material_override = km
	parent.add_child(dip)
	# Deliğin arkasında basılacak yer: gelenler orada bekler, vurulup geri savrulan da dipsiz boşluğa düşmez (bağırarak kayboluyordu)
	var taban := StaticBody3D.new()
	taban.name = "GedikTaban"
	taban.set_meta("ground", true)
	var ts := CollisionShape3D.new()
	var tk := BoxShape3D.new()
	tk.size = Vector3(TABAN_BOY, 0.2, 1.8)
	ts.shape = tk
	taban.add_child(ts)
	taban.position = p + Vector3(yan * (0.2 + TABAN_BOY * 0.5), -p.y - 0.1, 0)
	parent.add_child(taban)
	mat().set_shader_parameter("gedik", Vector4(yan, p.y, p.z, 1.0))
	Moloz.dolgu(parent, Vector3(p.x - yan * 0.30, p.y - 1.0, p.z), 0.62, 0.34, Color("866545"), 30, 21)
	var r := RandomNumberGenerator.new()
	r.seed = 303
	var y: Array = []
	for k in 26:
		y.append([Vector3(p.x - yan * (0.10 + 0.95 * pow(r.randf(), 1.5)), p.y - 0.97, p.z + r.randf_range(-1.0, 1.0)), 0.04 + 0.14 * pow(r.randf(), 2.0), false])
	Moloz.serp(parent, y, r, "GedikTas")


static var _temel: ShaderMaterial


## Toprağın içinden yeni çıkmış sur temeli: murç izli kireçtaşı, kenarlarına ve derzlerine toprak sıvanmış (taşlar yıkanmış
## gibi düz ve tertemizdi)
static func _temel_mat() -> ShaderMaterial:
	if _temel == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform sampler2D doku : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 yer;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	yer = abs(VERTEX) * 2.0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float yuk(vec2 p) { return dot(texture(doku, p).rgb, vec3(0.34, 0.5, 0.16)); }
void fragment() {
	vec3 a = abs(wn);
	vec2 p = a.y > a.x && a.y > a.z ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	float h = yuk(p / 0.9);
	float hx = yuk(p / 0.9 + vec2(0.006, 0.0)) - h;
	float hy = yuk(p / 0.9 + vec2(0.0, 0.006)) - h;
	vec2 g = texture(gurultu, p / 0.85).rg;
	vec2 g2 = texture(gurultu, p.yx / 0.27 + 0.3).rg;
	float orta = yer.x + yer.y + yer.z - max(yer.x, max(yer.y, yer.z)) - min(yer.x, min(yer.y, yer.z));
	float kenar = smoothstep(0.72, 1.02, orta);
	// değerler sRGB (isik.gd sonda doğrusala çevirir): doğrusal yazılınca taş kapkara lekeli, tuğla kan kırmızı duruyordu
	vec3 c = COLOR.rgb * (0.80 + 0.30 * smoothstep(0.05, 0.4, h)) * (0.92 + 0.16 * g2.x);
	float t = smoothstep(0.5, 0.74, g.x * 0.62 + g2.y * 0.3 + kenar * 0.3);
	vec3 toprak = vec3(0.47, 0.365, 0.260) * (0.84 + 0.32 * g2.x);
	ALBEDO = mix(c, toprak, t * 0.80);
	vec3 ux = a.x > a.z && a.x > a.y ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 uy = a.y > a.x && a.y > a.z ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn - (ux * hx + uy * hy) * 2.0), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
"""
		_temel = ShaderMaterial.new()
		_temel.shader = sh
		_temel.set_shader_parameter("doku", load(DOKU))
		_temel.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
	return _temel


## Kazı yüzü: oyuk, kazma yenikli toprak; dibinde yığın, küfe ve kürek. Düğümün z = +0,2'si yüzün önü
static func yuz(f: Node3D) -> void:
	var yer := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := v * 1.04
		var x := cos(a) * k
		var y := sin(a) * k
		x = clampf(signf(x) * pow(absf(x), 0.62) * 1.36, -1.42, 1.42)
		y = clampf(1.22 + signf(y) * pow(absf(y), 0.62) * 1.34, -0.05, 2.62)
		var d := Vector2(x / 1.3, (y - 1.2) / 1.3).length()
		var z := 0.16 - 0.30 * (1.0 - smoothstep(0.0, 1.05, d)) + _g(Vector3(x, y, 3.0), 2.2) * 0.10 + _g(Vector3(x, y, 9.0), 5.5) * 0.035 + 0.10 * smoothstep(0.7, 0.0, y)
		return Vector3(x, y, z)
	var renk := func(p: Vector3, _u: float, _v: float) -> Color:
		return Color(lerpf(0.55, 1.0, smoothstep(0.0, 0.5, p.y)) * lerpf(1.0, 0.72, smoothstep(0.95, 1.3, absf(p.x))), 0.0, 0.5)
	_ag(f, 44, 16, yer, renk, "LagimYuz")
	var r := RandomNumberGenerator.new()
	r.seed = 99
	Moloz.dolgu(f, Vector3(-0.42, 0.0, 0.46), 0.42, 0.26, Color("866545"), 26, 4)
	Moloz.dolgu(f, Vector3(0.36, 0.0, 0.36), 0.36, 0.17, Color("866545"), 20, 8)
	var y: Array = []
	for k in 30:
		y.append([Vector3(r.randf_range(-1.05, 1.05), 0.03, 0.34 + 0.75 * pow(r.randf(), 1.6)), 0.03 + 0.12 * pow(r.randf(), 2.0), false])
	Moloz.serp(f, y, r, "YuzTas")
	Mutfak.toprak_kufe(f, Vector3(-0.86, 0.0, 1.02), Vector3(0.44, 0.40, 0.44), 0.4, Color("866545"), 5)
	# kürek: saplı, yığına saplanmış
	kutuk(f, Vector3(-0.50, 0.22, 0.52), Vector3(-0.86, 1.18, 0.30), 0.017, Color("a07a4a"))
	var o := Ofis.new()
	o.kutu(Transform3D(Basis(Vector3(0.93, 0.35, 0).normalized(), Vector3(-0.34, 0.92, -0.21).normalized(), Vector3(0, 0.2, 0.98).normalized()).orthonormalized(), Vector3(-0.45, 0.13, 0.55)), Vector3(0.18, 0.24, 0.012), 0.004, Color("4c4a48"), "parlak")
	o.kur(f)


## Kazma vuruşu: yüzden kopan kesekler (düşer, iki kez seker, kalır)
static func kesek(parent: Node3D, p: Vector3, adet := 9) -> void:
	if Stage.fast():
		return
	var kap := Node3D.new()
	parent.add_child(kap)
	var mal: Array = [mat_topak(0.05), mat_topak(0.21), mat_topak(0.37)]
	for k in adet:
		var m := MeshInstance3D.new()
		m.mesh = Nature.rock(k % 5)      # düz boyalı küptü
		m.material_override = mal[k % 3]
		var b := randf_range(0.05, 0.15) * (1.0 if k % 3 else 0.6)
		m.basis = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3(b, b * 0.8, b * 0.9))
		m.position = p + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), 0.0)
		kap.add_child(m)
		var hedef := Vector3(p.x + randf_range(-0.7, 0.7), b * 0.35, p.z + randf_range(0.35, 1.3))
		var h0 := m.position
		var sure := randf_range(0.42, 0.62)
		var tw := m.create_tween()
		tw.tween_interval(0.12 + randf() * 0.35)
		tw.tween_method(func(t: float) -> void:
			var yy := lerpf(h0.y, hedef.y, t * t) + 0.12 * sin(PI * minf(t * 1.4, 1.0))
			m.position = Vector3(lerpf(h0.x, hedef.x, t), maxf(yy, hedef.y), lerpf(h0.z, hedef.z, t))
			m.rotation = Vector3(2.7, 1.5, 2.1) * (t - 0.3 * t * t), 0.0, 1.0, sure)      # dönüş yalnız ilerlemeden: kare hızı değiştirmesin
		tw.tween_method(func(t: float) -> void: m.position = hedef + Vector3(0.0, 0.07 * sin(PI * t), 0.05 * t), 0.0, 1.0, 0.18)
	kap.get_tree().create_timer(9.0, false).timeout.connect(kap.queue_free)


# ---------------------------------------------------------------- kuyu

## uz: kuyunun z boyu (ağız z 0); kufe_z: halattaki küfenin yeri (INF: orta)
static func kuyu(s: Node3D, uz := 3.0, kufe := true, agiz_k := 1.0) -> void:
	mat().set_shader_parameter("gedik", Vector4.ZERO)      # ortak malzeme: önceki bölümün deliği kalmasın
	var ek := uz - 3.0
	# toprak kuyu: dört yan, yukarı doğru daralmadan; önü (z 0) tünelin ağzı
	var yer := func(u: float, v: float) -> Vector3:
		var a := u * TAU + PI * 0.25
		var c := Vector2(cos(a), sin(a))
		var k := 1.0 / pow(pow(absf(c.x), 6.0) + pow(absf(c.y), 6.0), 1.0 / 6.0)
		var p := Vector3(c.x * k * 1.27, v * 6.4 - 0.05, 1.46 + ek * 0.5 + c.y * k * (1.48 + ek * 0.5))
		var d := Vector3(c.x, 0, c.y)
		return p + d * (_g(p) * 0.11 + _g(p + Vector3(7, 3, 1), 3.4) * 0.035 + 0.02)
	var renk := func(p: Vector3, _u: float, _v: float) -> Color:
		return Color(lerpf(0.45, 1.0, smoothstep(0.0, 0.5, p.y)), 0.0, clampf(0.5 + _g(p, 0.6) * 2.0, 0.0, 1.0) * (1.0 - smoothstep(1.0, 3.0, p.y)))
	var delik := func(u: float, v: float) -> bool:
		var p: Vector3 = yer.call(u, v)
		return p.z < 0.14 and p.y < 2.35 - 0.32 * pow(absf(p.x) / 1.2, 4.0) and absf(p.x) < 1.15
	_ag(s, 88, 58, yer, renk, "KuyuDuvar", delik, true)
	zemin(s, -1.45, 1.45, uz, 0.0)
	var agiz := func(u: float, v: float) -> Vector3:      # tünel ağzının çevresi
		var q := _kesit(clampf(u, 0.0, 1.0), 1.19 * agiz_k, 2.36 * agiz_k).lerp(_kesit(clampf(u, 0.0, 1.0), 1.60, 2.95), v)
		return Vector3(q.x, q.y, 0.03 + 0.05 * v + _g(Vector3(q.x, q.y, 22.0), 2.0) * 0.06)
	_ag(s, 40, 5, agiz, func(p: Vector3, _u: float, _v: float) -> Color: return Color(lerpf(0.45, 0.9, smoothstep(0.0, 0.5, p.y)), 0.0, 0.3), "KuyuAgiz").material_override = _iki_yuz()
	# ahşap kasa: köşe dikmeleri, metrede bir çember, arkada kaplama tahtaları
	for x: float in [-1.10, 1.10]:
		for z: float in [0.16, uz - 0.28]:
			kutuk(s, Vector3(x, -0.05, z), Vector3(x, 6.3, z), 0.075, Color("6d4e30"))
	var l: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for k in 5:
		var y := 2.62 + k * 0.92 if k > 0 else 2.50
		for x: float in [-1.12, 1.12]:
			l.append([Vector3(0.09, 0.15, uz - 0.28), Vector3(x, y, 1.45 + ek * 0.5), Color("7a5a38").darkened(r.randf() * 0.25)])
		for z: float in [0.12, uz - 0.22]:
			l.append([Vector3(2.36, 0.15, 0.09), Vector3(0, y + 0.02, z), Color("7a5a38").darkened(r.randf() * 0.25)])
	for k in 12:
		l.append([Vector3(0.17 + r.randf() * 0.03, 2.45 + r.randf() * 0.5, 0.028), Vector3(-1.02 + k * 0.186, 1.22, uz - 0.16), Color("6d5236").darkened(r.randf() * 0.35), Vector3(0, 0, r.randf_range(-1, 1))])
	Mutfak.kalaslar(s, l)
	# merdiven (arka duvarda), halat ve toprak küfesi, yukarıda çıkrık kütüğü
	for x: float in [-0.92, -0.46]:
		kutuk(s, Vector3(x, 0.0, uz - 0.48), Vector3(x + 0.02, 6.3, uz - 0.30), 0.030, Color("8a6844"))
	for k in 18:
		var y := 0.30 + k * 0.34
		kutuk(s, Vector3(-0.95, y, uz - 0.48 + 0.0286 * y), Vector3(-0.42, y + 0.01, uz - 0.48 + 0.0286 * y), 0.017, Color("9a7850"))
	kutuk(s, Vector3(-1.25, 6.05, 1.75 + ek * 0.5), Vector3(1.25, 6.05, 1.75 + ek * 0.5), 0.09, Color("6d4e30"))
	var o := Ofis.new()
	if not kufe:      # boş halat yukarıda sallanır
		o.boru(Vector3(0.62, 6.05, 1.75 + ek * 0.5), Vector3(0.64, 2.9, 1.80 + ek * 0.5), 0.013, Color("b09a6c"), "mat", 7)
		o.kur(s)
	else:
		_kufe_halat(s, o, ek)
	_gun(s, ek)


static func _kufe_halat(s: Node3D, o: Ofis, ek: float) -> void:
	o.boru(Vector3(0.62, 6.05, 1.75 + ek * 0.5), Vector3(0.62, 0.98, 1.95 + ek * 0.5), 0.013, Color("b09a6c"), "mat", 7)
	for t: float in [-1.0, 1.0]:
		o.boru(Vector3(0.62, 0.98, 1.95 + ek * 0.5), Vector3(0.62 + t * 0.20, 0.42, 1.95 + ek * 0.5), 0.010, Color("b09a6c"), "mat", 6)
	o.kur(s)
	Mutfak.toprak_kufe(s, Vector3(0.62, 0.03, 1.95 + ek * 0.5), Vector3(0.52, 0.44, 0.52), 0.3, Color("866545"), 9)


## Kuyunun ağzındaki gün: guc 1 öğle, 0 gece (gök levhası laciverte döner, huzmeler ve göğün ışığı söner). Açık dünyanın gün
## akışı "kuyu_agzi" kümesindeki düğümlere yazar
static func gun_gucu(agiz: Node3D, guc: float) -> void:
	var k := clampf(guc, 0.0, 1.0)
	var gm := (agiz.get_node("Gok") as MeshInstance3D).material_override as StandardMaterial3D
	gm.albedo_color = Color(0.035, 0.05, 0.10).lerp(Color(1.15, 1.35, 1.6), k)
	(agiz.get_node("Isik") as OmniLight3D).light_energy = 1.5 * maxf(k, 0.04)
	for c in agiz.get_children():
		if c.has_meta("huzme"):
			var mi := c as MeshInstance3D
			var r: Color = c.get_meta("huzme")
			mi.visible = k > 0.05
			(mi.material_override as ShaderMaterial).set_shader_parameter("renk", Color(r.r, r.g, r.b, r.a * k))


static func _gun(kok: Node3D, ek: float) -> void:
	var s := Node3D.new()
	s.name = "KuyuAgzi"
	s.add_to_group("kuyu_agzi")
	kok.add_child(s)
	# gökyüzü: kuyunun ağzı; ışık huzmesi ve toz
	var g := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.2, 3.4 + ek)
	g.mesh = qm
	g.position = Vector3(0, 6.45, 1.46 + ek * 0.5)
	g.rotation.x = PI * 0.5
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.15, 1.35, 1.6)
	gm.disable_fog = true
	g.material_override = gm
	g.name = "Gok"
	s.add_child(g)
	_huzme(s, Vector3(0.05, 6.3, 1.40 + ek * 0.5), 0.55, 1.25, 6.2, Color(1.0, 0.86, 0.62, 0.16))
	_huzme(s, Vector3(0.15, 6.3, 1.30 + ek * 0.5), 0.28, 0.70, 6.2, Color(1.0, 0.90, 0.70, 0.14))
	var tz := Vfx.motes(s, Vector3(0.9, 2.4, 1.0), 70, Color(1.0, 0.9, 0.7, 0.55))
	tz.position = Vector3(0, 2.3, 1.4 + ek * 0.5)
	var gi := OmniLight3D.new()      # göğün yumuşak payı: kuyunun üst duvarları
	gi.position = Vector3(0, 4.9, 1.45 + ek * 0.5)
	gi.light_color = Color("cfe0f2")
	gi.light_energy = 1.5
	gi.omni_range = 4.6
	gi.name = "Isik"
	s.add_child(gi)


## Işık huzmesi: kenarı eriyen eklemeli koni
static func _huzme(parent: Node3D, ust: Vector3, r0: float, r1: float, boy: float, renk: Color) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = boy
	c.radial_segments = 28
	c.cap_top = false
	c.cap_bottom = false
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 renk : source_color;
void fragment() {
	float k = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.4);
	ALBEDO = renk.rgb; ALPHA = renk.a * k * smoothstep(1.0, 0.55, UV.y * 2.0) * smoothstep(0.0, 0.06, UV.y * 2.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("renk", renk)
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = ust - Vector3(0, boy * 0.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("huzme", renk)
	parent.add_child(mi)


# ---------------------------------------------------------------- karşı lağım (Bizans)

## Oda: ch zemin ortası; 4,7 m eninde, 4,9 m derinliğinde (ön: +z tünele açılan gedik). Lambanın düğümünü döndürür
static func oda(s: Node3D, ch: Vector3) -> OmniLight3D:
	var k := Node3D.new()
	k.name = "KarsiLagim"
	k.position = ch
	s.add_child(k)
	var EN := 2.42
	var H := 2.72
	var ZA := -2.42      # arka
	var ZO := 2.50       # ön
	# gövde: enine at nalı
	var yer := func(u: float, v: float) -> Vector3:
		var z := lerpf(ZO, ZA, v)
		var q := _kesit(clampf(u, 0.0, 1.0), EN, H)
		var p := Vector3(q.x, q.y, z)
		var dis := Vector3(q.x / EN, (q.y - 0.9) / H, 0).normalized()
		return p + dis * (_g(p + ch) * 0.16 + _g(p + ch, 3.1) * 0.04 + 0.03)
	var renk := func(p: Vector3, _u: float, v: float) -> Color:
		var ko := minf(v, 1.0 - v) * 4.9
		return Color(lerpf(0.42, 1.0, smoothstep(0.0, 0.45, p.y)) * lerpf(0.55, 1.0, smoothstep(0.0, 0.45, ko)) * lerpf(1.0, 0.75, smoothstep(2.0, H, p.y)), 0.0, clampf(0.4 + _g(p, 0.6) * 2.0, 0.0, 1.0) * (1.0 - smoothstep(0.4, 1.5, p.y)))
	# sağ duvarda Bizans galerisinin karanlık ağzı
	var delik := func(u: float, v: float) -> bool:
		var p: Vector3 = yer.call(u, v)
		return p.x > 1.4 and p.y < 1.92 and absf(p.z - 0.35) < 0.62
	_ag(k, 58, 34, yer, renk, "OdaGovde", delik)
	zemin(k, -2.62, 2.62, ZO, ZA, 2.45)
	# arka yüz
	var arka := func(u: float, v: float) -> Vector3:
		var q := _kesit(clampf(u, 0.0, 1.0), EN + 0.16, H + 0.14)
		var x := q.x * v
		var y := q.y * v
		return Vector3(x, y, ZA + _g(Vector3(x, y, 4.0), 1.3) * 0.14 + _g(Vector3(x, y, 8.0), 4.0) * 0.04 + 0.05)
	_ag(k, 44, 14, arka, func(p: Vector3, _u: float, v: float) -> Color: return Color(lerpf(0.42, 1.0, smoothstep(0.0, 0.5, p.y)) * lerpf(1.0, 0.6, smoothstep(0.75, 1.0, v)), 0.0, 0.4), "OdaArka", Callable(), true)
	# ön yüz: tünelin açtığı gedik (kırık kenarlı halka)
	var on := func(u: float, v: float) -> Vector3:
		var t := clampf(u, 0.0, 1.0)
		var a := _kesit(t, 1.10 + _g(Vector3(t * 6.0, 0, 2), 2.0) * 0.16, 2.26 + _g(Vector3(t * 6.0, 5, 2), 2.0) * 0.18)
		var b := _kesit(t, EN + 0.16, H + 0.14)
		var q := a.lerp(b, v)
		return Vector3(q.x, q.y, ZO - 0.16 * (1.0 - v) + _g(Vector3(q.x, q.y, 14.0), 1.8) * 0.10)
	var on_mi := _ag(k, 44, 9, on, func(p: Vector3, _u: float, v: float) -> Color: return Color(lerpf(0.42, 0.9, smoothstep(0.0, 0.5, p.y)) * lerpf(1.0, 0.65, v), 0.0, 0.3), "OdaOn")
	on_mi.material_override = _iki_yuz()
	# karanlık galeri: x yönünde kısa kol, ağzında ahşap kasa
	var gl := Node3D.new()
	gl.position = Vector3(2.05, 0, 0.35)
	gl.rotation.y = -PI * 0.5
	k.add_child(gl)
	govde(gl, 0.0, -2.6, 0.74, 1.95, [], 0.6)
	zemin(gl, -0.8, 0.8, 0.0, -2.6, 0.8)
	var kara := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.8, 2.3)
	kara.mesh = qm
	kara.position = Vector3(0, 1.0, -2.5)
	var km := StandardMaterial3D.new()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.albedo_color = Color("060403")
	kara.material_override = km
	gl.add_child(kara)
	for t: float in [-1.0, 1.0]:
		kutuk(gl, Vector3(t * 0.62, -0.05, -0.02), Vector3(t * 0.60, 1.82, -0.02), 0.070, Color("6d4e30"))
	kutuk(gl, Vector3(-0.80, 1.88, -0.02), Vector3(0.80, 1.90, -0.02), 0.075, Color("735234"))
	# surun temeli: arka duvarın solunda açığa çıkmış iri kesme taşlar, arasında tuğla hatıl
	var bl: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 447
	var y := 0.0
	var uc := 9.0      # alttaki sıranın bittiği yer: üstteki taş onu aşmaz (en üst taş boşlukta asılıydı)
	for sira in 5:
		if sira == 2:
			for tk in 3:      # üç sıra tuğla
				var x := -2.42
				while x < minf(-0.62 + r.randf_range(-0.2, 0.1), uc - 0.36):
					bl.append([Vector3(x + 0.17, y, ZA + 0.15 + r.randf_range(-0.015, 0.015)), Vector3(0.335, 0.045, 0.34), 0.0, Color("9a5a42").darkened(r.randf() * 0.25)])
					x += 0.35
				y += 0.062
			continue
		var hh := 0.42 if sira < 2 else 0.36
		var xx := -2.50 - (0.28 if sira % 2 == 1 else 0.0)
		var son := -0.40 - 0.24 * absf(sira - 1.5) + r.randf_range(-0.15, 0.15)
		while xx < son:
			var ww := minf(r.randf_range(0.52, 0.78), uc - xx - 0.03)
			if ww < 0.24:
				break
			bl.append([Vector3(xx + ww * 0.5, y, ZA + 0.12 + r.randf_range(-0.03, 0.03)), Vector3(ww - 0.018, hh - 0.015, 0.40), r.randf_range(-1.0, 1.0), Color("a89c86").darkened(r.randf() * 0.22)])
			xx += ww
		uc = xx
		y += hh
	Moloz.blok(k, bl, "SurTemeli")
	for n in k.get_children():
		if n is MultiMeshInstance3D and String(n.name).begins_with("SurTemeli"):
			(n as MultiMeshInstance3D).material_override = _temel_mat()
	# ahşap iskelet: iki takım büyük destek
	for z: float in [1.35, -1.05]:
		for t: float in [-1.0, 1.0]:
			kutuk(k, Vector3(t * 2.02, -0.05, z), Vector3(t * 1.96, 2.28, z), 0.105, Color("7d5c3a").darkened(0.05 * (t + 1.0)))
			kutuk(k, Vector3(t * 1.96, 1.70, z), Vector3(t * 1.42, 2.36, z), 0.055, Color("6d4e30"))
		kutuk(k, Vector3(-2.25, 2.42, z), Vector3(2.25, 2.44, z + 0.04), 0.115, Color("735234"))
	var l: Array = []
	for q in 9:
		l.append([Vector3(0.24 + r.randf() * 0.08, 0.038, 3.1 + r.randf() * 0.7), Vector3(-1.60 + q * 0.40, 2.565 - 0.018 * pow(q - 4.0, 2.0) * 0.5, 0.15 + r.randf_range(-0.15, 0.15)), Color("7a5a38").darkened(r.randf() * 0.3), Vector3(0, r.randf_range(-2, 2), -(q - 4.0) * 1.2)])
	Mutfak.kalaslar(k, l)
	# dinleme köşesi (sağ arka): fıçının üstünde su tası, yerde nohutlu davul; Bizans lağımcıları kazmayı böyle duyardı
	Mutfak.fici(k, Vector3(1.86, 0, -1.62), 0.3, 0.86)
	var o := Ofis.new()
	var U := Vector3(1.86, 0.0, -1.62)
	var fy := 0.80
	o.torna(Transform3D(Basis(), U + Vector3(0, fy, 0)), [[0.0, 0.0], [0.07, 0.0], [0.15, 0.05], [0.185, 0.095], [0.178, 0.097], [0.145, 0.058], [0.0, 0.030]], Color("b07a3a"), 26, "parlak")
	o.torna(Transform3D(Basis(), U + Vector3(0, fy + 0.074, 0)), [[0.160, 0.0], [0.0, 0.0005]], Color("2c3a3c"), 26, "parlak")
	var D := Vector3(1.28, 0.0, -1.95)
	o.torna(Transform3D(Basis(), D), [[0.0, 0.0], [0.24, 0.0], [0.245, 0.02], [0.245, 0.30], [0.24, 0.32], [0.225, 0.325]], Color("8a3a26"), 26, "parlak")
	o.torna(Transform3D(Basis(), D + Vector3(0, 0.318, 0)), [[0.235, 0.0], [0.0, 0.004]], Color("d8c49a"), 26)
	for q in 12:
		var a := TAU * q / 12.0
		var a2 := a + TAU / 24.0
		o.boru(D + Vector3(cos(a) * 0.250, 0.31, sin(a) * 0.250), D + Vector3(cos(a2) * 0.250, 0.02, sin(a2) * 0.250), 0.004, Color("d8c49a"), "mat", 4)
	for q in 34:
		var rr := 0.17 * sqrt(r.randf())
		var a := r.randf() * TAU
		o.torna(Transform3D(Basis(), D + Vector3(cos(a) * rr, 0.320, sin(a) * rr)), [[0.0, 0.0], [0.0075, 0.004], [0.0075, 0.010], [0.0, 0.015]], Color("d9b56a").darkened(r.randf() * 0.2), 7)
	# duvara dayalı kazma ve kürekler
	var hazir := Mutfak.acik() and EsyaModel.var_mi("esya_kazma") and EsyaModel.var_mi("esya_kurek")
	if hazir:
		preload("res://scripts/level/tahta_kurek.gd").kur(k, Vector3(-1.94, 0.0, -0.48), 90.0, Vector3(-9.5, 0, 0), 1.42)
		for q: int in [0, 2]:
			Mutfak.esya(k, "esya_kazma", Vector3(-1.98 + q * 0.06, 0.0, -0.18 - q * 0.3), Vector3.ONE * (1.12 + 0.05 * q), 90.0 + 14.0 * (q - 1),
				{"k": Vector3(0, 1, 0), "ana": "y", "egim": Vector3(-8.5, 0, 3.0 * (q - 1))})      # duvara yaslanır (yana, boşluğa eğikti)
	for q in (0 if hazir else 3):
		var a := Vector3(-2.05 + q * 0.22, 0.02, -0.30 - q * 0.20)
		var b := Vector3(-2.22 + q * 0.03, 1.12 + 0.06 * q, -0.42 - q * 0.20)
		o.boru(a, b, 0.017, Color("a07a4a"), "mat", 8)
		if q != 1:
			o.kutu(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.10), b + Vector3(0, -0.02, 0)), Vector3(0.44, 0.035, 0.040), 0.010, Color("5a5856"), "parlak")
		else:
			o.kutu(Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.12), b + Vector3(0, 0.08, 0)), Vector3(0.18, 0.24, 0.012), 0.004, Color("4c4a48"), "parlak")
	# asılı fener: demir kafes, içinde kandil
	var F := Vector3(0.0, 1.98, -0.98)
	o.kur(k)
	var fen := Node3D.new()      # fener kendi ışığını gölgelemesin
	k.add_child(fen)
	o.boru(Vector3(0, 2.33, -1.04), F + Vector3(0, 0.17, 0), 0.006, Color("2a2826"), "parlak", 6)
	o.torna(Transform3D(Basis(), F + Vector3(0, 0.10, 0)), [[0.095, 0.0], [0.060, 0.045], [0.014, 0.070], [0.0, 0.072]], Color("2e2b28"), 8, "parlak")
	o.torna(Transform3D(Basis(), F + Vector3(0, -0.13, 0)), [[0.0, 0.0], [0.090, 0.0], [0.090, 0.014], [0.0, 0.016]], Color("2e2b28"), 8, "parlak")
	for q in 8:
		var a := TAU * q / 8.0
		o.boru(F + Vector3(cos(a) * 0.084, -0.12, sin(a) * 0.084), F + Vector3(cos(a) * 0.084, 0.10, sin(a) * 0.084), 0.004, Color("2e2b28"), "parlak", 5)
	o.torna(Transform3D(Basis(), F + Vector3(0, -0.115, 0)), [[0.0, 0.0], [0.022, 0.0], [0.020, 0.075], [0.0, 0.078]], Color("e8d8b0"), 10)
	o.kur(fen)
	for m in fen.get_children():
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	alev(k, F + Vector3(0, -0.035, 0), 1.3, 0.0)
	var kd := U + Vector3(0.28, 0.0, 0.35)
	kandil(k, Vector3(kd.x, zemin_y(kd.x, kd.z, 2.45) - 0.004, kd.z), 2.6, 0.0)
	Mutfak.toprak_kufe(k, Vector3(-1.72, 0.0, 0.85), Vector3(0.52, 0.46, 0.52), 0.5, Color("866545"), 6)
	Mutfak.toprak_kufe(k, Vector3(-1.95, 0.0, 0.28), Vector3(0.48, 0.42, 0.48), 1.9, Color("866545"), 16)
	var ys: Array = []
	for q in 46:
		var sx := -1.0 if r.randf() < 0.5 else 1.0
		ys.append([Vector3(sx * r.randf_range(1.0, 2.15), 0.03, r.randf_range(-2.1, 2.2)), 0.03 + 0.12 * pow(r.randf(), 2.4), r.randf() < 0.12])
	for q in 26:      # gedikten içeri dökülen toprak
		ys.append([Vector3(r.randf_range(-1.05, 1.05), 0.03, 1.9 + r.randf_range(-0.7, 0.4)), 0.04 + 0.13 * pow(r.randf(), 2.0), false])
	Moloz.serp(k, ys, r, "OdaTas")
	var il := OmniLight3D.new()
	il.name = "KandilIsik"
	il.set_meta("kandil_isigi", true)
	il.position = F + Vector3(0, 0.02, 0.0)
	il.light_color = Color("ffb868")
	il.light_energy = 2.5
	il.omni_range = 6.4
	il.omni_attenuation = 1.1
	il.shadow_enabled = true
	il.shadow_bias = 0.06
	il.set_meta("guc", 2.5)
	k.add_child(il)
	_kaydet(k)
	return il


static func _iki_yuz() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = KOD.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("doku", load(DOKU))
	m.set_shader_parameter("nrm", load("res://assets/art/desen/lagim_n.webp"))
	return m


## Direkli toprak oda (21: sorgu odası): merkez (0,0,0), yarı en EN (x), yarı derinlik ZY (z). Direkler ve kirişler çağıranın yerinde
static func oda_govde(k: Node3D, EN: float, ZY: float, H: float) -> void:
	govde(k, ZY + 0.25, -ZY - 0.25, EN + 0.06, H)
	kapak(k, ZY, 1.0, EN, H)
	kapak(k, -ZY, -1.0, EN, H)
	zemin(k, -EN - 0.15, EN + 0.15, ZY + 0.1, -ZY - 0.1, EN)
	for z: float in [-ZY * 0.55, ZY * 0.55]:
		for t: float in [-1.0, 1.0]:
			kutuk(k, Vector3(t * (EN - 0.32), -0.05, z), Vector3(t * (EN - 0.36), H - 0.30, z), 0.10, Color("7d5c3a").darkened(0.06 * (t + 1.0)))
			kutuk(k, Vector3(t * (EN - 0.36), H - 0.90, z), Vector3(t * (EN - 0.95), H - 0.26, z), 0.052, Color("6d4e30"))
		kutuk(k, Vector3(-EN + 0.08, H - 0.18, z), Vector3(EN - 0.08, H - 0.17, z + 0.03), 0.115, Color("735234"))
	var r := RandomNumberGenerator.new()
	r.seed = 523
	var l: Array = []
	var n := int((EN * 2.0 - 1.4) / 0.42)
	for q in n:
		var x := -EN + 0.90 + q * 0.42
		l.append([Vector3(0.25 + r.randf() * 0.08, 0.038, ZY * 1.55 + r.randf() * 0.6), Vector3(x, H - 0.045 - 0.05 * pow(x / EN, 4.0), r.randf_range(-0.15, 0.15)), Color("7a5a38").darkened(r.randf() * 0.3), Vector3(0, r.randf_range(-1.6, 1.6), 0)])
	Mutfak.kalaslar(k, l)
	var y: Array = []
	for q in 60:
		var a := r.randf() * TAU
		y.append([Vector3(cos(a) * (EN - 0.25 - 0.5 * r.randf()), 0.03, sin(a) * (ZY - 0.2 - 0.5 * r.randf())), 0.03 + 0.12 * pow(r.randf(), 2.4), r.randf() < 0.1])
	Moloz.serp(k, y, r, "OdaTas")


## Sulh sofrası: buruşuk bez, yarılmış ekmek, peynir, zeytin, testi, ortada mum
static func sofra(s: Node3D, at: Vector3) -> void:
	var yer := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.15
		var z := (v - 0.5) * 0.85
		return at + Vector3(x, 0.012 + 0.012 * absf(_g(Vector3(x, 2, z), 7.0)) * 3.0 + 0.004, z)
	var bez := _ag(s, 30, 22, yer, func(_p: Vector3, _u: float, _v: float) -> Color: return Color.WHITE, "SofraBezi")
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("b8a47c")
	bm.roughness = 1.0
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bez.material_override = bm
	var o := Ofis.new()
	var y := at + Vector3(0, 0.03, 0)
	for t: float in [-1.0, 1.0]:      # ikiye bölünmüş somun
		o.torna(Transform3D(Basis(Vector3.UP, t * 0.5) * Basis(Vector3.BACK, t * 0.28), y + Vector3(-0.30 + t * 0.075, 0.0, 0.10)), [[0.0, 0.0], [0.085, 0.004], [0.105, 0.030], [0.085, 0.062], [0.040, 0.078], [0.0, 0.080]], Color("b87a38"), 18)
	o.kutu(Transform3D(Basis(Vector3.UP, 0.4), y + Vector3(0.27, 0.030, 0.14)), Vector3(0.15, 0.065, 0.11), 0.014, Color("efe6c8"))
	o.kutu(Transform3D(Basis(Vector3.UP, 0.9), y + Vector3(0.39, 0.014, 0.06)), Vector3(0.09, 0.028, 0.07), 0.010, Color("efe6c8"))
	o.torna(Transform3D(Basis(), y + Vector3(0.12, 0.0, -0.18)), [[0.0, 0.0], [0.040, 0.0], [0.075, 0.030], [0.080, 0.034], [0.070, 0.030], [0.0, 0.012]], Color("8a4e2e"), 18)
	for k in 11:
		var a := k * 2.4
		o.torna(Transform3D(Basis(), y + Vector3(0.12 + cos(a) * 0.012 * sqrt(k) * 1.3, 0.016 + 0.008 * (k % 3), -0.18 + sin(a) * 0.012 * sqrt(k) * 1.3)), [[0.0, 0.0], [0.010, 0.005], [0.010, 0.012], [0.0, 0.018]], Color("2e2a1c") if k % 3 else Color("5a5a2a"), 8, "parlak")
	o.torna(Transform3D(Basis(), y + Vector3(-0.42, 0.0, -0.22)), [[0.0, 0.0], [0.060, 0.0], [0.092, 0.07], [0.088, 0.13], [0.040, 0.18], [0.032, 0.23], [0.044, 0.25], [0.036, 0.25], [0.0, 0.20]], Color("9a5a36"), 20)
	o.torna(Transform3D(Basis(), y + Vector3(0, 0.0, -0.04)), [[0.0, 0.0], [0.055, 0.0], [0.058, 0.010], [0.018, 0.016], [0.0, 0.016]], Color("6a5a3a"), 16, "parlak")
	o.torna(Transform3D(Basis(), y + Vector3(0, 0.012, -0.04)), [[0.016, 0.0], [0.015, 0.105], [0.010, 0.110], [0.0, 0.106]], Color("efe4c4"), 12)
	o.boru(y + Vector3(0, 0.115, -0.04), y + Vector3(0, 0.127, -0.04), 0.0015, Color("201a14"), "mat", 5)
	o.kur(s)
	alev(s, y + Vector3(0, 0.128, -0.04), 1.0, 1.35, 3.2)
	_kaydet(s)
