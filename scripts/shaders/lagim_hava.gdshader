shader_type spatial;
// F3 lağım havası: ışık hüzmesi (kip 0, eksen çevresinde kameraya dönen levha) ve içinde yüzen toz (kip 1, MultiMesh)
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform int kip = 0;
uniform vec3 a = vec3(0.0, 5.0, 0.0);      // eksenin başı ve sonu (ebeveyn uzayı)
uniform vec3 b = vec3(0.0, 0.0, 0.0);
uniform vec2 en = vec2(0.5, 0.8);          // yarım genişlik: başta, sonda
uniform vec3 renk : source_color = vec3(0.8, 0.9, 1.0);
uniform float guc = 0.1;
varying float v_g;

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float gr(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i.x + i.y * 57.0), h1(i.x + 1.0 + i.y * 57.0), f.x), mix(h1(i.x + (i.y + 1.0) * 57.0), h1(i.x + 1.0 + (i.y + 1.0) * 57.0), f.x), f.y);
}

void vertex() {
	vec3 k = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 e = normalize(b - a);
	if (kip == 0) {
		vec3 p = mix(a, b, UV.y), s = normalize(cross(e, k - p));
		VERTEX = p + s * (UV.x * 2.0 - 1.0) * mix(en.x, en.y, UV.y);
		vec3 bk = normalize(k - p);
		v_g = 1.0 - abs(dot(bk, e)) * 0.7;
	} else {
		float n = float(INSTANCE_ID), t = TIME * (0.010 + 0.022 * h1(n + 3.0)) + h1(n);
		float v = fract(t), r = sqrt(h1(n + 9.0)) * mix(en.x, en.y, v), w = h1(n + 5.0) * 6.283 + TIME * 0.10 * (h1(n + 7.0) - 0.5);
		vec3 s = normalize(cross(e, vec3(0.31, 0.2, 0.9))), u = cross(e, s);
		vec3 p = mix(a, b, v) + (s * cos(w) + u * sin(w)) * r;
		float bo = 0.0022 + 0.0050 * h1(n + 11.0) * h1(n + 13.0);
		vec3 bk = normalize(k - p), sa = normalize(cross(vec3(0.0, 1.0, 0.0), bk)), yu = cross(bk, sa);
		VERTEX = p + (sa * (UV.x * 2.0 - 1.0) + yu * (UV.y * 2.0 - 1.0)) * bo;
		v_g = smoothstep(0.0, 0.1, v) * smoothstep(1.0, 0.85, v) * (0.35 + 0.65 * h1(n + 17.0)) * (0.7 + 0.3 * sin(TIME * (0.7 + h1(n)) + n)) * (1.0 - 0.8 * r * r / (en.y * en.y));
	}
}

void fragment() {
	if (kip == 0) {
		float u = abs(UV.x * 2.0 - 1.0), k = exp(-u * u * 4.2) - 0.015;
		float g = 0.62 + 0.55 * gr(vec2(UV.x * 7.0 + TIME * 0.03, UV.y * 2.2 - TIME * 0.05)) * gr(vec2(UV.x * 19.0 - TIME * 0.02, UV.y * 1.1));
		ALBEDO = renk * max(k, 0.0) * g * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.55, UV.y) * guc * v_g;
	} else {
		float d = length(UV * 2.0 - 1.0);
		ALBEDO = renk * smoothstep(1.0, 0.2, d) * guc * v_g;
	}
}
