shader_type spatial;
// Çadırın içi (yol_oda.gd kurar). Işığın tamamı burada hesaplanır: bezden süzülen güneş ve gök, kapı aralığından giren huzme (havada
// da görünür), gece dıştaki ateşin bezde titreyen rengi. Zaman `t` betikten gelir: kurulumun ortasındaki nabızda TIME ilerlemez.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform int tur = 0;      // 0 eşya, 1 çadırın kabuğu, 2 kapı kanadı, 3 direk, 4 yer, 5 yorgan, 6 dışarıdaki çadır
uniform sampler2D doku : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gurultu : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray yerler : source_color, repeat_enable, filter_linear_mipmap_anisotropic;      // zemin_el: 1 kuru ot, 2 toprak
uniform vec3 ton = vec3(1.0);
uniform vec3 g_yon = vec3(0.4, 0.8, -0.4);      // güneş ya da ay (odanın takımında)
uniform vec3 g_renk = vec3(2.8, 2.6, 2.2);
uniform vec3 gok = vec3(0.5, 0.62, 0.85);
uniform vec3 ates = vec3(0.0);
uniform vec3 ates_yer = vec3(-1.15, 0.62, -0.85);
uniform float poz = 1.0;
uniform float t = 0.0;
uniform float kap = 0.0;      // kapının kanadı: 0 toplanmış, 1 inmiş
uniform float golge = 0.0;      // dışarıdan geçen nöbetçinin gölgesi
uniform float golge_a = 0.0;      // bezdeki yeri (radyan, kapıdan sola)
uniform float centik = 0.0;      // çentik sayısı; kesri atılmakta olan
uniform vec2 direk_yon = vec2(-0.4, 0.9);      // çentiklerin baktığı yön (x, z)

const float BOY = 1.61;      // kapının yüksekliği
const float DIP_Z = -1.71;
const float YAT = 0.205;
const float YARI = 0.425;
const float DR = 0.056;

varying vec3 wp;
varying vec3 wn;

float ss(float a, float b, float x) { float k = clamp((x - a) / (b - a), 0.0, 1.0); return k * k * (3.0 - 2.0 * k); }
vec4 gn(vec2 q) { return textureLod(gurultu, q, 0.0); }

float en_(float v) { return pow(max(1.0 - v * v * v * v, 0.0), 0.8); }
float orta(float v) { return 0.063 * (1.0 - v); }
// Kanadın ulaştığı yer (0 sol kenar, 1 sağ kenar): inerken alt ucu geriden gelir, inince rüzgârla kıpırdar
float ulasma(float v) {
	float k = clamp(kap * 1.35 - (1.0 - v) * 0.35, 0.0, 1.0);
	k = k * k * (3.0 - 2.0 * k);
	return mix(0.13, 0.975, k) - k * (1.0 - v) * (0.045 + 0.030 * sin(t * 0.9) + 0.012 * sin(t * 2.3 + 1.0));
}

float direk_golge(vec3 p, vec3 d) {
	vec2 h = normalize(d.xz + vec2(1e-5));
	float ileri = dot(-p.xz, h);
	if (ileri < 0.07) return 1.0;
	float uz = abs(p.x * h.y - p.z * h.x);
	return ss(DR - 0.012, DR + 0.012 + 0.02 * ileri, uz);
}

// Kapı aralığından giren güneş: noktadan güneşe giden ışın kapının açık yerinden mi çıkıyor
float huzme(vec3 p, float yum) {
	vec3 d = g_yon;
	float payda = d.z - YAT * d.y;
	if (payda > -0.02) return 0.0;
	float s = -(p.z - DIP_Z - YAT * p.y) / payda;
	if (s < 0.0) return 0.0;
	vec3 q = p + d * s;
	float v = q.y / BOY;
	if (v > 1.0 || v < -0.02) return 0.0;
	float y = yum * (0.006 + 0.010 * s) / YARI;
	float u = (q.x - orta(v)) / (2.0 * YARI * max(en_(v), 0.02)) + 0.5;
	return ss(ulasma(v) - y, ulasma(v) + y, u) * (1.0 - ss(1.0 - y, 1.0 + y, u)) * ss(1.0, 0.985, v);
}

float kaps(vec2 q, vec2 a, vec2 b, float r1, float r2) {
	vec2 pa = q - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(r1, r2, h);
}
float ell(vec2 q, vec2 c, vec2 r) { return (length((q - c) / r) - 1.0) * min(r.x, r.y); }
float smn(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}
// Omzunda mızrakla yürüyen nöbetçi (gölge oyunu): başın tepesi (0,0), boy 1
float nobetci(vec2 q) {
	float ad = sin(t * 4.4);
	float d = ell(q, vec2(0.0, 0.10), vec2(0.040, 0.055));
	d = smn(d, smn(ell(q, vec2(0.0, 0.052), vec2(0.074, 0.038)), ell(q, vec2(0.0, 0.018), vec2(0.043, 0.030)), 0.03), 0.012);
	d = smn(d, kaps(q, vec2(0.0, 0.20), vec2(0.0, 0.46), 0.088, 0.070), 0.05);
	d = smn(d, kaps(q, vec2(0.0, 0.48), vec2(0.0, 0.74), 0.080, 0.115), 0.05);
	d = min(d, kaps(q, vec2(0.03, 0.72), vec2(0.03 + 0.10 * ad, 0.98), 0.045, 0.028));
	d = min(d, kaps(q, vec2(-0.03, 0.72), vec2(-0.03 - 0.10 * ad, 0.98), 0.045, 0.028));
	d = min(d, smn(kaps(q, vec2(0.07, 0.24), vec2(0.13, 0.38), 0.030, 0.024), kaps(q, vec2(0.13, 0.38), vec2(0.075, 0.27), 0.024, 0.02), 0.02));
	d = min(d, kaps(q, vec2(0.14, 0.52), vec2(-0.26, -0.42), 0.0080, 0.0080));
	return d;
}

vec3 disi() { return vec3(1.0, 0.86, 0.66); }      // ketenin süzdüğü ışığın rengi

// Bezin arkasından gelen ışık (n: dışa bakan yön)
vec3 suzulen(vec3 n, vec3 p) {
	vec3 a = g_renk * max(dot(n, g_yon), 0.0) + gok * (0.60 + 0.40 * n.y);
	vec3 f = p - ates_yer;
	a += ates * exp(-dot(f, f) * 1.15);
	return a * disi();
}

// Odanın içindeki yumuşak ışık: güneş gören yandaki bez parlar, kapıdan gök girer
vec3 ic_isik(vec3 p, vec3 n) {
	float gy = clamp(g_yon.y, 0.0, 1.0);
	vec3 yan = normalize(vec3(g_yon.x, 0.45, g_yon.z));
	float k = 0.5 + 0.5 * dot(n, yan);
	vec3 a = disi() * (g_renk * (0.055 + 0.200 * k * k) * (0.35 + 0.65 * gy) + gok * (0.30 + 0.13 * n.y));
	vec3 kd = vec3(0.10, 0.75, -1.62) - p;
	float acik = 1.0 - 0.93 * ss(0.0, 0.95, kap);
	a += gok * acik * 0.42 * max(dot(n, normalize(kd)) * 0.75 + 0.25, 0.0) / (0.6 + dot(kd, kd));
	a += g_renk * acik * 0.05 * max(dot(n, normalize(kd)) * 0.7 + 0.3, 0.0) / (0.6 + dot(kd, kd));
	vec3 fd = ates_yer - p;
	a += ates * disi() * 0.34 * max(dot(n, normalize(fd)) * 0.6 + 0.4, 0.0) / (0.35 + dot(fd, fd));
	a += ates * disi() * 0.17 * (0.55 + 0.45 * dot(n, vec3(-0.84, 0.12, 0.53)));      // ateşle kızaran bezin odaya saçtığı ışık
	return a;
}

// Köşe karartması: direğin dibi, yatağın kenarı, duvar dibi
float temas(vec3 p) {
	float a = 1.0 - 0.55 * exp(-max(length(p.xz) - DR, 0.0) / 0.075) * exp(-max(p.y, 0.0) / 0.10);
	vec2 y = abs(p.xz - vec2(-0.42, 0.02)) - vec2(0.47, 0.90);
	float d = length(max(y, vec2(0.0)));
	a *= 1.0 - 0.50 * exp(-d / 0.07) * exp(-max(p.y, 0.0) / 0.05);
	const vec3 ESY[4] = vec3[4](vec3(0.52, -0.55, 0.075), vec3(0.30, -0.36, 0.055), vec3(0.98, -0.62, 0.125), vec3(0.86, 0.02, 0.150));      // testi, kâse, torba, kaftan
	for (int i = 0; i < 4; i++) {
		a *= 1.0 - 0.62 * exp(-max(length(p.xz - ESY[i].xy) - ESY[i].z, 0.0) / 0.055) * exp(-max(p.y, 0.0) / 0.045);
	}
	float r = length(p.xz);
	a *= 1.0 - 0.60 * ss(1.15, 1.72, r) * exp(-max(p.y, 0.0) / 0.35);
	return a;
}

vec3 son_isle(vec3 c) {
	c = max(c * poz, vec3(0.0));
	c = (c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14);      // filmik eğri
	return clamp(c, vec3(0.0), vec3(1.0));
}

void vertex() {
	if (tur == 2) {
		float v = UV.y;
		float e = 0.012;
		vec3 q[3];
		for (int i = 0; i < 3; i++) {
			float u2 = UV.x + (i == 1 ? e : 0.0);
			float v2 = clamp(v + (i == 2 ? e : 0.0), 0.0, 0.995);
			float c2 = ulasma(v2);
			float dar = clamp(1.0 - c2, 0.0, 1.0);
			float x = orta(v2) + (u2 * c2 - 0.5) * 2.0 * YARI * en_(v2) - 0.05 * (1.0 - u2) * en_(v2);
			float kv = dar * (0.055 * sin(u2 * 34.0 + 0.8) + 0.02 * sin(u2 * 61.0 + v2 * 3.0)) * (0.35 + 0.65 * (1.0 - v2) * 1.2);
			kv += (0.030 * sin(u2 * 8.0 + v2 * 2.4 + t * 0.8) + 0.016 * sin(u2 * 21.0 + v2 * 1.5 + 0.6)) * (1.05 - v2) + 0.012 * sin(u2 * 13.0 - v2 * 5.0 + 1.0);
			kv += 0.10 * dar * u2 * (1.0 - v2) * sin(kap * 9.0);      // inerken savrulur
			q[i] = vec3(x, v2 * BOY + 0.015, DIP_Z + YAT * v2 * BOY + 0.045 + kv + 0.05 * (0.25 - (u2 * c2 - 0.5) * (u2 * c2 - 0.5)));
		}
		VERTEX = q[0];
		NORMAL = normalize(cross(q[1] - q[0], q[2] - q[0]) + vec3(0.0, 0.0, 1e-6));
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float dokuma(vec2 q, out float son) {      // iki yönde iplik; uzakta kendiliğinden söner
	son = 1.0 - ss(0.22, 0.5, max(fwidth(q.x), fwidth(q.y)));
	vec2 c2 = 0.5 + 0.5 * cos(6.2832 * q);
	float ov = mod(floor(q.x + 0.5) + floor(q.y + 0.5), 2.0);
	return mix(0.62, mix(max(c2.x * 0.75, c2.y), max(c2.x, c2.y * 0.75), ov), son);
}

void fragment() {
	vec3 p = wp;
	vec3 n = normalize(wn);
	vec3 goz = CAMERA_POSITION_WORLD;
	vec3 vd = normalize(goz - p);
	vec3 c;
	float r = length(p.xz);
	if (tur == 1) {
		// İç tavanın toplanan bezi atılır: içeriden çatının konisi görünür
		if (p.y > 1.25 && p.y < 2.05 && r < 1.02 && r < 0.20 + (3.03 - p.y) * 0.84 - 0.13) discard;
		vec3 dn = dot(n, vec3(p.x, r * 0.5, p.z)) > 0.0 ? n : -n;
		float s1;
		float az = atan(p.x, -p.z);
		vec2 iq = vec2(az * 1.5, p.y);
		float dk = dokuma(iq * 210.0, s1);
		vec3 tb = texture(doku, UV).rgb;
		tb = mix(tb, vec3(dot(tb, vec3(0.3, 0.6, 0.1))), 0.25);
		tb = max(tb, vec3(0.16, 0.145, 0.12)) * ton;
		float lk = gn(iq * 0.23).r;
		float kr = gn(iq * vec2(0.9, 0.16) + vec2(0.0, t * 0.004)).g - 0.5;      // boyuna yumuşak kırışık
		tb *= (0.72 + 0.30 * dk) * (0.78 + 0.44 * lk);
		// Bez parçalarının dikişi: çift kat bez az ışık geçirir
		float dl = abs(fract(az / 6.2832 * 12.0) - 0.5) * 2.0 * r * 0.2618;
		float dik = 1.0 - 0.42 * exp(-pow(dl / 0.016, 4.0));
		float etek = 1.0 - 0.45 * ss(0.17, 0.10, p.y);
		vec3 sz = suzulen(normalize(dn + dn.yzx * kr * 0.30), p);
		if (golge > 0.001) {
			float kisi = nobetci(vec2((az - golge_a) * 1.62, (1.62 - p.y) / 1.52) );
			sz *= 1.0 - golge * 0.72 * (1.0 - ss(-0.020, 0.045, kisi)) * ss(2.3, 1.7, p.y);
		}
		c = tb * sz * 0.44 * dik * etek * (1.0 + 0.7 * kr);
		c += tb * ic_isik(p, dot(n, vd) > 0.0 ? n : -n) * 0.8 * (0.85 + 0.15 * dik);
		c *= 1.0 - 0.35 * ss(0.30, 0.0, p.y);
	} else if (tur == 2) {
		vec3 dn = n.z < 0.0 ? n : -n;
		float s1;
		vec2 iq = vec2(UV.x * 0.85, UV.y * BOY);
		float dk = dokuma(iq * 210.0, s1);
		float kr = gn(iq * vec2(1.1, 0.14) + vec2(0.2, t * 0.004)).g - 0.5;
		vec3 tb = mix(ton, vec3(0.50, 0.245, 0.190), ss(0.272, 0.280, p.y) * ss(0.482, 0.474, p.y));      // çadırın eteğindeki şerit sürer
		tb *= (0.72 + 0.30 * dk) * (0.70 + 0.60 * gn(iq * 0.27 + 0.3).r) * (1.0 + 0.55 * kr);
		float ke = min(UV.x, 1.0 - UV.x) * 0.85;
		float bs = 1.0 - ss(0.026, 0.030, ke);
		tb *= 1.0 - 0.35 * exp(-pow((ke - 0.027) / 0.0016, 2.0)) * ss(0.0, 0.3, sin(UV.y * 700.0));
		vec3 sz = suzulen(normalize(dn * vec3(1.0, 0.6, 1.0)), p);
		if (golge > 0.001) {
			float kisi = nobetci(vec2((atan(p.x, -p.z) - golge_a) * 1.62, (1.62 - p.y) / 1.52));
			sz *= 1.0 - golge * 0.72 * (1.0 - ss(-0.020, 0.045, kisi));
		}
		c = tb * sz * 0.46 * (1.0 - 0.30 * bs) * (0.70 + 0.60 * clamp(-n.x * 0.8 * sign(n.z) + 0.5, 0.0, 1.0)) + tb * ic_isik(p, -dn) * 0.7;
		c *= 1.0 - 0.40 * ss(0.22, 0.0, p.y);
	} else if (tur == 4) {
		vec3 ot = texture(yerler, vec3(p.xz * 0.55, 1.0)).rgb;
		float cig = ss(0.35, 0.60, gn(p.xz * 0.19 + 0.4).r + 0.25 * (gn(p.xz * 0.9).g - 0.5) + 0.22 * ss(1.2, 0.3, r));      // çiğnenmiş yer
		vec3 al = mix(ot, texture(yerler, vec3(p.xz * 0.45, 2.0)).rgb, cig);
		al = mix(al, vec3(dot(al, vec3(0.3, 0.6, 0.1))), 0.30) * ton;
		if (r > 1.86 || (p.z < -1.60 && abs(p.x - 0.06) < 0.62)) {
			c = al * (g_renk * clamp(g_yon.y, 0.0, 1.0) * 0.9 + gok * 0.8);      // dışarısı
		} else {
			// Sap ve saman kırıntısı
			vec4 sm = gn(p.xz * vec2(1.7, 0.35) + 0.2);
			al = mix(al, vec3(0.42, 0.32, 0.16), 0.45 * ss(0.55, 0.75, sm.r * 0.6 + gn(p.zx * vec2(1.9, 0.3)).g * 0.6));
			c = al * (ic_isik(p, n) * temas(p) + g_renk * huzme(p, 1.0) * direk_golge(p, g_yon) * max(g_yon.y, 0.0) * 0.95);
		}
	} else if (tur == 6) {
		vec3 al = texture(doku, UV).rgb * ton;
		vec3 dn = dot(n, vd) > 0.0 ? n : -n;
		c = al * (g_renk * max(dot(dn, g_yon), 0.0) * 0.8 + gok * (0.55 + 0.35 * dn.y));
	} else {
		if (dot(n, vd) < 0.0 && tur == 5) n = -n;
		vec3 al;
		float ao = temas(p);
		if (tur == 3) {
			vec2 dy = normalize(direk_yon);
			vec2 yn = vec2(dy.y, -dy.x);
			float x = dot(p.xz, yn);
			float on = dot(p.xz, dy);
			al = texture(doku, UV).rgb * COLOR.rgb * ton;
			al *= 0.80 + 0.35 * gn(vec2(UV.x * 0.4, p.y * 0.9)).g;
			if (on > 0.0) {
				for (int i = 0; i < 12; i++) {
					float b = clamp(centik - float(i), 0.0, 1.0);
					if (b <= 0.0) break;
					vec4 rs = gn(vec2(float(i) * 0.137 + 0.07, 0.31));
					float yk = 0.800 - float(i) * 0.058 + (rs.r - 0.5) * 0.012;
					float D = 0.024 * b * (0.90 + 0.25 * rs.g);
					float yuz = DR - sqrt(max(DR * DR - x * x, 0.0));
					float egim = x * (rs.b - 0.5) * 0.25;
					float h = (D - yuz) * 0.85 + 0.0022 * (gn(vec2(x * 3.0, float(i) * 0.2)).r - 0.5);
					float q = p.y - yk - egim;
					if (h > 0.0) {
						float k = abs(q) / h;
						float ic = 1.0 - ss(0.92, 1.0, k);
						vec3 tz = vec3(0.80, 0.60, 0.37) * (0.80 + 0.35 * gn(vec2(x * 1.6, p.y * 9.0)).r);
						vec3 yy = normalize(vec3(dy.x, q > 0.0 ? -0.95 : 0.95, dy.y));
						tz *= mix(0.45, 1.0, ss(0.0, 0.45, k));
						al = mix(al * (1.0 - 0.45 * b * (1.0 - ss(1.0, 1.35, k))), tz, ic);
						n = normalize(mix(n, yy, ic));
					}
				}
			}
		} else if (tur == 5) {
			// Kalın yün yorgan-kilim: enine kökboya şeritler, iri dokuma
			float s1;
			vec2 iq = UV * vec2(0.94, 1.5);
			float dk = dokuma(iq * 150.0, s1);
			float y = iq.y * 5.2 + 0.05 * (gn(iq * 0.7).r - 0.5);
			float f = fract(y);
			vec3 k1 = vec3(0.36, 0.085, 0.055);
			vec3 k2 = vec3(0.50, 0.40, 0.26);
			vec3 k3 = vec3(0.060, 0.085, 0.15);
			al = mix(k1, k3, step(0.5, fract(y * 0.5)) * 0.85);
			al = mix(al, k2, step(0.44, f) * step(f, 0.50) + step(0.62, f) * step(f, 0.68));
			float dis_ = abs(fract(iq.x * 16.0) - 0.5) * 2.0;
			al = mix(al, k2 * 0.9, step(0.50, f) * step(f, 0.62) * step(dis_, 1.0 - abs(f - 0.56) / 0.06));
			al *= (0.62 + 0.50 * dk) * (0.72 + 0.50 * gn(iq * 0.9).g);
			al *= ton;
		} else {
			al = texture(doku, UV).rgb * ton;
		}
		c = al * (ic_isik(p, n) * ao + g_renk * huzme(p + n * 0.004, 1.0) * (tur == 3 ? 1.0 : direk_golge(p, g_yon)) * max(dot(n, g_yon), 0.0));
	}
	// Havadaki toz: huzme ve kapı ışığı bakış boyunca birikir
	vec3 yol = p - goz;
	float uz = min(length(yol), 3.4);
	vec3 yd = normalize(yol);
	float bas = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	float top = 0.0;
	for (int i = 0; i < 9; i++) {
		vec3 q = goz + yd * uz * (float(i) + bas) / 9.0;
		if (q.z > DIP_Z + YAT * q.y) top += huzme(q, 3.0) * (0.55 + 0.9 * gn(q.xy * 0.35 + vec2(t * 0.006, q.z * 0.3)).r);
	}
	float faz = 0.45 + 0.55 * pow(max(dot(yd, g_yon), 0.0), 3.0);
	c += g_renk * vec3(1.0, 0.93, 0.82) * top / 9.0 * uz * 0.052 * faz;
	ALBEDO = son_isle(c);
}
