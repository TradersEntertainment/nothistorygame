extends RefCounted
## ASCI 44 TALİM MEYDANI (41o, 42b; training_yard.gd kurar): çiğnenmiş toprak meydan (kenarı ovaya karışır), kalaslı talim
## iskelesi, gerçek saman (yığın, demet, sıra), saman hedefler, çuval kukla. class_name YOK, preload ile kullanılır.
const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const SAMAN := "res://assets/art/desen/saman.webp"
const MEYDAN := "res://assets/art/desen/meydan.webp"
const TAHTA := Color("8a6b48")
const KUTUK := Color("7a5c3c")

const SAMAN_KOD := """shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform sampler2D doku : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 koyu : source_color = vec3(0.30, 0.215, 0.105);
uniform vec3 acik : source_color = vec3(0.80, 0.655, 0.385);
uniform vec3 boz : source_color = vec3(0.66, 0.585, 0.425);
varying vec3 dp; varying vec3 dn;
void vertex() { dp = VERTEX * 1.0; dn = NORMAL; }
void fragment() {
	vec3 n = normalize(dn), w = pow(abs(n), vec3(5.0)); w /= (w.x + w.y + w.z);
	vec2 ux = vec2(dp.z, -dp.y) * 1.05, uy = (dp.xz + dp.zx * vec2(-0.35, 0.35)) * 1.05 + 0.37, uz = vec2(dp.x, -dp.y) * 1.05 + 0.71;
	vec3 t = texture(doku, ux).rgb * w.x + texture(doku, uy).rgb * w.y + texture(doku, uz).rgb * w.z;
	vec3 nx = texture(nrm, ux).xyz * 2.0 - 1.0, ny = texture(nrm, uy).xyz * 2.0 - 1.0, nz = texture(nrm, uz).xyz * 2.0 - 1.0;
	vec3 e = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
	vec3 c = mix(koyu, mix(boz, acik, smoothstep(0.25, 0.75, t.b)), smoothstep(0.10, 0.92, t.r));
	ALBEDO = c * mix(0.42, 1.06, t.g) * COLOR.rgb;
	ROUGHNESS = 0.86; SPECULAR = 0.22;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(n + e * 0.9), 0.0)).xyz);
}
"""

const MEYDAN_KOD := """shader_type spatial;
uniform sampler2D doku : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 koyu : source_color = vec3(0.335, 0.27, 0.19);
uniform vec3 acik : source_color = vec3(0.655, 0.565, 0.425);
uniform vec4 halka = vec4(0.0, 3.5, 4.1, 0.0);      // x, z, yarıçap
varying vec3 yp;
void vertex() { yp = VERTEX; }
void fragment() {
	vec2 u = yp.xz / 2.4, u2 = vec2(yp.z, -yp.x) / 3.7 + 0.31;
	vec3 a = texture(doku, u).rgb, b = texture(doku, u2).rgb;
	float ge = texture(doku, yp.xz * 0.043 + 0.17).r, ge2 = texture(doku, yp.zx * 0.017 + 0.61).r;
	float ks = smoothstep(0.35, 0.65, ge);
	vec3 t = mix(a, b, ks);
	if (COLOR.a + (ge - 0.5) * 0.9 + (t.r - 0.5) * 0.7 < 0.5) discard;
	float r = length(yp.xz - halka.xy);
	float cig = max(1.0 - smoothstep(halka.z * 0.55, halka.z * 1.15, r), (1.0 - smoothstep(0.7, 2.2, abs(yp.x))) * step(halka.y, yp.z));
	float ton = clamp((t.r - 0.5) * 1.25 + 0.5 + (ge - 0.5) * 0.9 + (ge2 - 0.5) * 0.8 + cig * 0.16, 0.0, 1.0);
	vec3 c = mix(koyu, acik, ton);
	c = mix(c, vec3(0.36, 0.34, 0.315) * (0.55 + 0.75 * t.g), step(0.04, t.g) * 0.72);
	c = mix(c, vec3(0.70, 0.58, 0.36), t.b * 0.75 * (1.0 - cig * 0.6));
	ALBEDO = c * COLOR.r;
	ROUGHNESS = 0.95; SPECULAR = 0.2;
	vec3 na = texture(nrm, u).xyz * 2.0 - 1.0, nb = texture(nrm, u2).xyz * 2.0 - 1.0;
	vec3 e = mix(vec3(na.x, 0.0, -na.y), vec3(nb.y, 0.0, nb.x), ks);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(NORMAL * 0.0 + vec3(0.0, 1.0, 0.0) + e * 0.85), 0.0)).xyz);
}
"""
static var _sm: ShaderMaterial
static var _mm: ShaderMaterial
static var _tel: ArrayMesh
static var _tel_mat: StandardMaterial3D


static func acik() -> bool:
	return load("res://scripts/level/buro_model.gd").acik() and ResourceLoader.exists(SAMAN) and ResourceLoader.exists(MEYDAN)


static func _mal(kod: String, doku: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = kod
	m.shader = s
	m.set_shader_parameter("doku", load(doku))
	m.set_shader_parameter("nrm", load(doku.replace(".webp", "_n.webp")))
	return m


static func saman_mat() -> ShaderMaterial:
	if _sm == null:
		_sm = _mal(SAMAN_KOD, SAMAN)
	return _sm


## i0'dan sonra eklenen eski kutuların ağını gizler (çarpışma kalır)
static func gizle(k: Node, i0: int) -> void:
	for n in range(i0, k.get_child_count()):
		var c := k.get_child(n)
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
		for m in c.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visible = false


# ================================================================ saman

static func _tel_ag() -> ArrayMesh:
	if _tel:
		return _tel
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 4
	for k in n + 1:
		var u := float(k) / n
		for s: float in [-1.0, 1.0]:
			st.set_normal(Vector3(s * 0.4, 0.2, 1.0).normalized())
			st.add_vertex(Vector3(s * 0.5 * (1.0 - 0.55 * u * u), u, 0.16 * u * u))
	for k in n:
		for q: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(k * 2 + q)
	_tel = st.commit()
	_tel_mat = StandardMaterial3D.new()
	_tel_mat.vertex_color_use_as_albedo = true
	_tel_mat.vertex_color_is_srgb = true
	_tel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tel_mat.roughness = 0.85
	_tel_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return _tel


## Tek tek saplar: l = [[dip, yön, boy], …]
static func teller(parent: Node3D, l: Array, r: RandomNumberGenerator, ad := "SamanTel") -> void:
	if l.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tel_ag()
	mm.instance_count = l.size()
	for i in l.size():
		var y: Vector3 = (l[i][1] as Vector3).normalized()
		var x := y.cross(Vector3(r.randf_range(-1, 1), 0.3, r.randf_range(-1, 1))).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x * r.randf_range(0.006, 0.012), y * float(l[i][2]), x.cross(y) * float(l[i][2])), l[i][0]))
		mm.set_instance_color(i, Color("c9a765").lerp(Color("a99668"), r.randf()).darkened(r.randf() * 0.38))
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.material_override = _tel_mat
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	parent.add_child(mi)


static func _yuzey(parent: Node3D, nu: int, nv: int, yer: Callable, renk: Callable, ad: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var p: Vector3 = yer.call(float(i % nu) / nu, float(j) / nv)
			st.set_color(renk.call(p, float(j) / nv))
			st.add_vertex(p)
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			for q: int in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = saman_mat()
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


## Dökme saman yığını: yayvan dipli kubbe, üstünde ve çevresinde saçılmış saplar
static func yigin(parent: Node3D, p: Vector3, rx: float, rz: float, h: float, tohum := 1, yaw := 0.0) -> Node3D:
	var k := Node3D.new()
	k.name = "SamanYigini"
	k.position = p
	k.rotation.y = yaw
	parent.add_child(k)
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.9
	var yer := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var d := Vector2(cos(a), -sin(a))
		var g := 1.0 + nz.get_noise_2d(d.x * 1.4 + 9.0, d.y * 1.4) * 0.30
		var t := 1.0 - v
		var y := h * pow(1.0 - pow(t, 2.3), 0.85)
		var q := Vector3(d.x * rx * g * t, 0, d.y * rz * g * t)
		q.y = maxf(y * (1.0 + nz.get_noise_2d(q.x * 1.8, q.z * 1.8 + 30.0) * 0.42) - 0.03, -0.03) if v > 0.0 else -0.04
		return q
	_yuzey(k, 44, 14, yer, func(q: Vector3, _v: float) -> Color: return Color.WHITE * lerpf(0.55, 1.0, smoothstep(0.0, h * 0.4, q.y)), "SamanGovde")
	var r := RandomNumberGenerator.new()
	r.seed = tohum + 77
	var l: Array = []
	for i in int(170.0 * (rx + rz)):
		var u := r.randf()
		var v := r.randf()
		var q: Vector3 = yer.call(u, v * 0.96)
		var d := Vector3(q.x / (rx * rx), 0.5 / maxf(h, 0.2), q.z / (rz * rz)).normalized()
		l.append([q - d * 0.05, d + Vector3(r.randf_range(-1.6, 1.6), r.randf_range(-0.5, 0.5), r.randf_range(-1.6, 1.6)), r.randf_range(0.12, 0.34)])
	for i in int(60.0 * (rx + rz)):
		var a := r.randf() * TAU
		var f := 1.0 + absf(r.randfn(0.0, 0.26))
		l.append([Vector3(cos(a) * rx * f, 0.006, sin(a) * rz * f), Vector3(r.randf_range(-1, 1), r.randf_range(0.0, 0.10), r.randf_range(-1, 1)), r.randf_range(0.12, 0.36)])
	teller(k, l, r)
	return k


## İple bağlı saman demeti (yatık): a → b arası, r yarıçap
static func demet(parent: Node3D, a: Vector3, b: Vector3, r0: float, tohum := 1) -> void:
	var k := Node3D.new()
	k.name = "SamanDemeti"
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	k.transform = Transform3D(Basis(x, y, x.cross(y)), a)
	parent.add_child(k)
	var L := a.distance_to(b)
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var bag := 0.42 * L
	var yer := func(u: float, v: float) -> Vector3:
		var t := v * L
		var rr := r0 * (0.80 + 0.20 * smoothstep(0.03, 0.2, absf(t - bag))) * (1.0 + 0.05 * sin(u * TAU * 9.0 + tohum))
		if v <= 0.001 or v >= 0.999:
			rr = 0.001
		return Vector3(cos(u * TAU) * rr, t, -sin(u * TAU) * rr)
	_yuzey(k, 22, 18, yer, func(_q: Vector3, v: float) -> Color: return Color.WHITE * (0.75 if v < 0.03 or v > 0.97 else 1.0), "SamanGovde")
	var l: Array = []
	for i in 70:
		var u := r.randf() * TAU
		var uc := 0.0 if i % 2 == 0 else L
		var q := Vector3(cos(u), 0, sin(u)) * r0 * sqrt(r.randf()) * 0.95 + Vector3(0, uc - signf(uc - 0.1) * 0.06, 0)
		l.append([q, Vector3(q.x * 1.6, signf(uc - 0.1) * 1.0, q.z * 1.6) + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3)), r.randf_range(0.10, 0.24)])
	teller(k, l, r)
	var o := Ofis.new()
	for t in 2:
		for i in 18:
			var a0 := TAU * i / 18.0
			var a1 := TAU * (i + 1) / 18.0
			var rr := r0 * 0.86
			o.boru(Vector3(cos(a0) * rr, bag + (t - 0.5) * 0.03, sin(a0) * rr), Vector3(cos(a1) * rr, bag + (t - 0.5) * 0.03, sin(a1) * rr), 0.010, Color("8e7348"), "mat", 6)
	o.kur(k)


# ================================================================ meydan

## Çiğnenmiş toprak meydan: içerde düz (y 0,024), kenarda inerek ve parça parça ovaya karışır
static func zemin(parent: Node3D, yari: Vector2, orta: Vector3, halka: Vector3, tepe := 0.024) -> void:
	var pay := 5.0
	var nx := 52
	var nz := 60
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ns := FastNoiseLite.new()
	ns.seed = 5
	ns.frequency = 0.22
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(-yari.x - pay, yari.x + pay, float(i) / nx)
			var z := lerpf(-yari.y - pay, yari.y + pay, float(j) / nz)
			var q := Vector2(maxf(absf(x) - yari.x + 2.0, 0.0), maxf(absf(z) - yari.y + 2.0, 0.0))
			var d := q.length() - 2.0 + ns.get_noise_2d(x, z) * 1.4      # sınırın dışı artı
			var y := tepe - smoothstep(0.0, pay, d) * 0.62 * float(d > 0.0)
			st.set_color(Color(1, 1, 1, clampf(1.0 - smoothstep(-0.6, 3.4, d), 0.0, 1.0)))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, y, z) + orta)
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for t: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(t)
	var mi := MeshInstance3D.new()
	mi.name = "MeydanToprak"
	mi.mesh = st.commit()
	if _mm == null:
		_mm = _mal(MEYDAN_KOD, MEYDAN)
	mi.material_override = _mm
	_mm.set_shader_parameter("halka", Vector4(halka.x, halka.z, 4.1, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("zemin", true)
	parent.add_child(mi)
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var y: Array = []
	for k in 70:      # kenara itilmiş taşlar
		var a := r.randf() * TAU
		var p := Vector3(cos(a) * (yari.x - 0.6), 0.02, sin(a) * (yari.y - 0.6)) * r.randf_range(0.90, 1.06) + orta
		y.append([Vector3(p.x, 0.02, p.z), 0.04 + 0.13 * pow(r.randf(), 2.4), false])
	Moloz.serp(parent, y, r, "MeydanTas")
	var l: Array = []
	for k in 260:
		l.append([Vector3(r.randf_range(-yari.x, yari.x) * 0.9, 0.028, r.randf_range(-yari.y, yari.y) * 0.9) + Vector3(orta.x, 0, orta.z), Vector3(r.randf_range(-1, 1), r.randf_range(0.0, 0.05), r.randf_range(-1, 1)), r.randf_range(0.08, 0.26)])
	teller(parent, l, r)


## Halka çitinin kazığı: yontulmuş, tepesi tokmakla ezilmiş; ip iki dolam
static func kazik(p: Vector3, parent: Node3D, tohum: int) -> Node3D:
	var k := Node3D.new()
	k.position = p
	parent.add_child(k)
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	Mutfak.direkler(k, [[Vector3(0, -0.2, 0), Vector3(r.randf_range(-0.03, 0.03), 1.12, r.randf_range(-0.03, 0.03)), 0.058]], KUTUK, tohum)
	var o := Ofis.new()
	for t in 2:
		o.torna(Transform3D(Basis(Vector3.RIGHT, 0.10 * (t * 2 - 1)), Vector3(0, 0.865 + t * 0.022, 0)), [[0.058, 0.0], [0.074, 0.011], [0.058, 0.022]], Color("a98f62"), 14)
	o.kur(k)
	return k


## İki kazık arasında sarkan kenevir ip
static func ip(a: Vector3, b: Vector3, parent: Node3D, sark := 0.10) -> Node3D:
	var k := Node3D.new()
	k.position = a
	parent.add_child(k)
	var o := Ofis.new()
	var n := 10
	var q := func(t: float) -> Vector3: return (b - a) * t - Vector3(0, sark * 4.0 * t * (1.0 - t), 0)
	for i in n:
		o.boru(q.call(float(i) / n), q.call(float(i + 1) / n), 0.0125, Color("ab9164").darkened(0.08 * (i % 2)), "mat", 7)
	o.kur(k)
	return k


# ================================================================ iskele

## Kalaslı talim iskelesi. c: tabanın ortası, W×D taban, H döşeme, bos: ön mazgalda merdiven boşluğunun yarısı
static func iskele(parent: Node3D, c: Vector3, W: float, D: float, H: float) -> void:
	var k := Node3D.new()
	k.name = "TalimIskelesi"
	k.position = c
	parent.add_child(k)
	var hx := W * 0.5
	var hz := D * 0.5
	var r := RandomNumberGenerator.new()
	r.seed = 420
	var l: Array = []
	var ton := func() -> Color: return TAHTA.lerp(Color("8b8071"), r.randf() * 0.55).darkened(r.randf() * 0.34)
	# ön ve arka: dikine kalas, boyları birbirini tutmaz
	for yon: float in [1.0, -1.0]:
		var x := -hx
		while x < hx - 0.05:
			var w := minf(r.randf_range(0.17, 0.26), hx - x)
			var h := H + r.randf_range(-0.03, 0.08)
			l.append([Vector3(w - 0.008, h, 0.045), Vector3(x + w * 0.5, h * 0.5 - 0.02, yon * (hz + 0.025 + r.randf() * 0.012)), ton.call(), Vector3(0, 0, r.randf_range(-0.35, 0.35))])
			x += w
	# yanlar: yatık kalas
	for yon: float in [1.0, -1.0]:
		var y := 0.0
		while y < H - 0.05:
			var w := minf(r.randf_range(0.19, 0.27), H - y)
			l.append([Vector3(0.045, w - 0.01, D + 0.10 + r.randf() * 0.10), Vector3(yon * (hx + 0.025 + r.randf() * 0.012), y + w * 0.5, 0), ton.call(), Vector3(r.randf_range(-0.6, 0.6), 0, 0)])
			y += w
	# kuşaklar
	for y: float in [0.75, 2.35, 3.75]:
		l.append([Vector3(W + 0.18, 0.17, 0.055), Vector3(0, y, hz + 0.082), (ton.call() as Color).darkened(0.12), Vector3(0, 0, r.randf_range(-0.3, 0.3))])
	# döşeme: enine tahtalar, önden taşar
	var x := -hx - 0.10
	while x < hx + 0.08:
		var w := r.randf_range(0.20, 0.29)
		l.append([Vector3(w - 0.012, 0.05, D + 0.34 + r.randf() * 0.10), Vector3(x + w * 0.5, H + 0.115, r.randf_range(-0.02, 0.02)), ton.call(), Vector3(0, r.randf_range(-0.5, 0.5), 0)])
		x += w
	# mazgal siperleri: üçer kalas, arkada iki kuşak
	for m in 6:
		var mx := -hx + 0.5 + m * (W - 1.0) / 5.0
		if absf(mx) < 0.7:
			continue
		for t in 3:
			var h := 0.98 + r.randf_range(-0.05, 0.06)
			l.append([Vector3(0.232, h, 0.05), Vector3(mx - 0.236 + t * 0.236, H + 0.10 + h * 0.5, hz + 0.05), ton.call(), Vector3(0, 0, r.randf_range(-0.8, 0.8))])
		for y: float in [0.32, 0.78]:
			l.append([Vector3(0.76, 0.09, 0.035), Vector3(mx, H + 0.12 + y, hz + 0.005), ton.call()])
	# rampa: enine basamak tahtaları, üstünde tırnak çıtaları
	var A := Vector3(hx - 0.8, H + 0.10, -hz + 0.15)
	var B := Vector3(hx - 0.8, 0.0, -hz - 6.45)
	var d := (B - A)
	var eg := atan2(-d.y, -d.z)      # +z'ye doğru yükselir
	var n := int(d.length() / 0.262)
	var bs := Basis(Vector3.RIGHT, -eg)
	for i in n:
		var p := A + d * ((i + 0.5) / n)
		l.append([Vector3(1.52 + r.randf() * 0.10, 0.045, 0.25), p + bs.y * 0.0, ton.call(), bs * Basis(Vector3.UP, r.randf_range(-0.015, 0.015))])
		if i % 2 == 1:
			l.append([Vector3(1.40, 0.035, 0.045), p + bs.y * 0.038, (ton.call() as Color).darkened(0.1), bs])
	Mutfak.kalaslar(k, l)
	# direkler: köşeler korkuluğa kadar çıkar; ön yüzde ara dikmeler; rampanın kirişleri, ayakları; korkuluklar
	var q: Array = []
	for sx: float in [-1.0, 1.0]:
		q.append([Vector3(sx * (hx + 0.09), -0.3, hz + 0.09), Vector3(sx * (hx + 0.08), H + 1.14, hz + 0.08), 0.105])
		q.append([Vector3(sx * (hx + 0.09), -0.3, -hz - 0.09), Vector3(sx * (hx + 0.08), H + 1.05, -hz - 0.08), 0.100])
		q.append([Vector3(sx * 1.55, -0.3, hz + 0.15), Vector3(sx * 1.52, H + 0.06, hz + 0.14), 0.078])
		q.append([Vector3(sx * (hx + 0.10), 0.35, -hz), Vector3(sx * (hx + 0.10), H - 0.35, hz), 0.055])      # yan çapraz
		for y: float in [0.52, 0.95]:
			q.append([Vector3(sx * (hx + 0.08), H + y, -hz - 0.05), Vector3(sx * (hx + 0.08), H + y + 0.02, hz + 0.05), 0.042])
		q.append([A + Vector3(sx * 0.62, -0.13, 0.0), B + Vector3(sx * 0.62, -0.13, 0.0), 0.085])
	for y: float in [0.52, 0.95]:
		q.append([Vector3(-hx - 0.05, H + y, -hz - 0.06), Vector3(hx - 1.62, H + y + 0.02, -hz - 0.06), 0.042])
	q.append([Vector3(hx - 1.62, H - 0.1, -hz - 0.06), Vector3(hx - 1.62, H + 1.06, -hz - 0.06), 0.052])
	for t: float in [0.28, 0.58]:
		var p := A + d * t
		for sx: float in [-1.0, 1.0]:
			q.append([Vector3(p.x + sx * 0.66, -0.3, p.z), Vector3(p.x + sx * 0.62, p.y - 0.14, p.z), 0.068])
		q.append([Vector3(p.x - 0.62, 0.25, p.z + 0.02), Vector3(p.x + 0.62, p.y - 0.35, p.z + 0.02), 0.040])
	for t: float in [0.02, 0.36, 0.70]:      # rampanın dış korkuluğu
		var p := A + d * t
		q.append([p + Vector3(0.74, -0.2, 0), p + Vector3(0.76, 0.96, 0), 0.040])
	q.append([A + d * 0.0 + Vector3(0.76, 0.88, 0), A + d * 0.74 + Vector3(0.76, 0.88, 0), 0.036])
	Mutfak.direkler(k, q, KUTUK, 42)


# ================================================================ eşya

## Oturulacak yarım kütük sıra: z boyunca, tepesi 0,45 m
static func sira(parent: Node3D, p: Vector3, boy: float) -> void:
	Mutfak.kati(parent, Vector3(0.40, 0.44, boy), p + Vector3(0, 0.22, 0))
	Mutfak.direkler(parent, [[p + Vector3(-0.10, -0.1, -boy * 0.36), p + Vector3(-0.12, 0.40, -boy * 0.36), 0.075], [p + Vector3(0.12, -0.1, -boy * 0.36), p + Vector3(0.10, 0.40, -boy * 0.36), 0.075],
		[p + Vector3(-0.12, -0.1, boy * 0.36), p + Vector3(-0.10, 0.40, boy * 0.36), 0.075], [p + Vector3(0.10, -0.1, boy * 0.36), p + Vector3(0.13, 0.40, boy * 0.36), 0.075]], KUTUK, 7)
	Mutfak.kalaslar(parent, [[Vector3(0.21, 0.065, boy), p + Vector3(-0.108, 0.415, 0.02), TAHTA, Vector3(0, 0.4, 0)], [Vector3(0.21, 0.065, boy - 0.08), p + Vector3(0.108, 0.418, -0.02), TAHTA.darkened(0.12), Vector3(0, -0.5, 0)]])


## Saman ok hedefi: örülmüş yuvarlak hasır (+z'ye bakar), üçayak sehpada; boyalı bez göz
static func hedef(parent: Node3D, p: Vector3, tohum: int) -> void:
	var k := Node3D.new()
	k.name = "OkHedefi"
	k.position = p
	k.rotation.y = 0.06 * (tohum % 3 - 1)
	parent.add_child(k)
	Mutfak.direkler(k, [[Vector3(-0.52, -0.15, 0.16), Vector3(-0.03, 1.92, -0.20), 0.036], [Vector3(0.52, -0.15, 0.16), Vector3(0.03, 1.92, -0.20), 0.036], [Vector3(0.0, -0.15, -0.95), Vector3(0.0, 1.86, -0.16), 0.036],
		[Vector3(-0.50, 0.50, 0.13), Vector3(0.50, 0.50, 0.13), 0.030]], KUTUK, tohum)
	var t := Node3D.new()
	t.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.17), Vector3(0, 1.10, 0.03))      # y ekseni öne bakar, hafif yatık
	k.add_child(t)
	var R := 0.58
	var halka := 6
	var yer := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		if v < 0.12:      # arka yüz ve kenar
			return Vector3(cos(a) * R * smoothstep(0.0, 0.12, v), 0.0, -sin(a) * R * smoothstep(0.0, 0.12, v))
		var s := (v - 0.12) / 0.88
		var rr := R * (1.0 - s)
		return Vector3(cos(a) * rr, 0.17 + 0.022 * absf(sin(s * halka * PI)) - (0.10 if s < 0.02 else 0.0), -sin(a) * rr)
	_yuzey(t, 40, 40, yer, func(q: Vector3, v: float) -> Color:
		var rr := Vector2(q.x, q.z).length()
		if v < 0.14:
			return Color(0.8, 0.8, 0.8)
		return Color("a8483a") * 1.25 if rr < 0.10 else (Color(1.25, 1.22, 1.18) if rr < 0.24 else (Color("a8483a") * 1.15 if rr < 0.30 else Color.WHITE)), "Hedef")
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var l: Array = []
	for i in 80:
		var a := r.randf() * TAU
		l.append([Vector3(cos(a) * (R - 0.02), r.randf_range(0.01, 0.16), sin(a) * (R - 0.02)), Vector3(cos(a), r.randf_range(-0.8, 0.8), sin(a)) + Vector3(-sin(a), 0, cos(a)) * r.randf_range(-1.4, 1.4), r.randf_range(0.05, 0.13)])
	teller(t, l, r)
	# saplı oklar
	var o := Ofis.new()
	for i in 4:
		var a := r.randf() * TAU
		var q := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.05, 0.42) + Vector3(0, 0.12, 0)
		var y := (Vector3(r.randf_range(-0.10, 0.10), 1, r.randf_range(-0.22, 0.02))).normalized()
		o.boru(q, q + y * 0.66, 0.0042, Color("a58a5c"), "mat", 6)
		for g in 3:
			var yn := y.cross(Vector3(cos(g * TAU / 3.0), 0, sin(g * TAU / 3.0))).normalized()
			o.kutu(Transform3D(Basis(yn, y, yn.cross(y)), q + y * 0.57 + yn * 0.011), Vector3(0.020, 0.13, 0.0012), 0.0005, Color("d8d0c0"))
	o.kur(t)


## Çuval kukla (kazıkta): sway'in çocukları; bıyıklı çuval baş, saman dolu gövde, ip dolamalar, kollar çapraz sırıkta
static func kukla(sway: Node3D, ayak: Node3D) -> void:
	Mutfak.direkler(ayak, [[Vector3(-0.50, 0.055, 0), Vector3(0.50, 0.055, 0.02), 0.058], [Vector3(0, 0.05, -0.50), Vector3(0.02, 0.06, 0.50), 0.055]], KUTUK, 3)
	Mutfak.direkler(sway, [[Vector3(0, 0.0, 0), Vector3(0, 1.62, 0), 0.047], [Vector3(-0.60, 1.40, 0.0), Vector3(0.60, 1.42, 0.0), 0.034],
		[Vector3(0, 0.10, 0.0), Vector3(0.24, 0.05, 0.24), 0.026], [Vector3(0, 0.10, 0.0), Vector3(-0.24, 0.05, -0.24), 0.026]], KUTUK, 5)
	# gövde: bel ve göğüs iple boğulmuş
	var prof := [[0.0, 0.70], [0.15, 0.70], [0.225, 0.80], [0.205, 0.90], [0.165, 0.955], [0.20, 1.02], [0.245, 1.15], [0.235, 1.27], [0.185, 1.345], [0.215, 1.40], [0.20, 1.47], [0.11, 1.535], [0.055, 1.56]]
	var torna := func(pr: Array, m: Transform3D, ad: String, renk: Color) -> void:
		var yer := func(u: float, v: float) -> Vector3:
			var t := v * (pr.size() - 1)
			var i := mini(int(t), pr.size() - 2)
			var f := smoothstep(0.0, 1.0, t - i)
			var rr := lerpf(pr[i][0], pr[i + 1][0], f) * (1.0 + 0.035 * sin(u * TAU * 7.0 + v * 9.0) + 0.02 * sin(u * TAU * 13.0))
			return m * Vector3(cos(u * TAU) * rr, lerpf(pr[i][1], pr[i + 1][1], t - i), -sin(u * TAU) * rr * 0.86)
		_yuzey(sway, 26, (pr.size() - 1) * 3, yer, func(_q: Vector3, _v: float) -> Color: return renk, ad)
	torna.call(prof, Transform3D.IDENTITY, "KuklaGovde", Color.WHITE)
	for s: float in [-1.0, 1.0]:      # saman sarılı kollar
		torna.call([[0.0, 0.0], [0.07, 0.0], [0.080, 0.08], [0.062, 0.18], [0.082, 0.28], [0.074, 0.38], [0.0, 0.40]], Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 0.15, 1.41, 0)), "KuklaKol", Color.WHITE)
	var o := Ofis.new()
	var cul := Color("a08a62")
	# baş: çuval; boynu bağlı, tepesi düğümlü
	o.torna(Transform3D(Basis.IDENTITY, Vector3(0, 1.56, 0)), [[0.085, -0.045], [0.066, 0.0], [0.105, 0.035], [0.146, 0.09], [0.160, 0.155], [0.150, 0.225], [0.112, 0.285], [0.050, 0.318], [0.028, 0.330], [0.046, 0.362], [0.030, 0.375], [0.0, 0.372]], cul, 22)
	var hal := func(y: float, rr: float, z := 0.86) -> void:
		for t in 2:
			for i in 20:
				var a0 := TAU * i / 20.0
				var a1 := TAU * (i + 1) / 20.0
				o.boru(Vector3(cos(a0) * rr, y + t * 0.022, sin(a0) * rr * z), Vector3(cos(a1) * rr, y + t * 0.022, sin(a1) * rr * z), 0.0115, Color("7d6540"), "mat", 6)
	hal.call(0.945, 0.178)
	hal.call(1.335, 0.196)
	hal.call(1.548, 0.076, 1.0)
	# kömürle göz, kaş, burma bıyık
	var kom := Color("231d18")
	for s: float in [-1.0, 1.0]:
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.10), Vector3(s * 0.056, 1.735, 0.146)), [[0.0, 0.0], [0.017, 0.0], [0.012, 0.007], [0.0, 0.009]], kom, 10)
		o.boru(Vector3(s * 0.028, 1.772, 0.151), Vector3(s * 0.088, 1.782, 0.126), 0.0055, kom, "mat", 6)
		o.boru(Vector3(0.0, 1.672, 0.159), Vector3(s * 0.050, 1.662, 0.152), 0.010, kom, "mat", 7)
		o.boru(Vector3(s * 0.050, 1.662, 0.152), Vector3(s * 0.092, 1.684, 0.130), 0.007, kom, "mat", 7)
	o.kur(sway)
	var r := RandomNumberGenerator.new()
	r.seed = 17
	var l: Array = []
	for i in 150:      # saplar: etek, kol uçları, boyun
		var a := r.randf() * TAU
		var e := Vector3(cos(a), 0, sin(a))
		match i % 3:
			0: l.append([e * 0.19 + Vector3(0, 0.74, 0), e * 0.5 + Vector3(0, -1, 0), r.randf_range(0.10, 0.20)])
			1:
				var s := 1.0 if r.randf() < 0.5 else -1.0
				l.append([Vector3(s * 0.52, 1.41 + e.x * 0.05, e.z * 0.05), Vector3(s, e.x * 0.6, e.z * 0.6), r.randf_range(0.08, 0.17)])
			_: l.append([e * 0.21 + Vector3(0, r.randf_range(0.85, 1.45), 0), e + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)), r.randf_range(0.05, 0.13)])
	teller(sway, l, r)


## Muhafız sopasının mafsalı: kazığa geçen ağaç çivi, ensede dönen kol, başın üstünden öne uzanan parça (sopa onun ucuna iple
## bağlı). Kök çivinin ekseninde, kolun boyu MAFSAL_KOL, sopanın ortası MAFSAL_ON kadar önde. Sopa başın üstünde boşlukta duruyordu
const MAFSAL_KOL := 0.46
const MAFSAL_ON := 0.34

static func mafsal(k: Node3D) -> void:
	var o := Ofis.new()
	var ag := Color("6a4d31")
	var ip := Color("9a835e")
	o.boru(Vector3(0, 0, 0.24), Vector3(0, 0, -0.055), 0.022, Color("4e3823"), "mat", 10)
	o.boru(Vector3(0, -0.07, 0), Vector3(0, MAFSAL_KOL + 0.05, 0), 0.027, ag, "mat", 10)
	o.boru(Vector3(0, MAFSAL_KOL, -0.05), Vector3(0, MAFSAL_KOL, MAFSAL_ON + 0.05), 0.022, ag, "mat", 10)
	for i in 4:      # kolla öne uzanan parçanın bağı, sopanın bağı
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, MAFSAL_KOL, 0.030 + i * 0.013)), [[0.024, 0.0], [0.031, 0.003], [0.031, 0.010], [0.024, 0.013]], ip, 10)
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, MAFSAL_KOL, MAFSAL_ON - 0.085 + i * 0.013)), [[0.024, 0.0], [0.031, 0.003], [0.031, 0.010], [0.024, 0.013]], ip, 10)
		o.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.026 - i * 0.013, MAFSAL_KOL, MAFSAL_ON)), [[0.031, 0.0], [0.040, 0.003], [0.040, 0.010], [0.031, 0.013]], ip, 12)
	o.kur(k)


## Kuklanın muhafız sopası (mavi bezli, ucu demir halkalı): z boyunca 0,95 m
static func sopa(k: Node3D) -> void:
	var o := Ofis.new()
	o.boru(Vector3(0, 0, -0.475), Vector3(0, 0, 0.475), 0.030, Color("7d5c3a"), "mat", 12)
	for i in 9:
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.12), Vector3(0, 0, -0.30 + i * 0.066)), [[0.031, 0.0], [0.038, 0.010], [0.038, 0.050], [0.031, 0.060]], Color("41639a").darkened(0.10 * (i % 2)), 12)
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.43)), [[0.0, 0.0], [0.040, 0.0], [0.043, 0.02], [0.040, 0.075], [0.0, 0.085]], Color("3a3a3e"), 14, "parlak")
	o.kur(k)
