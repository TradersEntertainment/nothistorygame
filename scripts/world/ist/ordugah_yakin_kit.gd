extends RefCounted
## class_name YOK (preload ile). F1: 1453 ordugâhının YAKIN parçaları (döküm yeri, mutfak, meydan, esir alanı, pazar), Blender'da kodla
## modellendi (docs/_ajan/blender/ordugah). Yalnız GÖRÜNÜŞ: çarpışma kutuları, etkileşim ve yerler sahnenin kendi kodunda durur.
## Aynı atlası kullanan parçalar kurulurken tek ağa birleşir (atlas başına tek çizim). Model yoksa ya da ORDUGAH0=1 ise eski hâl kurulur.
## Fıçı, küp, kürek gibi hazır eşya batarya kitinin atlasından gelir (assets/models/g/batarya/bat_depo): ikinci kez yapılmadı.
const ISIK := preload("res://scripts/world/ist/dis_isik.gd")
const YOL := "res://assets/models/g/ordugah_yakin/"
const BAT := "res://assets/models/g/batarya/"
static var _mal := {}
static var _ag := {}


static func _yol(kume: String) -> String:
	return (BAT if kume.begins_with("bat_") else YOL) + kume


static func var_mi(kume := "ord_ocak") -> bool:
	return OS.get_environment("ORDUGAH0") != "1" and ResourceLoader.exists(_yol(kume) + ".glb") and ResourceLoader.exists(_yol(kume) + "_renk.webp")


## Dış mekânın ortak ışığı; gölgede kalan yüz tek ton durmasın diye yerden seken sıcak ışık dipte güçlü, yukarıda söner
static func _kod() -> String:
	return ISIK.KOD_ORTAK.replace("e *= is_t0.y < 1.001 ? golge_ton : vec3(1.0);", """if (is_t0.y < 1.001) {
		e *= golge_ton * clamp(1.0 + dot(nw, vec3(-0.34, 0.10, 0.40)), 0.55, 1.5);
		float yk0 = dy + CAMERA_POSITION_WORLD.y;
		e += is_alt.rgb * vec3(1.30, 1.02, 0.74) * exp(-max(yk0, 0.0) / 0.85) * (0.55 - 0.45 * nw.y) * smoothstep(-0.2, 0.15, yk0);
	}""")


static func malzeme(kume: String) -> ShaderMaterial:
	if not _mal.has(kume):
		var y := _yol(kume)
		var m := ISIK.malzeme(load(y + "_renk.webp"), load(y + "_orm.webp"), load(y + "_normal.jpg"))
		_mal[kume] = ISIK.ortakla(m, _kod())
	return _mal[kume]


## Bez (tente, sancak): iki yüzü görünür, arkasından güneş alınca aydınlanır. ton: boya çarpanı; dalga > 0: uçkuru x 0'da sancak (m)
static func bez_malzeme(ton := Color.WHITE, dalga := 0.0, gecir := 0.42) -> ShaderMaterial:
	var a := "bez%s%.2f" % [ton.to_html(), dalga]
	if not _mal.has(a):
		var y := _yol("ord_bez")
		var m := ISIK.malzeme(load(y + "_renk.webp"), load(y + "_orm.webp"), load(y + "_normal.jpg"))
		var k := _kod().replace("cull_back", "cull_disabled")
		k = k.replace("void fragment() {", """uniform float dalga = 0.0;
uniform float gecir = 0.4;
void vertex() {
	float x = VERTEX.x;
	float g = dalga * smoothstep(0.0, 1.2, x);
	float f = x * 4.2 - VERTEX.y * 1.3 - TIME * 4.6;
	VERTEX.z += g * (sin(f) + 0.45 * sin(f * 1.9 + 1.7 + TIME * 0.8));
	VERTEX.y -= dalga * 0.9 * x * x * 0.22 * (1.0 + 0.25 * sin(TIME * 1.3));
	NORMAL = normalize(NORMAL + vec3(-g * 4.2 * (cos(f) + 0.85 * cos(f * 1.9 + 1.7 + TIME * 0.8)), 0.0, 0.0) * sign(NORMAL.z + 0.0001));
}
void fragment() {""")
		k = k.replace("float nl = max(dot(NORMAL, LIGHT), 0.0);", "float nl = max(dot(NORMAL, LIGHT), 0.0);\n	float ar = max(-dot(NORMAL, LIGHT), 0.0);")
		k = k.replace("vec3 g = e * nl * al_l;", "vec3 g = e * nl * al_l + e * ar * al_l * gecir * vec3(1.12, 0.92, 0.66);")
		m.set_shader_parameter("ton", Vector3(ton.r, ton.g, ton.b))
		m.set_shader_parameter("dalga", dalga)
		m.set_shader_parameter("gecir", gecir)
		_mal[a] = ISIK.ortakla(m, k)
	return _mal[a]


static func bez(kok: Node3D, parca: String, x: Transform3D, ton := Color.WHITE, dalga := 0.0) -> MeshInstance3D:
	var m := ag("ord_bez", parca)
	if m == null:
		return null
	var n := _dugum(kok, m, bez_malzeme(ton, dalga), parca)
	n.transform = x
	if dalga > 0.0:
		n.custom_aabb = m.get_aabb().grow(0.6)
	return n


static func ag(kume: String, parca: String) -> Mesh:
	if not _ag.has(kume):
		var d := {}
		if ResourceLoader.exists(_yol(kume) + ".glb"):
			var s: Node = (load(_yol(kume) + ".glb") as PackedScene).instantiate()
			for n in s.find_children("*", "MeshInstance3D", true, false):
				d[String(n.name)] = (n as MeshInstance3D).mesh
			s.free()
		_ag[kume] = d
	return (_ag[kume] as Dictionary).get(parca)


static func yer(x: float, y: float, z: float, don := 0.0, olc := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(don)).scaled(Vector3.ONE * olc), Vector3(x, y, z))


static func _dugum(kok: Node3D, m: Mesh, mal: Material, ad: String, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_outline", true)
	kok.add_child(mi)
	return mi


## [[küme, parça, dönüşüm], …] → küme başına tek ağ, tek çizim
static func kur(kok: Node3D, liste: Array, ad := "Yakin") -> Dictionary:
	var st := {}
	for q: Array in liste:
		var m := ag(q[0], q[1])
		if m == null:
			push_warning("ordugah_yakin_kit: parça yok %s/%s" % [q[0], q[1]])
			continue
		if not st.has(q[0]):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			st[q[0]] = s
		(st[q[0]] as SurfaceTool).append_from(m, 0, q[2])
	var o := {}
	for k: String in st:
		o[k] = _dugum(kok, (st[k] as SurfaceTool).commit(), malzeme(k), "%s_%s" % [ad, k])
	return o


## Yeni parçanın görünmez çarpışması: ağının kutusu, biraz daraltılmış; `boy` > 0 tepeyi keser. Üstüne tırmanılmaz
static func engel(kok: Node3D, kume: String, parca: String, x: Transform3D, daralt := 0.9, boy := 0.0) -> void:
	var m := ag(kume, parca)
	if m == null:
		return
	var b := m.get_aabb()
	var ust := b.end.y if boy <= 0.0 else minf(b.end.y, boy)
	var g := StaticBody3D.new()
	g.name = "Engel" + parca
	g.set_meta("no_climb", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(b.size.x * daralt, maxf(ust, 0.1), b.size.z * daralt)
	cs.shape = bs
	cs.position = Vector3(b.get_center().x, maxf(ust, 0.1) * 0.5, b.get_center().z)
	g.add_child(cs)
	kok.add_child(g)
	g.transform = x


## Dokusuz, köşe renkli malzeme (kuru ot): ışığı kitinkiyle aynı. `renk`: gölgelendirici ifadesi (sRGB)
static func _koseli(ad: String, renk: String, kaba: float) -> ShaderMaterial:
	if not _mal.has(ad):
		var m: ShaderMaterial = ISIK.malzeme(null, null, null)
		var k := ISIK.KOD_ORTAK.replace("cull_back", "cull_disabled")
		k = k.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = vec3(1.0, %.3f, 0.0);" % kaba)
		k = k.replace("texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose)", renk)
		k = k.replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = vec3(0.5, 0.5, 1.0);")
		_mal[ad] = ISIK.ortakla(m, k)
	return _mal[ad]


static func ot_malzeme() -> ShaderMaterial:
	return _koseli("ot", "mix(vec3(0.17, 0.17, 0.08), mix(vec3(0.38, 0.43, 0.17), vec3(0.66, 0.58, 0.33), COLOR.g), COLOR.r)", 0.9)


# ================================================================ akkor tunç, köz
const GURULTU := """
float kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float gr(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(kh(i), kh(i + vec2(1, 0)), f.x), mix(kh(i + vec2(0, 1)), kh(i + vec2(1, 1)), f.x), f.y); }
float gur(vec2 p) { return gr(p) * 0.55 + gr(p * 2.03 + 7.1) * 0.29 + gr(p * 4.1 + 3.7) * 0.16; }
// akkorluk rampası (sRGB, 1'in üstü parlama): kara kabuk, koyu kızıl, turuncu, sarı, ak
vec3 akkor(float t) {
	vec3 c = mix(vec3(0.10, 0.025, 0.018), vec3(0.52, 0.085, 0.022), smoothstep(0.0, 0.28, t));
	c = mix(c, vec3(1.02, 0.30, 0.045), smoothstep(0.22, 0.52, t));
	c = mix(c, vec3(1.22, 0.66, 0.16), smoothstep(0.48, 0.76, t));
	return mix(c, vec3(1.42, 1.14, 0.62), smoothstep(0.74, 1.0, t));
}
"""
## Pota ve kalıptaki erimiş tuncun yüzü: sürüklenen koyu oksit kabuk, aralarında parlak çatlak; döküldüğü yerde ak halkalar
const YUZ := """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float yari = 0.32;
uniform float vurus = 0.0;      // tunç bu yüzeye dökülüyor
uniform float soguk = 0.0;      // 0 taze, 1 kabuk bağlamış
uniform float tohum = 0.0;
varying vec2 yp;
""" + GURULTU + """
void vertex() { yp = VERTEX.xz / yari; }
void fragment() {
	float r = length(yp);
	float t = TIME * mix(0.16, 0.012, soguk);
	vec2 q = yp * 2.1 + tohum + vec2(gur(yp * 1.7 + t + tohum), gur(yp * 1.7 - t + 9.0)) * 1.5;
	float ka = gur(q * 1.6 + vec2(t, -t * 0.7));
	float ince = gur(q * 6.5 - t * 1.4);
	float cat = abs(gur(q * 2.4 + 4.0) - 0.5) * 2.0;
	float kabuk = smoothstep(0.50 - 0.30 * soguk, 0.62 - 0.26 * soguk, ka + 0.10 * (ince - 0.5) + 0.16 * smoothstep(0.72, 1.0, r));
	float isi = 0.88 - 0.10 * (ince - 0.5) - 0.20 * smoothstep(0.70, 1.0, r) - 0.18 * soguk;
	float kab = mix(0.40, 0.10, soguk) + 0.22 * ince + 0.55 * (1.0 - smoothstep(0.0, 0.10 + 0.05 * (1.0 - soguk), cat));
	isi = mix(isi, min(kab, isi), kabuk);
	float dal = 0.5 + 0.5 * sin(r * 30.0 - TIME * 17.0);
	isi += vurus * (0.55 * smoothstep(0.42, 0.0, r) + 0.12 * dal * smoothstep(0.9, 0.2, r));
	ALBEDO = akkor(clamp(isi, 0.0, 1.0));
}
"""
## Dökülen tunç: birim boylu boru (y -0,5…0,5; düğüm boyunca ölçeklenir). Dudakta yassı perde, düştükçe incelir, dönerek kırışır
const AKIS := """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float r0 = 0.034;
uniform float r1 = 0.019;
varying vec2 uv;
varying float boy;
""" + GURULTU + """
void vertex() {
	boy = length(MODEL_MATRIX[1].xyz);
	float d = (0.5 - VERTEX.y);           // 0 dudak, 1 dip
	float a = atan(VERTEX.z, VERTEX.x);
	float r = mix(r0, r1, smoothstep(0.0, 0.55, d));
	float yassi = 1.0 - smoothstep(0.0, 0.35, d);
	float g = gr(vec2(a * 1.6 + d * 4.0, d * boy * 14.0 - TIME * 9.0));
	r *= 1.0 + (g - 0.5) * (0.22 + 0.55 * d) + 0.12 * sin(a * 2.0 + d * 15.0 - TIME * 8.0);
	r *= 1.0 + 1.5 * smoothstep(0.95, 1.0, d);
	VERTEX.x = cos(a) * r * (1.0 - 0.30 * yassi) + 0.0035 * sin(d * 9.0 - TIME * 6.0) * d;
	VERTEX.z = sin(a) * r * (1.0 + 0.75 * yassi) + 0.0035 * cos(d * 7.0 - TIME * 5.0) * d;
	NORMAL = normalize(vec3(cos(a), 0.0, sin(a)));
	uv = vec2(a, d);
}
void fragment() {
	float nv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float s = uv.y * boy;
	float a1 = gr(vec2(uv.x * 2.2, s * 9.0 - TIME * 9.0)), a2 = gr(vec2(uv.x * 5.0 + 3.0, s * 26.0 - TIME * 15.0));
	float isi = mix(0.40, 0.97, smoothstep(0.12, 0.80, nv)) - 0.04 * uv.y;
	isi -= 0.26 * smoothstep(0.55, 0.80, a1) * (1.0 - 0.5 * nv) + 0.12 * (a2 - 0.5);
	ALBEDO = akkor(clamp(isi, 0.0, 1.0));
}
"""


static func _golg(ad: String, kod: String) -> ShaderMaterial:
	if not _mal.has("_" + ad):
		var s := Shader.new()
		s.code = kod
		_mal["_" + ad] = s
	var m := ShaderMaterial.new()
	m.shader = _mal["_" + ad]
	return m


static func tunc_yuzu(yari: float, tohum := 0.0, soguk := 0.0) -> ShaderMaterial:
	var m := _golg("yuz", YUZ)
	m.set_shader_parameter("yari", yari)
	m.set_shader_parameter("tohum", tohum)
	m.set_shader_parameter("soguk", soguk)
	return m


static func akis_malzeme() -> ShaderMaterial:
	return _golg("akis", AKIS)


static func akis_ag() -> ArrayMesh:
	if not _ag.has("_akis"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 12
		var k := 22
		for i in k + 1:
			for j in n:
				var a := TAU * j / n
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(cos(a) * 0.03, 0.5 - float(i) / k, sin(a) * 0.03))
		for i in k:
			for j in n:
				var a := i * n + j
				var b := i * n + (j + 1) % n
				for q: int in [a, a + n, b, b, a + n, b + n]:
					st.add_index(q)
		_ag["_akis"] = st.commit()
	return _ag["_akis"]


## Köz: kömür atlasının üstünde, kuytularda (pişmiş örtme haritası) soluk alıp veren ateş
static func kor_malzeme(orta := Vector2(0, -0.95), kume := "ord_ocak", taban := 0.0) -> ShaderMaterial:
	var ad := "kor_%s%s" % [kume, orta]
	if _mal.has(ad):
		return _mal[ad]
	var k := _kod().replace("void fragment() {", "uniform vec2 orta = vec2(0.0);\nvarying vec3 yp;\n" + GURULTU + "void vertex() { yp = VERTEX; }\nvoid fragment() {")
	k = k.replace("EMISSION = cik(is_l);", """float ga = gur(yp.xz * 9.0 + yp.y * 4.0), sl = gur(yp.xz * 3.2 + vec2(TIME * 0.22, -TIME * 0.31));
	float uz = length(yp.xz - orta);
	float kt = smoothstep(0.92, 0.30, o.r);
	float isi = kt * (0.72 + 0.55 * sl) + 0.55 * smoothstep(0.52, 0.74, ga * 0.6 + sl * 0.5) + 0.26 * smoothstep(0.62, 0.30, uz) - 0.30 + 0.08 * sin(TIME * 2.3 + ga * 12.0);
	isi -= smoothstep(0.55, 0.35, yp.y) * (0.16 + 0.42 * smoothstep(0.42, 0.62, gur(yp.xz * 17.0 + yp.y * 11.0)));      // ateş ağzı: öndeki köz küllenmiş
	isi = clamp(isi, 0.0, 0.84);
	EMISSION = cik(is_l) * (1.0 - 0.7 * isi) + akkor(isi) * smoothstep(0.10, 0.34, isi) * 1.05;""")
	k = k.replace("isi = clamp(isi, 0.0, 0.84);", "isi = clamp(isi + taban, 0.0, 0.84);").replace("uniform vec2 orta", "uniform float taban = 0.0;\nuniform vec2 orta")
	if kume != "ord_ocak":
		k = k.replace("smoothstep(0.55, 0.35, yp.y)", "0.0")      # ateş ağzı yalnız döküm ocağında
	var y := _yol(kume)
	var m := ISIK.malzeme(load(y + "_renk.webp"), load(y + "_orm.webp"), load(y + "_normal.jpg"))
	m.set_shader_parameter("orta", orta)
	m.set_shader_parameter("taban", taban)
	_mal[ad] = ISIK.ortakla(m, k)
	return _mal[ad]


# ================================================================ parçacıklar: duman, kıvılcım, sıcak hava
static func _rampa(l: Array) -> Gradient:
	var r := Gradient.new()
	r.set_offset(0, l[0][0])
	r.set_color(0, l[0][1])
	r.set_offset(1, l[-1][0])
	r.set_color(1, l[-1][1])
	for i in range(1, l.size() - 1):
		r.add_point(l[i][0], l[i][1])
	return r


static func duman_mal() -> StandardMaterial3D:
	if not _mal.has("_duman"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(BAT + "bat_duman.webp")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.particles_anim_loop = false
		_mal["_duman"] = m
	return _mal["_duman"]


## Süren duman: `boy` m yükselir, rüzgârla güneydoğuya kayar. Baca, ocak, soğuyan kalıp buharı
static func duman(kok: Node3D, p: Vector3, boy: float, en: float, renk: Color, sayi := 16, omur := 6.0) -> CPUParticles3D:
	if not ResourceLoader.exists(BAT + "bat_duman.webp"):
		return null
	var d := CPUParticles3D.new()
	d.name = "Duman"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * en
	q.material = duman_mal()
	d.mesh = q
	d.amount = sayi
	d.lifetime = omur
	d.preprocess = omur * 1.5
	d.randomness = 0.35
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = en * 0.18
	d.direction = Vector3(0.16, 1, 0.10)
	d.spread = 7.0
	d.gravity = Vector3(0.10, 0.02, 0.06)
	d.initial_velocity_min = boy / omur * 0.8
	d.initial_velocity_max = boy / omur * 1.15
	d.angle_min = -180.0
	d.angle_max = 180.0
	d.angular_velocity_min = -9.0
	d.angular_velocity_max = 9.0
	d.scale_amount_min = 0.7
	d.scale_amount_max = 1.2
	var c := Curve.new()
	c.max_value = 3.5
	c.add_point(Vector2(0, 0.55))
	c.add_point(Vector2(0.35, 1.5))
	c.add_point(Vector2(1, 3.2))
	d.scale_amount_curve = c
	d.anim_offset_max = 0.99
	d.color_ramp = _rampa([[0.0, Color(renk, 0.0)], [0.10, renk], [0.45, Color(renk, renk.a * 0.55)], [1.0, Color(renk.lightened(0.15), 0.0)]])
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.visibility_aabb = AABB(Vector3(-boy, -1, -boy), Vector3(boy * 2, boy * 1.6, boy * 2))
	d.set_meta("no_walk", true)
	kok.add_child(d)
	d.position = p
	return d


static func _iz_ag() -> ArrayMesh:
	if not _ag.has("_iz"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2:
			var u := Vector3(1, 0, 0) if k == 0 else Vector3(0, 0, 1)
			var v := [u * -0.5 + Vector3(0, -0.5, 0), u * 0.5 + Vector3(0, -0.5, 0), u * 0.5 + Vector3(0, 0.5, 0), u * -0.5 + Vector3(0, 0.5, 0)]
			var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uv[i])
				st.add_vertex(v[i])
		_ag["_iz"] = st.commit()
	return _ag["_iz"]


const KIV := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float a = smoothstep(1.0, 0.1, abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = COLOR.rgb * 1.15;
	ALPHA = a * COLOR.a;
}
"""


## Kıvılcım: hızına uzayan ince akkor çizgiler, yaylanıp düşer
static func kivilcim(kok: Node3D, p: Vector3, sayi := 34, hiz := 2.4, omur := 0.7, yon := Vector3.UP, sac := 62.0) -> CPUParticles3D:
	var d := CPUParticles3D.new()
	d.name = "Kivilcim"
	d.mesh = _iz_ag()
	d.material_override = _golg("kiv", KIV)
	d.amount = sayi
	d.lifetime = omur
	d.randomness = 0.8
	d.lifetime_randomness = 0.6
	d.direction = yon
	d.spread = sac
	d.gravity = Vector3(0, -7.5, 0)
	d.initial_velocity_min = hiz * 0.35
	d.initial_velocity_max = hiz * 1.25
	d.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = 0.04
	d.scale_amount_min = 0.5
	d.scale_amount_max = 1.3
	d.split_scale = true
	var ince := Curve.new()
	ince.add_point(Vector2(0, 0.011))
	ince.add_point(Vector2(1, 0.004))
	var uzun := Curve.new()
	uzun.add_point(Vector2(0, 0.085))
	uzun.add_point(Vector2(1, 0.030))
	d.scale_curve_x = ince
	d.scale_curve_y = uzun
	d.scale_curve_z = ince
	d.color_ramp = _rampa([[0.0, Color(1.0, 0.80, 0.42, 1.0)], [0.25, Color(1.0, 0.52, 0.13, 1.0)], [0.7, Color(0.95, 0.24, 0.04, 0.85)], [1.0, Color(0.5, 0.07, 0.01, 0.0)]])
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.set_meta("no_walk", true)
	kok.add_child(d)
	d.position = p
	return d


## Sıcak hava: arkasındaki görüntüyü dalgalandıran, kenarı sönen perde (yalnız ekran okuması; renk katmaz)
const ISI := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D ekran : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D derin : hint_depth_texture, filter_nearest, repeat_disable;
uniform float guc = 0.006;
uniform float kat = 4.0;             // glow açıkken ekran dokusu ¼ parlaklıkta durur
""" + GURULTU + """
void vertex() {
	vec3 sag = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 ol = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(sag * ol.x, 0.0), vec4(0.0, ol.y, 0.0, 0.0), vec4(cross(sag, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float k = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x) * smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.86, UV.y);
	vec2 n = vec2(gur(vec2(UV.x * 7.0, UV.y * 5.0 + TIME * 1.9)), gur(vec2(UV.x * 7.0 + 5.0, UV.y * 5.0 + TIME * 2.3))) - 0.5;
	vec2 uv = SCREEN_UV + n * guc * k * 2.0;
	// ekran kopyası saydam göğü (Hava/Gok) içermez: gök düşen yerde perde yok, kayma göğe taşarsa kaymaz
	float gok = step(0.0000001, texture(derin, SCREEN_UV).r);
	uv = mix(SCREEN_UV, uv, step(0.0000001, texture(derin, uv).r));
	ALBEDO = texture(ekran, uv).rgb * kat;
	ALPHA = smoothstep(0.02, 0.25, k) * gok;
}
"""


static func sicak_hava(kok: Node3D, p: Vector3, en: float, boy: float, guc := 0.006) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := _golg("isi", ISI)
	m.set_shader_parameter("guc", guc)
	var mi := _dugum(kok, q, m, "SicakHava", false)
	mi.scale = Vector3(en, boy, 1)
	mi.position = p + Vector3(0, boy * 0.5, 0)
	mi.custom_aabb = AABB(Vector3(-1, -0.6, -1), Vector3(2, 1.2, 2))
	mi.set_meta("no_walk", true)
	return mi


## Yere sinmiş is, kül ve kömür tozu: ortası koyu, kenarı dağınık çarpan leke
const LEKE := """shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, shadows_disabled, depth_draw_never;
uniform vec3 ton = vec3(0.42, 0.37, 0.33);
uniform float guc = 0.85;
uniform float kat = 4.0;
""" + GURULTU + """
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float g = gur(w * 1.7) , i = gur(w * 9.0);
	float a = smoothstep(1.0, 0.25, length(p) + (g - 0.5) * 0.9) * mix(0.55, 1.1, i) * guc;
	ALBEDO = mix(vec3(1.0), ton, clamp(a, 0.0, 1.0)) * kat;      // glow açıkken motor sahneyi ¼ parlaklıkta saklar (dis_isik.gd KOD_CARPAN)
}
"""


static func leke(kok: Node3D, xf: Transform3D, en: float, boy: float, ton := Color(0.42, 0.37, 0.33), guc := 0.85) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(en, boy)
	var m := _golg("leke", LEKE)
	m.set_shader_parameter("ton", Vector3(ton.r, ton.g, ton.b))
	m.set_shader_parameter("guc", guc)
	m.render_priority = -2
	var mi := _dugum(kok, q, m, "Leke", false)
	mi.transform = xf
	mi.set_meta("no_walk", true)
	return mi


# ================================================================ Bölüm 10b: döküm yeri
## `f` FOUNDRY. Ocak kutusu, pota evi ve üç kalıbın yeri sözleşme (chapter10b.gd); burada yalnız görünüş. Döner: canlı düğümler
static func dokumhane(sahne: Node3D, f: Vector3) -> Dictionary:
	var kok := Node3D.new()
	kok.name = "DokumYeri"
	kok.position = f
	sahne.add_child(kok)
	var l: Array = [["ord_ocak", "Ocak", Transform3D()], ["ord_ocak", "Tabela", yer(0, 2.50, -0.690)], ["ord_ocak", "Koruk", yer(1.17, 0, -1.30)]]
	for i in 3:
		l.append(["ord_dokum", "Kalip", yer(-1.4 + i * 1.4, 0, 1.4, i * 118.0)])
		l.append(["ord_dokum", "KalipDibi", yer(-1.4 + i * 1.4, 0, 1.4, 40.0 + i * 100.0)])
	l.append_array([["ord_dokum", "Vinc", yer(4.80, 0, 1.55)], ["ord_dokum", "VincYuk", yer(3.05, 3.20, 1.55, 30.0)],
		["ord_dokum", "Cukur", yer(3.05, 0, 1.50, 3.0)], ["ord_dokum", "TakimAskisi", yer(-2.95, 0, -2.15, 18.0)],
		["ord_dokum", "OdunIstifi", yer(-1.2, 0, -4.1, 6.0)], ["ord_dokum", "KomurYigini", yer(-4.7, 0, -0.9, 200.0)],
		["ord_dokum", "SuTeknesi", yer(-3.0, 0, 0.35, 74.0)], ["ord_dokum", "KulceYigini", yer(1.05, 0, 3.05, -28.0)],
		["ord_dokum", "Curuf", yer(-0.65, 0, 0.62, 0.0)], ["ord_dokum", "Curuf", yer(0.85, 0, 2.15, 130.0)]])
	if var_mi("bat_depo"):
		l.append_array([["bat_depo", "SuFicisi", yer(-1.62, 0, -1.72, 60.0)], ["bat_depo", "KirintiYonga", yer(-0.2, 0, -3.3, 20.0)],
			["bat_depo", "KirintiTasA", yer(2.2, 0, 3.3, 50.0)]])
	kur(kok, l, "Dokum")
	for q: Array in l:
		match String(q[1]):
			"TakimAskisi", "OdunIstifi", "SuTeknesi", "KulceYigini", "Koruk", "SuFicisi":
				engel(kok, q[0], q[1], q[2], 0.9, 1.7)
			"KomurYigini":
				engel(kok, q[0], q[1], q[2], 0.6)
			"Cukur":
				engel(kok, q[0], q[1], q[2], 0.72)
	var dk := StaticBody3D.new()      # vincin direği ve ayakları
	var ds := CollisionShape3D.new()
	var dc := CylinderShape3D.new()
	dc.radius = 0.36
	dc.height = 3.0
	ds.shape = dc
	dk.add_child(ds)
	dk.set_meta("no_climb", true)
	kok.add_child(dk)
	dk.position = Vector3(4.80, 1.5, 1.55)
	var o := {"kok": kok}
	o["kor"] = _dugum(kok, ag("ord_ocak", "KorYatagi"), kor_malzeme(), "Kor", false)
	leke(kok, yer(0, 0.022, 0.1), 7.4, 6.6)
	leke(kok, yer(-4.7, 0.024, -0.9), 3.4, 3.2, Color(0.30, 0.29, 0.29), 0.95)
	duman(kok, Vector3(0, 3.85, -1.62), 9.0, 0.62, Color(0.52, 0.49, 0.46, 0.55), 20, 7.0)
	for q: Vector3 in [Vector3(2.72, 0.26, 1.14), Vector3(3.41, 0.22, 1.84)]:
		duman(kok, q, 1.5, 0.20, Color(0.92, 0.90, 0.86, 0.30), 8, 3.2)
	kivilcim(kok, Vector3(0, 1.10, -1.25), 9, 1.7, 1.1, Vector3(0, 1, 0.12), 26.0)
	o["isi_ocak"] = sicak_hava(kok, Vector3(0, 1.15, -0.62), 1.7, 1.5, 0.005)
	# ateş ağzının içi: köz önündeki toprağı ve külü boyar
	var i1 := OmniLight3D.new()
	i1.light_color = Color("ff7a2c")
	i1.light_energy = 1.1
	i1.omni_range = 1.7
	i1.position = Vector3(0, 0.30, -0.30)
	kok.add_child(i1)
	# döküm anı: akışın kendi ışığı (yüz, önlük, kalıp), kıvılcımı ve sıcak havası
	var i2 := OmniLight3D.new()
	i2.light_color = Color("ffa552")
	i2.light_energy = 0.0
	i2.omni_range = 4.2
	i2.visible = false
	kok.add_child(i2)
	o["isik"] = i2
	var k := kivilcim(kok, Vector3.ZERO, 60, 2.7, 0.75)
	k.emitting = false
	k.visible = false
	o["kivilcim"] = k
	o["isi"] = sicak_hava(kok, Vector3.ZERO, 1.3, 1.6, 0.008)
	(o["isi"] as Node3D).visible = false
	return o


# ================================================================ Ordugâh mutfağı
## `c` pavyonun ortası. Dikmeler (±3; ±2), kazanlar (−1,8/0/1,8; −0,8), dev kazan (−3,6; −1,2), tezgâh (0; 1,4), çuvallar (2,9; −0,6): çarpışmaları
## camp_day.gd'de. Döner: {"kok", "ates": [[yer, yarı en/boy], …]}
static func mutfak(sahne: Node3D, c := Vector3.ZERO) -> Dictionary:
	var kok := Node3D.new()
	kok.name = "MutfakYeri"
	kok.position = c
	sahne.add_child(kok)
	var l: Array = [["ord_mutfak", "TenteDirek", Transform3D()], ["ord_mutfak", "Aski", yer(0, 0, -1.96)], ["ord_mutfak", "DevKazan", yer(-3.6, 0, -1.2, 20.0)],
		["ord_mutfak", "Cuvallar", yer(2.9, 0, -0.6)], ["ord_mutfak", "Kutuk", yer(4.4, 0, -3.3, 25.0)],
		["ord_sofra", "Tezgah", yer(0, 0, 1.4)], ["ord_sofra", "Dograma", yer(0, 0.900, 1.4)], ["ord_sofra", "SofraSol", yer(0, 0.900, 1.4)], ["ord_sofra", "SofraSag", yer(0, 0.900, 1.4)],
		["ord_sofra", "ErzakYer", yer(-2.35, 0, 1.15, 62.0)]]
	for i in 3:
		l.append(["ord_mutfak", ["KazanA", "KazanB", "KazanC"][i], yer(-1.8 + i * 1.8, 0, -0.8, [4.0, -3.0, 7.0][i])])
	if var_mi("bat_depo"):
		l.append_array([["bat_depo", "SuFicisi", yer(-3.4, 0, 1.3, 40.0)], ["bat_depo", "Kup", yer(-3.6, 0, 2.2, 110.0)], ["bat_depo", "FiciSade", yer(-4.3, 0, 1.7, 200.0, 1.25)],
			["bat_depo", "KirintiYonga", yer(3.6, 0, -2.5, 20.0)], ["bat_depo", "KirintiSamanA", yer(-0.9, 0, 2.6, 0.0)], ["bat_depo", "KirintiSamanB", yer(2.4, 0, 1.5, 80.0)]])
	kur(kok, l, "Mutfak")
	for q: Array in l:
		if String(q[1]) in ["ErzakYer", "Kutuk"]:
			engel(kok, q[0], q[1], q[2], 0.7, 0.8)
	bez(kok, "TenteBez", Transform3D())
	leke(kok, yer(0, 0.021, -0.7), 6.4, 2.6, Color(0.40, 0.35, 0.31), 0.9)
	leke(kok, yer(-3.6, 0.023, -1.2), 3.4, 3.2, Color(0.36, 0.32, 0.29), 0.95)
	leke(kok, yer(0, 0.022, 1.7), 4.4, 2.4, Color(0.62, 0.56, 0.48), 0.8)
	for i in 3:
		duman(kok, Vector3(-1.8 + i * 1.8, 1.12, -0.8), 1.15, 0.34, Color(0.93, 0.91, 0.87, [0.30, 0.36, 0.20][i]), 9, 3.0)
	duman(kok, Vector3(-3.6, 1.28, -1.2), 2.6, 0.55, Color(0.92, 0.90, 0.86, 0.34), 12, 4.2)
	return {"kok": kok, "ates": [[Vector3(-1.8, 0.07, -0.72), Vector2(0.30, 0.40)], [Vector3(0, 0.07, -0.72), Vector2(0.30, 0.40)], [Vector3(1.8, 0.07, -0.72), Vector2(0.30, 0.40)], [Vector3(-3.6, 0.07, -1.2), Vector2(0.46, 0.42)]]}


# ================================================================ kamp ateşi, meşale, esir alanı
## Night.campfire'ın kurduğu düğüm (ışığın üstü) yeni görünüşe geçer: ışık ve çarpışma aynı kalır, taş/odun/alev değişir
static func ates_giydir(isik: OmniLight3D, olcu: float, hava: GDScript, gece := true, mangal := false) -> void:
	if isik == null or not var_mi("ord_esir"):
		return
	var f := isik.get_parent() as Node3D
	for n in f.get_children():
		if n is Node3D and not n is StaticBody3D and n != isik:
			(n as Node3D).visible = false
	if mangal:
		return
	kur(f, [["ord_esir", "KampAtesi", yer(0, 0, 0, fposmod(f.position.x * 71.0 + f.position.z * 37.0, 360.0), olcu)]], "Kamp")
	var kr := _dugum(f, ag("ord_esir", "KampKor"), kor_malzeme(Vector2.ZERO, "ord_esir", 0.10), "Kor", false)
	kr.transform = yer(0, 0, 0, 0.0, olcu)
	hava.alev(f, Vector3(0, 0.07, 0) * olcu, Vector2(0.44, 0.80) * olcu, gece)
	hava.alev(f, Vector3(0.10, 0.06, 0.08) * olcu, Vector2(0.30, 0.52) * olcu, gece)
	if gece:
		kivilcim(f, Vector3(0, 0.5, 0) * olcu, 9, 1.1, 1.5, Vector3.UP, 16.0)


## Meşaleler: eski direk ve kâse gizlenir (çarpışma durur). yerler: [[dip, boy], …] tek ağ
static func mesaleler(kok: Node3D, yerler: Array, hava: GDScript, gece := true) -> void:
	if not var_mi("ord_esir"):
		return
	var l: Array = []
	for q: Array in yerler:
		var p: Vector3 = q[0]
		var t := p + Vector3(0, float(q[1]), 0)
		for n in kok.get_children():
			if n is Node3D and not n is StaticBody3D and not n is Light3D and Vector2((n as Node3D).position.x - p.x, (n as Node3D).position.z - p.z).length() < 0.02 and (n as Node3D).position.y < t.y + 0.5:
				(n as Node3D).visible = false
		l.append(["ord_esir", "Mesale", yer(t.x, t.y, t.z, p.x * 50.0 + p.z * 23.0)])
		hava.alev(kok, t + Vector3(0, -0.02, 0), Vector2(0.17, 0.36), gece)
	kur(kok, l, "Mesale")


## Kazık çit: a'dan b'ye 2,10 m'lik panolar (uçta esneyerek tam oturur); sırıklar `ic` tarafına bakar
static func kazik_cit(l: Array, a: Vector3, b: Vector3, ic: Vector3) -> void:
	if (b - a).cross(Vector3.UP).dot(ic - (a + b) * 0.5) < 0.0:
		var t := a
		a = b
		b = t
	var L := a.distance_to(b)
	var n := maxi(1, roundi(L / 2.1))
	var u := (b - a) / L
	var bz := Basis(u, Vector3.UP, u.cross(Vector3.UP))
	for i in n:
		l.append(["ord_esir", "KazikA" if (i * 7 + int(L)) % 3 != 0 else "KazikB", Transform3D(bz * Basis.from_scale(Vector3(L / (n * 2.1), 1.0 + 0.03 * sin(i * 2.4), 1.0)), a + u * (L * i / n))])


## Ayaklı demir mangal (ağzı y 0,78): kömür, köz, alçak alev
static func mangal(kok: Node3D, p: Vector3, hava: GDScript, gece := true) -> void:
	kur(kok, [["ord_esir", "Mangal", yer(p.x, p.y, p.z, 20.0)]], "Mangal")
	var kr := _dugum(kok, ag("ord_esir", "MangalKor"), kor_malzeme(Vector2.ZERO, "ord_esir", 0.10), "MangalKor", false)
	kr.position = p
	hava.alev(kok, p + Vector3(0, 0.74, 0), Vector2(0.22, 0.34), gece)


# ================================================================ gece: asılı fenerler ve ipleri
## Fenerin bezi içeriden mumla ışır (açık renkli yüz); demiri koyu kalır
static func fener_malzeme() -> ShaderMaterial:
	if not _mal.has("fener"):
		var y := _yol("ord_meydan")
		var m := ISIK.malzeme(load(y + "_renk.webp"), load(y + "_orm.webp"), load(y + "_normal.jpg"))
		var k := _kod().replace("void fragment() {", "varying float fy;\nvoid vertex() { fy = VERTEX.y; }\nvoid fragment() {")
		k = k.replace("EMISSION = cik(is_l);", """float bezi = smoothstep(0.26, 0.44, a0.r);
	float mum = 0.62 + 0.75 * exp(-pow((fy + 0.34) / 0.075, 2.0));
	EMISSION = cik(is_l) * (1.0 - bezi) + bezi * a0 * vec3(1.18, 0.82, 0.42) * mum * 1.15;""")
		_mal["fener"] = ISIK.ortakla(m, k)
	return _mal["fener"]


## asili: fenerlerin asılma noktaları (dönüşüm). Tek çoklu ağ
static func fenerler(kok: Node3D, asili: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag("ord_meydan", "Fener")
	mm.instance_count = asili.size()
	for i in asili.size():
		mm.set_instance_transform(i, asili[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Fenerler"
	mi.multimesh = mm
	mi.material_override = fener_malzeme()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_outline", true)
	mi.set_meta("no_walk", true)
	kok.add_child(mi)
	return mi


static func ip_malzeme() -> ShaderMaterial:
	return _koseli("ip", "mix(vec3(0.30, 0.23, 0.13), vec3(0.60, 0.49, 0.31), COLOR.r)", 0.9)


## Halatlar: her biri nokta dizisi; beş köşeli boru, tek ağ
static func ipler(kok: Node3D, diziler: Array, r := 0.013) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var say := 0
	for d: Array in diziler:
		for i in d.size():
			var p: Vector3 = d[i]
			var u := ((d[mini(i + 1, d.size() - 1)] as Vector3) - (d[maxi(i - 1, 0)] as Vector3)).normalized()
			var a := u.cross(Vector3.UP if absf(u.y) < 0.95 else Vector3.RIGHT).normalized()
			var b := a.cross(u)
			for k in 5:
				var n := a * cos(TAU * k / 5.0) + b * sin(TAU * k / 5.0)
				st.set_normal(n)
				st.set_tangent(Plane(u, 1.0))
				st.set_uv(Vector2.ZERO)
				st.set_color(Color(0.35 + 0.65 * fposmod((i + k * 0.2) * 0.618, 1.0), 0, 0))
				st.add_vertex(p + n * r)
			if i > 0:
				for k in 5:
					var q := say + (i - 1) * 5 + k
					var w := say + (i - 1) * 5 + (k + 1) % 5
					for t: int in [q, w, q + 5, w, w + 5, q + 5]:
						st.add_index(t)
		say += d.size() * 5
	var mi := _dugum(kok, st.commit(), ip_malzeme(), "Ipler", false)
	mi.set_meta("no_walk", true)
	return mi
