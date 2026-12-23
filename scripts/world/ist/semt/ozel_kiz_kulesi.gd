extends RefCounted
## KIZ KULESİ: P12'nin kiz_kulesi_a'sı dunya.gd `_kiz_kulesi` kökünde (aynı yer, aynı kot: avlu taşı yerel y 0,15, eski tabanın üstüyle aynı).
## Eski kutular `layers = 0` olur; çarpışmaları yoktu, form 10'un kapağı (Konma_form_9) IstSehir'indir, dokunulmaz.
## Su: denizin gölgelendiricisi S1'in. Bugünkü opak suda yansıma yok; kulenin yansıması ve kaya dibi köpüğü burada saydam iki ağdır.
## Deniz malzemesinde `kiyi_yansima` varsa (P8 suyu) bu ikisi kurulmaz.
const SEMT := "Kız Kulesi (Damalis)"
const BOLUM := []
const DUNYA := "v2"
const PARCA := ["kiz_kulesi_a", "uskudar_yelkenli"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const ESLE := preload("res://scripts/world/ist/semt/ozel_s3_esle.gd")
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const E := 2005.0
const N := 1390.0
const ATES_KOD := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float evre = 0.0;
float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float gn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {      // dik eksende kameraya döner
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 f = normalize(vec3(INV_VIEW_MATRIX[3].x - o.x, 0.0, INV_VIEW_MATRIX[3].z - o.z) + vec3(1e-4, 0.0, 0.0));
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + r * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + f * 0.12, 1.0);
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME + evre;
	float x = (UV.x - 0.5) * 2.0 + (gn(vec2(y * 2.3 - t * 1.5, evre)) - 0.5) * 0.95 * y;
	float s = gn(vec2(x * 3.2 + evre, y * 2.4 - t * 2.6)) * 0.62 + gn(vec2(x * 7.5, y * 5.5 - t * 4.2)) * 0.38;
	float en = mix(0.62, 0.05, smoothstep(0.05, 1.0, y)) * smoothstep(-0.02, 0.10, y);
	float g = smoothstep(0.0, 0.42, en - abs(x) * 0.86 + (s - 0.55) * 0.75 * smoothstep(0.0, 0.35, y)) * (1.0 - smoothstep(0.62, 0.98, y + (s - 0.5) * 0.5));
	vec3 c = mix(vec3(0.95, 0.16, 0.015), vec3(1.0, 0.52, 0.07), smoothstep(0.15, 0.65, g));
	ALBEDO = mix(c, vec3(1.0, 0.74, 0.32), smoothstep(0.62, 1.0, g) * (1.0 - 0.6 * y)) * g * 0.95;
}
"""
## Denizin dalgası (assets/shaders/water.gdshader waves()): bindirme suyun tam üstünde kalsın
const DALGA := """
uniform float dalga = 0.25;
float waves(vec2 p, float t) { return sin(p.x * 0.13 + t * 1.1) * 0.5 + sin(p.y * 0.19 - t * 0.8) * 0.35 + sin((p.x + p.y) * 0.06 + t * 0.5) * 0.6 + sin((p.x - p.y) * 0.31 + t * 1.7) * 0.15; }
varying vec3 wp;
float kabar(vec3 w, vec3 cam, float t) { return waves(w.xz, t) * dalga * mix(0.12, 1.0, smoothstep(5.0, 28.0, length(w.xz - cam.xz))); }
"""
const YANSIMA_KOD := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform vec3 kok = vec3(0.0);
uniform vec3 yuz_px = vec3(0.5); uniform vec3 yuz_nx = vec3(0.5); uniform vec3 yuz_pz = vec3(0.5); uniform vec3 yuz_nz = vec3(0.5);
uniform vec3 kaya = vec3(0.2);
uniform vec3 alev = vec3(0.0);
uniform float guc = 0.8;
//DALGA
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += kabar(wp, INV_VIEW_MATRIX[3].xyz, TIME);
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.997, 1.0);
}
// kutu: yakın kesişme (yoksa 1e9) ve vurulan yüzün yönü
float kutu(vec3 o, vec3 d, vec3 a, vec3 b, inout vec3 n) {
	vec3 t0 = (a - o) / d, t1 = (b - o) / d, k = min(t0, t1), u = max(t0, t1);
	float x = max(max(k.x, k.y), k.z), y = min(min(u.x, u.y), u.z);
	if (x > y || x < 0.0) return 1e9;
	n = k.x > max(k.y, k.z) ? vec3(-sign(d.x), 0.0, 0.0) : (k.z > k.y ? vec3(0.0, 0.0, -sign(d.z)) : vec3(0.0, 1.0, 0.0));
	return x;
}
vec4 bak(vec3 o, vec3 d) {
	vec3 n = vec3(0.0), m = n; float t = 1e9, q; float ust = 6.0;
	q = kutu(o, d, vec3(-11.85, -2.0, -8.85), vec3(11.85, 6.0, 8.85), m); if (q < t) { t = q; n = m; ust = 6.0; }
	q = kutu(o, d, vec3(-2.25, -2.0, -3.75), vec3(5.25, 14.5, 3.75), m); if (q < t) { t = q; n = m; ust = 14.5; }
	for (int i = 0; i < 4; i++) {
		vec3 c = vec3(i < 2 ? -11.25 : 11.25, 0.0, (i & 1) == 0 ? -8.25 : 8.25);
		q = kutu(o, d, c + vec3(-1.7, -2.0, -1.7), c + vec3(1.7, 8.5, 1.7), m); if (q < t) { t = q; n = m; ust = 8.5; }
	}
	vec3 ky = vec3(0.0); float tk = kutu(o, d, vec3(-13.4, -2.0, -10.4), vec3(13.4, 0.15, 10.4), ky);
	if (tk < t && tk < 1e8) return vec4(kaya, 0.75);
	if (t > 1e8) return vec4(0.0);
	vec3 p = o + d * t;
	float s = abs(n.x) > 0.5 ? p.z : p.x;
	if (p.y > ust - 0.95 && fract(s / 1.62) > 0.60) return vec4(0.0);      // mazgal aralığı
	vec3 c = n.x > 0.5 ? yuz_px : n.x < -0.5 ? yuz_nx : n.z > 0.5 ? yuz_pz : yuz_nz;
	c *= mix(vec3(1.0), vec3(0.86, 0.66, 0.54), smoothstep(0.25, 0.55, fract(p.y / 1.55)) * smoothstep(0.95, 0.75, fract(p.y / 1.55)) * step(2.2, p.y));      // tuğla kuşakları
	return vec4(c * (0.86 + 0.14 * smoothstep(0.0, 3.0, p.y)), 1.0);
}
void fragment() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz, v = normalize(wp - cam);
	// ucuz eleme: yansıyan ışın kulenin yanından geçiyorsa (denizin çoğu) hiç hesap yok
	vec2 dh = normalize(v.xz + vec2(1e-5)), kk = kok.xz - wp.xz;
	float ile = dot(kk, dh);
	if (ile < -18.0 || abs(kk.x * dh.y - kk.y * dh.x) > 24.0 + 0.12 * max(ile, 0.0)) discard;
	float uz = length(wp - cam), yat = 1.0 / (1.0 + uz * 0.010);
	vec2 q = wp.xz;
	vec2 a = texture(gurultu, q / vec2(9.0, 7.0) + TIME * vec2(0.021, 0.013)).rg + texture(gurultu, q.yx / vec2(5.2, 6.1) - TIME * vec2(0.017, 0.024)).gr - 1.0;
	vec2 b = texture(gurultu, q / 2.3 + TIME * vec2(-0.05, 0.043)).rg - 0.5;
	vec2 egim = a * 0.085 + b * 0.075 * yat;
	vec4 top = vec4(0.0);
	vec3 o = wp - kok;
	for (int i = 0; i < 3; i++) {
		vec2 e = egim * (0.55 + 0.45 * float(i)) + (b.yx) * 0.03 * float(i - 1);
		vec3 n = normalize(vec3(-e.x, 1.0, -e.y));
		vec3 r = reflect(v, n);
		r.y = abs(r.y) + 0.002;
		r += vec3(1e-5);
		vec4 c = bak(o, r);
		top += vec4(c.rgb * c.a, c.a);
	}
	vec3 r0 = reflect(v, normalize(vec3(-egim.x, 1.0, -egim.y)));
	float ct = clamp(-v.y, 0.0, 1.0);
	float fr = mix(0.24, 0.80, pow(1.0 - ct, 2.2));
	float kenar = 1.0 - smoothstep(0.75, 1.0, length(o.xz) / YARI);
	// gece: sepetin ateşi suda dikey, kırık bir yol olur
	vec3 af = vec3(-0.85, 16.0, -2.35) - o; vec3 yn = normalize(af);
	float yol = exp(-pow(length((r0 - yn).xz - v.xz * dot((r0 - yn).xz, v.xz)) * 27.0, 2.0)) * exp(-pow((r0.y - yn.y) * 2.6, 2.0)) * smoothstep(0.42, 0.86, a.x * 1.3 + b.y * 1.4 + 0.60);
	float al = top.a / 3.0 * fr * guc * kenar;
	vec3 c = top.rgb / max(top.a, 1e-3);
	float ay = clamp(yol * dot(alev, vec3(0.34)) * kenar, 0.0, 0.62);
	ALBEDO = mix(c, alev, ay / max(ay + al * (1.0 - ay), 1e-3));
	ALPHA = clamp(ay + al * (1.0 - ay), 0.0, 1.0);
	if (ALPHA < 0.004) discard;
}
"""
const KOPUK_KOD := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform vec3 renk = vec3(0.8);
//DALGA
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += kabar(wp, INV_VIEW_MATRIX[3].xyz, TIME);
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.996, 1.0);
}
void fragment() {
	float n = texture(gurultu, wp.xz / 3.1 + TIME * vec2(0.02, -0.015)).r * 0.6 + texture(gurultu, wp.zx / 1.3 - TIME * vec2(0.03, 0.02)).g * 0.4;
	float sal = 0.10 * sin(TIME * 0.9 + wp.x * 0.21 + wp.z * 0.17);
	float k = COLOR.a + sal;
	ALBEDO = renk;
	ALPHA = smoothstep(0.52, 0.74, n * 0.75 + k * 0.55) * smoothstep(0.0, 0.25, COLOR.a) * 0.62;
}
"""


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if not S3.tam(PARCA):
		return
	var d := ebeveyn
	while d != null and not d.has_method("_kiz_kulesi"):
		d = d.get_parent() as Node3D
	if d != null:
		var eski_ := d.find_child("KizKulesi", true, false)
		if eski_ != null:
			for g: Node in eski_.find_children("*", "VisualInstance3D", true, false):
				(g as VisualInstance3D).layers = 0
	var c := IstGeo.w(E, N)
	var kok := _ada(ebeveyn, "kiz_kulesi_a", Vector3(c.x, maxf(IstGeo.h(c.x, c.z), 0.3), c.z), 75.0, 265.0)
	# iki yelkenli kayık ve martılar: kule boş ufukta durmaz
	for q: Array in [[-38.0, 47.0, 32.0], [58.0, -62.0, 214.0]]:
		var y := S3.anit(kok, "uskudar_yelkenli", Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])) * Basis(Vector3.BACK, 0.06), Vector3(q[0], -kok.position.y, q[1])), 60.0, 250.0)
		y.name = "Yelkenli%d" % int(q[0])
	_marti(kok)
	if d == null or not _su_yansitir(d):
		_su(kok)
	S3.isaretle(kok)
	kok.add_child(ESLE.new())


static func _ada(ebeveyn: Node3D, ad: String, yer: Vector3, s0: float, s1: float) -> Node3D:
	var kok := Node3D.new()
	kok.name = "KizKulesi_S3"
	kok.position = yer
	ebeveyn.add_child(kok)
	var kopya := {}
	var sinir := [0.0, s0, s1, 0.0]
	for i in 3:
		var m: Mesh = S3.k().ag(ad, i)
		var mi := MeshInstance3D.new()
		mi.name = "%s_k%d" % [ad, i]
		mi.mesh = m
		mi.visibility_range_begin = sinir[i]
		mi.visibility_range_end = sinir[i + 1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in m.get_surface_count():
			mi.set_surface_override_material(s, _gece_mal(m.surface_get_material(s), kopya))
		kok.add_child(mi)
	for q: Array in S3.k().ek(ad).get("ates", []):
		_ates(kok, q)
	return kok


## Kopya malzeme: acik_gece = 1 (denizin ortasında sokak ışığı yok); öbür ışık değerleri her kipte kitin malzemesinden okunur
static func _gece_mal(as_: Material, kopya: Dictionary) -> Material:
	if not (as_ is ShaderMaterial):
		return as_
	if not kopya.has(as_):
		var m := as_.duplicate() as ShaderMaterial
		m.set_shader_parameter("acik_gece", 1.0)
		kopya[as_] = m
		var ad := []
		for p: Dictionary in RenderingServer.get_shader_parameter_list(m.shader.get_rid()):
			if p["name"] != "acik_gece" and p["type"] != TYPE_OBJECT:
				ad.append(p["name"])
		S3.mal_ekle(m, func(mal: ShaderMaterial, _kip: String) -> void:
			for a: String in ad:
				var v: Variant = (as_ as ShaderMaterial).get_shader_parameter(a)
				if v != null:
					mal.set_shader_parameter(a, v), as_ as ShaderMaterial)
	return kopya[as_]


## Sepetin ateşi: iki alev levhası ve sıcak ışık, yalnız akşam ve gece. q: [x, y, z, boy]
static func _ates(kok: Node3D, q: Array) -> void:
	var n := Node3D.new()
	n.name = "Ates"
	n.position = Vector3(q[0], q[1], q[2])
	n.visible = false
	kok.add_child(n)
	var sh := Shader.new()
	sh.code = ATES_KOD
	var b: float = q[3]
	var bas: ShaderMaterial
	for i in 2:
		var p := QuadMesh.new()
		p.size = Vector2(b * (0.80 - 0.22 * i), b * (1.0 + 0.28 * i))
		p.center_offset = Vector3(0, p.size.y * 0.5 - 0.10 * b, 0)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("evre", 3.7 * i)
		var mi := MeshInstance3D.new()
		mi.mesh = p
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 2.0
		n.add_child(mi)
		bas = m
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a48")
	l.light_energy = 3.6
	l.omni_range = 15.0
	l.omni_attenuation = 1.25
	l.position = Vector3(0, 0.55 * b, 0)
	n.add_child(l)
	var bag: WeakRef = weakref(n)
	S3.mal_ekle(bas, func(_m: ShaderMaterial, kip: String) -> void:
		var k: Node3D = bag.get_ref()
		if k != null:
			k.visible = kip == "gece" or kip == "aksam")


# ------------------------------------------------------------------ su

static func _su_yansitir(d: Node3D) -> bool:
	if not d.has_method("_su_matlar"):
		return false
	for m: ShaderMaterial in d.call("_su_matlar"):
		if m != null and m.shader != null and m.shader.code.contains("uniform vec3 kiyi_yansima"):
			return true
	return false


static func _su(kok: Node3D) -> void:
	var g: Texture2D = load("res://assets/textures/zemin_gurultu.png")
	# yakın: denizin 10 m'lik ızgarasıyla aynı köşeler ve aynı köşegen (dunya.gd SEA_SUB); uzak: tek dörtgen
	for uzak in 2:
		var yari := 420.0 if uzak == 1 else 170.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ad := 10.0 if uzak == 0 else yari * 2.0
		var x0 := (floorf((kok.position.x - yari) / 10.0) * 10.0 if uzak == 0 else kok.position.x - yari) - kok.position.x
		var z0 := (floorf((kok.position.z - yari) / 10.0) * 10.0 if uzak == 0 else kok.position.z - yari) - kok.position.z
		var n := ceili(yari * 2.0 / ad) + (1 if uzak == 0 else 0)
		for j in n:
			for i in n:
				var p := Vector2(x0 + (i + 0.5) * ad, z0 + (j + 0.5) * ad)
				if uzak == 0 and p.length() > yari + 7.0:
					continue
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(x0 + (i + q.x) * ad, -kok.position.y, z0 + (j + q.y) * ad))
		var sh := Shader.new()
		sh.code = YANSIMA_KOD.replace("//DALGA", DALGA).replace("YARI", "%.1f" % yari)
		if uzak == 1:      # düz dörtgen denizin dalgasına batmasın: derinlikte önde (kulenin arkasındaki su yansıtmaz, kuleyi örtmez)
			sh.code = sh.code.replace("* 0.997, 1.0)", "* 0.93, 1.0)")
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("gurultu", g)
		m.set_shader_parameter("dalga", 0.25 if uzak == 0 else 0.0)
		var mi := MeshInstance3D.new()
		mi.name = "Yansima%d" % uzak
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 2.0
		mi.visibility_range_begin = 0.0 if uzak == 0 else 230.0
		mi.visibility_range_end = 230.0 if uzak == 0 else 1600.0
		kok.add_child(mi)
		var bag: WeakRef = weakref(kok)
		S3.mal_ekle(m, func(mal: ShaderMaterial, kip: String) -> void:
			var k: Node3D = bag.get_ref()
			if k == null:
				return
			mal.set_shader_parameter("kok", k.global_position)
			var y := _yuz_renk(kip)
			for a: String in y:
				mal.set_shader_parameter(a, y[a]))
	_kopuk(kok, g)


## Suda görünen kule yüzlerinin rengi (doğrusal): kipin güneşi ve göğü, sıcak taş
static func _yuz_renk(kip: String) -> Dictionary:
	var g: Dictionary = Gun.GUN.get(kip, Gun.GUN["gunduz"])
	var a := Vector3(-46, 130, 0) if kip == "gunduz" or kip == "" else Vector3((g["gunes_donus"] as Vector2).x, (g["gunes_donus"] as Vector2).y, 0)
	var gy := Basis.from_euler(a * (PI / 180.0)).z
	var s: Color = (g["gunes_renk"] as Color).srgb_to_linear()
	var gun := Vector3(s.r, s.g, s.b) * float(g["gunes_enerji"]) * 0.42
	if kip != "gunduz" and kip != "":      # p12.gdshaderinc de alçak güneşi soldurur: taş turuncuya boyanmaz
		gun = gun.lerp(Vector3(1.08, 1.0, 0.86) * gun.dot(Vector3(0.30, 0.59, 0.11)), 0.62) * 0.8
	var gok: Vector3 = (g["gok_ufuk"] as Vector3) * 0.42 + (g["gok_ust"] as Vector3) * 0.16
	if kip == "aksam" or kip == "ikindi" or kip == "sabah":      # turuncu ufuk taşta sarı griye döner; ölçü: karedeki duvarın kendisi
		gok = gok.lerp(Vector3(1.04, 1.0, 0.90) * gok.dot(Vector3(0.30, 0.59, 0.11)), 0.68) * 0.62
	var tas := Vector3(0.44, 0.33, 0.22)
	var o := {}
	for q: Array in [["yuz_px", Vector3.RIGHT], ["yuz_nx", Vector3.LEFT], ["yuz_pz", Vector3.BACK], ["yuz_nz", Vector3.FORWARD]]:
		o[q[0]] = tas * (gok + gun * maxf(gy.dot(q[1]), 0.0)) * 1.55
	o["kaya"] = Vector3(0.24, 0.22, 0.15) * (gok + gun * maxf(gy.y, 0.0) * 0.5)
	o["alev"] = Vector3(1.0, 0.50, 0.16) * (1.0 if kip == "gece" else 0.45 if kip == "aksam" else 0.0)
	o["guc"] = 0.62 if kip == "gece" else 0.86
	return o


## Kaya dibinde kırılan ince köpük: k1 kayanın su yüzüyle kesiştiği çizgi, dışa 1,5 m'de söner
static func _kopuk(kok: Node3D, g: Texture2D) -> void:
	var m: Mesh = S3.k().ag("kiz_kulesi_a", 1)
	var su := -kok.position.y
	var par := []      # [a, b, dış yön]
	var uc := {}
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size(), 3):
			var q: Array[Vector3] = [v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]]
			var k: Array[Vector3] = []
			for i in 3:
				var A := q[i]
				var B := q[(i + 1) % 3]
				if (A.y - su) * (B.y - su) < 0.0:
					k.append(A.lerp(B, (su - A.y) / (B.y - A.y)))
			if k.size() < 2:
				continue
			var n := (q[2] - q[0]).cross(q[1] - q[0])
			n.y = 0.0
			if n.length() < 1e-5:
				continue
			n = n.normalized()
			par.append([k[0], k[1]])
			for p: Vector3 in k:
				var an := Vector2i(roundi(p.x * 50.0), roundi(p.z * 50.0))
				uc[an] = uc.get(an, Vector3.ZERO) + n
	if par.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in par:
		var d: Array[Vector3] = []
		for p: Vector3 in q:
			d.append((uc[Vector2i(roundi(p.x * 50.0), roundi(p.z * 50.0))] as Vector3).normalized())
		var K := [q[0] - d[0] * 0.25, q[1] - d[1] * 0.25, q[1] + d[1] * 1.5, q[0] + d[0] * 1.5]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(1, 1, 1, 1.0 if i < 2 else 0.0))
			st.add_vertex(K[i])
	var sh := Shader.new()
	sh.code = KOPUK_KOD.replace("//DALGA", DALGA)
	var ml := ShaderMaterial.new()
	ml.shader = sh
	ml.set_shader_parameter("gurultu", g)
	var mi := MeshInstance3D.new()
	mi.name = "Kopuk"
	mi.mesh = st.commit()
	mi.material_override = ml
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 320.0
	ml.render_priority = 1      # yansımanın üstünde
	kok.add_child(mi)
	S3.mal_ekle(ml, func(mal: ShaderMaterial, kip: String) -> void:
		mal.set_shader_parameter("renk", Vector3(0.72, 0.76, 0.78) if kip == "gunduz" else Vector3(0.52, 0.40, 0.36) if kip == "aksam" else Vector3(0.10, 0.125, 0.17)))


# ------------------------------------------------------------------ martı

const MARTI_KOD := """shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
varying float gol;
void vertex() {      // INSTANCE_CUSTOM: yarıçap, hız, evre, kanat
	float t = TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z * 6.2832;
	float cirp = sin(TIME * (5.0 + 3.0 * INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.z * 40.0) * smoothstep(-0.2, 0.6, sin(TIME * 0.6 + INSTANCE_CUSTOM.z * 20.0));
	vec3 v = VERTEX;
	v.y += abs(v.x) * (0.10 + 0.55 * cirp) - step(0.5, abs(v.x)) * 0.05;
	float e = 0.28;
	v.xy = mat2(vec2(cos(e), sin(e)), vec2(-sin(e), cos(e))) * v.xy;
	float a = -t;
	v.xz = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * v.xz;
	v += vec3(cos(t) * INSTANCE_CUSTOM.x, sin(t * 1.7) * 1.2, sin(t) * INSTANCE_CUSTOM.x);
	VERTEX = v;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 1.0; }
"""


static func _marti(kok: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ak := Color("f2f1ec")
	var gr := Color("aab0b6")
	var ka := Color("2c2e33")
	for s: float in [-1.0, 1.0]:
		var o := [Vector3(0.05 * s, 0.0, 0.13), Vector3(0.05 * s, 0.0, -0.10), Vector3(0.30 * s, 0.03, 0.19), Vector3(0.30 * s, 0.03, -0.02), Vector3(0.56 * s, 0.02, 0.06), Vector3(0.50 * s, 0.02, -0.03), Vector3(0.70 * s, 0.0, -0.06)]
		for t: Array in [[0, 2, 1, gr], [1, 2, 3, gr], [2, 4, 3, gr], [3, 4, 5, gr], [4, 6, 5, ka]]:
			st.set_color(t[3])
			for k in 3:
				st.add_vertex(o[t[k]])
	var b := [Vector3(0, 0.01, 0.30), Vector3(0.06, 0, 0.05), Vector3(0, 0.05, 0.05), Vector3(-0.06, 0, 0.05), Vector3(0, -0.06, 0.05), Vector3(0, 0, -0.22), Vector3(0.05, 0, -0.32), Vector3(-0.05, 0, -0.32)]
	st.set_color(ak)
	for t: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1], [5, 2, 1], [5, 3, 2], [5, 4, 3], [5, 1, 4], [5, 6, 7]]:
		for k: int in t:
			st.add_vertex(b[k])
	var xf := []
	var oz := []
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 9:
		xf.append(Transform3D(Basis.IDENTITY, Vector3(r.randf_range(-9, 9), r.randf_range(13.0, 25.0), r.randf_range(-9, 9))))
		oz.append(Color(r.randf_range(7.0, 24.0), r.randf_range(0.16, 0.34), r.randf(), r.randf()))
	var mi := S3.coklu(kok, "Marti", st.commit(), xf, [], oz, 0.0, 420.0)
	mi.extra_cull_margin = 30.0
	var sh := Shader.new()
	sh.code = MARTI_KOD
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	var bag: WeakRef = weakref(mi)
	S3.mal_ekle(m, func(_mal: ShaderMaterial, kip: String) -> void:
		var k: Node3D = bag.get_ref()
		if k != null:
			k.visible = kip != "gece")
