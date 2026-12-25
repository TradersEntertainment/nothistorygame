shader_type canvas_item;
// Örtülü geçişin örtüsü (ortu_cizim.gd kurar). p: 0 açık, 1 bütünüyle kapalı. Zaman `t` betikten gelir: kurulumun ortasındaki
// nabız (LoadingScreen.nabiz) kare süresini 0 verir, TIME ilerlemez, örtü donar. Kapalıyken altındaki ekran hiç görünmez.
// tur: 0 çadır örtüsü (iki kanat), 1 tahta kapı, 2 sis, 3 su üstünde pus (tekne yanaşırken), 4 eğilip geçilen taş söve, 5 yüze gelen ateş dumanı.
render_mode unshaded;

uniform sampler2D ekran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D gurultu : repeat_enable, filter_linear_mipmap;
uniform sampler2D leke : repeat_enable, filter_linear_mipmap;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform int tur = 0;
uniform float p = 0.0;
uniform float t = 0.0;
uniform vec3 isik = vec3(1.25, 1.12, 0.92);      // örtünün arkasından gelen ışık
uniform float ic = 0.10;                          // bu yanın ışığı (isik'in payı)
uniform vec3 ton = vec3(0.62, 0.52, 0.38);        // bezin boyası (doğrusal)
uniform bool desenli = false;                     // bez dokudan (otağın nakışlı kumaşı)
uniform float goz = 1.0;                          // göz alışması: açılırken öbür yan önce parlak ya da karanlık
uniform float golge = 0.0;                        // arkadaki nöbetçinin gölgesi
uniform float golge_x = 0.6;
uniform int baslik = 1;                           // 1 sarık, 2 kenarlı miğfer
uniform float kolon = 1.0;                        // tahta kapıda aralık payı
uniform float kor = 0.35;                         // dumanda alttaki ateşin payı (gündüz az, gece çok)

vec4 gn(vec2 q) { return textureLod(gurultu, q, 0.0); }
float ss(float a, float b, float x) { float k = clamp((x - a) / (b - a), 0.0, 1.0); return k * k * (3.0 - 2.0 * k); }
float kar(float x) { return x * x; }
vec3 dog(vec3 c) { return pow(c, vec3(2.2)); }
vec3 ekr(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }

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
// Mızrağına dayanmış nöbetçi (gölge oyunu): başın tepesi (0,0), boy 1
float nobetci(vec2 q) {
	float d = ell(q, vec2(0.0, 0.108), vec2(0.040, 0.055));
	d = smn(d, kaps(q, vec2(0.0, 0.15), vec2(0.0, 0.19), 0.024, 0.036), 0.025);
	d = smn(d, kaps(q, vec2(-0.092, 0.222), vec2(0.092, 0.222), 0.034, 0.034), 0.045);
	d = smn(d, kaps(q, vec2(0.0, 0.25), vec2(0.0, 0.45), 0.092, 0.074), 0.05);
	d = smn(d, kaps(q, vec2(0.0, 0.50), vec2(0.0, 1.10), 0.082, 0.150), 0.06);
	d = smn(d, smn(kaps(q, vec2(-0.118, 0.235), vec2(-0.150, 0.40), 0.032, 0.026), kaps(q, vec2(-0.150, 0.40), vec2(-0.175, 0.52), 0.026, 0.020), 0.02), 0.02);
	d = smn(d, smn(kaps(q, vec2(0.118, 0.235), vec2(0.165, 0.36), 0.032, 0.026), kaps(q, vec2(0.165, 0.36), vec2(0.205, 0.25), 0.026, 0.020), 0.02), 0.02);
	d = min(d, kaps(q, vec2(0.21, -0.6), vec2(0.20, 1.3), 0.0075, 0.0075));
	if (baslik == 1) {
		d = min(d, smn(ell(q, vec2(0.0, 0.055), vec2(0.078, 0.040)), ell(q, vec2(0.0, 0.020), vec2(0.045, 0.032)), 0.03));
	} else {
		d = min(d, smn(ell(q, vec2(0.0, 0.062), vec2(0.050, 0.050)), kaps(q, vec2(0.0, 0.02), vec2(0.0, 0.0), 0.010, 0.004), 0.02));
		d = min(d, kaps(q, vec2(-0.064, 0.088), vec2(0.064, 0.088), 0.007, 0.007));
	}
	return d;
}

// Altta kalan görüntü: örtü yaklaştıkça göz yakına uyar, arkası bulanır
vec3 arka(vec2 suv, float ac) {
	if (p >= 0.999) return vec3(0.0);
	// 16 örnek, altın açıyla dağılmış: az örnekte yazılar ve direkler çift görünüyordu (bu çizicide ekranın küçük kopyaları yok)
	vec2 r = vec2(0.0048, 0.0085) * ac * p;
	vec3 c = vec3(0.0);
	for (int k = 0; k < 16; k++) {
		float g = float(k) * 2.39996;
		c += textureLod(ekran, suv + r * sqrt((float(k) + 0.5) / 16.0) * vec2(cos(g), sin(g)), 0.0).rgb;
	}
	c /= 16.0;
	return c * goz;
}

float kiv(float q, float y) {
	return 0.55 * sin(q * 9.0 + 0.6) + 0.30 * sin(q * 17.3 + 1.9 + y * 1.1) + 0.16 * sin(q * 31.0 + 0.4 - y * 1.7);
}

vec3 cadir(vec2 u, float en, vec3 alt) {
	float X = u.x * en;
	float Y = u.y;
	vec3 o = alt * (1.0 - 0.45 * ss(0.2, 1.0, p));
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		float s = k == 0 ? -1.0 : 1.0;
		float e = k == 0 ? mix(-0.30, 0.56 * en, p) : mix(en + 0.30, 0.47 * en, p);
		float n1 = gn(vec2(Y * 0.11 + 0.3 * fk + t * 0.012, 0.21 + 0.37 * fk + t * 0.004)).r - 0.5;
		float ke = e + s * (0.10 * (1.0 - p) * sin(Y * 3.1 + 1.3 * fk + t * 0.9)
			+ 0.045 * sin(Y * 4.7 + 2.0 * fk + t * 0.7) * (0.35 + 0.65 * Y) + 0.10 * n1);
		float d = k == 0 ? ke - X : X - ke;
		float a = ss(-0.004, 0.004, d);
		o *= mix(1.0 - 0.55 * ss(-0.13, 0.0, d) * ss(0.0, 0.25, p), 1.0, a);
		if (d < -0.005) continue;
		float gen = 0.42 + 0.58 * p;
		float wx = gn(vec2(X * 0.09 + 0.13 * fk, Y * 0.05 + t * 0.006)).g - 0.5;
		float wy = gn(vec2(X * 0.05 + 0.5, Y * 0.21 + 0.13 * fk - t * 0.004)).b - 0.5;
		float q = d / gen * (1.0 + 0.22 * (1.0 - Y)) + 0.30 * wx + 0.10 * wy + 0.012 * sin(t * 0.8 + Y * 2.2);
		float hh = kiv(q, Y);
		float dh = (kiv(q + 0.004, Y) - kiv(q - 0.004, Y)) / 0.008 * -0.040 * s * (0.55 + 0.45 * Y);
		float dy = wy * 0.5;
		float nz = 1.0 / sqrt(1.0 + dh * dh + dy * dy);
		float dif = clamp(dh * nz * 0.55 + dy * nz * 0.45 + nz * 0.70, 0.0, 1.0);
		float cuk = 0.5 + 0.5 * clamp(hh / 0.95, -1.0, 1.0);
		cuk = mix(cuk, ss(0.0, 1.0, cuk), 0.35);
		// Dokuma: iki yönde iplik, kalınlığı oynar; uzakta (küçük ekranda) kendiliğinden söner
		vec2 ip = vec2(d / gen, Y) * 170.0;
		float son = 1.0 - ss(0.25, 0.5, max(fwidth(ip.x), fwidth(ip.y)));
		vec2 c2 = 0.5 + 0.5 * cos(6.2832 * ip);
		float ov = mod(floor(ip.x + 0.5) + floor(ip.y + 0.5), 2.0);
		float dok = mix(0.62, mix(max(c2.x * 0.75, c2.y), max(c2.x, c2.y * 0.75), ov), son);
		float kal = gn(vec2(ip.x * 0.031, ip.y * 0.0021)).r * 0.5 + gn(vec2(ip.x * 0.0021, ip.y * 0.031)).g * 0.5;
		float lk = textureLod(leke, vec2(d / gen * 0.45 + 0.2 * fk, Y * 0.45), 1.0).r;
		float lk2 = gn(vec2(d * 0.35 + 0.1, Y * 0.3 + 0.4 * fk)).b;
		vec3 tb = desenli ? dog(texture(doku, vec2(d / gen * 0.95 + 0.035 * hh, Y * 0.95 + 0.012 * dh)).rgb) : ton;
		tb *= (0.80 + 0.34 * (kal - 0.5) + 0.22 * dok) * (0.62 + 0.42 * lk) * (0.86 + 0.28 * lk2);
		// Kenar baskısı, dikişi ve boy dikişi
		float bs = ss(0.0, 0.004, d) * (1.0 - ss(0.050, 0.056, d));
		float dik = exp(-kar((d - 0.047) / 0.0016)) * ss(0.1, 0.3, sin(Y * 230.0)) + exp(-kar((mod(d / gen, 0.62) - 0.40) / 0.0022)) * 0.9;
		tb *= (1.0 - 0.10 * bs) * (1.0 - 0.42 * clamp(dik, 0.0, 1.0));
		vec3 ar = isik * (0.17 + 0.55 * cuk) * (1.05 - 0.55 * Y) * (0.86 + 0.20 * (1.0 - dok)) * (1.0 - 0.35 * bs);
		if (golge > 0.001) {
			float g = nobetci(vec2(X + 0.012 * hh - golge_x * en, Y - 0.10) / 0.92);
			ar *= 1.0 - golge * 0.80 * (1.0 - ss(-0.020, 0.024, g));
		}
		vec3 on = ic * isik * (0.25 + 0.95 * dif) * (0.45 + 0.55 * cuk) * 2.6;
		vec3 c = tb * (ar + on + 0.004) + isik * tb * 0.35 * exp(-kar(d / 0.005)) * (1.0 - p * 0.6);
		o = mix(o, ekr(c), a);
	}
	return o;
}

vec3 kapi(vec2 u, float en, vec3 alt) {
	float X = u.x * en;
	float Y = u.y;
	vec3 o = alt * (1.0 - 0.5 * ss(0.2, 1.0, p));
	float e = mix(-0.05, en + 0.12, p);
	float ac = (1.0 - p) * 1.35;
	float x01 = clamp((X + 0.05) / (e + 0.05 + 0.00001), 0.0, 1.5);
	float per = 0.75 * sin(ac);
	float k = x01 / (1.0 + per * (1.0 - x01));
	float v = (Y - 0.5) / mix(1.0, 1.0 + per * 0.55, k) + 0.5;
	float d = e - X;
	float a = ss(-0.002, 0.002, d);
	o *= mix(1.0 - 0.6 * ss(0.25, 0.0, -d) * ss(0.0, 0.3, p), 1.0, a);
	if (d < -0.003) return o;
	float i = floor(k * 6.0);
	vec4 r = gn(vec2(i * 0.137 + 0.05, i * 0.071 + 0.2));
	float f = k * 6.0 - i + 0.020 * sin(v * 3.0 + i * 2.1) + 0.012 * sin(v * 7.1 + i);
	vec3 al = dog(texture(doku, vec2(i * 0.371 + clamp(f, 0.0, 1.0) * 0.135, v * 0.62 + r.r * 0.9)).rgb) * 2.3 * (0.80 + 0.45 * r.g);
	float kn = min(f, 1.0 - f);
	float ara = (1.0 - ss(0.0010, 0.0035 + 0.0055 * r.b * r.b * kolon, kn)) * kolon;
	float kus = 0.0;
	float kg = 0.0;
	float kv = 0.0;
	float cv = 0.0;
	float cn = 0.0;
	for (int q = 0; q < 2; q++) {
		float yk = q == 0 ? 0.18 : 0.80;
		float b = abs(v - yk) - 0.052;
		kus = max(kus, 1.0 - ss(-0.002, 0.002, b));
		if (v > yk) kg = max(kg, 1.0 - ss(0.0, 0.035, b));
		if (abs(v - yk) < 0.08) kv = (v - yk) / 0.052;
		for (int w = 0; w < 2; w++) {
			float sg = w == 0 ? -1.0 : 1.0;
			vec2 cq = vec2((f - 0.5 - 0.25 * sg) * (e + 0.05) / 6.0, v - (yk + 0.018 * sg)) / 0.0125;
			float rr = length(cq);
			cv = max(cv, 1.0 - ss(0.9, 1.05, rr));
			if (rr < 1.05) cn = -cq.x - cq.y;
		}
	}
	vec3 kb = dog(texture(doku, vec2(v * 0.35 + 0.61, k * 0.9)).rgb) * 2.1;
	al = mix(al, kb * (0.75 + 0.25 * clamp(1.0 - pow(abs(kv), 6.0), 0.0, 1.0)), kus);
	al *= 1.0 - 0.55 * kg * (1.0 - kus);
	al = mix(al, vec3(0.045, 0.042, 0.040) * (1.0 + 1.3 * clamp(cn, -0.6, 1.2)), cv);
	ara *= 1.0 - kus;
	float pah = mix(ss(0.0, 0.035, kn), 1.0, kus);
	float lg = 1.0;
	if (golge > 0.001) lg = 1.0 - golge * 0.92 * (1.0 - ss(-0.02, 0.03, nobetci(vec2(X - golge_x * en, Y - 0.06) / 0.95)));
	float par = (0.55 + 0.45 * sin(v * 2.2 + i * 1.7 + t * 0.25)) * (0.7 + 0.6 * gn(vec2(i * 0.21 + 0.1, v * 0.12 + t * 0.006)).r);
	float hale = exp(-kn / 0.10) * (1.0 - kus) * par * lg;
	vec3 on = isik * ic * 1.5 * (1.9 - 1.1 * Y) * (0.55 + 0.45 * pah) * (0.7 + 0.5 * sin(ac * 0.8 + 0.5));
	vec3 c = al * (on + isik * 0.16 * hale * kolon) * pah + isik * (ara * par * lg * 0.42 + 0.014 * hale * kolon);
	c += isik * exp(-kar(d / 0.012)) * 0.10 * (1.0 - ss(0.92, 1.0, p));
	return mix(o, ekr(c), a);
}

float puf(vec2 q, float z) {
	return gn(q * vec2(0.05, 0.05) + vec2(z * 0.004, 0.0)).r * 0.50 + gn(q * vec2(0.11, 0.12) + vec2(-z * 0.007, z * 0.002)).g * 0.28
		+ gn(q * vec2(0.23, 0.26) + vec2(z * 0.010, 0.0)).b * 0.14 + gn(q * vec2(0.5, 0.55) + vec2(0.0, z * 0.006)).r * 0.08;
}

vec3 sis(vec2 u, float en, vec3 alt) {
	float X = u.x * en;
	float Y = u.y + (tur == 3 ? 0.012 * sin(t * 0.9) : 0.0);
	float q1 = puf(vec2(X * 0.9, Y * 1.6), t);
	float q2 = puf(vec2(X * 1.7 + 3.1 + q1 * 2.0, Y * 2.8 + 1.7), t * 1.6);
	float n = ss(0.25, 0.75, 0.55 * q1 + 0.45 * q2);
	float kn = (kar(u.x - 0.5) * 1.2 + kar(u.y - 0.42) * 1.6) * 2.2;
	float m = ss(0.0, 1.0, p * 2.05 - 0.87 + 0.55 * n + 0.50 * kn + ss(0.15, 1.0, Y) * 0.35) * ss(0.0, 0.08, p);
	m = max(m, ss(0.90, 1.0, p));
	vec3 c = isik * (0.36 + 0.10 * (1.0 - Y)) * (0.80 + 0.36 * n) * (1.0 + 0.10 * (q2 - 0.5));
	if (tur == 3) c *= mix(1.0, 0.80 + 0.05 * sin(Y * 60.0 + q1 * 9.0 + t * 0.6), ss(0.62, 0.95, Y));
	c = ekr(c);
	c = mix(c, dot(c, vec3(0.299, 0.587, 0.114)) * vec3(0.97, 1.0, 1.04), 0.45);
	// Yere yakın sis koyulur: bölüm başlığı ve ipucu açık sisin üstünde okunmuyordu
	c *= 1.0 - 0.34 * ss(0.42, 0.80, Y) * ss(0.80, 1.0, p);
	return mix(alt, c, m);
}

// Ateşin dumanı: aşağıdan yükselir, dibinde ateşin rengi titrer, içinden kıvılcım kalkar
float dyog(vec2 q, float yk) {
	float a = gn(q * 0.060 + vec2(0.13, 0.0)).r;
	float b = gn(q * 0.135 + vec2(0.37 + a * 0.030, yk * 0.030)).g;
	float c = gn(q * 0.290 + vec2(0.71 + b * 0.030, yk * 0.110)).b;
	return a * 0.40 + b * 0.28 + c * 0.17 + gn(q * 0.620 + vec2(0.05, yk * 0.32)).r * 0.10 + gn(q * 1.30 + vec2(0.5, yk * 0.80)).g * 0.05;
}

vec3 duman(vec2 u, float en, vec3 alt) {
	float X = u.x * en;
	float Y = u.y;
	float yk = t * 0.10;
	float sal = 0.05 * sin(Y * 2.6 - t * 0.55) + 0.02 * sin(Y * 5.1 - t * 0.8 + 1.3);
	vec2 q = vec2(X * 0.80 + sal * (1.2 - Y), Y * 0.62 + yk);
	float n0 = dyog(q, yk);
	float n = ss(0.30, 0.70, n0);
	float kn = (kar(u.x - 0.5) * 0.9 + kar(u.y - 0.45) * 0.5) * 1.6;
	float m = ss(0.0, 1.0, p * 2.15 - 1.02 + 0.62 * n + 0.30 * kn + ss(0.05, 1.0, Y) * 0.55) * ss(0.0, 0.08, p);
	m = max(m, ss(0.90, 1.0, p));
	float ust = clamp(0.5 + (n0 - dyog(q - vec2(0.05, 0.10), yk)) * 4.2, 0.0, 1.0);      // kıvrımın ışık alan yanı
	vec3 c = isik * vec3(0.96, 0.98, 1.03) * (0.20 + 0.17 * n) * (0.80 + 0.34 * ust) * (1.10 - 0.38 * Y);
	float tit = 0.80 + 0.12 * sin(t * 5.3) + 0.09 * sin(t * 8.7 + 1.1);
	float dip = exp(-(1.0 - Y) * 2.6) * (0.45 + 0.55 * exp(-kar((u.x - 0.5) * 2.0)));
	c += vec3(1.0, 0.40, 0.10) * kor * tit * dip * (0.85 - 0.45 * n) * (1.15 - 0.4 * ust);
	// Kıvılcımlar: üç kat, yukarı savrulur, sönerek küçülür
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float ol = 5.0 + 3.0 * fk;
		vec2 h = vec2(X * ol + 0.35 * sin(Y * 5.0 + t * 1.1 + fk * 2.0), Y * ol * 0.62 + t * (1.5 + 0.55 * fk));
		vec2 hi = floor(h);
		vec4 rs = gn(hi * vec2(0.0371, 0.0613) + fk * 0.27);
		vec4 r2 = gn(hi * vec2(0.0719, 0.0137) + 0.5 + fk * 0.11);
		vec2 f = h - hi - vec2(0.25 + 0.5 * fract(rs.r * 7.3), 0.25 + 0.5 * fract(rs.g * 9.1));
		f.x += 0.10 * sin(t * 3.0 + rs.b * 40.0);
		float var_ = step(0.74, fract(r2.r * 11.7 + rs.b * 5.0));
		float bo = 0.024 + 0.024 * fract(r2.g * 6.1);
		float g = exp(-(kar(f.x) + kar(f.y * 0.55)) / kar(bo * 0.8)) + 0.13 * exp(-dot(f, f) / kar(bo * 3.2));
		float om = ss(0.05, 0.85, Y + 0.35 * (fract(r2.b * 8.3) - 0.5)) * (0.65 + 0.35 * sin(t * 9.0 + rs.a * 30.0 + rs.r * 50.0));
		c += vec3(1.0, 0.46, 0.13) * 1.4 * g * var_ * om * (0.35 + 0.65 * kor);
	}
	return mix(alt, ekr(c), m);
}

vec3 egil(vec2 u, float en, vec3 alt) {
	float X = u.x * en;
	float Y = u.y;
	float e = mix(-0.12, 1.12, p) + 0.035 * (gn(vec2(X * 0.06, 0.3)).r - 0.5) + 0.010 * (gn(vec2(X * 0.35, 0.7)).g - 0.5);
	float d = e - Y;
	float a = ss(-0.004, 0.004, d);
	vec3 o = alt * (1.0 - 0.5 * ss(0.2, 1.0, p)) * mix(1.0 - 0.65 * ss(0.22, 0.0, -d) * ss(0.0, 0.2, p), 1.0, a);
	if (d < -0.005) return o;
	float z = 1.0 / (0.92 + 0.12 * clamp(d, 0.0, 1.2));
	vec2 q = vec2((X - en * 0.5) * z * 0.62 + 0.31, -d * 0.62 * z + 0.4);
	vec3 al = dog(texture(doku, q).rgb);
	float ex = 0.0022;
	float gx = texture(doku, q + vec2(ex, 0.0)).g - texture(doku, q - vec2(ex, 0.0)).g;
	float gy = texture(doku, q + vec2(0.0, ex)).g - texture(doku, q - vec2(0.0, ex)).g;
	al = mix(al, vec3((al.r + al.g + al.b) / 3.0) * vec3(1.0, 0.93, 0.82), 0.55) * 0.55;
	float dif = clamp(0.62 + 2.6 * gy - 1.2 * gx, 0.05, 1.7);
	float tit = 0.90 + 0.10 * sin(t * 1.7) * sin(t * 1.1 + 1.0);
	vec3 c = al * isik * (0.05 + 0.5 * ic + 0.62 * exp(-max(d, 0.0) * 1.7) * dif * tit) * (0.85 + 0.3 * gn(vec2(X, Y) * 0.2).r);
	c += isik * al * exp(-kar(d / 0.012)) * 0.9 * (1.0 - ss(0.95, 1.0, p));
	return mix(o, ekr(c), a);
}

void fragment() {
	float en = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec3 alt = arka(SCREEN_UV, 3.6);
	vec3 c;
	if (tur == 0) c = cadir(UV, en, alt);
	else if (tur == 1) c = kapi(UV, en, alt);
	else if (tur == 4) c = egil(UV, en, alt);
	else if (tur == 5) c = duman(UV, en, alt);
	else c = sis(UV, en, alt);
	if (tur < 2 || tur == 4) c *= mix(1.0, 1.0 - 0.80 * (kar(UV.x - 0.5) * 1.7 + kar(UV.y - 0.5) * 1.5), ss(0.0, 0.6, p));
	COLOR = vec4(c, 1.0);
}
