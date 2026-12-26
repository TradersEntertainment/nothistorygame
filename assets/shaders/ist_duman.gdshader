// İstanbul v2: baca/fırın/demirci dumanı (MultiMesh dörtgenleri, kameraya döner). Her sütun dört kabarcık (evre aralıklı).
// Sise girer (fog_disabled iken fırtınada bacalar sise gömülüyor, dumanı gökte asılı beyaz üç yapraklı benek kalıyordu); kabarcık gidiş yönüne uzar, dördü tek sütun olur.
// Örnek dönüşümü: baca ağzı; ölçek = kabarcık boyu. Özel veri: x = evre, y = yükselme boyu (m), z = süre (sn), w = tür (0 ocak, 1 fırın, 2 demirci).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform vec3 ruzgar = vec3(1.7, 0.0, -0.9);
uniform float gece = 0.0;

varying float v_t;
varying float v_tur;
varying float v_ph;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float t = fract(TIME / cd.z + cd.x);
	v_t = t;
	v_tur = cd.w;
	v_ph = cd.x * 13.0;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	o += vec3(0.0, t * cd.y, 0.0) + ruzgar * (t * t * cd.y * 0.45 + t * 0.6);
	o.x += sin(t * 6.0 + cd.x * 20.0) * 0.4 * t;
	float size = sc.x * (0.5 + 1.7 * t);
	vec3 yol = normalize(vec3(0.0, cd.y, 0.0) + ruzgar * (t * cd.y * 0.9 + 0.6));
	vec3 yan = normalize(cross(yol, INV_VIEW_MATRIX[3].xyz - o) + vec3(1e-5, 0.0, 0.0));
	vec3 w = o + yan * VERTEX.x * size + yol * VERTEX.y * (size + cd.y * 0.55 * smoothstep(0.0, 0.35, t));
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}

float gurultu(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9898, 78.233)), dot(i + vec2(1.0, 0.0), vec2(12.9898, 78.233)), dot(i + vec2(0.0, 1.0), vec2(12.9898, 78.233)), dot(i + vec2(1.0, 1.0), vec2(12.9898, 78.233)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float g = gurultu(q * 1.7 + v_ph + v_t * 1.5) * 0.65 + gurultu(q * 4.1 - v_ph) * 0.35;
	float u = length(q);
	float a = (1.0 - smoothstep(0.05, 0.95, u + (g - 0.5) * 0.8)) * (1.0 - smoothstep(0.7, 1.0, u));
	a *= smoothstep(0.0, 0.1, v_t) * (1.0 - v_t);
	vec3 c = vec3(0.78, 0.77, 0.74);
	float k = 0.58;
	if (v_tur > 1.5) { c = vec3(0.2, 0.19, 0.19); k = 0.7; }
	else if (v_tur > 0.5) { c = vec3(0.95, 0.94, 0.92); k = 0.62; }
	c *= mix(1.0, 0.32, gece) * (0.82 + 0.36 * g);
	ALBEDO = c;
	ALPHA = a * k;
}
