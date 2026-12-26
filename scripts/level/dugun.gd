extends RefCounted
## 1977 · mahalle düğününün avlusu (Bölüm 13, yanlış yıl): iki yana bitişik apartman cepheleri (ahşap çerçeveli, tül perdeli
## pencereler, demir korkuluklu balkonlar, saksılar, çamaşır, yağmur borusu, televizyon antenleri), telde sallanan ampuller ve
## bayraklar, örtülü masalar, tahta sandalyeler, kürsü, çınar. Pencere, masa ve kürsü düz kutuydu (KUTU YASAĞI).

const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kume := preload("res://scripts/level/agac_kume.gd")

const YARI := 10.0            # avlunun yarı eni
const CERCEVE := Color("ece4d2")
const DEMIR := Color("2e3236")

static var _cam_mat: ShaderMaterial
static var gunduz := false      # cadde77.gd: gündüz camı (gök yansır, içerisi karanlık)


static func _pencere_mat() -> ShaderMaterial:
	if _cam_mat == null:
		_cam_mat = ShaderMaterial.new()
		_cam_mat.shader = preload("res://scripts/level/dugun_pencere.gdshader")
	return _cam_mat


## Işıklı/karanlık cam: tek dörtgen. renk.r ışık (0/1), renk.g tohum, renk.b tür (0 pencere, 1 kapı)
static func _cam(st: SurfaceTool, xf: Transform3D, w: float, h: float, renk: Color) -> void:
	var n := xf.basis.z.normalized()
	if gunduz:
		renk.r = 0.5
	for u: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
		st.set_color(renk)
		st.set_uv(Vector2(u.x, 1.0 - u.y))
		st.set_normal(n)
		st.add_vertex(xf * Vector3((u.x - 0.5) * w, (u.y - 0.5) * h, 0))


static func _t(p: Vector3, yaw := 0.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(egim), p)


## Pencere: kasa, orta kayıt, vasistas, mermer denizlik
static func _pencere(o: Ofis, st: SurfaceTool, x: float, y: float, w: float, h: float, lit: bool, r: RandomNumberGenerator, dogr: Color) -> void:
	_cam(st, _t(Vector3(x, y, 0.035)), w - 0.06, h - 0.06, Color(1.0 if lit else 0.0, r.randf(), 0.0))
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(x + s * (w * 0.5 - 0.03), y, 0.05)), Vector3(0.075, h, 0.11), 0.012, dogr)
		o.kutu(_t(Vector3(x, y + s * (h * 0.5 - 0.03), 0.05)), Vector3(w, 0.075, 0.11), 0.012, dogr)
	o.kutu(_t(Vector3(x, y - 0.155, 0.055)), Vector3(0.055, h - 0.41, 0.07), 0.01, dogr)      # orta kayıt vasistasın kaydında biter (ucu camın önünde boşta kalıyordu)
	o.kutu(_t(Vector3(x, y + h * 0.5 - 0.36, 0.055)), Vector3(w - 0.08, 0.05, 0.07), 0.01, dogr)
	o.kutu(_t(Vector3(x, y - h * 0.5 - 0.05, 0.09)), Vector3(w + 0.22, 0.065, 0.24), 0.014, Color("d9d3c6"))
	# söve
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(x + s * (w * 0.5 + 0.06), y, 0.015)), Vector3(0.12, h + 0.1, 0.05), 0.01, Color("d9d0bd"))
	o.kutu(_t(Vector3(x, y + h * 0.5 + 0.08, 0.02)), Vector3(w + 0.26, 0.14, 0.07), 0.014, Color("d9d0bd"))


## Balkon: betonarme döşeme, balkon kapısı, ince demir korkuluk (üst küpeşte, alt kuşak, dikmeler, ortada halkalar), saksılar
static func _balkon(o: Ofis, st: SurfaceTool, x: float, y0: float, lit: bool, r: RandomNumberGenerator, boya: Color) -> void:
	var w := 2.5
	var d := 1.0
	o.kutu(_t(Vector3(x, y0 - 0.08, d * 0.5)), Vector3(w, 0.16, d + 0.04), 0.02, Color("cfc7b6"))
	o.kutu(_t(Vector3(x, y0 - 0.19, d * 0.5 - 0.08)), Vector3(w - 0.24, 0.07, d - 0.2), 0.02, Color("b8b09e"))
	# kapı
	_cam(st, _t(Vector3(x - 0.45, y0 + 1.12, 0.035)), 0.86, 2.06, Color(1.0 if lit else 0.0, r.randf(), 1.0))
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(x - 0.45 + s * 0.44, y0 + 1.1, 0.05)), Vector3(0.08, 2.2, 0.11), 0.012, CERCEVE)
	o.kutu(_t(Vector3(x - 0.45, y0 + 2.18, 0.05)), Vector3(0.96, 0.08, 0.11), 0.012, CERCEVE)
	o.kutu(_t(Vector3(x - 0.45, y0 + 0.38, 0.05)), Vector3(0.84, 0.76, 0.06), 0.012, CERCEVE)
	_pencere(o, st, x + 0.62, y0 + 1.5, 0.9, 1.2, lit, r, CERCEVE)
	# korkuluk
	var ky := y0 + 0.98
	for a: Array in [[Vector3(x - w * 0.5 + 0.04, 0, 0.02), Vector3(x - w * 0.5 + 0.04, 0, d - 0.03)], [Vector3(x - w * 0.5 + 0.04, 0, d - 0.03), Vector3(x + w * 0.5 - 0.04, 0, d - 0.03)],
			[Vector3(x + w * 0.5 - 0.04, 0, d - 0.03), Vector3(x + w * 0.5 - 0.04, 0, 0.02)]]:
		var p: Vector3 = a[0]
		var q: Vector3 = a[1]
		o.boru(p + Vector3(0, ky, 0), q + Vector3(0, ky, 0), 0.024, boya, "parlak", 8)
		o.boru(p + Vector3(0, y0 + 0.1, 0), q + Vector3(0, y0 + 0.1, 0), 0.012, boya, "parlak", 6)
		o.boru(p + Vector3(0, ky - 0.17, 0), q + Vector3(0, ky - 0.17, 0), 0.009, boya, "parlak", 6)
		var n := int(round(p.distance_to(q) / 0.13))
		for k in n + 1:
			var c := p.lerp(q, float(k) / n)
			o.boru(c + Vector3(0, y0 + 0.02, 0), c + Vector3(0, ky, 0), 0.0075, boya, "parlak", 5)
	# saksılar: korkuluğun iç dibinde sardunya
	for k in r.randi_range(1, 3):
		saksi(o, Vector3(x + w * 0.5 - 0.3 - k * 0.34, y0, d - 0.2), 0.8 + r.randf() * 0.3, r)


## Toprak saksıda sardunya
static func saksi(o: Ofis, p: Vector3, k: float, r: RandomNumberGenerator) -> void:
	o.torna(_t(p), [[0.0, 0.0], [0.085 * k, 0.0], [0.115 * k, 0.17 * k], [0.13 * k, 0.17 * k], [0.13 * k, 0.21 * k], [0.11 * k, 0.21 * k], [0.1 * k, 0.18 * k], [0.0, 0.18 * k]], Color("a85a38"), 14)
	var cicek: Color = [Color("c8282c"), Color("e06a8a"), Color("f0e8e0")][r.randi() % 3]
	for i in 16:
		var a := r.randf() * TAU
		var yk := 0.12 + r.randf() * 0.2
		var rr := (0.05 + r.randf() * 0.12) * k
		var c := p + Vector3(cos(a) * rr, (0.18 + yk) * k, sin(a) * rr)
		o.torna(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5 + r.randf() * 0.7) * Basis.from_scale(Vector3(0.052, 0.012, 0.046) * k * (0.8 + r.randf() * 0.5)), c),
			[[0.0, -1.0], [1.0, 0.0], [0.0, 1.0]], Color("4c7a38").lerp(Color("7aa24a"), r.randf()), 7)
	for i in 5:
		var a := r.randf() * TAU
		var c := p + Vector3(cos(a) * 0.07 * k, (0.36 + r.randf() * 0.12) * k, sin(a) * 0.07 * k)
		for j in 5:
			var b := j * TAU / 5.0
			o.torna(Transform3D(Basis.from_scale(Vector3.ONE * 0.02 * k), c + Vector3(cos(b) * 0.022, 0.006 * (j % 2), sin(b) * 0.022) * k), [[0.0, -0.7], [1.0, 0.0], [0.0, 0.8]], cicek.lightened(r.randf() * 0.15), 6)


## Boyalı sıva duvar: dünya üç düzlemli sıva dokusu (Dressing'in büyük kutusu kesme taş giyiyordu: 1977 apartmanı değil)
static func _duvar(ata: Node3D, boy: Vector3, p: Vector3, renk: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Siva"
	var bm := BoxMesh.new()
	bm.size = boy
	mi.mesh = bm
	mi.position = p
	mi.material_override = duvar_mat(renk)
	mi.set_meta("no_bake", true)
	mi.set_meta("siva", true)
	ata.add_child(mi)


static var _siva_m := {}

## Apartman sıvası (cadde77_siva.gdshader): hafif renk dalgası, yağmur isi, yere yakın kir. ic: oda içi (is ve kir yok)
static func duvar_mat(renk: Color, ic := false) -> ShaderMaterial:
	var key := "%s|%s" % [renk.to_html(), ic]
	if not _siva_m.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/level/cadde77_siva.gdshader")
		m.set_shader_parameter("renk", renk)
		m.set_shader_parameter("ic", 1.0 if ic else 0.0)
		m.set_shader_parameter("doku", Dressing.siva_doku())
		_siva_m[key] = m
	return _siva_m[key]


static func siva_mat(renk: Color, olcek: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.albedo_texture = Dressing.siva_doku()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * olcek
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.95
	m.metallic_specular = 0.2
	return m


const AVLU := """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Avlu şapı: ano ano ton farkı, saç teli çatlak, derz ve duvar dibi kiri, süpürülüp yıkanmış koyu lekeler; ortada düğünün konfetisi
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 yp;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float g2(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 q) { return g2(q) * 0.5 + g2(q * 2.1 + 3.7) * 0.27 + g2(q * 4.3 + 9.1) * 0.15 + g2(q * 8.7) * 0.08; }
void vertex() { yp = VERTEX.xz; }
void fragment() {
	vec2 g = yp / 2.86; vec2 no = floor(g);
	float ton = h2(no);
	float l = texture(doku, yp * 0.045).g - 0.68;
	float k = texture(doku, yp * 0.9 + ton).g - 0.68;
	float inc = texture(doku, yp * 5.0).g - 0.68;
	vec3 c = vec3(0.415, 0.368, 0.292) * (0.80 + 0.36 * ton) * mix(vec3(1.0), vec3(1.05, 0.98, 0.88), h2(no + 5.0));
	c *= 1.0 + l * 0.9 + k * 0.45 + inc * 0.30;
	vec2 f = abs(fract(g) - 0.5);
	float e = (0.5 - max(f.x, f.y)) * 2.86;
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.10 + 0.20 * k, e));
	// çatlak: bazı anolarda baştan başa tek kırık hat (gürültünün eş çizgisi kıvrılıp kapanan ip gibi duruyordu)
	float ac = h2(no + 21.0) * 3.1416;
	vec2 yb = fract(g) - 0.5;
	float bo = dot(yb, vec2(sin(ac), cos(ac)));
	float cat = abs(dot(yb, vec2(cos(ac), -sin(ac))) + (h2(no + 31.0) - 0.5) * 0.4 + (g2(vec2(bo * 5.0, ton * 40.0)) - 0.5) * 0.16 + (g2(vec2(bo * 23.0, ton * 70.0)) - 0.5) * 0.035) * 2.86;
	c *= 1.0 - 0.34 * smoothstep(0.0020 + fwidth(cat), 0.0004, cat) * step(0.74, h2(no + 9.0)) * smoothstep(0.62, 0.35, g2(vec2(bo * 3.0, 8.0 + ton * 9.0)));
	float leke = smoothstep(0.52, 0.70, fb(yp * 0.42 + 9.0));
	c *= 1.0 - 0.24 * leke;
	float nokta = smoothstep(0.55, 0.95, g2(yp * 3.1 + 40.0)) * smoothstep(0.35, 0.80, g2(yp * 7.3));
	c *= 1.0 - 0.20 * nokta;
	float dv = 10.0 - max(abs(yp.x), abs(yp.y));
	c *= mix(0.66, 1.0, smoothstep(0.3, 1.6, dv + l * 2.0));
	float yk = clamp(1.25 - length(fwidth(yp)) / 0.016, 0.0, 1.0);
	float yog = 0.36 * exp(-dot(yp - vec2(0.2, -0.4), yp - vec2(0.2, -0.4)) * 0.026) + 0.26 * exp(-dot(yp - vec2(5.8, -6.2), yp - vec2(5.8, -6.2)) * 0.22);
	yog *= smoothstep(0.30, 0.62, fb(yp * 0.9 + 21.0)) * 1.5;
	for (int j = 0; j < 2; j++) {
		float s = j == 0 ? 0.075 : 0.112;
		vec2 q = yp / s + float(j) * 13.7; vec2 i = floor(q);
		float r = h2(i + 3.0);
		if (r < yog) {
			vec2 u = (fract(q) - 0.5 - 0.25 * (vec2(h2(i + 1.0), h2(i + 2.0)) - 0.5)) * s;
			float a = h2(i + 4.0) * 6.283; u = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * u;
			float ic = step(abs(u.x), 0.0065) * step(abs(u.y), 0.0125);
			float t = h2(i + 6.0);
			vec3 rk = t < 0.22 ? vec3(0.55, 0.03, 0.03) : t < 0.42 ? vec3(0.75, 0.70, 0.60) : t < 0.60 ? vec3(0.72, 0.42, 0.04) : t < 0.78 ? vec3(0.05, 0.22, 0.48) : t < 0.9 ? vec3(0.06, 0.32, 0.12) : vec3(0.62, 0.16, 0.28);
			c = mix(c, rk * (0.75 + 0.35 * h2(i + 8.0)), ic * yk);
		}
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.58, leke);
	SPECULAR = 0.28;
}
"""
static var _avlu_m: ShaderMaterial
static func _avlu_mat() -> ShaderMaterial:
	if _avlu_m == null:
		_avlu_m = ShaderMaterial.new()
		_avlu_m.shader = Shader.new()
		_avlu_m.shader.code = AVLU
		_avlu_m.set_shader_parameter("doku", Dressing.siva_doku())
	return _avlu_m


## Beton avlu: derzli şap, ortada ızgaralı su gideri, duvar dibinde bordür
static func zemin(ata: Node3D) -> void:
	Mutfak.kati(ata, Vector3(20, 0.2, 20), Vector3(0, -0.1, 0))
	var mi := MeshInstance3D.new()
	mi.name = "Zemin"
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	mi.mesh = pm
	mi.material_override = _avlu_mat()
	mi.set_meta("no_bake", true)
	ata.add_child(mi)
	var o := Ofis.new()
	for i in range(-3, 4):
		var x := i * 2.86
		o.kutu(_t(Vector3(x, 0.0005, 0)), Vector3(0.022, 0.004, 20), 0.001, Color("4a463f"))
		o.kutu(_t(Vector3(0, 0.0005, x)), Vector3(20, 0.004, 0.022), 0.001, Color("4a463f"))
	o.kutu(_t(Vector3(1.43, 0.004, 1.43)), Vector3(0.52, 0.014, 0.52), 0.004, Color("3a3d3f"))
	for i in 7:
		o.kutu(_t(Vector3(1.25 + i * 0.06, 0.012, 1.43)), Vector3(0.022, 0.006, 0.4), 0.002, Color("14151a"))
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(s * 9.62, 0.05, 0)), Vector3(0.5, 0.1, 20), 0.02, Color("a49d90"))
		o.kutu(_t(Vector3(0, 0.05, s * 9.62)), Vector3(20, 0.1, 0.5), 0.02, Color("a49d90"))
	o.kur(ata)


## Hasır oturaklı alçak kahve iskemlesi (oturak tepesi 0,45)
static func iskemle(ata: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			o.boru(t * Vector3(sx * 0.19, 0, sz * 0.19), t * Vector3(sx * 0.175, 0.45, sz * 0.175), 0.02, Color("8a5a34"), "mat", 10)
		o.boru(t * Vector3(sx * 0.185, 0.2, -0.185), t * Vector3(sx * 0.185, 0.2, 0.185), 0.012, Color("7a4e2c"))
		o.boru(t * Vector3(-0.185, 0.27, sx * 0.185), t * Vector3(0.185, 0.27, sx * 0.185), 0.012, Color("7a4e2c"))
	# hasır: dört kenardan ortaya sarılan kordon
	for k in 9:
		var e := 0.175 * (1.0 - k / 9.0)
		var y := 0.437 - 0.0012 * k
		var c := Color("c9a765").darkened(0.1 * (k % 2))
		for s: float in [-1.0, 1.0]:
			o.boru(t * Vector3(-e, y, s * e), t * Vector3(e, y, s * e), 0.0115, c, "mat", 6)
			o.boru(t * Vector3(s * e, y, -e), t * Vector3(s * e, y, e), 0.0115, c, "mat", 6)
	o.kur(ata)


## Bir yanın cephesi: bitişik iki apartman (yerel x −10..10, z + avluya). Döner: balkon yerleri [Vector3 (yerel ayak noktası)]
static func cephe(yan: Node3D, no: int, r: RandomNumberGenerator, giris := false) -> Array:
	var balkon: Array = []
	var d := Dressing.new(1977 + no)
	var o := Ofis.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boyalar := [[Color("d8c49c"), Color("b9907a")], [Color("c6cbb4"), Color("d9b98e")], [Color("cfa58a"), Color("bcc6c4")], [Color("d6cdb6"), Color("c9b27e")]]
	for b in 2:
		var x0 := -YARI + b * YARI
		var xc := x0 + YARI * 0.5
		var h := 10.2 + (0.9 if (no + b) % 2 == 0 else 0.0)
		var boya: Color = boyalar[no % 4][b]
		var on := 0.0 if b == 0 else 0.0
		_duvar(yan, Vector3(YARI, h, 1.0), Vector3(xc, h * 0.5, -0.5 + on), boya)
		# taş kaplama subasman, kat silmeleri, saçak
		d.box(Vector3(YARI, 0.75, 0.09), Vector3(xc, 0.375, 0.045), Color("8f8778"))
		d.box(Vector3(YARI, 0.06, 0.13), Vector3(xc, 0.78, 0.065), Color("a9a08e"))
		for kat in range(1, 4):
			d.box(Vector3(YARI, 0.2, 0.07), Vector3(xc, kat * 3.0 - 0.1, 0.035), boya.darkened([0.0, 0.22, 0.42, 0.55][kat]))
		d.box(Vector3(YARI + 0.1, 0.16, 0.5), Vector3(xc, h - 0.1, 0.2), boya.darkened(0.50))
		d.box(Vector3(YARI + 0.02, 0.1, 0.34), Vector3(xc, h - 0.23, 0.14), boya.darkened(0.60))
		# yağmur borusu ve kelepçeleri
		var bx := x0 + 0.22
		o.boru(Vector3(bx, 0.15, 0.13), Vector3(bx, h - 0.25, 0.13), 0.05, Color("8a9094"), "mat", 10)
		o.boru(Vector3(bx, 0.15, 0.13), Vector3(bx, 0.05, 0.28), 0.05, Color("8a9094"), "mat", 10)
		for k in 4:
			o.kutu(_t(Vector3(bx, 0.9 + k * 2.6, 0.09)), Vector3(0.15, 0.05, 0.16), 0.008, DEMIR)
		# elektrik ve anten kabloları: damdan inip kat boyunca sarkarak giden, çivilerle tutturulmuş
		var kr := Color("1d1b19")
		for q: Array in [[x0 + 3.55, 5.72, h - 0.3, x0 + 9.4], [x0 + 6.75, 2.72, 5.72, x0 + 0.5]]:
			o.boru(Vector3(q[0], q[2], 0.030), Vector3(q[0] + 0.03, q[1], 0.026), 0.009, kr, "mat", 5)
			var onc := Vector3(q[0] + 0.03, q[1], 0.026)
			for k in range(1, 13):
				var tt := k / 12.0
				var sn := Vector3(lerpf(q[0], q[3], tt), float(q[1]) - 0.035 * absf(sin(tt * PI * 4.0)), 0.026)
				o.boru(onc, sn, 0.008, kr, "mat", 5)
				onc = sn
			o.kutu(_t(Vector3(q[0] + 0.02, q[1], 0.045)), Vector3(0.11, 0.13, 0.06), 0.01, Color("4c4a45"))
		# cephe boyunca ampul dizisi: her birinin altında duvarda ışık havuzu
		duvar_ampul(yan, o, Vector3(x0 + 0.5, 2.70, 0.42), Vector3(x0 + YARI - 0.4, 2.70, 0.42), b)
		# anten ve baca (1977: çubuk televizyon antenleri)
		var ax := xc + r.randf_range(-3.0, 3.0)
		o.boru(Vector3(ax, h, -0.6), Vector3(ax, h + 2.4, -0.6), 0.02, Color("9aa0a4"), "parlak", 6)
		for k in 6:
			o.boru(Vector3(ax - 0.55 + k * 0.05, h + 2.3, -1.2 + k * 0.24), Vector3(ax + 0.55 - k * 0.05, h + 2.3, -1.2 + k * 0.24), 0.008, Color("b4babe"), "parlak", 5)
		o.boru(Vector3(ax, h + 2.3, -1.25), Vector3(ax, h + 2.3, 0.05), 0.01, Color("b4babe"), "parlak", 5)
		d.box(Vector3(0.6, 1.3, 0.6), Vector3(xc - signf(ax - xc + 0.01) * 2.6, h + 0.6, -0.6), Color("a0604a"))
		d.box(Vector3(0.74, 0.12, 0.74), Vector3(xc - signf(ax - xc + 0.01) * 2.6, h + 1.28, -0.6), Color("8a8274"))
		var dogr: Color = [CERCEVE, Color("8a5a38"), Color("e8e0cc"), Color("6f7f6a")][(no + b * 2) % 4]
		for kat in 3:
			var y0 := kat * 3.0
			for wi in 3:
				var x := x0 + 1.9 + wi * 3.15
				var lit := r.randf() < 0.62
				if kat >= 1 and wi == 1:
					_balkon(o, st, x, y0, lit, r, [DEMIR, Color("35506a"), Color("5a3a2a"), Color("3d5a48")][(no + b) % 4])
					balkon.append(Vector3(x + r.randf_range(-0.3, 0.2), y0, 0.55))
				elif kat == 0 and wi == 1 and (giris or b == 1):
					_kapi(o, st, x, r)
				else:
					_pencere(o, st, x, y0 + 1.72, 1.35, 1.5, lit, r, dogr)
					if kat == 0:
						# zemin kat: lokma demir parmaklık
						for k in 8:
							o.boru(Vector3(x - 0.6 + k * 0.171, 0.96, 0.2), Vector3(x - 0.6 + k * 0.171, 2.5, 0.2), 0.0085, DEMIR, "parlak", 5)
						for yy: float in [1.02, 1.72, 2.44]:
							o.boru(Vector3(x - 0.69, yy, 0.2), Vector3(x + 0.69, yy, 0.2), 0.011, DEMIR, "parlak", 5)
							for s: float in [-0.69, 0.69]:
								o.boru(Vector3(x + s, yy, 0.02), Vector3(x + s, yy, 0.2), 0.011, DEMIR, "parlak", 5)
	d.build(yan)
	o.kur(yan)
	var mi := MeshInstance3D.new()
	mi.name = "Camlar"
	mi.mesh = st.commit()
	mi.material_override = _pencere_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	yan.add_child(mi)
	return balkon


## Apartman kapısı: iki kanat demir doğrama, buzlu cam, iki basamak, kapı üstü lambası
static func _kapi(o: Ofis, st: SurfaceTool, x: float, r: RandomNumberGenerator) -> void:
	_cam(st, _t(Vector3(x, 1.42, 0.06)), 1.5, 2.3, Color(0.75, r.randf(), 1.0))
	for s: float in [-1.0, 0.0, 1.0]:
		o.kutu(_t(Vector3(x + s * 0.76, 1.45, 0.09)), Vector3(0.09 if s != 0.0 else 0.12, 2.4, 0.12), 0.012, Color("3b4a3f"))
	for y: float in [0.33, 1.05, 2.2, 2.62]:
		o.kutu(_t(Vector3(x, y, 0.09)), Vector3(1.6, 0.09, 0.11), 0.012, Color("3b4a3f"))
	o.kutu(_t(Vector3(x, 0.68, 0.08)), Vector3(1.5, 0.66, 0.05), 0.01, Color("46574a"))
	for k in 9:
		o.boru(Vector3(x - 0.64 + k * 0.16, 1.05, 0.13), Vector3(x - 0.64 + k * 0.16, 2.2, 0.13), 0.008, Color("2c3830"), "parlak", 5)
	for s: float in [-1.0, 1.0]:
		o.boru(Vector3(x + s * 0.11, 1.1, 0.19), Vector3(x + s * 0.11, 1.45, 0.19), 0.014, Color("c8a24a"), "parlak", 8)
		o.kutu(_t(Vector3(x + s * 0.92, 1.45, 0.05)), Vector3(0.2, 2.9, 0.16), 0.02, Color("a9a08e"))
	o.kutu(_t(Vector3(x, 2.86, 0.3)), Vector3(2.2, 0.12, 0.8), 0.03, Color("b8b09e"))
	o.kutu(_t(Vector3(x, 0.08, 0.42)), Vector3(2.3, 0.16, 0.9), 0.025, Color("b6ad9c"))
	o.kutu(_t(Vector3(x, 0.22, 0.24)), Vector3(2.0, 0.14, 0.5), 0.025, Color("c2b9a8"))


## Sarkan tel: a→b. Döner: n eşit aralıklı nokta
static func tel(o: Ofis, a: Vector3, b: Vector3, sark: float, n: int, r := 0.006, renk := Color("20201f")) -> Array:
	var q: Array = []
	var once := a
	for i in range(1, 25):
		var t := i / 24.0
		var p := a.lerp(b, t) - Vector3(0, sark * 4.0 * t * (1.0 - t), 0)
		o.boru(once, p, r, renk, "mat", 5)
		once = p
	for i in n:
		var t := (i + 0.5) / n
		q.append(a.lerp(b, t) - Vector3(0, sark * 4.0 * t * (1.0 - t), 0))
	return q


## Renkli ampul dizisi: duy, armut ampul
static func ampuller(ata: Node3D, o: Ofis, a: Vector3, b: Vector3, sark: float, n: int, k0 := 0) -> void:
	var renk := [Color("ffdf9a"), Color("ff9a6a"), Color("ffdf9a"), Color("9ad0ff"), Color("ffdf9a"), Color("b8f09a")]
	var i := k0
	for p: Vector3 in tel(o, a, b, sark, n):
		o.torna(_t(p - Vector3(0, 0.055, 0)), [[0.0, 0.0], [0.016, 0.0], [0.016, 0.055], [0.0, 0.055]], Color("26221e"), 9)
		var c: Color = renk[i % renk.size()]
		var am := MeshInstance3D.new()
		var s := SurfaceTool.new()
		am.mesh = _ampul_ag()
		am.position = p - Vector3(0, 0.055, 0)
		isik_yer.append(p - Vector3(0, 0.125, 0))
		am.material_override = Props.mat(c, 2.6, false, "", false)
		am.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ata.add_child(am)
		i += 1


static var isik_yer: Array = []      # avlunun bütün ampulleri (dünya): havuz() duvarlara verir
static var _amp_mat: StandardMaterial3D


## Duvar önünde ampul dizisi: altı ampul tek ağda, aralarında tel, uçlarda ve ortada kanca
static func duvar_ampul(yan: Node3D, o: Ofis, a: Vector3, b: Vector3, k0: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kaynak := _ampul_ag().surface_get_arrays(0)
	var v: PackedVector3Array = kaynak[Mesh.ARRAY_VERTEX]
	var orta := a.lerp(b, 0.5)
	var i := 0
	for q: Array in [[a, orta], [orta, b]]:
		for p: Vector3 in tel(o, q[0], q[1], 0.13, 3):
			o.torna(_t(p - Vector3(0, 0.055, 0)), [[0.0, 0.0], [0.016, 0.0], [0.016, 0.055], [0.0, 0.055]], Color("26221e"), 9)
			var c: Color = [Color("ffdf9a"), Color("ffc98a"), Color("ffe6b0")][(i + k0) % 3]
			for w: Vector3 in v:
				st.set_color(c)
				st.add_vertex(w + p - Vector3(0, 0.055, 0))
			isik_yer.append(yan.transform * (p - Vector3(0, 0.125, 0)))
			i += 1
	for p: Vector3 in [a, orta, b]:
		o.boru(p, Vector3(p.x, p.y + 0.03, 0.0), 0.008, DEMIR, "mat", 6)
	if _amp_mat == null:
		_amp_mat = StandardMaterial3D.new()
		_amp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_amp_mat.vertex_color_use_as_albedo = true
		_amp_mat.vertex_color_is_srgb = true
		_amp_mat.albedo_color = Color(2.6, 2.6, 2.6)
	var mi := MeshInstance3D.new()
	mi.name = "DuvarAmpul"
	mi.mesh = st.commit()
	mi.material_override = _amp_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	yan.add_child(mi)


## Ampullerin duvarda bıraktığı ışık havuzları: her duvara en yakın 24 ampul verilir (gölgelendiricide; ek ışık düğümü yok)
static func havuz(ata: Node3D) -> void:
	for n in ata.find_children("*", "MeshInstance3D", true, false):
		if not n.has_meta("siva"):
			continue
		var mi := n as MeshInstance3D
		var bm := mi.mesh as BoxMesh
		var es := mi.material_override as ShaderMaterial
		if bm == null or es == null:
			continue
		var xf := mi.global_transform
		var yuz := bm.size.z * 0.5
		var l: Array = []
		for p: Vector3 in isik_yer:
			var q := xf.affine_inverse() * p
			var on := q.z - yuz
			if on > 0.0 and on < 6.0:
				l.append([on + maxf(absf(q.x) - bm.size.x * 0.5, 0.0) * 1.5, p])
		l.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		var pk := PackedVector3Array()
		for k in mini(24, l.size()):
			pk.append(l[k][1])
		var say := pk.size()
		while pk.size() < 24:
			pk.append(Vector3(0, -100, 0))
		var m := es.duplicate() as ShaderMaterial
		m.set_shader_parameter("amp", pk)
		m.set_shader_parameter("amp_say", say)
		mi.material_override = m


static var _amp: ArrayMesh
static func _ampul_ag() -> ArrayMesh:
	if _amp == null:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [[0.014, 0.0], [0.018, -0.02], [0.034, -0.048], [0.04, -0.07], [0.034, -0.094], [0.018, -0.108], [0.0, -0.112]]
		for i in prof.size() - 1:
			for k in 14:
				var a0 := k * TAU / 14.0
				var a1 := (k + 1) * TAU / 14.0
				var v := [Vector3(cos(a0) * prof[i][0], prof[i][1], sin(a0) * prof[i][0]), Vector3(cos(a1) * prof[i][0], prof[i][1], sin(a1) * prof[i][0]),
					Vector3(cos(a1) * prof[i + 1][0], prof[i + 1][1], sin(a1) * prof[i + 1][0]), Vector3(cos(a0) * prof[i + 1][0], prof[i + 1][1], sin(a0) * prof[i + 1][0])]
				for j in [0, 1, 2, 0, 2, 3]:
					s.add_vertex(v[j])
		s.generate_normals()
		_amp = s.commit()
	return _amp


## Kâğıt/bez flama dizisi: ipte asılı, hafif dönük üçgenler
static func flamalar(ata: Node3D, o: Ofis, a: Vector3, b: Vector3, sark: float, n: int, r: RandomNumberGenerator) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yon := (b - a).normalized()
	var i := 0
	for p: Vector3 in tel(o, a, b, sark, n, 0.004, Color("d8d0c0")):
		var c: Color = [Color("c62a2e"), Color("efe8da"), Color("dba53a"), Color("3a78b4"), Color("c62a2e"), Color("4a8a52")][i % 6]
		var ruz := r.randf_range(-0.12, 0.12)
		var uc := p + Vector3(0, -0.34, 0) + yon.cross(Vector3.UP) * ruz
		var ort := p + yon.cross(Vector3.UP) * ruz * 0.4 + Vector3(0, -0.15, 0)
		for f: Array in [[p - yon * 0.15, p, ort], [p, p + yon * 0.15, ort], [p - yon * 0.15, ort, uc], [ort, p + yon * 0.15, uc]]:
			for v: Vector3 in f:
				s.set_color(c)
				s.add_vertex(v)
		i += 1
	s.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Flamalar"
	mi.mesh = s.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.backlight_enabled = true
	m.backlight = Color(0.35, 0.33, 0.3)
	mi.material_override = m
	mi.set_meta("birlesik", true)
	mi.set_meta("no_bake", true)
	ata.add_child(mi)


## Ayaklı düğün masası: örtü eteği sarkar; üstünde çay, gazoz, kuru pasta tabağı, kuruyemiş. c: ayak hizası, s: en × derinlik
static func masa(ata: Node3D, c: Vector3, s: Vector2, r: RandomNumberGenerator, gelin := false) -> void:
	var k := Node3D.new()
	k.position = c
	ata.add_child(k)
	var o := Ofis.new()
	o.agac = true
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			o.kutu(_t(Vector3(sx * (s.x * 0.5 - 0.12), 0.36, sz * (s.y * 0.5 - 0.1))), Vector3(0.055, 0.72, 0.055), 0.008, Color("7a5434"))
	o.kutu(_t(Vector3(0, 0.735, 0)), Vector3(s.x, 0.035, s.y), 0.008, Color("7a5434"))
	o.golge(Vector3(0, 0.001, 0), 0.0, s.x - 0.1, s.y - 0.1, 0.60, 0.30)      # örtünün altı loş
	Mutfak.masa_ortusu(k, Vector3(0, 0.757, 0), s, 0.34, Color("f3efe6"), Color("d8d0c0") if gelin else Color("b8564a"))
	Mutfak.kati(k, Vector3(s.x, 0.76, s.y), Vector3(0, 0.38, 0))
	var y := 0.768
	var n := int(s.x / 0.6)
	for i in n:
		var x := -s.x * 0.5 + (i + 0.5) * s.x / n
		o.cay(Vector3(x + r.randf_range(-0.06, 0.06), y, -s.y * 0.24), r.randf() * 360.0)
		o.cay(Vector3(x + 0.12 + r.randf_range(-0.05, 0.05), y, s.y * 0.27), r.randf() * 360.0)
	for i in n - 1:
		var x := -s.x * 0.5 + (i + 1.0) * s.x / n
		_gazoz(o, Vector3(x + r.randf_range(-0.05, 0.05), y, r.randf_range(-0.1, 0.02)), [Color("2f7a44"), Color("c7a35a"), Color("7a3a1c")][r.randi() % 3])
		_pasta(o, Vector3(signf(x) * 0.42, y, 0.16) if gelin else Vector3(x + 0.18, y, 0.08), r)      # gelin masasında tabak pastaya ve vazoya girmesin
	if gelin:
		# gelin masası: iki katlı pasta, karanfil vazosu
		o.torna(_t(Vector3(0, y, 0.08)), [[0.0, 0.0], [0.2, 0.0], [0.2, 0.012], [0.165, 0.014], [0.165, 0.11], [0.155, 0.12], [0.1, 0.122], [0.1, 0.2], [0.09, 0.21], [0.0, 0.212]], Color("f6eee2"), 26)
		for i in 18:
			var a := i * TAU / 18.0
			o.torna(Transform3D(Basis.from_scale(Vector3.ONE * 0.014), Vector3(cos(a) * 0.16, y + 0.122, 0.08 + sin(a) * 0.16)), [[0.0, -1.0], [1.0, 0.0], [0.0, 1.0]], Color("d8707e"), 7)
		for x: float in [-0.82, 0.64]:
			_karanfil(o, Vector3(x, y, 0.12), r)
	o.kur(k)
	for mi: Node in k.get_children():
		# Pasta, vazo ve bardaklar tek ağda: ortak temas gölgesi hepsinin altına koca bir gri dikdörtgen koyuyordu
		if String(mi.name) in ["Ofis_mat", "Ofis_parlak", "Ofis_cam"]:
			mi.set_meta("is_golgesiz", true)


static func _gazoz(o: Ofis, p: Vector3, renk: Color) -> void:
	o.torna(_t(p), [[0.0, 0.0], [0.028, 0.0], [0.031, 0.01], [0.031, 0.1], [0.026, 0.135], [0.0135, 0.175], [0.0125, 0.21], [0.0, 0.21]], renk, 14, "parlak")
	o.torna(_t(p), [[0.0312, 0.045], [0.0318, 0.046], [0.0318, 0.088], [0.0312, 0.089]], Color("f0e8d6"), 14)
	o.torna(_t(p + Vector3(0, 0.208, 0)), [[0.0, 0.0], [0.0165, 0.0], [0.0145, 0.01], [0.0, 0.011]], Color("c8ccd0"), 12, "parlak")


static func _pasta(o: Ofis, p: Vector3, r: RandomNumberGenerator) -> void:
	o.torna(_t(p), [[0.0, 0.002], [0.06, 0.002], [0.1, 0.016], [0.102, 0.018], [0.06, 0.008], [0.0, 0.008]], Color("f2ede2"), 22, "parlak")
	for i in 9:
		var a := i * 2.4
		var rr := 0.012 + 0.0075 * i
		o.torna(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.022, 0.012, 0.017)), p + Vector3(cos(a) * rr, 0.02 + (0.016 if i < 3 else 0.0), sin(a) * rr)),
			[[0.0, -1.0], [0.9, -0.6], [1.0, 0.1], [0.6, 0.8], [0.0, 1.0]], Color("c98f4e").lerp(Color("8a5a30"), r.randf() * 0.6), 9)


static func _karanfil(o: Ofis, p: Vector3, r: RandomNumberGenerator) -> void:
	o.torna(_t(p), [[0.0, 0.0], [0.035, 0.0], [0.045, 0.06], [0.026, 0.13], [0.033, 0.16], [0.028, 0.16], [0.0, 0.12]], Color("8fb0c0"), 16, "parlak")
	for i in 7:
		var a := i * TAU / 7.0
		var u := p + Vector3(cos(a) * 0.075, 0.3 + r.randf() * 0.07, sin(a) * 0.075)
		o.boru(p + Vector3(cos(a) * 0.012, 0.14, sin(a) * 0.012), u, 0.0025, Color("4c7a38"), "mat", 5)
		for j in 6:
			var b := j * TAU / 6.0
			o.torna(Transform3D(Basis.from_scale(Vector3(0.017, 0.013, 0.017)), u + Vector3(cos(b) * 0.016, 0.004 * (j % 2), sin(b) * 0.016)), [[0.0, -0.8], [1.0, 0.0], [0.0, 0.9]],
				[Color("c8262e"), Color("f2ece6"), Color("e4788e")][i % 3], 6)


## 1970'lerin tahta sandalyesi (oturak tepesi 0,45)
static func sandalye(ata: Node3D, p: Vector3, yaw: float) -> void:
	var g := Mutfak.esya(ata, "mekan2/tahta_sandalye_1977", p, Vector3(0.44, 0.9, 0.48), rad_to_deg(yaw) - 90.0)      # cadde77.sandalye ile aynı
	if g != null:
		return
	var o := Ofis.new()
	o.agac = true
	var t := _t(p, yaw)
	o.kutu(t * _t(Vector3(0, 0.435, 0)), Vector3(0.4, 0.035, 0.4), 0.012, Color("8a5c36"))
	for sx: float in [-1.0, 1.0]:
		o.boru(t * Vector3(sx * 0.17, 0, 0.17), t * Vector3(sx * 0.16, 0.42, 0.16), 0.016, Color("7a4e2c"))
		o.boru(t * Vector3(sx * 0.18, 0, -0.19), t * Vector3(sx * 0.17, 0.86, -0.21), 0.016, Color("7a4e2c"))
	for y: float in [0.62, 0.78]:
		o.kutu(t * _t(Vector3(0, y, -0.2)), Vector3(0.36, 0.07, 0.02), 0.008, Color("8a5c36"))
	o.kur(ata)


## Balkondan balkona çamaşır ipi: tel, mandallı çamaşırlar. bos: ipin başında boş bırakılan pay (0-1), toplayan orada durur
static func camasir(ata: Node3D, a: Vector3, b: Vector3, r: RandomNumberGenerator, adet := 9, bos := 0.0) -> void:
	var o := Ofis.new()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yon := (b - a).normalized()
	var on := yon.cross(Vector3.UP)
	var q := tel(o, a, b, 0.22 if adet > 6 else 0.05, adet, 0.004, Color("c8c4ba"))
	for i in q.size():
		if r.randf() < 0.25:
			continue
		var p: Vector3 = q[i]
		var w := 0.32 + r.randf() * 0.3
		var h := 0.45 + r.randf() * 0.4
		var c: Color = [Color("f0ece2"), Color("b8ccd8"), Color("d8a8a0"), Color("e8dcb0"), Color("a8b8a0")][r.randi() % 5]
		var ag := r.randf() * 4.0
		if bos > 0.0 and (p - a).dot(yon) - w * 0.5 < a.distance_to(b) * bos:
			continue
		for yk in 5:
			for xk in 6:
				var v: Array = []
				for uv: Vector2 in [Vector2(xk, yk), Vector2(xk + 1, yk), Vector2(xk + 1, yk + 1), Vector2(xk, yk + 1)]:
					var u := uv.x / 6.0 - 0.5
					var t := uv.y / 5.0
					v.append(p + yon * u * w * (1.0 - 0.06 * t) + Vector3(0, -t * h - 0.02 * cos(u * PI), 0) + on * (sin(u * 9.0 + ag) * 0.03 * t + 0.05 * t * t))
				for j in [0, 1, 2, 0, 2, 3]:
					s.set_color(c)
					s.add_vertex(v[j])
		for e: float in [-0.42, 0.42]:
			o.kutu(_t(p + yon * e * w + Vector3(0, -0.01, 0)), Vector3(0.014, 0.06, 0.014), 0.003, Color("c89a60"))
	s.generate_normals()
	o.kur(ata)
	var mi := MeshInstance3D.new()
	mi.name = "Camasir"
	mi.mesh = s.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mi.material_override = m
	mi.set_meta("birlesik", true)
	mi.set_meta("no_bake", true)
	ata.add_child(mi)


## Betonun içinde taş çevrili toprak yatak (ağaç betondan çıkmasın)
static func agac_dibi(ata: Node3D, p: Vector3, r := 0.85) -> void:
	var o := Ofis.new()
	o.torna(_t(p), [[r, 0.0], [r, 0.045], [r * 0.72, 0.075], [r * 0.4, 0.13], [0.0, 0.16]], Color("5a4632"), 28)
	for i in 34:      # toprağın üstünde kesek, çakıl ve dökülmüş yaprak
		var ka := i * 2.39996
		var kr := r * sqrt((i + 6.0) / 42.0) * 0.96
		var ky := lerpf(0.128, 0.05, clampf((kr / r - 0.4) / 0.55, 0.0, 1.0))
		if i % 3 == 0:
			o.torna(_t(p + Vector3(cos(ka) * kr, ky + 0.002, sin(ka) * kr), ka * 3.0, Vector3(0.16, 0, 0.12)), [[0.0, 0.0], [0.040, 0.003], [0.012, 0.007], [0.0, 0.007]], [Color("7a6236"), Color("5f5a34"), Color("7e5a34")][(i / 3) % 3], 5)
		else:
			o.kutu(_t(p + Vector3(cos(ka) * kr, ky, sin(ka) * kr), ka * 2.0, Vector3(0.2, 0, 0.3)), Vector3(0.05, 0.034, 0.042) * (0.7 + 0.12 * (i % 5)), 0.014, Color("6b563e").darkened(0.09 * (i % 4)))
	for i in 15:
		var a := i * TAU / 15.0
		o.kutu(_t(p + Vector3(cos(a) * (r + 0.06), 0.05, sin(a) * (r + 0.06)), -a + PI * 0.5), Vector3(0.36, 0.15, 0.15), 0.025, Color("b3aa98").darkened(0.07 * (i % 3)))
	o.kur(ata)


## Kürsü: kalas döşeme, etek tahtaları, üstünde kilim, hoparlör direği
static func kursu(ata: Node3D, c: Vector3, s: Vector2, h: float) -> void:
	var l: Array = []
	var n := int(s.y / 0.2)
	for i in n:
		l.append([Vector3(s.x, 0.045, s.y / n - 0.008), c + Vector3(0, h - 0.0225, -s.y * 0.5 + (i + 0.5) * s.y / n), Color("9a744c").darkened(0.12 * (i % 3) * 0.5)])
	for i in 2:
		l.append([Vector3(s.x, (h - 0.05) * 0.5 - 0.01, 0.03), c + Vector3(0, (h - 0.05) * (0.25 + 0.5 * i), s.y * 0.5 - 0.015), Color("7e5c3a").darkened(0.08 * i)])
		for sx: float in [-1.0, 1.0]:
			l.append([Vector3(0.03, (h - 0.05) * 0.5 - 0.01, s.y), c + Vector3(sx * (s.x * 0.5 - 0.015), (h - 0.05) * (0.25 + 0.5 * i), 0), Color("7e5c3a").darkened(0.08 * i)])
	l.append([Vector3(1.1, 0.14, 0.34), c + Vector3(s.x * 0.5 - 0.9, 0.07, s.y * 0.5 + 0.18), Color("8a6644")])
	Mutfak.kalaslar(ata, l)
	Mutfak.kati(ata, Vector3(s.x, h, s.y), c + Vector3(0, h * 0.5, 0))
	if MekanDoku.var_mi("kilim"):
		MekanDoku.zemin(ata, c + Vector3(0, h + 0.006, 0.05), Vector2(s.x - 0.7, s.y - 0.5), "kilim", Color(0.86, 0.8, 0.74))


## Boru hoparlör: direk, iki yana bakan boynuz
static func hoparlor(ata: Node3D, p: Vector3, h := 4.2) -> void:
	var o := Ofis.new()
	o.torna(_t(p), [[0.0, 0.0], [0.17, 0.0], [0.17, 0.05], [0.05, 0.08], [0.042, h], [0.0, h]], Color("6a6e72"), 14)
	for s: float in [-1.0, 1.0]:
		var t := Transform3D(Basis(Vector3.UP, s * 0.55) * Basis(Vector3.RIGHT, PI * 0.5 + 0.14), p + Vector3(s * 0.1, h - 0.18, 0.1))
		o.torna(t, [[0.0, -0.12], [0.06, -0.12], [0.065, 0.0], [0.035, 0.02], [0.045, 0.16], [0.09, 0.3], [0.19, 0.42], [0.2, 0.425], [0.185, 0.415], [0.08, 0.29], [0.03, 0.14], [0.0, 0.12]], Color("9aa29c"), 22)
	o.kur(ata)
	Mutfak.kati(ata, Vector3(0.3, h, 0.3), p + Vector3(0, h * 0.5, 0))


## Avlunun çınarı: kalın, kabuğu alacalı pul pul dökülen gövde, kıvrılarak incelen dallar, uçlarında yaprak kümeleri.
## (Kitteki ağacın düz boru dalları kesik uçlarıyla yaprağın dışına çıkıyordu.) Çarpışması yok: çağıran kurar
static func cinar(ata: Node3D, p: Vector3, boy := 6.0) -> void:
	var g := Kume.Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = 1977
	var tep := Vector3(0.10, boy * 0.36, -0.06)
	_dal(g, Vector3(0, -0.15, 0), Vector3(-0.09, boy * 0.20, 0.05), tep, 0.30, 0.185, 64, 40)
	var ob: Array = []
	for i in 9:      # ana dallar: gövdenin tepesinden dışa ve yukarı
		var a := i * 2.39996 + 0.4
		var dis := Vector3(cos(a), 0, sin(a))
		var ust := i % 3 == 0
		var uc := tep + dis * (boy * (0.13 if ust else 0.255)) + Vector3(0, boy * (0.42 if ust else rn.randf_range(0.17, 0.30)), 0)
		var bas := tep - Vector3(0, 0.10 + 0.07 * (i % 4), 0)
		_dal(g, bas, bas + dis * boy * 0.09 + Vector3(0, boy * (0.16 if ust else 0.07), 0), uc, 0.115 if ust else 0.092, 0.012, 14, 9)
		ob.append([uc, boy * (0.165 if ust else 0.150)])
		for q in 2:      # yan sürgün
			var y := a + (0.75 if q == 0 else -0.65)
			var orta := bas.lerp(uc, 0.55) + dis * 0.05
			var uc2 := orta + Vector3(cos(y), 0.55 + 0.3 * q, sin(y)) * boy * 0.125
			_dal(g, orta, orta.lerp(uc2, 0.5) + Vector3(0, 0.06, 0), uc2, 0.034, 0.007, 8, 6)
			ob.append([uc2 + Vector3(0, 0.08, 0), boy * 0.105])
	var orta_t := tep + Vector3(0, boy * 0.28, 0)
	var alt := Color("2c4220")
	var ust_r := Color("86a04c")
	for o: Array in ob:
		var m: Vector3 = o[0]
		var r: float = o[1]
		g.cekirdek(m + Vector3(0, r * 0.12, 0), Vector3(r * 0.60, r * 0.50, r * 0.60), alt.darkened(0.25), 0.5)
		var N := int(16.0 + r * 34.0)
		for i in N:
			var y := 1.0 - 2.0 * (i + 0.5) / N
			var a: float = i * 2.39996 + rn.randf_range(-0.3, 0.3)
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var yatik := (d + Vector3(rn.randf_range(-0.8, 0.8), rn.randf_range(-0.5, 0.6), rn.randf_range(-0.8, 0.8))).normalized()
			var yan := yatik.cross(Vector3.UP if absf(yatik.y) < 0.92 else Vector3.RIGHT).normalized().rotated(yatik, rn.randf() * TAU)
			g.kart(m + d * Vector3(r, r * 0.82, r) * rn.randf_range(0.62, 0.95), d, yan, yatik.cross(yan), r * rn.randf_range(0.42, 0.60), alt, ust_r.lerp(Color("a3a552"), rn.randf() * 0.4), orta_t, 0.9)
	var mi := MeshInstance3D.new()
	mi.name = "Cinar"
	mi.mesh = g.bitir(Kume.mat())
	mi.position = p
	mi.set_meta("no_bake", true)
	ata.add_child(mi)


## Eğri, incelen dal: a → c, b denetim noktası; kabuk çınar gibi alacalı (kül, krem, zeytin pullar)
static func _dal(g: Kume.Ag, a: Vector3, b: Vector3, c: Vector3, ra: float, rb: float, halka: int, seg: int) -> void:
	var i0 := g.v.size()
	var x := Vector3.ZERO
	for j in halka + 1:
		var t := float(j) / halka
		var o := a.lerp(b, t).lerp(b.lerp(c, t), t)
		var y := (b - a).lerp(c - b, t).normalized()
		if j == 0:
			x = y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		x = (x - y * x.dot(y)).normalized()
		var z := x.cross(y)
		for i in seg:
			var an := TAU * i / seg
			var d := x * cos(an) + z * sin(an)
			var pn := sin(an * 3.0 + t * 7.0 + a.x * 9.0) * 0.5 + sin(an * 2.0 - t * 11.0 + 1.7) * 0.5
			var r := lerpf(ra, rb, pow(t, 0.8)) * (1.0 + 0.055 * pn + (0.55 * pow(1.0 - minf(t * 4.5, 1.0), 2.0) * (0.75 + 0.35 * sin(an * 4.0 + 0.6)) if ra > 0.2 else 0.0))
			var kx := an + 0.55 * sin(t * 19.0 + an * 2.0) + 0.3 * sin(t * 47.0 - an)      # eğrilmiş alan: pullar düzenli benek gibi dizilmesin
			var ks := sin(kx * 3.0 + t * 17.0) + 0.9 * sin(kx * 5.0 - t * 29.0 + 2.0) + 0.7 * sin(kx * 2.0 + t * 53.0 + 4.0)
			# pul pul: komşu tonlar yumuşak geçer, koyu ile açık yan yana gelip kaplan postuna dönmez
			var rk := Color("9d957a").lerp(Color("b5ab8b"), smoothstep(0.2, 1.1, ks)).lerp(Color("878066"), smoothstep(-0.5, -1.6, ks))
			g.nokta(o + d * r, d, rk.darkened(0.25 * (1.0 - smoothstep(0.0, 0.10, t)) if ra > 0.2 else 0.10), Vector2.ZERO, 0.0, 0.25 * t if ra < 0.2 else 0.0)
	for j in halka:
		for i in seg:
			var p0 := i0 + j * seg + i
			var q0 := i0 + j * seg + (i + 1) % seg
			for k: int in [p0, p0 + seg, q0, q0, p0 + seg, q0 + seg]:
				g.ix.append(k)
