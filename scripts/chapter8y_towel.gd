extends RefCounted
## Ara bölüm "Beyaz Havlu" (scripts/chapter8y.gd) için sırığa bağlı havlu: Niko'nun "imparatorluk havlusu".
## class_name yok: preload("res://scripts/chapter8y_towel.gd") ile kullanılır (Player.show_prop "towel_pole" de).
##
## Kök düğüm tutma noktasıdır (iki elin arası); yerel +Y sırık boyunca yukarı. Sırığın alt ucu kökün GRIP_LOW altında,
## tepesi POLE_TOP'ta. Havlu tepeye iki ip sargısıyla bağlıdır, sırıktan yerel +X'e uzanır ve kendi köşe
## gölgelendiricisiyle rüzgârda dalgalanır (Vfx.sway_material'in bayrağa göre yazılmış hâli: salınım dikine değil,
## sırıktan uzaklaştıkça büyür; serbest uç hafifçe sarkar). Havlu bayrak gibi tek kat değil, iki yüzü de görünür.
## İki elin sırıktaki yerleri: LEFT_GRIP (üstteki el) ve RIGHT_GRIP (alttaki el), kökün yerelinde.

const POLE_TOP := 1.62
const GRIP_LOW := -0.42
const POLE_R := 0.017
const CLOTH_W := 0.62
const CLOTH_H := 0.44
const LEFT_GRIP := Vector3(0.0, 0.3, 0.0)
const RIGHT_GRIP := Vector3(0.0, -0.36, 0.0)      # alt el sırığın dibinde: kadrajın altında kalır (kesik kol görünmesin)
const C_POLE := Color("7a5634")
const C_ROPE := Color("b89a6a")
const C_CLOTH := Color("eee8da")

static var _shader: Shader
## Okun bezde açtığı delikler: ağın yerelinde (x, y) ve yarıçap
const DELIK_YER: Array[Vector3] = [Vector3(0.33, -0.2, 0.03), Vector3(0.46, -0.3, 0.026), Vector3(0.2, -0.31, 0.028)]
## Pazarın girişinde sırığın dayandığı fıçı: ordugâh yerelinde yeri, büyüklüğü ve sırığın ona göre duruşu (8y'nin sonu, Bölüm 9'un başı)
const DAYAK_AT := Vector3(2.1, 0.0, 19.6)
const DAYAK_FICI := 0.95
const DAYAK_SIRIK := Transform3D(Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.970, -0.242), Vector3(1.0, 0.0, 0.0)), Vector3(0.0, 0.43, 0.66))


static func delik_ac(pole: Node3D, n: int) -> void:
	if pole == null or not pole.has_meta("cloth"):
		return
	var m := (pole.get_meta("cloth") as MeshInstance3D).material_override as ShaderMaterial
	if m:
		m.set_shader_parameter("delik_n", clampi(n, 0, DELIK_YER.size()))
		m.set_shader_parameter("delik", PackedVector3Array(DELIK_YER))


## Fıçıya dayalı sırık (Bölüm 9'un açılışı): p fıçının dibi, yaw ordugâha göre
static func dayali(parent: Node3D, p: Vector3, delik := 0) -> Node3D:
	preload("res://scripts/level/mutfak.gd").fici(parent, p, 20.0, DAYAK_FICI)
	var s := pole_model(0.015)
	parent.add_child(s)
	s.transform = Transform3D(Basis.IDENTITY, p) * DAYAK_SIRIK
	if delik > 0:
		delik_ac(s, delik)
	return s


## Sırık + havlu. sway: dalgalanma genliği (0: durgun). Döner: kök; meta "cloth" = havlunun MeshInstance3D'si.
static func pole_model(sway := 0.07) -> Node3D:
	var root := Node3D.new()
	root.name = "TowelPole"
	var len := POLE_TOP - GRIP_LOW
	# Kaba yontulmuş mızrak sapı: iki ton (alt ucu elden kararmış), tepede küçük topuz
	Props.cyl(root, POLE_R, len, Vector3(0, GRIP_LOW + len * 0.5, 0), C_POLE, Vector3.ZERO, 6)
	Props.cyl(root, POLE_R + 0.002, 0.42, Vector3(0, -0.02, 0), C_POLE.darkened(0.25), Vector3.ZERO, 6)
	Props.ball(root, POLE_R * 1.5, Vector3(0, POLE_TOP + 0.01, 0), C_POLE.darkened(0.15), Vector3.ONE, 6)
	# Havlunun sırığa bağlandığı iki ip sargısı ve düğüm (havlu sırıkta havada durmasın)
	var top := POLE_TOP - 0.05
	for y: float in [top, top - CLOTH_H + 0.04]:
		for k in 3:
			Props.cyl(root, POLE_R + 0.006, 0.012, Vector3(0, y - 0.016 * k, 0), C_ROPE.darkened(0.05 * k), Vector3.ZERO, 6)
		Props.ball(root, 0.014, Vector3(0.018, y - 0.02, 0.006), C_ROPE.darkened(0.15), Vector3(1.0, 0.8, 0.8), 5)
		Props.cyl(root, 0.004, 0.07, Vector3(0.022, y - 0.06, 0.012), C_ROPE.darkened(0.1), Vector3(0, 0, 12), 4)
	EsyaModel.k38_el(root, "havlu_sirigi")          # G38: yontulmuş sırık, ip sargıları ve düğümler tek model; havlu aynı
	var cloth := MeshInstance3D.new()
	cloth.name = "Towel"
	cloth.mesh = cloth_mesh()
	cloth.position = Vector3(POLE_R * 0.6, top + 0.01, 0)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var m := ShaderMaterial.new()
	m.shader = _cloth_shader()
	m.set_shader_parameter("amp", sway)
	m.set_shader_parameter("width", CLOTH_W)
	cloth.material_override = m
	root.add_child(cloth)
	root.set_meta("cloth", cloth)
	return root


## Dalgalanmanın genliği ve hızı (havlu inince ağır sarkar, kalkınca yeniden dalgalanır).
static func set_sway(pole: Node3D, amp: float, speed := 3.2) -> void:
	if pole == null or not pole.has_meta("cloth"):
		return
	var cloth := pole.get_meta("cloth") as MeshInstance3D
	if cloth == null or not (cloth.material_override is ShaderMaterial):
		return
	var m := cloth.material_override as ShaderMaterial
	m.set_shader_parameter("amp", amp)
	m.set_shader_parameter("speed", speed)


## Havlunun ağı: 10×6 ızgara (dalga ağın içinden geçsin), köşe renkleri: kırık beyaz, hafif lekeli; serbest uca yakın
## iki ince peştemal çizgisi (lacivert, kızıl) ve saçak. Yerel: x 0 sırıkta, CLOTH_W serbest uç; y 0 üst kenar, aşağı −.
static func cloth_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 10
	var ny := 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var col := func(u: float, v: float) -> Color:
		var c := C_CLOTH.darkened(rng.randf_range(0.0, 0.06))
		if (u > 0.78 and u < 0.82) or (u > 0.86 and u < 0.88):
			c = Color("3a4c78") if u < 0.83 else Color("a8323a")
		# Sırığa yakın kenar ve alt kenar biraz kirli (elden ve çamurdan)
		c = c.darkened(0.12 * (1.0 - smoothstep(0.0, 0.18, u)) + 0.1 * smoothstep(0.75, 1.0, v))
		return c
	for j in ny:
		for i in nx:
			var u0 := float(i) / nx
			var u1 := float(i + 1) / nx
			var v0 := float(j) / ny
			var v1 := float(j + 1) / ny
			var quad := [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1)]
			for q: Vector2 in quad:
				st.set_color(col.call(q.x, q.y))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3(q.x * CLOTH_W, -q.y * CLOTH_H, 0.0))
	# Saçak: serbest uçta kısa ipliksi şeritler
	for k in 9:
		var y := -0.03 - k * (CLOTH_H - 0.06) / 8.0
		var x0 := CLOTH_W
		var x1 := CLOTH_W + 0.035
		for q: Vector3 in [Vector3(x0, y + 0.006, 0), Vector3(x1, y + 0.004, 0), Vector3(x1, y - 0.004, 0),
				Vector3(x0, y + 0.006, 0), Vector3(x1, y - 0.004, 0), Vector3(x0, y - 0.006, 0)]:
			st.set_color(C_CLOTH.darkened(0.15))
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(q)
	return st.commit()


static func _cloth_shader() -> Shader:
	if _shader:
		return _shader
	_shader = Shader.new()
	_shader.code = """shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float amp = 0.07;
uniform float speed = 3.2;
uniform float width = 0.62;
uniform int delik_n = 0;
uniform vec3 delik[3];
varying vec2 bez;
void vertex() {
	bez = VERTEX.xy;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float k = clamp(VERTEX.x / width, 0.0, 1.0);
	float ph = TIME * speed - VERTEX.x * 7.0 + VERTEX.y * 2.5 + w.x * 0.7 + w.z * 0.5;
	float s = sin(ph);
	VERTEX.z += s * amp * k;
	VERTEX.x -= abs(s) * amp * 0.25 * k;
	VERTEX.y -= k * k * (0.04 + amp * 0.6);
	float dz = amp * (cos(ph) * -7.0 * k + s / width);
	NORMAL = normalize(vec3(-dz, 0.0, 1.0));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	for (int i = 0; i < delik_n; i++) {
		vec2 d = bez - delik[i].xy;
		float a = atan(d.y, d.x);
		float r = delik[i].z * (1.0 + 0.22 * sin(a * 5.0 + float(i)) + 0.12 * sin(a * 11.0));
		float u = length(d);
		if (u < r) { discard; }
		ALBEDO *= mix(0.55, 1.0, smoothstep(r, r + 0.012, u));
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 1.0;
}"""
	return _shader


## Mühürlü mektup, gerçek ölçüde: katlanmış kâğıt 14x9 cm, kırmızı balmumu mühür (2,8 cm) üstünde koyu çift başlı
## kartal kabartması. Kök kâğıdın ortası; mühürlü yüz yerel +Z. (Handover.letter_model 22x14 cm, elde dev görünüyordu.)
static func letter_model() -> Node3D:
	var n := Node3D.new()
	n.name = "SealedLetter"
	var paper := Color("e9dcbc")
	Props.box(n, Vector3(0.14, 0.09, 0.004), Vector3.ZERO, paper)
	# Katlanmış kapak: üstten inen üçgen yerine ince, koyuca bir şerit ve kat çizgisi
	Props.box(n, Vector3(0.14, 0.032, 0.0015), Vector3(0, 0.026, 0.0025), paper.darkened(0.07))
	Props.box(n, Vector3(0.14, 0.002, 0.001), Vector3(0, 0.0095, 0.0035), paper.darkened(0.28))
	# Mühür: kırmızı balmumu, kenarı taşkın; üstünde koyu kartal (gövde, açık kanatlar, iki yana bakan iki baş)
	var wax := Color("a8182a")
	Props.cyl(n, 0.016, 0.004, Vector3(0, 0.006, 0.004), wax.darkened(0.15), Vector3(90, 0, 0), 12)
	Props.cyl(n, 0.014, 0.003, Vector3(0, 0.006, 0.0065), wax, Vector3(90, 0, 0), 12)
	var ink := Color("4a0a12")
	var z := 0.0085
	Props.box(n, Vector3(0.0045, 0.012, 0.0012), Vector3(0, 0.004, z), ink)
	for sx: float in [-1.0, 1.0]:
		Props.box(n, Vector3(0.009, 0.0035, 0.0012), Vector3(sx * 0.0055, 0.0075, z), ink, Vector3(0, 0, sx * 22.0))
		Props.box(n, Vector3(0.003, 0.0045, 0.0012), Vector3(sx * 0.003, 0.0125, z), ink, Vector3(0, 0, sx * -25.0))
		Props.box(n, Vector3(0.0035, 0.0018, 0.0012), Vector3(sx * 0.0052, 0.0148, z), ink)
	Props.box(n, Vector3(0.0075, 0.003, 0.0012), Vector3(0, -0.0028, z), ink)
	EsyaModel.k38(n, "esya_mektup", EsyaModel.GOSTER["letter"][1])
	Props.strip_outlines(n)
	return n
