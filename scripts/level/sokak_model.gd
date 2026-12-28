extends RefCounted
## Blender'da kodla modellenmiş yağmurlu gece sokağı, 2. sürüm (kaynak: docs/_ajan/blender/sokak). GarageStreet'in yerine geçer.
## Işık yer başına pişmiş (üç yönlü, RNM); sokak lambasının parıltısı ve pusu, garajdan dökülen ışık ve ıslak zeminin yansıması
## gölgelendiricide hesaplanır. Bütün ışık hesabı doğrusal uzayda (mekan_model.gd KOD_RENK).
const MM := preload("res://scripts/level/mekan_model.gd")
const KATMAN := 1 << 17          # sokak ağları: garajın lambaları sokağa, sokak lambası garaja girmez
const LAMBA_RENK := Color("ff9c48")
const YER := "sokak"
const TON_PAYI := 1.18            # garajın kendi ton eğrisinde sokağın ışık payı
const ACIK := {"cop": 1.7, "kedi_a": 2.1, "rogar": 0.55, "bisiklet": 1.6, "skuter": 1.3, "moped": 1.12}      # koyu zeminde silueti kaybolan eşya: boyası biraz açılır
const TON := {"birikinti": Vector3(1.30, 1.42, 1.15), "yaprak2": Vector3(1.30, 1.42, 1.15), "kepenk": Vector3(0.92, 1.04, 0.86)}      # turuncu ışıkta kızıla ve mora kaçan boya geri çekilir
const LN := 11                   # sokak lambası sayısı (sokak2.json)

const KOD_ORTAK := """
const float PI_ = 3.14159265;
uniform vec4 lmb[11];                       // sokak lambaları (dünya), w: güç çarpanı
uniform vec3 lmb_renk = vec3(1.0, 0.3325, 0.0648);
uniform float isik_guc = 1.0;
uniform vec3 gok_ust = vec3(0.0105, 0.0165, 0.040);
uniform vec3 pus = vec3(0.034, 0.033, 0.043);
uniform float pus_yog = 0.011;
uniform float hale = 0.0075;
uniform vec3 perde = vec3(0.0016, 0.0017, 0.0025);
uniform vec4 garaj = vec4(0.0);             // rgb: kapıdan dökülen ışığın rengi × gücü; w: 1 = kepenk açık
uniform sampler2D yn_cephe : hint_default_transparent, filter_linear_mipmap, repeat_disable;     // üst yarı karşı yaka (z 17,5), alt yarı garaj yakası (z 3,2)
uniform sampler2D yn_esya : hint_default_transparent, filter_linear_mipmap, repeat_disable;      // önlerindeki arabalar, lambalar, ağaçlar
uniform sampler2D yn_dukkan : hint_default_transparent, filter_linear_mipmap, repeat_disable;   // iki yakanın dükkân kuşağı, yakından (x -10..20, y 0..8; metreye 136 nokta)
uniform sampler2D yn_garaj : hint_default_black, filter_linear_mipmap, repeat_disable;           // tamirhanenin önü: yarı açık kepenk, tabela, içerisi
uniform sampler2D yn_ic : hint_default_black, filter_linear_mipmap, repeat_disable;              // tamirhanenin içi, önden dik izdüşüm (x ±3,02, y -0,05..3,35); makinenin düzleminde okunur
uniform sampler2D yn_yolcu : hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D yn_oto : hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D yn_uc : hint_default_black, filter_linear_mipmap, repeat_disable;              // sokağın iki ucu (sol yarı +x, sağ yarı -x)
uniform float gok_pay = 1.0;                // yansıyan göğün payı (zeminde 1/isik_guc: su, göğün kendisinden parlak olmaz)
uniform float yn_m = 10.0;
uniform float yolcu_sure = 0.0;             // sokak kurulalı geçen süre (sn): Yurutucu yazar
uniform vec4 yolcu = vec4(0.0);             // x başlangıç payı (m), y yürüdüğü z, z hız (m/sn), w turun boyu (m); w 0: kimse yok
varying vec3 dn;                            // sokağın kendi koordinatı
uniform vec3 ofs = vec3(0.0);               // sokak kökünün dünyadaki yeri (yatak odasından görünen sokak kaydırılmış durur)
//RENK
vec3 kup(vec3 c) { return c * c * c; }
vec3 doy(vec3 c, float d) {                  // d'nin üstü yumuşak doyar: ışıklı cam patlamasın, rengi kalsın
	float l = max(max(c.r, c.g), c.b);
	float y = l < d ? l : d + d * 1.4 * (1.0 - exp(-(l - d) / (d * 1.4)));
	return c * (y / max(l, 1e-5));
}
vec3 gok(vec3 r) {
	float h = clamp(r.y, 0.0, 1.0);
	vec2 q = r.xz / (h + 0.16);                    // alçak bulutun iri lekeleri (yansımada da görünür)
	float b = 0.5 + 0.5 * sin(q.x * 2.1 + 1.7 * sin(q.y * 1.3 + 0.6)) * sin(q.y * 1.7 + 1.3 * sin(q.x * 0.9));
	return mix(vec3(0.060, 0.043, 0.046), gok_ust, smoothstep(-0.02, 0.42, h)) + vec3(0.052, 0.036, 0.034) * b * smoothstep(0.0, 0.15, h);
}
vec4 oku(sampler2D t, vec2 uv, float ust, float lod) {       // iki yakalı görüntüden biri; kenar taşmasın
	float p = 0.5 * exp2(lod) / 1728.0 + 0.0006;
	uv.y = clamp(uv.y * 0.5, p, 0.5 - p) + (ust > 0.5 ? 0.0 : 0.5);
	vec4 c = textureLod(t, uv, lod);
	return vec4(kup(c.rgb) * yn_m, c.a);
}
/// p noktasından r yönünde sokak: eşya katmanı → cephe → gök. yay: yansıma konisinin yarı açısı (tanjant)
vec3 cevre(vec3 p, vec3 r, float yay) {
	bool ileri = r.z > 0.0;
	float rz = abs(r.z) < 0.015 ? (ileri ? 0.015 : -0.015) : r.z;
	float u = ((ileri ? 17.5 : 3.2) - p.z) / rz;
	vec3 g = gok(r) * gok_pay;
	if (u < 0.0) return g;
	vec3 h = p + r * u;
	float kx = 1.0 - smoothstep(27.0, 32.0, abs(h.x));
	float ust = ileri ? 1.0 : 0.0;
	vec3 c = mix(g, pus * gok_pay * 0.9, 0.6);
	if (kx < 1.0) {                          // sokağın ucu: cami, uzak evler, lambalar (çekilmiş görüntüden, yöne göre)
		float yn = r.x > 0.0 ? 1.0 : -1.0;
		vec3 d = h - vec3(0.0, 1.6, 10.35);
		float f = d.x * yn * 0.9613 + d.y * 0.2756;
		if (f > 0.0) {
			vec2 q = vec2(d.z * yn, d.x * yn * 0.2756 - d.y * 0.9613) / (f * 0.6498) + 0.5;
			float l = log2(1.0 + yay * 1100.0);
			float kn = 0.5 * exp2(l) / 640.0 + 0.002;
			vec2 t = clamp(q, kn, 1.0 - kn);
			t.x = t.x * 0.5 + (yn > 0.0 ? 0.0 : 0.5);
			c = mix(c, kup(textureLod(yn_uc, t, l).rgb) * 4.0, smoothstep(-0.10, 0.06, q.x) * smoothstep(1.10, 0.94, q.x) * smoothstep(-0.15, 0.08, q.y));
		}
	}
	float uk = 1.0 - kx;
	if (kx > 0.0 && h.y > -0.5) {
		vec4 a = oku(yn_cephe, vec2((h.x + 32.0) / 64.0, 1.0 - max(h.y, 0.02) / 18.0), ust, log2(1.0 + yay * u * 48.0));
		float dm = smoothstep(-9.9, -9.4, h.x) * smoothstep(19.9, 19.4, h.x) * smoothstep(7.9, 7.3, h.y);
		if (dm > 0.0) a = mix(a, oku(yn_dukkan, vec2((h.x + 10.0) / 30.0, 1.0 - max(h.y, 0.02) / 8.0), ust, log2(1.0 + yay * u * 136.0)), dm);
		c = mix(c, mix(g, a.rgb, max(a.a, 1.0 - smoothstep(6.0, 8.0, h.y)) * (1.0 - smoothstep(17.0, 18.0, h.y))), kx);      // bitişik iki evin arasından gök sızmaz
		if (!ileri && garaj.w > 1.5) {           // Bölüm 8: garajın yerinde tek katlı hırdavatçı (x ±7,5, y 0..4,6), üstü gök
			float kd = 0.03 + min(yay * u * 0.6, 0.5);
			float dky = 1.0 - smoothstep(7.2 - kd, 7.2 + kd, abs(h.x));
			vec2 q = vec2((h.x + 7.5) / 15.0, 1.0 - h.y / 4.6);
			vec3 dk = kup(textureLod(yn_garaj, clamp(q, vec2(0.004), vec2(0.996)), log2(1.0 + yay * u * 100.0)).rgb) * 4.0;
			c = mix(c, mix(dk, g, smoothstep(4.5 - kd, 4.5 + kd, h.y)), dky);
		} else if (!ileri && garaj.w > 0.5) {
			vec2 q = vec2((h.x + 2.6) / 5.2, 1.0 - h.y / 3.3);
			float ks = 0.02 + min(yay * u * 1.1, 0.34);        // pürüzlü yolda leke yana dağılır, kenarı düz kesilmez
			float ic = smoothstep(0.0, ks, q.x) * smoothstep(0.0, ks, 1.0 - q.x) * smoothstep(0.0, 0.03, q.y) * step(q.y, 1.02);
			if (ic > 0.0) {
				vec3 gk = kup(textureLod(yn_garaj, q, log2(1.0 + yay * u * 250.0)).rgb) * 4.0;
				float ui = (-1.6 - p.z) / rz;            // ışın kapıdan geçip makineye kadar gider: halka sudaki yerinde ve boyunda
				vec3 hi = p + r * ui;
				float kb = 0.008 + min(yay * u * 0.5, 0.4);
				float kp = (1.0 - smoothstep(2.09 - kb, 2.09 + kb, abs(h.x))) * (1.0 - smoothstep(1.60 - kb, 1.60 + kb, h.y));
				kp *= 1.0 - smoothstep(4.6, 6.4, abs(hi.x));              // sokağın ucundan bakınca kapının ağzındaki ışık okunur
				hi.x = abs(hi.x) > 2.3 ? sign(hi.x) * (3.0 - 0.7 * exp(-(abs(hi.x) - 2.3) / 0.7)) : hi.x;
				hi.y = h.y * 1.68 - 0.42;                        // en boy oranı makinenin uzaklığına göre: halka suda bütün ve yuvarlak görünür
				vec2 qi = clamp(vec2((hi.x + 3.022) / 6.044, (3.35 - hi.y) / 3.4), vec2(0.004), vec2(0.996));
				c = mix(c, mix(gk, kup(textureLod(yn_ic, qi, log2(1.0 + yay * ui * 212.0)).rgb) * 4.0, kp), ic);
			}
		}
	}
	c = mix(pus * gok_pay, c, mix(exp(-u * pus_yog), 1.0, uk));
	vec3 zm = mix(vec3(0.030, 0.018, 0.012), vec3(0.009, 0.006, 0.005), smoothstep(0.0, 0.5, -r.y));       // aşağı bakan yansıma: ıslak yol
	c = mix(c, zm, smoothstep(0.10, -0.25 - yay * u, h.y));
	float ue = ((ileri ? 16.2 : 4.2) - p.z) / rz;
	if (ue > 0.05) {
		vec3 e = p + r * ue;
		if (abs(e.x) < 32.0 && e.y < 18.0) {
			vec4 a = oku(yn_esya, vec2((e.x + 32.0) / 64.0, 1.0 - max(e.y, 0.0) / 18.0), ust, log2(1.0 + max(yay - 0.004, 0.0) * ue * 140.0 + yay * ue * 48.0));      // pürüzlü yolda arabanın kenarı yana dağılır
			a.rgb = mix(vec3(dot(a.rgb, vec3(0.30, 0.59, 0.11))), a.rgb, 0.62);      // ıslak yolda arabanın rengi solar
			c = mix(c, a.rgb, a.a * smoothstep(0.05, 0.6, ue) * (1.0 - smoothstep(12.0, 21.0, ue)) * smoothstep(-0.45, -0.10, e.y));
		}
	}
	return c;
}
/// yolcu: karşı kaldırımın kenarından sokağın sonuna yürüyen şemsiyeli biri (hepsi yolcu_sure'den; ağ, gölge ve sudaki yansıma aynı yeri okur)
vec3 yolcu_yer() {
	float s = mod(yolcu_sure * yolcu.z + yolcu.x, yolcu.w);
	return vec3(s - 26.0, s < 74.0 ? 0.0 : -60.0, yolcu.y);
}
/// yolcunun yandan görünüşü: işaretli uzaklık (e: yana kaçış, h: yükseklik)
float yolcu_bicim(float e, float h) {
	e = abs(e);
	float d = max(e - mix(0.24, 0.15, smoothstep(0.46, 1.10, h)) * smoothstep(1.60, 1.36, h) - 0.03, max(0.46 - h, h - 1.50));      // pardösü: etek açık, omuz yuvarlak
	d = min(d, max(abs(e - 0.17 * clamp(1.0 - h / 0.62, 0.0, 1.0)) - 0.062, max(-h, h - 0.60)));      // adımı açık iki bacak
	d = min(d, length(vec2(e, (h - 1.63) * 0.8)) - 0.085);
	return min(d, max(max(1.80 + 0.03 * e - h, h - 2.07 + 0.75 * e * e), e - 0.56));
}
/// yolcunun yansıması: gerçek ağdan çekilmiş yürüyüş kareleri (yn_yolcu: 8 adım x yoldan, arkadan, önden; 1,5 x 2,4 m)
vec3 yolcu_yansi(vec3 c, vec3 p, vec3 r, float yay) {
	if (yolcu.w <= 0.0) return c;
	vec3 y = yolcu_yer();
	vec2 m = y.xz - p.xz;
	float q = length(r.xz) + 1e-4;
	vec2 e = r.xz / q;
	float t = dot(m, e);
	if (t < 0.05 || y.y < -1.0) return c;
	float h = p.y + r.y / q * t;
	float s = m.x * e.y - m.y * e.x;
	if (abs(s) > 0.74 || h < 0.0 || h > 2.38) return c;
	float ad = floor(fract(y.x * 5.66 / (2.0 * PI_)) * 8.0);
	vec2 u = vec2((ad + clamp(0.5 + s / 1.5, 0.02, 0.98)) / 8.0, (1.0 - clamp(h / 2.4, 0.005, 0.995)) / 3.0);
	float l = min(log2(1.0 + yay * t / q * 166.0), 4.0);
	vec4 yd = textureLod(yn_yolcu, u, l);
	vec4 uc = textureLod(yn_yolcu, u + vec2(0.0, e.x > 0.0 ? 1.0 / 3.0 : 2.0 / 3.0), l);
	vec4 a = mix(yd, uc, smoothstep(0.60, 0.80, abs(e.x)));
	return mix(c, kup(a.rgb) * 4.0 * 0.62, a.a);      // sudan alttan görünür: vitrinin önünde koyu durur
}
/// lambanın ulaşmadığı yer serin: gece göğünün mavisi baskın, sıcak yalnız lamba, vitrin ve pencerede kalır
vec3 serin(vec3 L) {
	float lu = dot(L, vec3(0.30, 0.59, 0.11));
	return mix(vec3(lu) * vec3(0.80, 0.98, 1.50) * 0.55 + L * vec3(0.72, 0.95, 1.30) * 0.45 + vec3(0.000, 0.0015, 0.0055), L, smoothstep(0.015, 0.20, lu));
}
/// lambaların pusta bıraktığı ışık (tek saçılma, kapalı çözüm)
vec3 lamba_pusu(vec3 k, vec3 v, float uz) {
	float t = 0.0;
	for (int i = 0; i < 11; i++) {
		vec3 m = lmb[i].xyz - k;
		float t0 = dot(m, v);
		float h = sqrt(max(dot(m, m) - t0 * t0, 0.0) + 0.09);
		t += lmb[i].w * (atan((uz - t0) / h) + atan(t0 / h)) / h;
	}
	return lmb_renk * vec3(1.0, 1.25, 1.9) * t * hale;
}
vec3 pusla(vec3 c, vec3 k, vec3 v, float uz) {
	float t = exp(-max(uz - 5.0, 0.0) * pus_yog);
	return mix(mix(pus, gok(vec3(0.0, 0.12, 0.0)), smoothstep(40.0, 120.0, uz)), c, t) + lamba_pusu(k, v, uz) + perde;      // son terim: nemli havanın gözdeki perdesi (siyaha ezilme olmaz)
}
/// lambalar: x = gölgesiz mat ışık (parlaklık), yzw = ayna parıltısı
vec4 lamba_parla(vec3 p, vec3 n, vec3 v, float kaba, vec3 F0) {
	float a = max(kaba * kaba, 0.0016);
	float nv = max(dot(n, v), 0.03);
	float mt = 0.0;
	vec3 ay = vec3(0.0);
	for (int i = 0; i < 11; i++) {
		vec3 d = lmb[i].xyz - p;
		float d2 = dot(d, d);
		vec3 l = d / sqrt(d2);
		float nl = dot(n, l);
		if (nl <= 0.0) continue;
		float e = 33.4 * lmb[i].w / d2 * nl;
		mt += e / PI_;
		vec3 h = normalize(l + v);
		float nh = max(dot(n, h), 0.0);
		float a1 = clamp(a + 0.055 / sqrt(d2), 0.0, 1.0);      // fanusun kendi genişliği
		float q = nh * nh * (a1 * a1 - 1.0) + 1.0;
		float D = a * a / (PI_ * q * q);
		float k = a * 0.5;
		float G = 1.0 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k) * 4.0);
		vec3 F = F0 + (1.0 - F0) * pow(1.0 - max(dot(h, v), 0.0), 5.0);
		ay += F * min(D * G, 60.0) * e;
	}
	return vec4(mt, ay * lmb_renk);
}
/// garaj kapısından dökülen ışık: kapı düzlemindeki dikdörtgen alan ışığı (çokgen ışınımı), 3 m'de söner
vec3 garaj_isigi(vec3 p, vec3 n) {
	if (garaj.w < 0.5) return vec3(0.0);
	if (p.y < -0.004 && p.z < 3.42 && abs(p.x) < 2.25) return vec3(0.0);      // oluğun içi: ışık almaz
	if (p.y >= 0.02 && p.z > 2.95 && p.z < 3.26 && abs(p.x) > 2.04 && abs(p.x) < 2.25) return garaj.rgb * (0.05 + 0.20 * max(-sign(p.x) * n.x, 0.0) + 0.16 * max(-n.z, 0.0)) * smoothstep(1.75, 1.45, p.y);      // kepenk rayı: içerinin ışığını yandan alır
	if (p.z < 3.24) return p.y < 0.3 && p.z > 2.85 && abs(p.x) < 2.25 ? garaj.rgb * 0.58 * max(n.y, 0.12) : vec3(0.0);      // eşik sacı: ışık içeriden gelir
	vec3 k[4];
	k[0] = normalize(vec3(-2.15, 0.03, 3.02) - p);
	k[1] = normalize(vec3(2.15, 0.03, 3.02) - p);
	k[2] = normalize(vec3(2.15, 1.58, 3.02) - p);
	k[3] = normalize(vec3(-2.15, 1.58, 3.02) - p);
	float e = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 a = k[i];
		vec3 b = k[(i + 1) % 4];
		vec3 c = cross(a, b);
		float s = length(c);
		e += acos(clamp(dot(a, b), -0.9999, 0.9999)) * dot(c, n) / max(s, 1e-4);
	}
	float uz = length(vec3(max(abs(p.x) - 1.6, 0.0), max(p.y - 1.2, 0.0), p.z - 3.02));
	float yn = 1.0 - smoothstep(0.35, 1.5, max(abs(p.x) - 2.2, 0.0) / max(p.z - 3.1, 0.05));      // kapı pervazı yana kaçan ışığı keser
	return garaj.rgb * yn * max(-e, 0.0) / (2.0 * PI_) * (1.0 - 0.80 * smoothstep(1.7, 2.6, p.y)) * (1.0 - smoothstep(0.9, 3.3, uz));
}
"""

## Bina, araba, eşya
const KOD_NESNE := """shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_schlick_ggx;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D is_a : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D is_b : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float is_m = 1.0;
uniform vec3 boya = vec3(1.0);
uniform float ayna_diz = 0.050;             // kaportadaki yansımanın dizi (açık renk boyada yüksek)
uniform bool arac = false;                  // cila yalnız metal kanalı 0,5 olan yere (kaporta)
uniform bool canli = false;                 // geçen araba: pişmiş ışığı yok, lambalardan hesap
uniform float gecirgen = 0.0;               // yaprağın ışık geçirme payı
uniform float ay_pay = 1.0;                 // yaprakta ayna payı kısık (pul pul parlamasın)
uniform ivec4 yan = ivec4(0);               // yanan iç lambalar (128 bit)
//ORTAK
varying flat vec3 isima;
varying vec3 al_l;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h21(vec2(i, 3.7)), h21(vec2(i + 1.0, 3.7)), f); }
/// kaportada duran yağmur damlaları: baskın eksende hücre başına bir damla, normali kabartır
vec3 damla(vec3 p, vec3 n, float uz) {
	vec3 an = abs(n);
	vec3 u = an.x > an.z && an.x > an.y ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 w = an.y > max(an.x, an.z) ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 t = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = vec2(dot(p, u), dot(p, w)) * (k == 0 ? 27.0 : 55.0) + float(k) * 5.7;
		vec2 i = floor(q);
		float s = h21(i + 1.9);
		vec2 f = fract(q) - 0.5 - (vec2(h21(i), h21(i + 7.1)) - 0.5) * 0.5;
		f.y *= an.y > 0.7 ? 1.0 : 0.72;                // dik yüzde aşağı uzar
		float b = 0.10 + 0.20 * fract(s * 7.0);
		t += (u * f.x + w * f.y) / b * smoothstep(b, b * 0.55, length(f)) * step(k == 0 ? 0.66 : 0.74, s);
	}
	return t * (1.0 - smoothstep(4.0, 8.5, uz));              // uzakta tek piksele inip kum gibi görünmesin
}
void vertex() {
	dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ofs;
	int k = int(COLOR.a * 255.0 + 0.5);
	isima = vec3(0.0);
	if (k > 0 && ((yan[k / 32] >> (k % 32)) & 1) == 1) isima = kup(COLOR.rgb) * 16.0;
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a = dog(texture(renk, UV).rgb);
	vec3 nt = texture(kabart, UV).rgb * 2.0 - 1.0;
	nt.z = sqrt(max(1.0 - dot(nt.xy, nt.xy), 0.0));
	float cila = arac ? 1.0 - smoothstep(0.10, 0.22, abs(o.b - 0.5)) : 0.0;
	float met = cila > 0.5 ? 0.0 : o.b;
	a *= arac ? mix(vec3(1.0), boya, cila) : boya;
	if (!arac && gecirgen <= 0.0 && ((dn.z > 15.9 && dn.z < 17.62) || (dn.z > 3.08 && dn.z < 4.9)) && abs(dn.x) < 46.0) {      // dış cephe: denizlikten ve silmeden inen yağmur izi, yere yakın sıçrama kiri
		vec3 gw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float dik = smoothstep(0.80, 0.95, abs(gw.z)) * (1.0 - met) * smoothstep(0.25, 0.45, o.g);
		if (dik > 0.0) {
			float bx = dn.x + 0.03 * sin(dn.y * 3.1 + dn.x * 5.0);
			float s1 = vn1(bx * 2.3 + 17.0) * 0.6 + vn1(bx * 7.1 + 3.0) * 0.4;
			float s2 = vn1(bx * 19.0 + 5.0) * 0.55 + vn1(bx * 41.0) * 0.45;
			float ak = smoothstep(0.50, 0.80, s1) * (0.35 + 0.65 * smoothstep(0.35, 0.70, s2)) * (0.45 + 0.55 * vn1(dn.y * 0.55 + floor(bx * 1.7) * 3.7));
			ak = max(ak, 0.75 * smoothstep(0.55 + 0.25 * s1, 0.0, dn.y));
			a *= 1.0 - 0.40 * ak * dik;
			o.g = mix(o.g, o.g * 0.72, ak * dik);
		}
	}
	// Ayna payı sakin normalden: ince kabartma parıltıyı kumlamasın; kaybolan eğim pürüze eklenir
	vec2 n3 = texture(kabart, UV, 2.5).rg * 2.0 - 1.0;
	vec3 nb = normalize(vec3(n3, sqrt(max(1.0 - dot(n3, n3), 0.05))));
	vec3 n = normalize(TANGENT * nt.x + BINORMAL * nt.y + NORMAL * nt.z);
	vec3 ns = normalize(TANGENT * nb.x + BINORMAL * nb.y + NORMAL * nb.z);
	vec3 dx = dFdx(ns);
	vec3 dy = dFdy(ns);
	float kb = texture(orm, UV, 1.0).g;
	kb = sqrt(clamp(kb * kb + min(1.2 * (dot(dx, dx) + dot(dy, dy)), 0.20) + 1.5 * dot(nt.xy - n3, nt.xy - n3), 0.0016, 1.0));
	NORMAL = n;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 sw = normalize((INV_VIEW_MATRIX * vec4(ns, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 F0 = mix(vec3(0.04), a, met);
	vec4 lp = lamba_parla(dn, sw, v, kb, F0);
	vec3 L;
	float gor = 1.0;
	if (canli) {
		L = vec3(lp.x) * lmb_renk + mix(vec3(0.012, 0.012, 0.015), vec3(0.044, 0.060, 0.116), nw.y * 0.5 + 0.5) * (0.35 + 0.65 * o.r);
	} else {
		vec3 b = texture(is_b, UV).rgb;
		vec3 w = vec3(dot(nt, vec3(0.8164966, 0.0, 0.5773503)), dot(nt, vec3(-0.4082483, 0.7071068, 0.5773503)), dot(nt, vec3(-0.4082483, -0.7071068, 0.5773503)));
		w = max(w, 0.0);
		w *= w;
		L = kup(texture(is_a, UV).rgb) * is_m * 3.0 * dot(b, w) / max(w.x + w.y + w.z, 1e-3);
		gor = clamp(L.r / max(lp.x * lmb_renk.r, 0.02) * 1.35 - 0.15, 0.0, 1.0);
		float Lb = max(max(L.r, L.g), L.b);        // lambaya yakın oda duvarı beyaza yapışmasın: tepe, rengi korunarak yumuşar
		if (Lb > 0.55) L *= (0.55 + (Lb - 0.55) / (1.0 + (Lb - 0.55) / 0.55)) / Lb;
	}
	L = serin(L) + vec3(0.0080, 0.0088, 0.0135) * (0.35 + 0.65 * o.r);        // gece göğünün taban dolgusu
	if (gecirgen > 0.0) {                    // yaprak: lamba ışığı ince ayadan süzülür (gölgesi pişmiş ışıktan)
		float tg = 0.0;
		for (int i = 0; i < 11; i++) {
			vec3 dl = lmb[i].xyz - dn;
			float d2 = dot(dl, dl);
			tg += 33.4 * lmb[i].w / (d2 * PI_) * (0.35 + 0.65 * max(-dot(nw, dl) / sqrt(d2), 0.0));
		}
		L += lmb_renk * vec3(1.0, 1.12, 0.65) * tg * gecirgen * smoothstep(0.004, 0.10, L.r);
	}
	L += garaj_isigi(dn, nw);
	vec3 mat_ = a * (1.0 - met) * L;
	vec3 r = reflect(-v, sw);
	float nv = clamp(dot(sw, v), 0.0, 1.0);
	vec3 F = F0 + (max(vec3(1.0 - kb), F0) - F0) * pow(1.0 - nv, 5.0);
	float ic = canli ? 1.0 : clamp(0.25 + L.r * 3.0 + L.b * 2.0, 0.0, 1.0);        // kuytuda ayna da kararır
	vec3 ay = lp.yzw * gor * mix(ay_pay, 1.0, 0.5) + cevre(dn, normalize(r), kb * kb * 0.9) * F * o.r * ic * ay_pay;
	if (cila > 0.0) {                       // vernik: üstte ince, pürüzsüz ikinci kat; yağmur damlaları
		vec3 dm = canli ? vec3(0.0) : damla(dn, sw, length(VERTEX));
		vec3 cn = normalize(sw + dm * 0.55);
		float cv = clamp(dot(cn, v), 0.0, 1.0);
		float f = 0.055 + 0.945 * pow(1.0 - cv, 4.6);
		vec3 yv = cevre(dn, normalize(reflect(-v, cn)), 0.060) * f * mix(ic, 1.0, 0.5);
		yv /= 1.0 + max(max(yv.r, yv.g), yv.b) / ayna_diz;          // parlak vitrin kaportanın rengini örtmesin
		ay += (lamba_parla(dn, cn, v, 0.17, vec3(0.055)).yzw * gor + yv) * cila * mix(0.2, 1.0, smoothstep(-0.7, -0.15, sw.y));
	}
	vec3 c = (mat_ + ay) * isik_guc + doy(isima, 1.35);
	vec3 kam = (INV_VIEW_MATRIX[3].xyz - ofs);
	c = pusla(doy(c, 1.5), kam, -v, length(VERTEX));
	al_l = a * (1.0 - met);
	ALBEDO = cik(al_l);
	EMISSION = cik(c);
	ROUGHNESS = kb;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	FOG = vec4(0.0);
}
"""

## Cam: saydam; sokağı ve lambaları yansıtır, üstünde yağmur damlası ve ince kir
const KOD_CAM := """shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, depth_draw_never, blend_mix, unshaded, shadows_disabled;
uniform vec3 ton = vec3(0.010, 0.013, 0.016);
uniform float koyu = 0.10;
uniform vec4 kahve = vec4(4.66, 8.11, 0.35, 2.60);         // kıraathane camı (x0, x1, y0, y1; garaj yakası): içi sıcak, camı buğulu
uniform vec3 kahve_l = vec3(6.085, 1.87, 1.90);             // sarkan lambası
//ORTAK
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ofs; }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float bn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
vec4 bugu(vec3 v) {      // rgb: camdaki buğunun saçtığı ışık, a: örtüsü. Altta ve köşelerde yoğun, süzülen damla izleri açık
	vec2 u = (dn.xy - kahve.xz) / (kahve.yw - kahve.xz);
	if (dn.z > 3.4 || dn.z < 2.9 || u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) return vec4(0.0);
	float px = abs(fract(u.x * 3.0) - 0.5) * 2.0;
	float n = bn(dn.xy * 3.1) * 0.65 + bn(dn.xy * 9.0) * 0.35;
	float m = smoothstep(0.44, -0.04, u.y + (n - 0.5) * 0.60 - pow(px, 3.0) * 0.20) + 0.22 * smoothstep(0.80, 1.0, px + (n - 0.5) * 0.4);
	float kx = dn.x * 13.0;
	float ko = h21(vec2(floor(kx), 3.0));
	float iz = smoothstep(0.32, 0.10, abs(fract(kx) - 0.5 + 0.22 * (bn(vec2(floor(kx), dn.y * 5.0)) - 0.5))) * step(0.80, ko) * smoothstep(0.62 * fract(ko * 9.0) + 0.1, 0.62 * fract(ko * 9.0) - 0.05, u.y);
	m = clamp(m, 0.0, 1.0) * (1.0 - 0.55 * iz);
	vec3 a = kahve_l - dn;
	float d = length(a - v * min(dot(a, v), 0.0));
	float h = exp(-d * d / 0.030) * 0.55 + exp(-d / 0.42) * 0.42;
	return vec4(vec3(1.0, 0.60, 0.27) * (m * (0.018 + 0.30 * h) + 0.10 * h), clamp(m * 0.30 + 0.06 * h, 0.0, 1.0));
}
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (dot(n, v) < 0.0) n = -n;
	vec2 q = (abs(n.x) > abs(n.z) ? dn.zy : dn.xy) * 42.0;         // damla
	vec2 i = floor(q);
	vec2 f = fract(q) - 0.5 - (vec2(h21(i), h21(i + 7.1)) - 0.5) * 0.6;
	float s = h21(i + 3.7);
	float d = smoothstep(0.30 * s, 0.10 * s, length(f)) * step(0.62, s) * (1.0 - smoothstep(4.0, 9.0, length(VERTEX)));
	n = normalize(n + vec3(f.x, f.y, f.x) * d * 1.6);
	float fr = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	fr = min(fr * 1.5, 0.24);                              // gece karanlık odanın camı koyudur, göğü ve karşı lambayı zayıf taşır
	vec3 c = cevre(dn, reflect(-v, n), 0.004) * fr + lamba_parla(dn, n, v, 0.10, vec3(0.04)).yzw * 0.7;
	float al = clamp(koyu + fr + d * 0.10 + max(c.r, max(c.g, c.b)) * 0.25, 0.0, 1.0);
	float uz = length(VERTEX);
	vec4 bg = bugu(v);
	al = clamp(al + bg.a, 0.0, 1.0);
	c += bg.rgb;
	c = pusla(doy((c + ton * koyu) * isik_guc / al, 1.5), (INV_VIEW_MATRIX[3].xyz - ofs), -v, uz);
	ALBEDO = cik(c);
	ALPHA = al;
	FOG = vec4(0.0);
}
"""

## Islak zemin: asfalt + karo kaldırım + taş bordür; dokular dünyadan izdüşer
const KOD_ZEMIN := """shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_schlick_ggx;
uniform sampler2D as_renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D as_nh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ka_renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ka_nh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D harita : filter_linear_mipmap_anisotropic, repeat_enable;     // R ton, G su yüzeyi
uniform sampler2D catlak : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D is_z : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float is_m = 1.0;
uniform float ayna_guc = 1.0;
uniform vec3 gok_dolgu = vec3(0.194, 0.162, 0.166);
uniform vec4 tmas[6];                       // kaldırımda duran moped, bisiklet, konteyner (x, z, yarı boy, yarı en)
uniform vec4 oto[10];                       // duran arabalar (x, z, yarı boy, yarı en): altlarında temas gölgesi
uniform vec4 delik[8];                      // yola gömülü döküm: (x, z, yarıçap, 0) rögar · (x, z, yarı en, yarı boy) ızgara
//ORTAK
varying vec3 al_l;
varying vec3 nw_l;
varying float kb_l;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ofs; }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
/// arabaların yansıması: her arabanın üç yandan çekilmiş görüntüsü (yn_oto: 2 sütun x 5 sıra; yan 4,4 m, uçlar 2 m, boy 2 m), arabanın kutusuna oturtulur
vec4 oto_oku(int k, float bas, float en, float u, float h, float l) {
	vec2 g = vec2(float(k / 5), float(k % 5));
	float kn = 0.5 * exp2(l) / 160.0 + 0.004;
	vec4 a = textureLod(yn_oto, vec2((g.x + bas + en * clamp(u, kn * 0.4, 1.0 - kn * 0.4)) * 0.5, (g.y + clamp(1.0 - (h + 0.17) / 2.0, kn, 1.0 - kn)) / 5.0), l);
	return vec4(kup(a.rgb) * 4.0 * 1.45, a.a * step(0.0, u) * step(u, 1.0));
}
vec4 oto_yansi(vec3 p, vec3 r, float yay, int k) {
	vec2 d = oto[k].xy - p.xz;
	vec2 rx = vec2(abs(r.x) < 1e-3 ? 1e-3 : r.x, abs(r.z) < 1e-3 ? 1e-3 : r.z);
	vec2 y = vec2(2.10, 0.82);
	vec2 t1 = (d - y * sign(rx)) / rx;                    // kutuya giriş ve çıkış
	vec2 t2 = (d + y * sign(rx)) / rx;
	float tg = max(max(t1.x, t1.y), 0.0);
	float tc = min(t2.x, t2.y);
	float h1 = p.y + r.y * tg;
	if (tc <= tg || h1 > 1.83) return vec4(0.0);
	float yz = oto[k].y < 10.0 ? 1.0 : -1.0;             // çekilen yan: yola bakan
	float q = length(rx);
	float l = log2(1.0 + (yay + 0.003) * max(tg, 0.3) * 80.0);
	vec3 h = p + r * tg;
	vec4 o = vec4(0.0);
	if (tg > 0.0) {
		if (t1.x > t1.y) o = oto_oku(k, r.x < 0.0 ? 0.5238 : 0.7619, 0.2381, 0.5 + (r.x < 0.0 ? -1.0 : 1.0) * (h.z - oto[k].y) / 2.0, h1, l + min(log2(q / abs(rx.x)), 3.0));
		else o = oto_oku(k, 0.0, 0.5238, 0.5 + yz * (h.x - oto[k].x) / 4.4, h1, l + min(log2(q / abs(rx.y)), 3.0));
	}
	float to = d.y / rx.y;                                // kaputun ve bagajın üstünden görünen kabin: gövdenin orta düzleminde
	if (o.a < 0.98 && to > tg && to < tc) {
		h = p + r * to;
		if (h.y > 0.70 && h.y < 1.83) {
			vec4 b = oto_oku(k, 0.0, 0.5238, 0.5 + yz * (h.x - oto[k].x) / 4.4, h.y, l);
			o = vec4(mix(b.rgb, o.rgb, o.a), max(o.a, b.a));
		}
	}
	float alt = smoothstep(0.36, 0.26, h1) * smoothstep(0.08, 0.20, p.y + r.y * tc);      // tamponun altından giren ışın döşemeye çarpar: araba altı koyu, arkadaki vitrin görünmez
	return vec4(mix(vec3(0.0035, 0.0030, 0.0030), o.rgb, o.a), max(o.a, alt));
}
vec2 halka(vec2 p, out float sic) {      // yağmur damlası: iç içe iki üç alçak dalga, genişledikçe söner. sic: çarpma anındaki sıçrama
	vec2 t = vec2(0.0);
	sic = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 2.6 : 4.1) + float(k) * 7.3;
		vec2 i = floor(q);
		float s = h21(i + float(k) * 13.0);
		if (s > 0.72) continue;
		float z = fract(TIME * (0.75 + 0.5 * s) + s * 7.0);
		vec2 e = fract(q) - 0.5 - (vec2(h21(i + 3.1), h21(i + 9.7)) - 0.5) * 0.44;
		float d = length(e);
		float u = (d - 0.03 - z * (0.20 + 0.26 * fract(s * 11.0))) / (0.042 + 0.026 * z);
		t += e / max(d, 1e-3) * sin(u * 3.0) * exp(-u * u) * (1.0 - z) * (1.0 - z) * smoothstep(0.0, 0.08, z) * (0.35 + 0.90 * fract(s * 23.0));      // kimi halka belli belirsiz
		sic += exp(-d * d * 1100.0) * smoothstep(0.10, 0.0, z);
	}
	return t;
}
vec2 yol(vec2 p) {                   // sokak koordinatı: kıvrılan uçlarda da (boyuna, enine)
	bool sag = p.x > 56.0;
	if (!sag && p.x > -56.0) return p;
	if (!sag) p = vec2(-p.x, 20.7 - p.y);
	vec2 d = vec2(p.x - 56.0, 35.95 - p.y);
	float a = atan(d.x, d.y);
	return vec2(56.0 + a * 26.0, 35.95 - length(d));
}
void fragment() {
	vec2 p = dn.xz;
	vec2 s = yol(p);
	float uz = length(VERTEX);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float tur = COLOR.r;
	bool kar = tur > 0.25 && tur < 0.75;
	bool tas = tur > 0.75;
	float yaka = 0.0;                    // rögarın çevresindeki onarım halkası ve suyu
	float yakas = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 q = p - delik[i].xy;
		if (delik[i].w > 0.0) {
			if (abs(q.x) < delik[i].z && abs(q.y) < delik[i].w) discard;
		} else if (delik[i].z > 0.0) {
			float d = length(q);
			if (d < delik[i].z) discard;
			yaka = max(yaka, 1.0 - smoothstep(0.60, 0.70, d + 0.03 * sin(atan(q.y, q.x) * 5.0 + float(i))));
			yakas = max(yakas, exp(-pow((d - delik[i].z - 0.012) / 0.022, 2.0)));
		}
	}
	vec2 hu = vec2((s.x + 40.0) / 80.0, clamp((s.y - 3.2) / 14.375, 0.002, 0.998));
	vec3 h = texture(harita, hu).rgb;
	bool uc = abs(p.x) > 39.0;                                      // harita döner; uçlarda su yok sayılır
	vec3 gn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 a;
	vec3 nh;
	vec2 eg = vec2(0.0);                 // karonun kendi eğimi: hiçbiri tam terazide değil, her biri başka yeri yansıtır
	float tk = 0.0;                      // karonun su tutması
	if (kar) {
		vec2 u = (s - vec2(0.0, s.y > 10.0 ? 15.15 : 3.2)) / vec2(2.4, 2.4);
		a = dog(texture(ka_renk, u).rgb);
		nh = texture(ka_nh, u).rgb;
		vec2 kn = floor(u * 6.0);
		a *= 0.72 + 0.42 * h21(kn + 0.5) * mix(1.0, 0.5, smoothstep(10.0, 25.0, uz));       // döşenen dokunun tekrarı kırılsın
		eg = (vec2(h21(kn + 8.2), h21(kn + 5.5)) - 0.5) * vec2(0.050, 0.044);
		tk = h21(kn + 3.9) - 0.5;
		float bd = p.y > 10.0 ? p.y - 15.145 : 4.755 - p.y;          // bordürle karo arasındaki derz
		float bk = max(fwidth(bd), 0.001);
		a *= 1.0 - 0.80 * clamp(0.010 / bk, 0.0, 1.0) * (1.0 - smoothstep(0.004, 0.006 + bk, abs(bd - 0.004)));
	} else {
		vec3 ga = tas ? abs(gn) : vec3(0.0, 1.0, 0.0);
		vec2 pk = ga.y > 0.7 ? p : (ga.z > ga.x ? vec2(p.x, dn.y) : vec2(p.y, dn.y));      // bordürün yan yüzü düşeyden izdüşer
		vec2 u = pk / (tas ? 1.3 : 2.0);
		vec2 u2 = vec2(pk.x * 0.8 - pk.y * 0.6, pk.x * 0.6 + pk.y * 0.8) / (tas ? 1.7 : 2.3) + 0.37;
		float m = smoothstep(0.47, 0.53, texture(harita, hu * vec2(5.0, 1.0) + vec2(0.31, 0.0)).r);
		a = dog(mix(texture(as_renk, u).rgb, texture(as_renk, u2).rgb, m));
		if (!tas) a = mix(a, dog(mix(textureLod(as_renk, u, 4.5).rgb, textureLod(as_renk, u2, 4.5).rgb, m)), mix(0.76, 0.50, smoothstep(4.5, 8.5, uz)));      // ıslakta taşların rengi birbirine yaklaşır
		nh = mix(texture(as_nh, u).rgb, texture(as_nh, u2).rgb, m);
		if (tas) {
			a = mix(a, dog(textureLod(as_renk, u, 6.0).rgb), 0.62);
			a = (a * 2.1 + 0.030) * (0.72 + 0.50 * h21(vec2(floor(p.x), p.y > 10.0 ? 1.0 : 0.0)));
			if (p.y < 10.0) a *= 1.0 + 0.90 * smoothstep(0.70, 0.92, gn.y) * smoothstep(4.0, 2.4, abs(p.x));      // tamirhanenin ağzında bordürün aşınmış üst yüzü: kaldırımla yol ayrı düzlem okunur
		}
	}
	float kc = 0.0;                      // kırık karolar: iki dallı ince çatlak, parçalar farklı ton
	if (kar) {
		vec2 q = (s - vec2(0.0, s.y > 10.0 ? 15.15 : 3.2)) / 0.4;
		vec2 kn = floor(q);
		vec2 f = fract(q) - 0.5;
		if (h21(kn + 2.7) > 0.90) {
			vec2 c = (vec2(h21(kn + 1.3), h21(kn + 6.1)) - 0.5) * 0.5;
			float t = h21(kn + 4.4) * 6.283;
			vec2 n1 = vec2(cos(t), sin(t));
			vec2 n2 = vec2(cos(t + 1.9), sin(t + 1.9));
			float dl = (nh.b - 0.5) * 0.05 + sin(dot(f, vec2(-n1.y, n1.x)) * 19.0 + t) * 0.013;
			float e1 = dot(f - c, n1) + dl;
			float e2 = dot(f - c, n2) - dl;
			float d = (e1 > 0.0 ? min(abs(e1), abs(e2)) : abs(e1)) * 0.4;
			float ek = 0.0026 + 0.8 * fwidth(d);                   // uzakta incelip noktalanmasın: genişler ve solar
			kc = (1.0 - smoothstep(0.0, ek * 1.5, d)) * clamp(0.0038 / ek, 0.0, 1.0);
			kc *= 1.0 - smoothstep(7.0, 16.0, uz);
			a *= (e1 > 0.0 ? (e2 > 0.0 ? 0.86 : 1.10) : 0.97) * (1.0 - 0.80 * kc);
		}
	}
	bool yl = tur < 0.25;
	float ykn = yl ? 1.0 - smoothstep(4.5, 8.5, uz) : 0.0;           // yakın asfalt: tane yatışır, ıslak yüz okunur
	a *= clamp(yl ? 1.0 + 2.9 * (h.r - 0.5) : 0.30 + 1.40 * h.r, 0.3, 2.0);
	float blg = texture(harita, vec2(p.x * 0.043 + 0.17, p.y * 0.061 + 0.4)).r + 0.6 * (texture(harita, vec2(p.x * 0.021 + 0.63, p.y * 0.034 + 0.1)).r - 0.5);
	float kum = 0.0;                     // bordür dibi: suyun sürüklediği kum ve toz
	float ct = 0.0;                      // çatlak ve yama derzi: 8 mm'lik kaplama haritası (R yarık, G ufalanmış açık kenar, B katran derz)
	float lst = 0.0;                     // lastik izi
	if (yl) {
		float kd = min(abs(s.y - 4.98), abs(s.y - 15.02));
		float kn2 = texture(harita, vec2(s.x * 0.19, s.y * 0.35 + 0.2)).r + (nh.b - 0.5) * 0.35;
		kum = smoothstep(0.62, 0.05, kd + (kn2 - 0.5) * 1.3) * smoothstep(0.34, 0.62, kn2) * (0.65 + 0.35 * (1.0 - nh.b));
		a = mix(a, vec3(0.044, 0.037, 0.027) * (0.6 + 0.8 * nh.b), kum * 0.60);
		float by = max(h.b - 0.53, 0.0) * 2.1;                       // park çizgisi: taşların tepesinden aşınmış, çukurda kalmış boya
		by *= smoothstep(0.86, 0.42, nh.b + (blg - 0.5) * 0.5);
		a = mix(a, vec3(0.210, 0.203, 0.185) * (0.75 + 0.5 * nh.b), clamp(by, 0.0, 1.0) * 0.80);
		lst = clamp((0.47 - h.b) * 2.1, 0.0, 1.0);
		a *= 1.0 - 0.72 * lst;
		vec2 cv = vec2((p.x + 14.0) / 32.0, (p.y - 4.95) / 10.1);
		vec3 ck = cv.x > 0.0 && cv.x < 1.0 && cv.y > 0.0 && cv.y < 1.0 ? texture(catlak, cv).rgb : vec3(0.0);
		ct = clamp(ck.r * 1.5 + (nh.b - 0.5) * 0.7 * ck.r, 0.0, 1.0);
		a *= 1.0 + 0.30 * ck.g * (1.0 - ct);
		a = mix(a, vec3(0.007, 0.007, 0.0075), ck.b * 0.62);
		a *= 1.0 - 0.85 * ct;
		a = mix(a, a * 0.46 + 0.001, yaka);
	}
	// Su: harita derinliği santimetre olarak verir (yükselti alanından). Kıyı bir çizgi değildir: film inceldikçe taneler baş verir, çevresi ıslak kalır.
	float solma = 1.0 - 0.90 * smoothstep(3.0, 15.0, uz);         // ince kabartma uzakta söner, payı pürüze geçer
	float drn = uc || tas ? -2.0 : (h.g - 0.5) * 4.0;
	float kiy = (texture(harita, p * vec2(0.37, 0.61) + vec2(0.21, 0.55)).r - 0.5) * 2.2 + (texture(harita, p.yx * vec2(1.13, 0.83) + vec2(0.74, 0.12)).r - 0.5) * 1.3;
	kiy = min(kiy, 0.0) + max(kiy, 0.0) * mix(0.12, 1.0, smoothstep(-0.25, 0.25, drn));      // gürültü suyu oyar, kuru yerde yeni leke açmaz
	drn += kiy * (kar ? 0.4 : 1.0) * smoothstep(1.9, 0.3, abs(drn));      // kıyı girintili çıkıntılı: koylar, diller, adacıklar
	float dt = drn + (0.46 - nh.b) * (kar ? 0.26 : 0.62) * solma + (kar ? kc * 0.10 : ct * 0.25) + 0.25 * yakas - 0.2 * yaka;
	float yum = 0.022 * uz;
	float w = tas ? 0.0 : smoothstep((kar ? -0.10 : -0.34) - yum, (kar ? 0.40 : 0.92) + yum, dt);      // su
	float yari = smoothstep(-1.55, 0.10, drn) * (kar ? 0.9 : 1.0);     // kıyıda suyu emmiş koyu, parlak kuşak
	float tek = yl ? exp(-pow((min(abs(abs(s.y - 7.4) - 0.75), abs(abs(s.y - 12.5) - 0.75)) + (blg - 0.36) * 0.35) / 0.24, 2.0)) : 0.0;      // tekerlek izi: aşınmış, film tutar
	float nem = yl ? clamp(0.54 + (blg - 0.36) * 2.8 + tek * 0.30, 0.12, 1.0) * (1.0 - 0.4 * kum) : clamp(0.80 + (blg - 0.36) * 1.6 + tk * 0.45, 0.30, 1.0) * (1.0 - 0.5 * kum);     // geri kalan yer: bölge bölge nemli
	float isl = max(nem, yari);
	float flm = yl ? smoothstep(0.40, 0.56, blg + tek * 0.07) * (1.0 - kum) : 0.0;      // geniş, sakin su filmi: taneleri örter
	vec2 tan_ = (nh.rg * 2.0 - 1.0) * solma * (yl ? 0.44 * (1.0 - 0.45 * ykn) * (1.0 - 0.60 * flm) : 1.0);
	a *= mix(1.0, yl ? 0.52 : 0.40, isl) * mix(1.0, 0.74, yari);
	float yag = 0.0;                     // tamirhanenin önünde motor yağı: siyah-kahve, ıslakta ince gökkuşağı
	vec3 film = vec3(0.0);
	if (kar) {
		float yn1 = texture(harita, p * vec2(0.21, 0.83) + vec2(0.13, 0.41)).r - 0.5;
		float yn2 = texture(harita, p * vec2(0.57, 1.9) + vec2(0.61, 0.07)).r - 0.5;
		float yd = length((p - vec2(-0.92, 4.08)) / vec2(0.25, 0.17)) + yn1 * 1.5 + yn2 * 0.45;      // ana leke: kenarı taşa emilerek söner
		float dm = 9.0;                                          // çevresinde tek tek damlalar
		for (int i = 0; i < 9; i++) {                            // içeriden yola doğru damlayan iz
			float f = float(i);
			dm = min(dm, length((p - vec2(-0.92 + 0.10 * sin(f * 2.4) + 0.02 * f, 3.52 + f * 0.155)) * vec2(1.0, 0.8)) / (0.012 + 0.034 * fract(f * 0.618)));
		}
		yag = max(1.0 - smoothstep(0.10, 1.15, yd), (1.0 - smoothstep(0.55, 1.10, dm)) * 0.8);
		a = mix(a, vec3(0.017, 0.0125, 0.0095), yag * 0.84);
		float kal = yd + yn2 * 0.16;                            // film ortadan kenara incelir: altın → mor → çelik mavisi, dar bir halkada
		film = mix(mix(vec3(1.0, 0.66, 0.30), vec3(0.66, 0.30, 0.52), smoothstep(0.45, 0.64, kal)), vec3(0.28, 0.44, 0.72), smoothstep(0.64, 0.86, kal)) * smoothstep(0.32, 0.58, kal) * (1.0 - smoothstep(0.78, 1.05, kal));
		isl = max(isl, yag);
	}
	float sic = 0.0;
	vec2 hl = halka(p, sic) * (1.0 - smoothstep(4.0, 10.0, uz));
	vec2 dal = 0.0028 * vec2(sin(p.x * 1.1 + p.y * 1.9 + TIME * 0.50) + 0.6 * sin(p.x * 2.7 - p.y * 1.3 + TIME * 0.72), sin(p.y * 1.4 - p.x * 0.8 + TIME * 0.43) + 0.6 * sin(p.y * 2.9 + p.x * 2.1 - TIME * 0.61));      // geniş, yumuşak dalga: harfi koparmaz
	float ol = yl ? 1.0 - smoothstep(0.12, 0.20, min(abs(s.y - 5.045), abs(s.y - 14.915))) : 0.0;     // oluk: bordür dibinde akan su
	if (ol > 0.0) dal += ol * (vec2(texture(harita, vec2(s.x * 0.055 - TIME * 0.012, s.y * 1.9)).r, texture(harita, vec2(s.x * 0.090 - TIME * 0.019 + 0.4, s.y * 2.7)).r) - 0.5) * 0.24;
	vec2 se = hl * 0.020 + dal * 0.62;
	vec3 ns = normalize(vec3(se.x, 1.0, se.y));                     // suyun yüzü
	vec3 nt = normalize(vec3(tan_.x, 1.0, tan_.y));                 // tanenin yüzü
	vec3 ny = normalize(vec3(eg.x + tan_.x * (kar ? 0.62 : 0.34) + hl.x * 0.07 * yari, 1.0, eg.y + tan_.y * (kar ? 0.62 : 0.34) + hl.y * 0.07 * yari));      // tanelerin ortak yüzü (geniş leke)
	float kbl = kar ? mix(0.44, 0.17, isl) : mix(0.50, 0.25, isl);
	float kns = 0.0;                     // bordürün üst köşesi: yuvarlanmış, aşınmış, ıslak
	float cent = 0.0;
	if (tas) {
		float yz = p.y > 10.0 ? 1.0 : -1.0;                           // -1: garajın yakası (taşın yola bakan yüzü +z)
		vec2 ko = vec2((p.y > 10.0 ? p.y - 14.92 : 4.98 - p.y), -0.030 - dn.y);
		float gr = texture(harita, vec2(p.x * 0.31, 0.3 + yz * 0.1)).r - 0.5;
		float gr2 = texture(harita, vec2(p.x * 1.1 + 0.2, 0.7 + yz * 0.1)).r - 0.5;
		float du = length(max(ko, 0.0)) + gr * 0.030 + gr2 * 0.016 + (nh.b - 0.5) * 0.008;
		kns = abs(p.x) < 56.0 ? 1.0 - smoothstep(0.012, 0.030 + 0.0015 * uz, du) : 0.0;
		cent = abs(p.x) < 56.0 ? smoothstep(0.17, 0.24, gr + 0.7 * gr2) * (1.0 - smoothstep(0.03, 0.055, length(max(ko, 0.0)))) : 0.0;      // kopmuş köşe
		vec3 kk = normalize(vec3(gr2 * 0.6, 1.0, -yz * 0.95));
		nt = normalize(mix(gn, kk, kns * 0.85) + vec3(tan_.x, 0.0, tan_.y) * 0.5 + vec3(gr2, 0.0, gr) * cent * 2.0);
		ny = normalize(mix(gn, kk, kns * 0.85) + vec3(tan_.x, 0.0, tan_.y) * 0.22);
		ns = ny;
		a *= (1.0 + (yz < 0.0 ? 1.9 : 1.25) * kns) * (1.0 - 0.45 * cent);
		float dibi = 1.0 - smoothstep(0.012, 0.055, dn.y + 0.187 + gr * 0.05);                                  // taşın dibindeki koyu su hattı
		float us = smoothstep(0.6, 0.9, gn.y);
		a *= 1.0 - 0.72 * dibi * (1.0 - us);
		isl = clamp(0.45 + (blg - 0.4) * 1.2, 0.2, 0.9);
		kbl = mix(mix(0.50, 0.30, isl), mix(0.24, 0.46, smoothstep(4.0, 13.0, uz)), max(kns, dibi));      // uzakta köşe parıltısı nokta nokta dökülmesin
		a *= mix(1.0, 0.60, isl);
	}
	kbl = sqrt(kbl * kbl * (1.0 - 0.35 * flm) * (1.0 - 0.20 * ykn) + (1.0 - solma) * 0.020);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(ny, ns, w)), 0.0)).xyz);
	// Işık: pişmiş dünya haritası; kıvrılan uçlarda lambalardan
	vec4 lp = lamba_parla(dn, normalize(mix(ny, ns, w)), v, mix(kbl, 0.17, w), vec3(0.028));
	vec3 L = kup(texture(is_z, vec2((p.x + 48.0) / 96.0, clamp((p.y - 2.9) / 15.0, 0.002, 0.998))).rgb) * is_m;
	float gor = clamp(L.r / max(lp.x * lmb_renk.r, 0.03) * 1.3 - 0.12, 0.0, 1.0);
	float dis = smoothstep(44.0, 47.5, abs(p.x));
	L = mix(L, lp.x * lmb_renk * 0.8 + vec3(0.020, 0.026, 0.050), dis);
	gor = mix(gor, 0.9, dis);
	if (!tas) L *= mix(1.0, clamp(dot(nt, normalize(vec3(0.0, 1.0, 0.0) + v * 0.15)), 0.0, 1.0) * 1.08, 0.9);
	L = serin(L) + vec3(0.0105, 0.0112, 0.0145);
	vec3 gi = garaj_isigi(dn, mix(nt, vec3(0.0, 1.0, 0.0), tas ? 0.0 : 0.5));
	L += gi;
	if (yolcu.w > 0.0) {                 // yolcunun ayak dibi ve lambalardan düşen gölgesi
		vec3 yy = yolcu_yer();
		vec2 q = p - yy.xz;
		if (dot(q, q) < 90.0 && yy.y > -1.0) {
			for (int i = 0; i < 11; i++) {
				vec2 e = yy.xz - lmb[i].xz;
				float ul = length(e);
				e /= max(ul, 0.1);
				float ile = dot(q, e);
				if (ile <= 0.0 || ul > 16.0) continue;
				float yk = lmb[i].y * ile / (ul + ile);
				vec3 dl = lmb[i].xyz - dn;
				float dd = dot(dl, dl);
				float pay = clamp(33.4 * lmb[i].w * dl.y / (dd * sqrt(dd)) / PI_ / max(lp.x, 0.001), 0.0, 1.0);
				float yb = 0.02 + 0.045 * ile;
				L *= 1.0 - 0.82 * pay * (1.0 - smoothstep(-yb, yb, yolcu_bicim((q.x * e.y - q.y * e.x) * (1.0 - yk / 5.0), yk)));
			}
			L *= 1.0 - 0.62 * (1.0 - smoothstep(0.06, 0.46, length(q * vec2(0.9, 1.25))));
		}
	}
	float gl = 0.0;                      // araba altı: temas gölgesi
	for (int i = 0; i < 10; i++) {
		vec2 q = abs(p - oto[i].xy) - oto[i].zw + 0.30;
		gl = max(gl, step(0.1, oto[i].z) * (1.0 - smoothstep(-0.42, 0.30, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.30)));
	}
	if (yl) {      // bulutlu şehir göğünden gelen dolaylı ışık: iki lambanın ortası kapkara kalmaz, lambanın altı koyu ve ıslak kalır
		float kr = 1.0 - smoothstep(0.17, 0.40, L.r);
		L = L * (1.0 + 0.35 * kr) + gok_dolgu * mix(0.22, 1.24, kr) * smoothstep(0.02, 0.10, L.r);
	}
	L *= 1.0 - 0.84 * gl;
	if (kar) {                           // moped, bisiklet, konteyner: tekerin ve ayağın dibindeki temas gölgesi
		float g2 = 0.0;
		for (int i = 0; i < 6; i++) {
			if (tmas[i].z < 0.01) continue;
			vec2 q = max(abs(p - tmas[i].xy) - tmas[i].zw, 0.0);
			g2 = max(g2, exp(-dot(q, q) / 0.0065));
		}
		L *= 1.0 - 0.62 * g2;
	}
	if (yl) L *= 1.0 - 0.60 * exp(-max(min(s.y - 4.95, 15.05 - s.y), 0.0) / 0.055);      // bordür dibinde kesintisiz temas gölgesi
	float dz = 0.0;                      // bordür taşlarının derzi
	if (tas) {
		dz = 1.0 - smoothstep(0.006, 0.016, abs(fract(p.x + 0.5) - 0.5));
		L *= 1.0 - 0.50 * dz;
	}
	float der = smoothstep(0.0, 0.8, drn);
	vec3 dip = a * mix(vec3(1.0), mix(vec3(0.66, 0.68, 0.70), vec3(0.26, 0.28, 0.30), der), w);      // sığ su: dibi görünür
	vec3 mat_ = (dip + 0.022 * sic * isl * (1.0 - smoothstep(5.0, 13.0, uz))) * L;
	// Yansıma: nemli yüzeyde ışık bakış yönünde uzar (yedi örnek) ve tanelerde kırılır; durgun suda tek ve net
	vec3 nr = normalize(mix(ny, ns, w));
	vec3 vy = normalize(vec3(v.x, 0.0, v.z) + 1e-4);
	float ac = mix(mix(kar ? kbl * kbl * 1.25 : mix(0.190, 0.085, isl) * (1.0 - 0.45 * flm), 0.040, yari * yari * 0.85), 0.0026, w);      // kıyıya yaklaştıkça yansıma toplanır
	float f0 = mix(0.026, 0.080, w);
	float ft = mix(mix(kar ? 0.26 : 0.45, kar ? 0.86 : 1.05, isl) + 0.20 * yari, 1.0, w);                   // pürüzlü yüzün sıyırma parlaması suyunkinden zayıf
	vec3 y = vec3(0.0);
	float tw = 0.0;
	int k1 = -1;                         // yansıma yönündeki en yakın iki araba
	int k2 = -1;
	{
		vec2 e = normalize(reflect(-v, nr).xz + vec2(1e-4, 0.0));
		float d1 = 26.0;
		float d2 = 26.0;
		for (int i = 0; i < 10; i++) {
			if (oto[i].z < 0.1) continue;
			vec2 m = oto[i].xy - p;
			float t = dot(m, e);
			if (abs(m.x * e.y - m.y * e.x) > 2.9 || t < -1.0 || t > 26.0) continue;
			if (t < d1) {
				d2 = d1;
				k2 = k1;
				d1 = t;
				k1 = i;
			} else if (t < d2) {
				d2 = t;
				k2 = i;
			}
		}
	}
	for (int i = -3; i <= 3; i++) {
		float t = float(i) * 0.58;
		float ag = exp(-t * t * 0.75);
		vec3 ni = normalize(nr + vy * t * ac);
		vec3 r = reflect(-v, ni);
		r.y = max(abs(r.y), 0.004);
		float f = f0 + (ft - f0) * pow(1.0 - clamp(dot(ni, v), 0.0, 1.0), 5.0);
		r = normalize(r);
		float yy = max(mix(0.0022, -0.0022, w) + ac * 0.40, 0.0003);
		vec3 cv2 = yolcu_yansi(cevre(dn + vec3(0.0, 0.01, 0.0), r, yy), dn, r, yy);
		if (k2 >= 0) {
			vec4 ot2 = oto_yansi(dn, r, yy, k2);
			cv2 = mix(cv2, ot2.rgb, ot2.a);
		}
		if (k1 >= 0) {
			vec4 ot1 = oto_yansi(dn, r, yy, k1);
			cv2 = mix(cv2, ot1.rgb, ot1.a);
		}
		y += doy(cv2 * f, 0.40) * ag;
		tw += ag;
	}
	y /= tw;
	if (yl) y.r -= (1.0 - w) * smoothstep(0.50, 0.85, y.b / max(y.g, 1e-4)) * max(y.r - 1.30 * y.g, 0.0) * 0.65;      // kızıl kepenklerin rengi ıslak asfaltı pembeye boyamaz
	y = mix(y, (0.0030 + 0.040 * film * (0.25 + 0.75 * smoothstep(0.35, 0.65, nh.b))) * (L + 0.02), yag * 0.85 * (1.0 - w));      // yağ filmi: tabelaların rengini taşımaz, kendi ince gökkuşağı var
	y = mix(y, y * mix(0.98, 0.86, smoothstep(0.30, 0.72, v.y)) * mix(1.0, 0.84 + 0.32 * nh.b, smoothstep(0.30, 0.70, v.y)) / (1.0 + max(max(y.r, y.g), y.b) / 0.26) + vec3(0.0013, 0.0014, 0.0021), w);       // durgun suda parlak tabela kısılır, harfi kalır (kaynağın yarısı)
	float em = max(min(y.r, y.b) - y.g, 0.0) * (1.0 - 0.55 * w);     // pusun eflatunu asfaltta toplanmasın: yol nötr
	y -= vec3(em * 0.85, 0.0, em * 0.62);
	float ory = mix(0.95, 1.0, w) * mix(yl ? 0.88 : 0.45, 1.0, clamp(L.r * 5.0 + L.b * 3.0, 0.0, 1.0)) * (1.0 - 0.92 * gl) * (1.0 - 0.45 * dz);
	ory *= mix(yl ? 1.60 : (kar ? 1.60 : 1.0), 1.0, w) * mix(yl ? 0.74 + 0.46 * nh.b : 1.0, 1.0, max(max(w, 1.0 - solma), max(ykn * 0.5, flm * 0.7)));      // tanelerin arası yansıtmaz
	vec3 lk = lp.yzw * mix(yl ? 0.72 + 0.48 * nh.b : 1.0, 1.0, max(max(w, 1.0 - solma), max(ykn * 0.5, flm * 0.7))) * mix(0.62, 0.42, w);
	float yk = 1.0 - smoothstep(4.0, 11.0, uz);                       // yakında her tanede bir ışık noktası
	if (yk * (1.0 - w) > 0.01) lk += lamba_parla(dn, nt, v, 0.17, vec3(0.045)).yzw * yk * (1.0 - w) * mix(0.08, 0.22, isl) * (1.0 - 0.6 * max(ykn, flm)) * smoothstep(0.30, 0.70, nh.b + (tas ? 0.3 : 0.0));      // tek tek parlayan kum olmasın
	if (w > 0.01) lk += lamba_parla(dn, ns, v, 0.075, vec3(0.03)).yzw * w;
	vec3 c = (mat_ + (y * ory + doy(lk * gor * 0.68, 0.36) * (1.0 - 0.95 * gl)) * ayna_guc) * isik_guc;
	c = pusla(doy(c, 1.4), (INV_VIEW_MATRIX[3].xyz - ofs), -v, uz);
	al_l = dip;
	ALBEDO = cik(dip);
	EMISSION = cik(c);
	ROUGHNESS = max(mix(kbl, 0.10, w), 0.12);
	METALLIC = 0.0;
	SPECULAR = 0.4;
	FOG = vec4(0.0);
}
"""

## Gök kubbesi: lacivert, alçak bulut; ufka doğru şehrin turuncu yansıması
## Yolcu (kisi.glb): köşe rengi boya, UV.x bacak (0,5 / 1; 0,1 şemsiye bezi), UV.y açıklık. Yürüyüş köşe gölgelendiricisinde: kalça ve diz döner, basan ayak yerinde kalır.
const KOD_YOLCU := """shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, unshaded, shadows_disabled;
varying vec3 nd;
varying vec3 mp;
//ORTAK
void vertex() {
	vec3 y = yolcu_yer();
	float f = y.x * 5.66;                    // adım boyu 0,555 m
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	mp = p;
	if (UV.x > 0.25) {
		p.zx *= mix(vec2(1.0), vec2(0.62, 0.74), smoothstep(0.50, 0.74, p.y));      // uyluk bezin içinde kalır
		float g = f + (UV.x > 0.75 ? PI_ : 0.0);
		float dz = 0.95 * pow(max(cos(g), 0.0), 1.4) * smoothstep(0.56, 0.44, p.y);
		float k = cos(dz);
		float s = sin(dz);
		vec2 q = vec2(0.50 - p.y, p.z - 0.012);
		q = vec2(q.x * k + q.y * s, q.y * k - q.x * s);
		p.yz = vec2(0.50 - q.x, q.y + 0.012);
		n.yz = vec2(n.y * k - n.z * s, n.z * k + n.y * s);
		float ka = 0.30 * sin(g) * smoothstep(0.98, 0.86, mp.y);
		k = cos(ka);
		s = sin(ka);
		q = vec2(0.92 - p.y, p.z);
		q = vec2(q.x * k - q.y * s, q.y * k + q.x * s);
		p.yz = vec2(0.92 - q.x, q.y);
		n.yz = vec2(n.y * k + n.z * s, n.z * k - n.y * s);
	} else {
		float et = smoothstep(1.02, 0.60, p.y);
		p.z *= 1.0 + 0.52 * smoothstep(1.08, 0.80, p.y) * abs(sin(f));            // pardösünün eteği adımla açılır: bacak bezden çıkmaz
		p.z += 0.022 * sin(f * 2.0 + 0.6) * et + (p.x < -0.19 ? 0.045 * sin(f) * smoothstep(1.30, 0.70, p.y) : 0.0);
		p.x += 0.012 * sin(f) * (0.4 + 0.6 * et);
	}
	p.y -= 0.90 * (1.0 - cos(0.30 * abs(sin(f))));
	VERTEX = vec3(p.z, p.y, -p.x) + y;
	nd = vec3(n.z, n.y, -n.x);
	NORMAL = nd;
	dn = VERTEX;
}
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize(nd);
	bool bez = UV.x > 0.05 && UV.x < 0.2;
	if (bez && dot(n, v) < 0.0) n = -n;
	n = normalize(n - v * min(dot(n, v) - 0.02, 0.0));      // kenarda geriye dönen normal öne çekilir: siluet benek benek olmaz
	vec3 a = COLOR.rgb * boy;
	float kaba = bez ? 0.34 : 0.50;
	vec4 lp = lamba_parla(dn, n, v, kaba, vec3(0.04));
	bool sap = !bez && abs(COLOR.r - COLOR.b) < 0.05 && COLOR.g > 0.10;      // şemsiyenin çelik sapı: ince olduğundan pırıltısı nokta nokta dökülür
	float go = bez ? 1.0 : sap ? 0.25 : mix(1.0, 0.45, smoothstep(1.05, 1.60, mp.y));      // şemsiyenin gölgesi omuza düşer
	vec3 L = lp.x * lmb_renk * 0.75 * go;
	if (bez) L += lamba_parla(dn, -n, v, 0.5, vec3(0.0)).x * lmb_renk * 0.30;      // bez, arkasındaki lambayı geçirir
	vec3 cn = cevre(dn, normalize(n + vec3(0.0, 0.10, 0.001)), 0.30) + 0.5 * cevre(dn, normalize(vec3(n.x, 0.35, -n.z)), 0.45);
	L += cn * 1.5 + vec3(0.062, 0.046, 0.044) * (0.75 + 0.25 * n.y) + vec3(0.050, 0.026, 0.012) * max(-n.y, 0.0);      // karşı cepheler, gök ve ıslak yolun sekmesi
	float ka = mix(0.25, 1.0, UV.y);
	float fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	vec3 dl = lmb[1].xyz - dn;               // yürüdüğü yöndeki lamba: omuzda, kolda ve şemsiyenin kenarında ince sıcak çizgi
	float ul = length(dl);
	float kn = smoothstep(0.62, 0.18, dot(n, v)) * smoothstep(-0.25, 0.55, dot(n, dl) / ul) * clamp(9.0 / ul, 0.0, 1.0);
	vec3 vt = vec3(1.0, 0.72, 0.42) * exp(-pow((dn.x + 3.4) / 2.6, 2.0)) + vec3(0.62, 0.80, 0.86) * exp(-pow((dn.x - 14.6) / 3.4, 2.0));      // bakkalın ve eczanenin vitrini arkadan vurur
	L += vt * (0.10 + 0.55 * max(n.z, 0.0));
	vec3 c = a * L * ka + a * lmb_renk * vec3(1.0, 1.25, 1.8) * kn * 0.34 + vt * a * smoothstep(0.62, 0.18, dot(n, v)) * smoothstep(-0.5, 0.4, n.z) * 0.26 + (doy(cevre(dn, reflect(-v, n), 0.16), 0.22) * (0.035 + 0.55 * fr) + doy(lp.yzw * go * 0.5, 0.10)) * mix(ka, 1.0, 0.25) * (sap ? 0.15 : 1.0);
	ALBEDO = cik(pusla(doy(c * isik_guc, 1.4), (INV_VIEW_MATRIX[3].xyz - ofs), -v, length(VERTEX)));
	FOG = vec4(0.0);
}
"""
const KOD_GOK := """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never;
//ORTAK
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ofs; }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float gur(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float t = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		t += a * gur(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 7.1;
		a *= 0.5;
	}
	return t;
}
void fragment() {
	vec3 kam = (INV_VIEW_MATRIX[3].xyz - ofs);
	vec3 r = normalize(dn - kam);
	vec3 c = gok(r);
	if (r.y > 0.0) {
		vec2 q = r.xz / (r.y + 0.16) * 0.9 + vec2(TIME * 0.0016, 0.0);
		float b = fbm(q + 0.6 * fbm(q * 0.7));
		float k = smoothstep(0.38, 0.62, b);
		float ince = fbm(q * 2.3 + b);
		vec3 bul = mix(vec3(0.026, 0.028, 0.050), vec3(0.128, 0.083, 0.068), exp(-r.y * 2.6)) * (0.30 + 1.25 * smoothstep(0.25, 0.70, ince));
		c = mix(c, bul, k * 0.85 * smoothstep(0.0, 0.12, r.y));
	}
	c += lamba_pusu(kam, r, 90.0) * 0.8;
	c *= mix(0.05, 1.0, smoothstep(-0.10, -0.02, r.y));       // ufkun altı: bina aralarından ve eşik altından pus rengi sızmasın
	ALBEDO = cik(c);
	FOG = vec4(0.0);
}
"""
static var _shd := {}


static func _sh(ad: String) -> Shader:
	if not _shd.has(ad):
		var s := Shader.new()
		var k: String = {"nesne": KOD_NESNE, "cam": KOD_CAM, "zemin": KOD_ZEMIN, "gok": KOD_GOK, "yolcu": KOD_YOLCU.replace("//ORTAK", "uniform float boy = 1.0;\n//ORTAK"), "kepenk": KOD_NESNE.replace("	vec3 o = texture(orm, UV).rgb;", "	if (dn.y > 2.49) discard;\n	vec3 o = texture(orm, UV).rgb;"), "yaprak": KOD_NESNE.replace("cull_back", "cull_disabled").replace("\tNORMAL = n;", "\tif (!FRONT_FACING) { n = -n; ns = -ns; }\n\tNORMAL = n;")}[ad]
		s.code = k.replace("//ORTAK", KOD_ORTAK.replace("//RENK", MM.KOD_RENK))
		_shd[ad] = s
	return _shd[ad]


static func _yol(ad: String) -> Resource:
	var y := MM.KOK + YER + "/" + ad
	LoadingScreen.nabiz("dosya " + ad)
	return load(y) if ResourceLoader.exists(y) else null


static func _mal(tur: String, ort: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = _sh(tur)
	for k: String in ort:
		s.set_shader_parameter(k, ort[k])
	return s


## Şemsiyeli yolcunun saati. Eskiden yeri gölgelendiricinin TIME'ı ile, başlangıcı bilgisayarın saatiyle hesaplanıyordu; TIME
## saatte bir başa döndüğü için bir saatten uzun oyunda yolcu yolun ortasında birden kayboluyordu
class Yurutucu extends Node:
	var mal: Array[ShaderMaterial] = []
	var tur := 1.0
	var t := 0.0

	func _process(delta: float) -> void:
		t = fmod(t + delta, tur)
		for m in mal:
			m.set_shader_parameter("yolcu_sure", t)


static func _ortam(j: Dictionary, sec: Dictionary) -> Dictionary:
	var lb: Array[Vector4] = []
	for p in j.lamba:
		lb.append(Vector4(p[0], p[1], p[2], 1.0))
	while lb.size() < LN:
		lb.append(Vector4(0, -500, 0, 0))
	var kapali: bool = sec.get("kepenk", false)
	var g := (Vector4(0.95, 0.74, 0.56, 0.0) if dukkan_kipi else Vector4(0.44, 0.92, 0.88, 0.0)) * _ek("SGARAJ", 0.85)
	return {"lmb": lb, "isik_guc": _ek("SISIK", 2.6), "yn_cephe": _yol("yn_cephe.webp"), "yn_esya": _yol("yn_esya.webp"), "yn_dukkan": _yol("yn_dukkan.webp"), "yn_garaj": _yol("yn_hirdavat.webp" if dukkan_kipi else "yn_garaj.webp"), "yn_uc": _yol("yn_uc.webp"), "yn_ic": _yol("yn_ic.webp"), "yn_yolcu": _yol("yn_yolcu.webp"), "yn_oto": _yol("yn_oto.webp"), "yn_m": j.yn, "garaj": Vector4(g.x, g.y, g.z, 2.0 if dukkan_kipi else (0.0 if kapali else 1.0)),
		"yolcu": Vector4(_ek("SYOLCU", 20.0), 15.42, _ek("SYHIZ", 0.88), 140.0) if sec.is_empty() else Vector4.ZERO}


static func _ek(ad: String, v: float) -> float:      # deneme: ortam değişkeniyle ayar
	return float(OS.get_environment(ad)) if OS.has_environment(ad) else v


static func _bit(l: Array) -> Vector4i:
	var b := [0, 0, 0, 0]
	for k in l:
		b[int(k) / 32] |= 1 << (int(k) % 32)
	for i in 4:
		if b[i] >= 1 << 31:
			b[i] -= 1 << 32
	return Vector4i(b[0], b[1], b[2], b[3])


static func _ekle(kok: Node3D, ad: String, m: Mesh, mt: Material, t: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "S_" + ad
	mi.set_meta("parca", ad)      # aynı addan ikincisinin düğüm adını motor değiştirir: arayan bu ime bakar
	mi.mesh = m
	mi.material_override = mt
	mi.layers = KATMAN
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = t
	kok.add_child(mi)
	return mi


## Bölüm 8: garajın yakasında 14 m'lik dükkân var; tamirhane cephesi ve önündekiler konmaz, komşu binalar iki yana açılır
static var dukkan_kipi := false


## sec: x/z = yalnız bu yakınlıktaki modüller; kepenk = tamirhanenin kepengi kapalı; ek_lamba = fazladan lamba başları
static func kur(root: Node3D, sec := {}) -> Node3D:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MM.KOK + YER + "/sokak2.json"))
	var kok := Node3D.new()
	kok.name = "Sokak"
	kok.set_meta("hale", j.get("hale", []))
	root.add_child(kok)
	var tum: Array[ShaderMaterial] = []
	var ort := _ortam(j, sec)
	var ag := {}
	var dk := {}
	var cg := {}
	var cam := _mal("cam", ort)
	var cam_o := _mal("cam", ort)
	cam_o.set_shader_parameter("koyu", 0.58)      # gece araba camı içeriyi göstermez
	var binalar: Array = (j.yer as Array).filter(func(b: Dictionary) -> bool: return str(b.ad).begins_with("bina"))
	binalar.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p[0] < b.p[0] if absf(a.p[2] - b.p[2]) < 4.0 else a.p[2] < b.p[2])
	for bi in binalar.size():
		binalar[bi]["komsu"] = bi % 3
	for y: Dictionary in j.yer:
		var ad: String = y.ad
		var acik: bool = y.get("ozel", "") == "kepenk" and not sec.get("kepenk", false)      # yarı açık kepenk: aynı ağ 1,62 m yukarıda, lentodan yukarısı kırpılır (garajın kanatları yalnız içe bakar)
		if acik and not sec.is_empty():
			continue
		var uz: float = 120.0 if ad == "tepe" else absf(y.p[0])
		if uz > sec.get("x", INF) or (y.p[2] > sec.get("z", INF) and ad != "lamba"):
			continue
		if dukkan_kipi and y.p[2] < 6.5 and ad != "zemin":
			if ad in ["cephe", "kepenk", "esik", "araba", "kedi_a", "moped", "izgara"] and absf(y.p[0]) < 9.0:
				continue
			if ad.begins_with("bina") and absf(y.p[2] - 3.2) < 0.1:
				y.p[0] += 2.95 if y.p[0] > 0.0 else -3.25
		if not ag.has(ad):
			ag[ad] = MM.ag(YER, ad)
			ag[ad + "_cam"] = MM.ag(YER, ad + "_cam") if ResourceLoader.exists(MM.KOK + YER + "/" + ad + "_cam.glb") else null
			for t: String in ["renk", "orm", "kabart"]:
				dk[ad + t] = _yol(ad + "_" + t + (".jpg" if t == "kabart" or ad.begins_with("araba") else ".webp"))
		if ag[ad] == null:
			continue
		var gv: Mesh = ag[ad]
		if y.get("u", 0) == 1:      # uzak yer: aynı doku ve ışık, sade ağ
			if not ag.has(ad + "_u"):
				ag[ad + "_u"] = MM.ag(YER, ad + "_u")
			gv = ag[ad + "_u"]
		var x := Transform3D(Basis(Vector3.UP, deg_to_rad(y.yaw)), Vector3(y.p[0], y.p[1], y.p[2]))
		# Aynı düzlemde üst üste binen yüzler titriyordu: yan yana binaların cephesi (3 cm bindirme), garajın eşiği ve kaldırım kenarı
		if ad.begins_with("bina"):
			x.origin += x.basis.z * 0.004 * int(y.get("komsu", 0))
		elif ad == "cephe":
			x.origin.y -= 0.005
		elif ad == "zemin":
			x.origin.y -= 0.003
		if ad == "zemin":
			var mz := _mal("zemin", ort)
			for t: String in ["as_renk:z_asfalt_renk.jpg", "as_nh:z_asfalt_nh.jpg", "ka_renk:z_karo_renk.jpg", "ka_nh:z_karo_nh.jpg", "harita:z_harita.jpg", "catlak:z_catlak.png", "is_z:is_zemin.webp"]:
				mz.set_shader_parameter(t.get_slice(":", 0), _yol(t.get_slice(":", 1)))
			mz.set_shader_parameter("is_m", j.mz)
			mz.set_shader_parameter("ayna_guc", _ek("SAYNA", 1.5))
			mz.set_shader_parameter("gok_pay", 0.5)
			var ot: Array[Vector4] = []
			if sec.has("oto"):      # sonradan konan araç (Bölüm 5 minibüsü): altı koyu, yansıması kesik
				ot.append(sec["oto"])
			var tm: Array[Vector4] = []
			var dl: Array[Vector4] = [Vector4(0, 3.33, 2.2, 0.078)]      # tamirhanenin önündeki yağmur oluğu
			for q: Dictionary in j.yer:
				var a2: String = q.ad
				# Dükkân kipinde kurulmayan araba, moped ve ızgaranın gölgesi yolda kapkara leke olarak kalıyordu
				if dukkan_kipi and q.p[2] < 6.5 and absf(q.p[0]) < 9.0 and a2 in ["araba", "moped", "izgara"]:
					continue
				if a2.begins_with("araba") and ot.size() < 10:
					ot.append(Vector4(q.p[0], q.p[2], 2.02, 0.80))
				elif a2 in ["moped", "bisiklet", "skuter", "cop"] and tm.size() < 6:
					tm.append(Vector4(q.p[0], q.p[2], 0.45 if a2 == "skuter" else 0.62, 0.34 if a2 == "cop" else 0.03))
				elif a2 == "rogar" and dl.size() < 8:
					dl.append(Vector4(q.p[0], q.p[2], 0.420, 0.0))
				elif a2 == "izgara" and dl.size() < 8:
					dl.append(Vector4(q.p[0], q.p[2], 0.31, 0.18))
			while ot.size() < 10:
				ot.append(Vector4.ZERO)
			while tm.size() < 6:
				tm.append(Vector4.ZERO)
			while dl.size() < 8:
				dl.append(Vector4(0, -500, 0, 0))
			mz.set_shader_parameter("oto", ot)
			mz.set_shader_parameter("tmas", tm)
			mz.set_shader_parameter("delik", dl)
			_ekle(kok, ad, ag[ad], mz, x)
			continue
		var araba := ad.begins_with("araba")
		var m := _nesne(ort, dk, ad, Color(str(y.renk)), [] if acik else y.yan)
		if acik:
			x.origin.y += 1.62
		m.set_shader_parameter("is_a", _yol("is_" + str(y.isik) + "_a.webp"))
		m.set_shader_parameter("is_b", _yol("is_" + str(y.isik) + "_b.webp"))
		m.set_shader_parameter("is_m", y.m)
		var yo2 := _ekle(kok, ad, gv, m, x)
		if ad in ["birikinti", "yaprak2", "izgara"]:
			yo2.visibility_range_end = 12.5      # birkaç santimlik yaprak ve ızgara uzakta seçilmez
		elif ad == "lamba" and uz > 40.0:
			yo2.visibility_range_end = 44.0      # uzak direk birkaç nokta kalınlığında; ışığı (hale) ayrıca çizilir
		if ag[ad + "_cam"] != null:      # camlar tek malzeme: yaka ve 26 m'lik dilim başına tek ağda toplanır
			var ob := "%d_%d_%d" % [int(araba), int(y.p[2] > 10.0), clampi(int(floorf((y.p[0] + 13.0) / 26.0)), -2, 2)]
			if not cg.has(ob):
				cg[ob] = SurfaceTool.new()
			(cg[ob] as SurfaceTool).append_from(ag[ad + "_cam"], 0, x)
	for ob: String in cg:
		_ekle(kok, "cam_" + ob, (cg[ob] as SurfaceTool).commit(), cam_o if ob.begins_with("1") else cam, Transform3D())
	if sec.is_empty() and ResourceLoader.exists(MM.KOK + YER + "/kisi.glb"):      # sokağın tek hareketli odağı
		var ym := _mal("yolcu", ort)
		var yo := _ekle(kok, "yolcu", MM.ag(YER, "kisi"), ym, Transform3D())
		yo.custom_aabb = AABB(Vector3(-28, -0.3, 14), Vector3(78, 2.8, 3))
	if sec.is_empty() or sec.get("gok", false):
		var kb := SphereMesh.new()
		kb.radius = 240.0
		kb.height = 480.0
		kb.radial_segments = 32
		kb.rings = 16
		var gm := _mal("gok", ort)
		gm.render_priority = -100
		_ekle(kok, "gok", kb, gm, Transform3D(Basis(), Vector3(0, -6, 10)))
	# Lamba düğümleri yağmur ve haleler için durur; ışıkları pişmiş olduğundan kimseye vurmaz. Sonradan eklenen lamba (ek_lamba) gerçek zamanlı.
	for p in j.lamba:
		if absf(p[0]) <= sec.get("x", 60.0):
			_lamba(kok, Vector3(p[0], p[1], p[2]), 0)
	for e: Vector3 in sec.get("ek_lamba", []):
		if ag.get("lamba") != null:
			var ml := _nesne(ort, dk, "lamba", Color.WHITE, [1])
			ml.set_shader_parameter("canli", true)
			_ekle(kok, "lamba", ag["lamba"], ml, Transform3D(Basis(), Vector3(e.x, 0.0, e.z + 1.1)))
		_lamba(kok, e, KATMAN)
	if ag.get("araba2") != null:
		var ma := _nesne(ort, dk, "araba2", Color("e2ddd0"), [])
		ma.set_shader_parameter("canli", true)
		kok.set_meta("araba", [ag["araba2"], ma, ag["araba2_cam"], cam_o])
	else:
		kok.set_meta("araba", [null, null, null, null])
	for q in kok.get_children():
		if q is MeshInstance3D and q.material_override is ShaderMaterial:
			tum.append(q.material_override)
	if ag.get("araba2") != null:
		tum.append(kok.get_meta("araba")[1])
	if sec.is_empty():
		var yu := Yurutucu.new()
		yu.mal = tum
		yu.tur = (ort["yolcu"] as Vector4).w / maxf((ort["yolcu"] as Vector4).z, 0.01)
		kok.add_child(yu)
	var yer := func() -> void:
		if is_instance_valid(kok) and kok.is_inside_tree():
			for m in tum:
				m.set_shader_parameter("ofs", kok.global_position)
	yer.call()
	kok.tree_entered.connect(func() -> void: yer.call_deferred())
	yer.call_deferred()
	return kok


static func _nesne(ort: Dictionary, dk: Dictionary, ad: String, boya: Color, yan: Array) -> ShaderMaterial:
	var m := _mal("kepenk" if ad == "kepenk" else "yaprak" if ad.begins_with("agac") or ad in ["esik", "izgara", "birikinti", "yaprak2", "moped", "bisiklet"] else "nesne", ort)      # yaprağın iki yüzü de görünür
	for t: String in ["renk", "orm", "kabart"]:
		m.set_shader_parameter(t, dk[ad + t])
	var b := boya.srgb_to_linear() * float(ACIK.get(ad, 1.0))
	var tn: Vector3 = TON.get(ad, Vector3.ONE)
	m.set_shader_parameter("boya", Vector3(b.r, b.g, b.b) * tn)
	m.set_shader_parameter("arac", ad.begins_with("araba"))
	m.set_shader_parameter("ayna_diz", 0.16 if ad == "araba5" else 0.050)
	m.set_shader_parameter("ay_pay", 0.40 if ad.begins_with("agac") else 1.3 if ad == "rogar" else 0.6 if ad == "esik" else 1.0)      # döküm kapak ıslak yolla birlikte parlar
	m.set_shader_parameter("gecirgen", 0.42 if ad.begins_with("agac") else 0.0)
	m.set_shader_parameter("yan", _bit(yan))
	return m


static func _lamba(kok: Node3D, p: Vector3, maske: int) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = LAMBA_RENK
	l.light_energy = 7.0
	l.omni_range = 17.0
	l.omni_attenuation = 1.3
	l.light_cull_mask = maske
	l.visible = maske != 0
	l.shadow_enabled = false
	kok.add_child(l)


const YAGMUR := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 lamba[12];
varying vec3 dn;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[3].xyz - m));
	dn = m + b * VERTEX.x + vec3(0.11, 1.0, 0.04) * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(dn, 1.0);
}
void fragment() {
	float g = 0.0;
	for (int i = 0; i < 12; i++) {
		vec3 d = dn - lamba[i];
		g += 1.0 / (1.0 + dot(d, d) * 0.9);
	}
	float k = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = mix(vec3(0.30, 0.34, 0.44), vec3(1.0, 0.72, 0.42), clamp(g * 2.0, 0.0, 1.0));
	ALPHA = k * clamp(0.035 + g * 1.9, 0.0, 0.80) * smoothstep(1.2, 3.2, length(dn - INV_VIEW_MATRIX[3].xyz));      // göze çok yakın damla kalın şerit gibi görünür: çizilmez
}
"""


## Garage._build_outside'ın yerine: sokak, yağmur, geçen araba
static func disari(g: Garage) -> void:
	var kok := kur(g)
	# Tamirhanenin kendi lambaları (nokta gölgeli) kaldırıma cetvelle kesilmiş yamuk düşürüyordu: sokağa vurmasınlar, yerine alan ışığı (garaj_isigi)
	for l: Light3D in g.find_children("*", "Light3D", true, false):
		if not kok.is_ancestor_of(l):
			l.light_cull_mask &= ~KATMAN
	yagmur(g, kok, Vector3(0, 7.5, 10.4), Vector3(14, 0.8, 6.9), 540)
	_ton_payi.call_deferred(g, kok)
	yagmur_isikli(g)
	var hq := haleler(g, kok)
	# Geçen araba (Garage._drive_car sürer; yolun üstü -0,14)
	g._car = Node3D.new()
	g.add_child(g._car)
	var ar: Array = kok.get_meta("araba")
	if ar[0] != null:
		var t := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.135, 0))
		_ekle(g._car, "araba", ar[0], ar[1], t)
		if ar[2] != null:
			_ekle(g._car, "araba_cam", ar[2], ar[3], t)
		_golge(g._car)
	for sz: float in [-0.535, 0.535]:
		var f := MeshInstance3D.new()
		f.mesh = hq
		f.position = Vector3(2.12, 0.52, sz)
		f.scale = Vector3.ONE * 0.32
		g._car.add_child(f)
	var hl := SpotLight3D.new()
	hl.position = Vector3(2.15, 0.55, 0)
	hl.rotation_degrees = Vector3(-4, -90, 0)
	hl.spot_range = 20.0
	hl.spot_angle = 34.0
	hl.light_energy = 9.0
	hl.light_color = Color("fff0d0")
	g._car.add_child(hl)
	g._car.visible = false


## Geçen arabanın altındaki yumuşak gölge
static func _golge(ata: Node3D) -> void:
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0) * vec2(2.7, 1.45) - vec2(2.05, 0.78);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	ALBEDO = vec3(0.0);
	ALPHA = 0.86 * (1.0 - smoothstep(-0.25, 0.55, d));
}
"""
	var m := ShaderMaterial.new()
	m.shader = s
	var p := PlaneMesh.new()
	p.size = Vector2(5.4, 2.9)
	_ekle(ata, "golge", p, m, Transform3D(Basis(), Vector3(0, -0.115, 0)))


static func yagmur(g: Node3D, kok: Node3D, yer: Vector3, kutu: Vector3, adet: int) -> void:
	var ry := CPUParticles3D.new()
	ry.name = "Yagmur"
	ry.position = yer
	ry.amount = adet
	ry.lifetime = 0.8
	ry.preprocess = 1.0
	ry.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ry.emission_box_extents = kutu
	ry.direction = Vector3(-0.11, -1, -0.04)
	ry.spread = 1.5
	ry.gravity = Vector3.ZERO
	ry.initial_velocity_min = 9.0
	ry.initial_velocity_max = 11.0
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.34)
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = YAGMUR
	sm.shader = sh
	var lb: PackedVector3Array = []
	for l in kok.find_children("*", "OmniLight3D", true, false):
		if lb.size() < 12:
			lb.append(g.global_transform * (l as Node3D).position if g.is_inside_tree() else (l as Node3D).position)
	while lb.size() < 12:
		lb.append(Vector3(0, -500, 0))
	sm.set_shader_parameter("lamba", lb)
	q.material = sm
	ry.mesh = q
	ry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(ry)


## Garaj kendi ton eğrisini (AgX, sert gölge) kurduysa sokağın karanlığı ezilir: aynı ışık dengesi o eğride biraz daha açık verilir.
## Garajın ortamı sokaktan sonra kurulduğu için bir sonraki karede bakılır.
static func _ton_payi(g: Node3D, kok: Node3D) -> void:
	if not is_instance_valid(g) or not is_instance_valid(kok):
		return
	for w: Node in g.find_children("*", "WorldEnvironment", true, false):
		var e := (w as WorldEnvironment).environment
		if e != null and e.has_meta("kendi_tonu") and e.tonemap_mode == Environment.TONE_MAPPER_AGX:
			for q: Node in kok.find_children("*", "GeometryInstance3D", true, false):
				var m := (q as GeometryInstance3D).material_override as ShaderMaterial
				if m != null and not m.has_meta("ton_payi"):
					var v: Variant = m.get_shader_parameter("isik_guc")
					if v != null:
						m.set_shader_parameter("isik_guc", float(v) * TON_PAYI)
						m.set_shader_parameter("perde", _perde())
						m.set_meta("ton_payi", true)
			return


static func _perde() -> Vector3:
	return Vector3(0.0044, 0.0043, 0.0058)


## Işıkta görünen yağmur: bütün açıklığa eşit yağar; her damlanın parlaklığını çevresindeki ışıklar (lamba, vitrin, tamirhane) verir.
## Aynı çizimde yere çarpan damlanın sıçraması ve saçaktan damlayan su da var (köşe renginin alfası: 1 yağmur, 0,5 damlayan, 0 sıçrama).
const YAGMUR_ISIK := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
uniform vec4 yer[10];                 // xyz, güç
uniform vec3 renk[10];
varying vec3 isik;
varying flat float tur;
float h11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	tur = COLOR.a;
	bool sic = tur < 0.25;
	float hz = sic ? 2.2 + 1.6 * k.w : (tur < 0.75 ? 1.1 : 1.35 + 0.45 * k.w);
	float ev = k.z * 7.0 + TIME * hz;
	float t = fract(ev);
	float tr = floor(ev);
	vec2 kn = sic ? vec2(h11(k.x * 913.0 + tr * 1.7), h11(k.y * 577.0 + tr * 2.3)) : k.xy;
	vec3 yon = tur < 0.75 ? vec3(0.0, 1.0, 0.0) : vec3(0.11 + 0.03 * (k.w - 0.5), 1.0, 0.04);
	vec3 ust = (MODEL_MATRIX * vec4(kn.x * 2.0 - 1.0, 0.0, kn.y * 2.0 - 1.0, 1.0)).xyz;
	float boy = length(MODEL_MATRIX[1].xyz);
	vec3 m = ust - (sic ? vec3(0.0) : yon * boy * t);
	if (sic) m.y = m.z > 4.94 && m.z < 14.96 ? -0.125 : 0.012;
	vec3 goz = INV_VIEW_MATRIX[3].xyz;
	vec3 b = normalize(cross(vec3(0.0, 1.0, 0.0), goz - m));
	float uz = length(goz - m);
	float uzun = sic ? 0.10 + 0.14 * t : 0.30 + 0.80 * k.w * k.w;                    // damlaların boyu çok değişken
	float en = sic ? 9.0 * (0.5 + 0.8 * t) : clamp(uz / 7.0, 0.75, 2.0);             // uzakta iki piksel arasında kaybolmasın
	vec3 p = m + b * VERTEX.x * en + yon * (VERTEX.y + (sic ? 0.15 : 0.0)) * uzun;
	vec3 g = vec3(0.007, 0.008, 0.011);        // karanlıkta kaybolur
	for (int i = 0; i < 10; i++) {
		vec3 d = m - yer[i].xyz;
		g += renk[i] * yer[i].w / (1.0 + dot(d, d) * 0.42);
	}
	float sol = sic ? (1.0 - t) * (1.0 - t) * smoothstep(9.0, 5.0, uz) * 1.5 : 0.86 * smoothstep(0.0, 0.10, t) * smoothstep(1.0, 0.92, t) * smoothstep(38.0, 18.0, uz) * (0.35 + 0.95 * fract(k.z * 31.7 + k.w * 7.3)) / en;
	isik = g * sol * (sic ? smoothstep(1.2, 3.6, uz) : smoothstep(2.2, 6.0, uz)) * (sic ? 0.8 : 1.55);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float k = (1.0 - abs(x)) * smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.65, UV.y);
	if (tur < 0.25) {                    // sıçrama: yere yakın yumuşak bir serpinti, ortasında yana açılan küçük taç
		float y = 1.0 - UV.y;
		k = 0.42 * smoothstep(1.0, 0.1, length(vec2(x, (y - 0.10) * 2.6)));
		k += 0.55 * smoothstep(0.16, 0.0, abs(abs(x) - 0.18 - 0.55 * y * y)) * smoothstep(0.0, 0.12, y) * smoothstep(0.62, 0.18, y);      // yana açılan iki ince su dili (taç)
	}
	ALBEDO = isik;
	ALPHA = clamp(k, 0.0, 1.0) * 0.85;
}
"""


static func yagmur_isikli(g: Node3D) -> void:
	var sh := Shader.new()
	sh.code = YAGMUR_ISIK
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var yr: PackedVector4Array = [Vector4(-5.35, 4.9, 5.72, 1.0), Vector4(12.6, 4.9, 14.98, 1.0), Vector4(-20.0, 4.9, 14.98, 1.0), Vector4(28.0, 4.9, 5.72, 1.0),
		Vector4(-3.8, 1.8, 16.4, 0.85), Vector4(15.1, 1.7, 16.6, 0.75), Vector4(0.0, 1.0, 3.6, 0.62), Vector4(6.5, 1.7, 3.6, 0.60), Vector4(8.65, 2.6, 16.6, 0.35), Vector4(0.1, 3.2, 16.6, 0.30)]
	var rk: PackedVector3Array = [Vector3(1.0, 0.60, 0.27), Vector3(1.0, 0.60, 0.27), Vector3(1.0, 0.60, 0.27), Vector3(1.0, 0.60, 0.27),
		Vector3(1.0, 0.70, 0.42), Vector3(0.66, 0.80, 0.86), Vector3(0.50, 0.68, 0.64), Vector3(1.0, 0.70, 0.40), Vector3(1.0, 0.66, 0.32), Vector3(1.0, 0.70, 0.40)]
	sm.set_shader_parameter("yer", yr)
	sm.set_shader_parameter("renk", rk)
	var q := QuadMesh.new()
	q.size = Vector2(0.0075, 0.30)
	q.material = sm
	var kutu: Array = []                  # üst orta nokta, (yarı x, boy, yarı z), tür, damla sayısı
	kutu.append([Vector3(3.0, 7.4, 10.4), Vector3(19.0, 7.5, 6.2), 1.0, 1700])        # bütün sokak
	kutu.append([Vector3(0.0, 3.6, 7.4), Vector3(6.0, 3.7, 2.8), 1.0, 60])            # tamirhanenin önü: göze yakın iri damlalar
	for i in 4:
		kutu.append([Vector3(yr[i].x, 6.6, yr[i].z), Vector3(2.8, 6.6, 2.4), 1.0, 300])
	kutu.append([Vector3(0.0, 3.36, 4.27), Vector3(1.40, 3.36, 0.02), 0.5, 12])        # balkonun kenarından damlayan
	kutu.append([Vector3(-3.8, 2.40, 16.20), Vector3(1.55, 2.40, 0.02), 0.5, 34])
	kutu.append([Vector3(-3.8, 3.4, 15.6), Vector3(2.3, 3.4, 0.7), 1.0, 90])          # bakkalın ışığında yağan
	kutu.append([Vector3(14.6, 3.6, 15.6), Vector3(3.2, 3.6, 0.7), 1.0, 90])          # eczanenin ışığında yağan
	kutu.append([Vector3(0.0, 1.61, 3.31), Vector3(2.05, 1.61, 0.01), 0.5, 12])       # yarı açık kepengin alt kenarından damlayan
	kutu.append([Vector3(0.0, 0.0, 4.15), Vector3(2.6, 1.0, 0.6), 0.0, 70])           # kaldırımda sıçrayan     # tentenin kenarından damlayan
	for d: Array in [[0.0, 2.92, 3.58, 1.65], [6.4, 2.72, 3.58, 1.7], [0.1, 2.74, 17.12, 1.7], [15.0, 2.76, 17.22, 2.9]]:      # tabelaların alt kenarından damlayan
		kutu.append([Vector3(d[0], d[1], d[2]), Vector3(d[3], d[1], 0.02), 0.5, 9])
	kutu.append([Vector3(1.0, 0.0, 9.3), Vector3(9.0, 1.0, 6.2), 0.0, 380])           # yere çarpan damla
	var n := 0
	for k: Array in kutu:
		n += k[3]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = n
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	var i := 0
	for k: Array in kutu:
		for j: int in k[3]:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(k[1]), k[0]))
			mm.set_instance_color(i, Color(1, 1, 1, k[2]))
			mm.set_instance_custom_data(i, Color(rn.randf(), rn.randf(), rn.randf(), rn.randf()))
			i += 1
	var mi := MultiMeshInstance3D.new()
	mi.name = "YagmurIsikli"
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-24, -0.3, 2), Vector3(56, 8, 17))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


## Lambanın altındaki ışık konisi: yağan suyun saçtığı ışık. Dikey eksende göze döner, tek çizim.
const KONI := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
varying float uz;
void vertex() {
	vec3 m = MODEL_MATRIX[3].xyz;
	vec3 b = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[3].xyz - m));
	uz = length(INV_VIEW_MATRIX[3].xyz - m);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m + b * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0);
}
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = UV.y;
	float hw = 0.03 + 0.95 * y;
	float k = smoothstep(1.0, 0.0, abs(x) / hw);
	k *= k * (3.0 - 2.0 * k) * 0.5 + 0.5;
	float d = y * 5.0;
	float kol = floor((x + 0.10 * y) * 64.0);
	float iz = 0.72 + 0.56 * h21(vec2(kol, floor(y * 3.0 - TIME * 2.6 - h21(vec2(kol, 1.0)) * 5.0)));      // içinden geçen damlalar
	k *= iz / (0.60 + d * d * 0.16) * smoothstep(1.0, 0.55, y) * smoothstep(3.0, 7.0, uz) * smoothstep(48.0, 20.0, uz);
	ALBEDO = vec3(1.0, 0.63, 0.30);
	ALPHA = k * 0.115;
}
"""


static func _koniler(g: Node3D, lb: Array) -> void:
	var sh := Shader.new()
	sh.code = KONI
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(7.6, 5.0)
	q.center_offset = Vector3(0, -2.5, 0)
	q.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = lb.size()
	for i in lb.size():
		mm.set_instance_transform(i, Transform3D(Basis(), (lb[i] as Node3D).position + Vector3(0, 0.02, 0)))
	var h := MultiMeshInstance3D.new()
	h.name = "LambaKonisi"
	h.multimesh = mm
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(h)


static func haleler(g: Node3D, kok: Node3D) -> QuadMesh:
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_texture = GarageStreet._glow_tex()
	hm.albedo_color = Color(1.0, 0.62, 0.30, 0.22)
	hm.vertex_color_use_as_albedo = true
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.billboard_keep_scale = true
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hm.disable_fog = true
	var hq := QuadMesh.new()
	hq.size = Vector2(2.6, 2.6)
	hq.material = hm
	var lb := kok.find_children("*", "OmniLight3D", true, false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = hq
	mm.instance_count = lb.size() * 2
	for i in lb.size():
		mm.set_instance_transform(i * 2, Transform3D(Basis.from_scale(Vector3.ONE * 1.9), (lb[i] as Node3D).position))
		mm.set_instance_color(i * 2, Color(1.0, 1.0, 1.0, 1.55))
		mm.set_instance_transform(i * 2 + 1, Transform3D(Basis.from_scale(Vector3.ONE * 0.36), (lb[i] as Node3D).position + Vector3(0, -0.03, 0)))      # fanusun kendisi: neredeyse beyaz
		mm.set_instance_color(i * 2 + 1, Color(1.0, 1.30, 1.75, 4.4))
	_koniler(g, lb)
	var h := MultiMeshInstance3D.new()
	h.multimesh = mm
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(h)
	# Tabela ve kapı lambalarının küçük halesi: ışığın kaynağı görünsün
	var dl: Array = kok.get_meta("hale", [])
	if not dl.is_empty():
		var km := hm.duplicate() as StandardMaterial3D
		km.albedo_color = Color(1.0, 0.66, 0.34, 0.34)
		km.billboard_keep_scale = true
		var kq := QuadMesh.new()
		kq.size = Vector2.ONE
		kq.material = km
		var kk := MultiMesh.new()
		kk.transform_format = MultiMesh.TRANSFORM_3D
		kk.use_colors = true
		kk.mesh = kq
		kk.instance_count = dl.size()
		for i in dl.size():
			kk.set_instance_color(i, Color(0.10, 1.35, 1.15, 1.5) if dl[i].size() > 4 else Color.WHITE)      # eczane haçı yeşil
			kk.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(dl[i][3])), Vector3(dl[i][0], dl[i][1], dl[i][2])))
		var kh := MultiMeshInstance3D.new()
		kh.name = "DukkanHalesi"
		kh.multimesh = kk
		kh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(kh)
	return hq
