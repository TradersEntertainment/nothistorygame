// F3 lağım: mum ve yağ kandili alevi. Tek dörtgen: dibi mavi, gövdesi sarı-beyaz, ucu turuncu damla + dar parıltı.
// Kök alevin dibi; ölçek x = alevin boyu (m). Toplamalı: karanlıkta parlar, arkasındaki duvarı örtmez.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;

varying float v_b;
varying float v_e;

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float g1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	v_b = length(MODEL_MATRIX[0].xyz);
	v_e = h1(dot(o, vec3(1.7, 3.1, 2.3)));
	float R = max(v_b * 3.4, 0.13);
	vec3 r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 kam = normalize(INV_VIEW_MATRIX[3].xyz - o);
	vec3 u = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, smoothstep(0.35, 0.85, abs(kam.y))));
	vec3 w = o + vec3(0.0, v_b * 0.45, 0.0) + r * VERTEX.x * 2.0 * R + u * VERTEX.y * 2.0 * R + kam * 0.035;      // duvara yakın mumun parıltısı duvarda kesilmez
	UV = VERTEX.xy * 2.0 * R / v_b;      // birim: alev boyu, orta y 0
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}

void fragment() {
	float t = TIME + v_e * 40.0;
	float ti = 0.90 + 0.10 * g1(t * 6.0) + 0.05 * g1(t * 17.0);
	vec2 p = vec2(UV.x, UV.y + 0.45);                     // dip y 0, uç y 1
	p.x += (g1(t * 2.3) - 0.5) * 0.16 * p.y * p.y;
	float y = p.y / ti;
	float en = 0.150 * pow(max(y + 0.05, 0.0), 0.42) * pow(max(1.0 - y, 0.0), 0.62) * 1.75;      // damla: gövde altta geniş, uç sivri
	float k = abs(p.x) / max(en, 0.004);
	float govde = smoothstep(1.0, 0.62, k) * step(-0.05, y) * step(y, 1.0);
	float ic = smoothstep(0.95, 0.15, k) * smoothstep(0.06, 0.30, y) * smoothstep(1.02, 0.62, y);
	vec3 c = mix(vec3(1.0, 0.46, 0.10), vec3(1.0, 0.93, 0.70), ic) * mix(0.35, 1.0, smoothstep(0.02, 0.24, y));
	c = mix(c, vec3(0.16, 0.24, 0.62), smoothstep(0.17, 0.0, y) * 0.75);
	vec3 s = c * govde;
	float d = length(vec2(UV.x, (UV.y - 0.02) * 0.80));
	float kn = length(UV) * v_b / max(v_b * 3.4, 0.13);      // 1: dörtgenin kenarı
	float par = (0.34 * exp(-d * d * 3.2) + 0.13 * exp(-d * 1.55)) * smoothstep(1.0, 0.55, kn);
	s += vec3(1.0, 0.56, 0.22) * par * ti * (1.0 - 0.7 * govde);
	ALBEDO = pow(s, vec3(2.2)) * 1.15;
	ALPHA = 1.0;
}
