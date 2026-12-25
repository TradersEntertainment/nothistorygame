class_name Gulls
extends Node3D
## Martılar. Sürü tek MultiMesh'tir (işlemcide iş yok): dönüş, yatış, süzülme ve iki eklemli kanat çırpışı gölgelendiricide.
## make: yakın sürü (gerçeğe yakın boy) · flock_mm: uzak sürü (1,9 katı) · konan: kazıkta, babada, küpeştede duran martılar.
## Eskiden gövde kapsül, kanatlar iki düz kutuydu; şimdi gri sırtlı, siyah uçlu, sarı gagalı gümüş martı.

const FLOCK_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
varying float alt_yuz;
void vertex() {
	vec4 cd = INSTANCE_CUSTOM;      // yarıçap, yükseklik, açısal hız (işaretli), evre
	float ph = cd.w * 7.0;
	float a = cd.w + cd.z * TIME;
	float devir = mod(TIME * 0.9 + ph, 6.5);
	float cirp = smoothstep(0.0, 0.5, devir) * (1.0 - smoothstep(2.4, 3.1, devir));
	float w = TIME * 10.5 + ph;
	float t1 = mix(0.17 + 0.03 * sin(TIME * 1.3 + ph), 0.16 + 0.62 * sin(w), cirp);
	float t2 = t1 + mix(-0.27, -0.12 + 0.5 * sin(w - 1.0), cirp);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float yan = sign(v.x);
	float u = abs(v.x);
	if (UV.x > 0.5) {               // kanat: omuzdan bileğe, bilekten uca
		float bilek = 0.3;
		float i = min(u, bilek);
		float d = max(u - bilek, 0.0);
		float an = u > bilek ? t2 : t1;
		float y = v.y;
		v.x = yan * (i * cos(t1) + d * cos(t2) - y * sin(an));
		v.y = i * sin(t1) + d * sin(t2) + y * cos(an);
		n.xy = vec2(n.x * cos(an * yan) - n.y * sin(an * yan), n.x * sin(an * yan) + n.y * cos(an * yan));
	} else {
		v.y -= 0.018 * sin(w) * cirp;
	}
	float yat = -sign(cd.z) * (0.34 + 0.1 * sin(TIME * 0.6 + ph));      // dönüşün içine yatar
	float cy = cos(yat), sy = sin(yat);
	v.xy = vec2(cy * v.x - sy * v.y, sy * v.x + cy * v.y);
	n.xy = vec2(cy * n.x - sy * n.y, sy * n.x + cy * n.y);
	float yaw = -a + (cd.z > 0.0 ? 3.14159 : 0.0);
	float c = cos(yaw), s = sin(yaw);
	v = vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z);
	n = vec3(c * n.x + s * n.z, n.y, -s * n.x + c * n.z);
	float r = cd.x * (1.0 + 0.16 * sin(a * 2.0 + ph));
	VERTEX = v + vec3(cos(a) * r, cd.y + sin(TIME * 0.7 + ph) * 1.4 + 0.05 * sin(w - 0.6) * cirp, sin(a) * r);
	NORMAL = n;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.28);          // güneşi arkadan alan kanat ışır
}
"""
const KONAN_SHADER := """
shader_type spatial;
render_mode specular_disabled;
void vertex() {
	float ph = INSTANCE_CUSTOM.x * 31.0;
	// Baş arada bir başka yere bakar; gövde solur
	float t = TIME * 0.37 + ph;
	float a = 0.9 * sin(floor(t) * 12.9898 + ph) ;
	float b = 0.9 * sin((floor(t) + 1.0) * 12.9898 + ph);
	float yaw = mix(a, b, smoothstep(0.0, 0.14, fract(t))) * smoothstep(0.225, 0.268, VERTEX.y);
	vec3 p = VERTEX - vec3(0.0, 0.0, -0.15);
	float c = cos(yaw), s = sin(yaw);
	VERTEX = vec3(c * p.x + s * p.z, p.y, -s * p.x + c * p.z) + vec3(0.0, 0.0, -0.15);
	NORMAL = vec3(c * NORMAL.x + s * NORMAL.z, NORMAL.y, -s * NORMAL.x + c * NORMAL.z);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
const BEYAZ := Color(0.95, 0.95, 0.93)
const GRI := Color(0.60, 0.64, 0.68)
const SIYAH := Color(0.10, 0.10, 0.12)
const GAGA := Color(0.90, 0.66, 0.18)

static var _ucan: ArrayMesh
static var _duran: ArrayMesh
static var _ucan_mat: ShaderMaterial
static var _duran_mat: ShaderMaterial


## Yakın sürü: merkezin çevresinde değişik yarıçap ve yükseklikte
static func make(parent: Node3D, center: Vector3, count := 9, radius := 40.0, height := 30.0, seed := 1) -> Gulls:
	var g := Gulls.new()
	g.position = center
	parent.add_child(g)
	_suru(g, Vector3.ZERO, count, radius, height, seed, 1.3)
	return g


## Uzak sürü: sahne ölçeğinde seçilsin diye kuşlar büyükçe
static func flock_mm(parent: Node3D, center: Vector3, count := 9, radius := 40.0, height := 30.0, seed := 1) -> MultiMeshInstance3D:
	return _suru(parent, center, count, radius, height, seed, 1.9)


static func _suru(parent: Node3D, center: Vector3, count: int, radius: float, height: float, seed: int, olcek: float) -> MultiMeshInstance3D:
	if _ucan_mat == null:
		var sh := Shader.new()
		sh.code = FLOCK_SHADER
		_ucan_mat = ShaderMaterial.new()
		_ucan_mat.shader = sh
		_ucan = _ucan_ag()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true          # gl_compatibility: örnek rengi yoksa COLOR siyah gelir
	mm.mesh = _ucan
	mm.instance_count = count
	for i in count:
		var o := olcek * rng.randf_range(0.9, 1.08)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * o), Vector3.ZERO))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(radius * rng.randf_range(0.5, 1.2) / o, (height + rng.randf_range(-8.0, 10.0)) / o,
			rng.randf_range(0.18, 0.35) * (1.0 if rng.randf() < 0.7 else -1.0), rng.randf() * TAU))
	var mi := MultiMeshInstance3D.new()
	mi.name = "GullFlock"
	mi.multimesh = mm
	mi.material_override = _ucan_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-radius * 1.5, height - 13.0, -radius * 1.5), Vector3(radius * 3.0, 28.0, radius * 3.0))
	mi.visibility_range_end = 700.0
	mi.position = center
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	parent.add_child(mi)
	return mi


## Konmuş martılar (babanın, kazığın, küpeştenin, rıhtımın üstünde): yerler [Vector3 (bastığı nokta), yaw radyan], …
static func konan(parent: Node3D, yerler: Array, tohum := 1) -> MultiMeshInstance3D:
	if _duran_mat == null:
		var sh := Shader.new()
		sh.code = KONAN_SHADER
		_duran_mat = ShaderMaterial.new()
		_duran_mat.shader = sh
		_duran = _duran_ag()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + tohum
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = _duran
	mm.instance_count = yerler.size()
	for i in yerler.size():
		var o := rng.randf_range(1.0, 1.15)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(yerler[i][1])).scaled(Vector3.ONE * o), yerler[i][0]))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "KonanMarti"
	mi.multimesh = mm
	mi.material_override = _duran_mat
	mi.visibility_range_end = 90.0
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	parent.add_child(mi)
	return mi


## Halkalar boyunca örülen gövde. h: [merkez, yarı en, yarı boy, üst renk, alt renk]
static func _lof(st: SurfaceTool, h: Array, seg := 10) -> void:
	st.set_smooth_group(0)
	st.set_uv(Vector2.ZERO)
	var P := func(k: int, i: int) -> Vector3:
		var m: Vector3 = h[k][0]
		var t: Vector3 = ((h[mini(k + 1, h.size() - 1)][0] as Vector3) - (h[maxi(k - 1, 0)][0] as Vector3)).normalized()
		var yk := Vector3(0, t.z, -t.y) if t.z > 0.0 else Vector3(0, -t.z, t.y)
		var an := TAU * i / seg
		return m + Vector3(cos(an) * float(h[k][1]), 0, 0) + yk * sin(an) * float(h[k][2])
	var renk := func(k: int, i: int) -> Color:
		var y := sin(TAU * i / seg)
		return (h[k][4] as Color).lerp(h[k][3], smoothstep(0.05, 0.45, y))
	for k in h.size() - 1:
		for i in seg:
			for q: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:
				st.set_color(renk.call(q[0], q[1]))
				st.set_uv(Vector2.ZERO)
				st.add_vertex(P.call(q[0], q[1]))


static func _ucgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, renk: Color) -> void:
	for p: Vector3 in [a, b, c]:
		st.set_color(renk)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p)


static func _ucan_ag() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Gövde: gagadan kuyruğa (baş −z)
	_lof(st, [[Vector3(0, 0.004, -0.325), 0.002, 0.003, GAGA, GAGA], [Vector3(0, 0.012, -0.31), 0.008, 0.012, GAGA, Color(0.8, 0.25, 0.12)],
		[Vector3(0, 0.016, -0.262), 0.011, 0.015, GAGA, GAGA], [Vector3(0, 0.017, -0.26), 0.02, 0.022, BEYAZ, BEYAZ],
		[Vector3(0, 0.02, -0.235), 0.034, 0.034, BEYAZ, BEYAZ], [Vector3(0, 0.02, -0.2), 0.04, 0.04, BEYAZ, BEYAZ],
		[Vector3(0, 0.012, -0.16), 0.041, 0.042, BEYAZ, BEYAZ], [Vector3(0, 0.002, -0.11), 0.06, 0.056, GRI.lightened(0.4), BEYAZ],
		[Vector3(0, -0.004, -0.03), 0.076, 0.068, GRI, BEYAZ], [Vector3(0, -0.002, 0.06), 0.068, 0.06, GRI, BEYAZ],
		[Vector3(0, 0.004, 0.14), 0.046, 0.036, GRI.lightened(0.3), BEYAZ], [Vector3(0, 0.008, 0.2), 0.036, 0.013, BEYAZ, BEYAZ],
		[Vector3(0, 0.008, 0.27), 0.062, 0.004, BEYAZ, BEYAZ], [Vector3(0, 0.007, 0.31), 0.066, 0.002, BEYAZ, BEYAZ]])
	for s: float in [-1.0, 1.0]:      # göz
		var g := Vector3(s * 0.034, 0.03, -0.232)
		_ucgen(st, g + Vector3(s * 0.001, 0.007, 0), g + Vector3(s * 0.001, -0.005, -0.007), g + Vector3(s * 0.001, -0.005, 0.007), SIYAH)
	# Kanat: [x, ön kenar z, arka kenar z]
	var pl := [[0.03, -0.095, 0.085], [0.1, -0.115, 0.075], [0.2, -0.145, 0.05], [0.3, -0.16, 0.03], [0.38, -0.145, 0.028], [0.46, -0.115, 0.034],
		[0.54, -0.07, 0.05], [0.61, -0.02, 0.07], [0.67, 0.035, 0.09], [0.71, 0.09, 0.105]]
	var ve := [0.0, 0.12, 0.35, 0.7, 0.88, 1.0]
	for s: float in [-1.0, 1.0]:
		for ust in 2:
			var nk := func(k: int, m: int) -> Vector3:
				var v: float = ve[m]
				var kal := 0.017 * (1.0 - 0.75 * k / 9.0) * sin(pow(v, 0.6) * PI)
				return Vector3(s * float(pl[k][0]), 0.03 + 0.012 * sin(v * PI) + (kal if ust == 1 else -kal * 0.25), lerpf(pl[k][1], pl[k][2], v))
			var rk := func(k: int, m: int) -> Color:
				if k >= 9 or (k == 8 and m >= 4):
					return BEYAZ
				if k >= 6:
					return SIYAH if ust == 1 or k >= 7 else GRI
				if m >= 4:
					return BEYAZ
				return GRI if ust == 1 else BEYAZ
			for k in pl.size() - 1:
				for m in ve.size() - 1:
					var d := [[k, m], [k + 1, m], [k + 1, m + 1], [k, m], [k + 1, m + 1], [k, m + 1]]
					if (s > 0.0) == (ust == 1):
						pass
					else:
						d.reverse()
					for q: Array in d:
						st.set_smooth_group(0)
						st.set_color(rk.call(q[0], q[1]))
						st.set_uv(Vector2(1, 0))
						st.add_vertex(nk.call(q[0], q[1]))
	st.index()
	st.generate_normals()
	return st.commit()


static func _duran_ag() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lof(st, [[Vector3(0, 0.283, -0.283), 0.002, 0.003, GAGA, GAGA], [Vector3(0, 0.288, -0.27), 0.008, 0.011, GAGA, Color(0.8, 0.25, 0.12)],
		[Vector3(0, 0.297, -0.226), 0.011, 0.014, GAGA, GAGA], [Vector3(0, 0.299, -0.224), 0.02, 0.022, BEYAZ, BEYAZ],
		[Vector3(0, 0.303, -0.2), 0.033, 0.033, BEYAZ, BEYAZ], [Vector3(0, 0.298, -0.172), 0.038, 0.038, BEYAZ, BEYAZ],
		[Vector3(0, 0.27, -0.15), 0.037, 0.038, BEYAZ, BEYAZ], [Vector3(0, 0.235, -0.13), 0.047, 0.05, BEYAZ, BEYAZ],
		[Vector3(0, 0.2, -0.09), 0.068, 0.07, BEYAZ, BEYAZ], [Vector3(0, 0.18, -0.02), 0.08, 0.078, GRI, BEYAZ],
		[Vector3(0, 0.172, 0.07), 0.068, 0.062, GRI, BEYAZ], [Vector3(0, 0.172, 0.16), 0.038, 0.03, BEYAZ, BEYAZ],
		[Vector3(0, 0.168, 0.25), 0.026, 0.006, BEYAZ, BEYAZ], [Vector3(0, 0.166, 0.262), 0.02, 0.002, BEYAZ, BEYAZ]])
	for s: float in [-1.0, 1.0]:
		var g := Vector3(s * 0.0335, 0.311, -0.198)
		_ucgen(st, g + Vector3(s * 0.002, 0.007, 0), g + Vector3(s * 0.002, -0.005, -0.007 * s), g + Vector3(s * 0.002, -0.005, 0.007 * s), SIYAH)
		# Kapalı kanat: omuzdan kuyruğu geçen siyah uca
		_lof(st, [[Vector3(s * 0.058, 0.2, -0.1), 0.004, 0.012, GRI, GRI], [Vector3(s * 0.068, 0.197, -0.07), 0.018, 0.042, GRI, GRI],
			[Vector3(s * 0.07, 0.19, 0.0), 0.02, 0.052, GRI, GRI], [Vector3(s * 0.056, 0.187, 0.09), 0.019, 0.042, GRI, BEYAZ],
			[Vector3(s * 0.034, 0.188, 0.17), 0.015, 0.026, SIYAH, BEYAZ], [Vector3(s * 0.018, 0.19, 0.25), 0.009, 0.013, SIYAH, SIYAH],
			[Vector3(s * 0.008, 0.19, 0.31), 0.002, 0.003, BEYAZ, SIYAH]], 8)
		# Bacak ve perdeli ayak
		var ay := Color(0.86, 0.62, 0.52)
		for i in 5:
			var a0 := TAU * i / 5.0
			var a1 := TAU * (i + 1) / 5.0
			var u0 := Vector3(s * 0.034 + cos(a0) * 0.006, 0.12, 0.012 + sin(a0) * 0.006)
			var u1 := Vector3(s * 0.034 + cos(a1) * 0.006, 0.12, 0.012 + sin(a1) * 0.006)
			var b0 := Vector3(u0.x, 0.0, u0.z)
			var b1 := Vector3(u1.x, 0.0, u1.z)
			_ucgen(st, u0, u1, b1, ay)
			_ucgen(st, u0, b1, b0, ay)
		var ar := Vector3(s * 0.034, 0.012, 0.018)
		_ucgen(st, ar, Vector3(s * 0.034 + 0.028, 0.004, -0.045), Vector3(s * 0.034 - 0.028, 0.004, -0.045), ay)
		_ucgen(st, ar, Vector3(s * 0.034 - 0.028, 0.004, -0.045), Vector3(s * 0.034 + 0.028, 0.004, -0.045), ay)
	st.index()
	st.generate_normals()
	return st.commit()
