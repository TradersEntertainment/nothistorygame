extends Object
## Yağmurun ortak görünüşü: parçacık kutu değil, düştüğü yöne uzanan ince, yarı saydam su çizgisi; yere çarpan damla küçük taç ve halka.
## Bölüm parçacığını kendi kurar, giydir() yalnız görünüşünü verir (sayı, hız ve yön bölümündür).

const DAMLA := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 renk = vec3(0.80, 0.86, 0.95);
uniform float koyu = 0.62;
uniform vec3 sacak = vec3(0.0, -500.0, 0.0);
uniform float boy = 0.62;
uniform float en = 0.0065;      // damla izinin kalınlığı (m)
varying vec3 wp;
varying float sol;
void vertex() {
	vec3 m = MODEL_MATRIX[3].xyz;
	vec3 e = normalize(MODEL_MATRIX[1].xyz);
	vec3 goz = INV_VIEW_MATRIX[3].xyz;
	vec3 bak = goz - m;
	float uz = length(bak);
	vec3 yan = normalize(cross(e, bak) + vec3(1e-5, 0.0, 0.0));
	float h = fract(sin(dot(vec2(float(INSTANCE_ID), 3.7), vec2(12.9898, 78.233))) * 43758.5453);      // her damlanın boyu ve parlaklığı ayrı
	float piksel = uz * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);      // bu uzaklıkta bir piksel kaç metre
	float gen = max(en, piksel * 1.25);                  // uzaktaki damla iki piksel arasında kırpışmasın: genişler, o kadar solar
	sol = pow(en / gen, 0.6) * (0.45 + 0.55 * h) * smoothstep(0.8, 2.6, uz) * smoothstep(22.0, 14.0, uz);
	wp = m + yan * VERTEX.x * gen + e * VERTEX.y * boy * (0.55 + 0.75 * h);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	vec3 q = wp - sacak;
	if (q.y < 2.55 && q.x > -1.1 && q.x < 1.3 && abs(q.z) < 1.72) discard;
	float x = abs(UV.x * 2.0 - 1.0);
	float k = (1.0 - x * x) * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.30, UV.y);      // önü keskin, kuyruğu solar
	ALBEDO = renk;
	ALPHA = clamp(k * koyu * sol, 0.0, 0.75);
}
"""

## Yerdeki sıçrama: tek dörtgen; ilk yarıda yukarı açılan ince taç, altında yere yatık halka. Yaş: INSTANCE_CUSTOM.y (0-1)
const SICRAMA := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 renk = vec3(0.86, 0.90, 0.97);
uniform float koyu = 0.42;
uniform vec3 sacak = vec3(0.0, -500.0, 0.0);
varying vec3 wp;
varying float yas;
varying float sol;
varying float yatik;
void vertex() {
	yas = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	vec3 m = MODEL_MATRIX[3].xyz;
	vec3 goz = INV_VIEW_MATRIX[3].xyz;
	vec3 bak = goz - m;
	float uz = length(bak);
	yatik = mod(float(INSTANCE_ID), 2.0);
	vec3 yan = normalize(cross(vec3(0.0, 1.0, 0.0), bak) + vec3(1e-5, 0.0, 0.0));
	float b = yatik > 0.5 ? 0.05 + 0.13 * yas : 0.045 + 0.05 * yas;
	vec3 ust = yatik > 0.5 ? normalize(cross(yan, vec3(0.0, 1.0, 0.0))) : vec3(0.0, 1.0, 0.0);
	wp = m + yan * VERTEX.x * b * 2.0 + ust * (VERTEX.y + (yatik > 0.5 ? 0.0 : 0.5)) * b * 2.0;
	sol = (1.0 - yas) * smoothstep(0.7, 1.8, uz) * smoothstep(12.0, 6.0, uz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	vec3 q = wp - sacak;
	if (q.y < 2.55 && q.x > -1.1 && q.x < 1.3 && abs(q.z) < 1.72) discard;
	vec2 p = UV * 2.0 - 1.0;
	float k;
	if (yatik > 0.5) {
		float r = length(p);
		k = 0.75 * smoothstep(0.22, 0.0, abs(r - 0.78));
	} else {
		float y = (1.0 - UV.y);
		k = 0.9 * smoothstep(0.17, 0.0, abs(abs(p.x) - 0.15 - 0.6 * y * y)) * smoothstep(0.0, 0.1, y) * smoothstep(0.75, 0.2, y);
		k += 0.35 * smoothstep(0.5, 0.0, length(vec2(p.x, y * 3.0)));
	}
	ALBEDO = renk;
	ALPHA = clamp(k * koyu * sol, 0.0, 0.6);
}
"""

static var _sh := {}


## tur: "damla" (düşen çizgi) ya da "sicrama" (yerdeki taç ve halka). sacak: altına yağmur girmeyen örtünün yeri (yoksa boş bırak)
static func giydir(p: CPUParticles3D, tur: String, renk := Color(0.8, 0.86, 0.95), koyu := -1.0, sacak := Vector3(0, -500, 0)) -> void:
	if not _sh.has(tur):
		var s := Shader.new()
		s.code = DAMLA if tur == "damla" else SICRAMA
		_sh[tur] = s
	var m := ShaderMaterial.new()
	m.shader = _sh[tur]
	m.set_shader_parameter("renk", Vector3(renk.r, renk.g, renk.b))
	m.set_shader_parameter("sacak", sacak)
	if koyu > 0.0:
		m.set_shader_parameter("koyu", koyu)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tur == "damla":
		p.particle_flag_align_y = true      # +Y düşüş yönü: çizgi hıza yatar, rüzgârda eğilir
	else:
		p.direction = Vector3.UP
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 0.0
		p.initial_velocity_max = 0.0
