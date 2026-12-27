shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 1977 sıvası: hafif renk dalgası, ince kum dokusu, yağmurun indirdiği dikey isler, yere yakın kir kuşağı. ic = 1: oda içi (is ve kir yok).
uniform vec3 renk : source_color = vec3(0.8);
uniform float ic = 0.0;
uniform int amp_say = 0;      // gece avlusu: duvara yakın ampuller (dünya), ışık havuzu bırakır, araları koyu kalır
uniform vec3 amp[24];
uniform vec3 amp_renk : source_color = vec3(1.0, 0.74, 0.44);
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 a = abs(wn);
	vec2 p = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	float l = texture(doku, p * 0.045).g - 0.68;
	float k = texture(doku, p * vec2(0.9, 0.9)).g - 0.68;
	float inc = texture(doku, p * 5.0).g - 0.68;
	vec3 r = renk * (1.0 + l * 0.42 + k * 0.16 + inc * 0.12);
	if (ic < 0.5 && a.y < 0.6) {
		// yağmur isi: ince, kısa, seyrek izler; her birinin boyu ve başı ayrı (geniş akıntı duvarı boya dökülmüş gibi gösteriyordu)
		float iz = 0.0;
		for (int q = 0; q < 2; q++) {
			float bo = q == 0 ? 0.31 : 0.13;
			float kx = p.x / bo + float(q) * 5.3 + (texture(doku, vec2(p.x * 0.05, p.y * 0.21)).g - 0.816) * 0.5;
			float ky = p.y / 2.9 + fract(sin(floor(kx) * 12.99) * 437.5);
			float h = fract(sin(floor(kx) * 78.23 + floor(ky) * 37.7) * 4375.5);
			float en = abs(fract(kx) - 0.5) / mix(0.10, 0.34, fract(h * 7.0));
			float boy = fract(ky);
			iz += step(0.66, h) * exp(-en * en * 2.4) * smoothstep(1.0, 0.96, boy) * smoothstep(1.0 - mix(0.25, 0.85, fract(h * 13.0)), 1.0, boy) * (q == 0 ? 0.13 : 0.10);
		}
		r *= 1.0 - iz * smoothstep(-0.10, 0.06, texture(doku, p * vec2(0.13, 0.4)).g - 0.816) * smoothstep(0.8, 2.6, p.y);
		// eskiden kalan yama ve kılcal çatlak
		float ym = smoothstep(0.070, 0.085, texture(doku, p * 0.083 + 0.51).g - 0.816);
		r = mix(r, r * vec3(1.07, 1.06, 1.04), ym);
		float ct = abs(texture(doku, p * 0.21 + 0.15).g - 0.826);
		r *= 1.0 - 0.26 * (1.0 - smoothstep(0.0, 0.0035, ct)) * smoothstep(0.02, 0.07, texture(doku, p * 0.07 + 0.8).g - 0.816) * clamp(1.4 - length(fwidth(p)) * 90.0, 0.0, 1.0);
		float kir = smoothstep(1.5 + l * 3.0, 0.1, p.y);
		r = mix(r, r * vec3(0.72, 0.66, 0.58), kir * 0.75);
	}
	if (amp_say > 0 && a.y < 0.6) {
		vec3 sn = normalize(wn);
		float hv = 0.0;
		for (int q = 0; q < amp_say; q++) {
			vec3 v = amp[q] - wp;
			float h = dot(v, sn);
			if (h > 0.0) {
				h = max(h, 0.50);
				hv += h / pow(max(dot(v, v), 0.0) + 0.16, 1.5);
			}
		}
		hv = hv * 0.20;
		hv = hv / (1.0 + hv * 0.55);
		r *= mix(0.62, 0.30, smoothstep(2.4, 8.5, wp.y));
		EMISSION = r * 2.1 * amp_renk * hv;
	}
	ALBEDO = r;
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
}
