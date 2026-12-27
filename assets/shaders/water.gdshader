// Low-poly su: köşeli (düz gölgeli) dalgalar, uzaklığa göre renk, kıyıda köpük.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;

uniform vec4 shallow_color : source_color = vec4(0.09, 0.36, 0.46, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.18, 0.30, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 0.96, 0.97, 1.0);
uniform float wave_height = 0.35;
uniform float shore_z = 0.0;
uniform float foam_width = 4.0;
uniform vec4 under_color : source_color = vec4(0.05, 0.30, 0.36, 1.0);
// Kameranın yakınında dalgalar yatışır: yüzerken dalga kameranın içinden geçmesin.
uniform float calm_inner = 5.0;
uniform float calm_outer = 28.0;
// Gök yansıması (Compatibility'de gerçek yansıma yok): yatay bakışta su gökyüzü rengine döner
uniform vec4 sky_tint : source_color = vec4(0.62, 0.78, 0.9, 1.0);
uniform float fresnel_strength = 0.5;
// İnce kırışıklık ve güneş pırıltısı
uniform float ripple = 0.25;
uniform float glint = 0.8;
// Akarsu: kırışıklık ve pırıltı akış yönünde kayar; akıntı yönünde uzamış köpük çizgileri (0: kapalı, deniz)
uniform vec2 flow = vec2(0.0, 0.0);
uniform float streaks = 0.0;
// Rüzgârın kırdığı dalga tepelerinde seyrek köpük (durgun dere ve göllerde kendiliğinden kapanır)
uniform float kopuk = 0.5;

varying vec3 world_pos;
varying float wave;
varying vec2 dalga_egim;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float waves(vec2 p, float t) {
	return sin(p.x * 0.13 + t * 1.1) * 0.5
		+ sin(p.y * 0.19 - t * 0.8) * 0.35
		+ sin((p.x + p.y) * 0.06 + t * 0.5) * 0.6
		+ sin((p.x - p.y) * 0.31 + t * 1.7) * 0.15;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave = waves(w.xz, TIME);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float near = smoothstep(calm_inner, calm_outer, length(w.xz - cam.xz));
	VERTEX.y += wave * wave_height * mix(0.12, 1.0, near);
	world_pos = w;
	vec4 fz = cos(vec4(w.x * 0.13 + TIME * 1.1, w.z * 0.19 - TIME * 0.8, (w.x + w.z) * 0.06 + TIME * 0.5, (w.x - w.z) * 0.31 + TIME * 1.7)) * vec4(0.065, 0.0665, 0.036, 0.0465);
	dalga_egim = vec2(fz.x + fz.z + fz.w, fz.y + fz.z - fz.w) * wave_height * mix(0.12, 1.0, near);
}

void fragment() {
	// Yumuşak gölgeleme: normal, dalganın kendi eğiminden (ekran türevi üçgen üçgen kırılıyor, işareti de ters çıkıyordu:
	// deniz güneşi hiç almıyor, göğün yer yarısıyla aydınlanıyordu). Yalnız alttan bakınca ters çevrilir.
	vec3 up_n = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 dalga_n = normalize((VIEW_MATRIX * vec4(-dalga_egim.x, 1.0, -dalga_egim.y, 0.0)).xyz);
	if (!FRONT_FACING) {
		up_n = -up_n;
		dalga_n = -dalga_n;
	}
	NORMAL = dalga_n;
	// Alçak bakış: uzun dalga ve yansıma farkı yatışır (yakın dalgalar kameraya doğru uzamış çizgi gibi duruyordu)
	float alcak = 1.0 - smoothstep(0.04, 0.42, abs(dot(VIEW, up_n)));
	// İnce kırışıklıklar: dünya koordinatında küçük dalgacıkların eğimi normale eklenir
	vec2 q = world_pos.xz - flow * TIME;
	float t = TIME;
	// ASCI 44: dalgacıklar 7 m'lik gürültüyle bükülüyordu: yüzey ağaç damarı gibi uzamış gri lekelere katlanıyordu (plastik
	// deniz). Şimdi sivri tepeli on bir dalgacık (9 m'den 25 cm'ye), her biri bir sonrakini tepesine doğru çeker; piksele
	// sığmayan söner (uzakta kaynama yok, iş de azalır), rüzgâr öbek öbek eser
	vec2 bk = q + (vec2(vnoise(q * 0.11 + t * 0.05), vnoise(q * 0.11 + 19.7 - t * 0.04)) - 0.5) * 1.6;
	float px = max(length(dFdx(q)), length(dFdy(q)));
	float ruzgar = 0.55 + 0.9 * vnoise(q * 0.03 + t * 0.02);
	vec2 egim = vec2(0.0);
	float tepe = 0.0;
	float kk = 1.05;
	float uzun = 1.0 - 0.45 * alcak;
	float ag = 0.42;
	for (int i = 0; i < 16; i++) {      // son beşi (18–4 cm) yalnız göz suya yakınken
		float son = 1.0 - smoothstep(0.35, 1.4, kk * px);
		if (son <= 0.0) {
			break;
		}
		float fi = float(i);
		float aci = 0.9 + sin(fi * 2.399 + 0.7) * 1.35;
		vec2 yn = vec2(cos(aci), sin(aci));
		vec2 yd = vec2(-yn.y, yn.x);
		float yan = dot(yd, bk) * kk * 0.37 + fi * 2.1;      // tepe çizgisi eğrilir, kısa kalır
		float fz = dot(yn, bk) * kk - t * sqrt(kk) * 1.9 + fi * fi * 1.7 + 1.2 * sin(yan);
		float e = exp(sin(fz) - 1.0);
		float d = e * cos(fz) * ag;
		egim += (yn + yd * (0.44 * cos(yan))) * d * son * (i < 5 ? uzun : 1.0);
		bk -= yn * d * 0.4 / kk;
		tepe += e * ag * son * step(fi, 4.5);
		kk *= 1.4;
		ag = i < 4 ? ag * 1.24 : (i < 10 ? ag * 0.93 : ag * 1.02);      // uzun dalga hafif: yatay bakışta uzamış leke olmasın
	}
	egim *= 0.42 * ruzgar;
	vec3 rip_w = normalize(vec3(-egim.x, 1.0, -egim.y));
	vec3 rip_v = normalize((VIEW_MATRIX * vec4(rip_w, 0.0)).xyz);
	if (FRONT_FACING) {
		NORMAL = normalize(NORMAL + (rip_v - up_n) * ripple / max(0.3, 1.0 - 2.0 * ripple));
		// Ufkun altına düşen yansıma gerçekte bir başka dalgaya çarpar, yine göğü gösterir: ufkun hemen üstünde kesilir
		vec3 yans = reflect(-VIEW, NORMAL);
		float yry = dot(yans, up_n);
		yans += up_n * (0.5 * (yry + 0.06 + sqrt((yry - 0.06) * (yry - 0.06) + 0.0015)) - yry);
		NORMAL = normalize(VIEW + normalize(yans));
	}
	if (!FRONT_FACING) {
		// Alttan bakınca (dalış): düz, bulanık yüzey
		ALBEDO = under_color.rgb;
		EMISSION = under_color.rgb * 0.6;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		vec3 cam = INV_VIEW_MATRIX[3].xyz;
		float dist = clamp(length(world_pos.xz - cam.xz) / 220.0, 0.0, 1.0);
		vec3 col = mix(shallow_color.rgb, deep_color.rgb, dist);
		// Dalga tepeleri biraz açık
		col = mix(col, shallow_color.rgb * 1.25, smoothstep(0.6, 1.3, wave) * 0.5);
		col = mix(col, shallow_color.rgb * 1.2, smoothstep(1.5, 2.7, tepe) * 0.35);
		col *= 0.88 + 0.16 * ruzgar;
		// Kıyı köpüğü: kıyı çizgisine yakın, dalgayla titreşen şerit
		float to_shore = world_pos.z - shore_z;
		float foam = smoothstep(foam_width, 0.0, abs(to_shore + sin(world_pos.x * 0.4 + TIME * 1.5) * 0.8));
		if (foam > 0.0) {      // düz fırça izi gibiydi: köpük parça parça
			foam *= smoothstep(0.36, 0.66, vnoise(world_pos.xz * 2.3 + t * 0.25) * 0.5 + vnoise(world_pos.xz * 6.1 - t * 0.35) * 0.3 + vnoise(world_pos.xz * 15.0 + t * 0.4) * 0.2);
		}
		col = mix(col, foam_color.rgb, foam * 0.85);
		if (streaks > 0.0) {
			// Akıntı çizgileri: akış yönünde uzun, enine ince lekeler; akıntıyla birlikte kayar
			vec2 sq = (world_pos.xz - flow * TIME) * vec2(0.18, 1.7);
			float n = vnoise(sq) * 0.65 + vnoise(sq * 2.3 + 7.1) * 0.35;
			col = mix(col, foam_color.rgb, smoothstep(0.66, 0.86, n) * streaks);
		}
		// Kırılan tepeler: rüzgâra dik, parçalı, kısa köpük çizgileri
		float kg = kopuk * smoothstep(0.1, 0.3, wave_height);
		if (kg > 0.0) {
			vec2 rz = vec2(dot(q, vec2(0.62, 0.78)), dot(q, vec2(-0.78, 0.62)));
			float obek = vnoise(vec2(rz.x * 0.34 - t * 0.35, rz.y * 0.12 + 3.0)) * 0.7 + vnoise(rz * vec2(0.9, 0.35) - vec2(t * 0.5, 0.0)) * 0.3;
			float kir = smoothstep(0.65, 0.84, obek + (tepe - 1.6) * 0.08) * 0.8;
			if (kir > 0.0) {      // HIZ: öbek yoksa parça gürültüsü sıfırla çarpılacaktı
				float parca = vnoise(rz * vec2(6.4, 2.6) + t * 0.3) * 0.5 + vnoise(q * 9.7 - t * 0.4) * 0.3 + vnoise(q * 23.0 + t * 0.5) * 0.2;      // ince, rüzgâr boyunca uzun tel tel köpük
				kir *= smoothstep(0.44, 0.74, parca);
			}
			foam = max(foam, kir * kg);
			col = mix(col, foam_color.rgb, kir * kg);
		}
		// Fresnel: uzağa/yatay bakınca su gökyüzünü yansıtır, ayağımızın dibinde derin rengini gösterir
		vec3 fr_n = normalize(mix(up_n, NORMAL, 0.62 - 0.2 * alcak));      // yatay bakışta yansıma dalga dalga kapkara/bembeyaz atlamasın
		float fr = pow(1.0 - clamp(dot(fr_n, VIEW), 0.0, 1.0), 3.0);
		// Yansıyan yön göğün neresine bakıyorsa o renk: ufukta açık, tepede koyu mavi (tek düz gri değil)
		float ry = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, fr_n), 0.0)).y;
		vec3 gok = mix(sky_tint.rgb * 1.03, sky_tint.rgb * vec3(0.5, 0.71, 0.92), smoothstep(0.06, 0.6, ry));
		col = mix(col, gok, clamp(fr * fresnel_strength * 1.30, 0.0, 1.0) * (1.0 - foam));
		// Güneş pırıltısı: seyrek, titreşen parlak noktalar (dalga tepelerinde daha çok)
		vec2 gq = (world_pos.xz - flow * TIME) * 2.5 + vec2(sin(TIME * 0.7), cos(TIME * 0.6)) * 2.0;
		vec2 gp = floor(gq);
		float hsh = fract(sin(dot(gp, vec2(12.9898, 78.233))) * 43758.5453);
		// Hücrenin ortasında küçük yuvarlak nokta (kare değil)
		float dot_mask = smoothstep(0.18, 0.0, length(fract(gq) - 0.5));
		float spark = step(0.985 - smoothstep(0.4, 1.2, wave) * 0.01, hsh) * dot_mask * (0.5 + 0.5 * sin(TIME * 6.0 + hsh * 40.0));
		EMISSION = sky_tint.rgb * spark * glint * (0.3 + fr);
		ALBEDO = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))), 0.16) * 1.12;
		ROUGHNESS = 0.3;
		SPECULAR = 0.17;
	}
}
