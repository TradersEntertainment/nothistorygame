extends RefCounted
## class_name YOK (preload ile). Blender'da kodla modellenmiş DIŞ mekân parçalarının (sur ailesi, top, mevzi eşyası) ortak malzemesi.
## Motorun kendi malzemesi güneşi iki kat topluyordu (Compatibility gölgeli ışığı ekran eğrisinden SONRA ekler: 0,85 olması gereken taş 1,00
## çıkıyor, gölge sınırı yırtık oluyor). Burada ortam üç renkli (gök, ufuk, yerden seken), güneş doğru toplanır: T(ortam + güneş).
## Sahne bir kez `ortam(e, …)` çağırır; Look pozlamayı/ortamı değiştirince `tazele(e)`.
const KOD := """shader_type spatial;
render_mode ambient_light_disabled, cull_back;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ton = vec3(1.0);        // sRGB çarpan
uniform float kose = 0.0;            // 1: köşe rengi (aynı atlas her panoda başka ton)
uniform vec3 gok = vec3(0.30, 0.42, 0.60);      // doğrusal ışınım (enerjiyle çarpılmış)
uniform vec3 ufuk = vec3(0.42, 0.46, 0.50);
uniform vec3 zemin = vec3(0.16, 0.15, 0.13);
uniform float poz = 1.0;
uniform float son = 1.0;             // 1: glow/renk ayarı açık (Look): ton eşleme en sonda, geçişler yalnız sRGB'de toplanır; 0: düz sahne
uniform float golgeli = 1.0;         // güneş gölge düşürüyor mu (düşürmüyorsa motor zaten doğru toplar)
uniform sampler2D ince_doku : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;      // R tane, oyuk, keski izi · G,B eğim (tas_ince.py)
uniform float ince = 0.0;            // yakın taşın ince dokusu: iri doku yakında düz boya gibi kalıyordu (0: yok, öbür sahneler aynı)
uniform float tugla_kis = 0.0;       // doygun tuğla kırmızısını toprağa çeker (0: yok)
uniform float ince_boy = 0.9;        // dokunun bir karosu, m
uniform float tane = 0.0;            // döşeme: yakında keskin tane (iğne oyuk, açık kırıntı); iri yumuşak leke kısılır, resmin kendi ayrıntısı bilenir (0: yok; ince_doku ister)
uniform float bez = 0.0;             // torba: kaba dokunmuş bez (0: yok; ince_doku ister)
uniform float harc = 0.0;            // tuğlanın yüzüne derzden bulaşmış harç, is, birkaç kırık tuğla (0: yok; ince_doku ister)
uniform vec3 gunes_yon = vec3(0.0);  // güneşe doğru (dünya); sıfır: yok
uniform vec3 arka = vec3(1.0);       // güneşe sırtını dönen yüzün ortam çarpanı (gök kubbesinin parlak yarısını görmez): koyu ve serin; 1: eski
uniform float ao_alt = 0.0;          // pişmiş gölgenin alt sınırı: döşemenin kenarına taşmış sıfırlar gölgede kapkara üçgen bırakıyordu (0: yok)
uniform float leke_duz = 0.0;        // resme pişmiş yumuşak koyu lekeleri düzler (0: yok); yerine kir, kir_yer'e göre yağmurun ve isin biriktiği yerde
uniform vec4 kir_yer = vec4(0.0);    // surun yüzü z, yürüyüş yolunun y'si, kule aralığı, kulenin yarı eni (m)
uniform vec4 yan_derz = vec4(0.0);   // diş taşının +x yüzü tek parça sıvanmış blok gibiydi: yatay derzin y'si, üstündeki dik derzin z'si, sıranın üst y'si (dünya, m)
uniform float kemer = 0.0;           // 1: köşe rengi kopyanın rengi; COLOR.a tuğlanın solukluğu (0 taze, 1 solmuş toprak)
varying vec3 d_p;
varying vec3 d_n;
varying vec3 is_l;
varying vec3 al_l;
varying vec3 f0_l;
varying float ao_l;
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
void vertex() {
	d_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	d_n = abs(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	if (ao_alt > 0.0) { o.r = max(o.r, ao_alt * max(0.55, textureLod(orm, UV, 5.0).r)); }
	vec3 a0 = texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);
	vec3 nm = texture(kabart, UV).rgb;
	vec3 d1 = vec3(0.0), d2 = vec3(0.0);
	if (ince > 0.0) {
		vec2 du = (d_n.y > max(d_n.x, d_n.z) ? d_p.xz : d_n.x > d_n.z ? d_p.zy + 0.37 : d_p.xy + 0.71) / ince_boy;
		d1 = texture(ince_doku, du).rgb - 0.5; d2 = texture(ince_doku, vec2(du.y - du.x, du.x + du.y) * 0.283 + 0.13).rgb - 0.5;      // ikinci, 2,5 kat iri ve dönük okuma: karo tekrarı kırılır
		float g = d1.r * 1.15 + d2.r * 0.95 * (1.0 - 0.6 * tane);
		if (tane > 0.0) {
			vec3 d3 = texture(ince_doku, vec2(du.y, -du.x) * 2.7 + 0.41).rgb - 0.5;
			float kes = dot(texture(renk, UV).rgb, vec3(0.34)) / max(dot(texture(renk, UV, 2.5).rgb, vec3(0.34)), 0.02);
			a0 *= clamp(1.0 + 0.55 * tane * (kes - 1.0), 0.86, 1.03) * (1.0 + tane * 0.55 * clamp(d3.r, -0.11, 0.11));
			nm.xy += tane * d3.gb * 0.30;
		}
		if (bez > 0.0) {
			vec2 ip = du * ince_boy * 390.0 + d1.gb * 5.0; float ey = 1.0 - smoothstep(0.9, 2.2, max(fwidth(ip.x), fwidth(ip.y)));
			g = mix(g, 0.34 * sin(ip.x) * sin(ip.y) * ey + 0.35 * d1.r + 0.30 * d2.g, bez); nm.xy += bez * ey * 0.10 * vec2(cos(ip.x) * sin(ip.y), sin(ip.x) * cos(ip.y));
		}
		a0 = clamp(a0 * (1.0 + ince * g * 1.5), vec3(0.0), vec3(1.0));
		nm.xy = clamp(nm.xy + ince * (d1.gb * 0.75 + d2.gb * 0.45), vec2(0.0), vec2(1.0));
	}
	if (tugla_kis > 0.0) {
		float tk = smoothstep(0.30, 0.62, (a0.r - max(a0.g, a0.b)) / max(a0.r, 0.05));
		float kz = tk * mix(tugla_kis, COLOR.a, kemer);
		a0 = mix(a0, vec3(dot(a0, vec3(0.42, 0.40, 0.18))) * vec3(1.42, 0.92, 0.72), kz);
		if (harc > 0.0) {
			vec2 q = vec2(d_n.x > d_n.z ? d_p.z + 0.37 : d_p.x, d_p.y);
			vec3 e1 = texture(ince_doku, q * vec2(0.55, 1.7) + 0.21).rgb - 0.5, e2 = texture(ince_doku, q * vec2(1.9, 3.1) + 0.67).rgb - 0.5;
			float b = smoothstep(-0.03, 0.11, e1.r * 1.1 + e2.r * 0.5 + d1.r * 0.35);
			a0 = mix(a0, a0 * vec3(0.66, 0.70, 0.76), tk * harc * smoothstep(0.02, 0.16, -e1.r - e2.g * 0.5));      // is ve kir
			a0 = mix(a0, vec3(0.63, 0.55, 0.45) * (1.0 + 1.3 * d1.r), tk * harc * (0.10 + 0.58 * b));
			// kırık: tuğlanın bir parçası düşmüş, yeri gölgede kalan harç
			vec2 hc = floor(q / vec2(0.62, 0.42)), hf = q - (hc + 0.5) * vec2(0.62, 0.42);
			float h1 = fract(sin(dot(hc, vec2(12.9898, 78.233))) * 43758.5453), h2 = fract(h1 * 57.31);
			vec2 kd = (hf - (vec2(h2, fract(h2 * 31.7)) - 0.5) * vec2(0.34, 0.20)) / vec2(0.105, 0.062);
			float ku = length(kd) + e2.r * 2.4 + d1.r * 1.2;
			float kr = (1.0 - smoothstep(0.80, 0.96, ku)) * step(h1, 0.62) * tk * harc;
			a0 = mix(a0, vec3(0.30, 0.24, 0.19) * (1.0 + 1.6 * d1.r) * mix(0.62, 1.25, smoothstep(0.5, -0.6, kd.y)), kr);
			nm = mix(nm, vec3(0.5 + 0.8 * d1.g, 0.5 + 0.8 * d1.b, nm.z), kr);
			o.g = mix(o.g, 0.95, kr);
		}
	}
	if (kemer > 0.5 && d_n.z < 0.4 && d_n.y > 0.12) {      // kemerin karnı: tuğla boydan boya tek parça, kalas gibi okunuyordu; otuz santimde bir şaşırtmalı derz, tuğladan tuğlaya ton
		float tk = smoothstep(0.22, 0.45, (a0.r - max(a0.g, a0.b)) / max(a0.r, 0.05));
		float sr = floor(atan(d_n.x, d_n.y) * 13.0 + 0.5) + floor(d_p.x / 2.5) * 37.0;
		float h1 = fract(sin(sr * 12.9898) * 437.585), zk = d_p.z / 0.29 + h1, zi = floor(zk);
		float h2 = fract(sin(dot(vec2(sr, zi), vec2(12.9898, 78.233))) * 4375.85);
		a0 *= mix(1.0, 0.76 + 0.50 * h2, tk);
		a0 = mix(a0, vec3(0.50, 0.44, 0.36) * (0.72 + 0.4 * h1), tk * 0.85 * smoothstep(0.126, 0.137, abs(fract(zk) - 0.5) * 0.29));
	}
	if (yan_derz.x > 0.0 && d_n.x > 0.8) {      // alttaki iki sıranın yatay derzi modelde var, dik derzleri burada; pah boyayla değil eğimle: ışığı güneşten alır
		float yr = 0.5 * sin(d_p.z * 41.0 + 2.0 * sin(d_p.y * 27.0)) + 0.5 * sin(d_p.y * 37.0 + 2.0 * sin(d_p.z * 19.0 + 1.0));      // kırık kenar
		float ay = d_p.y - yan_derz.x - 0.007 * sin(d_p.z * 7.0) - 0.0025 * sin(d_p.z * 23.0 + 1.0) + 0.0030 * yr;
		float sr = ay > 0.0 ? 0.0 : (d_p.y > yan_derz.w ? 1.0 : 2.0);
		float az = d_p.z - yan_derz.y + (sr < 0.5 ? 0.0 : (sr < 1.5 ? 0.185 : 0.055)) - 0.010 * sin(d_p.y * 9.0 + sr * 2.0) - 0.0025 * sin(d_p.y * 31.0) + 0.0032 * yr;
		float ic = step(d_p.y, yan_derz.z) * smoothstep(yan_derz.w - 0.215, yan_derz.w - 0.195, d_p.y), en = 0.55 + 1.1 * textureLod(ince_doku, d_p.zy * 0.9, 3.0).r;
		float gn_ = 0.0074 * (0.65 + 0.6 * en), oy_ = 1.0 - smoothstep(gn_ * 0.6, gn_ * 1.25, abs(ay)), od_ = ic * (1.0 - smoothstep(gn_ * 0.6, gn_ * 1.25, abs(az)));
		float dz = max(oy_, od_), py = exp(-max(abs(ay) - gn_, 0.0) / 0.013), pz = ic * exp(-max(abs(az) - gn_, 0.0) / 0.012);
		vec3 eg = vec3(0.0, -sign(ay) * 0.62 * py, -sign(az) * 0.62 * pz) * (1.0 - dz);
		nm.xy += 0.5 * vec2(dot(mat3(INV_VIEW_MATRIX) * TANGENT, eg), dot(mat3(INV_VIEW_MATRIX) * BINORMAL, eg));
		a0 *= mix(1.0, 0.90, max(py, pz) * (1.0 - dz));
		a0 = mix(a0, a0 * vec3(0.56, 0.51, 0.45) * (0.75 + 0.6 * en), dz);      // komşu dişlerin derzi kadar: daha koyusu kopuk kara kanca okunuyordu
		o.r *= 1.0 - 0.30 * dz;
		a0 *= 0.91 + 0.16 * fract(sin((sr * 2.0 + step(0.0, az)) * 12.9898 + 0.7) * 437.585);      // her taş ayrı ton
	}
	if (leke_duz > 0.0) {
		vec3 lo = textureLod(renk, UV, 5.7).rgb, ge = textureLod(renk, UV, 9.0).rgb;
		float dl = clamp(dot(ge, vec3(0.3, 0.59, 0.11)) / max(dot(lo, vec3(0.3, 0.59, 0.11)), 0.08), 0.90, 1.45);
		a0 *= mix(1.0, dl, leke_duz * (1.0 - smoothstep(0.10, 0.20, lo.r - lo.g)));
		float kx = abs(mod(d_p.x, kir_yer.z) - 0.5 * kir_yer.z), ks = abs(kx - kir_yer.w), dz_ = kir_yer.x - d_p.z, on = step(d_n.x, d_n.z), perde = on * (1.0 - smoothstep(0.35, 0.6, abs(dz_)));      // kule eksenleri ±aralık/2
		vec2 q = vec2(on > 0.5 ? d_p.x : d_p.z, d_p.y);
		float n1 = textureLod(ince_doku, q * vec2(0.31, 0.110) + 0.13, 4.0).r - 0.5, n2 = textureLod(ince_doku, q * vec2(0.83, 0.60) + 0.57, 4.0).r - 0.5, n3 = textureLod(ince_doku, q * 0.12 + 0.3, 4.0).r - 0.5;
		float ak = n1 * 3.4 + n2 * 2.0, ob = n3 * 3.0;      // düşey akıntı (geniş, yumuşak: keskin örnekleme taşı dikey sünmüş gösteriyordu) · iri öbek
		float ust = perde * smoothstep(kir_yer.y - 3.4 - 2.2 * ob - 3.0 * ak, kir_yer.y - 0.9, d_p.y);
		float kos = (perde * exp(-max(kx - kir_yer.w, 0.0) / (0.75 + 0.9 * max(ob, 0.0))) + (1.0 - on) * step(0.0, dz_) * (1.0 - smoothstep(kir_yer.y - 0.5, kir_yer.y - 0.05, d_p.y)) * (1.0 - smoothstep(0.1, 0.4, ks)) * exp(-max(dz_, 0.0) / 0.6)) * clamp(0.75 + ak + ob, 0.15, 1.3);
		float kr_ = clamp(max(ust * (0.72 + ak), kos), 0.0, 1.0);
		a0 *= mix(vec3(1.0), vec3(0.50, 0.49, 0.46), 0.80 * kr_);
	}
	vec3 a = dog(a0);
	vec3 t;
	t.xy = nm.xy * 2.0 - 1.0;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	NORMAL_MAP = nm;
	if (!(dot(TANGENT, TANGENT) > 0.01) || !(dot(BINORMAL, BINORMAL) > 0.01)) {      // resmi tek noktaya düşen minik üçgenin teğeti yoktur: kapkara, keskin kenarlı leke kalıyordu
		TANGENT = normalize(cross(NORMAL, abs(NORMAL.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
		BINORMAL = cross(NORMAL, TANGENT);
	}
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nx = dFdx(nw);
	vec3 ny = dFdy(nw);
	float kaba = clamp(o.g, 0.06, 1.0);
	kaba = sqrt(sqrt(kaba * kaba * kaba * kaba + min(0.18, 0.5 * (dot(nx, nx) + dot(ny, ny)))));
	f0_l = mix(vec3(0.04), a, o.b);
	al_l = a * (1.0 - o.b);
	vec3 F = f0_l + (max(vec3(1.0 - kaba), f0_l) - f0_l) * pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, nw);
	vec3 yan = mix(ortam(clamp(r.y * 2.2, -1.0, 1.0)), ortam(r.y), kaba);
	vec3 gb = mix(vec3(1.0), arka, smoothstep(0.18, -0.42, dot(nw, gunes_yon)) * (1.0 - 0.5 * abs(nw.y)));
	is_l = (al_l * ortam(nw.y) * o.r + yan * F * o.r * (1.0 - 0.45 * kaba)) * gb;
	ao_l = mix(1.0, o.r, 0.35);
	ALBEDO = a0;
	METALLIC = o.b;
	ROUGHNESS = kaba;
	SPECULAR = 0.5;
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
	vec3 fr = f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	vec3 g = LIGHT_COLOR * (ATTENUATION * ao_l * nl) * (al_l / PI + fr * dv * SPECULAR_AMOUNT);
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) {
		g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0));
	}
	SPECULAR_LIGHT += g;
}
"""
## Çarpan katman (su izi, nem, yol kiri). Glow açıkken motor sahneyi ¼ parlaklıkta saklar; MUL karışımının çıktısı da ¼'e iner ve
## altındaki duvar simsiyah olurdu (ölçüldü: 0,60 yerine 0,11) → `kat` = 4. Glow kapalıyken 1.
const KOD_CARPAN := """shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, shadows_disabled;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float poz = 1.0;
uniform float kat = 4.0;
vec3 dog(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 cik(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), c)); }
void fragment() { ALBEDO = cik(dog(texture(renk, UV).rgb * kat) / poz); }
"""
static var _kod := {}
static var _hepsi: Array[WeakRef] = []
static var _ekran: Array[WeakRef] = []      # yalnız poz ve kat alanlar (ekranı okuyan su, çarpan katman)
static var _ort := {}
static var _cevre: WeakRef
static var _yer := Color("8a8272")
static var _golge := true


static func _golgelendirici(cift: bool) -> Shader:
	if not _kod.has(cift):
		var s := Shader.new()
		s.code = KOD.replace("cull_back", "cull_disabled") if cift else KOD
		_kod[cift] = s
	return _kod[cift]


## Surun dış yüzü (sur18_pisir.py'nin yinelenen resmi): pano ağının kendi resim yeri ve taş kabartısı kullanılmaz; doku yatayda yüzün kendi
## yönünde, düşeyde dünyanın y'sinde okunur, sıralar panodan panoya ve kulenin köşesinde sürer. `eski`: panonun eski resmi kalan yeri (kapı, mazgal).
const KOD_DUVAR_EK := """uniform vec4 dis = vec4(20.0, 9.62, 0.0, 0.0);      // resmin eni, boyu (m), sıfır y'si, yatay kayma
uniform float egik = 0.0;            // 1: dibi dışarı açılan kule yüzü
uniform float duz = 1.0;             // 0: ağın kendi normali (gülle yarasının çanağı)
uniform vec4 eski = vec4(0.0);       // panonun resminde x0, y0, x1, y1
uniform sampler2D renk_e : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_e : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabart_e : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 p_uv;
varying float derin;
"""


## Korkuluğu taşıyan konsollar 2,46 m öne çıkar; gerçek güneş yüzü o kadar sıyırır ki gölgeleri 6 m iner, birbirine karışır ve duvarı baştan başa örterdi: yüzey eş aydınlık,
## konsollar gölgesiz okunuyordu. Perde duvarında gölge harita yerine burada hesaplanır: aynı yandan, biraz daha karşıdan gelen güneş (1 m çıkıntı → YAN m yana, IN m aşağı).
## Konsolların yeri ve eni halic3d.gd `KEMER_EN`/`KEMER_BOY` ile aynı (x, yarı en, boy). Kulenin gölgesi de buradan.
const KOD_KONSOL := """varying float kon_g;
const float K_YAN = 1.25;
const float K_IN = 1.05;
const vec3 KON[12] = vec3[12](vec3(-13.900, 0.443, 1.00), vec3(-11.520, 0.338, 0.93), vec3(-9.070, 0.466, 1.03), vec3(-6.315, 0.438, 0.89), vec3(-3.935, 0.343, 1.02), vec3(-1.705, 0.389, 0.95), vec3(0.975, 0.490, 0.88), vec3(3.640, 0.384, 1.04), vec3(5.905, 0.359, 0.92), vec3(8.465, 0.481, 1.00), vec3(11.025, 0.359, 0.87), vec3(13.435, 0.431, 0.97));
float dz_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float dz_g(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(dz_h(i), dz_h(i + vec2(1.0, 0.0)), f.x), mix(dz_h(i + vec2(0.0, 1.0)), dz_h(i + vec2(1.0, 1.0)), f.x), f.y); }
float konsol_golge(vec3 p) {
	float x = p.x - floor((p.x + 17.0) / 34.0) * 34.0, y = p.y, a = 1.0, xf = x + K_YAN * 2.46, yf = y + K_IN * 2.46;
	float alt = 8.86;      // korkuluğun alt kenarı: iki konsol arasında basık kemer
	for (int i = 0; i < 11; i++) {
		float m = 0.5 * (KON[i].x + KON[i + 1].x), h = 0.5 * (KON[i + 1].x - KON[i].x);
		if (abs(xf - m) <= h) { float q = clamp(abs(xf - m) / max(h - KON[i].y * 0.75, 0.1), 0.0, 1.0); float rk = fract(sin(float(i) * 12.9 + floor((p.x + 17.0) / 34.0) * 4.7) * 437.58); alt = 8.72 + 0.14 * rk + (0.36 + 0.26 * fract(rk * 7.3)) * sqrt(1.0 - q * q); }
	}
	float kr = 0.055 * sin(p.x * 6.3 + 2.0 * sin(p.y * 4.1)) + 0.035 * sin(p.x * 17.0 + p.y * 9.0);      // taşın girintisi çıkıntısı: kenar cetvelle çizilmiş yay değil
	a *= 1.0 - smoothstep(-0.055, 0.055, yf - alt + kr);
	for (int i = 0; i < 12; i++) {
		if (KON[i].x < x - 0.6 || KON[i].x > xf + 0.6) { continue; }
		float s0 = (KON[i].x - KON[i].y - x) / K_YAN, s1 = (KON[i].x + KON[i].y - x) / K_YAN;
		for (int j = 0; j < 4; j++) {      // dört basamak: alttaki 62 cm, üstteki 2,46 m çıkar
			float y0 = 9.62 - (1.71 - 0.32 * float(j)) * KON[i].z, y1 = y0 + 0.33 * KON[i].z;
			float b0 = max(max(s0, (y0 - y) / K_IN), 0.0), b1 = min(min(s1, (y1 - y) / K_IN), 0.62 * float(j + 1));
			a *= 1.0 - smoothstep(0.0, 0.09, b1 - b0 + 0.4 * kr);
		}
	}
	a *= 1.0 - smoothstep(0.0, 0.16, 3.1 - max((13.9 - x) / K_YAN, 0.0));      // +x yanındaki kule
	return a;
}
"""


static func duvar(renk: Texture2D, orm: Texture2D, kabart: Texture2D, s := {}) -> ShaderMaterial:
	if not _kod.has("duvar"):
		var g := Shader.new()
		var k := KOD.replace("void vertex() {\n", KOD_DUVAR_EK + KOD_KONSOL + "void vertex() {\n	p_uv = UV;\n	derin = smoothstep(0.05, 0.16, VERTEX.z);\n" \
			+ "	if (duz > 0.5 && (egik > 0.5 ? VERTEX.z < 0.06 : abs(VERTEX.z) < 0.05)) { NORMAL = normalize(vec3(0.0, egik * max(0.099 - 0.011 * VERTEX.y, 0.0), -1.0)); }\n" \
			+ "	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), abs(NORMAL.y) > 0.95 ? vec3(0.0, 0.0, -1.0) : NORMAL)); BINORMAL = normalize(cross(NORMAL, TANGENT));\n")
		k = k.replace("	d_n = abs(mat3(MODEL_MATRIX) * NORMAL);\n}", "	d_n = abs(mat3(MODEL_MATRIX) * NORMAL);\n	UV = vec2(dot(d_p, normalize(mat3(MODEL_MATRIX) * (duz > 0.5 ? TANGENT : vec3(-1.0, 0.0, 0.0)))) / dis.x + dis.w, 1.0 - (d_p.y - dis.z) / dis.y);\n}")
		# Deniz yüzünü güneş sıyırır: kulenin sura düşen gölgesi aydınlıktan yalnız %17 koyuydu, duvar boydan boya eş aydınlık, taşın kabartısı baskı gibi okunuyordu.
		# Yalnız denize bakan yüzde ortam ışığı kısılır, güneş o kadar açılır: güneşteki taşın tonu aynı kalır, gölge ve kabartı okunur.
		k = k.replace("varying float derin;\n", "varying float derin;\nvarying float deniz;\n")
		k = k.replace("	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), abs(NORMAL.y)", "	deniz = smoothstep(0.5, 0.9, -normalize(mat3(MODEL_MATRIX) * NORMAL).z);\n	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), abs(NORMAL.y)")
		k = k.replace("(1.0 - 0.45 * kaba)) * gb;", "(1.0 - 0.45 * kaba)) * gb * mix(vec3(1.0), vec3(0.61, 0.65, 0.73), deniz);")
		k = k.replace("(ATTENUATION * ao_l * nl)", "((kon_g >= 0.0 && LIGHT_IS_DIRECTIONAL ? kon_g : ATTENUATION) * ao_l * nl * mix(1.0, 1.70, deniz))")
		k = k.replace("	vec3 nm = texture(kabart, UV).rgb;\n", "	vec3 nm = texture(kabart, UV).rgb;\n	kon_g = deniz > 0.5 && kir_yer.y > 0.0 && abs(d_p.z - kir_yer.x) < 0.45 && d_p.y < 9.7 ? konsol_golge(d_p) : -1.0;\n" \
			+ "	if (eski.z > 0.0) {\n		vec3 e_a = texture(renk_e, p_uv).rgb * ton, e_o = texture(orm_e, p_uv).rgb, e_n = texture(kabart_e, p_uv).rgb;\n" \
			+ "		if (p_uv.x > eski.x && p_uv.x < eski.z && p_uv.y > eski.y && p_uv.y < eski.w) { a0 = e_a; o = e_o; nm = e_n; } else { a0 *= 1.0 - 0.7 * derin; }\n	}\n" \
			+ "	{      // derz her yerde aynı koyulukta çizgiydi, duvar desen gibi okunuyordu: bölge bölge harcı taşın yüzüne kadar dolu, kimi yerde yağmurla açılmış\n		float dz = dot(texture(renk, UV).rgb, vec3(0.34)) / max(dot(textureLod(renk, UV, 5.0).rgb, vec3(0.34)), 0.03);\n" \
			+ "		float dm = smoothstep(0.42, 0.62, dz_g(d_p.xy * vec2(0.30, 0.42) + 3.7) * 0.62 + dz_g(d_p.xy * vec2(0.95, 1.3)) * 0.38);\n" \
			+ "		a0 *= mix(1.0, clamp(0.90 / max(dz, 0.25), 1.0, 2.6), 0.72 * dm * smoothstep(0.86, 0.62, dz)); nm.xy = mix(nm.xy, vec2(0.5), 0.50 * dm * smoothstep(0.90, 0.66, dz));\n	}\n" \
			+ "	a0 *= mix(vec3(0.90, 0.90, 0.92), vec3(1.06, 1.04, 1.0), smoothstep(0.12, 0.62, 1.0 - d_p.y / 9.5)) * mix(vec3(0.88, 0.90, 0.88), vec3(1.0), smoothstep(0.4, 2.6, d_p.y));\n")      # yağmur yıkaması: üst üçte bir isli, orta yıkanmış, dip nemli
		k = k.replace("		a0 *= mix(1.0, dl, leke_duz * (1.0 - smoothstep(0.10, 0.20, lo.r - lo.g)));\n", "")      # bu resme leke pişmedi
		g.code = k
		_kod["duvar"] = g
	var m := malzeme(renk, orm, kabart, s)
	m.shader = _kod["duvar"]
	return m


## renk, orm, kabart dokuları; s: ek değişkenler (ton: Color, kose)
static func malzeme(renk: Texture2D, orm: Texture2D, kabart: Texture2D, s := {}, cift := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _golgelendirici(cift)
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("orm", orm)
	m.set_shader_parameter("kabart", kabart)
	for k: String in s:
		var v: Variant = s[k]
		m.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)
	for k: String in _ort:
		m.set_shader_parameter(k, _ort[k])
	_hepsi.append(weakref(m))
	return m


static func carpan(renk: Texture2D) -> ShaderMaterial:
	if not _kod.has("carpan"):
		var s := Shader.new()
		s.code = KOD_CARPAN
		_kod["carpan"] = s
	var m := ShaderMaterial.new()
	m.shader = _kod["carpan"]
	m.set_shader_parameter("renk", renk)
	for k: String in ["poz", "kat"]:
		if _ort.has(k):
			m.set_shader_parameter(k, _ort[k])
	_hepsi.append(weakref(m))
	return m


## Elde çoğaltılmış malzeme: ortam ve poz değişince o da tazelensin
static func kaydet(m: ShaderMaterial) -> void:
	_hepsi.append(weakref(m))


## Kendi ışığı olan ama ekranla çarpışan/ekranı okuyan malzeme: yalnız `poz` ve `kat` (glow açıkken karenin saklandığı ¼'ün tersi)
static func ekranla(m: ShaderMaterial) -> void:
	_ekran.append(weakref(m))
	for k: String in ["poz", "kat"]:
		if _ort.has(k):
			m.set_shader_parameter(k, _ort[k])


## Sahnenin göğünden ortam: yordamsal gökte üst/ufuk rengi, yoksa düz ortam rengi. `yer`: yerden/sudan seken ışığın rengi.
static func ortam(e: Environment, yer := Color("8a8272"), golge := true) -> void:
	_cevre = weakref(e)
	_yer = yer
	_golge = golge
	tazele(e)


## Göğü yordamsal olmayan sahne (18B, P8 göğü): üç ortam rengi elden verilir, doğrusal ışınım
static func elle(e: Environment, gok: Vector3, ufuk: Vector3, zemin: Vector3) -> void:
	_cevre = weakref(e)
	e.set_meta("dis_ortam", [gok, ufuk, zemin])
	tazele(e)


## Look (kalite, gece/gündüz) Environment'ı değiştirdikten sonra: yalnız kayıtlı sahne için
static func tazele(e: Environment) -> void:
	if e == null or _cevre == null or _cevre.get_ref() != e:
		return
	var g := e.ambient_light_color.srgb_to_linear()
	var u := g
	if e.sky != null and e.sky.sky_material is ProceduralSkyMaterial:
		var p := e.sky.sky_material as ProceduralSkyMaterial
		g = p.sky_top_color.srgb_to_linear()
		u = p.sky_horizon_color.srgb_to_linear()
	var y := _yer.srgb_to_linear()
	var k := e.ambient_light_energy
	_ort = {"gok": Vector3(g.r, g.g, g.b) * k, "ufuk": Vector3(u.r, u.g, u.b) * k, "zemin": Vector3(y.r, y.g, y.b) * k,
		"poz": e.tonemap_exposure, "golgeli": 1.0 if _golge else 0.0, "kat": 4.0 if e.glow_enabled else 1.0, "son": 1.0 if e.glow_enabled or e.adjustment_enabled else 0.0}
	if e.has_meta("dis_ortam"):
		var o: Array = e.get_meta("dis_ortam")
		_ort["gok"] = o[0]
		_ort["ufuk"] = o[1]
		_ort["zemin"] = o[2]
	var kalan: Array[WeakRef] = []
	for w in _hepsi:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			kalan.append(w)
			for a: String in _ort:
				m.set_shader_parameter(a, _ort[a])
	_hepsi = kalan
	kalan = []
	for w in _ekran:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			kalan.append(w)
			m.set_shader_parameter("poz", _ort["poz"])
			m.set_shader_parameter("kat", _ort["kat"])
	_ekran = kalan
