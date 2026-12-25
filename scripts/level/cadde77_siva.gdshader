shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 1977 sıvası: hafif renk dalgası, ince kum dokusu, yağmurun indirdiği dikey isler, yere yakın kir kuşağı. ic = 1: oda içi (is ve kir yok).
uniform vec3 renk : source_color = vec3(0.8);
uniform float ic = 0.0;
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
		// yağmur isi: geniş, seyrek, dalgalı akıntı (sık dikey çizgiler duvarı ahşap kaplama gibi gösteriyordu)
		float sal = (texture(doku, p * 0.11).g - 0.68) * 0.9;
		float is = texture(doku, vec2(p.x * 0.17 + sal * 0.12, p.y * 0.022 + 0.3)).g - 0.70;
		float yer_ = smoothstep(-0.06, 0.10, texture(doku, p * vec2(0.061, 0.047) + 0.37).g - 0.68);
		r *= 1.0 - clamp(is * 1.7, 0.0, 0.24) * yer_ * smoothstep(1.0, 4.0, p.y);
		float kir = smoothstep(1.5 + l * 3.0, 0.1, p.y);
		r = mix(r, r * vec3(0.72, 0.66, 0.58), kir * 0.75);
	}
	ALBEDO = r;
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
}
