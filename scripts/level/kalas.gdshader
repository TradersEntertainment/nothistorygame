// Kalas (Mutfak.kalaslar): birim kutudan ölçeklenen, kenarı pahlı, damarlı ve budaklı ağaç. Pah genişliği metre cinsinden
// sabittir (ölçek ne olursa olsun); damar uzun eksen (yerel x) boyunca akar, uçlarda yıl halkası görünür.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float pah = 0.014;
varying vec3 v_p;
varying vec3 v_n;
varying float v_t;
varying float v_kenar;

float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 yuz = vec3(UV2.x < 0.5 ? 0.0 : 1.0, abs(UV2.x - 1.0) < 0.5 ? 0.0 : 1.0, UV2.x > 1.5 ? 0.0 : 1.0);
	VERTEX -= sign(VERTEX) * yuz * min(vec3(pah) / sc, vec3(0.2));
	v_p = VERTEX * sc;
	v_n = NORMAL;
	v_kenar = UV2.y;
	v_t = fract(dot(MODEL_MATRIX[3].xyz, vec3(3.17, 5.71, 7.33)));
	NORMAL = normalize(NORMAL / sc * min(sc.x, min(sc.y, sc.z)));
}

void fragment() {
	float en = abs(v_n.y) > abs(v_n.z) ? v_p.z : v_p.y;
	float o = v_t * 37.0;
	float uz = fwidth(en) * 26.0;
	float yakin = 1.0 - smoothstep(0.35, 1.4, uz);
	vec2 q = vec2(v_p.x * 1.1 + o, en * 9.0 + o * 3.0);
	float egri = n2(vec2(v_p.x * 0.9 + o, en * 2.6)) * 1.6;
	float iri = n2(vec2(q.x * 0.8, q.y * 0.9 + egri * 2.2));
	float damar = n2(vec2(v_p.x * 2.2 + o, en * 46.0 + egri * 14.0));
	float ince = n2(vec2(v_p.x * 7.0 + o, en * 150.0));
	// Budak: seyrek koyu göz, damar çevresinden dolanır
	vec2 bh = vec2(floor(v_p.x * 1.4 + o), 0.0);
	vec2 bm = vec2((bh.x + 0.5 + (h2(bh) - 0.5) * 0.6 - o) / 1.4, (h2(bh + 9.1) - 0.5) * 0.16);
	float bd = length((vec2(v_p.x, en) - bm) * vec2(1.0, 1.9));
	float budak = h2(bh + 3.3) > 0.55 ? smoothstep(0.034, 0.012, bd) : 0.0;
	float k = 0.74 + 0.34 * iri + (damar - 0.5) * 0.42 * yakin + (ince - 0.5) * 0.2 * yakin;
	k *= 1.0 - 0.6 * budak;
	float catlak = smoothstep(0.955, 0.985, n2(vec2(v_p.x * 1.3 + o * 2.0, en * 60.0 + egri * 14.0))) * yakin;
	k *= 1.0 - 0.6 * catlak;
	if (abs(v_n.x) > 0.8) {      // uç: yıl halkaları
		float r = length(v_p.yz + vec2(0.03, 0.05 + 0.1 * v_t));
		k = 0.72 + 0.22 * sin(r * 260.0 + n2(v_p.yz * 40.0) * 4.0) * yakin - 0.12;
	}
	vec3 c = COLOR.rgb * k;
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.04, 1.0, 0.95), 0.18 * n2(vec2(v_p.x * 0.7 + o, en * 1.5)));      // güneşte ağarma
	c *= mix(1.0, 1.32, v_kenar * 0.7);                       // pahın aşınmış açık kenarı
	ALBEDO = c;
	ROUGHNESS = 0.82 + 0.1 * damar;
	SPECULAR = 0.25;
}
