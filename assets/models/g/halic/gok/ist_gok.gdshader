// IST3D P8 — gök. Renkler GUN satırından türer (ist_gok.gd renk()), doğrusal verilir; çıktı sRGB (Compatibility gök renklerini sRGB sayar).
// TIME ve POSITION KULLANILMAZ: ikisi de radiance küpünü her karede yeniden kurdurur. Bulut kayması global uniform'dan gelir.
shader_type sky;
render_mode disable_fog;

global uniform float ist_gok_zaman;      // saniye; ist_gok.gd yürütür (radiance'ı kirletmez)

uniform sampler2D bulut : filter_linear, repeat_enable, hint_default_black;        // R üst ışığı, G örtü; 360° × (-2°…65,5°)
uniform sampler2D bulut_yan : filter_linear, repeat_enable, hint_default_black;    // R sol, G sağ ışığı
uniform sampler2D bulut_f : filter_linear, repeat_enable, hint_default_black;      // fırtına şeridi: R üst ışığı, G örtü (aynı izdüşüm)
uniform sampler2D tul : filter_linear_mipmap, repeat_enable, hint_default_black;           // R sirüs, G öbek, B fırtına tavanı
uniform vec3 tepe = vec3(0.19, 0.36, 0.67);
uniform vec3 orta = vec3(0.35, 0.45, 0.63);
uniform vec3 ufuk = vec3(0.54, 0.56, 0.59);
uniform vec3 pus = vec3(0.62, 0.64, 0.65);
uniform vec3 yer = vec3(0.36, 0.34, 0.31);
uniform vec3 isik_renk = vec3(0.89, 0.87, 0.85);    // bulutun güneş alan yüzü
uniform vec3 golge_renk = vec3(0.36, 0.42, 0.54);  // bulutun altı
uniform vec3 alt_renk = vec3(0.39, 0.34, 0.28);    // yerden ve ufuktan seken ışık
uniform vec3 hale_renk = vec3(1.0, 0.92, 0.75);
uniform float hale = 0.35;
uniform float ufuk_ates = 0.0;       // alçak güneşte ufuk boyunca sıcak kuşak
uniform float ufuk_isi = 0.0;        // açık günde ufkun hemen üstünde ılık, aydınlık kuşak
uniform vec2 bulut_sik = vec2(1.0);  // şerit kaç kat sıklaşır (x tam sayı: dikiş yok): büyük değer bulutu küçültür ve ufka indirir
uniform float kume = 1.0;            // küme bulutu örtüsü
uniform float sirus = 0.5;
uniform float obek = 0.0;
uniform float tavan = 0.0;           // fırtına tavanı
uniform float yildiz = 0.0;
uniform float disk = 0.0;            // gök diski: oyunun SkyBody topu varken 0
uniform float pus_boy = 14.0;        // büyük = ince pus
uniform float yon_kayma = 0.0;       // bulut şeridinin başlangıç yönü (0–1)
uniform vec3 ortam_carpan = vec3(1.0);   // yalnız ortam ışığı küpüne: gri kartla bugünkü ortama eşitlendi

vec3 cik(vec3 e) { return max(1.055 * pow(max(e, vec3(0.0)), vec3(0.41666667)) - 0.055, vec3(0.0)); }
float h31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 g21(vec2 i) { float a = h21(i) * 6.2831853; return vec2(cos(a), sin(a)); }
float vn2(vec2 p) {      // gradyan gürültüsü, 0..1
	vec2 i = floor(p), f = fract(p), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return 0.5 + 0.72 * mix(mix(dot(g21(i), f), dot(g21(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x), mix(dot(g21(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)), dot(g21(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x), u.y);
}
// yakın bulutun yuvarlak kabarıkları: her hücrede bir kubbe, komşusuna yumuşak kaynar. x güneşe bakan yüz (-1..1), y yükseklik (0 yarık, 1 tepe)
vec2 kubbe(vec2 p, vec2 g) {
	vec2 i = floor(p); float w = 0.0; vec2 t = vec2(0.0);
	for (int a = -1; a < 2; a++) { for (int b = -1; b < 2; b++) {
		vec2 c = i + vec2(float(a), float(b)); float h = h31(vec3(c, 4.1)); vec2 o = p - c - 0.18 - 0.64 * vec2(h31(vec3(c, 1.3)), h31(vec3(c, 2.7)));
		float R = 0.72 + 0.42 * h, y = 1.0 - dot(o, o) / (R * R), k = exp(y * 7.0); w += k; t += k * vec2(dot(o, g) / R, y);
	} }
	return t / w;
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	float yp = max(y, 0.0);
	vec3 s = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.3, 0.7, -0.5));
	float c = dot(d, s);
	float cp = max(c, 0.0);

	// ---- hava
	vec3 hava = mix(ufuk, orta, 1.0 - exp(-yp * 5.5));
	hava = mix(hava, tepe, 1.0 - exp(-yp * yp * 3.2 - yp * 0.55));
	float pb = exp(-yp * pus_boy);
	hava = mix(hava, pus, pb * 0.85);
	// alçak güneş: ufuk boyunca, güneşe doğru yoğunlaşan sıcak kuşak
	vec2 dh = normalize(d.xz + vec2(1e-5)), sh = normalize(s.xz + vec2(1e-5));
	float ca = dot(dh, sh) * 0.5 + 0.5;
	vec3 hr = hale_renk;
	hava = mix(hava, hr, ufuk_ates * exp(-yp * 5.0) * (0.12 + 0.88 * ca * ca * ca));
	hava = mix(hava, mix(vec3(0.86, 1.0, 1.16), hr * vec3(1.03, 1.0, 0.94), 0.30 + 0.55 * ca * ca) * dot(pus, vec3(0.3, 0.5, 0.2)) * (1.80 + 0.55 * ca * ca), ufuk_isi * exp(-yp * 7.5) * smoothstep(-0.01, 0.05, y));
	hava += hr * hale * (0.16 * pow(cp, 6.0) + 0.30 * pow(cp, 40.0) + 0.55 * pow(cp, 300.0) + 0.9 * ufuk_ates * pow(cp, 1500.0));

	// ---- yıldızlar
	if (yildiz > 0.0 && !AT_CUBEMAP_PASS && y > 0.0) {
		float st = 0.0;
		vec3 q = d * 170.0; vec3 i = floor(q); float h = h31(i);
		float kum = 0.5 + 0.5 * sin(d.x * 3.1 + 1.0) * sin(d.y * 4.3 + d.z * 2.7); kum = smoothstep(0.15, 0.85, kum * 0.55 + 0.45 * vn2(d.xz * 5.0 / (yp + 0.5) + 3.0));              // yıldızlar kümelenir
		if (h > 0.990 - 0.040 * kum) { vec3 o = vec3(h31(i + 7.1), h31(i + 3.7), h31(i + 11.9)) * 0.5 + 0.25; float r = length(q - i - o); float b = h31(i + 23.3); st = smoothstep(0.24, 0.02, r) * (0.10 + 0.70 * b * b * b + 2.4 * pow(b, 10.0)); }
		vec3 q2 = d * 420.0; vec3 i2 = floor(q2); float hh = h31(i2 + 5.5);
		if (hh > 0.997 - 0.026 * kum) { st += smoothstep(0.42, 0.05, length(q2 - i2 - 0.5)) * 0.09; }
		vec3 q3 = d * 34.0; vec3 i3 = floor(q3); float h3 = h31(i3 + 2.3);
		if (h3 > 0.985 - 0.050 * kum) { float r3 = length(q3 - i3 - 0.5 - 0.22 * (vec3(h31(i3 + 1.1), h31(i3 + 8.7), h31(i3 + 5.9)) - 0.5)); st += (smoothstep(0.045, 0.012, r3) * 1.7 + 0.05 * exp(-r3 * r3 * 160.0)) * (0.28 + 1.9 * pow(h31(i3 + 13.0), 3.0)); }      // tek tük iri yıldız, yumuşak hale
		hava += mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.88, 0.72), h31(i + 41.0)) * st * yildiz * smoothstep(0.08, 0.50, y) * (1.0 - 0.75 * pow(cp, 9.0));
	}

	// ---- yüksek ince bulut (düzlem izdüşümü): sirüs + öbek
	vec3 isk = isik_renk, glg = golge_renk;
	vec2 pd = mat2(vec2(0.57, 0.82), vec2(-0.82, 0.57)) * d.xz / (yp + 0.16);
	float lod = AT_CUBEMAP_PASS ? 4.0 : clamp(-log2(yp + 0.16) * 1.1 - 1.2, 0.0, 5.0);
	if (sirus + obek > 0.0 && y > 0.0) {
		vec4 t = textureLod(tul, pd * 0.135 + vec2(ist_gok_zaman * 0.00010, 0.31), lod);
		float si = t.r * sirus * smoothstep(0.10, 0.44, y);      // alçakta teller üst üste sıkışıp parmak izi gibi durur: orada söner
		float ob = 0.0;
		if (obek > 0.0) { ob = textureLod(tul, pd * 0.21 + vec2(ist_gok_zaman * 0.00016, 0.77), lod).g * obek * smoothstep(0.02, 0.22, y); }
		float ince = clamp(si + ob, 0.0, 1.0);
		vec3 rs = isk * (0.62 + 0.5 * pow(cp, 5.0)) + glg * 0.35;
		hava = mix(hava, rs, ince * 0.78);
	}

	// ---- güneş diski (isteğe bağlı)
	hava += hr * disk * smoothstep(0.99962, 0.99990, c) * 1.2;

	// ---- fırtına: üst üste binen basık küme sıraları (hazır ışıklı şerit, tek okuma), arkasında koyu tavan; ufukta tek soğuk yarık + yağmur perdesi
	if (tavan > 0.0 && y > -0.03) {
		float az = atan(d.x, -d.z) / 6.2831853, el = degrees(asin(clamp(y, -1.0, 1.0)));
		vec3 iss = isk * vec3(0.95, 1.01, 1.03), koyu = glg * 0.52, acik = iss * 0.98;          // soğuk ışık
		float g1 = vn2(vec2(az * 7.0, 9.1)), g3 = vn2(vec2(az * 40.0 + yp * 9.0, 6.3)), kal = vn2(d.xz / (yp + 0.45) * 0.9 + 21.0);
		vec3 psk = pus * vec3(0.93, 1.0, 1.12), yr = mix(psk * 0.84, psk * 1.16, smoothstep(0.38, 0.64, g1) * smoothstep(0.0, 0.06, yp));                    // açıklık: bir yönde parlak, başka yönde donuk
		float ust_ = vn2(vec2(az * 15.0 + el * 0.05, el * 0.115 + 2.0)) * 0.62 + vn2(vec2(az * 41.0, el * 0.30 + 5.0)) * 0.38;      // kütlelerin arasından görünen üst örtü: düz renk kalmaz
		vec3 ct = mix(yr, mix(koyu, acik, 0.42 + 1.25 * (ust_ - 0.5)), smoothstep(0.10, 0.26, yp));                                            // sıraların arkasındaki tavan
		vec2 fu = vec2(az + yon_kayma + ist_gok_zaman * 0.00005, 1.0 - (el + 2.0) / 67.5);
		vec2 b = textureLod(bulut_f, fu, 0.0).rg;
		float dt = AT_CUBEMAP_PASS ? 0.5 : textureLod(tul, vec2(fu.x * 22.0, fu.y * 4.1), 0.0).b;
		float a = clamp(b.g + (dt - 0.5) * 1.8 * b.g * (1.0 - b.g), 0.0, 1.0) * smoothstep(0.02, 0.10, fu.y);
		float li = b.r; float dt2 = AT_CUBEMAP_PASS ? 0.5 : textureLod(tul, vec2(fu.x * 58.0 + 0.3, fu.y * 10.5), 0.0).b;      // yakın bakışta kabarık ayrıntı: büyütülen şerit sürülmüş boya gibi durmaz
		li += ((dt - 0.5) * 0.075 + (dt2 - 0.5) * 0.060) * smoothstep(0.15, 0.55, li) * b.g;      // az: hacmi şerit taşır, gürültü leke yapar
		li = smoothstep(0.15, 0.90, li) * 1.10; li = li * (0.80 + 0.45 * li) * (1.16 - 0.34 * smoothstep(0.34, 0.66, kal));   // geniş ton oynaması: gökyüzü tek renk olmaz
		vec3 cb = mix(koyu, acik, clamp(li, 0.0, 1.0)) + iss * 0.10 * pow(1.0 - b.g, 2.0) * step(0.02, b.g);
		cb = mix(cb, mix(pus, koyu, 0.25), exp(-yp * 11.0) * 0.42);                                                        // hava perspektifi
		ct = mix(ct, cb, a);
		ct = mix(ct, mix(koyu, acik, 0.22 + 0.25 * (1.0 - kal)), smoothstep(48.0, 62.0, el));                             // tepe: şeridin bittiği yer
		// tavanın altından sarkan yırtık parçalar: alt kenar cetvelle kesilmiş gibi bitmez
		float sac = smoothstep(0.50, 0.70, vn2(vec2(az * 44.0 + el * 0.12, el * 0.34 + 3.0)) * 0.60 + vn2(vec2(az * 150.0 + el * 0.25, el * 0.95)) * 0.40) * smoothstep(3.2, 6.5, el) * smoothstep(13.0, 8.0, el);
		sac = clamp(sac + (dt - 0.5) * 3.2 * sac * (1.0 - sac) + (dt2 - 0.5) * 2.0 * sac * (1.0 - sac) - 0.10, 0.0, 1.0);
		sac *= smoothstep(0.42, 0.66, vn2(vec2(az * 9.0 + 4.0, 1.7)));      // yalnız birkaç yerde öbek
		ct = mix(ct, mix(mix(koyu, acik, 0.20), psk, 0.35), sac * 0.62 * a);      // yalnız kütlenin üstünde: kopuk fırça lekesi kalmaz
		// uzak yağmur: tavandan ufka eğik inen, tel tel, kenarı dağılan perdeler
		float ay_ = az + yp * 0.13, pr = vn2(vec2(ay_ * 9.0, 9.1)) * 0.80 + vn2(vec2(ay_ * 26.0, 2.7)) * 0.20, tel = vn2(vec2(ay_ * 90.0, yp * 2.0 + 6.3)) * 0.6 + vn2(vec2(ay_ * 260.0, yp * 3.0)) * 0.4;
		float yag = smoothstep(0.62, 0.36, pr) * (0.80 + 0.45 * (tel - 0.42)) * smoothstep(0.30, 0.15, yp);
		ct = mix(ct, mix(koyu, pus, 0.12), clamp(yag * 1.15, 0.0, 1.0) * 0.90);
		ct = mix(ct, psk * 0.90, exp(-yp * 30.0) * 0.55);
		hava = mix(hava, ct, tavan * smoothstep(-0.02, 0.02, y));
	}

	// ---- küme bulutları: 360° şerit, üç yönlü hazır ışık
	if (kume > 0.0 && y > -0.03) {
		float az = atan(d.x, -d.z) / 6.2831853 * bulut_sik.x + yon_kayma + ist_gok_zaman * 0.000022;
		float el = degrees(asin(clamp(y, -1.0, 1.0))) * bulut_sik.y;
		float v = 1.0 - (el + 2.0) / 67.5;
		if (v > 0.0) {
			vec2 b1 = textureLod(bulut, vec2(az, v), 0.0).rg, b2 = textureLod(bulut_yan, vec2(az, v), 0.0).rg;
			vec4 b = vec4(b2, b1);
			// kenar ayrıntısı: şeridin çözünürlüğünün üstünde lif ve kabarık; gövdeye dokunmaz
			float dt = AT_CUBEMAP_PASS ? 0.5 : textureLod(tul, vec2(az * 30.0, v * 5.6), 0.0).b;
			// yakın (yüksek) bulutta şerit büyütülür: üstüne hesaplı kabarıklar biner, kenar da onlarla kıvrılır
			float kbg = AT_CUBEMAP_PASS || bulut_sik.x > 1.5 ? 0.0 : smoothstep(0.16, 0.40, yp) * step(0.02, b.a); vec2 kb = vec2(0.0, 0.62);
			if (kbg > 0.0) {
				vec2 kg = normalize(vec2(dot(s, vec3(-dh.y, 0.0, dh.x)), (s.y - d.y) * 1.2) + vec2(1e-4)), kp = vec2(az * 360.0, el); kp += (vec2(vn2(kp * 0.35), vn2(kp * 0.35 + 31.0)) - 0.5) * 0.9 + (dt - 0.5) * 0.8; kp = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * kp; kg = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * kg;
				kb = kubbe(kp * 0.30, kg) * 0.55 + kubbe(kp * 0.72 + 7.3, kg) * 0.30 + kubbe(kp * 1.7 + 3.1, kg) * 0.15;
				b.a = clamp(b.a + (kb.y - 0.62) * 2.2 * kbg * b.a * (1.0 - b.a), 0.0, 1.0);
			}
			b.a = clamp(b.a + (dt - 0.5) * mix(1.9, 0.9, smoothstep(0.20, 0.55, b.b)) * mix(1.0, 1.35, smoothstep(0.25, 0.60, yp)) * b.a * (1.0 - b.a), 0.0, 1.0);      // taban ve gölge yanı daha çok tüylenir
			float a = mix(b.a, smoothstep(0.12, 0.80, b.a), mix(0.0, 0.50, smoothstep(0.26, 0.64, b.b))) * smoothstep(0.0, 0.05, v);      // ışıklı üst kenar net, taban yumuşak
			a = smoothstep(1.0 - kume, 1.0 - kume * 0.15, a + (1.0 - kume) * a) * smoothstep(0.0, 0.03, y + 0.004);
			vec3 sag = vec3(-dh.y, 0.0, dh.x);
			float sr = dot(s, sag), sb = dot(s.xz, dh);
			vec2 w = vec2(max(-sr, 0.0), max(sr, 0.0)); w *= w;
			float wu = s.y * abs(s.y), wf = sb < 0.0 ? sb * sb : 0.0, wb = sb > 0.0 ? sb * sb : 0.0;
			float yan = (b.r + b.g) * 0.5;
			float is = b.r * w.x + b.g * w.y + b.b * max(wu, 0.0) + (0.14 + 0.98 * yan * mix(b.b, 1.0, 0.25)) * wf + (0.30 * yan + 0.10) * wb;
			float gy = (sr > 0.0 ? b.g - b.r : b.r - b.g) * clamp(abs(sr) * 1.7, 0.0, 1.0);      // güneşe dönük yan (+) / arka yan (-)
			is = max(is + 0.55 * gy * (0.35 + 0.65 * b.b), 0.0); is *= mix(1.0, mix(0.62, 1.12, smoothstep(0.22, 0.86, b.b + 0.22 * (yan - 0.45))), 0.85 * (1.0 - wf));      // gövdenin içi: kubbe üstleri açık, araları ve altı koyu
			vec2 sg = normalize(vec2(sr, (s.y - d.y) * 1.2) + vec2(1e-4)); float knr = clamp(dot(vec2(b.g - b.r, (b.b - 0.42) * 1.5), sg) * 1.9 + 0.22, 0.0, 1.0);      // bu kenar ışığa mı bakıyor
			float yakin = pow(cp, 7.0) * mix(0.10, 1.0, knr);
			is += pow(1.0 - b.a, 0.9) * wb * yakin * (0.55 + 1.5 * clamp(gy + 0.12, 0.0, 0.5));      // kenar ışığı yalnız güneşe yakın bulutta ve güneş yanında
			is *= mix(0.42, 1.34, smoothstep(0.12, 0.72, is));                       // ışıklı yüz ile gölge birbirinden ayrılır
			is += (kb.x * 0.40 + (kb.y - 0.62) * 0.46) * kbg * smoothstep(0.35, 0.95, b.a) * (0.45 + 0.55 * smoothstep(0.10, 0.60, is));
			is += (dt - 0.5) * 0.26 * b.a * smoothstep(0.15, 0.6, is);                 // gövdenin içinde ince kabarık dokusu
			is = min(is, 0.66 + 0.34 * (1.0 - exp(-max(is - 0.66, 0.0) / 0.34)));          // tepe parlaklığı yumuşak omuzla sınırlı: beyazda hacim kaybolmaz
			is *= mix(1.0, mix(0.74, 1.05, smoothstep(0.30, 0.95, b.b)), wf);              // güneş bakanın arkasında: gövde düz beyaz kalmaz, tepeden aşağı ton iner
			is += yildiz * (0.8 + 4.2 * pow(cp, 5.0)) * b.a * (1.0 - b.a) * (0.12 + 0.88 * knr);                                  // gece: aya bakan kenarda ince gümüş çizgi
			is *= 1.0 - 0.55 * wb * pow(cp, 10.0) * b.a;                                  // güneşin önündeki bulutun gövdesi koyu kalır
			// arkadan ışık: gövde gölgede kalır, yalnız güneşe bakan ince kenar yanar (alçak güneşte belirgin)
			float ark = smoothstep(-0.05, 0.55, sb) * smoothstep(0.55, 0.10, s.y);
			is *= mix(1.0, 0.50 + 0.70 * (1.0 - b.a) * mix(0.12, 1.45, knr * knr) + 0.45 * smoothstep(0.62, 0.95, max(gy + 0.55, 0.0) * b.b), ark);
			glg *= mix(1.0, 0.74, ark);
			vec3 cb = mix(isk, isk * hr * 1.12, ark * 0.6) * is * 1.10 + glg * (0.34 + 0.40 * b.b) + alt_renk * 0.16 * (1.0 - b.b);
			// arkadan ışıkta gövde düz siluet kalmaz: ince ve üst yerler ışığı geçirir, kalın çekirdek serin ve koyu
			float hac = smoothstep(0.20, 0.74, b.b * 0.60 + yan * 0.40 + (dt - 0.5) * 0.22);
			cb *= mix(vec3(1.0), mix(vec3(0.66, 0.66, 0.78), vec3(1.26, 1.20, 1.12), hac), ark);
			cb += hr * hale * (pow(cp, 16.0) * 1.5 + pow(cp, 90.0) * 2.5) * (1.0 - b.a) * mix(0.12, 1.0, knr);                    // güneşin dibinde yanan ince kenar
			cb += hr * ark * pow(cp, 9.0) * 1.25 * knr * smoothstep(0.05, 0.9, 4.0 * b.a * (1.0 - b.a));      // güneşin yanındaki bulutta ince altın hat; uzaklaştıkça söner
			cb += hr * ufuk_ates * (0.10 + 0.22 * ca * ca) * (1.0 - b.b) * (0.4 + 0.6 * b.a);      // tabana ufuktan vuran sıcak ışık
			cb *= mix(1.0, mix(0.50, 1.10, smoothstep(0.35, 0.97, c)), min(yildiz, 1.0));      // gece: aydan uzaktaki bulut koyulaşır
			cb = mix(cb, hava, clamp(exp(-yp * 5.0) * 0.74, 0.0, 1.0));             // hava perspektifi
			hava = mix(hava, cb, a);
		}
	}

	// ---- ufkun altı
	hava = mix(hava, mix(pus, yer, clamp(-y * 6.0, 0.0, 1.0)), smoothstep(0.0, -0.02, y));
	if (AT_CUBEMAP_PASS) { hava *= ortam_carpan * mix(1.0, 0.45, smoothstep(-0.02, -0.30, y)); }      // yerden seken pay: gri kartla bugünküne indirildi
	COLOR = cik(hava) + (h31(vec3(FRAGCOORD.xy, 1.7)) - 0.5) / 255.0;      // ince kumlama: gece göğünde basamak olmasın
}
