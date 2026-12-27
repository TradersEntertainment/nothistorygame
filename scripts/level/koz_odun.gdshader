shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Ateşteki kütüğün üstüne serilen ikinci kat (Mutfak.yanan_odun): dıştaki ucu kabuklu kalır, ateşe giren ucu kömürleşir, kül
// tutar ve çatlaklarından kor görünür. Kütükler tek siyah kütle gibi okunuyordu.
uniform vec4 boy_ekseni = vec4(0.0, 1.0, 0.0, 0.0);      // ağ uzayından kütüğün boyuna (−0,5 dış uç, 0,5 ateşteki uç)
uniform float kor = 1.0;                                  // 0: sönmüş ocak

varying vec3 v_yer;
varying float v_u;

float h31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float gr(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_u = dot(boy_ekseni.xyz, VERTEX) + boy_ekseni.w + 0.5;
	v_yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g1 = gr(v_yer * 19.0);
	float g2 = gr(v_yer * 46.0 + vec3(5.0));
	float u = v_u + (g1 - 0.5) * 0.3;
	float is = smoothstep(0.3, 0.62, u);
	// Kömür pulları: hücre kenarındaki çatlaklarda kor
	float cat = 1.0 - smoothstep(0.0, 0.16, abs(g1 * 0.6 + g2 * 0.4 - 0.5));
	float sicak = smoothstep(0.52, 0.95, u) * kor;
	float nabiz = 0.72 + 0.28 * sin(TIME * 1.7 + v_yer.x * 9.0 + v_yer.z * 7.0);
	float kul = smoothstep(0.62, 0.95, u) * smoothstep(0.55, 0.75, g2) * mix(0.8, 0.5, kor);
	ALBEDO = mix(vec3(0.02, 0.017, 0.015), vec3(0.42, 0.4, 0.38), kul);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = mix(vec3(0.75, 0.05, 0.004), vec3(1.0, 0.36, 0.05), cat * sicak) * cat * sicak * nabiz * 2.2;
	ALPHA = is * 0.94;
}
