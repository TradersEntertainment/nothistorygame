extends RefCounted
## Kurşun kubbe örtüsü: Ayasofya'nın kurşun çatısının (ayasofya.gd kursun_mat) kubbeye uyan hâli. Dikişler kasnaktan
## tepeye iner, yukarıda seyrekleşir; levhalar şaşırtmalı biner, tonları ayrılır, yağmur izi dikey akar. preload ile:
##   KUBBE.giydir(ağ, yarıçap)

static var _m := {}

const KOD := """
shader_type spatial;
uniform float dilim = 64.0;
varying vec3 lp;
varying float buyu;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
void vertex() { lp = VERTEX; buyu = length(MODEL_MATRIX[0].xyz); }
void fragment() {
	float r = length(lp) * buyu;
	vec3 d = normalize(lp);
	float el = asin(clamp(d.y, -1.0, 1.0));
	float az = atan(d.x, d.z) / TAU + 0.5;
	float kat = el < 0.62 ? 1.0 : (el < 1.12 ? 0.5 : 0.25);
	float N = dilim * kat;
	float g = az * N;
	float k = floor(g) + kat * 100.0;
	float en = TAU * cos(el) * r / N;
	float kx = (0.5 - abs(fract(g) - 0.5)) * en;
	float px = length(fwidth(lp.xy) + fwidth(lp.zz)) * buyu;
	float rulo = (1.0 - smoothstep(0.02, 0.05 + px * 0.8, kx)) * clamp(1.25 - px * 2.2, 0.25, 1.0);
	float s = el * r;
	float gz = (s + h(vec2(k, 3.0)) * 1.7) / 1.7;
	float fz = fract(gz) * 1.7;
	float bin = (1.0 - smoothstep(0.0, 0.035 + px, fz)) * clamp(1.2 - px * 3.0, 0.0, 1.0);
	float ton = h(vec2(k, floor(gz)));
	vec2 p = vec2(az * dilim * 0.62, s);
	float bulut = n2(p * 0.45) * 0.55 + n2(p * 1.9) * 0.45;
	float iz = n2(vec2(az * dilim * 5.0, s * 0.45));
	vec3 c = mix(vec3(0.185, 0.203, 0.225), vec3(0.300, 0.318, 0.336), ton * 0.55 + bulut * 0.5);
	c = mix(c, vec3(0.38, 0.39, 0.39), smoothstep(0.58, 0.9, iz) * 0.38);
	c = mix(c, vec3(0.17, 0.15, 0.12), smoothstep(0.6, 0.85, n2(p * 0.35 + 9.0)) * 0.35);
	c *= 1.0 - 0.42 * smoothstep(0.12 + px, 0.04, kx) * (1.0 - rulo) * clamp(1.2 - px * 2.5, 0.0, 1.0) - 0.4 * bin;
	c *= 1.0 + 0.30 * rulo;
	ALBEDO = c;
	ROUGHNESS = 0.62 + 0.2 * bulut;
	SPECULAR = 0.35;
}
"""


static func mat(r: float) -> ShaderMaterial:
	var n := clampi(int(round(TAU * r / 0.72 / 4.0)) * 4, 16, 128)
	if not _m.has(n):
		var sh: Shader = (_m.values()[0] as ShaderMaterial).shader if not _m.is_empty() else null
		if sh == null:
			sh = Shader.new()
			sh.code = KOD
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("dilim", float(n))
		_m[n] = m
	return _m[n]


static func giydir(mi: MeshInstance3D, r: float) -> void:
	mi.material_override = mat(r)
