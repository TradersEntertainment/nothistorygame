extends RefCounted
## DENEME: Blender'da kodla modellenmiş yatak odası (devir/blender/yatak). Bedroom'un çarpışmaları ve oyun düğümleri aynı
## kalır; ilkel görüntüler gizlenir, pencereden Bölüm 1'in kendi sokağı görünür: Tolga'nın evi tamirhanenin tam karşısında.
const MM := preload("res://scripts/level/mekan_model.gd")
const SM := preload("res://scripts/level/sokak_model.gd")
const ODA_KATMAN := 1 << 18      # odanın pişmiş ışığı: ay lambası yalnız oyuncunun eline vurur
const SOKAK_Y := -4.72           # ikinci kat

const CAM := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 damla(vec2 uv, float t, float ol) {          // akan damla + izi (n.xy, m)
	vec2 g = vec2(6.0, 1.2) * ol;
	vec2 q = uv * g;
	float s = floor(q.x);
	q.y += t * (0.10 + 0.25 * h21(vec2(s, 3.0))) + h21(vec2(s, 1.0)) * 7.0;
	vec2 i = vec2(s, floor(q.y));
	vec2 f = vec2(fract(q.x), fract(q.y)) - 0.5;
	float h = h21(i);
	float x = (h - 0.5) * 0.55 + sin(uv.y * 34.0 + h * 9.0) * 0.06;
	float y = (h21(i + 5.0) - 0.5) * 0.5;
	vec2 d = (f - vec2(x, y)) / g * ol * 6.0;
	float m = smoothstep(0.085, 0.045, length(d * vec2(1.0, 0.75))) * step(0.35, h);
	float iz = smoothstep(0.045, 0.0, abs(f.x - x)) * smoothstep(y - 0.02, y + 0.03, f.y) * smoothstep(0.5, y, f.y) * 0.5 * step(0.35, h);
	return vec3(d * m * 9.0, max(m, iz));
}
vec3 nokta(vec2 uv, float ol) {
	vec2 q = uv * ol;
	vec2 i = floor(q);
	vec2 f = fract(q) - 0.5;
	float h = h21(i);
	vec2 d = f - (vec2(h, h21(i + 2.3)) - 0.5) * 0.6;
	float m = smoothstep(0.20 * h + 0.03, 0.0, length(d)) * step(0.45, h21(i + 7.7));
	return vec3(d * m * 5.0, m);
}
void fragment() {
	vec2 uv = UV * vec2(0.36, 0.83) * 3.0;
	uv.y = 2.5 - uv.y;
	vec3 a = damla(uv, TIME, 1.0) + damla(uv + 3.7, TIME * 1.3, 1.7) + nokta(uv, 16.0) + nokta(uv + 1.3, 31.0) * 0.7;
	vec2 su = SCREEN_UV + a.xy * vec2(-0.020, 0.030);
	float bugu = smoothstep(0.55, 1.0, UV.y) * 0.5 + 0.12;
	vec3 c = textureLod(ekran, su, (1.0 - clamp(a.z, 0.0, 1.0)) * bugu * 4.0).rgb;
	c += vec3(0.020, 0.026, 0.040) * bugu + vec3(0.05, 0.045, 0.04) * clamp(a.z, 0.0, 1.0) * max(0.0, -a.y);
	ALBEDO = c;
}
"""


## Odanın kendi ton ayarı: oyunun genel renk düzeltmesi gece ışığını siyaha eziyor, çerçeveyi patlatıyordu
static func _ortam(b: Bedroom) -> void:
	var l := b.get_parent().find_children("*", "WorldEnvironment", true, false)
	if l.is_empty():
		return
	var we := l[0] as WorldEnvironment
	var eski := we.environment
	var e := eski.duplicate() as Environment
	e.set_meta("kendi_tonu", true)      # Look dokunmaz
	e.adjustment_enabled = false
	e.adjustment_color_correction = null
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = float(OS.get_environment("YPOZ")) if OS.has_environment("YPOZ") else 1.0
	e.tonemap_white = 8.0
	e.ambient_light_color = Color("3a4a6a")
	e.ambient_light_energy = 0.25
	e.fog_enabled = false
	e.glow_intensity = 0.35
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.0
	we.environment = e
	b.tree_exiting.connect(func():
		if is_instance_valid(we):
			we.environment = eski
			Look.refresh(we))


static func terlik() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = MM.ag("yatak", "terlik")
	var m := MM.malzeme("yatak", "terlik")
	preload("res://scripts/npc/kisi_isik.gd").uygula(m, 0.9)
	mi.material_override = m
	n.add_child(mi)
	return n


static func giydir(b: Bedroom) -> void:
	for n in b.find_children("*", "", true, false):
		if n is MeshInstance3D or n is Label3D or n is CPUParticles3D:
			(n as Node3D).visible = false
	_ortam(b)
	var isik := float(OS.get_environment("YISIK")) if OS.has_environment("YISIK") else 3.5
	var dolgu := float(OS.get_environment("YDOLGU")) if OS.has_environment("YDOLGU") else 0.10
	var o := b.global_position
	var sec := {"isik_guc": isik, "dolgu": Vector3(0.042, 0.069, 0.145) * dolgu, "yansi": load(MM.KOK + "yatak/yansima.exr") if ResourceLoader.exists(MM.KOK + "yatak/yansima.exr") else null, "yansi_guc": isik,
		"kutu_a": o + Vector3(-Bedroom.W / 2, 0, -Bedroom.D / 2), "kutu_b": o + Vector3(Bedroom.W / 2, Bedroom.H, Bedroom.D / 2), "kutu_o": o + Vector3(0.2, 1.3, 0.1)}
	for ad: String in ["oda", "mob", "ortu", "esya"]:
		var mi := MeshInstance3D.new()
		mi.name = "Y_" + ad
		mi.mesh = MM.ag("yatak", ad)
		mi.material_override = MM.ic_malzeme("yatak", ad, sec)
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	var ism := MM.ag("yatak", "isikli")
	if ism:
		var mi := MeshInstance3D.new()
		mi.name = "Y_isikli"
		mi.mesh = ism
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	for l in b.find_children("*", "OmniLight3D", true, false):
		if l != b.phone_light:
			(l as OmniLight3D).light_cull_mask = 0xFFFFFFFF ^ ODA_KATMAN
	b.phone_light.omni_range = 1.7
	b.phone_light.omni_attenuation = 1.6
	# Telefon: gövde model, ekran gelen arama
	var t := MeshInstance3D.new()
	t.mesh = MM.ag("yatak", "telefon")
	t.material_override = MM.malzeme("yatak", "telefon")
	b.phone.add_child(t)
	var ek := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.0695, 0.146)
	ek.mesh = q
	ek.rotation_degrees = Vector3(-90, 0, 0)
	ek.position.y = 0.0050
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_texture = load(MM.KOK + "yatak/arama.png")
	ek.material_override = em
	b.phone.add_child(ek)
	# Belgenin yazısı (çevrilen metin) modelin çerçevesinde
	Props.label(b, b.tr("UI_BED_CERT"), Vector3(Bedroom.W / 2 - 0.014, 1.565, 0.35), 30, Color("2a2a2a"), Vector3(0, -90, 0), 0.40)
	# Cam: yağmur damlaları
	var c := MeshInstance3D.new()
	c.mesh = MM.ag("yatak", "camlar")
	var cm := ShaderMaterial.new()
	cm.shader = Shader.new()
	cm.shader.code = CAM
	c.material_override = cm
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(c)
	# Dışarısı: Hikmet'in sokağı (bizim cephe karşı yakada, z 17,5 → -2,0)
	var dis := Node3D.new()
	dis.position = Vector3(0.3, SOKAK_Y, -19.5)
	b.add_child(dis)
	var s := SM.kur(dis, {"x": 26.0, "z": 16.4, "kepenk": true, "ek_lamba": [Vector3(-1.2, 5.07, 15.1)]})
	SM.yagmur(dis, s, Vector3(0, 9.0, 13.0), Vector3(9, 0.8, 4.2), 1100)
