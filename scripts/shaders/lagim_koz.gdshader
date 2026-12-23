shader_type spatial;
// F3 lağım: mangalın közü. Küllü kabuk, çatlağından ışıyan ateş; ağır ağır soluklanır.
render_mode unshaded, cull_back;
#include "res://scripts/shaders/isik.gdshaderinc"

varying vec3 v_p;

float hs(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float gu(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { v_p = VERTEX; }

void fragment() {
	float n = gu(v_p * 38.0) * 0.6 + gu(v_p * 95.0) * 0.4;
	float s = 0.5 + 0.5 * sin(TIME * 0.9 + gu(v_p * 9.0) * 9.0);
	float k = smoothstep(0.35, 0.75, n + 0.16 * s) * mix(0.35, 1.0, COLOR.r);
	vec3 c = mix(vec3(0.030, 0.016, 0.012), vec3(0.95, 0.16, 0.022), k);
	c = mix(c, vec3(1.9, 0.62, 0.12), smoothstep(0.70, 1.0, k));
	ALBEDO = cik(c);
}
