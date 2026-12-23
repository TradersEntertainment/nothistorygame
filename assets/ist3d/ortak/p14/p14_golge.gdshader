// Kaynak: mstrbought wip/ist3d-p14 + tools/ist3d/ortak_al.py (elle değiştirilmez)
// P14 temas gölgesi: eşyanın dibinde ve duvar boyunda zemine binen yumuşak koyuluk (GLB malzemesi p14_s). Çarpma katmanı: yalnız koyulaştırır, dokuyu örtmez, doku okumaz.
// COLOR.r koyuluk (0..1). Güneş gölgesi (normal_bias 3,0) temas çizgisini boş bırakıyor, eşya zeminde yüzüyordu.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
uniform float poz = 1.0;      // KARAR_2 madde 6 (P10 golge3d ile aynı): kat = 4 parıltı açıkken, 1 kapalıyken
uniform float kat = 4.0;
varying float koyu;
varying vec3 w_;
vec3 dog(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 cik(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), c)); }
float hash1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vgur(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_ = w;
	float mes = distance(CAMERA_POSITION_WORLD, w);
	koyu = COLOR.r * (1.0 - smoothstep(110.0, 200.0, mes));
	// zemin ağı birkaç santim oynar: yalnız derinlik kameraya yaklaşır, ekrandaki yer değişmez
	vec4 kp = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	vec4 kq = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w + normalize(CAMERA_POSITION_WORLD - w) * (0.012 + mes * 0.004), 1.0);
	kp.z = kq.z / kq.w * kp.w;
	POSITION = kp;
}
void fragment() {
	float a = koyu * koyu * (3.0 - 2.0 * koyu);
	a = clamp(a * (1.0 + 0.30 * (vgur(w_.xz * 9.0) - 0.5) + 0.22 * (vgur(w_.xz * 31.0) - 0.5)), 0.0, 1.0);
	vec3 tn = mix(vec3(1.0), vec3(0.36, 0.345, 0.35), a);
	ALBEDO = cik(dog(tn * kat) / poz);
}
