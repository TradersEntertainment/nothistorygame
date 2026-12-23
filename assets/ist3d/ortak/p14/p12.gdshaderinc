// Kaynak: mstrbought wip/ist3d-p14 + tools/ist3d/ortak_al.py (elle değiştirilmez)
// P12 anıtları. dis_isik.gd (18B dış mekân) ile AYNI ışık: is_l, T, Ti, poz, son (KARAR_2). Farkı: iki doku (renk; nrk = R örtme, G normal y, B pürüz, A normal x),
// UV2'den okunan büyük leke dokusu (R ton, G su izi, B kir) ve köşe rengi (R örtme × ton, G su izi gücü, B zemin kiri, A kandil).
#if defined(KESIK) || defined(DELIK)
render_mode ambient_light_disabled, cull_disabled;
#else
render_mode ambient_light_disabled, cull_back;
#endif
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrk : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leke : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 gok = vec3(0.30, 0.42, 0.60);
uniform vec3 ufuk = vec3(0.42, 0.46, 0.50);
uniform vec3 zemin = vec3(0.16, 0.15, 0.13);
uniform float poz = 1.0;
#ifdef UZAK
#define KABART 1.15
#define KESKIN 0.60
#else
#define KABART 1.35
#endif
#define GOLGE_K 0.95
#define ALB 0.56      // ortak ışık satırına (P5 gun.json: güneş 2,34) göre yansıtma: dokular 1,20'lik eski satırda boyandı
uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;
uniform vec3 gun_yon = vec3(0.34, 0.74, -0.58);      // güneşe (gece aya) doğru birim yön: ufuk rengi yöne göre ayrılır
uniform float golgeli = 1.0;
uniform float golge_m = 45.0;        // güneş gölgesinin bittiği uzaklık: ötesinde pişmiş örtme güneşi de keser
uniform float acik_gece = 0.0;       // 1: çevresinde sokak ışığı olmayan açık yer (deniz ortası): gece göz gölgeye bu kadar açılmaz, taş ay ışığında soğur
uniform vec4 ces_alan = vec4(0.0);  // P14 ev çeşnisi: atlasta v aralığı (x–y), güç (z), 1 = kiremit (w). Aynı ev kalıbı her yerde aynı sıva ve damla durmasın
varying vec3 ces_;                   // 1 = ev, iki rastgele sayı (evin dünyadaki yerinden)
uniform float toz = 0.0;             // P14: yatay taş yüzde derz oyuk kalmaz, kum ve toprak doldurur (taş atlaslarında 1; ahşap, kiremit ve gözlerde 0)
uniform float kandil = 0.0;          // 0 gündüz, 1 gece: yalnız cam (pürüz < 0,3) ışır
uniform vec3 kandil_renk = vec3(1.0, 0.56, 0.26);
varying vec3 is_l;
varying vec3 al_l;
varying float ao_l;
varying vec3 yuz_l;
varying float yer_y;
varying float cam_l;      // cam payı: SPECULAR_AMOUNT yalnız ışığın katsayısıdır, camın güneş parıltısı burada kısılır
#ifdef UZAK
uniform sampler2D ince_doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // a atlası: pişmiş resim 9–16 piksel/m; ondan ince taş ve derz dokusu buradan gelir
varying vec4 ince_;      // x: duvar boyunca m, y: yükseklik m, z: güç, w: şablon (1 kesme, 2 almaşık, 3 tuğla)
#endif
#ifdef KAYA
varying vec3 ky_p;
varying vec3 ky_n;
varying mat3 ky_m;
#endif
varying float duv_is;      // duvarın kendisi güneşe bakıyor mu (1) yoksa sırtı mı dönük (0)
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) {
	e = max(e, vec3(0.0));
	vec3 s = 1.055 * pow(e, vec3(0.41666667));
	for (int i = 0; i < 2; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878);
	return s;
}
#else
vec3 dog(vec3 c) { return c; }
vec3 cik(vec3 e) { return e; }
#endif
vec3 T(vec3 x) { x *= poz; if (son > 0.5) { return cik(x); } vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) {
	if (son > 0.5) { return dog(y) / poz; }
	vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333;
	vec3 a = 0.88 * (f - 1.0);
	vec3 b = 0.6 * f - 0.06;
	return (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a) / poz;
}
vec3 ortam(float y) { return mix(mix(zemin, ufuk, smoothstep(-0.9, 0.25, y)), gok, smoothstep(0.0, 1.0, y)); }
// alçak güneşte yalnız güneş yanındaki ufuk sıcaktır; karşı ufuk göğün serin rengindedir. Tek renk ufuk, gölge yüzü de turuncu boyuyordu
vec3 ortam_y(vec3 d) {
	float sicak = smoothstep(1.05, 1.9, ufuk.r / max(ufuk.b, 1e-3));
	float yan_ = 0.5 + 0.5 * dot(normalize(d.xz + vec2(1e-4)), normalize(gun_yon.xz + vec2(1e-4)));
	vec3 u = mix(ufuk, mix(mix(ufuk, gok, 0.80) * 0.92, ufuk * 1.05, smoothstep(0.15, 0.95, yan_)), sicak);
	float gc = 1.0 - smoothstep(0.05, 0.16, dot(gok, vec3(0.30, 0.59, 0.11)) * poz);
	return mix(mix(zemin, u, smoothstep(-0.9, 0.25, d.y)), gok, smoothstep(0.0, 1.0, d.y)) * mix(1.0, mix(0.50, 1.10, smoothstep(0.10, 0.90, yan_)), gc * (1.0 - abs(d.y)));      // gece: ayın yanındaki gök açık, karşısı koyu; iki yüz ayrılır
}
void vertex() {
	yer_y = VERTEX.y;
#ifdef KAYA
	yer_y = 9.0;      // kayanın dibi deniz: "duvar dibi zemin keser" payı yok
	ky_p = VERTEX;
	ky_n = NORMAL;
	ky_m = mat3(MODEL_MATRIX);
#endif
	duv_is = 1.0;
#ifdef UZAK
	ince_ = vec4(dot(VERTEX, normalize(vec3(NORMAL.z, 0.0, -NORMAL.x) + vec3(1e-5, 0.0, 0.0))), VERTEX.y, COLOR.g, floor(COLOR.b * 4.0 + 0.5));
#endif
	ces_ = vec3(0.0);
#if !defined(KESIK) && !defined(KAYA)
	if (UV2.y > 4.0) {      // mimari.py ev damgası
		UV2.y -= 8.0;
		vec2 yr_ = floor(MODEL_MATRIX[3].xz * 2.0 + 0.5);
		ces_ = vec3(1.0, fract(sin(dot(yr_, vec2(12.9898, 78.233))) * 4375.85453), fract(sin(dot(yr_, vec2(39.346, 11.135))) * 2873.1473));
	}
#endif
#ifndef KESIK
	float kk = floor(UV2.x / 8.0 + 0.5);      // mimari.py damgası: parçanın ait olduğu duvarın yönü (1..16, 22,5° adım)
	UV2.x -= 8.0 * kk;
	if (kk > 0.5) {
		float aa = (kk - 1.0) * 0.39269908;
		duv_is = smoothstep(-0.12, 0.0, dot(normalize(mat3(MODEL_MATRIX) * vec3(sin(aa), 0.0, -cos(aa))), gun_yon));
	}
#endif
}
void fragment() {
#ifdef KAYA      // üç düzlemden örneklenen kıyı kayası (kaya.py): 4 m'lik doku, yükseklik kuşakları COLOR.g'den
	vec3 kw = pow(abs(normalize(ky_n)), vec3(5.0));
	kw /= kw.x + kw.y + kw.z;
	vec2 ux = vec2(ky_p.z, -ky_p.y) * 0.25;
	vec2 uy = ky_p.xz * 0.25 + vec2(0.37, 0.11);
	vec2 uz_ = vec2(ky_p.x, -ky_p.y) * 0.25 + vec2(0.61, 0.43);
	vec4 qx = texture(nrk, ux);
	vec4 qy = texture(nrk, uy);
	vec4 qz = texture(nrk, uz_);
	vec4 q = qx * kw.x + qy * kw.y + qz * kw.z;
	vec4 rk4 = texture(renk, ux) * kw.x + texture(renk, uy) * kw.y + texture(renk, uz_) * kw.z;
	vec3 lk = texture(leke, UV2).rgb;
	vec3 lk2 = texture(leke, UV2 * 3.7 + vec2(0.3, 0.7)).rgb;
	vec4 rk = vec4(rk4.rgb, 1.0);
#else
	// pişmemiş (yalın) parça uzakta: yatay derz önce kaybolup dikey derz kalıyor, taş dikey çizgiye dönüyordu; bir kademe yumuşak okunur
	float yum_ = 1.1 * smoothstep(75.0, 190.0, length(VERTEX));
#ifdef UZAK
	yum_ = 0.0;
#endif
	vec4 q = texture(nrk, UV, yum_);
#ifdef DELIK      // P14: balık ağı, örtme kanalı deliktir; uzakta ip incelip kaybolmasın diye eşik mip'le iner
	vec2 dk_ = max(abs(dFdx(UV)), abs(dFdy(UV))) * 2048.0;
	if (q.r < mix(0.45, 0.22, smoothstep(0.8, 3.0, max(dk_.x, dk_.y)))) discard;
	q.r = 0.9;
#endif
#ifdef KESIK
	float kes = UV2.x - 100.0 + (q.r - 0.66) * 0.62 + (texture(leke, UV * 7.0).r - 0.5) * 0.85;
	if (kes < 0.30) discard;      // sarmaşık, ot: kenar yaprak yaprak ve öbek öbek biter
#endif
	vec3 lk = texture(leke, UV2).rgb;
#ifdef UZAK
	// pişmiş resim ekran çözünürlüğüne yakın: süzme derzi ve kemer taşını yumuşatıyordu. Yarım kademe keskin okunur, küçültmenin yediği yerel karşıtlık geri verilir (60 m'de yakın kademeyle ölçülerek eşitlendi)
	vec2 kx_ = dFdx(UV) * 0.62;
	vec2 ky_ = dFdy(UV) * 0.62;
	float ks_ = 11.0 + 0.5 * log2(max(max(dot(kx_, kx_), dot(ky_, ky_)), 1e-12));
	vec4 rk = textureGrad(renk, UV, kx_, ky_);
	rk.rgb = clamp(rk.rgb + (rk.rgb - textureLod(renk, UV, max(ks_, 0.0) + 2.0).rgb) * KESKIN * (1.0 - smoothstep(1.2, 3.2, ks_)), rk.rgb * 0.45, vec3(1.0));
#else
	vec4 rk = texture(renk, UV, yum_);
#endif
#endif
	vec3 a = dog(rk.rgb);
	float cg = a.g;
#ifdef KAYA
	float dyk = COLOR.g * 5.0 - 2.0;      // ortalama sudan yükseklik, m
	float yk = dyk + (lk.r - 0.5) * 0.55 + (lk2.r - 0.5) * 0.30 - 0.10 * (1.0 - q.r);
	float kbk = rk4.a;
	float ust_ = smoothstep(0.55, 0.92, normalize(ky_n).y);
	a *= mix(0.72, 1.30, lk.r) * mix(0.86, 1.14, lk2.b);
	a = mix(a, a * vec3(1.10, 1.0, 0.84), smoothstep(0.45, 0.75, lk.b));
	float kuru = smoothstep(0.55, 1.05, yk);
	a = mix(a, vec3(0.300, 0.262, 0.200) * mix(0.80, 1.16, lk.r), 0.62 * ust_ * kuru * (1.0 - smoothstep(0.10, 0.26, cg)));      // yatık yüzde çatlağı kum ve kavkı doldurur: kuru çamur gibi ağ ağ çatlamaz
	q.r = mix(q.r, 1.0, 0.55 * ust_ * kuru);
	a = mix(a, vec3(0.42, 0.40, 0.36) * (0.6 + 1.2 * cg), 0.34 * ust_ * kuru);      // tuz ve güneş: üstler ağarır
	float lkn = smoothstep(0.60, 0.70, lk2.r) * smoothstep(0.42, 0.62, lk.b) * smoothstep(0.95, 1.45, yk);
	a = mix(a, vec3(0.42, 0.20, 0.030) * (0.55 + 1.5 * cg), 0.80 * lkn);      // turuncu liken
	a = mix(a, vec3(0.30, 0.32, 0.26) * (0.6 + 1.3 * cg), 0.55 * smoothstep(0.60, 0.68, lk2.b) * kuru * (1.0 - lkn));      // boz liken
	float kara = smoothstep(0.30, 0.46, yk) * (1.0 - smoothstep(0.62, 1.05, yk));      // kara liken kuşağı
	a = mix(a, a * vec3(0.30, 0.29, 0.27), 0.86 * kara);
	float klp = smoothstep(0.20, 0.32, yk) * (1.0 - smoothstep(0.44, 0.62, yk));      // kaplumbağa kabuğu: ak benek
	a = mix(a, vec3(0.44, 0.41, 0.34) * (0.35 + 0.9 * kbk), klp * smoothstep(0.42, 0.62, kbk) * smoothstep(0.40, 0.58, lk2.g + 0.25 * (kbk - 0.5)) * 0.85);
	float mid = smoothstep(-0.10, 0.02, yk) * (1.0 - smoothstep(0.24, 0.36, yk)) * smoothstep(0.30, 0.46, lk2.b + 0.12);      // midye: mor-kara, sırtı parlak
	a = mix(a, mix(vec3(0.010, 0.011, 0.016), vec3(0.055, 0.060, 0.090), kbk), 0.94 * mid);
	float yos = (1.0 - smoothstep(-0.02, 0.16, yk)) * (1.0 - 0.6 * mid);      // yosun: kahve-yeşil, ince lifli
	vec3 yr = mix(vec3(0.030, 0.042, 0.010), vec3(0.085, 0.105, 0.022), smoothstep(0.35, 0.75, lk2.g)) * (0.55 + 0.9 * smoothstep(0.2, 0.9, q.r));
	a = mix(a, yr, 0.90 * yos);
	float islak = 1.0 - smoothstep(0.22, 0.60, yk);
	a *= mix(1.0, 0.66, islak * (1.0 - yos) * (1.0 - mid));
	q.b = mix(q.b, mix(0.62, 0.52, mid), islak);      // 0,40 akşam göğünün morunu olduğu gibi yansıtıyordu
	q.b = max(q.b, 0.0);
	if (COLOR.b > 0.05) {      // düz boyalı küçük parçalar (kaya.py KOD): yosunlu taş, zincir, ip, katranlı ahşap, kor, sancak
		vec3 kr = vec3(0.10, 0.09, 0.07);
		float pz = 0.9;
		if (COLOR.b > 0.97) { kr = vec3(0.46, 0.39, 0.27) * mix(0.55, 1.10, smoothstep(0.45, 0.95, COLOR.r)); }      // yelken ve sarık bezi
		else if (COLOR.b > 0.84) { kr = vec3(0.250, 0.014, 0.016) * mix(0.84, 1.12, lk.g) * mix(0.34, 1.16, smoothstep(0.42, 0.98, COLOR.r)) * mix(1.0, 0.42, 1.0 - smoothstep(0.05, 0.16, dot(gok, vec3(0.30, 0.59, 0.11)) * poz)); }
		else if (COLOR.b > 0.68) { kr = vec3(0.030, 0.022, 0.018); }
		else if (COLOR.b > 0.52) { kr = vec3(0.030, 0.021, 0.014) * (0.7 + 0.9 * lk2.g); pz = 0.70; }
		else if (COLOR.b > 0.38) { kr = vec3(0.26, 0.185, 0.095) * (0.70 + 0.5 * smoothstep(-0.4, 0.6, sin((UV.x + UV.y * 0.35) * 160.0))); }
		else if (COLOR.b > 0.22) { kr = mix(vec3(0.040, 0.026, 0.019), vec3(0.092, 0.046, 0.026), smoothstep(0.35, 0.7, lk2.r)); pz = 0.78; }
		else { kr = vec3(0.045, 0.060, 0.018); }
		a = kr * mix(0.85, 1.15, lk2.b);
		q = vec4(1.0, 0.5, pz, 0.5);
	}
#endif
#if !defined(UZAK) && !defined(KESIK) && !defined(KAYA)      // uzak kademede bu işlemler resme pişti (pisir.py)
	a *= mix(0.74, 1.26, lk.r);
	a *= mix(vec3(1.05, 1.0, 0.93), vec3(0.95, 1.0, 1.06), lk.b);
	a = mix(a, vec3(0.040, 0.034, 0.025), COLOR.g * smoothstep(0.50, 0.92, lk.g) * 0.62);
	a = mix(a, a * vec3(0.40, 0.43, 0.34), COLOR.b * smoothstep(0.25, 0.72, lk.b + 0.35 * COLOR.b));
	float yt_ = toz * smoothstep(0.80, 0.96, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y) * (1.0 - smoothstep(0.50, 0.94, q.r));
	a = mix(a, vec3(0.255, 0.188, 0.112) * mix(0.80, 1.20, lk.r), 0.88 * yt_);
	q.r = mix(q.r, 0.96, 0.85 * yt_);
	q.b = mix(q.b, 0.95, yt_);
	// P14: şablonun derz ve çatlak gölgesi renge de pişmiş; iri taşta simsiyah çizgi okunuyordu. Yatık yüzde kum, dik yüzde harç tonuna çekilir
	float kr_ = toz * (1.0 - smoothstep(0.020, 0.085, dot(a, vec3(0.30, 0.59, 0.11))));
	float yt2 = smoothstep(0.80, 0.96, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
	a = mix(a, mix(vec3(0.105, 0.082, 0.056), vec3(0.200, 0.150, 0.092), yt2) * mix(0.80, 1.20, lk.r), kr_ * mix(0.55, 0.85, yt2));
	// göz dibinde (6 m'den yakın) atlasın pikseli büyür: ince tane geri verilir
	float yk_ = 1.0 - smoothstep(1.5, 6.5, length(VERTEX));
	if (yk_ > 0.01 && COLOR.a < 0.5) {
		vec2 iu_ = UV * 2048.0 / 170.0;      // atlasta yaklaşık metre
		float tn_ = texture(leke, iu_ * 2.9).r * 0.55 + texture(leke, iu_.yx * 7.3 + 0.37).g * 0.45;
		a *= 1.0 + 0.55 * yk_ * (tn_ - 0.5);
		q.b = clamp(q.b + 0.10 * yk_ * (tn_ - 0.5), 0.0, 1.0);
	}
	float dz = COLOR.a < 0.085 ? COLOR.a * 12.5 : 0.0;      // denizin izi (kiz_kulesi.py olay): 0,5 tuzla ağarmış, 1 ıslak ve yosunlu; kandil A'yı 0,10'dan başlatır
	if (dz > 0.01) {
		vec3 l3 = texture(leke, UV2 * 2.3 + vec2(0.41, 0.17)).rgb;
		float tz = smoothstep(0.02, 0.50, dz) * (1.0 - smoothstep(0.60, 0.85, dz));
		float tl = tz * smoothstep(0.30, 0.58, lk.g * 0.55 + l3.r * 0.45 + 0.42 * (tz - 0.55));
		a = mix(a, vec3(0.47, 0.45, 0.41) * (0.42 + 2.1 * cg), 0.66 * tl);
		q.b = mix(q.b, 0.95, tl);
		float isl = smoothstep(0.64, 0.92, dz + (l3.g - 0.5) * 0.30);
		a = mix(a, a * vec3(0.36, 0.37, 0.33), 0.92 * isl);
		a = mix(a, vec3(0.040, 0.056, 0.016) * (0.45 + 3.2 * cg), 0.72 * isl * smoothstep(0.40, 0.58, l3.b));
		q.b = mix(q.b, 0.64, isl);
	}
#endif
#ifdef UZAK
	if (ince_.z > 0.01) {      // yüksek geçiren ayrıntı: şablonun kendi bulanığına oranı; pişmiş ton değişmez, 250 m'ye varmadan kendiliğinden söner
		vec2 gx = dFdx(ince_.xy) * vec2(0.125, -0.125);
		vec2 gy = dFdy(ince_.xy) * vec2(0.125, -0.125);
		float sev = 11.0 + 0.5 * log2(max(max(dot(gx, gx), dot(gy, gy)), 1e-12));
		vec2 yb = ince_.w < 1.5 ? vec2(0.9921875, 2.277) : (ince_.w < 2.5 ? vec2(0.3076172, 2.398) : vec2(0.5107422, 1.5));
		vec2 uvd = vec2(ince_.x * 0.125, yb.x - mod(ince_.y + 4.0 * yb.y, yb.y) * 0.125);
		vec3 oran = textureGrad(ince_doku, uvd, gx, gy).rgb / max(textureLod(ince_doku, uvd, 5.0).rgb, vec3(0.02));
		a *= mix(vec3(1.0), clamp(pow(oran, vec3(1.3)), vec3(0.30), vec3(1.8)), ince_.z * (1.0 - smoothstep(4.1, 5.6, sev)));
	}
#endif
#if !defined(KESIK) && !defined(KAYA)
	if (ces_.x > 0.5 && UV.y > ces_alan.x && UV.y < ces_alan.y) {
		vec3 cm_ = ces_alan.w > 0.5 ? mix(vec3(0.62, 0.66, 0.72), vec3(1.16, 1.06, 0.96), ces_.y) * mix(vec3(1.08, 0.98, 0.86), vec3(0.94, 1.03, 1.12), ces_.z)
			: (ces_.y < 0.22 ? vec3(1.10, 0.90, 0.84) : ces_.y < 0.44 ? vec3(1.0) : ces_.y < 0.66 ? vec3(1.06, 1.08, 1.20) : ces_.y < 0.82 ? vec3(0.92, 0.99, 0.98) : vec3(1.00, 0.90, 0.76)) * mix(0.88, 1.08, ces_.z);
		a *= mix(vec3(1.0), cm_, ces_alan.z);
	}
#endif
	float mes = length(VERTEX);
	float uzak = smoothstep(golge_m * 0.75, golge_m, mes);
	float ko = COLOR.r;
#ifdef KESIK
	float ort = mix(0.45, 1.0, q.r) * ko;
	a = max(vec3(0.0), mix(vec3(dot(a, vec3(0.30, 0.59, 0.11))), a, 1.25));      // yaprak güneşte solmasın
	a *= 1.0 - 0.30 * (1.0 - COLOR.g) * (1.0 - smoothstep(0.30, 0.46, kes));      // kıyı yaprakları kendi gölgesinde: kalınlık
	a *= mix(1.14 * mix(0.42, 1.06, smoothstep(0.18, 0.95, ko)), 1.0, COLOR.g);      // öbeğin dibi üstteki öbeğin altında kalır: güneşte de koyu
	a = mix(a, mix(a * 1.9, vec3(0.36, 0.29, 0.13) * (0.45 + 6.0 * cg), COLOR.b), COLOR.g);      // ot tutamı (COLOR.g): ışığı geçirir; COLOR.b kuruluk
#else
	float ort = q.r * ko;
	a *= mix(0.80, 1.03, smoothstep(0.35, 0.95, q.r));      // derz dibi: ışıktan bağımsız bir ton koyu (pisir.py ile aynı)
#endif
	float cam = smoothstep(0.62, 0.22, q.b);
	cam_l = smoothstep(0.62, 0.36, q.b);
	a *= mix(1.0, 0.30, cam);        // cam: ardı karanlık oda; güneşte beyazlamaz
#ifdef KAYA
	cam = 0.0;
	cam_l = 0.0;
#endif
	float yanan = step(0.5, COLOR.a) * smoothstep(0.0, 0.5, kandil);
	a *= mix(1.0, 0.34, yanan * (1.0 - cam));      // arkadan aydınlanan kafes ve doğrama: ışığın önünde koyu siluet
	float sicak = smoothstep(1.05, 1.9, ufuk.r / max(ufuk.b, 1e-3));      // alçak güneş
	float yat = smoothstep(0.70, 0.92, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);      // döşeme, basamak, dam
	vec3 t = vec3(q.a * 2.0 - 1.0, q.g * 2.0 - 1.0, 0.0) * KABART * (1.0 - 0.55 * yat * sicak);
	t.z = sqrt(max(0.06, 1.0 - dot(t.xy, t.xy)));
#ifdef KAYA
	float kbt = COLOR.b > 0.05 ? 0.0 : 1.5;
	vec3 yn = normalize(ky_n) + kbt * (vec3(0.0, qx.g * 2.0 - 1.0, qx.a * 2.0 - 1.0) * kw.x + vec3(qy.a * 2.0 - 1.0, 0.0, 1.0 - qy.g * 2.0) * kw.y + vec3(qz.a * 2.0 - 1.0, qz.g * 2.0 - 1.0, 0.0) * kw.z);
	vec3 nw = normalize(ky_m * yn);
	vec3 n = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
#else
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
#endif
	vec3 ng = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// gölgede kabartı: göğün ışığı yukarıdan ve hafif yandan gelir; taşın üst pahı açılır, alt pahı kapanır (düz ortam ışığında taş yüzeye basılmış duruyordu)
	float kab = clamp(1.0 + 1.15 * dot(nw - ng, vec3(0.42, 0.86, -0.28)), 0.45, 1.6);
	float dik = 1.0 - smoothstep(0.25, 0.75, abs(ng.y));      // düşey yüz göğün yarısını ve karşı ufku görür; ufkun altı kapalı
	float ir = smoothstep(140.0, 480.0, mes);
	a = max(vec3(0.0), mix(vec3(dot(a, vec3(0.30, 0.59, 0.11))), a, 1.0 + 0.45 * ir));
	float ir_k = mix(1.0, 0.62, ir);      // uzakta sisin açtığı kadar koyulur: kütle gökten ayrılır
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nx = dFdx(nw);
	vec3 ny = dFdy(nw);
	float kaba = clamp(q.b, 0.06, 1.0);
	kaba = sqrt(sqrt(kaba * kaba * kaba * kaba + min(0.18, 0.5 * (dot(nx, nx) + dot(ny, ny)))));
	a *= ALB;
	al_l = a * ir_k;
	yuz_l = NORMAL;
	ort *= mix(1.0, mix(0.66, 1.0, smoothstep(0.0, 2.6, yer_y)), dik);      // duvar dibi: zemin göğün alt yarısını keser, yapı toprağa oturur
	float fr = 0.04 + (max(1.0 - kaba, 0.04) - 0.04) * pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, nw);
	vec3 yan = mix(ortam_y(vec3(r.x, clamp(r.y * 2.2, -1.0, 1.0), r.z)), ortam_y(r), kaba);
	float gece_ = 1.0 - smoothstep(0.05, 0.16, dot(gok, vec3(0.30, 0.59, 0.11)) * poz);
	a = max(a * mix(1.0, clamp(pow(max(dot(a, vec3(0.30, 0.59, 0.11)), 0.01) / 0.17, 0.34 + 0.40 * sicak * smoothstep(25.0, 90.0, mes)), 0.40, 1.28), max(sicak, gece_)), vec3(0.0)) * (1.0 - 0.30 * sicak * smoothstep(25.0, 90.0, mes));
	a = max(mix(vec3(dot(a, vec3(0.30, 0.59, 0.11))), a, 1.0 + 0.45 * sicak * smoothstep(25.0, 90.0, mes)), vec3(0.0));      // alçak güneşte sis ufkun rengiyle taşı ağartır: fark uzaklıkla artırılır;      // alçak güneşin tek rengi taşla tuğlayı eşitliyor: açık-koyu farkı korunur
	a = mix(a, dot(a, vec3(0.30, 0.59, 0.11)) * vec3(0.84, 0.97, 1.22), 0.42 * acik_gece * gece_);
	al_l = a * ir_k;
	// göz gölgeye uyar: gölgedeki taş, tuğla ve sıva göğün rengine bütünüyle boyanmaz (gece %35, akşam %30, yatay yüzde %70 kendi rengine döner)
	vec3 oy_ = ortam_y(nw);
	oy_ = mix(oy_, dot(oy_, vec3(0.30, 0.59, 0.11)) * mix(vec3(1.06, 1.0, 0.90), vec3(1.0, 1.0, 1.04), gece_), max(0.60 * gece_, sicak * mix(0.30, 0.70, yat))) * (1.0 - 0.52 * acik_gece * gece_);
	is_l = a * mix(1.0, 0.86, ir) * oy_ * ort * kab * mix(1.0, GOLGE_K, dik) + yan * fr * ort * (1.0 - 0.45 * kaba);
	// ikinci sekme (P12'nin son sürümüyle aynı): göğü az gören kemer içi ve oyukta açık taşlar arasında ışık yeniden seker
	is_l += a * 0.12 * (ufuk * vec3(0.60, 0.55, 0.46) + zemin) * (1.0 - smoothstep(0.0, 0.5, ko)) * mix(0.5, 1.0, smoothstep(0.0, 0.6, ko)) * mix(1.0, q.r, 0.85) * (1.0 - 0.52 * acik_gece * gece_);
#ifdef KESIK
	vec3 oy = ortam_y(vec3(nw.x, max(nw.y, 0.35), nw.z));
	is_l = a * mix(vec3(dot(oy, vec3(0.30, 0.59, 0.11))) * vec3(1.10, 1.06, 0.72), oy, 0.30) * ort * kab * 1.25;      // yaprak ışığı içinden geçirir: gölgede mavi değil, zeytin yeşili kalır
#endif
	// kandil: camın ardında lambaya yakın yer sarı ve parlak, kenar kızıl ve sönük; cam cam değişir. Yuva, denizlik ve kemer yüzü (A < 0,5) dipten dışa söner
	float ka = smoothstep(0.50, 1.0, COLOR.a);
	vec3 alaca = mix(vec3(1.10, 0.80, 0.52), vec3(1.0), smoothstep(0.5, 1.0, kandil));      // gün batarken göğün ışığı camda sarıyı yeşile çekiyor: alev kızıla kayar
	float parla = mix(2.3, 1.0, smoothstep(0.5, 1.0, kandil));      // alacakaranlıkta duvar da aydınlık: cam ondan belirgin parlak kalır
	is_l += (COLOR.a > 0.5 ? alaca * parla * kandil * mix(vec3(0.62, 0.13, 0.018), vec3(1.0, 0.58, 0.21), smoothstep(0.0, 0.75, ka)) * (cam * (0.10 + 1.25 * ka * ka) * clamp(0.40 + cg * 12.0, 0.45, 1.6) + 0.045 * ka * ka) : vec3(0.0));
	is_l += alaca * kandil_renk * kandil * a / ALB * (COLOR.a > 0.5 ? 0.0 : pow(COLOR.a, 2.6) * 6.0);
#ifdef UZAK
	ao_l = rk.a;
#else
	// taşın kendi tonu ve kovukların kiri güneşte de görünür (açık yüz, ko 0,86, değişmez); pisir.py ile aynı
	ao_l = mix(1.0, q.r, 0.50) * mix(min(1.08, mix(1.0, ko / 0.86, 0.55)), smoothstep(0.12, 0.66, ko) * min(1.0, mix(1.0, ko / 0.86, 0.30)), uzak);
#endif
	NORMAL = n;
	ALBEDO = cik(a);
	METALLIC = 0.0;
	ROUGHNESS = kaba;
	SPECULAR = mix(0.5, 0.015, smoothstep(0.80, 0.46, q.b));      // camlı göz uzaktan güneşte beneklenmesin
	EMISSION = cik(is_l);
}
void light() {
	vec3 lc_ = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR;
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	vec3 h = normalize(VIEW + LIGHT);
	float nh = max(dot(NORMAL, h), 0.0);
	float al = max(ROUGHNESS * ROUGHNESS, 0.004);
	float d = nh * nh * (al * al - 1.0) + 1.0;
	float dv = al * al / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, al), 1e-4);
	float fr = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	float sic = LIGHT_IS_DIRECTIONAL ? smoothstep(1.05, 1.9, ufuk.r / max(ufuk.b, 1e-3)) : 0.0;
	vec3 isik = mix(lc_, vec3(dot(lc_, vec3(0.30, 0.59, 0.11))), max(0.28 * sic, 0.45 * (LIGHT_IS_DIRECTIONAL ? 1.0 - smoothstep(0.05, 0.16, dot(gok, vec3(0.30, 0.59, 0.11)) * poz) : 0.0)));
	float yz = smoothstep(-0.04, 0.10, dot(yuz_l, LIGHT));      // yüzü ışığa dönük değilse kabartı dokusu ışık yakalamaz (gece saçak altındaki ak noktalar)
#ifdef KESIK
	yz = 1.0;      // yaprak ince: ışık arkadan da geçer (P12'nin son sürümü)
	nl = 0.38 + 0.62 * nl;
	dv = 0.0;
#endif
	vec3 g = isik * (ATTENUATION * ao_l * nl * yz * (LIGHT_IS_DIRECTIONAL ? duv_is : 1.0)) * (al_l / PI + vec3(fr * dv * SPECULAR_AMOUNT * ALB * (1.0 - 0.93 * cam_l)));
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) {
		g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0));
	}
	if (LIGHT_IS_DIRECTIONAL) { g *= 1.0 - 0.36 * acik_gece * (1.0 - smoothstep(0.05, 0.16, dot(gok, vec3(0.30, 0.59, 0.11)) * poz)); }
	SPECULAR_LIGHT += g;
}
