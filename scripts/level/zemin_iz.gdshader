shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Toprağa basılmış iz: altındaki zemini karartır (kendi rengi yok, gölgede ve gecede de zeminle aynı ışığı alır).
// serit 0: çoklu ağ, INSTANCE_CUSTOM.r tür (0 çarık, 1 nal, 2 kuş ayağı, 3 kedi patisi), g güç. serit 1: tekerlek izi (UV.y metre).
uniform float serit = 0.0;
uniform vec3 zi_isik = vec3(0.4, 0.8, 0.3);
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 zi_wp;
varying vec2 zi_l;
varying flat vec2 zi_c;
void vertex() {
	zi_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 x = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vec3 z = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	zi_l = vec2(dot(zi_isik, x), dot(zi_isik, z));
	zi_c = INSTANCE_CUSTOM.xy;
}
float zi_kap(vec2 p, vec2 a, vec2 b, float r0, float r1) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * t) - mix(r0, r1, t);
}
float zi_sekil(vec2 p, float tur) {
	if (tur < 0.5) {
		float tb = zi_kap(p, vec2(0.004, -0.030), vec2(-0.004, 0.078), 0.026, 0.044);
		return min(tb, zi_kap(p, vec2(0.0, -0.112), vec2(0.0, -0.092), 0.030, 0.033));
	}
	if (tur < 1.5) {
		float h = abs(length(p * vec2(1.06, 0.94)) - 0.056) - 0.013;
		h = max(h, -(p.y + 0.030) + abs(p.x) * -0.35);
		return min(h, zi_kap(p, vec2(0.0, -0.035), vec2(0.0, 0.004), 0.011, 0.004));
	}
	if (tur < 2.5) {
		float k = zi_kap(p, vec2(0.0), vec2(0.0, 0.052), 0.0050, 0.0022);
		k = min(k, zi_kap(p, vec2(0.0), vec2(0.036, 0.034), 0.0046, 0.0020));
		k = min(k, zi_kap(p, vec2(0.0), vec2(-0.036, 0.034), 0.0046, 0.0020));
		return min(k, zi_kap(p, vec2(0.0), vec2(0.004, -0.022), 0.0040, 0.0016));
	}
	float q = zi_kap(p, vec2(-0.006, -0.004), vec2(0.006, -0.004), 0.0095, 0.0095);
	for (int i = 0; i < 4; i++) {
		float a = (float(i) - 1.5) * 0.52;
		q = min(q, length(p - vec2(sin(a), cos(a)) * 0.0215) - 0.0058);
	}
	return q;
}
void fragment() {
	float g1 = texture(doku, zi_wp.xz * 2.6).g - 0.816;
	float g2 = texture(doku, zi_wp.xz * 11.0).g - 0.816;
	vec3 r = vec3(1.0);
	if (serit > 0.5) {
		float x = (UV.x - 0.5) * 0.30;
		float d = abs(x + g1 * 0.05) - 0.042 - g2 * 0.03;
		float ic = 1.0 - smoothstep(-0.010, 0.008, d);
		float ok = smoothstep(0.004, -0.030, x * sign(zi_l.x) * -1.0 - 0.010) ;
		float kop = smoothstep(-0.075, 0.03, texture(doku, vec2(UV.y * 0.09, 0.37)).g - 0.816 + g1 * 0.4);
		float ez = (1.0 - smoothstep(0.03, 0.13, abs(x))) * 0.16;
		float a = COLOR.a * kop;
		r = mix(vec3(1.0), vec3(0.70, 0.66, 0.61) * (1.0 + g2 * 0.8), clamp(ic * mix(0.62, 1.0, ok) + ez, 0.0, 1.0) * a);
	} else {
		vec2 p = (UV - 0.5) * vec2(0.36, -0.36);
		vec2 pb = p + vec2(g1, g2) * (zi_c.x > 1.5 ? 0.006 : 0.030);
		float d = zi_sekil(pb, zi_c.x);
		float yum = zi_c.x > 1.5 ? 0.003 : 0.007;
		float ic = 1.0 - smoothstep(-yum, yum * 0.6, d);
		float d2 = zi_sekil(pb + vec2(zi_l.x, -zi_l.y) * yum * 1.6, zi_c.x);      // ışığın geldiği kenar gölgede
		float gol = ic * smoothstep(-yum, yum, d2);
		float ez = (1.0 - smoothstep(0.0, yum * 4.0, d)) * 0.14;
		r = mix(vec3(1.0), vec3(0.76, 0.72, 0.66) * (1.0 + g2 * 0.8), clamp(ic + ez, 0.0, 1.0) * zi_c.y);
		r *= 1.0 - 0.42 * gol * zi_c.y;
	}
	// çarpma karışımı gece ton eşlemesinden geçince bütün kareyi karartıyordu: siyahın saydamlığı
	ALBEDO = vec3(0.0);
	ALPHA = clamp(1.0 - dot(r, vec3(0.32, 0.45, 0.23)), 0.0, 0.85);
}
