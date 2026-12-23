// P12 anıtları. dis_isik.gd (18B dış mekân) ile AYNI ışık: is_l, T, Ti, poz, son (KARAR_2). Farkı: iki doku (renk; nrk = R örtme, G normal y, B pürüz, A normal x),
// UV2'den okunan büyük leke dokusu (R ton, G su izi, B kir) ve köşe rengi (R örtme × ton, G su izi gücü, B zemin kiri, A kandil).
#ifdef KESIK
render_mode ambient_light_disabled, cull_disabled;
#else
render_mode ambient_light_disabled, cull_back;
#endif
uniform float gunes_kat = 1.0;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrk : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leke : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 gok = vec3(0.30, 0.42, 0.60);
uniform vec3 ufuk = vec3(0.42, 0.46, 0.50);
uniform vec3 zemin = vec3(0.16, 0.15, 0.13);
uniform float poz = 1.0;
#ifdef UZAK
#define KABART 1.15
#else
#define KABART 1.35
#endif
#define GOLGE_K 0.95
#define ALB 0.56      // ortak ışık satırına (P5 gun.json: güneş 2,34) göre yansıtma: dokular 1,20'lik eski satırda boyandı
uniform float son = 1.0;
uniform vec3 gun_yon = vec3(0.34, 0.74, -0.58);      // güneşe (gece aya) doğru birim yön: ufuk rengi yöne göre ayrılır
uniform float golgeli = 1.0;
uniform float golge_m = 45.0;        // güneş gölgesinin bittiği uzaklık: ötesinde pişmiş örtme güneşi de keser
uniform float kandil = 0.0;          // 0 gündüz, 1 gece: yalnız cam (pürüz < 0,3) ışır
uniform vec3 kandil_renk = vec3(1.0, 0.56, 0.26);
uniform vec4 zikzak_sil = vec4(0.0, 0.0, -1.0, 0.0);      // (x, z, yarıçap, y): bu yerde y'nin altındaki zikzak sırası düz tuğla olur (yalnız a resmi)
uniform float sakin = 0.0;           // zikzak_sil çemberindeki yapıda örgünün karşıtlığı ne kadar söner (yalnız a resmi)
uniform float oda = 0.0;             // 1: resmin kapkara karesine düşen açık pencere ve mazgalın ardında loş taş oda (yalnız d resmi)
varying vec3 dun_y;
varying vec3 is_l;
varying vec3 al_l;
varying float ao_l;
varying vec3 yuz_l;
varying float yer_y;
varying float cam_l;      // cam payı: SPECULAR_AMOUNT yalnız ışığın katsayısıdır, camın güneş parıltısı burada kısılır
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
	dun_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	duv_is = 1.0;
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
	vec2 uv = UV;
	if (zikzak_sil.z > 0.0 && dun_y.y < zikzak_sil.w && distance(dun_y.xz, zikzak_sil.xy) < zikzak_sil.z && fract(UV.y) > 0.522 && fract(UV.y) < 0.608) { uv.y -= 0.125; }
	if (oda > 0.5 && dun_y.y > 22.0 && distance(dun_y.xz, vec2(-9.06, 84.0)) < 7.0 && fract(UV.x) > 0.2 && fract(UV.x) < 0.4 && fract(UV.y) > 0.304 && fract(UV.y) < 0.626) { uv.x -= 0.2; }      // köşkün yan pencereleri çapraz çıtalı düz camdı, modern doğrama okunuyordu: ortadakinin yuvarlak camlı kafesi
	vec4 q = texture(nrk, uv);
#ifdef KESIK
	float kes = UV2.x - 100.0 + (q.r - 0.66) * 0.62 + (texture(leke, UV * 7.0).r - 0.5) * 0.85;
	if (kes < 0.30) discard;      // sarmaşık, ot: kenar yaprak yaprak ve öbek öbek biter
#endif
	vec3 lk = texture(leke, UV2).rgb;
	vec4 rk = texture(renk, uv);
	if (sakin > 0.0 && distance(dun_y.xz, zikzak_sil.xy) < zikzak_sil.z) {      // yakın bakışta taş ve tuğla her yerde aynı sıklıkta, gürültü okunuyordu: örgü kendi sırasının ortalamasına yaklaşır, tuğla kuşağı ile taş sırası ayrı ayrı okunur
		float us = fract(uv.y);
		if (us < 0.52) { rk.rgb = mix(rk.rgb, textureLod(renk, uv, 5.6).rgb, sakin); q = vec4(mix(q.r, 0.80, 0.45 * sakin), mix(q.g, 0.5, 0.6 * sakin), q.b, mix(q.a, 0.5, 0.6 * sakin)); }
	}
	vec3 a = dog(rk.rgb);
	float cg = a.g;
#if !defined(UZAK) && !defined(KESIK)      // uzak kademede bu işlemler resme pişti (pisir.py)
	a *= mix(0.74, 1.26, lk.r);
	a *= mix(vec3(1.05, 1.0, 0.93), vec3(0.95, 1.0, 1.06), lk.b);
	a = mix(a, vec3(0.040, 0.034, 0.025), COLOR.g * smoothstep(0.50, 0.92, lk.g) * 0.62);
	a = mix(a, a * vec3(0.40, 0.43, 0.34), COLOR.b * smoothstep(0.25, 0.72, lk.b + 0.35 * COLOR.b));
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
	float yanan = step(0.5, COLOR.a) * smoothstep(0.0, 0.5, kandil);
	a *= mix(1.0, 0.34, yanan * (1.0 - cam));      // arkadan aydınlanan kafes ve doğrama: ışığın önünde koyu siluet
	float sicak = smoothstep(1.05, 1.9, ufuk.r / max(ufuk.b, 1e-3));      // alçak güneş
	float yat = smoothstep(0.70, 0.92, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);      // döşeme, basamak, dam
	vec3 t = vec3(q.a * 2.0 - 1.0, q.g * 2.0 - 1.0, 0.0) * KABART * (1.0 - 0.55 * yat * sicak);
	t.z = sqrt(max(0.06, 1.0 - dot(t.xy, t.xy)));
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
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
	a = max(a * mix(1.0, clamp(pow(max(dot(a, vec3(0.30, 0.59, 0.11)), 0.01) / 0.17, 0.34), 0.52, 1.28), max(sicak, gece_)), vec3(0.0));      // alçak güneşin tek rengi taşla tuğlayı eşitliyor: açık-koyu farkı korunur
	al_l = a * ir_k;
	// göz gölgeye uyar: gölgedeki taş, tuğla ve sıva göğün rengine bütünüyle boyanmaz (gece %35, akşam %30, yatay yüzde %70 kendi rengine döner)
	vec3 oy_ = ortam_y(nw);
	oy_ = mix(oy_, dot(oy_, vec3(0.30, 0.59, 0.11)) * mix(vec3(1.06, 1.0, 0.90), vec3(1.0, 1.0, 1.04), gece_), max(0.60 * gece_, sicak * mix(0.30, 0.70, yat)));
	is_l = a * mix(1.0, 0.86, ir) * oy_ * ort * kab * mix(1.0, GOLGE_K, dik) + yan * fr * ort * (1.0 - 0.45 * kaba);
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
	ao_l = mix(1.0, q.r, 0.50) * mix(mix(1.0, ko, 0.15), smoothstep(0.12, 0.66, ko), uzak);
#endif
#if !defined(UZAK) && !defined(KESIK)
	if (oda > 0.5 && UV.x > 0.681 && UV.x < 0.732 && UV.y > 0.785 && UV.y < 0.835) {      // bakış ışını 1,4 m derindeki arka duvara uzatılır: bakan yürüdükçe içerisi kayar
		vec3 hp = dun_y - v * (1.4 / max(dot(v, ng), 0.18));
		vec2 k = vec2(dot(hp, normalize(cross(vec3(0.0, 1.0, 0.0), ng + vec3(1e-4, 0.0, 0.0)))), hp.y);
		float bul = texture(leke, k * 0.23).r;
		float egik = smoothstep(0.15, 0.75, dot(v, ng));      // yandan bakınca içerinin yan duvarı görünür: karanlık
		float yuk = smoothstep(1.3, -0.4, hp.y - dun_y.y + 0.9 * (texture(leke, k * 0.11 + 0.4).g - 0.5));      // tavana doğru büsbütün karanlık, aşağıda döşemeden seken ışık
		float ust = dun_y.y > 9.0 ? smoothstep(14.75, 12.5, dun_y.y) : 0.30 * smoothstep(7.5, 6.0, dun_y.y);      // sarayın açık penceresi ve alt kattaki mazgallar: ışık denizlikten içeri düşer, kemerin altı karanlık
		is_l = vec3(0.0150, 0.0112, 0.0078) * mix(0.10, 1.70, ust) * mix(0.70, 1.30, bul) * mix(0.40, 1.0, egik) * mix(0.25, 1.35, yuk) * (1.0 - 0.8 * gece_);
		if (dun_y.y > 9.0 && distance(dun_y.xz, vec2(-10.75, 80.915)) < 1.4 && v.z < -0.05) {      // sura bakan açık pencere: odanın öbür ucunda gökyüzüne açılan kemerli pencere, çevresinde söveye vuran ışık (karşı duvarı taş çizilince pencere örülmüş okunuyordu)
			vec3 ap = dun_y + v * ((81.12 - dun_y.z) / v.z);      // pencerenin 20 cm ardında, bir yana toplanıp bağlanmış keten perde; gerisi karanlık oda
			float kn_ = -10.80 - 0.12 * smoothstep(14.6, 12.6, ap.y) + 0.018 * sin(ap.y * 2.3), kv_ = 0.5 + 0.5 * sin((ap.x + 11.4) * 34.0 + 0.8 * sin(ap.y * 0.9));
			is_l = mix(is_l * 0.80, vec3(0.046, 0.038, 0.027) * mix(0.66, 1.08, kv_) * mix(0.45, 1.0, smoothstep(14.9, 13.2, ap.y)) * (1.0 - 0.85 * gece_), smoothstep(-0.02, 0.02, kn_ - ap.x));
		}
		al_l = vec3(0.0);
		a = vec3(0.0);
	}
#endif
	NORMAL = n;
	ALBEDO = cik(a);
	METALLIC = 0.0;
	ROUGHNESS = kaba;
	SPECULAR = mix(0.5, 0.015, smoothstep(0.80, 0.46, q.b));      // camlı göz uzaktan güneşte beneklenmesin
	EMISSION = cik(is_l);
}
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	vec3 h = normalize(VIEW + LIGHT);
	float nh = max(dot(NORMAL, h), 0.0);
	float al = max(ROUGHNESS * ROUGHNESS, 0.004);
	float d = nh * nh * (al * al - 1.0) + 1.0;
	float dv = al * al / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, al), 1e-4);
	float fr = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	float sic = LIGHT_IS_DIRECTIONAL ? smoothstep(1.05, 1.9, ufuk.r / max(ufuk.b, 1e-3)) : 0.0;
	vec3 isik = mix((LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0)), vec3(dot((LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0)), vec3(0.30, 0.59, 0.11))), max(0.45 * sic, 0.45 * (LIGHT_IS_DIRECTIONAL ? 1.0 - smoothstep(0.05, 0.16, dot(gok, vec3(0.30, 0.59, 0.11)) * poz) : 0.0)));
	float yz = smoothstep(-0.04, 0.10, dot(yuz_l, LIGHT));      // yüzü ışığa dönük değilse kabartı dokusu ışık yakalamaz (gece saçak altındaki ak noktalar)
	vec3 g = isik * (ATTENUATION * ao_l * nl * yz * (LIGHT_IS_DIRECTIONAL ? duv_is : 1.0)) * (al_l / PI + vec3(fr * dv * SPECULAR_AMOUNT * ALB * (1.0 - 0.93 * cam_l)));
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) {
		g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0));
	}
	SPECULAR_LIGHT += g;
}
