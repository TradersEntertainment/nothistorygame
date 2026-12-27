extends RefCounted
## Kara yolu bölümlerinin (28o, 32o–37o) ortak küçük parçaları: taze toprak, gülle krateri, yumuşak kenarlı iz ve gölge, sürüklenen
## tomruk ve dal. Hepsi tek ağ; kutu, disk ve düz silindir yerine.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")

static var _leke_doku: GradientTexture2D
static var _leke_mat := {}


## Yere serili yumuşak kenarlı leke (toprakta sürükleme izi, karda yuvarlanma izi, düşen taşın gölgesi). boy: x, z (m)
static func leke(parent: Node3D, at: Vector3, boy: Vector2, renk: Color, yaw := 0.0) -> MeshInstance3D:
	if _leke_doku == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.82), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
		_leke_doku = GradientTexture2D.new()
		_leke_doku.gradient = g
		_leke_doku.fill = GradientTexture2D.FILL_RADIAL
		_leke_doku.fill_from = Vector2(0.5, 0.5)
		_leke_doku.fill_to = Vector2(1.0, 0.5)
		_leke_doku.width = 64
		_leke_doku.height = 64
	if not _leke_mat.has(renk):
		var m := StandardMaterial3D.new()
		m.albedo_color = renk
		m.albedo_texture = _leke_doku
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		m.metallic_specular = 0.05
		_leke_mat[renk] = m
	var mi := MeshInstance3D.new()
	mi.name = "Leke"
	var pm := PlaneMesh.new()
	pm.size = boy
	mi.mesh = pm
	mi.material_override = _leke_mat[renk]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


static var _kopuk_mat := {}


## Akan suda kazığın, kayanın çevresindeki köpük: önünde ince halka, ardında dağılan iz (akıntı +x). boy: x, z (m)
static func kopuk(parent: Node3D, at: Vector3, boy: Vector2, guc := 0.6) -> MeshInstance3D:
	if not _kopuk_mat.has(guc):
		var nz := FastNoiseLite.new()
		nz.seed = 17
		nz.frequency = 0.085
		var N := 96
		var im := Image.create(N, N, false, Image.FORMAT_LA8)
		for j in N:
			for i in N:
				var u := (i + 0.5) / N * 2.0 - 1.0
				var v := (j + 0.5) / N * 2.0 - 1.0
				var r := Vector2((u + 0.35) * 1.8, v).length()
				var a := smoothstep(0.2, 0.32, r) * (1.0 - smoothstep(0.34, 0.62, r))
				if u > -0.35:
					var t := (u + 0.35) / 1.35
					var iz := exp(-pow((absf(v) - 0.28 - 0.35 * t) / (0.1 + 0.12 * t), 2.0)) + 0.45 * exp(-pow(v / 0.22, 2.0))
					a = maxf(a, iz * (1.0 - smoothstep(0.15, 0.95, t)) * smoothstep(0.24, 0.34, r))
				a *= smoothstep(-0.35, 0.3, nz.get_noise_2d(i * 0.6, j * 1.6)) * (1.0 - smoothstep(0.8, 1.0, maxf(absf(u), absf(v))))
				im.set_pixel(i, j, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
		im.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(im)
		m.albedo_color = Color(0.93, 0.93, 0.88, guc)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		m.metallic_specular = 0.1
		_kopuk_mat[guc] = m
	var mi := MeshInstance3D.new()
	mi.name = "Kopuk"
	var pm := PlaneMesh.new()
	pm.size = boy
	mi.mesh = pm
	mi.material_override = _kopuk_mat[guc]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	mi.position = at
	return mi


static var _yontma_mat := {}


## Yontulmuş yapı taşı: Moloz.blok'un köşesi kırık blokları, üstünde taşçı kaleminin izleri, gözenek ve yosun lekesi (düz boyalı,
## kâğıt gibi duruyorlardı). oynar: taş taşınıyorsa dokusu kendisiyle gider (durağanlarda doku dünyaya bağlı, bloklar arası eşit ölçek)
static func yontma(parent: Node3D, liste: Array, oynar := false, ad := "Tas_Blok") -> void:
	var once := parent.get_child_count()
	Moloz.blok(parent, liste, ad)
	for i in range(once, parent.get_child_count()):
		var g := parent.get_child(i) as GeometryInstance3D
		if g != null:
			g.material_override = yontma_mat(oynar)


static func yontma_mat(oynar := false) -> StandardMaterial3D:
	if _yontma_mat.has(oynar):
		return _yontma_mat[oynar]
	var n := 256
	var genis := FastNoiseLite.new()
	genis.seed = 33
	genis.frequency = 0.011
	genis.fractal_octaves = 4
	var ince := FastNoiseLite.new()
	ince.seed = 34
	ince.frequency = 0.09
	ince.fractal_octaves = 3
	var gi := genis.get_seamless_image(n, n)
	var ii := ince.get_seamless_image(n, n)
	gi.convert(Image.FORMAT_L8)
	ii.convert(Image.FORMAT_L8)
	var gd := gi.get_data()
	var fd := ii.get_data()
	var yuk := PackedByteArray()
	yuk.resize(n * n)
	yuk.fill(150)
	var rn := RandomNumberGenerator.new()
	rn.seed = 1452
	# Kalem izleri: kısa, eğik, hemen hemen koşut çentikler (öbek öbek yön değiştirir)
	for k in 620:
		var x := rn.randi() % n
		var y := rn.randi() % n
		var aci := 0.9 + 0.35 * sin(floorf(x / 64.0) * 2.1 + floorf(y / 64.0) * 3.7) + rn.randf_range(-0.12, 0.12)
		var uz := rn.randi_range(9, 26)
		var der := rn.randi_range(18, 60)
		for j in uz:
			var px := posmod(int(x + cos(aci) * j), n)
			var py := posmod(int(y + sin(aci) * j), n)
			yuk[py * n + px] = maxi(0, mini(yuk[py * n + px], 150 - der))
			var o := py * n + posmod(px + 1, n)
			yuk[o] = mini(220, maxi(yuk[o], 150 + der / 3))
	var renk := PackedByteArray()
	renk.resize(n * n * 3)
	for i in n * n:
		var h := int(yuk[i]) + (int(fd[i]) - 128) / 3
		yuk[i] = clampi(h, 0, 255)
		var v := 206.0 + (int(gd[i]) - 128) * 0.42 + (int(fd[i]) - 128) * 0.3 + (int(yuk[i]) - 150) * 0.42
		var sicak := (int(gd[i]) - 128) * 0.1      # açık yerler sarımsı, koyu yerler gri-yeşil (nem)
		renk[i * 3] = clampi(int(v + sicak), 0, 255)
		renk[i * 3 + 1] = clampi(int(v), 0, 255)
		renk[i * 3 + 2] = clampi(int(v - sicak * 1.3), 0, 255)
	var ri := Image.create_from_data(n, n, false, Image.FORMAT_RGB8, renk)
	ri.generate_mipmaps()
	var ni := Image.create_from_data(n, n, false, Image.FORMAT_L8, yuk)
	ni.convert(Image.FORMAT_RGBA8)
	ni.bump_map_to_normal_map(3.0)
	ni.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = ImageTexture.create_from_image(ri)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(ni)
	m.normal_scale = 0.8
	m.roughness = 0.95
	m.metallic_specular = 0.2
	m.uv1_triplanar = true
	m.uv1_world_triplanar = not oynar
	m.uv1_scale = Vector3.ONE * (0.8 if not oynar else 0.9)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_yontma_mat[oynar] = m
	return m


## Yeni kazılmış toprak şeridi (kazıcıların önü): kenarı dalgalı, içi kürek izli ve çukurca, üstünde kesek ve taş. en: x, z (m)
static func taze_toprak(parent: Node3D, merkez: Vector3, en: Vector2, renk: Color, tohum := 1) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.55
	var ince := FastNoiseLite.new()
	ince.seed = tohum + 9
	ince.frequency = 2.3
	var nx := clampi(int(en.x / 0.3), 6, 110)
	var nk := clampi(int(en.y / 0.16), 6, 20)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nokta := func(i: int, k: int) -> Vector3:
		var x := (float(i) / nx - 0.5) * en.x
		var v := float(k) / nk * 2.0 - 1.0
		var yari := en.y * 0.5 * (1.0 + 0.32 * nz.get_noise_1d(x * 1.7 + (40.0 if v > 0.0 else 0.0)))
		var uc := smoothstep(0.0, 0.9, en.x * 0.5 - absf(x))
		var kenar := pow(maxf(0.0, 1.0 - absf(v)), 0.6) * uc
		var h := 0.075 * kenar * (0.75 + 1.1 * absf(ince.get_noise_2d(x, v * yari)))
		h += 0.05 * exp(-pow((absf(v) - 0.72) / 0.16, 2.0)) * uc      # kürekle iki yana atılan sırt
		return Vector3(x, h - 0.012 * (1.0 - kenar), v * yari * lerpf(0.35, 1.0, uc))
	for i in nx:
		for k in nk:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var p: Vector3 = nokta.call(i + q.x, k + q.y)
				var ic := 1.0 - absf(float(k + q.y) / nk * 2.0 - 1.0)
				st.set_color(renk.darkened(clampf(0.3 * ic + 0.3 * ince.get_noise_2d(p.x * 1.3, p.z * 1.3), 0.0, 0.45)))
				st.set_uv(Vector2(p.x, p.z) * 0.5)
				st.set_smooth_group(0)
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "TazeToprak"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.08
	mi.material_override = m
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	mi.position = merkez
	var rr := RandomNumberGenerator.new()
	rr.seed = tohum
	var ts: Array = []
	for k in int(en.x * 1.6):
		ts.append([merkez + Vector3(rr.randf_range(-0.5, 0.5) * en.x, 0.01, rr.randf_range(-0.55, 0.55) * en.y), rr.randf_range(0.05, 0.15), false])
	Moloz.serp(parent, ts, rr, "KazikTas")


## Gülle krateri: savrulmuş toprak halkası, içi çökük ve yanık, çevresine ışınsal saçılmış kesek. r: ağzın yarıçapı
static func krater(parent: Node3D, at: Vector3, r: float, renk: Color, tohum := 1) -> Node3D:
	var n := Node3D.new()
	n.name = "Krater"
	parent.add_child(n)
	n.position = at
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.9
	var N := 30
	var hal := [[0.0, 0.015, 0.62], [0.35, 0.02, 0.55], [0.62, 0.05, 0.38], [0.86, 0.2, 0.16], [1.02, 0.24, 0.0], [1.3, 0.1, 0.05], [1.75, 0.0, 0.12], [2.0, -0.03, 0.2]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nokta := func(h: int, i: int) -> Vector3:
		var a := TAU * (i % N) / N
		var u := Vector2(cos(a), sin(a))
		var o: float = hal[h][0]
		var rr := r * o * (1.0 + (0.3 * nz.get_noise_2dv(u * 2.4) + (0.16 * sin(i * 2.3) if h >= 6 else 0.0)))
		return Vector3(u.x * rr, float(hal[h][1]) * r * (1.0 + 0.7 * nz.get_noise_2dv(u * 5.0 + Vector2(o, 0))), u.y * rr)
	for h in hal.size() - 1:
		for i in N:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var p: Vector3 = nokta.call(h + q.x, i + q.y)
				st.set_color(renk.darkened(clampf(float(hal[h + q.x][2]) + 0.12 * nz.get_noise_2d(p.x * 3.0, p.z * 3.0), 0.0, 0.8)))
				st.set_smooth_group(0)
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "KraterAgi"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.05
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.set_meta("no_walk", true)
	n.add_child(mi)
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var ts: Array = []
	for k in 34:
		var a := rn.randf() * TAU
		var d := r * lerpf(1.0, 3.4, pow(rn.randf(), 1.8))
		ts.append([Vector3(cos(a) * d, 0.02, sin(a) * d), rn.randf_range(0.07, 0.24) * lerpf(1.0, 0.5, d / (r * 3.4)), false])
	Moloz.serp(n, ts, rn, "Kesek")
	return n


## Suda sürüklenen tomruk (kökü ve budağı üstünde) ya da köklenmiş çalı öbeği. Ekseni x; kökün düğümü suyun yüzünde
static func suruntu(n: Node3D, tomruk: bool, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var l: Array = []
	if tomruk:
		l.append([Vector3(-2.15, 0.02, 0.0), Vector3(2.1, -0.04, 0.06), 0.31])
		for k in 4:      # kırılmış budaklar
			var x := -1.5 + k * 0.95 + rn.randf_range(-0.2, 0.2)
			var a := rn.randf_range(-1.0, 1.0)
			var u := Vector3(0.45, cos(a), sin(a)).normalized()
			l.append([Vector3(x, 0, 0) + u * 0.16, Vector3(x, 0, 0) + u * rn.randf_range(0.5, 1.15), 0.055, 0.09])
		for k in 7:      # kök yumağı
			var a := TAU * k / 7.0
			l.append([Vector3(-2.0, sin(a) * 0.12, cos(a) * 0.12), Vector3(-2.35 - 0.2 * (k % 3), sin(a) * 0.55, cos(a) * 0.6), 0.06, 0.12])
		Mutfak.direkler(n, l, Color("4c3928"), tohum)
		return
	for k in 11:
		var a := rn.randf_range(-0.45, 0.45)
		var o := Vector3(rn.randf_range(-0.7, 0.1), rn.randf_range(0.0, 0.16), rn.randf_range(-0.3, 0.3))
		var b := o + Vector3(cos(a) * rn.randf_range(1.0, 1.8), rn.randf_range(0.02, 0.4), sin(a) * 1.3)
		l.append([o, b, rn.randf_range(0.022, 0.05), 0.05])
		var c := o.lerp(b, 0.55)
		l.append([c, c + Vector3(0.45, rn.randf_range(0.05, 0.35), rn.randf_range(-0.4, 0.4)), 0.016, 0.05])
	Mutfak.direkler(n, l, Color("5a4a34"), tohum)
	Mutfak.esya(n, "esya/el/esya_cali_demeti", Vector3(0.1, 0.12, 0.05), Vector3(0.62, 1.7, 0.55), 0.0, {"egim": Vector3(0, 0, 90)})


# ---------------------------------------------------------------- uzak köy evleri

static var _ev_ag := {}
static var _ev_mat: ShaderMaterial

## Köy evinin yüzeyi: çatıda sıra sıra alaturka kiremit, temelde moloz taş ve harç, duvarda lekeli kerpiç sıva, ahşapta damar,
## samanlıkta saz (düz boyalı kutular yakından oyuncak gibiydi). Sınıf köşenin UV.x'inde. Desen uzakta kendiliğinden söner
const EV_SH := "shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 lp;
varying vec3 ln;
varying vec3 ton;
varying float evno;
varying vec3 yatay;      // yüzeyin yatay ekseni (dünya)
float kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(kh(i), kh(i + vec2(1.0, 0.0)), f.x), mix(kh(i + vec2(0.0, 1.0)), kh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	lp = VERTEX; ln = NORMAL;
	yatay = mat3(MODEL_MATRIX) * (cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001));
	ton = pow(COLOR.rgb, vec3(2.2));
	evno = fract(dot(MODEL_MATRIX[3].xz, vec2(0.137, 0.219))) * 37.0;
}
void fragment() {
	int s = int(UV.x + 0.5);
	vec3 c = ton * (s == 1 ? 1.75 : (s == 2 ? 1.3 : (s == 0 ? 1.08 : (s == 4 ? 1.55 : 1.9))));
	bool yan = abs(ln.x) > abs(ln.z);
	float u = yan ? lp.z : lp.x;
	float egim = sqrt(max(1.0 - ln.y * ln.y, 0.05));
	float v = lp.y / egim;
	float px = fwidth(u) + fwidth(v);
	float kum = gn(vec2(u, v) * 0.9 + evno) * 0.6 + gn(vec2(u, v) * 3.1 + evno) * 0.4;
	vec3 yt = normalize(yatay);
	vec3 dn = vec3(0.0);
	if (s == 1) {      // alaturka kiremit
		c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, 0.74) * vec3(1.0, 1.0, 0.8);      // pişmiş toprak (doygun al boya gibiydi)
		float son = 1.0 - smoothstep(0.09, 0.3, px);
		float sira = v / 0.3; float si = floor(sira); float sf = fract(sira);
		float kol = u / 0.21 + 0.5 * mod(si, 2.0) * 0.12; float kf = fract(kol) - 0.5;
		float h = kh(vec2(floor(kol) + evno, si));
		c *= mix(1.0, 0.74 + 0.5 * h, son);
		c *= 1.0 - son * (0.5 * smoothstep(0.3, 0.5, abs(kf)) + 0.38 * smoothstep(0.86, 1.0, sf));
		dn = yt * kf * 1.5 * son;
		c = mix(c, vec3(0.13, 0.135, 0.075), smoothstep(0.56, 0.8, kum) * 0.5);      // yosun ve is
		c *= 0.86 + 0.28 * kum;
	} else if (s == 2) {      // moloz taş, harç
		float son = 1.0 - smoothstep(0.1, 0.34, px);
		float sira = (v + 0.05 * gn(vec2(u * 1.7, 3.0 + evno))) / 0.29; float si = floor(sira);
		float kol = u / (0.36 + 0.16 * kh(vec2(si, 7.0))) + kh(vec2(si, evno)) * 5.0;
		vec2 f = vec2(fract(kol), fract(sira)) - 0.5;
		float h = kh(vec2(floor(kol), si + evno));
		float d = max(abs(f.x) * 1.05, abs(f.y)) + 0.07 * (gn(vec2(u, v) * 9.0) - 0.5);
		float harc = smoothstep(0.38, 0.47, d);
		c *= mix(1.0, 0.66 + 0.62 * h, son);
		c = mix(c, vec3(0.30, 0.265, 0.205), harc * 0.75 * son);
		dn = (yt * f.x + vec3(0.0, f.y, 0.0)) * smoothstep(0.2, 0.46, d) * 0.9 * son;
		c *= 0.8 + 0.4 * kum;
	} else if (s == 0) {      // kerpiç sıva: su akıntısı, dökülen yerde kerpiç sıraları
		float son = 1.0 - smoothstep(0.06, 0.2, px);
		float ak = gn(vec2(u * 3.4 + evno, v * 0.45));
		c *= 0.80 + 0.26 * kum + 0.14 * ak;
		float dok = smoothstep(0.735, 0.80, gn(vec2(u, v) * 0.8 + evno * 3.0) * 0.8 + gn(vec2(u, v) * 5.0) * 0.2);
		vec2 k = vec2(u / 0.32 + 0.5 * mod(floor(v / 0.13), 2.0), v / 0.13);
		float derz = max(smoothstep(0.40, 0.48, abs(fract(k.x) - 0.5)), smoothstep(0.34, 0.46, abs(fract(k.y) - 0.5)));
		vec3 ker = vec3(0.30, 0.19, 0.105) * (0.8 + 0.4 * kh(floor(k))) * (1.0 - 0.45 * derz * son);
		c = mix(c, ker, dok * 0.9);
		c *= 1.0 - 0.10 * son * step(0.9, kh(floor(vec2(u * 14.0, v * 40.0))));      // sıvadaki saman
	} else if (s == 4) {      // saz dam
		float tel = gn(vec2(u * 26.0, v * 1.6 + evno)) * (1.0 - smoothstep(0.02, 0.09, px)) + 0.5 * smoothstep(0.02, 0.09, px);
		c *= 0.62 + 0.5 * tel + 0.3 * (kum - 0.5);
		c *= 1.0 - 0.25 * smoothstep(0.8, 1.0, fract(v / 0.55 + 0.12 * gn(vec2(u * 2.0, evno)))) * (1.0 - smoothstep(0.1, 0.4, px));
	} else {      // ahşap
		c *= 0.82 + 0.36 * gn(vec2(u * 11.0, v * 1.3) + evno);
	}
	ALBEDO = c;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * dn);
	ROUGHNESS = 1.0;
}
"


static func _ev_malzeme() -> ShaderMaterial:
	if _ev_mat == null:
		var sh := Shader.new()
		sh.code = EV_SH
		_ev_mat = ShaderMaterial.new()
		_ev_mat.shader = sh
	return _ev_mat


## Köşe renginden yüzey sınıfı: 0 sıva, 2 taş, 3 ahşap (çatı kendi sınıfını verir: 1 kiremit, 4 saz)
static func _ev_sinif(c: Color) -> Vector2:
	return Vector2(2, 0) if c.s < 0.24 and c.v > 0.4 else (Vector2(0, 0) if c.v > 0.7 else Vector2(3, 0))


## Rumeli köy evi (m): moloz taş temel, kerpiç sıva, ahşap hatıl, kapı, kepenkli iki pencere, saçaklı kırma çatı, baca. Ön yüz +z.
## tip 0: tek kat · 1: iki kat, çıkmalı · 2: ahır-samanlık (saz çatı)
static func koy_evi_ag(tip: int) -> ArrayMesh:
	if _ev_ag.has(tip):
		return _ev_ag[tip]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kutu := func(boy: Vector3, m: Vector3, c: Color) -> void:
		for u: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD]:
			var a := Vector3(u.y, u.z, u.x).abs() if u.abs() != Vector3.UP else Vector3.RIGHT
			var b := u.cross(a)
			var k: Array[Vector3] = [u + a + b, u + a - b, u - a - b, u - a + b]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(u)
				st.set_uv(_ev_sinif(c))
				st.set_color(c.darkened(0.14 if k[i].y < 0.0 and boy.y > 1.0 else 0.0))
				st.add_vertex(m + k[i] * boy * 0.5)
	var cati := func(w: float, d: float, y: float, h: float, c: Color, kirma: float) -> void:
		# Dört yüz (kırma çatı); saçak altı koyu
		var A := Vector3(-w * 0.5, y, d * 0.5)
		var B := Vector3(w * 0.5, y, d * 0.5)
		var C := Vector3(w * 0.5, y, -d * 0.5)
		var E := Vector3(-w * 0.5, y, -d * 0.5)
		var S0 := Vector3(-w * 0.5 + kirma, y + h, 0)
		var S1 := Vector3(w * 0.5 - kirma, y + h, 0)
		for f: Array in [[A, B, S1, S0], [C, E, S0, S1], [B, C, S1, S1], [E, A, S0, S0], [E, C, B, A]]:
			var n := ((f[1] as Vector3) - (f[0] as Vector3)).cross((f[2] as Vector3) - (f[0] as Vector3)).normalized()      # dışa (içe bakıyordu: kiremit saçak altında, dam koyuydu)
			for i: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(n)
				st.set_uv(Vector2(3 if n.y < -0.5 else (4 if c.h > 0.09 else 1), 0))
				st.set_color(Color("3a2e24") if n.y < -0.5 else c.darkened(0.12 if (f[i] as Vector3).y < y + 0.1 else 0.0))
				st.add_vertex(f[i])
	var siva := Color("c9b48e")
	var tas := Color("8d8474")
	var ah := Color("4e3a28")
	var kir := Color("8a4f36")
	var koyu := Color("241c16")
	# Yan ve arka yüzde birer kepenkli pencere (üç yüz bomboştu)
	var pencere := func(o: Vector3, yan: bool) -> void:
		kutu.call(Vector3(0.1, 0.98, 0.94) if yan else Vector3(0.94, 0.98, 0.1), o, ah)
		kutu.call(Vector3(0.14, 0.8, 0.72) if yan else Vector3(0.72, 0.8, 0.14), o, koyu)
	match tip:
		0:
			kutu.call(Vector3(7.2, 5.6, 5.0), Vector3(0, -2.2, 0), tas)      # temel yamaçta aşağıya iner (altından gök görünüyordu)
			kutu.call(Vector3(7.0, 2.3, 4.8), Vector3(0, 1.7, 0), siva)
			kutu.call(Vector3(7.1, 0.16, 4.9), Vector3(0, 1.75, 0), ah)
			cati.call(8.3, 6.1, 2.8, 1.75, kir, 2.2)
			kutu.call(Vector3(0.6, 1.3, 0.6), Vector3(-1.9, 4.1, -0.5), tas)
			kutu.call(Vector3(1.0, 1.95, 0.12), Vector3(0.3, 1.0, 2.42), ah.darkened(0.2))
			pencere.call(Vector3(-3.5, 1.65, 0.5), true)
			pencere.call(Vector3(3.5, 1.65, -0.7), true)
			pencere.call(Vector3(1.6, 1.65, -2.4), false)
			for x: float in [-2.2, 2.4]:
				kutu.call(Vector3(0.75, 0.8, 0.08), Vector3(x, 1.65, 2.42), koyu)
				kutu.call(Vector3(0.4, 0.86, 0.1), Vector3(x - 0.6, 1.65, 2.44), ah)
				kutu.call(Vector3(0.4, 0.86, 0.1), Vector3(x + 0.6, 1.65, 2.44), ah)
		1:
			kutu.call(Vector3(6.6, 7.4, 5.4), Vector3(0, -1.3, 0), tas)
			kutu.call(Vector3(6.6, 2.5, 6.3), Vector3(0, 3.65, 0.45), siva.lightened(0.08))
			kutu.call(Vector3(6.75, 0.2, 6.45), Vector3(0, 2.45, 0.45), ah)
			kutu.call(Vector3(6.7, 0.14, 6.4), Vector3(0, 4.0, 0.45), ah)
			for x: float in [-2.9, 0.0, 2.9]:
				kutu.call(Vector3(0.18, 0.9, 0.75), Vector3(x, 1.95, 2.95), ah)      # çıkmanın payandaları
			cati.call(8.0, 7.7, 4.9, 1.9, kir.darkened(0.08), 2.8)
			kutu.call(Vector3(0.65, 1.5, 0.65), Vector3(1.7, 6.1, -0.6), tas)
			kutu.call(Vector3(1.3, 1.9, 0.12), Vector3(-1.2, 0.95, 2.72), ah.darkened(0.2))
			for x: float in [-3.3, 3.3]:
				pencere.call(Vector3(x, 3.3, 1.7), true)
				pencere.call(Vector3(x, 3.3, -0.9), true)
			pencere.call(Vector3(-1.4, 3.3, -2.7), false)
			pencere.call(Vector3(1.3, 3.3, -2.7), false)
			for x: float in [-2.1, 0.0, 2.1]:
				kutu.call(Vector3(0.7, 1.0, 0.08), Vector3(x, 3.3, 3.62), koyu)
				kutu.call(Vector3(0.34, 1.06, 0.1), Vector3(x - 0.54, 3.3, 3.64), ah)
				kutu.call(Vector3(0.34, 1.06, 0.1), Vector3(x + 0.54, 3.3, 3.64), ah)
		_:
			kutu.call(Vector3(5.6, 5.8, 4.0), Vector3(0, -1.4, 0), tas.darkened(0.08))
			kutu.call(Vector3(5.5, 0.8, 3.9), Vector3(0, 1.8, 0), ah.lightened(0.15))
			cati.call(6.8, 5.4, 2.0, 2.3, Color("9a8450"), 0.9)
			kutu.call(Vector3(1.6, 1.8, 0.12), Vector3(0.0, 0.9, 2.02), koyu)
	var ag := st.commit()
	_ev_ag[tip] = ag
	return ag


## Köy: yerler [Vector3 yer, yaw (rad), tip]. Üç çoklu ağ. Döndürür: [ev düğümleri, gece yanacak pencerelerin dönüşümleri]
static func koy(parent: Node3D, yerler: Array, tohum := 1) -> Array:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var xf := [[], [], []]
	var rk := [[], [], []]
	var pen: Array = []
	var gv := StaticBody3D.new()      # duvarlar katı (saçak değil)
	gv.name = "KoyDuvar"
	parent.add_child(gv)
	for y: Array in yerler:
		var tip: int = y[2]
		var t := Transform3D(Basis(Vector3.UP, y[1]) * Basis.from_scale(Vector3.ONE * rn.randf_range(0.9, 1.12)), y[0])
		(xf[tip] as Array).append(t)
		var ks := CollisionShape3D.new()
		var kb := BoxShape3D.new()
		kb.size = ([Vector3(7.0, 6.0, 4.8), Vector3(6.6, 9.0, 5.6), Vector3(5.6, 6.0, 4.0)][tip] as Vector3) * t.basis.x.length()
		ks.shape = kb
		ks.transform = Transform3D(t.basis.orthonormalized(), t * Vector3(0, 0.6 if tip != 1 else 1.4, 0))
		gv.add_child(ks)
		var k := rn.randf_range(0.78, 1.0)
		(rk[tip] as Array).append(Color(k, k * rn.randf_range(0.94, 1.0), k * rn.randf_range(0.86, 0.98)))
		if tip < 2 and rn.randf() < 0.55:
			var xs: Array = [-2.2, 2.4] if tip == 0 else [-2.1, 0.0, 2.1]
			var p := Vector3(xs[rn.randi() % xs.size()], 1.65 if tip == 0 else 3.3, 2.48 if tip == 0 else 3.68)
			pen.append(t * Transform3D(Basis.from_scale(Vector3(0.7, 0.78 if tip == 0 else 0.95, 1)), p))
	var evler: Array = []
	for i in 3:
		if not (xf[i] as Array).is_empty():
			evler.append(Scenery.scatter(parent, koy_evi_ag(i), xf[i], rk[i], _ev_malzeme()))
	return [evler, pen]


## Gece: evlerin birkaç penceresinde kandil ışığı (tek çoklu ağ, ışık kaynağı yok)
static func pencere_isigi(parent: Node3D, xf: Array) -> Node3D:
	if xf.is_empty():
		return null
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.68, 0.3)
	m.disable_fog = true
	return Scenery.scatter(parent, q, xf, [], m)


## İki direğin arasında kurumaya asılmış balık ağı: baklava gözlü iplik örgü, ortası sarkık, alt kenarında mantar ve kurşun. a, b: üst köşeler
static func balik_agi(parent: Node3D, a: Vector3, b: Vector3, boy: float, renk := Color("6a6448"), tohum := 1) -> MeshInstance3D:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.5
	var yan := b - a
	var en := yan.length()
	var u := yan / en
	var on := u.cross(Vector3.UP).normalized()
	var goz := 0.105
	var nx := int(en / goz)
	var ny := int(boy / goz)
	var nokta := func(i: float, j: float) -> Vector3:
		var s := i / nx
		var t := j / ny
		var sark := 0.14 * sin(s * PI) + 0.05 * absf(sin(s * PI * 3.0))
		return a + yan * s + Vector3(0, -sark - boy * t * (0.86 + 0.14 * sin(s * 5.0 + 1.0)), 0) + on * (0.16 * t * sin(s * 7.0 + tohum) + 0.05 * nz.get_noise_2d(i, j))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ip := func(p: Vector3, q: Vector3, r: float, c: Color) -> void:
		var d := (q - p).normalized()
		for w: Vector3 in [d.cross(on).normalized() * r, on * r]:
			for v: Vector3 in [p - w, p + w, q + w, p - w, q + w, q - w]:
				st.set_normal(on)
				st.set_color(c)
				st.add_vertex(v)
	for i in nx + 1:
		for j in ny:
			if i + 1 <= nx:
				ip.call(nokta.call(i + 0.5 * (j % 2), j), nokta.call(minf(i + 0.5 * ((j + 1) % 2), nx), j + 1), 0.0032, renk)
				ip.call(nokta.call(minf(i + 0.5 * (j % 2), nx), j), nokta.call(minf(i + 0.5 * ((j + 1) % 2) + (1.0 if j % 2 == 1 else 0.0), nx), j + 1), 0.0032, renk.darkened(0.12))
	for i in nx:
		ip.call(nokta.call(i, 0), nokta.call(i + 1, 0), 0.011, renk.lightened(0.15))
		ip.call(nokta.call(i, ny), nokta.call(i + 1, ny), 0.008, renk.darkened(0.2))
	var mi := MeshInstance3D.new()
	mi.name = "BalikAgi"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mi.material_override = m
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	var mantar: Array = []
	for k in int(en / 0.32):
		var p: Vector3 = nokta.call((k + 0.5) / int(en / 0.32) * nx, ny)
		mantar.append([p - u * 0.045, p + u * 0.045, 0.032])
	Mutfak.direkler(parent, mantar, Color("9a6e42"), tohum)
	return mi


static var _orgu_mat := {}


static func _orgu_malzeme(renk: Color) -> StandardMaterial3D:
	if _orgu_mat.has(renk):
		return _orgu_mat[renk]
	var m := Props.mat(renk, 0.0, false, "rubble", false).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_orgu_mat[renk] = m
	return m


## Örgünün uzaktan da okunan lekeleri (çarpan): iri taş yamaları, tepeden inen yağmur izi, dipte nem ve yosun, en üstte yeni
## örülmüş açık sıralar. Küçük taş dokusu 50 m ötede tek renge eriyor, sur ve burç pürsüz bir boru gibi kalıyordu.
static func _orgu_renk(p: Vector3, y0: float, y1: float, nz: FastNoiseLite, taze: float) -> Color:
	var iri := nz.get_noise_3d(p.x * 0.3, p.y * 0.42, p.z * 0.3)
	var ufak := nz.get_noise_3d(p.x * 2.3 + 40.0, p.y * 2.9, p.z * 2.3)
	var t := 0.8 + iri * 0.3 + ufak * 0.22
	t *= 1.0 - 0.26 * smoothstep(0.02, 0.4, nz.get_noise_3d(p.x * 1.5 - 90.0, p.y * 0.07, p.z * 1.5))
	var c := Color(t, t * 0.99, t * 0.965)
	var dip := smoothstep(3.0, 0.2, p.y - y0 + iri * 2.4)
	c = c.lerp(Color(0.42, 0.45, 0.32), dip * 0.55)
	if taze > 0.0:
		c = c.lerp(Color(0.98, 0.95, 0.88), smoothstep(y1 - taze, y1 - taze + 0.4, p.y + iri * 1.6) * 0.6)
	return Color(clampf(c.r, 0.1, 1.0), clampf(c.g, 0.1, 1.0), clampf(c.b, 0.1, 1.0))


## [satır][sütun] nokta ızgarasını yüze çevirir; dis: yüzün baktığı yön (sarım ona göre seçilir)
static func _izgara(st: SurfaceTool, g: Array, grup: int, dis: Callable, y0: float, y1: float, nz: FastNoiseLite, taze: float) -> void:
	st.set_smooth_group(grup)
	for j in g.size() - 1:
		for i in (g[j] as Array).size() - 1:
			var a: Vector3 = g[j][i]
			var b: Vector3 = g[j][i + 1]
			var c: Vector3 = g[j + 1][i + 1]
			var d: Vector3 = g[j + 1][i]
			var n: Vector3 = dis.call((a + c) * 0.5)
			var l: Array = [a, b, c, a, c, d]
			if (b - a).cross(c - a).dot(n) > 0.0:      # Godot ön yüzü saat yönü
				l = [a, c, b, a, d, c]
			for p: Vector3 in l:
				st.set_color(_orgu_renk(p, y0, y1, nz, taze))
				st.add_vertex(p)


static func _orgu_nz(tohum: int) -> FastNoiseLite:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.5
	nz.fractal_octaves = 2
	return nz


## Moloz taş örgülü burç gövdesi: dibi şevli, yüzü hafif bombeli, iskele hatıllarının delikleri sıra sıra. c: eksen (y yok sayılır)
static func orgu_kule(parent: Node3D, c: Vector3, r: float, y0: float, y1: float, renk: Color, tohum: int, sev := 0.4, taze := 3.0) -> void:
	var nz := _orgu_nz(tohum)
	var kat := maxi(6, int((y1 - y0) / 0.75))
	var yan := maxi(36, int(TAU * r / 0.95))
	var g: Array = []
	for j in kat + 1:
		var y := lerpf(y0, y1, float(j) / kat)
		var s: Array = []
		for i in yan + 1:
			var a := TAU * float(i % yan) / yan
			var rr := r - 0.05 + sev * pow(clampf(1.0 - (y - y0) / 3.0, 0.0, 1.0), 1.5)
			rr += nz.get_noise_3d(sin(a) * r * 1.6, y * 1.6, cos(a) * r * 1.6) * 0.09
			s.append(Vector3(c.x + sin(a) * rr, y, c.z + cos(a) * rr))
		g.append(s)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_izgara(st, g, 1, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0, p.z - c.z), y0, y1, nz, taze)
	var ust: Array = [g[kat]]      # tepe döşemesi
	for k in range(1, 4):
		var s: Array = []
		for p: Vector3 in g[kat]:
			s.append(Vector3(c.x, y1, c.z).lerp(p, [1.0, 0.66, 0.33, 0.0][k]))
		ust.append(s)
	_izgara(st, ust, 2, func(_p: Vector3) -> Vector3: return Vector3.UP, y0 - 9.0, y1 + 9.0, nz, 0.0)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "OrguKule"
	mi.mesh = st.commit()
	mi.material_override = _orgu_malzeme(renk)
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	var del: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var yd := y0 + 2.5
	while yd < y1 - 1.0:
		var adet := int(TAU * r / 2.7)
		for i in adet:
			var a := TAU * (float(i) + rn.randf_range(-0.12, 0.12)) / adet
			del.append([Vector3(c.x + sin(a) * (r + 0.03), yd + rn.randf_range(-0.07, 0.07), c.z + cos(a) * (r + 0.03)), Vector3(sin(a), 0, cos(a))])
		yd += 2.1
	delikler(parent, del, tohum)


## İskele hatıllarının sökülünce kalan delikleri: köşeleri düzensiz karanlık oyuklar. l: [[yer, dışa yön], …]; tek ağ
static func delikler(parent: Node3D, l: Array, tohum := 1) -> void:
	if l.is_empty():
		return
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum + 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d: Array in l:
		var n: Vector3 = d[1]
		var u := Vector3(n.z, 0, -n.x)
		var k: Array = []
		for s: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			k.append((d[0] as Vector3) + u * s.x * rn.randf_range(0.08, 0.125) + Vector3(0, s.y * rn.randf_range(0.075, 0.115), 0))
		var ters := ((k[1] as Vector3) - (k[0] as Vector3)).cross((k[2] as Vector3) - (k[0] as Vector3)).dot(n) > 0.0
		for i: int in ([0, 2, 1, 0, 3, 2] if ters else [0, 1, 2, 0, 2, 3]):
			st.set_normal(n)
			st.add_vertex(k[i])
	var mi := MeshInstance3D.new()
	mi.name = "HatilDeligi"
	mi.mesh = st.commit()
	mi.material_override = Props.mat(Color("231d17"), 0.0, false, "", false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)


## Yamaca basamaklanan perde duvar, tek ağ. l: [[orta (x, z), yön°, en, boy, alt y, üst y, zemin y], …]
static func orgu_duvar(parent: Node3D, l: Array, renk: Color, tohum: int, taze := 2.0) -> void:
	var nz := _orgu_nz(tohum)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var del: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	for n in l.size():
		var o := Vector3(l[n][0].x, 0, l[n][0].z)
		var ba := Basis(Vector3.UP, deg_to_rad(float(l[n][1])))
		var en: float = float(l[n][2]) * 0.5
		var boy: float = float(l[n][3]) * 0.5
		var a: float = l[n][4]
		var u: float = l[n][5]
		var zem: float = l[n][6]
		var ns := maxi(2, int(boy * 2.0 / 1.0))
		var nk := maxi(3, int((u - a) / 0.85))
		for s: float in [-1.0, 1.0]:
			var g: Array = []
			for j in nk + 1:
				var sat: Array = []
				for i in ns + 1:
					var q := o + ba * Vector3(s * en, 0, lerpf(-boy, boy, float(i) / ns))
					q.y = lerpf(a, u, float(j) / nk)
					var it := 0.01 + nz.get_noise_3d(q.x * 1.5, q.y * 1.5, q.z * 1.5) * 0.09 + 0.22 * pow(clampf(1.0 - (q.y - zem) / 2.4, 0.0, 1.0), 1.5)
					sat.append(q + ba.x * s * it)
				g.append(sat)
			var yon := ba.x * s
			_izgara(st, g, 1 + n * 4 + (0 if s < 0.0 else 1), func(_p: Vector3) -> Vector3: return yon, zem, u, nz, taze)
			for i in int(boy * 2.0 / 2.6):
				var y := zem + 2.4
				while y < u - 0.9:
					del.append([o + ba * Vector3(s * (en + 0.06), y + rn.randf_range(-0.07, 0.07), -boy + 1.3 + i * 2.6 + rn.randf_range(-0.3, 0.3)), yon])
					y += 2.1
		var tepe: Array = []
		for s: float in [-1.0, 1.0]:
			tepe.append([o + ba * Vector3(-en, u, s * boy), o + ba * Vector3(0, u, s * boy), o + ba * Vector3(en, u, s * boy)])
		_izgara(st, tepe, 1 + n * 4 + 2, func(_p: Vector3) -> Vector3: return Vector3.UP, zem - 9.0, u + 9.0, nz, 0.0)
		for s: float in [-1.0, 1.0]:      # basamağın alnı
			var g: Array = []
			for j in nk + 1:
				var y := lerpf(a, u, float(j) / nk)
				g.append([o + ba * Vector3(-en, y, s * boy), o + ba * Vector3(0, y, s * boy), o + ba * Vector3(en, y, s * boy)])
			var yon := ba.z * s
			_izgara(st, g, 1 + n * 4 + 3, func(_p: Vector3) -> Vector3: return yon, zem, u, nz, taze)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "OrguDuvar"
	mi.mesh = st.commit()
	mi.material_override = _orgu_malzeme(renk)
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	delikler(parent, del, tohum)


static var _kaba: Array = []


## Ocaktan yeni gelmiş kaba blok (birim boy, dört çeşit): kenarı yuvarlanmış, köşesi kırık, yüzü tokmak izli (yığındaki taşlar
## cetvelle çizilmiş kutu gibiydi)
static func kaba_tas() -> Array:
	if not _kaba.is_empty():
		return _kaba
	for v in 4:
		var nz := FastNoiseLite.new()
		nz.seed = 700 + v
		nz.frequency = 1.5
		nz.fractal_octaves = 3
		var rn := RandomNumberGenerator.new()
		rn.seed = 710 + v
		var kes: Array = []      # kırık köşeler: [yön, uzaklık]
		for k in 3:
			var y := Vector3([-1.0, 1.0][rn.randi() % 2], [-1.0, 1.0][rn.randi() % 2] * rn.randf_range(0.4, 1.0), [-1.0, 1.0][rn.randi() % 2]).normalized()
			kes.append([y, rn.randf_range(0.6, 0.72)])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var N := 7
		for e in 3:
			for s: float in [-1.0, 1.0]:
				var g: Array = []
				for j in N + 1:
					var sat: Array = []
					for i in N + 1:
						var p := Vector3.ZERO
						p[e] = s * 0.5
						p[(e + 1) % 3] = float(i) / N - 0.5
						p[(e + 2) % 3] = float(j) / N - 0.5
						var ic := p.clamp(Vector3.ONE * -0.44, Vector3.ONE * 0.44)
						var dn := (p - ic).normalized()
						p = ic + dn * 0.06 + dn * nz.get_noise_3dv(p * 2.0) * 0.07
						for k: Array in kes:
							var f: float = p.dot(k[0]) - float(k[1])
							if f > 0.0:
								p -= (k[0] as Vector3) * f * 0.9
						sat.append(p)
					g.append(sat)
				for j in N:
					for i in N:
						var a: Vector3 = g[j][i]
						var b: Vector3 = g[j][i + 1]
						var c: Vector3 = g[j + 1][i + 1]
						var d: Vector3 = g[j + 1][i]
						var l: Array = [a, b, c, a, c, d]
						if (b - a).cross(c - a).dot(a + c) > 0.0:
							l = [a, c, b, a, d, c]
						for q: Vector3 in l:
							st.set_color(Color.WHITE)
							st.add_vertex(q)
		st.generate_normals()
		_kaba.append(st.commit())
	return _kaba


## Kaba blok yığını; liste yontma ile aynı biçimde: [[taban ortası, boy, yaw°, renk], …]
static func kaba(parent: Node3D, liste: Array, ad := "KabaTas") -> void:
	var xf := [[], [], [], []]
	var rk := [[], [], [], []]
	for n in liste.size():
		var l: Array = liste[n]
		var boy: Vector3 = l[1]
		(xf[n % 4] as Array).append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(l[2]) + (180.0 if n % 3 == 0 else 0.0))) * Basis.from_scale(boy * 1.03), (l[0] as Vector3) + Vector3(0, boy.y * 0.5, 0)))
		(rk[n % 4] as Array).append(l[3])
	for i in 4:
		if (xf[i] as Array).is_empty():
			continue
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, kaba_tas()[i], xf[i], rk[i], yontma_mat(false))
		mi.name = "%s%d" % [ad, i]
		mi.set_meta("no_walk", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Açık kayığın içi: su yüzünün üstünde enine döşeme tahtaları ve oturaklar; Mutfak.kalaslar girdisi döner. Gövdenin dibi su düzeyinin
## altında: içinden deniz görünüyor, kürekçi suyun üstünde havada oturuyordu. ks: LowPoly.hull kesitleri; y: döşemenin üstü;
## oturak: [[z, y], …]; t: kayığın yerleşimi
static func kayik_tahta(ks: Array, y: float, oturak: Array, t := Transform3D.IDENTITY, renk := Color("7d6044")) -> Array:
	var Gemi: GDScript = load("res://scripts/level/gemi.gd")
	var l: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = 4177
	var z := float(ks[0]["z"]) + 0.08
	var son := float(ks[ks.size() - 1]["z"]) - 0.08
	var b := t.basis.orthonormalized()
	while z < son:
		var e := rn.randf_range(0.16, 0.22)
		var w := minf(float(Gemi.en(ks, y - 0.03, z)), float(Gemi.en(ks, y - 0.03, z + e))) - 0.02
		if w > 0.07:
			l.append([Vector3(w * 2.0, 0.032, e - 0.003), t * Vector3(0, y - 0.016 - rn.randf() * 0.004, z + e * 0.5), renk.darkened(rn.randf_range(0.0, 0.26)), b])
		z += e
	for o: Array in oturak:
		var w := minf(float(Gemi.en(ks, float(o[1]) - 0.02, float(o[0]) - 0.13)), float(Gemi.en(ks, float(o[1]) - 0.02, float(o[0]) + 0.13))) - 0.02
		l.append([Vector3(w * 2.0, 0.045, 0.27), t * Vector3(0, float(o[1]) - 0.022, float(o[0])), renk.lightened(rn.randf_range(0.02, 0.12)), b])
	return l


static var _bahar := {}


## Mart başının yapraksız meşesi, karaağacı: gövdeden ince dala dallanır, ucunda yeni kabaran tomurcuk. Boy ~7 m, tek ağ,
## köşe renkli (Trakya'nın Mart kırında yaz yeşili çınar ve servi duruyordu)
static func bahar_agaci(v: int) -> ArrayMesh:
	if _bahar.has(v):
		return _bahar[v]
	var rn := RandomNumberGenerator.new()
	rn.seed = 351 + v * 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ucgen := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, r: Color) -> void:
		for p: Vector3 in [a, b, c]:
			st.set_normal(n)
			st.set_color(r)
			st.add_vertex(p)
	var boru := func(a: Vector3, b: Vector3, ra: float, rb: float, kenar: int, r: Color) -> void:
		var y := (b - a).normalized()
		var u := y.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var w := y.cross(u)
		a -= y * ra * 0.35      # ekler birbirine girer (gövde dirseklerinde halka gibi yarık görünüyordu)
		if kenar <= 2:      # ince dal: tek şerit
			var n := (Vector3.UP + w).normalized()
			ucgen.call(a - u * ra, a + u * ra, b + u * rb, n, r)
			ucgen.call(a - u * ra, b + u * rb, b - u * rb, n, r)
			return
		for i in kenar:
			var d0 := u * cos(TAU * i / kenar) + w * sin(TAU * i / kenar)
			var d1 := u * cos(TAU * (i + 1) / kenar) + w * sin(TAU * (i + 1) / kenar)
			var n := (d0 + d1).normalized()
			var ton := r.darkened(0.16 * (0.5 - 0.5 * n.y) + 0.05 * (i % 2))
			ucgen.call(a + d0 * ra, b + d0 * rb, b + d1 * rb, n, ton)
			ucgen.call(a + d0 * ra, b + d1 * rb, a + d1 * ra, n, ton)
	# Gövde ve kalın dal: p, m, e'den geçen tek kıvrık boru; dibi (kökte ya da dal ağzında) kalınlaşır, eti yumru yumru. UV: çevre 0…1 ve
	# boy (m); UV2.x: kabuk çatlağının çevredeki sayısı (0: ince dal, çatlaksız). Parça parça düz boruydu
	var kalin := func(p: Vector3, m: Vector3, e: Vector3, r0: float, r1: float, kol: float, gen: float, S: int, H: int, renk: Color, ev: float) -> void:
		var kt := m * 2.0 - (p + e) * 0.5
		var boy := p.distance_to(m) + m.distance_to(e)
		var sy := maxf(6.0, roundf(TAU * r0 / 0.05))
		var nok: Array = []      # halka: [[konum, normal], …]
		var u := (kt - p).normalized().cross(Vector3(0.31, 0.2, 0.93)).normalized()
		for j in H + 1:
			var t := pow(float(j) / H, 1.35)
			var o := p.lerp(kt, t).lerp(kt.lerp(e, t), t)
			var y := (kt - p).lerp(e - kt, t).normalized()
			u = (u - y * u.dot(y)).normalized()
			var w := y.cross(u)
			var dip := exp(-t * boy / gen)
			var hr: Array = []
			for i in S + 1:
				var a := TAU * (i % S) / S
				var d := u * cos(a) + w * sin(a)
				var yum := 0.07 * sin(a * 2.0 + ev + t * 2.3) + 0.05 * sin(a * 3.0 - ev * 1.7 + t * 4.1) + dip * kol * (0.45 * sin(a * 4.0 + ev * 2.0) + 0.2 * sin(a * 7.0 + ev))
				hr.append([o + d * lerpf(r0, r1, t) * (1.0 + kol * dip + yum), d, Vector2(float(i) / S, t * boy)])
			nok.append(hr)
		for j in H:
			for i in S:
				for q: Vector2i in [Vector2i(j, i), Vector2i(j + 1, i), Vector2i(j + 1, i + 1), Vector2i(j, i), Vector2i(j + 1, i + 1), Vector2i(j, i + 1)]:
					var c: Array = nok[q.x][q.y]
					st.set_normal(c[1])
					st.set_color(renk)
					st.set_uv(c[2])
					st.set_uv2(Vector2(sy, 0.0))
					st.add_vertex(c[0])
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
	var sars := func(g: float) -> Vector3:
		return Vector3(rn.randf_range(-g, g), rn.randf_range(-g, g), rn.randf_range(-g, g))
	var kabuk: Color = [Color("6b5d4d"), Color("5d5244"), Color("776652")][v % 3]
	var tom: Color = [Color("8c8a4c"), Color("94704e"), Color("7f8a48")][v % 3]
	var yigin: Array = [[Vector3(0, -0.3, 0), (Vector3.UP + (sars.call(0.1) as Vector3)).normalized(), rn.randf_range(2.1, 2.7), 0.21, 0, 0.0]]
	while not yigin.is_empty():
		var d: Array = yigin.pop_back()
		var p: Vector3 = d[0]
		var y: Vector3 = d[1]
		var L: float = d[2]
		var r: float = d[3]
		var k: int = d[4]
		var kenar: int = [10, 7, 5, 3, 2, 2][k]
		var renk := kabuk.lerp(Color("85705a"), k / 6.0)
		var m := p + (y + (sars.call(0.09) as Vector3)).normalized() * L * 0.5
		var e := m + (y + (sars.call(0.17) as Vector3) + Vector3(0, 0.08, 0)).normalized() * L * 0.5
		var re := maxf(r * 0.7, 0.011)
		if k == 0:      # kök boğazı yayılır, kök damarları seçilir
			kalin.call(p, m, e, r, re, 0.75, 0.55, 14, 11, renk, float(v))
		elif k <= 2:      # dal ağzı kalın başlar, gövdenin içinden çıkar
			kalin.call(p - y * r * 0.8, m, e, r, re, float(d[5]), r * 2.6, 9 if k == 1 else 6, 6 if k == 1 else 4, renk, float(yigin.size()) * 1.3 + v)
		else:
			boru.call(p, m, r, (r + re) * 0.5, kenar, renk)
			boru.call(m, e, (r + re) * 0.5, re, kenar, renk)
		if v >= 3 and k >= 3:      # erik, badem: yaprak gelmeden açan çiçek
			for i in 5:
				var q := p.lerp(e, rn.randf()) + (sars.call(0.09) as Vector3)
				var u := (sars.call(1.0) as Vector3).normalized() * rn.randf_range(0.05, 0.1)
				var w := (sars.call(1.0) as Vector3).normalized() * rn.randf_range(0.05, 0.1)
				ucgen.call(q - u, q + w, q + u, Vector3.UP, (Color("e6d6d2") if v == 3 else Color("dfbfc4")).darkened(rn.randf_range(0.0, 0.16)))
		elif k >= 4:      # tomurcuk
			for i in 2:
				var q := m.lerp(e, 0.35 + 0.65 * i) + (sars.call(0.05) as Vector3)
				var u := (sars.call(1.0) as Vector3).normalized() * rn.randf_range(0.035, 0.07)
				var w := (sars.call(1.0) as Vector3).normalized() * rn.randf_range(0.035, 0.07)
				ucgen.call(q - u, q + w, q + u, Vector3.UP, tom.lightened(rn.randf_range(-0.05, 0.18)))
		if k >= 5:
			continue
		var adet: int = [3, 3, 2, 3, 2][k]
		var eks := y.cross(Vector3(0.5, 0.1, 0.8)).normalized()
		var bas := rn.randf() * TAU
		for i in adet:
			var ek := eks.rotated(y, bas + TAU * i / adet + rn.randf_range(-0.4, 0.4))
			var yy := y.rotated(ek, deg_to_rad(rn.randf_range(14.0, 26.0) if i == 0 else rn.randf_range(28.0, 50.0)))
			yigin.append([e, (yy + Vector3(0, 0.14, 0)).normalized(), L * (rn.randf_range(0.7, 0.86) if i == 0 else rn.randf_range(0.56, 0.76)), maxf(re * (0.86 if i == 0 else 0.62), 0.011), k + 1, 0.28 if i == 0 else 0.6])
	var am := st.commit()
	_bahar[v] = am
	return am


static var _bahar_mat: ShaderMaterial

## Meşe, karaağaç kabuğu: boyuna uzun, birbirine geçen levhalar ve aralarında derin çatlak; dibinde nem ve yosun, üstünde boz liken.
## Uzakta söner. (Düz renkli gövde pürüzsüz boru gibiydi)
const KABUK_SH := """shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
varying vec3 rk;
varying vec3 yer;
void vertex() {
	rk = pow(COLOR.rgb, vec3(2.2));
	yer = VERTEX;
}
float kr(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// boyuna levhalar: en yakın iki göz arasındaki sınıra uzaklık (çevrede n gözde bir kapanır)
vec2 levha(vec2 p, float n) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 c = g + o;
			c.x = mod(c.x, n);
			vec2 h = vec2(kr(c + 3.1), kr(c + 17.7));
			vec2 d = o + 0.1 + 0.8 * h - f;
			float m = dot(d, d);
			if (m < a) { b = a; a = m; id = h.x; } else if (m < b) { b = m; }
		}
	}
	return vec2(sqrt(b) - sqrt(a), id);
}
void fragment() {
	vec3 c = rk;
	if (UV2.x > 0.5) {
		float n = floor(UV2.x + 0.5);
		vec2 p = vec2(UV.x * n, UV.y * 5.5);
		float px = max(fwidth(p.y), fwidth(UV.y) * n);
		float yak = 1.0 - smoothstep(0.35, 1.3, px);
		c *= mix(0.86, 1.0, yak);
		if (yak > 0.01) {
			p.x += 0.35 * sin(p.y * 1.7) + 0.2 * sin(p.y * 4.3 + 1.0);
			vec2 l = levha(p, n);
			float h = smoothstep(0.02, 0.34, l.x);
			float ince = kr(floor(vec2(UV.x * n * 7.0, UV.y * 46.0)));
			c *= mix(1.0, mix(0.34, 1.12, h) * (0.82 + 0.34 * l.y) * (0.93 + 0.14 * ince), yak);
			// levhanın kabartısı
			vec3 dx = dFdx(VERTEX);
			vec3 dy = dFdy(VERTEX);
			vec3 r1 = cross(dy, NORMAL);
			vec3 r2 = cross(NORMAL, dx);
			float det = dot(dx, r1);
			vec3 eg = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.011 * yak;
			NORMAL = normalize(abs(det) * NORMAL - eg);
		}
		float lk = sin(yer.x * 9.0 + yer.y * 3.1) * sin(yer.y * 4.7 + yer.z * 8.0) * 0.5 + 0.5;
		c = mix(c, vec3(0.30, 0.31, 0.25) * (0.7 + 0.5 * lk), smoothstep(0.72, 0.95, lk) * 0.4);
		float nem = 1.0 - smoothstep(0.1, 0.9, yer.y + 0.25 * lk);
		c = mix(c, vec3(0.075, 0.085, 0.04), nem * 0.45);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""


static func bahar_malzeme() -> ShaderMaterial:
	if _bahar_mat == null:
		var sh := Shader.new()
		sh.code = KABUK_SH
		_bahar_mat = ShaderMaterial.new()
		_bahar_mat.shader = sh
	return _bahar_mat


## Mart kırının ağaçları: yer yer koru olan yapraksız meşe/karaağaç, köy bahçesinde ve yol boyunda çiçekte erik ve badem, böğürtlen
## çalısı. aday: () -> Vector3 (y yok sayılır); h: zemin; oran: [meşe, meyve, çalı]
static func bahar_koru(parent: Node3D, adet: int, aday: Callable, yasak: Array, h: Callable, oran: Array, tohum: int) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var ag: Array = [bahar_agaci(0), bahar_agaci(1), bahar_agaci(2), bahar_agaci(3), bahar_agaci(4), load("res://scripts/level/bitki_kit.gd").agac("cali", 1)]
	var xf := [[], [], [], [], [], []]
	var rk := [[], [], [], [], [], []]
	var dikili: Array = []
	var gv := StaticBody3D.new()      # ağaçların gövdesi katı (içinden yürünüyordu); çalı değil
	gv.name = "KoruGovde"
	parent.add_child(gv)
	for i in adet * 8:
		if dikili.size() >= adet:
			break
		var p: Vector3 = aday.call(rn)
		if Scenery._blocked(p, yasak):
			continue
		var z := rn.randf()
		var t := rn.randi() % 3 if z < float(oran[0]) else (3 + rn.randi() % 2 if z < float(oran[0]) + float(oran[1]) else 5)
		var ara := 4.4 if t < 3 else (3.4 if t < 5 else 1.5)
		var bos := true
		for o: Vector3 in dikili:
			if Vector2(o.x - p.x, o.y - p.z).length() < (o.z + ara) * 0.5:
				bos = false
				break
		if not bos:
			continue
		dikili.append(Vector3(p.x, p.z, ara))
		p.y = float(h.call(p.x, p.z)) - 0.05
		var s := rn.randf_range(0.78, 1.25) if t < 3 else (rn.randf_range(0.5, 0.72) if t < 5 else rn.randf_range(0.7, 1.4))
		(xf[t] as Array).append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.05, 0.05), rn.randf() * TAU, rn.randf_range(-0.05, 0.05))) * Basis.from_scale(Vector3(s * rn.randf_range(0.9, 1.12), s, s * rn.randf_range(0.9, 1.12))), p))
		if t < 5:
			var ks := CollisionShape3D.new()
			var sl := CylinderShape3D.new()
			sl.radius = 0.23 * s
			sl.height = 2.6
			ks.shape = sl
			ks.position = p + Vector3(0, 1.2, 0)
			gv.add_child(ks)
		var ton := rn.randf_range(0.95, 1.15)
		(rk[t] as Array).append(Color(ton, ton * rn.randf_range(0.95, 1.0), ton * rn.randf_range(0.9, 1.0)))
	for t in 6:
		if not (xf[t] as Array).is_empty():
			Scenery.scatter(parent, ag[t], xf[t], rk[t], bahar_malzeme() if t < 5 else null).set_meta("no_walk", true)


static var _leke_renkli: StandardMaterial3D


static var _kum_mat: StandardMaterial3D


## Yere dökülmüş kuru kum, kireç: tepesi yuvarlak, eteği incelerek taşa karışan yığın; bir yanından kürek kürek alınmış
## (Moloz.dolgu çatlak toprak dokusunda ve kenarı köşeli kesik duruyordu). pos: dipteki orta nokta.
static func kum_yigini(parent: Node3D, pos: Vector3, r: float, h: float, col: Color, tohum := 5) -> MeshInstance3D:
	if _kum_mat == null:
		var im := Image.create(128, 128, true, Image.FORMAT_RGB8)
		var rt := RandomNumberGenerator.new()
		rt.seed = 77
		for y in 128:
			for x in 128:
				var t := rt.randf()
				var g := 0.93 + 0.07 * rt.randf() if t < 0.86 else (0.72 + 0.14 * rt.randf() if t < 0.97 else 0.58)
				im.set_pixel(x, y, Color(g, g, g * 0.985))
		im.generate_mipmaps()
		_kum_mat = StandardMaterial3D.new()
		_kum_mat.albedo_texture = ImageTexture.create_from_image(im)
		_kum_mat.uv1_triplanar = true
		_kum_mat.uv1_scale = Vector3.ONE * 1.6
		_kum_mat.vertex_color_use_as_albedo = true
		_kum_mat.vertex_color_is_srgb = true
		_kum_mat.roughness = 1.0
		_kum_mat.metallic_specular = 0.05
		_kum_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS      # etek saydamlaşarak taşa karışır
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 1.0
	var ka := float(tohum % 7) * 0.9      # alınan yan
	var oy := Vector2(cos(ka), sin(ka)) * r * 0.52
	var yuk := func(x: float, z: float) -> float:
		var u := minf(Vector2(x, z).length() / r, 1.0)
		var a := atan2(z, x)
		var y := h * (0.5 * (1.0 - smoothstep(0.0, 1.0, u)) + 0.5 * pow(1.0 - u, 1.5) * (1.0 - 0.25 * exp(-u * u * 60.0)))
		y *= 1.0 + 0.16 * nz.get_noise_2d(cos(a) * 1.9 + 4.0, sin(a) * 1.9)      # akma dilleri
		var o := (Vector2(x, z) - oy).length() / (r * 0.34)
		y -= h * 0.3 * exp(-o * o * 1.6) * (1.0 - smoothstep(0.75, 1.0, u))
		return y + (1.0 - u) * u * 4.0 * (nz.get_noise_2d(x * 3.1, z * 3.1) * 0.035 + nz.get_noise_2d(x * 8.0, z * 8.0) * 0.012)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := 18
	var S := 88
	for i in H + 1:
		for k in S + 1:
			var a := TAU * k / S
			# (ince gürültü örgüden sıktı: etek testere dişi gibi kesiliyordu)
			var kf := 1.0 + 0.24 * nz.get_noise_2d(cos(a) * 0.9 + 9.0, sin(a) * 0.9) + 0.05 * nz.get_noise_2d(cos(a) * 2.4, sin(a) * 2.4 + 3.0)
			var u := float(i) / H
			var x := cos(a) * u * r
			var z := sin(a) * u * r
			var e := r * 0.03
			st.set_normal(Vector3(yuk.call(x - e, z) - yuk.call(x + e, z), 2.0 * e, yuk.call(x, z - e) - yuk.call(x, z + e)).normalized())
			var o := (Vector2(x, z) - oy).length() / (r * 0.34)
			var nem := 0.2 * exp(-o * o) + 0.16 * maxf(0.0, nz.get_noise_2d(x * 1.3 + 30.0, z * 1.3))      # kazılan yan nemli, koyu
			var rk := col.darkened(nem).lightened(0.08 * maxf(0.0, nz.get_noise_2d(x * 4.0, z * 4.0 + 50.0)))
			rk.a = 1.0 - smoothstep(0.78, 1.0, u + 0.14 * nz.get_noise_2d(x * 5.0, z * 5.0 + 20.0))
			st.set_color(rk)
			st.add_vertex(Vector3(x * kf, (yuk.call(x, z) as float) - (0.012 if i == H else 0.0), z * kf))
	for i in H:
		for k in S:
			var a := i * (S + 1) + k
			var c := a + S + 1
			for q: int in [a, c, c + 1, a, c + 1, a + 1]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.name = "Kum_Yigini"
	mi.mesh = st.commit()
	mi.material_override = _kum_mat
	mi.position = pos
	mi.set_meta("no_walk", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	# Gölgeyi içindeki küçük kopyası atar: kendi eteğine düşen gölge testere dişi gibi kesiliyordu
	var gl := MeshInstance3D.new()
	gl.name = "Kum_Golge"
	gl.mesh = mi.mesh
	gl.scale = Vector3(0.8, 0.84, 0.8)
	gl.position = Vector3(0, -0.02, 0)
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	gl.set_meta("no_walk", true)
	mi.add_child(gl)
	return mi


## Birçok yumuşak leke tek ağda (tek çizim). l: [[orta, Vector2 boy, renk (saydamlığıyla), yaw], …]
static func lekeler(parent: Node3D, l: Array) -> void:
	if _leke_doku == null:
		leke(parent, Vector3(0, -50, 0), Vector2(0.1, 0.1), Color(0, 0, 0, 0.0)).queue_free()      # dokuyu kurar
	if _leke_renkli == null:
		_leke_renkli = StandardMaterial3D.new()
		_leke_renkli.albedo_texture = _leke_doku
		_leke_renkli.vertex_color_use_as_albedo = true
		_leke_renkli.vertex_color_is_srgb = true
		_leke_renkli.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_leke_renkli.roughness = 1.0
		_leke_renkli.metallic_specular = 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Array in l:
		var u := Vector3(cos(float(k[3])), 0, -sin(float(k[3])))
		var w := Vector3(-u.z, 0, u.x)
		var b: Vector2 = k[1]
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_normal(Vector3.UP)
			st.set_color(k[2])
			st.set_uv(s * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex((k[0] as Vector3) + u * s.x * b.x * 0.5 + w * s.y * b.y * 0.5)
	var mi := MeshInstance3D.new()
	mi.name = "Lekeler"
	mi.mesh = st.commit()
	mi.material_override = _leke_renkli
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)


## Ufku çeviren sırtlar: yüksekliği dalgalı, üstünde tarla parselleri, nadas ve koru lekeleri (ufukta kesik kesik düz yeşil toplar
## duruyordu). İç kenarı taban yüksekliğinde arazinin altına girer. yuk: en alçak ve en yüksek sırt
static func sirtlar(parent: Node3D, merkez: Vector3, r0: float, r1: float, taban: float, yuk: Vector2, tohum: int) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.0042
	nz.fractal_octaves = 3
	var parsel := FastNoiseLite.new()
	parsel.seed = tohum + 1
	parsel.noise_type = FastNoiseLite.TYPE_CELLULAR
	parsel.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	parsel.frequency = 0.013
	var N := 220
	var M := 12
	var g: Array = []
	for j in M + 1:
		var s: Array = []
		for i in N + 1:
			var a := TAU * float(i % N) / N
			var r := lerpf(r0, r1, float(j) / M)
			var p := merkez + Vector3(cos(a) * r, 0, sin(a) * r)
			var tepe := lerpf(yuk.x, yuk.y, clampf(0.5 + 1.05 * nz.get_noise_2d(p.x * 0.8, p.z * 0.8), 0.0, 1.35)) + 16.0 * nz.get_noise_2d(p.x * 2.3 + 90.0, p.z * 2.3)
			p.y = taban + (tepe - taban) * pow(sin(minf(1.0, float(j) / M * 1.25) * PI * 0.5), 0.9) + nz.get_noise_2d(p.x * 5.0 + 300.0, p.z * 5.0) * 5.0
			s.append(p)
		g.append(s)
	var renk := func(p: Vector3) -> Color:
		var k := parsel.get_noise_2d(p.x, p.z) * 0.5 + 0.5
		var c: Color = [Color("6c7a42"), Color("7d7a4c"), Color("85724e"), Color("5f7038"), Color("77804a"), Color("8a7c56")][clampi(int(k * 6.0), 0, 5)]
		c = c.lerp(Color("565a38"), smoothstep(0.08, 0.26, nz.get_noise_2d(p.x * 3.0 - 700.0, p.z * 3.0)) * 0.75)      # koru
		return c.darkened(0.08 + 0.1 * nz.get_noise_2d(p.x * 9.0, p.z * 9.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in M:
		for i in N:
			var a: Vector3 = g[j][i]
			var b: Vector3 = g[j][i + 1]
			var c: Vector3 = g[j + 1][i + 1]
			var d: Vector3 = g[j + 1][i]
			var l: Array = [a, b, c, a, c, d]
			if (b - a).cross(c - a).y > 0.0:
				l = [a, c, b, a, d, c]
			for p: Vector3 in l:
				st.set_color(renk.call(p))
				st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "UfukSirt"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	# Sırtta tek tük ve öbek öbek ağaç: ufuk çizgisi cetvel gibi kalmasın
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum + 2
	var xf: Array = []
	for i in 5200:
		if xf.size() >= 760:
			break
		var j := rn.randi_range(3, M)
		var p: Vector3 = (g[j][rn.randi() % N] as Vector3)
		if nz.get_noise_2d(p.x * 3.0 - 700.0, p.z * 3.0) < 0.1 and rn.randf() < 0.97:      # koru öbekleri; arada tek tük
			continue
		var b := rn.randf_range(3.0, 5.2)
		xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale(Vector3(b * 1.5, b, b * 1.4)), p + Vector3(rn.randf_range(-7, 7), b * 0.1, rn.randf_range(-7, 7))))
	var rk: Array = []
	for i in xf.size():
		rk.append(Color("4a4832").lerp(Color("5e553c"), rn.randf()))
	var mm := Scenery.scatter(parent, Moloz.kiriklar()[1], xf, rk, LowPoly.vertex_color_material())
	mm.name = "UfukKoru"
	mm.set_meta("no_walk", true)
