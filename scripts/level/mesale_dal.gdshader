shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Ordugâhta sırığa bağlı küçük meşaleler (çoklu ağ): damarlı yontma sırık, zifte batmış bezli baş. Alev tepede: sırığın üstünü sıcak ışık
// yalar, aşağı indikçe söner (ışıksız düz silindir gece kapkara siluetti). COLOR.r 1: baş. UV metre (u çevre, v boy; boy ölçekle uzar).
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying float md_alt;
varying float md_v;
varying float md_t;
void vertex() {
	float s = length((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	md_v = VERTEX.y * s;
	md_alt = (1.0 - VERTEX.y) * s;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	md_t = fract(o.x * 0.731 + o.z * 0.417);
}
void fragment() {
	vec2 u = vec2(UV.x, md_v);
	float dal = (texture(doku, vec2(u.x * 0.7 + md_t, u.y * 0.35)).g - 0.816) * 0.20;
	float n1 = texture(doku, vec2((u.x + dal) * 5.0 + md_t * 7.0, u.y * 0.35 + md_t)).g - 0.816;
	float n2 = texture(doku, vec2((u.x + dal) * 21.0, u.y * 1.1 + md_t * 3.0)).g - 0.816;
	vec3 r = mix(vec3(0.085, 0.052, 0.030), vec3(0.300, 0.200, 0.118), clamp(0.45 + n1 * 2.6 + n2 * 2.2, 0.0, 1.0));
	float cat = 1.0 - smoothstep(0.0, 0.030, abs(n1 - 0.02));
	r *= 1.0 - 0.55 * cat;
	r = mix(r, vec3(0.100, 0.078, 0.055), smoothstep(0.30, 0.0, md_v) * 0.7);      // dipte çamur
	float sic = 1.9 * exp(-md_alt * 2.3) + 0.55 * exp(-md_alt * 0.55) + 0.10;
	float pur = 0.85;
	vec3 e = r * vec3(1.0, 0.56, 0.25) * sic;
	if (COLOR.r > 0.5) {
		float bez = 0.5 + 0.5 * sin((UV.y + UV.x * 0.22) * 260.0);
		r = mix(vec3(0.016, 0.012, 0.010), vec3(0.085, 0.056, 0.036), bez * 0.7 + n2);
		float kor = smoothstep(0.10, 0.17, UV.y + n1 * 0.10);
		e = r * vec3(1.0, 0.56, 0.25) * 1.6 + vec3(1.0, 0.26, 0.05) * kor * smoothstep(0.02, 0.14, n2 + 0.05) * 1.4;
		pur = 0.7;
	}
	ALBEDO = r;
	EMISSION = e;
	ROUGHNESS = pur;
	SPECULAR = 0.3;
}
