// Oylama 1 ("alev çubuğun ucunda ayrı bir damla"): tek damla yerine dipten kavrayan, dil dil yükselen, kopup giden alev;
// kıvılcımlı. assets/shaders/flame.gdshader'ın yerine geçer (hale ve kuşbakışı aynı).
// Alev ve ışık halesi (Flame): kameraya dönen dörtgen üstünde yumuşak kenarlı, titreyen, aşağıdan yukarı incelen alev
// (mode 0) ya da yuvarlak sıcak hale (mode 1). Saydam karışım (eskiden toplamalıydı): karanlıkta aynı görünür, gündüz
// parlak gökte ya da duvarda beyaza dönmez (26'da Fatih'in girişinde surdaki yangın bembeyaz bir lekeydi).
// Çoklu ağda (MultiMesh) her örneğin evresi dünyadaki yerinden gelir: yan yana iki alev aynı anda titremez.
// Alev yukarıdan bakılınca (uçan Nihat, kuşbakışı) dik kalan dörtgen kenarından görünüp çizgiye/kareye dönüyordu: bakış
// dikleştikçe dörtgen kameraya yatar, alevin ortasına taşınır ve biçim dil dil yanan yuvarlak bir ateşe (çevresi kızıl
// diller, ortası sarı kor) geçer.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;

uniform int mode = 0;
uniform vec4 core_color : source_color = vec4(1.0, 0.93, 0.62, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.42, 0.08, 1.0);
uniform float energy = 1.6;
uniform float speed = 1.0;
uniform float flicker = 0.25;
// Parçacıklarda (CPUParticles3D renk eğrisi): örnek rengi alevi boyar ve sönümler
uniform bool use_color = false;
// Gün ışığı (0 gece, 1 gündüz; Flame.update_day gökyüzünden yazar): duran haleler gündüz söner (gün ışığında ateşin
// halesi görünmez). Parçacıklar (patlamanın ateş topu) sönmez.
uniform float day = 0.0;

varying flat float v_phase;      // flat: aradeğerlemenin son basamağı hash'i satır satır çiziyordu
varying float v_top;       // alev: yukarıdan bakış payı; hale: yakınlık sönümü
varying float v_oran;      // boy / en
varying float v_buyuk;     // 0 mum, 1 kamp ateşi: büyük alev çalkalanır, kopar, kıvılcım ve is atar; mum alevi durgun damladır
varying vec2 v_pay;        // dörtgenin alevden taşan payı (kopan parçalar, kıvılcım ve is için yer)
varying flat float v_glow; // titreme: alevin her yerinde aynı, köşede hesaplanır

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.07 + vec2(7.1, 3.3)) * 0.4;
}

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 o = MODEL_MATRIX[3].xyz;
	// Evre: iki metrelik göze + örnek sırası + en. Yerin kendisinden gelince elde taşınan alev her karede biçim atlıyordu.
	v_phase = fract(hash(floor(o.xz * 0.5) + vec2(floor(o.y * 0.5) * 3.7)) + float(INSTANCE_ID) * 0.381 + floor(sc.x * 20.0) * 0.27);
	float t = TIME * speed + v_phase * 17.0;
	v_glow = 1.0 - flicker + flicker * (0.6 * noise(vec2(t * 3.1, v_phase * 9.0)) + 0.4 * noise(vec2(t * 7.3, 2.0)));
	v_oran = clamp(sc.y / max(sc.x, 0.001), 0.7, 4.0);
	v_buyuk = smoothstep(0.1, 0.27, sc.y);
	v_pay = vec2(1.0);
	vec3 cam_r = INV_VIEW_MATRIX[0].xyz;
	vec3 cam_u = INV_VIEW_MATRIX[1].xyz;
	vec3 w;
	if (mode == 0) {
		// Yandan: dik kalır, yalnız kendi ekseninde kameraya döner. Yukarıdan: kameraya yatar, alevin ortasına oturur.
		vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - (o + vec3(0.0, sc.y * 0.4, 0.0)));
		float top = smoothstep(0.5, 0.9, to_cam.y);
		v_top = top;
		v_pay = mix(vec2(1.35, 1.5), vec2(1.0), top);
		vec3 hr = vec3(cam_r.x, 0.0, cam_r.z);
		vec3 right = length(hr) > 1e-4 ? normalize(hr) : vec3(1.0, 0.0, 0.0);
		vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), cam_u, top));
		float hy = mix(sc.y, sc.x * 1.25, top) * v_pay.y;
		float wx = mix(sc.x, sc.x * 1.25, top) * v_pay.x;
		w = o + right * VERTEX.x * wx + up * (VERTEX.y - 0.5 * top) * hy + vec3(0.0, sc.y * 0.3 * top, 0.0);
	} else {
		// Halenin içinden geçen kamera: dörtgen bütün ekranı turuncuya boyuyor, yakın düzlemi aşınca bir karede yok oluyordu (30o,
		// meşalenin yanı). Derinliği çapının yarısından azalınca yumuşakça sönsün; daha uzaktan görünüşü aynı.
		v_top = smoothstep(0.06, 0.45, -(VIEW_MATRIX * vec4(o, 1.0)).z / max(sc.x, 0.001));
		w = o + cam_r * VERTEX.x * sc.x + cam_u * VERTEX.y * sc.y;
	}
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	// ASCI 44: patlama parıltısı surun içine girince düz çizgiyle kesiliyordu: parçacık halesinin derinliği 1,6 m yakına yazılır
	vec4 kp = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (mode == 1 && use_color) {
		vec4 yk = PROJECTION_MATRIX * vec4(VERTEX.xy, min(VERTEX.z + 1.6, -0.12), 1.0);
		kp.z = yk.z / yk.w * kp.w;
	}
	POSITION = kp;
}

void fragment() {
	float t = TIME * speed + v_phase * 17.0;
	float glow = v_glow;
	vec2 uv = UV;
	if (mode == 0) {
		// Tek akan gövde (oylama 2: üç ayrı dil "düz, sivri sarı şeritler" gibiydi). Gürültü yukarı akar: gövdeyi salındırır,
		// tepesini düzensiz yırtar, uçta parça koparır. Dip mavimsi ve saydam, gövde turuncu, yalnız içi sarı.
		float y = (1.0 - uv.y) * v_pay.y;         // 0 dip, 1 alevin boyu, üstü pay
		float x = (uv.x - 0.5) * v_pay.x;
		float b = v_buyuk;
		float yl = y * v_oran;
		float sg = v_phase * 31.0;
		float yuk = clamp(y, 0.0, 1.2);
		float xx = x + (fbm(vec2(sg, yl * 0.8 - t * 1.25)) - 0.5) * mix(0.12, 0.6, b) * yuk
			+ (fbm(vec2(x * 2.4 + sg * 1.7, yl * 1.6 - t * 2.0)) - 0.5) * mix(0.03, 0.66, b) * smoothstep(0.05, 0.8, y);
		float yy = y * (1.0 + b * 1.5 * (fbm(vec2(xx * 3.1 - sg, yl * 0.45 - t * 1.05)) - 0.36));
		float pr = pow(max(1.0 - yy, 0.0), mix(0.8, 0.62, b)) * mix(smoothstep(-0.1, 0.34, y), 0.72 + 0.28 * smoothstep(0.0, 0.25, y), b);
		float w = mix(0.24, 0.43, b) * pr;
		float f = max(1.0 - (xx * xx) / max(w * w, 0.00002), -1.6);
		float er = fbm(vec2(xx * 3.6 + sg, yl * 1.9 - t * 2.5)) * 0.7 + noise(vec2(xx * 9.0 - sg, yl * 5.0 - t * 4.6)) * 0.3;
		f += (er - 0.5) * b * (0.55 + 2.9 * yuk) - 3.0 * smoothstep(0.72, 1.0, yy);      // uçta en sıfıra inince saç teli gibi çizgi kalmasın
		float a = smoothstep(0.0, mix(0.5, 0.75, b), f) * smoothstep(0.0, mix(0.05, 0.2, b), y - x * x * 0.5);
		float isi = clamp(f * 0.8 - yuk * mix(0.32, 0.6, b) + mix(0.14, 0.05, b) + (er - 0.5) * 0.5 * b, 0.0, 1.0);
		// Uçtan kopup yükselirken küçülen parçalar
		for (int k = 0; k < 2; k++) {
			float ft = t * 0.62 + float(k) * 0.5 + sg;
			float o = fract(ft);
			vec2 c = vec2((hash(vec2(floor(ft), sg)) - 0.5) * 0.34 - (xx - x) * 0.6, 0.7 + 0.62 * o);
			float d = length((vec2(x, y) - c) * vec2(1.0, 0.62)) / (0.1 * (1.15 - o));
			float kp = smoothstep(1.0, 0.25, d + (er - 0.5) * 1.5) * smoothstep(0.0, 0.2, o) * (1.0 - o) * b;
			isi = mix(isi, 0.22, kp * (1.0 - a));
			a = max(a, kp * 0.9);
		}
		float core = smoothstep(0.5, 0.98, isi);
		vec3 kizil = edge_color.rgb * vec3(0.85, 0.3, 0.14);
		vec3 col = mix(kizil, edge_color.rgb, smoothstep(0.0, 0.26, isi));
		col = mix(col, mix(edge_color.rgb, core_color.rgb, 0.36), smoothstep(0.24, 0.66, isi));
		col = mix(col, core_color.rgb, core * 0.8);
		// Dip: mumda fitilin çevresi, ateşte yalnız gövdenin dış eteği mavi (ortası turuncu kalır; tümü mavileşince kirli beyaz oluyordu)
		float mavi = smoothstep(mix(0.24, 0.2, b), 0.01, y) * (1.0 - core * 0.6) * mix(1.0, 1.0 - smoothstep(0.25, 0.8, f), b);
		col = mix(col, vec3(0.1, 0.24, 0.95), mavi * 0.6);
		col = mix(col, edge_color.rgb * vec3(1.0, 0.8, 0.6), b * 0.5 * smoothstep(0.26, 0.04, y) * (1.0 - mavi));
		a *= (1.0 - 0.45 * mavi) * mix(0.97, 0.93, b);
		col /= mix(1.0, energy, 0.55);      // parlaklık çarpanı renkleri aka çeviriyordu
		if (b > 0.5) {
			b = b * 2.0 - 1.0;
			// İnce is: alevin üstünde dağılan saydam duman (parçacıkta yok)
			if (!use_color) {
				float du = smoothstep(0.62, 1.0, y) * smoothstep(1.49, 1.12, y) * smoothstep(0.5, 0.12, abs(x)) * 0.26 * b;
				if (du > 0.0) { du *= smoothstep(0.42, 0.8, fbm(vec2(xx * 2.2 + sg, yl * 0.9 - t * 0.85))); }
				float top_a = a + du * (1.0 - a);
				col = mix(vec3(0.075, 0.066, 0.06) * (1.0 + 2.0 * day), col, a / max(top_a, 0.001));
				a = top_a;
			}
			// Kıvılcım: kopup savrulan küçük köz noktaları (kare değil yuvarlak)
			for (int k = 0; k < 5; k++) {
				float fk = float(k) + sg;
				float ft = t * (0.36 + 0.13 * fract(fk * 1.7)) + fract(fk * 0.61);
				float o = fract(ft);
				float h0 = hash(vec2(floor(ft), fk));
				vec2 c = vec2((h0 - 0.5) * (0.3 + 0.75 * o) + 0.07 * sin(t * 4.0 + fk * 5.0) * o, 0.25 + o * (0.85 + 0.35 * h0));
				float kb = smoothstep(1.0, 0.35, length((vec2(x, y) - c) * vec2(1.0, v_oran)) / (0.019 * (1.15 - 0.6 * o))) * smoothstep(1.0, 0.7, o) * step(0.05, o) * b;
				col = mix(col, mix(edge_color.rgb, core_color.rgb, 0.55 - 0.4 * o) * 1.25, kb);
				a = max(a, kb);
			}
		}
		// Yukarıdan: yuvarlak ateş, çevresinde dönen kızıl diller, ortada sarı kor (yandan bakılan alevde karışmaz)
		if (v_top > 0.0) {
			vec2 p = (UV - vec2(0.5)) * 2.0;
			float r = length(p);
			float ang = atan(p.y, p.x);
			vec2 cs = vec2(cos(ang), sin(ang));
			float tn = noise(cs * 2.2 + vec2(t * 1.3, v_phase * 7.0)) * 0.65 + noise(cs * 4.5 + vec2(-t * 2.1, 3.0)) * 0.35;
			float rr = r * (0.8 + 0.55 * tn) * (0.92 + 0.08 * glow);
			float a_top = smoothstep(0.95, 0.45, rr);
			float core_top = smoothstep(0.6, 0.0, r * (0.9 + 0.3 * tn));
			vec3 col_top = mix(edge_color.rgb * vec3(0.95, 0.6, 0.45), edge_color.rgb, smoothstep(0.95, 0.55, rr));
			col_top = mix(col_top, core_color.rgb, core_top);
			col = mix(col, col_top, v_top);
			a = mix(a, a_top * (0.8 + 0.2 * core_top), v_top);
		}
		ALBEDO = col * energy * glow;
		ALPHA = clamp(a, 0.0, 1.0);
		if (use_color) {
			ALBEDO *= mix(vec3(1.0), COLOR.rgb * 1.3, 0.6);
			ALPHA *= COLOR.a;
		}
	} else {
		float r = length(uv - vec2(0.5)) * 2.0;
		float a = exp(-r * r * 4.0) * (1.0 - smoothstep(0.85, 1.0, r));
		float hot = exp(-r * r * 30.0);
		// Parlaklık saydamlıkta: karanlıkta eski toplamalı hale ile aynı (renk × parlaklık), aydınlıkta yalnız ılık bir pus
		ALBEDO = mix(edge_color.rgb, core_color.rgb, hot);
		ALPHA = clamp(a * energy * glow, 0.0, 1.0) * v_top;
		if (use_color) {
			ALBEDO *= mix(vec3(1.0), COLOR.rgb * 1.3, 0.7);
			ALPHA *= COLOR.a;
		} else {
			ALPHA *= 1.0 - 0.85 * day;
		}
	}
}
