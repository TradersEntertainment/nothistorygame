// ZAMAN BÜROSU - Nihat'ın odası: gün batımının pencereden giren huzmesi (havada asılı toz). Duvardaki pencere izi pişmiş ışıktan gelir
// (docs/_ajan/blender/buro/isik.py 'huzme' grubu); burada yalnız aradaki hava. Işın, kutunun içinde kısa adımlarla yürür; her adım güneşe
// doğru pencereye izdüşürülür, kayıtların gölgesi böyle çıkar. Uzay: Bureau yerel koordinatları (kutu ağı kaydir kadar ötede durur).
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 gunes = vec3(9.8, 3.0, -3.5);
uniform vec3 kaydir = vec3(0.0);
uniform vec3 kutu_a = vec3(-1.6, 0.02, 1.7);
uniform vec3 kutu_b = vec3(3.0, 2.5, 5.98);
uniform vec3 renk : source_color = vec3(1.0, 0.56, 0.42);
uniform float guc = 0.065;
varying vec3 yer;
varying vec3 goz;

void vertex() {
	yer = VERTEX + kaydir;
	goz = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz + kaydir;
}

float bant(float x, float m, float w) {
	return smoothstep(w, w + 0.075, abs(x - m));
}

// p noktası güneşi pencereden görüyor mu (0..1, kenarı yumuşak)
float gorur(vec3 p) {
	vec3 d = gunes - p;
	vec3 q = p + d * ((3.33 - p.x) / d.x);      // cam düzlemi
	vec3 i = p + d * ((3.00 - p.x) / d.x);      // duvarın iç yüzü
	// kenarlar geniş yumuşar: perdede ve duvarda kesik ışık bandı okunmasın (keskin izi pişmiş ışık verir)
	float a = smoothstep(1.74, 1.98, q.z) * smoothstep(4.26, 4.00, q.z) * smoothstep(1.00, 1.22, q.y) * smoothstep(2.44, 2.02, q.y);
	a *= smoothstep(1.70, 1.90, i.z) * smoothstep(4.20, 3.96, i.z);
	a *= bant(q.z, 3.0, 0.020) * mix(1.0, bant(q.y, 2.05, 0.004), 0.6);
	return a;
}

float toz(vec3 p, float t) {
	vec3 s = p * vec3(1.7, 2.3, 1.7) + vec3(0.05, -0.02, 0.03) * t;
	return 0.75 + 0.25 * sin(s.x * 2.1 + sin(s.y * 1.7 + s.z * 1.3) * 1.6) * sin(s.z * 1.9 + s.y);
}

void fragment() {
	vec3 y = normalize(yer - goz);
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).r) * 2.0 - 1.0, 1.0);
	float son = length(v.xyz / v.w);
	vec3 u = (kutu_a - goz) / y;
	vec3 w = (kutu_b - goz) / y;
	vec3 mn = min(u, w);
	vec3 mx = max(u, w);
	float t0 = max(max(max(mn.x, mn.y), mn.z), 0.0);
	float t1 = min(min(min(mx.x, mx.y), mx.z), son);
	float top = 0.0;
	if (t1 > t0) {
		const int N = 28;
		float adim = (t1 - t0) / float(N);
		float sars = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < N; i++) {
			vec3 p = goz + y * (t0 + (float(i) + sars) * adim);
			float g = gorur(p);
			if (g > 0.0) { top += g * toz(p, TIME) * mix(0.55, 1.0, smoothstep(-1.5, 3.0, p.x)); }
		}
		top *= adim;
	}
	// ışığa doğru bakınca toz daha çok parlar
	float c = dot(y, normalize(gunes - goz));
	top *= 0.75 + 0.75 * pow(max(c, 0.0), 3.0);
	// arkası pencere duvarıysa toz manzarayı örtmesin; huzme odanın karanlığı önünde okunur
	top *= mix(1.0, 0.30, smoothstep(2.55, 2.95, (goz + y * son).x));
	ALBEDO = renk * guc * top;
}
