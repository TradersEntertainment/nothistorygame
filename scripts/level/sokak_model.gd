extends RefCounted
## DENEME: Blender'da kodla modellenmiş yağmurlu gece sokağı (devir/blender/sokak). GarageStreet'in yerine geçer.
const MM := preload("res://scripts/level/mekan_model.gd")
const KATMAN := 1 << 17          # sokak ağları: garajın gölgesiz lambaları duvardan sızmaz, sokak lambası garaja girmez
const LAMBA_RENK := Color("ff9c48")

const KOD := """shader_type spatial;
render_mode ambient_light_disabled, cull_back, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D isik : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D karsi : hint_default_black, filter_linear_mipmap, repeat_enable;     // karşı yakanın düz görüntüsü (z 17,5)
uniform sampler2D yakin : hint_default_black, filter_linear_mipmap, repeat_enable;     // garaj yakası (z 3,2)
uniform float isik_guc = 1.0;
uniform float ayna_guc = 1.0;
uniform vec3 boya : source_color = vec3(1.0);
uniform vec3 gok : source_color = vec3(0.045, 0.055, 0.085);
uniform vec3 pus : source_color = vec3(0.075, 0.075, 0.095);
uniform float pus_yog = 0.016;
uniform bool yer = false;
uniform vec4 oto[12];
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 halka(vec2 p) {                 // yağmur damlası halkaları: hücre başına bir damla
	vec2 t = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 3.1 : 4.7) + float(k) * 7.3;
		vec2 i = floor(q);
		vec2 f = fract(q) - 0.5;
		float s = h21(i + float(k) * 13.0);
		float z = fract(TIME * (0.9 + 0.5 * s) + s * 7.0);
		vec2 m = (vec2(h21(i + 3.1), h21(i + 9.7)) - 0.5) * 0.5;
		float d = length(f - m);
		float r = z * 0.42;
		float w = exp(-pow((d - r) / 0.035, 2.0)) * (1.0 - z) * (1.0 - z);
		t += normalize(f - m + 1e-4) * w * step(s, 0.75);
	}
	return t;
}
vec3 cephe(vec3 p, vec3 r, float kaba) {
	bool ileri = r.z > 0.0;
	float duz = ileri ? 17.5 : 3.2;
	float u = (duz - p.z) / (abs(r.z) < 0.02 ? (ileri ? 0.02 : -0.02) : r.z);
	if (u < 0.0) return gok;
	vec3 h = p + r * u;
	vec2 uv = vec2((h.x + 24.0) / 48.0, 1.0 - h.y / 18.0);
	float lod = log2(1.0 + kaba * kaba * u * 60.0);
	vec2 yv = vec2(uv.x, clamp(uv.y, 0.002, 0.998));
	vec3 c = textureLod(karsi, yv, lod).rgb;
	if (!ileri) c = textureLod(yakin, yv, lod).rgb;
	c = mix(c, gok, smoothstep(16.0, 18.0, h.y));
	return mix(pus, c, exp(-u * pus_yog));
}
vec3 doy(vec3 c) {                   // ışıklı cam patlamasın: 0,8'in üstü yumuşak doyar, rengi kalır
	float l = max(max(c.r, c.g), c.b);
	float y = l < 0.8 ? l : 0.8 + 1.5 * (1.0 - exp(-(l - 0.8) / 1.5));
	c *= y / max(l, 1e-5);
	return mix(c, vec3(1.0, 0.93, 0.82) * y, 0.45 * smoothstep(0.8, 4.0, l));
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a = texture(renk, UV).rgb * boya;
	float su = yer ? o.b : 0.0;
	vec3 nm = texture(kabart, UV).rgb;
	vec3 n = NORMAL;
	if (yer) {
		vec3 nt = vec3(nm.xy * 2.0 - 1.0, 0.0);
		nt.y = nt.y;
		vec2 hl = halka(dn.xz) * (0.10 + 0.32 * su);
		vec3 nw = normalize(vec3(nt.x * 0.55 + hl.x, 1.0, -nt.y * 0.55 + hl.y));
		n = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		NORMAL = n;
	} else {
		NORMAL_MAP = nm;
	}
	float ao = o.r;
	if (yer) {
		for (int i = 0; i < 12; i++) {
			if (oto[i].z <= 0.0) break;
			vec2 d = abs(dn.xz - oto[i].xy) - oto[i].zw + 0.25;
			float m = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
			ao *= mix(0.12, 1.0, smoothstep(-0.28, 0.42, m));
		}
	}
	if (yer) a = a * 1.4 + 0.007;
	ALBEDO = a;
	ROUGHNESS = clamp(o.g, 0.05, 1.0);
	METALLIC = yer ? 0.0 : o.b;
	SPECULAR = 0.5;
	vec3 e = doy(texture(isik, UV).rgb * isik_guc * mix(vec3(1.0), boya, 0.6));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nw2 = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 r = reflect(-v, nw2);
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(nw2, v), 0.0, 1.0), 5.0);
	if (yer) {
		r.y = abs(r.y) + 0.01;
		float kb = clamp(o.g, 0.03, 0.8);
		e += min(cephe(dn, r, kb), vec3(3.0)) * f * ayna_guc * mix(1.0, 0.45, smoothstep(0.1, 0.6, kb)) * ao;
	} else {
		vec3 F0 = mix(vec3(0.03), a, o.b);
		vec3 F = F0 + (max(vec3(1.0 - o.g), F0) - F0) * pow(1.0 - clamp(dot(nw2, v), 0.0, 1.0), 5.0);
		e += mix(pus, gok, clamp(r.y * 1.5 + 0.3, 0.0, 1.0)) * 1.6 * F * o.r;
	}
	EMISSION = e * (yer ? ao : 1.0);
	AO = ao;
	AO_LIGHT_AFFECT = 0.7;
	float uz = length(VERTEX);
	FOG = vec4(pus, 1.0 - exp(-max(uz - 6.0, 0.0) * pus_yog));
}
"""
static var _sh: Shader


static func _mal(yer_: String, ad: String, yer: bool, boya: Color, ort: Dictionary) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = KOD
	var s := ShaderMaterial.new()
	s.shader = _sh
	for t: String in ["renk", "orm", "kabart", "isik"]:
		s.set_shader_parameter(t, MM.doku(yer_, ad, t))
	s.set_shader_parameter("yer", yer)
	s.set_shader_parameter("boya", boya)
	s.set_shader_parameter("isik_guc", ort.isik)
	s.set_shader_parameter("ayna_guc", float(OS.get_environment("SAYNA")) if OS.has_environment("SAYNA") else 2.4)
	if yer:
		s.set_shader_parameter("karsi", ort.karsi)
		s.set_shader_parameter("yakin", ort.yakin)
		s.set_shader_parameter("oto", ort.oto)
	return s


## sec: x/z = yalnız bu yakınlıktaki modüller; kepenk = tamirhanenin kepengi kapalı; ek_lamba = fazladan lamba başları
static func kur(root: Node3D, sec := {}) -> Node3D:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MM.KOK + "sokak/yerlesim.json"))
	var kok := Node3D.new()
	kok.name = "Sokak"
	root.add_child(kok)
	var oto: Array[Vector4] = []
	for y in j.yer:
		if (y[0] as String).begins_with("araba") and oto.size() < 12:
			oto.append(Vector4(y[1], y[3], 2.15, 0.86))
	while oto.size() < 12:
		oto.append(Vector4.ZERO)
	var ort := {"isik": float(OS.get_environment("SISIK")) if OS.has_environment("SISIK") else 2.2, "karsi": load(MM.KOK + "sokak/yansi_karsi.exr"), "yakin": load(MM.KOK + "sokak/yansi_yakin.exr"), "oto": oto}
	var ag := {}
	var mt := {}
	if sec.get("kepenk", false):
		j.yer.append(["kepenk", 0.0, 0.0, 3.2, 0.0, 1.0, "ffffff"])
	for e: Vector3 in sec.get("ek_lamba", []):
		j.yer.append(["lamba", e.x, 0.0, e.z + 1.1, 0.0, 1.0, "ffffff"])
		j.lamba.append([e.x, e.y, e.z])
	for y in j.yer:
		var ad: String = y[0]
		if absf(y[1]) > sec.get("x", INF) or (y[3] > sec.get("z", INF) and ad != "lamba"):
			continue
		if not ag.has(ad):
			ag[ad] = MM.ag("sokak", ad)
		if ag[ad] == null:
			continue
		var mk := ad + str(y[6])
		if not mt.has(mk):
			mt[mk] = _mal("sokak", ad, ad in ["yol", "kaldirim"], Color(str(y[6])), ort)
		var mi := MeshInstance3D.new()
		mi.name = "S_" + ad
		mi.mesh = ag[ad]
		mi.material_override = mt[mk]
		mi.layers = KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(y[4])) * Basis.from_scale(Vector3(y[5], 1, 1)), Vector3(y[1], y[2], y[3]))
		kok.add_child(mi)
	for p in j.lamba:
		if absf(p[0]) > sec.get("x", INF):
			continue
		var l := OmniLight3D.new()
		l.position = Vector3(p[0], p[1], p[2])
		l.light_color = LAMBA_RENK
		l.light_energy = float(OS.get_environment("SLAMBA")) if OS.has_environment("SLAMBA") else 7.0
		l.omni_range = 17.0
		l.omni_attenuation = 1.3
		l.light_specular = 1.0
		l.light_cull_mask = KATMAN
		l.shadow_enabled = false
		kok.add_child(l)
	kok.set_meta("araba", [ag.get("araba2"), mt.get("araba2f2efe6")])
	return kok


const YAGMUR := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 lamba[5];
varying vec3 dn;
varying float ince;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[3].xyz - m));
	dn = m + b * VERTEX.x + vec3(0.02, 1.0, 0.0) * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(dn, 1.0);
}
void fragment() {
	float g = 0.0;
	for (int i = 0; i < 5; i++) {
		vec3 d = dn - lamba[i];
		g += 1.0 / (1.0 + dot(d, d) * 0.9);
	}
	float k = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = mix(vec3(0.30, 0.34, 0.44), vec3(1.0, 0.72, 0.42), clamp(g * 2.0, 0.0, 1.0));
	ALPHA = k * clamp(0.10 + g * 1.4, 0.0, 0.75);
}
"""


## Garage._build_outside'ın yerine: sokak, yağmur, geçen araba
static func disari(g: Garage) -> void:
	var kok := kur(g)
	yagmur(g, kok, Vector3(0, 7.5, 10.4), Vector3(14, 0.8, 6.9), 1800)
	var hq := haleler(g, kok)
	# Geçen araba (Garage._drive_car sürer; yolun üstü -0,14)
	g._car = Node3D.new()
	g.add_child(g._car)
	var ar: Array = kok.get_meta("araba")
	if ar[0] != null:
		var mi := MeshInstance3D.new()
		mi.mesh = ar[0]
		mi.material_override = ar[1]
		mi.layers = KATMAN
		mi.rotation.y = PI / 2.0
		mi.position.y = -0.135
		g._car.add_child(mi)
	for sz: float in [-0.535, 0.535]:
		var f := MeshInstance3D.new()
		f.mesh = hq
		f.position = Vector3(2.12, 0.52, sz)
		f.scale = Vector3.ONE * 0.32
		g._car.add_child(f)
	var hl := SpotLight3D.new()
	hl.position = Vector3(2.15, 0.55, 0)
	hl.rotation_degrees = Vector3(-4, -90, 0)
	hl.spot_range = 20.0
	hl.spot_angle = 34.0
	hl.light_energy = 9.0
	hl.light_color = Color("fff0d0")
	g._car.add_child(hl)
	g._car.visible = false


static func yagmur(g: Node3D, kok: Node3D, yer: Vector3, kutu: Vector3, adet: int) -> void:
	var ry := CPUParticles3D.new()
	ry.name = "Yagmur"
	ry.position = yer
	ry.amount = adet
	ry.lifetime = 0.8
	ry.preprocess = 1.0
	ry.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ry.emission_box_extents = kutu
	ry.direction = Vector3(0.02, -1, 0)
	ry.spread = 1.5
	ry.gravity = Vector3.ZERO
	ry.initial_velocity_min = 9.0
	ry.initial_velocity_max = 11.0
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.34)
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = YAGMUR
	sm.shader = sh
	var lb: PackedVector3Array = []
	for l in kok.find_children("*", "OmniLight3D", true, false):
		lb.append(g.global_transform * (l as Node3D).position if g.is_inside_tree() else (l as Node3D).position)
	sm.set_shader_parameter("lamba", lb)
	q.material = sm
	ry.mesh = q
	ry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(ry)


static func haleler(g: Node3D, kok: Node3D) -> QuadMesh:
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_texture = GarageStreet._glow_tex()
	hm.albedo_color = Color(1.0, 0.60, 0.28, 0.42)
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hm.disable_fog = true
	var hq := QuadMesh.new()
	hq.size = Vector2(3.4, 3.4)
	hq.material = hm
	for l in kok.find_children("*", "OmniLight3D", true, false):
		var h := MeshInstance3D.new()
		h.mesh = hq
		h.position = (l as Node3D).position
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(h)
	return hq
