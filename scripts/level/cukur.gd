extends MeshInstance3D
## ÇUKUR: düz zeminde açılmış gibi duran kuyu, kiler, bodrum ağzı ya da mezar. Zemin delinmez: yere serilen tek levhanın boyası bakış
## yönüne göre içeride duvarı, dibi ve merdiveni bulur, derinlik her açıdan doğru görünür (kapağın altı düz kara bir levhaydı).
## Kurulum: Cukur.kur(ust, Vector2(en, boy), derinlik, {"y": 0.018})   (levhanın ortası ust'ün başında, en x'te, boy z'de)
## Ayarlar: y (levhanın yerden yüksekliği), renk (duvar), dip, merdiven (renk; verilmezse yok, -x duvarına dayanır), tugla (sıra yüksekliği, m),
##   isik (ağızdaki parlaklık), sonme (ışığın inişte azalışı, 1/m)

const KOD := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 yari;
uniform vec3 renk : source_color;
uniform vec3 dip : source_color;
uniform vec3 agac : source_color;
uniform float merdiven;
uniform float tugla;
uniform float isik;
uniform float sonme;
varying vec3 yl;
varying vec3 kam;
float gurultu(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	yl = VERTEX;
	kam = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}
void fragment() {
	vec3 d = normalize(yl - kam);
	d += vec3(1e-5) * (1.0 - step(1e-5, abs(d)));
	float tx = (sign(d.x) * yari.x - yl.x) / d.x;
	float tz = (sign(d.z) * yari.z - yl.z) / d.z;
	float ty = (-yari.y - yl.y) / min(d.y, -1e-4);
	float t = min(min(tx, tz), ty);
	vec3 p = yl + d * t;
	vec3 c;
	if (t == ty) {
		c = dip * (0.85 + 0.3 * gurultu(p.xz * 9.0));
		float kenar = min(yari.x - abs(p.x), yari.z - abs(p.z));
		c *= smoothstep(-0.05, 0.25, kenar);
	} else {
		vec2 u = vec2(t == tx ? p.z : p.x, p.y) / vec2(tugla * 2.6, tugla);
		u.x += 0.5 * mod(floor(u.y), 2.0);
		vec2 f = fract(u);
		float derz = smoothstep(0.0, 0.05, f.x) * smoothstep(1.0, 0.95, f.x) * smoothstep(0.0, 0.12, f.y) * smoothstep(1.0, 0.88, f.y);
		c = renk * (0.72 + 0.5 * gurultu(u)) * mix(0.45, 1.0, derz);
		c *= t == tx ? 1.0 : 0.78;
	}
	float m = (-yari.x + 0.10 - yl.x) / d.x;
	if (merdiven > 0.5 && m > 0.0 && m < t) {
		vec3 q = yl + d * m;
		float ray = step(abs(abs(q.z) - 0.19), 0.022);
		float bas = step(abs(fract(-q.y / 0.27 + 0.35) - 0.5), 0.065) * step(abs(q.z), 0.19);
		if (max(ray, bas) > 0.5) {
			c = agac * (ray > 0.5 ? 0.8 : 1.15);
			p = q;
		}
	}
	ALBEDO = c * isik * exp(p.y * sonme);
}"""


static func kur(ust: Node3D, olcu: Vector2, derinlik: float, ayar := {}) -> MeshInstance3D:
	var c := new()
	var q := PlaneMesh.new()
	q.size = olcu
	c.mesh = q
	var sh := Shader.new()
	sh.code = KOD
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("yari", Vector3(olcu.x * 0.5, derinlik, olcu.y * 0.5))
	m.set_shader_parameter("renk", ayar.get("renk", Color("8a6a4c")))
	m.set_shader_parameter("dip", ayar.get("dip", Color("6a5f54")))
	m.set_shader_parameter("agac", ayar.get("merdiven", Color("9a7448")))
	m.set_shader_parameter("merdiven", 1.0 if ayar.has("merdiven") else 0.0)
	m.set_shader_parameter("tugla", ayar.get("tugla", 0.085))
	m.set_shader_parameter("isik", ayar.get("isik", 0.55))
	m.set_shader_parameter("sonme", ayar.get("sonme", 1.3))
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(c)
	c.position.y = ayar.get("y", 0.018)
	return c
