// IST3D P8 — su. Haliç, Boğaz, Marmara, rıhtım, gece deniz savaşı ve ırmak aynı dosyadan çizilir.
// Köşe dalgası (waves) ve genliği GDScript'teki kayık/yüzen kişi hesabıyla aynıdır: DEĞİŞTİRMEYİN.
// Piksel başına doku okuması: yakında 3 dalga + 1 leke + 2 derinlik, uzakta 2 dalga + 1 leke + 3 derinlik, alçak gözde yakın su 3 dalga + 3 derinlik, alttan bakışta 4 dalga + 1 leke + 1 derinlik = 6 (en çok). Renkler sRGB verilir; hesap doğrusal uzayda (dog/cik).
shader_type spatial;
render_mode cull_disabled, depth_draw_always;

// ---- eski arayüz (adlar ve anlamlar aynı)
uniform vec4 shallow_color : source_color = vec4(0.10, 0.50, 0.58, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.20, 0.32, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 0.96, 0.97, 1.0);
uniform float wave_height = 0.35;
uniform float shore_z = 0.0;
uniform float foam_width = 4.0;
uniform vec4 under_color : source_color = vec4(0.05, 0.30, 0.36, 1.0);
// Kameranın yakınında dalgalar yatışır: yüzerken dalga kameranın içinden geçmesin.
uniform float calm_inner = 5.0;
uniform float calm_outer = 28.0;
// Ufuktaki gök rengi: yatay bakışta suyun yansıttığı renk (tepe rengi: gok_tepe)
uniform vec4 sky_tint : source_color = vec4(0.62, 0.78, 0.9, 1.0);
uniform float fresnel_strength = 0.5;
// En ince kırışıklığın gücü ve seyrek ışıltı noktaları (yalnız yakında)
uniform float ripple = 0.25;
uniform float glint = 0.8;
// Akarsu: her şey akış yönünde kayar; akıntı boyunca uzamış köpük çizgileri (0: kapalı, deniz)
uniform vec2 flow = vec2(0.0, 0.0);
uniform float streaks = 0.0;

// ---- yeni (varsayılanları iyi görünür; IstGok.su() saat kipine göre doldurur)
uniform sampler2D dalga_doku : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;   // RG eğim, B yükseklik, A köpük danteli
uniform sampler2D leke_doku : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;    // R rüzgâr lekesi, G düz su çizgisi, B bulut gölgesi, A ince
uniform sampler2D kopuk_doku : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;  // fırtına köpüğü: R kalınlık (eşik = örtü payı), G kabarık/çukur ışık
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 gok_tepe : source_color = vec4(0.0, 0.0, 0.0, 0.0);      // tepedeki gök rengi; alfa 0: sky_tint'ten türetilir
uniform vec4 kiyi_yansima : source_color = vec4(0.44, 0.42, 0.32, 1.0);   // suya düşen kıyı, duvar, gemi rengi
uniform vec4 tepe_yansima : source_color = vec4(0.33, 0.35, 0.22, 1.0);   // uzak kıyının ve tepelerin yansıma rengi
uniform float yansima_guc = 0.85;      // kıyı yansımasının gücü
uniform float kiyi_boy = 8.0;          // alçak gözde (kayık) kıyıdaki yapıların sayılan boyu, m: yansımaları buna göre yumuşak biter
uniform vec4 kiyi_mazgal = vec4(0.0);  // surun dişleri: aralık m, dolu payı 0..1, yükseklik m, surun doğrultusu (yatay açı, radyan); 0: düz üst kenar
uniform vec2 kiyi_kusak = vec2(0.0);   // duvardaki tuğla kuşağı: ilk yüksekliği ve aralığı, m (y 0: yok); alçak gözde yansımada sezilir
uniform vec4 kiyi_duvar = vec4(0.0);   // surun su kenarındaki ayağı: xy bir ucu, zw öbür ucu (dünya x ve z); alçak gözde yansıması düzlemden hesaplanır (kiyi_boy, kiyi_mazgal, kiyi_kusak ile). 0: derinlik tamponundan yoklanır
uniform float tepe_boy = 1.0;          // karşı kıyı yansımasının bakana doğru uzunluğu (1 akşam ve gece, küçük: yüksek güneşte kısa kuşak)
uniform int engel_say = 0;             // sudaki ayaklar (kazık, direk): kaç tanesi dolu. Yansıma, temas halkası, ırmakta V izi, fırtınada çarpma köpüğü bunlardan hesaplanır
uniform vec4 engel[24];                // xy dünya x ve z, z yarıçap (m), w su üstündeki boyu (m; 0: yansıması çizilmez)
uniform int cisim_say = 0;             // tekneler ve iskele tablası: kaç tanesi dolu (liste boşsa yansımalar derinlik tamponundan yoklanır)
uniform vec4 cisim[8];                 // xy dünya x ve z, z doğrultu (rotation.y, radyan), w altının sudan yüksekliği (0: yüzen tekne; büyük: havada duran tabla)
uniform vec4 cisim_boy[8];             // x yarı en, y yarı boy, z üst kenarın sudan yüksekliği, w çektiği su (m)
uniform float ayna_ekran = 0.0;        // surun yansıması: 1 karenin kendisinden okunur, 0 P8'in formülü
uniform sampler2D ekran_doku : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 ayna_ton = vec3(1.36, 1.21, 0.98);      // yansıyan taşın sıcaklığı: suyun mavisiyle karışınca mora dönüyordu
uniform float kat = 4.0;               // glow açıkken motor kareyi ¼ parlaklıkta saklar
uniform vec4 enkaz[4];                 // yüzen fıçı ve kalaslar: xy yer (x, z), z yarıçap (m; 0: yok)
uniform float orta_dalga = 0.0;        // 5–20 m yüksekten bakışta dalga yüzlerinin açık-koyu karşıtlığı
uniform vec4 sur_ayak = vec4(0.0);     // surun suya giren topuğu: x bir kulenin ekseni, y kule aralığı, z kulenin topuklu yarı eni, w perde topuğunun z'si (0: yok)
uniform vec3 sur_kule = vec3(3.1, 3.1, 16.2);   // kulenin yarı eni, duvardan çıkıntısı, dişleriyle boyu (m)
uniform vec4 sur_iskele = vec4(0.0);   // kapının iskelesi: x orta, y yarı en, z ön kenarın z'si (y 0: yok)
uniform float dalgacik = 1.0;          // dokudan gelen dalgaların dikliği
uniform float dalga_olcek = 1.0;       // dokudan gelen dalgaların boyu (fırtınada büyür)
uniform float gunes_yolu = 1.0;        // güneş / ay parıltısının gücü
uniform float gunes_golgeli = 0.0;      // 1: güneş gölge düşürüyor (ayrı geçiş), payı doğrusal toplanır (KARAR 1); ist_gok.gd su() yazar
uniform float poz = 0.92;                // Environment.tonemap_exposure ile aynı olmalı
uniform float son = 1.0;                 // KARAR 2: 1 oyun (glow ya da adjustment açık: ek geçiş yalnız sRGB'de toplanır), 0 düz sahne (Filmic + sRGB)
uniform float yol_tavan = 1.3;          // yolun en parlak yeri (ışığın kaç katı): yükselirse ortası düzleşir
uniform float berraklik = 1.5;         // dibin göründüğü derinlik, m
uniform float kiyi_kopuk = 1.0;        // kazık, duvar ve kumsal çevresindeki ince köpük
uniform float yol_orta = 0.45;        // ışık yolunun orta uzaklıktaki dolgunluğu (yüksek göz)
uniform float yol_yakin = 1.0;        // yolun gözün dibindeki pullarının parlaklığı
uniform float alan_guc = 0.0;         // 30-70 m'lik rüzgâr alanları: pürüzlülük ve ton birlikte değişir
uniform float leke_guc = 1.0;          // rüzgâr lekelerinin karşıtlığı
uniform float firtina = 0.0;           // 0 sakin … 1 çatlayan tepeler
uniform float govde_isik = 0.25;       // suyun kendi renginin parlaklığı (deniz ışığın azını geri verir)
uniform float gok_dik = 2.6;            // yansıyan göğün ufuk renginden tepe rengine geçişi (büyük: su daha mavi)
uniform float gok_isik = 1.0;          // yansıyan göğün parlaklığı
uniform float gun_isik = 0.0;          // 1: gök ışığı aşağıdaki GUN satırından (duvarlarla aynı kaynak); 0: sahnenin ortam ışığından
uniform vec3 gok_ust = vec3(0.30, 0.40, 0.58);
uniform vec3 gok_ufuk = vec3(0.44, 0.46, 0.48);
uniform vec3 ates_renk = vec3(1.0, 0.7, 0.4);     // alçak güneşte ufuktaki sıcak kuşak (ist_gok.gdshader ufuk_ates ile aynı)
uniform float ates = 0.0;
uniform vec2 gunes_yon = vec2(0.0, -1.0);         // güneşin yatay yönü (xz)
uniform vec4 bulut_yansima[64];                   // bulut şeridinin yön × yükseklik (4°, 11°, 21°, 36°) örtüsü: suya düşen yumuşak bulut, doku okuması yok
uniform vec3 bulut_renk = vec3(0.8, 0.8, 0.8);
uniform float bulut_guc = 0.0;
uniform float bulut_kayma = 0.0;

varying vec3 world_pos;
varying float wave;
varying vec3 v_bak;        // sudan göze, dünya
varying vec4 v_su;         // x alttan bakışta yansıma payı, y dalga yüzünün bakana dönüklüğü 0..1, z çözülmeyen eğim sapması, w ışıltı payı
varying float v_kopuk;     // köpük payı
varying vec3 is_l;           // ortam + yansıma (doğrusal): KARAR 1 düzeltmesi için
varying vec3 is_a;
varying vec4 v_lk0;         // rüzgâr lekesi, gözün altında; v_lkx, v_lkz 10 m başına değişimi (yakında okuma yerine)
varying vec4 v_lkx;
varying vec4 v_lkz;
varying vec3 v_sik;        // x parıltının öbek öbek sıklığı, y yumuşak zeminin gücü, z yüksekten bakış (pullar yumuşar, her biri ayrı güçte)
varying vec3 v_yol;        // x toplam eğim değişkesi (rüzgâr lekesinden bağımsız), y ışıltı öbeği, z uzaklık 0..1

float kare(float x) { return x * x; }      // pow(eksi, 2.0) tanımsızdır
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) { return max(1.055 * pow(max(e, vec3(0.0)), vec3(0.41666667)) - 0.055, vec3(0.0)); }

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

// köpük danteli (hesaplı, okuma yok): hücre aralarında ince ağ, w büyüdükçe delikler kapanır
float dantel(vec2 p, float w) {
	vec2 i = floor(p), f = fract(p); float a = 8.0, b = 8.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float h = hash2(i + g); vec2 r = g + 0.05 + 0.9 * vec2(h, fract(h * 57.31)) - f; float d = dot(r, r);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	} }
	return 1.0 - smoothstep(w * 0.20, w * 1.15, sqrt(b) - sqrt(a));
}

// akıntı köpüğü parçaları: h hücre boyu (akış boyu, eni), en yarı kalınlık (m), sk doluluk 0..1, pk pikselin eni. Her hücrede en çok bir kısa, uçları incelen yay
float parca(vec2 p, vec2 h, float en, float s, float sk, float pk) {
	float o = 0.0, r0 = floor(p.y / h.y);
	for (int j = -1; j <= 1; j++) {
		float ri = r0 + float(j), xs = p.x / h.x + hash2(vec2(ri, s)) * 13.0, ci = floor(xs), k = hash2(vec2(ci + s * 7.0, ri)), k2 = fract(k * 61.7), k3 = fract(k * 917.3), k4 = fract(k * 3571.0);
		if (k > sk) { continue; }
		float L = h.x * mix(0.17, 0.47, k2 * k2), u = ((xs - ci) * h.x - mix(L, h.x - L, k3)) / L; if (abs(u) > 1.0) { continue; }
		float m = 1.0 - u * u, y = p.y - (ri + 0.5 + (k4 - 0.5) * 0.7 + (k2 - 0.5) * 0.7 * u * u + (k3 - 0.5) * 0.45 * u) * h.y;
		float w = en * mix(0.45, 1.25, k4) * m, wp = max(w, pk * 0.75);
		o = max(o, (1.0 - smoothstep(wp * 0.30, wp * 1.25, abs(y))) * min(w / wp, 1.0) * mix(0.55, 1.0, k3) * smoothstep(0.0, 0.45, m));
	}
	return o;
}

// yüksekten bakışta ışıltı: hücre başına tek nokta, kendi hızında yanıp söner (eğimin eş çizgilerine dizilip solucan gibi durmaz)
float pul(vec2 p, vec2 c, float t, float ol) {
	vec2 g = p / c; float sr = floor(g.y); g.x += 0.61 * sr + hash2(vec2(sr, 3.0)); vec2 i = vec2(floor(g.x), sr); float h = hash2(i), h2 = fract(h * 61.7), h3 = fract(h * 917.3);
	if (fract(h * 37.9) > ol) { return 0.0; }
	vec2 d = (fract(g) - 0.5 - (vec2(h2, h3) - 0.5) * vec2(0.30, 0.42)) / vec2(0.55 + 0.45 * h3, 0.70 + 0.30 * h2); d.y += 0.9 * (h - 0.5) * d.x + 0.8 * (h2 - 0.5) * d.x * d.x;
	return (1.0 - smoothstep(0.04, 0.34, length(d))) * (0.30 + 0.70 * pow(0.5 + 0.5 * sin(t * (1.2 + 1.9 * h2) + h * 40.0), 0.6));
}

// kabarcıklar: hücre başına bir, m büyüdükçe çoğalır ve irileşir (hesaplı)
float kabar(vec2 p, float m) {
	float o = 0.0; vec2 i = floor(p - 0.5);
	for (int y = 0; y <= 1; y++) { for (int x = 0; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y)); float h = hash2(c), k = fract(h * 91.7); if (k > m * 1.25) { continue; }
		float r = length(p - c - 0.5 - 0.34 * (vec2(h, fract(h * 57.31)) - 0.5) * 2.0), R = mix(0.22, 0.52, fract(h * 13.7)) * smoothstep(0.0, 0.45, m);
		o = max(o, smoothstep(R, R * 0.72, r) * mix(0.62, 1.0, smoothstep(R * 0.35, R * 0.8, r)));
	} }
	return o;
}

// bakışa dik uzanan kırışık (-0.5..0.5): dünyaya bağlı üç doğrultunun karışımı, bakış döndükçe kaymaz. en: bakış boyunca, boy: enine (m)
float kirisik(vec2 p, vec2 Vh, float en, float boy) {
	float s = 0.0, w = 0.0;
	for (int i = 0; i < 3; i++) { float a = 0.35 + float(i) * 1.0471976; vec2 n = vec2(cos(a), sin(a)); float k = abs(dot(n, Vh)); k *= k * k; k *= k; s += k * (vnoise(vec2(dot(p, n) / en, dot(p, vec2(-n.y, n.x)) / boy) + float(i) * 7.3) - 0.5); w += k * k; }
	return s / sqrt(max(w, 1e-4));
}

// yağmur: hücre başına bir damla, halkası açılıp söner (hesaplı)
float damla(vec2 p, float t) {
	float o = 0.0;
	for (int k = 0; k < 2; k++) { vec2 g = p / (k == 0 ? 0.62 : 0.41) + float(k) * 7.7, i = floor(g), f = fract(g) - 0.5; float h = hash2(i), z = fract(t * 1.3 + h * 7.0), h1 = hash2(i + floor(t * 1.3 + h * 7.0)); if (h1 > 0.6) { continue; }
		float r = length(f - (vec2(h1, fract(h1 * 57.3)) - 0.3) * 0.5), R = 0.04 + 0.26 * z; o += (smoothstep(0.045, 0.0, abs(r - R)) - 0.12 * smoothstep(0.05, 0.0, abs(r - R + 0.06))) * (1.0 - z); }
	return o;
}

// uzakta doku çözülmez: örtünün kendisi görünür
float fb_uzak(float bz, float fe) { return 0.30 + 0.62 * bz; }

// yumuşak hücre sınırı uzaklığı (F2 - F1), noktalar yavaşça gezinir: alttan bakışta yüzeyin mercek ağı
float hucre(vec2 p, float t, out vec2 mrk) {      // mrk: en yakın hücre merkezine yön
	vec2 i = floor(p), f = fract(p); float a = 8.0, b = 8.0; mrk = vec2(0.0);
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float h = hash2(i + g); vec2 r = g + 0.5 + 0.38 * sin(vec2(h, fract(h * 57.31)) * 6.2831853 + t) - f; float d = dot(r, r);
		if (d < a) { b = a; a = d; mrk = r; } else if (d < b) { b = d; }
	} }
	mrk *= smoothstep(0.0, 0.42, sqrt(b) - sqrt(a));      // sınırda ve ortada yatık: kenar keskin kesilmez
	return sqrt(b) - sqrt(a);
}

float waves(vec2 p, float t) {
	return sin(p.x * 0.13 + t * 1.1) * 0.5
		+ sin(p.y * 0.19 - t * 0.8) * 0.35
		+ sin((p.x + p.y) * 0.06 + t * 0.5) * 0.6
		+ sin((p.x - p.y) * 0.31 + t * 1.7) * 0.15;
}

// waves() yüksekliğinin eğimi (gölgeleme için; köşe ağı ne kadar seyrek olursa olsun yüzey pürüzsüz)
vec2 waves_egim(vec2 p, float t) {
	float a = cos(p.x * 0.13 + t * 1.1) * 0.065;
	float b = cos(p.y * 0.19 - t * 0.8) * 0.0665;
	float c = cos((p.x + p.y) * 0.06 + t * 0.5) * 0.036;
	float d = cos((p.x - p.y) * 0.31 + t * 1.7) * 0.0465;
	return vec2(a + c + d, b + c - d);
}

// fırtına dalgası: rüzgâra dik, uzun, sivri sırtlı sıra. Dönen: xy eğim (dünya), z yükseklik 0..1, w kırılan sırttaki köpük; iz sırtın arkasında kalan köpük
vec4 sira(vec2 p, vec2 yon, float L, float H, float hiz, float s, float t, float ayak, inout float iz, inout float gl) {
	const float C = 0.66;                                            // sırtın yeri: arka yüz uzun ve yatık, ön yüz kısa ve dik
	vec2 r = vec2(dot(p, yon) - hiz * t, dot(p, vec2(-yon.y, yon.x)));
	float n0 = vnoise(vec2(r.y / (L * 1.9), r.x / (L * 4.0) + s)), n1 = vnoise(vec2((r.y + 1.0) / (L * 1.9), r.x / (L * 4.0) + s));
	float f = r.x / L + (n0 - 0.5) * 1.5, k = floor(f), u = f - k, a = u < C ? u / C : (1.0 - u) / (1.0 - C);
	float g = smoothstep(0.14, 0.60, vnoise(vec2(r.y / (L * 1.6) + k * 17.3, k * 3.7 + s)));      // her sırt sonlu uzunlukta: iki ucunda alçalır
	float cz = 1.0 - smoothstep(L * 0.10, L * 0.42, ayak), m = H * g * cz, dh = 2.0 * a * m * (u < C ? 1.0 / C : -1.0 / (1.0 - C)) * smoothstep(0.0, 0.12, abs(u - C));
	float ard = (C - u) * L, kr = smoothstep(0.40, 0.62, vnoise(vec2(r.y / (L * 0.33) + k * 5.1, s + k * 1.9 + t * 0.10))) * smoothstep(0.40, 0.85, g) * cz;      // yalnız yüksek yerde, parça parça kırılır
	float et = (vnoise(vec2(r.y / (L * 0.055), k * 2.3 + s + t * 0.35)) - 0.35) * L * 0.075;                  // köpüğün ön kenarı dil dil dökülür
	float kop = kr * smoothstep(L * 0.17, 0.0, max(-ard, 0.0) - et) * exp(-max(ard, 0.0) / (L * 0.080));
	kop = max(kop, 0.52 * step(10.0, L) * smoothstep(0.22, 0.60, g) * cz * exp(-kare((ard - L * 0.004) / (L * 0.016 + ayak * 0.8))) * smoothstep(0.44, 0.64, vnoise(vec2(r.y / (L * 0.11) + 3.0, k * 4.1 + s)) * 0.6 + vnoise(vec2(r.y / (L * 0.030), k + s + t * 0.3)) * 0.4));      // kırılmayan sırtta da kesik kesik ince köpük dudağı
	iz = max(iz, ard > 0.0 ? kr * exp(-ard / (L * 0.15)) * smoothstep(0.0, L * 0.03, ard) * smoothstep(0.42, 0.72, vnoise(vec2(r.x / (L * 0.17), r.y / (L * 0.060) + s)) * 0.65 + vnoise(vec2(r.x / (L * 0.07), r.y / (L * 0.026))) * 0.35) * smoothstep(0.30, 0.85, kr) : 0.0);      // rüzgâr boyunca tel tel uzar
	gl = max(gl, ard < 0.0 ? kr * (0.72 * smoothstep(-L * 0.20, -L * 0.015, ard) + 0.45 * smoothstep(-L * 0.075, -L * 0.030, ard)) * (1.0 - kop) : 0.0);      // kırılan sırtın önüne düşen gölge
	return vec4(yon * dh / L + vec2(-yon.y, yon.x) * dh * 1.5 * (n1 - n0), a * a * g * cz, kop);
}

vec2 cevir(vec2 p, vec2 cs) { return vec2(p.x * cs.x - p.y * cs.y, p.x * cs.y + p.y * cs.x); }
vec2 geri(vec2 p, vec2 cs) { return vec2(p.x * cs.x + p.y * cs.y, -p.x * cs.y + p.y * cs.x); }

// dokunun, ekran ayak izi yüzünden çözülemeyen oktav payı (0 hepsi görünür, 1 hepsi ortalandı)
float cozulmeyen(float ayak, float tile) { return clamp(log2(max(ayak * 380.0 / tile, 1.0)) / 5.4, 0.0, 1.0); }

// yansıma yönünün yüksekliğine göre gök rengi (doğrusal)
vec3 gok(vec3 R, float t) {
	float y = max(R.y, 0.0);
	vec3 u = dog(sky_tint.rgb);
	vec3 h = mix(u, mix(u * vec3(0.20, 0.40, 0.72), dog(gok_tepe.rgb), gok_tepe.a), 1.0 - exp(-y * gok_dik));
	vec2 dh = normalize(R.xz + vec2(1e-5));
	if (ates > 0.0) { float ca = dot(dh, gunes_yon) * 0.5 + 0.5; h = mix(h, ates_renk, ates * exp(-y * 3.2) * (0.16 + 0.84 * ca * ca * ca)); }
	if (bulut_guc > 0.0) {
		float x = fract(atan(dh.x, -dh.y) / 6.2831853 + bulut_kayma + t * 0.000022) * 64.0 - 0.5;
		int i0 = int(floor(x)); float f = fract(x); f = f * f * (3.0 - 2.0 * f);
		vec4 b = mix(bulut_yansima[(i0 + 64) % 64], bulut_yansima[(i0 + 65) % 64], f);
		float e = degrees(asin(min(y, 1.0)));
		float o = mix(mix(mix(b.x, b.y, smoothstep(4.0, 11.0, e)), b.z, smoothstep(11.0, 21.0, e)), b.w, smoothstep(21.0, 36.0, e)) * (1.0 - smoothstep(40.0, 62.0, e));
		h = mix(h, mix(bulut_renk, h * (dot(bulut_renk, vec3(0.33)) / max(dot(h, vec3(0.33)), 1e-3)), 0.55), o * bulut_guc * 0.62 * smoothstep(0.0, 6.0, e));      // suda dağılan bulut: göğün renginde açık leke, gri değil
	}
	return h;
}

// derinlik tamponunda bulunan nokta listedeki bir cisme aitse 0: onun yansıması zaten hesaplı
float listede_yok(vec3 k) {
	for (int i = 0; i < min(engel_say, 24); i++) { if (engel[i].w > 0.0 && length(k.xz - engel[i].xy) < engel[i].z + 0.22) { return 0.0; } }
	for (int i = 0; i < min(cisim_say, 8); i++) { vec4 c = cisim[i]; vec2 r = k.xz - c.xy, cs = vec2(cos(c.z), sin(c.z)), a = abs(vec2(r.x * cs.x - r.y * cs.y, r.x * cs.y + r.y * cs.x)); if (a.x < cisim_boy[i].x + 0.35 && a.y < cisim_boy[i].y + 0.35) { return 0.0; } }
	return 1.0;
}

// yansıyan ışının D uzaklığındaki noktasını derinlik tamponunda yoklar: orada ışını kesen kıyı, duvar, tepe ya da tekne varsa rengi döner
vec4 yokla(sampler2D dr, vec4 yan4, vec3 yer, vec3 Rp, float D, float kir, vec3 cam, mat4 vm, mat4 pm, mat4 ipm, mat4 ivm, inout float halka) {
	vec3 yan = yan4.rgb;
	vec4 kl = pm * (vm * vec4(yer + Rp * D, 1.0));
	vec2 ku = kl.xy / max(kl.w, 1e-3) * 0.5 + 0.5;
	if (kl.w <= 0.0 || ku.y >= 1.0) { return yan4; }
	float tas = max(-ku.x, ku.x - 1.0);                              // kare kenarından taşan yansıma: kenardaki piksel sürdürülür, dik kesik olmaz
	ku.x = clamp(ku.x, 0.004, 0.996);
	vec4 p2 = ipm * vec4(vec3(ku, textureLod(dr, ku, 0.0).r) * 2.0 - 1.0, 1.0);
	vec3 k2 = (ivm * vec4(p2.xyz / p2.w, 1.0)).xyz;
	float u2 = length(k2 - cam), h = k2.y - yer.y;
	float v = step(u2, 2500.0) * smoothstep(0.85, 1.0, u2 / max(length(yer - cam), 0.01)) * smoothstep(0.0, mix(0.012, 9.0, step(800.0, D)), h);
	// bulunan nokta ışının yolunda mı: yüksekliği ışının o uzaklıktaki yüksekliğinden az ise ışın üstünden geçer
	v *= mix(smoothstep(0.28, 0.62, h / max(length(k2.xz - yer.xz) * Rp.y / max(length(Rp.xz), 1e-3), 0.05)), 1.0, step(800.0, D));      // uzak kıyı: kesintisiz kuşak
	v *= (1.0 - smoothstep(0.02, 0.35, tas)) * smoothstep(0.0, 0.08, 1.0 - ku.y);
	v *= u2 < 90.0 && v > 0.0 ? listede_yok(k2) : 1.0;
	float uzk = smoothstep(180.0, 320.0, u2);
	vec3 yakin_r = dog(kiyi_yansima.rgb) * mix(vec3(0.36, 0.26, 0.15) * mix(0.55, 1.40, smoothstep(0.05, 0.9, h)), vec3(1.15), smoothstep(1.3, 2.8, h));        // teknenin gövdesi koyu, yelkeni açık
	vec3 uzak_r = mix(dog(kiyi_yansima.rgb) * 1.1, dog(tepe_yansima.rgb), smoothstep(1.5, 7.0, h));
	uzak_r = mix(uzak_r, yan * 0.8, smoothstep(500.0, 1400.0, u2) * 0.45);
	v *= mix(1.0, 0.55, smoothstep(0.035, 0.120, Rp.y) * uzk) * mix(1.0, 1.0 - smoothstep(0.022, 0.050, Rp.y + kir * 0.004), step(800.0, D));      // sırttaki tek tek ağaçlar yansımada kopuk dikdörtgen bırakmasın                       // dalga yansımayı dikine dağıtır: tepe yukarı doğru erir
	v *= mix(1.0, smoothstep(mix(215.0, 75.0, tepe_boy), mix(300.0, 215.0, tepe_boy), length(yer.xz - cam.xz) + kir * mix(34.0, 16.0, tepe_boy)), step(800.0, D));       // uzak kıyı: aşağı doğru sönen, dalgayla yatay kırılan yansıma
	v *= mix(mix(1.0, mix(0.10, 0.62, smoothstep(30.0, 60.0, u2)), smoothstep(0.25, 0.95, h)), 1.0, uzk);                      // alçak gövdenin yansıması su çizgisinden uzaklaştıkça hafifler
	halka = max(halka, v * (1.0 - uzk) * exp(-kare(length(k2.xz - yer.xz) / (0.08 + 0.0012 * u2)) - h * h * 5.0) * (1.0 - smoothstep(22.0, 55.0, u2)));      // cismin suyu deldiği yer: ince köpük halkası için
	v *= yansima_guc * (1.0 - 0.7 * firtina);
	return vec4(mix(yan, mix(yakin_r, uzak_r, uzk), mix(min(v * 2.6, 1.0), v, uzk)), max(yan4.a, v * (1.0 - uzk)));      // yakın cismin yansımasında gök parlaklığı kalmaz (yoksa koyu yerine süt gibi görünür)
}

// Alçak göz (kayık, kıyı): tek örnek, gözün hizasının biraz üstünden arkadaki yapıyı bulur; yapı su çizgisinden kiyi_boy'a dek dolu sayılır. Kenar eğimle yumuşak biter.
vec4 yokla_arka(sampler2D dr, vec3 yan, vec3 yer, vec3 Rp, float duz, float kir, vec3 cam, mat4 vm, mat4 pm, mat4 ipm, mat4 ivm) {
	float D = min((cam.y - yer.y) * 1.25 / max(Rp.y, 0.01) + 2.0, 160.0);
	vec4 kl = pm * (vm * vec4(yer + Rp * D, 1.0));
	vec2 ku = kl.xy / max(kl.w, 1e-3) * 0.5 + 0.5;
	if (kl.w <= 0.0) { return vec4(yan, 0.0); }
	float tas = max(-ku.x, ku.x - 1.0);
	ku = clamp(ku, vec2(0.004), vec2(0.996));
	vec4 p2 = ipm * vec4(vec3(ku, textureLod(dr, ku, 0.0).r) * 2.0 - 1.0, 1.0);
	vec3 k2 = (ivm * vec4(p2.xyz / p2.w, 1.0)).xyz;
	float u = length(k2.xz - yer.xz), u2 = length(k2 - cam), h = k2.y - yer.y, uzk = smoothstep(285.0, 345.0, u2);
	float hy = u * Rp.y / max(length(Rp.xz), 1e-3);                   // ışının o yapıya vardığı yükseklik
	float hk = mix(u * duz, hy, 0.12) + 0.17 * kir;                                        // desen dalgadan az oynar: kuşaklar yatay, kırık çizgiler olarak sezilir
	float dis_y = 0.0;
	if (kiyi_mazgal.x > 0.0) { float m = abs(fract(dot(k2.xz, vec2(cos(kiyi_mazgal.w), sin(kiyi_mazgal.w))) / kiyi_mazgal.x) - 0.5) * 2.0; dis_y = kiyi_mazgal.z * smoothstep(kiyi_mazgal.y - 0.12, kiyi_mazgal.y + 0.12, m) * (1.0 - uzk); }
	float pay = mix(hy, u * duz, 0.78) / mix(max(kiyi_boy - dis_y, h), 42.0, uzk);      // 0 su çizgisi, 1 yapının tepesi
	float v = step(u2, 2500.0) * smoothstep(0.02, 0.12, h) * smoothstep(-mix(0.075, 0.20, uzk), mix(0.075, 0.20, uzk), 0.94 - pay * 0.95 + kir * mix(0.04, mix(0.34, 0.62, uzk), smoothstep(0.0, 0.8, pay))) * mix(1.0, mix(0.42, 1.0, uzk), smoothstep(0.50, 0.98, pay)) * max(smoothstep(1.5, 5.0, u), smoothstep(0.80, 1.05, h) * listede_yok(k2)) * (1.0 - smoothstep(0.05, 0.45, tas));
	vec2 yn = normalize(Rp.xz);
	float gun_alan = smoothstep(-0.35, 0.65, -dot(yn, gunes_yon));     // güneş bakanın arkasındaysa görünen yüz aydınlıktır
	float ds = vnoise(vec2(dot(k2.xz, vec2(-yn.y, yn.x)) * 0.55, hy * 0.16)) * 0.55 + vnoise(vec2(dot(k2.xz, vec2(-yn.y, yn.x)) * 0.35 + 5.0, hy * 1.3)) * 0.45;      // taşın ton oynaması yansımada dikine uzar
	vec3 c = dog(kiyi_yansima.rgb) * mix(vec3(0.76, 0.62, 0.40), vec3(1.0), uzk) * (0.75 + 1.15 * gun_alan) * mix(0.50 + 1.00 * ds, 0.36 + 1.28 * ds, uzk) * mix(0.34, 0.92, smoothstep(-0.1, 2.0, hk)) * mix(mix(0.40, 0.55, uzk), 1.0, smoothstep(0.0, mix(2.6, 0.8, uzk), u)) * (1.0 + 0.22 * kir);
	if (kiyi_kusak.y > 0.0) { float ks = kiyi_kusak.x + kiyi_kusak.y * clamp(floor((hk - kiyi_kusak.x) / kiyi_kusak.y + 0.5), 0.0, 3.0); c *= mix(vec3(1.0), vec3(0.52, 0.36, 0.28), (1.0 - smoothstep(0.16, 0.46, abs(hk - ks))) * (1.0 - uzk)); }
	c = mix(c, mix(dog(kiyi_yansima.rgb) * 1.1, dog(tepe_yansima.rgb), smoothstep(1.5, 7.0, hy)), uzk);
	c = mix(c, yan * vec3(0.40, 0.72, 0.76), mix(0.24, 0.10, uzk));                          // suyun mavisi yansımaya karışır: duvar rengi çamur gibi durmaz
	v *= yansima_guc * (1.0 - 0.94 * firtina) * (1.0 - 0.16 * min(streaks, 1.0) * (1.0 - uzk));
	c = mix(c, yan * 0.9, 0.34 * smoothstep(0.38, 0.90, kir));                // bakana dönük kırışık göğü yansıtır: duvarın içinde ince mavi çizgiler
	return vec4(mix(yan, c, v), v * (1.0 - uzk));
}

// Sur yüzü (hesaplı): 52 cm'lik taş sıraları, her taş kendi tonunda, derzler koyu, tuğla hatılı. yay: o noktada yansımanın dikine dağılımı, m
vec3 duvar_tas(float x, float h, float yay) {
	float sr = floor(h / 0.52), fy = h / 0.52 - sr, xs = x / 0.86 + fract(sr * 0.618) + 0.21 * mod(sr, 3.0), ix = floor(xs), fx = xs - ix, t = mix(hash2(vec2(ix + sr * 37.0, sr * 19.0 + ix * 0.5) + 5.0), hash2(vec2(ix + sign(fx - 0.5) + sr * 37.0, sr * 19.0 + (ix + sign(fx - 0.5)) * 0.5) + 5.0), 0.5 * smoothstep(0.22, 0.50, abs(fx - 0.5))), net = 1.0 - smoothstep(0.20, 1.10, yay);
	vec3 c = mix(vec3(0.86, 0.90, 0.98), vec3(1.05, 1.0, 0.90), fract(t * 7.3)) * mix(1.0, mix(0.70, 1.24, t), 0.35 + 0.65 * net);
	c *= 1.0 - 0.24 * net * max(1.0 - smoothstep(0.03, 0.11, min(fy, 1.0 - fy)), 1.0 - smoothstep(0.02, 0.08, min(fx, 1.0 - fx)));
	if (kiyi_kusak.y > 0.0) { float ks = kiyi_kusak.x + 0.22 + kiyi_kusak.y * clamp(floor((h - kiyi_kusak.x - 0.22) / kiyi_kusak.y + 0.5), 0.0, 1.0); c = mix(c, vec3(0.66, 0.44, 0.17), (1.0 - smoothstep(0.17, 0.30, abs(h - ks))) * mix(0.75, 0.92, net)); }
	return c * mix(vec3(0.34, 0.42, 0.26), vec3(1.0), smoothstep(0.05, 0.75, h));      // su kenarında yosunlu ıslak taş
}

// Surun topuğuna yatay uzaklık (m); kulelerin ekseni perde topuğunun 0,4 m gerisinde
float topuk_uz(vec2 p) {
	float kx = abs(mod(p.x - sur_ayak.x + 0.5 * sur_ayak.y, sur_ayak.y) - 0.5 * sur_ayak.y); vec2 k = vec2(kx, abs(p.y - sur_ayak.w - 0.4)) - sur_ayak.z;
	float d = min(sur_ayak.w - p.y, length(max(k, 0.0)) + min(max(k.x, k.y), 0.0));
	if (sur_iskele.y > 0.0) { vec2 i = vec2(abs(p.x - sur_iskele.x) - sur_iskele.y, sur_iskele.z - p.y); d = min(d, length(max(i, 0.0)) + min(max(i.x, i.y), 0.0)); }
	return d;
}

// Noktanın ekrandaki yeri (xy) ve ekranda olup olmadığı (z). Ekran dokusu yalnız fragment()'ta okunabilir: örnekler dizide taşınır
vec3 ekran_yeri(vec3 h, mat4 gorus, mat4 izd) {
	vec4 c = izd * (gorus * vec4(h, 1.0)); vec2 u = c.xy / max(c.w, 1e-3) * 0.5 + 0.5;
	float ic = step(1e-3, c.w) * smoothstep(0.0, 0.03, 1.0 - u.y) * smoothstep(-0.30, -0.02, u.x) * smoothstep(-0.30, -0.02, 1.0 - u.x) * step(0.0, u.y);      // ekranın yanından taşan ışın kenardaki taşı okur: suyun kenarında açık mavi benek kalıyordu
	return vec3(clamp(u, vec2(0.001), vec2(0.999)), ic);
}

// Surun yansıması: düz duvarın ayna görüntüsü, dalga eğiminin yedi örneğiyle dikine dağılır (doku okuması yok).
// dy yansıyan ışının yatay yönü, mu eğimi, eg çözülen dalga eğimi, s çözülemeyen eğimin yayılımı. Dönen: renk ve örtme; ay: duvar dibine uzaklık (m)
vec4 duvar_yansi(vec3 yan, vec2 p, vec2 dy, float mu, float eg, float yana, float s, float yz, mat4 gorus, mat4 izd, inout vec3 au[9], inout vec2 aw[9], out float ay, out float ic) {
	vec2 d = kiyi_duvar.zw - kiyi_duvar.xy; float L = length(d); vec2 n = d / max(L, 1e-3), r = kiyi_duvar.xy - p; float kes = dy.x * n.y - dy.y * n.x;
	ay = abs(r.x * n.y - r.y * n.x); float u = (r.x * n.y - r.y * n.x) / (abs(kes) < 1e-4 ? 1e-4 : kes), x = dot(p + dy * u - kiyi_duvar.xy, n) + yana * u;
	ic = step(0.0, u) * smoothstep(-0.5, 0.5, x) * smoothstep(-0.5, 0.5, L - x) * (1.0 - smoothstep(140.0, 220.0, u)); if (ic <= 0.0) { return vec4(yan, 0.0); }
	float ust = kiyi_boy; if (kiyi_mazgal.x > 0.0) { float m = abs(fract(x / kiyi_mazgal.x) - 0.5) * 2.0; ust -= kiyi_mazgal.z * smoothstep(kiyi_mazgal.y - 0.12, kiyi_mazgal.y + 0.12, m); }
	if (ayna_ekran > 0.0) {      // kule kutusu: önce ön yüz, sonra bakana dönük yan yüz, yoksa perde
		vec2 yd = normalize(dy + vec2(-dy.y, dy.x) * yana); float dn_ = abs(yd.x * n.y - yd.y * n.x), ds_ = dot(yd, n), s0 = dot(p - kiyi_duvar.xy, n), ek = sur_ayak.x - dot(kiyi_duvar.xy, n);
		float up0 = ay / max(dn_, 1e-3), uo = (ay - sur_kule.y) / max(dn_, 1e-3), so = s0 + ds_ * uo - ek, sy = ds_ < 0.0 ? -1.0 : 1.0; vec2 yn2 = vec2(-yd.y, yd.x);
		float yl = min(s * 2.6, 3.2 / max(up0, 1.0));      // örneklerin yana açılımı (açı): kule–perde sınırı her örnekte ayrı aranır, yoksa yansımanın kenarı bıçakla kesilmiş yama gibi biter
		for (int i = 0; i < 9; i++) {
			float g = (float(i) - 4.0) * 0.50, sl = eg + s * g, mi = abs(mu + 2.0 * sl), ya_ = fract(float(i) * 0.618 + 0.2) - 0.5, up = up0; bool kl = false;
			if (uo > 0.0) {
				float si = so + ya_ * yl * uo / max(dn_, 0.35), kk = si - sur_ayak.y * floor(si / sur_ayak.y + 0.5);
				if (abs(kk) < sur_kule.x) { up = uo; kl = true; }
				else { float ys = mod(-sy * kk - sur_kule.x, sur_ayak.y), us = uo + ys / max(abs(ds_), 1e-4); if (us < up) { up = us; kl = true; } }
			}
			float ust = kl ? sur_kule.z : kiyi_boy + 0.7, yh = 0.35 + 0.02 * up * s, h = up * mi;
			aw[i] = vec2(exp(-0.5 * g * g) * max(mu + sl, 0.12 * mu), 1.0 - smoothstep(ust - yh, ust + yh + 8.0, h));      // duvarın hemen üstündeki gökte de gövde yeşili sızmaz
			au[i] = ekran_yeri(vec3(p.x, yz, p.y) + vec3(yd.x, mi, yd.y) * (h < sur_kule.z + 0.5 ? up : 400.0) + vec3(yn2.x, 0.0, yn2.y) * (ya_ * yl * up + yana * min(up * 0.80, 10.0)), gorus, izd);
		}
		return vec4(0.0);
	}
	float gun_alan = smoothstep(-0.35, 0.65, -dot(dy, gunes_yon)), h0 = u * max(mu + 2.0 * eg, 0.0);
	vec3 c0 = dog(kiyi_yansima.rgb) * vec3(0.90, 0.78, 0.56) * (0.75 + 1.15 * gun_alan), tp = vec3(0.0); float w = 0.0, v = 0.0, yh = 0.05 + 0.02 * u * s, dy_ = 1.24 * u * s;
	for (int i = -3; i <= 3; i++) {
		float g = float(i) * 0.62, sl = eg + s * g, h = u * abs(mu + 2.0 * sl), wi = exp(-0.5 * g * g) * max(mu + sl, 0.12 * mu), ic1 = 1.0 - smoothstep(ust - yh, ust + yh, h);
		tp += c0 * duvar_tas(x, h, dy_) * wi * ic1; v += wi * ic1; w += wi;
	}
	v /= max(w, 1e-5); tp /= max(w, 1e-5);
	// uca doğru dalga yüzleri duvarı yatay dillere böler; aralarında suyun koyusu görünür, açık mavi gök değil
	float uc = smoothstep(0.55, 1.0, h0 / ust), dl_ = 0.5 + 0.50 * kirisik(p, dy, 0.34, 1.9) + 0.58 * kirisik(p + 7.0, dy, 0.13, 0.9) + 0.6 * eg, kr = mix(1.0, smoothstep(uc * 0.50 - 0.16, uc * 0.50 + 0.16, dl_), smoothstep(0.0, 0.3, uc));
	tp = mix(yan * vec3(0.36, 0.47, 0.46) * v, tp, kr * mix(1.0, 0.55, uc) * (1.0 - 0.10 * min(streaks, 1.0)));
	v *= 1.0 - 0.45 * uc; tp *= 1.0 - 0.45 * uc;
	yan = mix(yan, dot(yan, vec3(0.30, 0.55, 0.15)) * vec3(0.52, 0.98, 1.22), 0.55 * smoothstep(0.55, 1.0, h0 / ust) * (1.0 - smoothstep(1.4, 2.6, h0 / ust)));      // yansımanın bittiği yerde gök birden doygun maviye sıçramaz
	return vec4(tp + yan * (1.0 - v), v * ic);
}

// Listedeki ayak, tekne ve tablanın yansıması: ışın–silindir, ışın–elips, ışın–kutu kesişimi (doku okuması yok, kırıntılanmaz).
// p yüzey noktası, dy yansıyan ışının yatay yönü, tn eğimi (yükselme / yatay), sd yana sapması, ps pikselin metre boyu. Dönen: x örtme, y vurduğu yükseklik ya da derinlik (m), z su çizgisine yakınlık, w yelken payı. ayk: ayakların payı (uzakta 0: döngü atlanır)
vec4 liste_yansi(vec2 p, vec2 dy, float tn, float sd, float ps, bool alttan, float ayk, out float gol) {      // gol: teknenin suya düşen yumuşak gölgesi (motorun gölge haritası oraya yetişmeyince)
	gol = 0.0;
	float o = 0.0, yk = 0.0, tem = 0.0, ylk = 0.0, uz_ = 1e3; vec2 dn = vec2(-dy.y, dy.x);
	for (int i = 0; i < (ayk > 0.0 ? min(engel_say, 24) : 0); i++) {
		float R = engel[i].z, H = alttan ? 3.2 : engel[i].w; if (H <= 0.0) { continue; }
		vec2 r = engel[i].xy - p; float b = dot(r, dy); tem = max(tem, exp(-max(length(r) - R, 0.0) / (alttan ? 0.030 : 0.055 + 0.9 * max(ps - 0.03, 0.0))) * ayk);
		if (b < 0.0) { continue; }
		float h = max(b - R, 0.0) * tn, e = abs(dot(r, dn) + (alttan ? sd * b * 0.9 * smoothstep(0.12, 1.40, h) + R * (1.5 * (vnoise(p * 3.1 + float(i)) - 0.5) + 1.1 * (vnoise(p * 8.7 + 5.0) - 0.5)) * smoothstep(0.10, 1.3, h) : sd * b)), ym = alttan ? 0.35 * ps + 0.001 + 0.080 * h : ps + 0.008 + 0.05 * h;
		float v = (1.0 - smoothstep(R - ym, R + ym, e)) * (1.0 - smoothstep(H * 0.70, H * 1.10, h)) * (alttan ? mix(1.0, 0.34, smoothstep(3.0, 11.0, length(r) + ps * 60.0)) * 0.92 * exp(-h * 0.38) * mix(1.0, 0.58 + 0.54 * smoothstep(0.28, 0.68, vnoise(p * 7.0 + sd * 3.0) * 0.6 + vnoise(p * 17.0 + 3.0) * 0.4), smoothstep(0.25, 1.70, h)) : 1.0) * ayk;
		if (v > o) { o = v; yk = alttan ? h : 0.10 + 0.25 * h; ylk = -1.0; uz_ = b; }      // -1: ayak
	}
	for (int i = 0; i < min(cisim_say, 8); i++) {
		vec4 c = cisim[i], k = cisim_boy[i]; if (alttan) { k.xy *= vec2(1.04, 1.045); } vec2 cs = vec2(cos(c.z), sin(c.z)), r = c.xy - p; float dk = length(r), yel = c.w <= 0.05 && k.z > 1.5 ? k.z : 0.0; if (yel > 0.0) { k.z = 0.62; } if (dk > mix(40.0, 130.0, step(0.05, ps)) || (alttan && c.w > 0.05)) { continue; }
		vec2 a = vec2(r.x * cs.x - r.y * cs.y, r.x * cs.y + r.y * cs.x) / k.xy, b = vec2(dy.x * cs.x - dy.y * cs.y, dy.x * cs.y + dy.y * cs.x) / k.xy;
		float v = 0.0, h = 0.0; bool on = false;
		if (c.w <= 0.05) {      // yüzen gövde: elips
			float bb = max(dot(b, b), 1e-5), tc = dot(a, b) / bb, bir = 1.0 / (k.x * k.y * sqrt(bb));      // bir: yana bir metre kayınca birim uzaklık ne kadar değişir
			float yn = (a.x * b.y - a.y * b.x) / sqrt(bb) + (alttan ? 4.6 : 1.0) * sd * max(tc, 0.0) * bir, m = abs(yn), te = tc - sqrt(max(1.0 - m * m, 0.0) / bb);
			if (!alttan) { vec2 rg = r - gunes_yon * (k.z * 2.6 + 0.25); gol = max(gol, 1.0 - smoothstep(0.72, 1.22, length(vec2(rg.x * cs.x - rg.y * cs.y, rg.x * cs.y + rg.y * cs.x) / (k.xy + vec2(0.12, 0.0))))); }
			if (alttan) { float mr0 = abs(a.x) + a.y * a.y; tem = max(tem, 0.56 * exp(-kare((mr0 - 1.05) * k.x / 0.100)) * smoothstep(1.10, 0.86, abs(a.y))); }
			if (!alttan) { tem = max(tem, abs(a.y) < 1.03 ? smoothstep(1.03, 0.82, abs(a.y)) * exp(-abs(abs(a.x) + a.y * a.y - 1.0) * k.x / (alttan ? 0.020 : 0.045 + 2.6 * max(ps - 0.03, 0.0))) : 0.0); }      // su kesiti mercek biçimli: |x| = 1 - y²
			on = te < uz_ && uz_ < 1e2; h = max(te, 0.0) * tn; float u = clamp(abs(a.y - b.y * te), 0.0, 1.0), H = alttan ? k.w : k.z + 0.30 * u * u, ym = (ps + 0.01 + (alttan ? 0.016 + 0.42 * h : 0.05 * h)) * bir;
			if (yel > 0.0 && abs(b.x) > 1e-4 && !alttan) {      // yelken: teknenin boyunca duran, yukarı doğru daralan üçgen
				float ty = a.x / b.x, hs = ty * tn, uy_ = (a.y - b.y * ty) + sd * ty / k.y, en = 0.80 * (1.0 - hs / yel), yy = (ps * 2.2 + 0.05 + 0.11 * hs) / k.y;
				float vs = ty > 0.0 && hs > 0.0 ? smoothstep(-yy, yy, en - abs(uy_ - 0.10)) * smoothstep(0.35, 0.80, hs) * mix(0.95, 0.20, smoothstep(0.0, 1.0, hs / yel)) : 0.0; if (vs > o) { o = vs; yk = hs; ylk = 1.0; }
			}
			v = tc > 0.0 ? (1.0 - smoothstep(1.0 - ym, 1.0 + ym, m)) * (1.0 - smoothstep(H * (alttan ? 0.02 : 0.78), H * 1.12, h) * (alttan ? 0.88 : 1.0)) : 0.0;
			if (alttan) { float on_ = smoothstep(-0.30, 0.20, dot(a, b) / max(length(a) * length(b), 1e-4)), mr_ = abs(a.x) + a.y * a.y, ic_ = 0.88 * (1.0 - smoothstep(0.98, mix(1.02, 1.22, on_), mr_)); v *= mix(1.0 - smoothstep(0.98, 1.03, mr_), 1.0, on_); if (ic_ > v) { v = ic_; h = 0.02; } v *= mix(1.0, 0.58, smoothstep(0.03, 0.40, h)); }      // gövdenin hemen çevresi hep kapalı: su çizgisiyle ters görüntü arasında yarık kalmaz
		} else {                 // havada duran tabla: kutu
			vec2 bi = 1.0 / mix(b, vec2(1e-4), lessThan(abs(b), vec2(1e-4))), t1 = (a - 1.0) * bi, t2 = (a + 1.0) * bi, tl = min(t1, t2), tu = max(t1, t2);
			float gi = max(max(tl.x, tl.y), 0.0), ck = min(tu.x, tu.y), ym = ps + 0.03 + 0.05 * c.w + gi * 0.022;
			v = smoothstep(0.0, 0.25, ck - gi) * smoothstep(-ym, ym, ck * tn - c.w) * smoothstep(-ym, ym, k.z - gi * tn); h = 0.30;      // tablanın altı: ayaklardan bir ton açık, ayaklar içinde koyu şerit okunur
			v *= 0.86; if (o > 0.25) { v = max(v - o, 0.0) + o * 0.0; if (v < 0.30) { v = 0.0; } }
		}
		if (v > o || (on && v > 0.5)) { o = v; yk = h; ylk = 0.0; }      // tekne kazığın önündeyse kazığın yansımasını örter
	}
	return vec4(o, yk, tem, ylk);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave = waves(w.xz, TIME);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float near = smoothstep(calm_inner, calm_outer, length(w.xz - cam.xz));
	VERTEX.y += wave * wave_height * mix(0.12, 1.0, near);
	world_pos = w;
	vec2 lc = cam.xz - flow * TIME, ls = TIME * vec2(0.0011, 0.0004);
	v_lk0 = textureLod(leke_doku, cevir(lc, vec2(0.906, 0.423)) / 620.0 + ls, 0.0);
	v_lkx = textureLod(leke_doku, cevir(lc + vec2(10.0, 0.0), vec2(0.906, 0.423)) / 620.0 + ls, 0.0) - v_lk0;
	v_lkz = textureLod(leke_doku, cevir(lc + vec2(0.0, 10.0), vec2(0.906, 0.423)) / 620.0 + ls, 0.0) - v_lk0;
}

void fragment() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 yer = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 V = normalize(cam - yer);
	float uzak = length(yer.xz - cam.xz);
	// Yansıma yoklaması ucuz yumuşasın: 2×2 pikselin her biri biraz başka yeri yoklar, sonuç türevle dörtlü içinde ortalanır (ek okuma yok)
	vec2 dq = floor(mod(FRAGCOORD.xy, 2.0)); vec2 ds4 = (1.0 - 2.0 * dq) * 0.5 * sign(vec2(dFdx(dq.x), dFdy(dq.y)));
	float jit = dq.x * 0.5 + dq.y * 0.25 - 0.375, jit2 = dq.y * 0.5 + dq.x * 0.25 - 0.375;
	vec2 q = world_pos.xz - flow * TIME;
	float t = TIME;

	// piksel ayak izi (m): dar yönü keskin tut, geniş yönü 4 kat eşyönsüz süzgeç toplar
	float a1 = length(dFdx(world_pos.xz));
	float a2 = length(dFdy(world_pos.xz));
	float ayak = max(min(a1, a2), max(a1, a2) * 0.25);

	// ---- rüzgâr lekeleri: geniş alanlarda dalgacık artar / azalır, aralarda düz su çizgileri
	// alçak gözde yakın su: leke dokusu yerine köşede okunan düzlem yaklaşığı (birkaç metrede aynı); kazanılan okuma tekne ve kazık yansımasına gider
	bool alcak = cam.y - yer.y < 4.0 && cam.y > yer.y;
	bool yakin_su = alcak && ayak < 0.045;
	vec2 lu = cevir(q, vec2(0.906, 0.423)) / 620.0 + t * vec2(0.0011, 0.0004), lux = dFdx(lu), luy = dFdy(lu), ld = (world_pos.xz - cam.xz) * 0.1;
	vec4 lk = yakin_su ? clamp(v_lk0 + v_lkx * ld.x + v_lkz * ld.y, vec4(0.0), vec4(1.0)) : textureGrad(leke_doku, lu, lux, luy);
	float ruzgar = mix(1.0, mix(0.26, 1.20, smoothstep(0.22, 0.80, lk.r)), leke_guc * (1.0 - 0.6 * firtina));
	float alan = 0.0; if (alan_guc > 0.0) { vec2 qa = cevir(q, vec2(0.906, 0.423)); alan = (smoothstep(0.30, 0.72, vnoise(qa / vec2(74.0, 31.0) + 5.0) * 0.68 + vnoise(qa / vec2(27.0, 10.0) + (qa.x * 0.004)) * 0.32) - 0.5) * alan_guc * (1.0 - firtina); ruzgar *= 1.0 + 0.9 * alan; }      // geniş rüzgâr alanı: pürüzlülük ve ton birlikte değişir
	ruzgar *= 1.0 - 0.55 * lk.g * leke_guc * (1.0 - firtina);

	// ---- dokudan üç ölçek dalga (aynı tayfın ardışık parçaları); her biri başka yöne, kendi dalga hızıyla kayar
	float T1 = 37.0 * dalga_olcek, T2 = 11.3 * dalga_olcek, T3 = 3.1 * mix(1.0, dalga_olcek, 0.5);
	const vec2 d1 = vec2(0.940, 0.342), d2 = vec2(0.809, -0.588), d3 = vec2(0.454, 0.891);
	vec4 w1 = texture(dalga_doku, (cevir(q, d1) - vec2(3.4 * sqrt(dalga_olcek), 0.3) * t) / T1);
	vec2 q0 = q; if (streaks > 0.0 && length(flow) > 0.01) { vec2 ay = normalize(flow); q -= ay * dot(q, ay) * 0.74 * min(streaks, 1.0); }
	vec4 w2 = texture(dalga_doku, (cevir(q, d2) - vec2(1.75 * sqrt(dalga_olcek), -0.2) * t) / T2 + 0.37);
	// en ince ölçek uzakta zaten çözülmez: orada okunmaz, yerine ikinci yansıma yoklaması yapılır (okuma sayısı sabit kalır)
	vec2 u3 = (cevir(q, d3) - vec2(0.95, 0.12) * t) / T3 + 0.71, u3x = dFdx(u3), u3y = dFdy(u3);
	float tepeden = smoothstep(0.16, 0.32, V.y);      // yüksekten bakış: ince ölçek görünür, kıyı yansıması gerekmez
	float uzak_su = alcak ? smoothstep(0.020, 0.045, ayak) : smoothstep(0.05, 0.11, ayak) * (1.0 - tepeden * smoothstep(24.0, 40.0, cam.y - yer.y));
	q = q0;
	vec4 w3 = vec4(0.5, 0.5, 0.5, w2.a);
	if (uzak_su < 1.0) { w3 = mix(textureGrad(dalga_doku, u3, u3x, u3y), w3, uzak_su); }
	float g = dalgacik * ruzgar;
	float A1 = 0.052 * mix(dalgacik, g, 0.35) * (1.0 + 0.9 * firtina);
	float A2 = 0.062 * g * (1.0 + 0.35 * firtina);
	float A3 = 0.070 * g * (0.45 + 2.2 * ripple * step(0.001, ripple) + 0.55 * step(ripple, 0.001));
	vec2 e1 = geri((w1.rg * 2.0 - 1.0) / 0.22, d1), e2 = geri((w2.rg * 2.0 - 1.0) / 0.22, d2), e3 = geri((w3.rg * 2.0 - 1.0) / 0.22, d3);
	// geniş dalga: köşe dalgasının eğimi; uzakta düz çizgilere dönmesin diye bükülür ve sönümlenir
	vec3 cd = vec3(world_pos.xz - cam.xz, 0.0);
	float yakin_k = mix(0.12, 1.0, smoothstep(calm_inner, calm_outer, length(cd.xy)));
	vec2 genis = waves_egim(world_pos.xz + e1 * 5.0 + (lk.rb - 0.5) * 30.0, t) * wave_height * yakin_k * (1.0 - smoothstep(60.0, 420.0, uzak)) * (1.0 - 0.62 * smoothstep(20.0, 45.0, cam.y - yer.y) * smoothstep(60.0, 170.0, uzak));
	vec4 fs = vec4(0.0); float fs_iz = 0.0, fs_gl = 0.0, fs_g3 = 0.0;      // fırtına sıraları: eğim, yükseklik, köpük
	if (firtina > 0.0 && FRONT_FACING) {
		vec2 fp = world_pos.xz - flow * t; fp += (vec2(vnoise(fp * 0.041 + 2.0), vnoise(fp * 0.041 + 40.0)) - 0.5) * 10.0;      // sırtlar koşut şerit değil: yönleri ±20° oynar
		fp += (vec2(vnoise(fp * 0.16), vnoise(fp * 0.16 + 19.0)) - 0.5) * 3.2 + (vec2(vnoise(fp * 0.61 + 5.0), vnoise(fp * 0.61 + 31.0)) - 0.5) * 0.65;      // sırt çizgisi yumuşak bükülür (doku eğimiyle bükülünce kendi üstüne katlanıp tırtıklanıyordu)
		vec4 f1 = sira(fp, vec2(0.423, 0.906), 29.0, 3.3, 4.8, 3.1, t, ayak, fs_iz, fs_gl), f2 = sira(fp, vec2(0.259, 0.966), 14.0, 1.45, 3.3, 11.7, t, ayak, fs_iz, fs_gl), f3 = sira(fp, vec2(0.574, 0.819), 7.0, 0.56, 2.4, 23.9, t, ayak, fs_iz, fs_g3);
		f2.w *= 1.0 - 0.75 * smoothstep(120.0, 260.0, uzak); f3.w *= 1.0 - smoothstep(55.0, 130.0, uzak); float uf_ = mix(1.0, smoothstep(0.36, 0.66, vnoise(fp / vec2(17.0, 9.0) + 3.0) * 0.65 + vnoise(fp / vec2(6.0, 4.0)) * 0.35), smoothstep(45.0, 110.0, uzak)) * (1.0 - 0.35 * smoothstep(90.0, 240.0, uzak));
		f2.w *= 1.0 - smoothstep(0.05, 0.45, f1.w); f3.w *= mix(0.10, 0.50, smoothstep(22.0, 48.0, uzak)) * (1.0 - smoothstep(0.03, 0.30, max(f1.w, f2.w))); fs = vec4(f1.xy + f2.xy + f3.xy, f1.z * 0.55 + f2.z * 0.32 + f3.z * 0.20, max(f1.w, max(f2.w, f3.w)) * uf_) * firtina; fs_iz *= firtina;
		genis += fs.xy;
	}
	vec2 egim = genis + e1 * A1 + e2 * A2 + e3 * A3;
	float S2 = 0.0009 + 0.5 * (A1 * A1 * cozulmeyen(ayak, T1) + A2 * A2 * cozulmeyen(ayak, T2) + A3 * A3 * max(cozulmeyen(ayak, T3), uzak_su));
	float S = sqrt(S2);
	float tepe1 = (w1.b - 0.5) * 7.0, tepe2 = (w2.b - 0.5) * 7.0;      // yükseklikler, birim sapma

	vec3 N = normalize(vec3(-egim.x, 1.0, -egim.y));

	if (!FRONT_FACING) {
		// ---- alttan bakış (dalış): Snell penceresi; dışında yüzey derini yansıtır
		vec3 Va = -V;                                                   // gözden yüzeye
		// yüzey iki boy yuvarlak hücreye (mercek) bölünür: her hücre göğü ayrı kırar, aralarında ince parlak ağ kalır (hesaplı, okuma yok)
		vec2 eo = genis * (0.75 / yakin_k) + e1 * A1, m1, m2, kq = q + eo * 1.4 + vec2(vnoise(q * 0.7), vnoise(q * 0.7 + 7.0)) * 0.8;
		float a_s = 1.0 - smoothstep(0.05, 0.22, ayak), b_1 = hucre(kq * 0.95, t * 0.55, m1), b_2 = hucre(kq * 2.3 + 4.0, t * 0.8, m2);
		vec2 ea = eo + e2 * A2 * 0.34 + e3 * A3 * 0.10 * a_s + (m1 * 0.17 + m2 * 0.12) * a_s;      // iri kıvrım öne, ince kırışık geriye: buruşuk folyo değil, yumuşak ayna
		vec3 Na = normalize(vec3(-ea.x, 1.0, -ea.y)); vec2 ew = eo * 1.30 + e2 * A2 * 0.22 + (m1 * 0.030 + m2 * 0.020) * a_s; float cw = clamp(dot(Va, normalize(vec3(-ew.x, 1.0, -ew.y))), 0.0, 1.0), sw = 1.33 * sqrt(1.0 - cw * cw);      // pencerenin kenarı yalnız iri kıvrımla kırılır: yuvarlak çember okunur
		float c1 = clamp(dot(Va, Na), 0.0, 1.0);
		float s2 = 1.33 * sqrt(1.0 - c1 * c1);
		float pencere = 1.0 - smoothstep(0.93, 1.02, sw);
		vec3 dis = refract(Va, -Na, 1.33);
		vec3 al = dog(under_color.rgb);
		vec3 dar = al * (0.75 + 0.55 * clamp(0.5 + dot(ea, vec2(2.2, 1.4)), 0.0, 1.0));
		vec3 ic = mix(mix(gok(vec3(dis.x, max(dis.y, 0.05), dis.z), t), gok(vec3(dis.x * 0.2, 1.0, dis.z * 0.2), t) * 1.30, 0.86) * 0.95, al * 2.2, 0.26);
		// toplam yansıma: kazık, tekne ve dip yüzeyde ters görünür (yalnız siluet, tek derinlik okuması)
		vec2 eg = genis * (0.75 / yakin_k) + e1 * A1 + e2 * A2 * 0.25;
		vec3 Rd = normalize(vec3(Va.x - eg.x * 0.15, -max(Va.y, 0.02), Va.z - eg.y * 0.15));
		Rd = normalize(Rd + vec3(-Rd.z, 0.0, Rd.x) * jit2 * 0.02); float d0 = clamp(0.5 + 0.18 * tepe1 + 0.24 * tepe2, 0.0, 1.0), Dd = min((0.05 + 1.0 * d0 * d0) * exp2(jit * 0.7) / max(-Rd.y, 0.05), 9.0);
		vec4 kd = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(yer + Rd * Dd, 1.0)); vec2 ud = kd.xy / max(kd.w, 1e-3) * 0.5 + 0.5;
		vec4 pd = INV_PROJECTION_MATRIX * vec4(vec3(clamp(ud, vec2(0.004), vec2(0.996)), textureLod(derinlik, clamp(ud, vec2(0.004), vec2(0.996)), 0.0).r) * 2.0 - 1.0, 1.0);
		vec3 kn = (INV_VIEW_MATRIX * vec4(pd.xyz / pd.w, 1.0)).xyz; float un = length(kn - cam), uy = length(yer - cam);
		float gol = step(0.0, kd.w) * smoothstep(0.86, 1.0, un / max(uy, 0.01)) * (1.0 - smoothstep(1.5, 4.0, un - uy)) * smoothstep(-0.05, 0.02, yer.y - kn.y) * smoothstep(2.6, 0.3, yer.y - kn.y);
		gol *= smoothstep(0.24, 0.04, length(kn.xz - yer.xz) * -Rd.y / max(length(Rd.xz), 1e-3) - (yer.y - kn.y));       // ışın teknenin altından geçiyorsa yansıma yok
		float bag = length(kn.xz - yer.xz); gol *= 1.0 - smoothstep(0.12, 1.25, bag * (1.0 + 0.35 * tepe2)); float hlk = gol * exp(-kare((bag - 0.045 - 0.02 * tepe2) / 0.050));      // cismin yüzeyi deldiği yerde ince parlak su halkası
		float kap_ = 0.0, gk_p = 0.0; vec3 gk = vec3(gol, gol * smoothstep(0.3, 1.3, yer.y - kn.y), hlk);
		if (engel_say + cisim_say > 0) {
			vec2 hv = normalize(Va.xz + vec2(1e-5)); float yt = max(length(Va.xz), 0.05);
			vec2 es = genis * (0.45 / yakin_k) + e1 * A1 * 0.8 + e2 * A2 * 0.10 + (vec2(vnoise(q * 1.3 + t * 0.25), vnoise(q * 1.3 + 9.0 - t * 0.21)) - 0.5) * 0.16;      // ayak ve tekne aynı, yumuşak dalgayla bükülür
			float gl_; vec4 la = liste_yansi(yer.xz, hv, max(Va.y / yt + 0.8 * dot(es, hv), 0.12), 0.75 * dot(es, vec2(-hv.y, hv.x)) * Va.y, uy * 0.0010 + 0.012, true, 1.0, gl_);
			kap_ = la.w > -0.5 ? smoothstep(0.30, 0.46, abs(fract(la.y / 0.085 + 0.3 * tepe2) - 0.5)) : 0.0;      // karinanın ters görüntüsünde kaplama tahtaları seçilir
			gk = gk * listede_yok(kn); gk = max(gk, vec3(la.x, 0.0, la.z * la.z * step(-0.5, la.w)));
		}
 gk += clamp(dFdx(gk), -0.5, 0.5) * ds4.x; gk += clamp(dFdy(gk), -0.5, 0.5) * ds4.y; gk = clamp(gk * vec3(1.35, 1.0, 1.9), vec3(0.0), vec3(1.0)); gol = gk.x; gk_p = gk.x;
		dar = mix(dar, dot(dar, vec3(0.2, 0.5, 0.3)) * vec3(0.30, 0.92, 0.62) + al * vec3(0.10, 0.16, 0.09), 0.60 * gk.x); dar *= 1.0 - 0.34 * gk.x * kap_; dar *= mix(vec3(1.0), vec3(0.80, 0.90, 0.92) * (0.86 + 0.34 * vnoise(vec2(dot(q, vec2(0.99, 0.12)) * 9.0, dot(q, vec2(-0.12, 0.99)) * 0.8))), gk.x) + 0.25 * gk.y; dar += (al * 1.7 + vec3(0.05, 0.13, 0.13) * gok_isik) * gk.z * gk.z * (0.42 + 0.58 * smoothstep(0.32, 0.62, vnoise(yer.xz * 6.0 + t * 0.4)));
		float web = (pow(1.0 - clamp(b_1 * 1.9, 0.0, 1.0), 3.0) * 0.62 + pow(1.0 - clamp(b_2 * 1.9, 0.0, 1.0), 3.0) * 0.34) * a_s * (0.45 + 0.55 * smoothstep(-0.8, 1.2, tepe2));
		float dom = (b_1 - 0.32) * a_s;                                  // hücrenin içi yumuşak kabarık
		float bl_ = smoothstep(0.42, 0.72, vnoise(dis.xz * 2.4 + 3.0) * 0.62 + vnoise(dis.xz * 5.6 + ew * 2.0) * 0.38); ic = mix(vec3(dot(ic, vec3(0.30, 0.50, 0.20))) * vec3(0.22, 0.98, 1.34), vec3(dot(ic, vec3(0.30, 0.50, 0.20))) * vec3(0.34, 1.14, 1.42), bl_ * 0.75) * 1.10;      // su mavi-yeşili geçirir: penceredeki bulut mor-gri kalmaz
		ic = mix(ic, vec3(dot(ic, vec3(0.30, 0.50, 0.20))) * vec3(0.05, 0.92, 1.55), 0.85 * smoothstep(0.60, 0.96, sw));      // kenara doğru uzun yol: gri bulut değil mavi-yeşil
		ic = ic * (0.86 + 0.08 * clamp(tepe2, -1.0, 1.5) + 0.20 * dom) * mix(1.0, 0.72, smoothstep(0.55, 1.0, sw)) + (al * 1.4 + vec3(0.10, 0.19, 0.20) * gok_isik) * web * 0.30;
		dar = dar * (1.0 + 0.45 * dom) + al * 1.15 * web * (1.0 - gol) * smoothstep(1.9, 1.02, sw);
		dar += al * 1.5 * exp(-kare((sw - 1.03) / 0.034)) * smoothstep(-1.6, 0.6, tepe2 + (w3.b - 0.5) * 2.0) * (1.0 - gol);                                        // pencerenin dalgayla kırılan parlak çevresi
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		is_a = dar * (1.0 - pencere);
		is_l = is_a * 0.5 + ic * pencere * mix(vec3(1.0), vec3(0.10, 0.17, 0.13), smoothstep(0.20, 0.70, gk_p));      // teknenin dibindeki dalga göğü değil bordayı gösterir
		ALBEDO = cik(is_a);
		EMISSION = cik(is_l);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		ALPHA = 1.0;                                                     // arkası kırılmadan görünürdü (ikinci güneş)
		v_bak = pencere > 0.0 ? -normalize(dis + vec3(0.0, 1e-4, 0.0)) : vec3(0.0, -1.0, 0.0);
		v_su = vec4(gol, 0.0, -1.0, pencere * clamp(0.66 + 1.5 * web + 0.30 * clamp(tepe2, -1.0, 1.0), 0.25, 1.45));      // güneş dalganın hücrelerinde parçalanır
		v_kopuk = 0.0;
		v_sik = vec3(1.0, 1.0, 0.0);
	} else {
		// ---- derinlik: yüzeyin altındaki ilk katı
		// Çok örneklemeli kenar pikselinde derinlik öndeki cismin olur: su kendini saydam sayar, cismin çevresinde arkadaki göğün beyaz çizgisi kalırdı.
		// Dört komşudan en uzağı alınır (derinlik ters: uzak = 0).
		vec2 px_ = 1.0 / VIEWPORT_SIZE;
		float dz = texture(derinlik, SCREEN_UV).r;
		dz = min(min(min(dz, texture(derinlik, SCREEN_UV + vec2(px_.x, 0.0)).r), texture(derinlik, SCREEN_UV - vec2(px_.x, 0.0)).r), min(texture(derinlik, SCREEN_UV + vec2(0.0, px_.y)).r, texture(derinlik, SCREEN_UV - vec2(0.0, px_.y)).r));
		vec4 pv = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, dz) * 2.0 - 1.0, 1.0);
		vec3 dip = (INV_VIEW_MATRIX * vec4(pv.xyz / pv.w, 1.0)).xyz;
		float dikey = max(yer.y - dip.y, 0.0);
		float yatay = length(dip.xz - yer.xz);
		float yuk = smoothstep(20.0, 45.0, cam.y - yer.y), yakin = 1.0 - smoothstep(mix(150.0, 330.0, yuk), mix(320.0, 620.0, yuk), uzak);              // uzakta derinlik tamponu yetmez
		float od = mix(20.0, dikey, yakin);

		// ---- görünen yüzey: göze dönük yüzler öne çıkar (Bruneton'un ortalama eğimi)
		vec2 Vh = V.xz / max(length(V.xz), 1e-4);
		float mu = V.y / max(length(V.xz), 1e-4);
		float kay = S2 / (max(mu, 0.0) + 0.8 * S) + 0.35 * S;
		vec3 Ne = normalize(vec3(-egim.x + Vh.x * kay, 1.0, -egim.y + Vh.y * kay));
		float cv = clamp(dot(Ne, V), 0.03, 1.0);
		vec3 R = reflect(-V, Ne);
		R.y = max(R.y, 0.0) + 0.02;
		float F = 0.02 + 0.98 * pow(1.0 - cv, 5.0);
		// tek tek yüzcükler ortalamadan fazla sapmasın (beyaz çizik olmasın); çok yatık bakışta dalga birbirini örter, yansıma doymaz
		float cm = clamp((V.y + kay) / sqrt(1.0 + kay * kay), 0.03, 1.0), Fm = 0.02 + 0.98 * pow(1.0 - cm, 5.0);
		F = Fm + (F - Fm) * (F > Fm ? mix(mix(0.42, 0.26, smoothstep(0.14, 0.42, V.y)), 0.20, firtina) : mix(0.80, 0.62, firtina)) * (1.0 + 0.85 * smoothstep(28.0, 65.0, uzak) * (1.0 - smoothstep(170.0, 340.0, uzak)) * (1.0 - yuk) * (1.0 - firtina));
		F = max(F, Fm * mix(0.80, 0.45, smoothstep(0.06, 0.24, V.y)) * (1.0 - 0.7 * firtina));      // yatık bakışta tek bir dik yüz koyu yay gibi kesilmesin
		F = clamp(F * (0.35 + 1.3 * fresnel_strength), 0.0, 1.0);
		F *= mix(1.0, mix(0.46, mix(0.60, 0.86, ates), smoothstep(70.0, 340.0, uzak)), smoothstep(0.12, 0.60, F));

		// ---- yansıyan: gök + (derinlik tamponundan yoklanan) kıyı, duvar, gemi
		vec3 yan = gok(vec3(R.x, max(R.y + 0.035 * clamp(tepe1 * 0.6 + tepe2 * 0.6, -1.5, 1.5) * smoothstep(40.0, 160.0, uzak) * (1.0 - firtina), 0.004), R.z), t) * gok_isik * mix(1.0, mix(0.86, 1.14, lk.b), leke_guc * (1.0 - 0.75 * smoothstep(50.0, 150.0, uzak)));      // uzakta geniş yumuşak leke sis gibi okunur: kısılır
		vec2 ey = genis + e1 * A1 + e2 * A2 * 0.55 + e3 * A3 * 0.10;
		R = reflect(-V, normalize(vec3(-ey.x + Vh.x * kay, 1.0, -ey.y + Vh.y * kay))); R.y = max(R.y, 0.0) + 0.02;
		vec3 Rp = normalize(vec3(R.x, mix(V.y, R.y, mix(0.30, 0.05, smoothstep(40.0, 200.0, uzak))) + 0.006, R.z));
		// yoklama uzaklığı dalgayla oynar: tekne ve kazık yansıması su çizgisinden başlar, dalgada kırılır. Çok uzakta karşı kıyı yoklanır.
		float hy = clamp(0.5 + 0.22 * tepe2 + 0.16 * tepe1, 0.0, 1.0); hy = 0.10 + 1.15 * hy * hy;      // çoğu alçak: su çizgisinde kesintisiz, uzaklaştıkça kırık
		hy *= mix(1.0, 0.45, smoothstep(30.0, 90.0, uzak));                 // uzaktaki alçak tekne: yansıma kırıntılanmaz
		vec4 y4 = vec4(yan, 0.0); float yelk = 0.0, duvar = 0.0, dv_ay = 1e3, ayn_u = 0.0, dv_i = 0.0, halka = 0.0, golge_t = 0.0, golge_u = 0.0, tek_o = 0.0;
		Rp = normalize(Rp + vec3(-Rp.z, 0.0, Rp.x) * jit2 * 0.05); hy *= exp2(jit * 3.2);      // dörtlünün her pikseli başka uzaklığı yoklar (×0,43 … 2,3): alçak borda da kaçmaz
		if (alcak) {
			// yansımayı kıran kırışık: iki boy yumuşak hesaplı dalga (dokunun ince taneleri sınırda kum gibi serpilirdi)
			vec2 eb = (e1 * A1 + e2 * A2) * 0.9; float kir_a = clamp((kirisik(q + eb + vec2(t * 0.20, -t * 0.25), Vh, 0.62, 2.6) * 0.85 + kirisik(q + eb - vec2(t * 0.30, t * 0.24), Vh, 0.20, 1.05) * 1.10 * (1.0 - smoothstep(0.08, 0.24, ayak)) + kirisik(q + eb + vec2(-t * 0.4, t * 0.5), Vh, 0.075, 0.46) * 0.95 * (1.0 - smoothstep(0.03, 0.09, ayak)) - dot(e2 * A2 * 0.30 + e3 * A3 * 0.35, Vh) * 7.0) * min(dalgacik, 1.0) * (1.0 + 0.85 * min(streaks, 1.0)), -1.0, 1.0);
			vec3 Ry = normalize(vec3(R.x, mix(V.y, R.y, 0.80) + 0.006, R.z));
			y4 = yokla_arka(derinlik, yan, yer, Ry, V.y / max(length(V.xz), 1e-3), kir_a, cam, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
			if (length(kiyi_duvar.zw - kiyi_duvar.xy) > 0.5) {      // sur bilinen bir düzlem: ayna görüntüsü hesaplanır, dalga onu dikine dağıtır ve yatay kırar
				float eg = dot(genis * 0.30 + e1 * A1 * 0.26 + e2 * A2 * 0.26, Vh) + kir_a * 0.030 * mix(0.6, 1.0, ruzgar), yn_ = dot(e1 * A1 * 0.6 + e2 * A2 * 0.4, vec2(Vh.y, -Vh.x)) * 2.0 * V.y;
				vec2 nd_ = normalize(kiyi_duvar.zw - kiyi_duvar.xy); float kd2 = ayna_ekran * smoothstep(3.0, 21.0, abs((kiyi_duvar.x - yer.x) * nd_.y - (kiyi_duvar.y - yer.z) * nd_.x)); ayn_u = kd2;      // sur dibinde açık seçik, bize doğru dalga dalga kopuk
				if (kd2 > 0.0) { vec2 qk = q + eb * 1.6; eg *= 1.0 + 0.9 * kd2; eg += kd2 * (0.050 * kirisik(qk + vec2(t * 0.24, -t * 0.16), Vh, 0.95, 3.4) + 0.030 * kirisik(qk - vec2(t * 0.18, t * 0.30), Vh, 0.40, 1.5) * (1.0 - smoothstep(0.10, 0.30, ayak))); yn_ += kd2 * (0.15 * kirisik(qk + 23.0 + vec2(t * 0.20, t * 0.12), Vh, 0.62, 4.2) + 0.09 * kirisik(qk + 41.0 - vec2(t * 0.26, t * 0.15), Vh, 0.26, 2.0) * (1.0 - smoothstep(0.08, 0.24, ayak))); }      // kulenin dik kenarı cetvelle çekilmiş levha gibi inmez: yatay dalga dilimleri onu yana kırar
				vec3 au_[9]; vec2 aw_[9]; vec4 dy4 = duvar_yansi(yan, yer.xz, -Vh, mu, eg * mix(0.44, 0.74, min(streaks, 1.0)), yn_ * mix(0.36, 0.80, min(streaks, 1.0)), (0.002 + mix(0.021, 0.040, min(streaks, 1.0)) * S) * (1.0 + 1.9 * kd2), yer.y, VIEW_MATRIX, PROJECTION_MATRIX, au_, aw_, dv_ay, dv_i);
				float gkm_ = 0.0;
				if (ayna_ekran > 0.0 && dv_i > 0.0) {
					vec4 to_ = vec4(0.0); float tw_ = 0.0; vec3 yk_ = mix(yan, dot(yan, vec3(0.30, 0.55, 0.15)) * vec3(0.40, 0.58, 0.64), 0.85 * kd2);      // ekranın dışına düşen ışın tam parlak göğe dönüyor, önümüzde yırtık mavi lekeler bırakıyordu
					for (int i = 0; i < 9; i++) {
						vec3 e_ = dog(min(textureLod(ekran_doku, au_[i].xy, mix(0.4, 2.6, kd2)).rgb * kat, vec3(1.0))) / poz * mix(ayna_ton, ayna_ton * vec3(0.56, 0.84, 0.94), kd2);      // bize yaklaştıkça bulanık ve suyun yeşiline çalar
						float gk_ = kd2 * (1.0 - aw_[i].y); e_ = mix(e_, dot(e_, vec3(0.30, 0.55, 0.15)) * vec3(0.62, 0.88, 0.93), 0.86 * gk_); e_ *= mix(1.0, 0.44, gk_); e_ = max(e_, vec3(0.052, 0.041, 0.027) * kd2 / poz);      // diplerin arasındaki gök keskin camgöbeği yama, kapının koyusu lacivert delik okunuyordu
						to_ += vec4(mix(yk_, e_, au_[i].z), aw_[i].y * au_[i].z) * aw_[i].x; tw_ += aw_[i].x;
					}
					dy4 = to_ / max(tw_, 1e-5) * vec4(1.0, 1.0, 1.0, dv_i); gkm_ = kd2 * dv_i * clamp(1.0 - to_.w / max(tw_, 1e-5), 0.0, 1.0);
				}
				y4 = mix(y4, dy4, dv_i); float dg = mix(yansima_guc, 1.0, 0.45 * ayna_ekran) * (1.0 - 0.94 * firtina) * (1.0 - 0.52 * ayna_ekran * smoothstep(0.13, 0.46, V.y));      // dik bakışta su aynadan çok kendi rengini gösterir
			 y4 = mix(y4, vec4(mix(yan, mix(y4.rgb, yan * vec3(0.34, 0.70, 0.84), 0.08 * (1.0 - ayna_ekran)), dg), y4.a * dg), dv_i);
				y4.rgb = mix(y4.rgb, dot(y4.rgb, vec3(0.30, 0.55, 0.15)) * vec3(0.38, 0.55, 0.60), 0.85 * gkm_);      // surun üstünden yansıyan gök önümüzde yırtık açık mavi lekeler bırakıyordu: ham gök karışımından sonra kısılır
				float nk_ = kirisik(q + eb * 1.4 + 17.0, Vh, 0.80, 7.5), gp_ = smoothstep(0.10, 0.36, kirisik(q + eb * 1.6 + 53.0 + vec2(t * 0.15, -t * 0.10), Vh, 0.26, 3.2)) * smoothstep(9.0, 22.0, dv_ay);
				float on_ = 0.84 * kd2 * dv_i * smoothstep(10.0, 25.0, dv_ay + 20.0 * nk_); y4 = mix(y4, vec4(dot(yan, vec3(0.30, 0.55, 0.15)) * vec3(0.27, 0.40, 0.43) + gok_ufuk * 0.16 * gp_, y4.a * 0.55), on_);      // surun yansıması bize doğru eriyerek biter, önümüzde kopuk bej ve mavi yamalar kalmaz
			}
			duvar = y4.a; y4.a = 0.0;
			if ((yakin_su || uzak_su > 0.99) && firtina < 0.5 && (streaks <= 0.0 || cisim_say == 0)) { y4 = yokla(derinlik, y4, yer, Rp, min(0.32 * hy / max(Rp.y, 0.02), 12.0), 0.0, cam, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, halka); }
		} else {
			float Dy = min(hy / max(Rp.y, 0.02), 18.0 + uzak * 0.8);
			float kir = clamp(tepe1 * 0.55 + tepe2 * 0.75, -1.5, 1.5);
			vec3 Rk = normalize(vec3(-V.x, V.y * (0.58 + 0.03 * kir + 0.03 * jit) + 0.004, -V.z));      // karşı kıyı: iri dalgayla oynar, tek tek yüzcüklerle titremez
			bool uk = uzak > 75.0 && cam.y - yer.y < 36.0;                  // çok yüksekten bakışta karşı kıyı yansımaz (ışın üstünden geçer)
			y4 = yokla(derinlik, y4, yer, uk ? Rk : Rp, uk ? 900.0 : Dy, kir, cam, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, halka);
			if (uk) { y4 = mix(y4, vec4(yan, 0.0), smoothstep(20.0, 36.0, cam.y - yer.y)); }
			if (ayna_ekran > 0.0 && !uk) { y4 = mix(y4, vec4(yan, 0.0), 0.92 * smoothstep(0.09, 0.18, V.y) * smoothstep(14.0, 26.0, uzak)); }      // surun üstünden bakınca teknelerin ekrandan okunan yansıması ikişer piksellik kahverengi çizgilere kırılıyordu: listedeki düzgün yansıma yeter
			if (uzak_su > 0.99) { y4 = yokla(derinlik, y4, yer, Rp, uk ? Dy : 2.6 * Dy, 0.0, cam, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, halka); }
		}
		y4 -= vec4(yan, 0.0); y4 += dFdx(y4) * ds4.x; y4 += dFdy(y4) * ds4.y; y4 += vec4(yan, 0.0); halka += dFdx(halka) * ds4.x; halka += dFdy(halka) * ds4.y;
		if (engel_say + cisim_say > 0 && uzak < 320.0) {      // listedeki ayak ve tekneler: kesintisiz, dalgayla bükülen yansıma
			vec2 ek = genis * 0.8 + e1 * A1 * 0.70 + e2 * A2 * 0.50 + e3 * A3 * 0.28;
			float tn = max(mu + kay * 0.45 - 1.5 * dot(ek, Vh), 0.40 * mu + 0.02), yv = 1.0 - smoothstep(240.0, 320.0, uzak), ayk = 1.0 - smoothstep(mix(60.0, 220.0, yuk), mix(90.0, 260.0, yuk), uzak);
			float gl_; vec4 ly = liste_yansi(yer.xz, -Vh, tn, 2.0 * V.y * dot(ek, vec2(Vh.y, -Vh.x)) + 0.35 * dot(ek, vec2(Vh.y, -Vh.x)), length(yer - cam) * 0.0010, false, ayk, gl_); golge_u = gl_ * yv * smoothstep(40.0, 85.0, uzak);
			float lv = ly.x * yv * (1.0 - 0.62 * firtina); vec3 lc = dog(kiyi_yansima.rgb) * vec3(0.70, 0.485, 0.15) * mix(0.30, 1.15, smoothstep(0.02, 0.9, ly.y)); lc = mix(lc, mix(dog(kiyi_yansima.rgb) * vec3(1.45, 1.36, 1.20), yan * vec3(0.95, 1.0, 1.0), 0.34), max(ly.w, 0.0)); lc *= mix(vec3(1.0), vec3(0.42, 0.74, 0.80), step(-0.5, ly.w) * (1.0 - smoothstep(0.28, 0.46, ly.y)));      // tablanın altı ve su çizgisi: suyun koyu petrolü, boz leke değil
				lv *= 1.0 - 0.36 * step(-0.5, ly.w) * smoothstep(0.32, 0.70, ly.y) * smoothstep(0.42, 0.68, vnoise(vec2(dot(q, vec2(Vh.y, -Vh.x)) * 1.6, dot(q, Vh) * 4.5 + tepe2 * 1.2)) * 0.6 + vnoise(vec2(dot(q, vec2(Vh.y, -Vh.x)) * 4.3, dot(q, Vh) * 9.0 + tepe2 * 1.2)) * 0.4);      // yukarısı dalgayla yatay dilimlere ayrılır
			y4 = mix(y4, vec4(lc, 1.0), lv * 0.92); yelk = max(ly.w, 0.0) * lv; tek_o = smoothstep(0.05, 0.50, ly.x) * yv * step(-0.5, ly.w); halka = max(halka * (1.0 - tek_o), ly.z * yv * 0.85 * (1.0 - 0.8 * yuk)); golge_t = ly.z * yv;
		}
		golge_t = pow(clamp(golge_t, 0.0, 1.0), 0.16) * smoothstep(0.0, 0.02, golge_t); yan = max(y4.rgb, vec3(0.0)) * (1.0 - (alcak ? 0.62 : 0.45) * golge_t) * (1.0 - 0.50 * golge_u); y4.a = clamp(y4.a * mix(1.35, 2.2, smoothstep(0.15, 0.45, V.y)), 0.0, 1.0);
		// rüzgârlı bant göğün daha yukarısını yansıtır: uzakta yatay, alçak karşıtlıklı koyu-açık kuşaklar
		yan *= mix(1.0, mix(1.03, 0.92, smoothstep(0.26, 0.72, lk.r + (lk.a - 0.5) * 0.25 + (w1.b - 0.5) * 0.55 + (w2.b - 0.5) * 0.35)), leke_guc * smoothstep(18.0, 90.0, uzak) * (1.0 - smoothstep(0.20, 0.36, V.y)) * (1.0 - 0.75 * smoothstep(20.0, 45.0, cam.y - yer.y)) * (1.0 - firtina));

		// rüzgâr boyunca uzanan ince, düz su bantları (yağlı çizgiler): uzak yüzey düz durmaz, sis gibi leke de olmaz
		if (firtina < 1.0) { vec2 bw = cevir(q, vec2(0.966, 0.259)); float bn2 = vnoise(vec2(bw.x / 95.0 + 3.0, bw.y / 11.0 + (w1.b - 0.5) * 1.6 + sin(bw.x * 0.021) * 1.2)) * 0.62 + vnoise(vec2(bw.x / 38.0, bw.y / 4.6 + (w1.b - 0.5) * 1.1)) * 0.38;
			float bn3 = vnoise(vec2(bw.x / 9.0, bw.y / 1.25 + (w2.b - 0.5) * 2.2)) * 0.6 + vnoise(vec2(bw.x / 4.0 + 7.0, bw.y / 0.55 + (w2.b - 0.5) * 1.5)) * 0.4;      // orta uzaklıkta ince yatay dalga çizgisi: yüzey birden düzleşmez
			yan *= 1.0 + 0.95 * (bn3 - 0.5) * mix(leke_guc, 1.0, 0.7) * smoothstep(24.0, 60.0, uzak) * (1.0 - smoothstep(0.30, 0.85, ayak)) * (1.0 - yuk);
			float bn4 = vnoise(vec2(bw.x / 15.0 + 2.0, bw.y / 3.4 + (w1.b - 0.5) * 2.4)) * 0.62 + vnoise(vec2(bw.x / 6.5, bw.y / 1.9 + (w1.b - 0.5) * 2.0)) * 0.38; yan *= 1.0 + 0.15 * (smoothstep(0.30, 0.70, bn4) - 0.5) * leke_guc * smoothstep(34.0, 80.0, uzak) * (1.0 - smoothstep(0.75, 2.2, ayak)) * (1.0 - yuk);
			float kd_ = kirisik(q, vec2(0.423, 0.906), 1.55, 5.5) * (1.0 - smoothstep(0.35, 1.1, ayak)) + 0.75 * kirisik(q + 17.0, vec2(0.574, 0.819), 6.4, 21.0) + 0.9 * kirisik(q + 31.0, vec2(0.259, 0.966), 3.6, 13.0) * (1.0 - smoothstep(0.9, 2.6, ayak)); yan *= 1.0 + 0.42 * clamp(kd_, -0.8, 0.8) * mix(leke_guc, 1.0, 0.45) * smoothstep(10.0, 40.0, uzak) * (1.0 - yuk);
			yan *= 1.0 + 0.10 * (smoothstep(0.38, 0.74, bn2) - 0.40) * leke_guc * (1.0 - firtina) * smoothstep(16.0, 60.0, uzak) * (1.0 - smoothstep(0.16, 0.55, ayak)) * (1.0 - 0.6 * yuk); }
		yan *= 1.0 - 0.34 * alan * smoothstep(10.0, 40.0, uzak);
		yan *= 1.0 + firtina * (clamp((w3.b - 0.5) * 1.1 + tepe2 * 0.13, -0.36, 0.26) * mix(1.0, 0.50, smoothstep(0.012, 0.05, ayak)) + 0.92 * smoothstep(0.05, 0.95, fs.z) - 0.44); float on_yuz = firtina * smoothstep(-0.04, 0.36, -dot(fs.xy, Vh)) * smoothstep(0.02, 0.60, fs.z); yan *= mix(vec3(1.0), vec3(0.34, 0.60, 0.58), 0.94 * on_yuz * (1.0 - 0.55 * smoothstep(0.30, 0.62, fs.z)));      // bakana dönük dik yüz göğü az yansıtır: her dalganın önü zümrüt, arkası gri      // sırt göğü daha çok yansıtır, çukur az

		yan = mix(yan, dot(yan, vec3(0.30, 0.55, 0.15)) * vec3(0.66, 0.92, 0.90), firtina * 0.80 * (1.0 - 0.75 * smoothstep(60.0, 260.0, uzak)));      // fırtına denizi göğü yeşil-gri verir: sırtın arkası kum gibi durmaz

		// ---- suyun kendi rengi: sığda açık yeşil, derinde koyu; tepelerde ışık içinden geçer
		float derin = (1.0 - exp(-od / 3.0)) * mix(0.62, 1.0, clamp(uzak / mix(220.0, 620.0, yuk), 0.0, 1.0));
		vec3 govde = mix(dog(shallow_color.rgb), dog(deep_color.rgb), derin);
		float dik = (1.0 - 0.75 * smoothstep(0.35, 0.90, V.y) * smoothstep(20.0, 60.0, uzak)) * (1.0 - 0.65 * yuk);      // tepeden bakınca renk dalgası söner
		govde *= 1.0 + ((0.09 + 0.03 * firtina) * clamp(tepe1, -2.0, 2.5) + 0.07 * clamp(tepe2, -2.0, 2.5)) * dik * mix(1.0, 0.62, smoothstep(0.30, 0.55, govde_isik));      // gece (gövde ışığı yüksek) renk dalgası kısılır, leke gibi durmasın
		govde += dog(shallow_color.rgb) * 0.10 * clamp(wave * 0.7 + tepe1 * 0.25 * dik, 0.0, 1.5) * (0.4 + wave_height + 0.3 * firtina);
		govde *= 1.0 - 0.38 * firtina * (1.0 - smoothstep(0.02, 0.34, fs.z)) * (1.0 - smoothstep(90.0, 260.0, uzak)); govde += mix(dog(shallow_color.rgb), vec3(dot(dog(shallow_color.rgb), vec3(0.3, 0.5, 0.2))) * vec3(0.80, 1.05, 1.0), 0.45) * firtina * (0.36 + 1.75 * smoothstep(0.16, 0.66, fs.z) * smoothstep(-0.05, 0.26, -dot(fs.xy, Vh)));      // bakana dönük dik yüzde ışık sırtın içinden geçer: siyah değil petrol yeşili
		if (firtina > 0.0) {      // büyük dalganın yüzü: rüzgârla uzayan ince kırışık + yağmur damlasının açılan halkası
			float ya_ = 1.0 - smoothstep(0.03, 0.16, ayak), kf_ = kirisik(q + e2 * 0.10, vec2(0.423, 0.906), 0.42, 1.25) + 0.7 * kirisik(q + 9.0, vec2(0.259, 0.966), 0.17, 0.46) * (1.0 - smoothstep(0.02, 0.07, ayak)); kf_ = mix(kf_, 1.15 * (smoothstep(-0.20, 0.26, kf_) - 0.5), 0.65 * (1.0 - smoothstep(0.03, 0.09, ayak)));
			float hl_ = damla(q, t) * (1.0 - smoothstep(0.012, 0.045, ayak)) * (1.0 - smoothstep(0.02, 0.18, fs.w + fs_iz)); govde *= 1.0 + firtina * (ya_ * (0.62 * clamp(kf_, -0.6, 0.6) + 0.55 * (w3.b - 0.5)) + 1.25 * hl_); float ki_ = (1.0 - smoothstep(0.018, 0.060, ayak)) * firtina, kc_ = ki_ > 0.0 ? 1.0 - abs(2.0 * vnoise(vec2(dot(q, vec2(0.423, 0.906)) / 0.30 + 0.9 * vnoise(q * 1.3), dot(q, vec2(-0.906, 0.423)) / 1.05)) - 1.0) : 0.0; kc_ = kc_ * kc_ * kc_; kc_ *= kc_ * smoothstep(0.30, 0.66, vnoise(q * 0.8 + 11.0) * 0.6 + vnoise(q * 2.3) * 0.4);
			yan *= 1.0 + firtina * (0.62 * ya_ * clamp(kf_, -0.6, 0.6) + 1.25 * hl_) + 1.10 * kc_ * ki_; govde *= 1.0 + 0.50 * kc_ * ki_;
			govde *= 1.0 - 0.66 * clamp(fs_gl, 0.0, 1.0) * firtina; yan *= 1.0 - 0.58 * clamp(fs_gl, 0.0, 1.0) * firtina;
		}
		govde *= mix(1.0, mix(0.80, 1.14, mix(lk.b, 0.5, 0.55 * yuk)), leke_guc) * govde_isik * vec3(1.35, 0.98, 0.72);
		if (yuk > 0.0) {      // yüksekten okunan orta boy dalga: rüzgâra dik uzanan 9–20 m'lik sıralar + geniş bulut gölgesi
			vec2 rw = vec2(dot(q, vec2(0.423, 0.906)), dot(q, vec2(-0.906, 0.423))); rw.x += 3.0 * (w1.b - 0.5); float s1 = vnoise(vec2(rw.x / 7.0 - t * 0.35, rw.y / 24.0)), s3 = vnoise(q / 95.0 + vec2(t * 0.006, 3.0)) * 0.65 + vnoise(q / 41.0 + 11.0) * 0.35;
			vec2 rv = cevir(rw, vec2(0.940, 0.342)); float p1_ = rw.x / 5.2 - t * 0.36 + 1.6 * vnoise(vec2(rw.x / 19.0, rw.y / 26.0)) + 0.35 * vnoise(vec2(rw.x / 4.0, rw.y / 5.0)), p2_ = rv.x / 2.9 - t * 0.50 + 1.1 * vnoise(vec2(rv.x / 12.0 + 4.0, rv.y / 18.0));
			float s2 = sin(p1_ * 6.2831853) * smoothstep(0.30, 0.70, vnoise(vec2(rw.x / 13.0 + 7.0, rw.y / 17.0))) * 0.17 * (1.0 - smoothstep(0.25, 0.80, ayak)) + sin(p2_ * 6.2831853) * smoothstep(0.32, 0.70, vnoise(vec2(rv.x / 7.0, rv.y / 9.0 + 9.0))) * 0.22 * (1.0 - smoothstep(0.14, 0.42, ayak));      // sonlu uzunlukta, birbirine koşut sırtlar
			vec2 ro = cevir(q, vec2(0.966, 0.259)); ro = vec2(ro.y, ro.x); float s0 = sin(6.2831853 * (ro.x / 21.0 - t * 0.11 + 1.3 * vnoise(vec2(ro.x / 60.0, ro.y / 70.0)) + 0.30 * vnoise(ro / 13.0))) * smoothstep(0.25, 0.70, vnoise(vec2(ro.x / 46.0 + 5.0, ro.y / 62.0)));      // ölü dalga: 21 m aralıklı, uzun, alçak sırtlar
			float so_ = 1.0 - 0.75 * smoothstep(90.0, 210.0, uzak); govde *= 1.0 + yuk * (1.0 - firtina) * (0.12 * (s1 - 0.5) + 0.26 * s2 + (0.42 * (w3.b - 0.5) + 0.34 * (w2.b - 0.5)) * mix(0.35, 1.0, smoothstep(0.30, 0.65, s3)) * (1.0 - smoothstep(0.20, 0.70, ayak)) + 0.09 * (smoothstep(0.24, 0.74, s3) - 0.45) + 0.08 * s0 * so_); yan *= 1.0 + yuk * (0.11 * s0 * so_ + 0.16 * (s1 - 0.5) + 0.20 * s2 + 0.30 * (w3.b - 0.5) * (1.0 - smoothstep(0.20, 0.70, ayak)));
				vec2 bk_ = cevir(q, vec2(0.966, 0.259)); float riz = smoothstep(0.34, 0.80, vnoise(vec2(bk_.x / 150.0 + 3.0, bk_.y / 21.0 + (vnoise(q / 27.0) - 0.5) * 1.1 + sin(bk_.x * 0.013) * 1.1)) * 0.66 + vnoise(vec2(bk_.x / 60.0, bk_.y / 8.5 + 5.0)) * 0.34) - 0.35; govde *= 1.0 + 0.24 * riz * yuk * leke_guc * (1.0 - firtina); yan *= 1.0 + 0.20 * riz * yuk * leke_guc * (1.0 - firtina);      // rüzgâr boyunca uzun, yumuşak izler
		}
		govde *= 1.0 + 0.70 * smoothstep(mix(0.22, 0.08, yuk), mix(0.60, 0.80, yuk), V.y + yuk * (0.22 * (vnoise(q / 62.0 + 4.0) - 0.5) + 0.10 * (vnoise(q / 23.0) - 0.5))) * smoothstep(35.0, 80.0, uzak);          // yüksekten bakınca suyun kendi rengi açılır
		govde += vec3(0.0045, 0.0050, 0.0050) * govde_isik * 2.0 + dog(shallow_color.rgb) * 1.35 * exp(-od / 1.5) * yuk * govde_isik;      // yüksekten bakışta sığlık açık şerit olarak okunur
		float yl = 1.0 - clamp(V.y, 0.0, 1.0); yl *= yl;
		float T = exp(-od / max(berraklik, 0.01) * 1.15 * (1.0 + 5.0 * yl * yl));
		T *= 1.0 - smoothstep(0.985, 1.0, dz) * step(4000.0, length(dip - cam));

		// ---- köpük
		float hava_su = 0.0, kopuk = 0.0, akinti = 0.0, iz_k = 0.0, akis_k = 0.0, kab = 0.0;
		float dn = mix(w2.a, w3.a, mix(0.62, 0.45, smoothstep(6.0, 25.0, uzak)) + 0.25 * firtina);                               // dantel
		float nefes = 0.5 + 0.5 * sin(t * 0.9 + world_pos.x * 0.35 + world_pos.z * 0.27 + tepe2 * 0.8);
		// ince ön çizgi + arkasında dantel: yatık kumsalda da dik kazıkta da birkaç santim
		float egm = length(vec2(dFdx(dikey), dFdy(dikey))) / max(length(vec2(a1, a2)), 1e-4), dikk = smoothstep(0.18, 0.55, egm) * (1.0 - smoothstep(1.4, 2.6, egm));                // dibin eğimi: dik kayada köpük dar bir halkadır
		float dil = (vnoise(world_pos.xz * 0.9 + t * 0.06) * 0.55 + vnoise(world_pos.xz * 2.7 - t * 0.05) * 0.45 + 0.10) * 0.082 * (1.0 - dikk) * (1.0 - firtina);      // yatık kumsalda ön kenar dil dil; önünde saydam ince film kalır
		float ky = max(max(dikey - dil, 0.0) / (0.018 + 0.022 * nefes + 1.4 * min(abs(dFdx(dikey)) + abs(dFdy(dikey)), 0.03)), yatay / (0.14 + 0.14 * nefes) * smoothstep(0.0, 0.02, dikey - dil)) / (1.0 + 5.0 * firtina + 12.0 * min(ayak, 0.35) * tepeden);
		ky *= 1.0 + 3.4 * dikk * (1.0 - firtina);
		T *= 1.0 - 0.10 * smoothstep(0.0, 0.05, dikey);                    // suya giren taş su çizgisinde ayrılır (yüz başına eğimden bağımsız: taş faset faset kesilmez)
		float ky2 = ky + (w3.a - 0.5) * 0.9 + (w2.b - 0.5) * 1.1;
		float kalin = smoothstep(0.22, 0.70, vnoise(world_pos.xz * 1.6 + t * 0.05) * 0.6 + vnoise(world_pos.xz * 5.3 - t * 0.07) * 0.4);      // ön çizgi yer yer kalın, yer yer silik: tebeşir çizgisi gibi durmaz
		float ince = (1.0 - smoothstep(0.35, mix(0.75, 1.55, kalin), ky2)) * mix(0.22, 1.0, kalin) * (0.45 + 0.55 * smoothstep(0.25, 0.75, dn)) * smoothstep(0.0, 0.42, ky);
		float geri = exp(-kare((ky2 - 3.2) / 0.55)) * smoothstep(0.35, 0.80, dn) * 0.45 * (1.0 - dikk);      // çekilen önceki dalganın izi
		float ag = (1.0 - smoothstep(0.4, 5.0, ky)) * smoothstep(0.66, 0.93, dn) * (1.0 - 0.85 * dikk * (1.0 - firtina));
		kopuk = max(max(ince * 0.72 * (1.0 - 0.68 * dikk * (1.0 - firtina)), geri), ag * 0.42 * (1.0 - 0.8 * dikk * (1.0 - firtina))) * kiyi_kopuk * yakin * (1.0 - smoothstep(0.012, 0.10, ayak) * mix(0.72, 0.30, tepeden));
		float dks = abs(dFdx(dikey)) + abs(dFdy(dikey));
		if (firtina < 1.0) {      // yatık kumsal: su çizgisinden açığa doğru seyrelen kesintisiz tek dantel (dil dil ön kenar, değişen en)
			float dl = (vnoise(world_pos.xz * 1.1 + t * 0.05) * 0.46 + vnoise(world_pos.xz * 3.1 - t * 0.06) * 0.34 + vnoise(world_pos.xz * 8.0 + 3.0) * 0.20 - 0.26) * 0.23, sk = dikey - max(dl, 0.0);
			float en_k = mix(0.050, 0.170, smoothstep(0.25, 0.75, vnoise(world_pos.xz * 0.55 + 7.0) * 0.7 + vnoise(world_pos.xz * 1.9) * 0.3)), k_s = smoothstep(0.0, 0.016 + dks, sk) * pow(1.0 - smoothstep(0.0, en_k, sk), 1.15) * (0.55 + 0.45 * smoothstep(0.25, 0.70, dn)) * mix(0.50, 1.0, smoothstep(0.30, 0.62, vnoise(world_pos.xz * 1.4 + 21.0)));
			float ik = exp(-kare((sk - 0.11 - 0.10 * vnoise(world_pos.xz * 1.3 + 2.0)) / 0.020)) * 0.36 * smoothstep(0.38, 0.64, vnoise(world_pos.xz * 0.7 - 3.0)) * (0.45 + 0.55 * smoothstep(0.35, 0.65, dn));      // geri çekilen önceki dalganın ince izi
			float or_ = smoothstep(0.0, 0.012 + dks, sk) * pow(1.0 - smoothstep(0.0, en_k * 2.8 + 0.05, sk), 1.5) * (0.12 + 0.34 * smoothstep(0.40, 0.72, dn * 0.6 + vnoise(world_pos.xz * 4.3 + 9.0) * 0.4));      // su çizgisinin gerisinde geniş, yarı saydam köpük örtüsü
			kopuk = max(kopuk, 0.26 * exp(-dikey / (0.016 + 0.010 * nefes)) * (0.45 + 0.55 * kalin) * kiyi_kopuk * yakin * (1.0 - smoothstep(0.010, 0.06, ayak)));
			kopuk = mix(max(max(max(k_s * 0.88, or_), ik), 0.95 * smoothstep(0.0, 0.003 + dks, sk) * exp(-sk / (0.011 + 1.5 * dks)) * (0.60 + 0.40 * kalin) * mix(0.10, 1.0, smoothstep(0.40, 0.66, vnoise(world_pos.xz * 3.3 + vec2(t * 0.10, 4.0)) * 0.62 + vnoise(world_pos.xz * 13.0 + 21.0) * 0.38))) * kiyi_kopuk * yakin * (1.0 - 0.6 * smoothstep(0.02, 0.12, ayak) * (1.0 - tepeden)), kopuk, max(1.0 - smoothstep(0.80, 0.94, abs(normalize(cross(dFdx(dip), dFdy(dip)) + vec3(0.0, 1e-9, 0.0)).y)), firtina));      // dik yüz (kazık, kaya, duvar) kumsal sayılmaz
		}
		kopuk *= (1.0 - smoothstep(0.018, 0.070, dks) * (1.0 - firtina)) * mix(1.0, smoothstep(0.0, 0.010 + min(1.6 * dks, 0.12), dikey), yakin);      // suyun önündeki cismin kenar pikseli köpük sayılmaz
		if (sur_ayak.w > 0.0) {      // topuğa çarpan suyun danteli: eni değişir, arkasında geri çekilen ince ikinci çizgi
			float tu = topuk_uz(world_pos.xz);
			if (tu < 3.0) {
				float al = vnoise(world_pos.xz * 0.75 + t * 0.06) * 0.6 + vnoise(world_pos.xz * 2.6 - t * 0.08) * 0.4, ge = max(tu - 0.10 * tepe2, 0.0), en_ = mix(0.12, 0.95, smoothstep(0.32, 0.70, al));
				float da = smoothstep(0.28, 0.62, dn * 0.6 + vnoise(world_pos.xz * 5.5 + t * 0.2) * 0.4), on_ = 1.0 - smoothstep(en_ * 0.35, en_ + 0.6 * ayak, ge);
				float ik_ = exp(-kare((ge - 1.05 - 0.75 * al) / max(0.07, 0.8 * ayak))) * 0.42 * smoothstep(0.42, 0.66, vnoise(world_pos.xz * 0.6 + 9.0)) * min(0.12 / max(ayak, 0.01), 1.0);
				float kr_ = smoothstep(0.34, 0.66, vnoise(world_pos.xz * vec2(9.0, 13.0) + t * 0.3) * 0.55 + vnoise(world_pos.xz * 3.7 - t * 0.12) * 0.45);
				kopuk = max(kopuk, max(on_ * mix(0.08, 1.0, da) * mix(0.25, 1.0, kr_) * 0.58, ik_ * da) * kiyi_kopuk);
			}
		}
		if (dv_ay < 6.0) {      // sur dibi: taşa değen suda kesik kesik ince parlak çizgi
			float du_ = dot(world_pos.xz, normalize(kiyi_duvar.zw - kiyi_duvar.xy + vec2(1e-5))), ge_ = max(0.12, 0.60 * max(a1, a2));
			kopuk = max(kopuk, exp(-kare(dv_ay / ge_)) * smoothstep(0.38, 0.58, vnoise(vec2(du_ / 2.6, t * 0.12)) * 0.6 + vnoise(vec2(du_ / 0.7 + 5.0, t * 0.2)) * 0.4) * 0.50 * min(0.35 / ge_ + 0.45, 1.0) * kiyi_kopuk);
		}
		kopuk = max(kopuk, clamp(halka, 0.0, 1.0) * smoothstep(0.10, 0.62, vnoise(world_pos.xz * 5.0 + t * 0.25) + 0.25 * nefes) * 0.62 * mix(0.18, 1.0, smoothstep(0.07, 0.26, V.y)) * kiyi_kopuk * yakin);      // yatık bakışta tek piksellik kesik çizgiye dönmesin
		for (int i = 0; i < 4; i++) { if (enkaz[i].z > 0.0) { float eu_ = 1.0 - smoothstep(enkaz[i].z * 0.75, enkaz[i].z, length(world_pos.xz - enkaz[i].xy)); kopuk *= 1.0 - eu_; T *= mix(1.0, exp(-od * 3.2), eu_); } }      // yüzen tahtanın üstündeki bir parmak suda köpük danteli olmaz; batık ucu suyun rengine gömülür
		// kıyı çizgisi (shore_z / foam_width)
		if (foam_width > 0.0) {
			float to_shore = world_pos.z - shore_z;
			float f = smoothstep(foam_width, 0.0, abs(to_shore + sin(world_pos.x * 0.4 + t * 1.5) * 0.2 * foam_width + tepe2 * 0.06 * foam_width));
			kopuk = max(kopuk, smoothstep(1.02 - f, 1.22 - f, dn) * 0.85);
		}
		if (streaks > 0.0) {
			// akıntı köpüğü: akış boyunca uzanan kısa parçalar (üç boy). Ucu incelip söner, içi delikli; kulvarlarda ve engellerin ardında öbeklenir
			vec2 ay = length(flow) > 0.01 ? normalize(flow) : vec2(1.0, 0.0), sq = vec2(dot(q, ay), dot(q, vec2(-ay.y, ay.x)));
			sq.y += 0.42 * (vnoise(vec2(sq.x * 0.12, sq.y * 0.20)) - 0.5) + 0.12 * (vnoise(vec2(sq.x * 0.42 + 9.0, sq.y * 0.60)) - 0.5) + 0.04 * tepe2;
			float pk = clamp(fwidth(sq.y), 1e-4, 1.2), ard = 0.0, tek_iz = 0.0;
			for (int i = 0; i < min(engel_say, 24); i++) { vec2 r = world_pos.xz - engel[i].xy; float b = dot(r, ay), e = dot(r, vec2(-ay.y, ay.x)), R = engel[i].z; ard = max(ard, exp(-kare(e / (R * 2.2 + 0.16 * max(b, 0.0)))) * smoothstep(-R, R, b) * exp(-max(b, 0.0) / 5.0)); }
			for (int i = 0; i < min(cisim_say, 8); i++) { if (cisim[i].w > 0.05) { continue; } vec2 r = world_pos.xz - cisim[i].xy, u = vec2(sin(cisim[i].z), cos(cisim[i].z)); float hb = abs(dot(u, ay)) * cisim_boy[i].y + 0.3, he = sqrt(max(1.0 - dot(u, ay) * dot(u, ay), 0.0)) * cisim_boy[i].y + cisim_boy[i].x, b = dot(r, ay), e = dot(r, vec2(-ay.y, ay.x)); ard = max(ard, exp(-kare(kare(e / (he + 0.15)))) * smoothstep(-hb - 0.4, -hb + 0.4, b) * exp(-max(b - hb, 0.0) / 5.0)); float e0 = b < 0.0 ? he * sqrt(max(1.0 - b * b / (hb * hb), 0.0)) : he * 0.9 + 0.17 * b, bb = max(b + hb, 0.0), kw = 0.045 + 0.007 * bb; tek_iz = max(tek_iz, pow(kw / (kw + pk), 0.35) * exp(-kare((abs(e + (w3.b - 0.5) * 0.16) - e0 - 0.05) / (kw + pk))) * smoothstep(-hb - 0.15, -hb + 0.10, b) * exp(-bb / 4.0) * mix(1.0, smoothstep(0.28, 0.60, vnoise(vec2(b * 2.4, e * 3.0))), smoothstep(0.5, 2.0, bb))); }
			float kul = smoothstep(0.50, 0.66, vnoise(vec2(sq.x * 0.045 + 2.0, sq.y * 0.36 + 5.7)) * 0.78 + vnoise(vec2(sq.x * 0.17, sq.y * 0.95 + 3.0)) * 0.22), sk = 0.46 * smoothstep(0.36, 0.86, ard), si_ = clamp(0.010 + 0.95 * kul + 0.45 * ard, 0.0, 1.0);
			// açık suda: kulvarlarda toplanan uzun, saç teli gibi ince çizgiler; saydamlığı boyunca değişir, uçları söner
			vec2 sc = sq + vec2(0.0, 0.05 * sin(sq.x * 1.3 + 4.0 * vnoise(sq * vec2(0.5, 1.5)))); float cz_ = max(max(parca(sc, vec2(4.6, 0.30), 0.0085, 3.0, si_ * 0.80, pk), parca(sc + vec2(1.9, 0.1), vec2(2.7, 0.17), 0.0050, 11.0, si_ * 0.70, pk) * 0.80), parca(sc + vec2(0.7, 0.0), vec2(6.5, 0.62), 0.0150, 23.0, si_ * 0.62, pk) * (0.45 + 0.55 * mix(smoothstep(0.25, 0.70, vnoise(sq * vec2(9.0, 46.0))), 0.6, smoothstep(0.004, 0.016, ayak))));
			float yk_ = 1.0 - smoothstep(0.004, 0.018, ayak); 
			// demet: akış boyunca 2-4 koşut, kısa, uçları incelen köpük ipliği; içi kabarcıklı, demetler arası açık su
			float dm = 0.10 + 0.90 * smoothstep(0.42, 0.62, vnoise(vec2(sc.x * 0.09 + 1.3, sc.y * 0.80 + 4.0)) * 0.74 + vnoise(vec2(sc.x * 0.30, sc.y * 2.1 + 9.0)) * 0.26);
			float ip = max(max(parca(sc + vec2(3.1, 0.2), vec2(7.2, 0.21), 0.017, 71.0, 0.95 * dm, pk), parca(sc + vec2(0.4, 0.6), vec2(4.6, 0.125), 0.010, 83.0, 0.92 * dm, pk) * 0.80), parca(sc + vec2(1.7, 0.0), vec2(9.0, 0.41), 0.026, 97.0, 0.85 * dm, pk));
			// iplik boyunca doluluk değişir: yer yer kopar, yakında kabarcıklıdır; altında akışla uzamış çok soluk bir örtü kalır
			float br_ = 0.22 + 0.78 * smoothstep(0.32, 0.62, vnoise(vec2(sc.x * 2.1, sc.y * 7.0)) * 0.62 + vnoise(vec2(sc.x * 7.5, sc.y * 29.0) + 3.0) * 0.38), yy_ = 1.0 - smoothstep(0.003, 0.011, ayak), kb_ = mix(0.62, clamp(kabar(sq * vec2(26.0, 47.0) + e3 * 0.08, 0.5 + 0.5 * ip) * 0.62 + kabar(sq * vec2(61.0, 97.0) + 7.0, 0.6 + 0.4 * ip) * 0.50, 0.0, 1.0), yy_);
			cz_ = max(cz_ * 0.20, ip * smoothstep(0.05, 0.60, ip) * br_ * (0.20 + 0.34 * dm) * (0.45 + 0.90 * kb_) * mix(1.0, 0.62, smoothstep(5.0, 16.0, uzak))) + 0.075 * dm * dm * smoothstep(0.40, 0.72, vnoise(vec2(sc.x * 0.9, sc.y * 8.0) + 2.0) * 0.6 + vnoise(vec2(sc.x * 2.6, sc.y * 27.0)) * 0.4);
			akis_k = vnoise(sq * vec2(0.30, 2.6) + 41.0) * 0.6 + vnoise(sq * vec2(0.85, 7.0) + 13.0) * 0.4 - 0.5; akis_k += 0.85 * (vnoise(sq * vec2(1.7, 15.0) + e3 * 0.12) * 0.6 + vnoise(sq * vec2(4.1, 37.0) + 3.0 + e3 * 0.2) * 0.4 - 0.5) * (1.0 - smoothstep(0.006, 0.024, ayak));
			// köpük tek parça çizgi değil, akışla uzamış kabarcık öbeğidir: soluk örtü + içinde kabarcıklar; uzakta örtüye karışır
			sq += (vec2(vnoise(sq * vec2(2.1, 6.0) + 31.0), vnoise(sq * vec2(3.3, 10.0) + 17.0)) - 0.5) * vec2(0.50, 0.075); float o1 = parca(sq, vec2(2.6, 0.42), 0.055, 3.0, sk * 0.75, pk), o2 = parca(sq + vec2(0.7, 0.1), vec2(1.3, 0.20), 0.028, 11.0, sk * 0.80, pk), o3 = parca(sq + vec2(1.9, 0.0), vec2(3.0, 0.17), 0.008, 23.0, sk * 0.60, pk);
			float od_ = max(max(o1, o2 * 0.9), o3 * 0.8), kn_ = vnoise(sq * vec2(4.0, 15.0)) * 0.6 + vnoise(sq * vec2(11.0, 34.0) + 5.0) * 0.4; od_ = clamp(smoothstep(0.62 - 0.42 * od_, 0.90 - 0.42 * od_, kn_) * od_ * 1.25, 0.0, 1.0); float ka = kabar(sq * vec2(44.0, 58.0) + e3 * 0.10, od_) * 0.75 + kabar(sq * vec2(97.0, 121.0) + 7.0, od_) * 0.55, ky_ = 1.0 - smoothstep(0.0025, 0.010, ayak);
			float tane = mix(0.62, clamp(ka, 0.0, 1.0), ky_);
			float zar = parca(sq + 3.1, vec2(3.6, 0.80), 0.17, 61.0, sk * 0.85, pk) * smoothstep(0.30, 0.70, vnoise(sq * vec2(1.7, 8.0) + 11.0) * 0.6 + vnoise(sq * vec2(5.0, 23.0)) * 0.4) * 0.08;      // öbekleri bağlayan soluk köpük zarı
			akinti = od_ * mix(0.46, 0.20 + 0.58 * clamp(ka, 0.0, 1.0), ky_) * (0.55 + 0.45 * smoothstep(0.30, 0.62, vnoise(sq * vec2(2.2, 7.0)))); akinti = max(akinti * 0.34, max(zar, cz_));
			akinti = max(akinti * (1.0 - 0.7 * smoothstep(25.0, 80.0, uzak)), tek_iz * smoothstep(0.10, 0.40, tek_iz) * (0.35 + 0.65 * tane) * 0.62) * streaks;
		}
		if (firtina > 0.0) {
			// çatlayan sırtlar: köpük sırt çizgisinde başlar, önden dil dil dökülür, arkada rüzgâr boyunca tel tel söner
			vec2 fy = cevir(q, vec2(0.423, 0.906)) + (vec2(vnoise(q * 0.7), vnoise(q * 0.7 + 9.0)) - 0.5) * 0.62 + e2 * 0.04 + e3 * 0.02, fx_ = dFdx(q), fz_ = dFdy(q);      // köpük ağı rüzgâr boyunca uzar (x rüzgâra dik, y boyunca)
			vec2 ol_ = vec2(1.0 / 4.2, 1.0 / 9.6); vec4 kd = textureGrad(kopuk_doku, fy * ol_, cevir(fx_, vec2(0.423, 0.906)) * ol_, cevir(fz_, vec2(0.423, 0.906)) * ol_);
			float fc = clamp(fs.w * 1.10, 0.0, 1.0), ft = clamp(fs_iz, 0.0, 1.0), fm = max(fc, ft * 0.46), yk_ = 1.0 - smoothstep(0.035, 0.12, ayak), bz = vnoise(q * 0.55 + 3.0) * 0.55 + vnoise(q * 1.45) * 0.45;
			// örtü payı: sırtta dolu, arkada seyrelir; dokunun eşiği bu paya göre açılır, köpük kenarda kesilmez, delinerek ve ipliklere ayrılarak biter
			float fe = clamp(max(fm * (0.62 + 0.76 * bz), 1.12 * smoothstep(0.34, 0.80, fc) * (0.74 + 0.40 * bz)), 0.0, 1.0), es_ = 1.0 - fe * 0.98, yu_ = 0.12 + clamp(ayak * 5.0, 0.0, 0.34), kk = smoothstep(es_ - yu_ * 0.4, es_ + yu_, mix(fb_uzak(bz, fe), kd.r, yk_)) * smoothstep(0.03, 0.16, fe);
			float cek_ = smoothstep(0.52, 0.90, fc * (0.72 + 0.56 * vnoise(q * 1.3 + 4.0))), ob_ = vnoise(q * 1.5 + vec2(0.0, t * 0.12)) * 0.50 + vnoise(q * 3.9 + 7.0) * 0.32 + vnoise(q * 9.0 + 2.0) * 0.18; kk = max(kk, cek_ * mix(1.0, 0.42 + 0.58 * smoothstep(0.24, 0.56, kd.r + 0.30 * (fc - 0.75)), yk_));
			kopuk = max(kopuk, kk * mix(0.26, 1.0, smoothstep(0.16, 0.74, fe)) * mix(1.0, 0.74, smoothstep(0.5, 0.0, kd.r - es_) * (1.0 - fe))); hava_su = smoothstep(0.04, 0.60, fm * (0.75 + 0.5 * vnoise(q * 0.9 + 5.0))) * firtina;
			kab = mix((kd.g - 0.5) * 1.3, (kd.g - 0.5) * 0.95 + (ob_ - 0.46) * 1.75 - 0.06, cek_) * yk_ + mix(-0.62, 0.30, smoothstep(0.30, 0.95, fc)) + 0.42 * smoothstep(0.25, 0.95, fs.z) * smoothstep(0.35, 0.95, fe) - 0.24 * (1.0 - 0.6 * fc);      // köpük sırtta kabarık ve açık, dökülen önde ve arkadaki ağda koyu
			vec2 rq = vec2(dot(q, vec2(0.423, 0.906)), dot(q, vec2(-0.906, 0.423))); rq.y += 0.9 * (vnoise(vec2(rq.x * 0.10, rq.y * 0.12)) - 0.5) + 0.05 * tepe2; float pr = clamp(fwidth(rq.y), 1e-4, 2.0), rk = clamp(0.10 + 0.55 * smoothstep(0.42, 0.72, vnoise(vec2(rq.x * 0.03, rq.y * 0.11))) + 0.25 * fs.z, 0.0, 0.85);      // rüzgâr boyunca sürüklenen köpük şeritleri
			float rs = max(parca(rq, vec2(6.0, 1.30), 0.20, 41.0, rk * 0.7, pr) * 0.42, parca(rq + 1.7, vec2(2.6, 0.70), 0.10, 53.0, rk * 0.7, pr) * 0.36); kopuk = max(kopuk, rs * (0.25 + 0.75 * smoothstep(0.35, 0.65, vnoise(rq * vec2(2.0, 6.0)))) * smoothstep(0.40, 0.70, dn) * (1.0 - smoothstep(35.0, 110.0, uzak)) * firtina);      // çok ince tül yerine: köpük ya var ya yok
		}
		kopuk = clamp(kopuk, 0.0, 1.0) * (1.0 - 0.94 * tek_o * (1.0 - firtina) * (1.0 - smoothstep(0.22, 0.36, V.y)));      // yatık bakışta tekne dibinin köpüğü tek piksele iner: orada yansıma ve temas koyuluğu konuşur
		// yakında kabarcık dokusu: büyüyen dokunun bulanıklığı ince delikli köpüğe döner
		float kb = 1.0 - smoothstep(mix(0.006, 0.024, firtina), mix(0.030, 0.075, firtina), ayak);
		kb *= 1.0 - firtina;      // fırtına köpüğünün deliği ve kabarcığı kendi dokusundan gelir
		if (kb > 0.0 && kopuk > 0.01) {
			vec2 kq = (q + e3 * 0.03 + vec2(vnoise(q * 3.1), vnoise(q * 3.1 + 9.0)) * 0.22) * mix(1.0, 0.55, firtina);
			float kw = clamp(kopuk * 0.95 + (vnoise(kq * 2.3) - 0.5) * 0.45, 0.02, 1.0);
			vec2 kr = mix(kq, cevir(kq, d1), firtina) + (vec2(vnoise(kq * 5.0), vnoise(kq * 5.0 + 4.0)) - 0.5) * mix(0.0, 0.42, firtina);      // fırtınada ağ rüzgâr boyunca uzar
			float kv = smoothstep(0.22, 0.62, kw), ln = max(dantel(kr * mix(vec2(14.0), vec2(3.1, 8.6), firtina), mix(0.04 + 0.60 * kw, 0.30 + 1.0 * kv, firtina)) * mix(1.0, kv, firtina), dantel(kr * mix(vec2(33.0), vec2(9.0, 24.0), firtina) + 5.0, 0.05 + 0.85 * kw) * mix(0.35, 0.85, kw)); ln = mix(ln, 1.0, firtina * smoothstep(0.58, 0.95, kopuk));
			kopuk = mix(kopuk, mix(ln, 1.0, 0.20 * (1.0 - firtina)) * min(0.18 + kopuk * mix(0.80, 1.05, firtina), 1.0) * smoothstep(0.0, mix(0.34, 0.14, firtina), kopuk), kb);      // dantelin altında ince yarı saydam örtü
		}

		if (engel_say > 0 && streaks > 0.0 && length(flow) > 0.01 && uzak < 70.0) {      // ayakların önünde kabaran yay, arkasında açılan V izi
			vec2 ak = normalize(flow), en_ = vec2(-ak.y, ak.x); float pk = 0.55 * max(abs(dot(dFdx(world_pos.xz), en_)), abs(dot(dFdy(world_pos.xz), en_)));      // iz uzakta en az bir piksel kalır
			for (int i = 0; i < min(engel_say, 24); i++) {
				vec2 r = world_pos.xz - engel[i].xy; float R = engel[i].z, b = dot(r, ak), e = dot(r, vec2(-ak.y, ak.x)) + (w3.b - 0.5) * 0.10 * max(b, 0.0);
				if (b < -1.0 || b > 9.0 || abs(e) > 3.0) { continue; }
				e += 0.10 * sin(b * 2.3 + float(i) * 1.7) * smoothstep(0.2, 1.5, b); float bp = max(b, 0.0), kop = smoothstep(0.30, 0.62, vnoise(vec2(b * 2.6 - float(i) * 3.1, e * 1.3 + float(i)))), yay = exp(-kare((length(r) - R * 1.25) / (0.30 * R + 0.015 + pk))) * smoothstep(0.35 * R, -0.5 * R, b);
				float kw = 0.034 + 0.010 * bp; float kol = pow(kw / (kw + pk), 0.75) * exp(-kare((abs(e) - R * 1.05 - 0.15 * bp) / (kw + pk))) * smoothstep(-0.05, 0.12, b) * exp(-bp / 3.4) * mix(1.0, kop, smoothstep(0.4, 2.2, bp));
				float cal = smoothstep(R * 1.7 + 0.05 * bp, 0.0, abs(e)) * smoothstep(0.0, 0.10, b) * exp(-bp / 2.2) * (0.3 + 0.7 * dn) * mix(1.0, kop, 0.7);
				iz_k += (0.5 + 0.5 * sin(b * 13.0 - 2.2 * abs(e) / R)) * smoothstep(0.42 * bp + R * 1.6, 0.25 * bp + R * 0.6, abs(e)) * smoothstep(-0.02, 0.10, b) * exp(-bp / 1.8);
				akinti = max(akinti, max(yay * mix(0.95, 0.55, smoothstep(7.0, 16.0, uzak) * (1.0 - smoothstep(0.14, 0.30, V.y))), max(kol * 1.55, cal * 0.16) * mix(1.0, 0.72, smoothstep(7.0, 16.0, uzak) * (1.0 - smoothstep(0.14, 0.30, V.y))) * (0.30 + 1.10 * smoothstep(0.34, 0.56, vnoise(vec2(b * 0.9, e * 17.0 + float(i))) * 0.6 + vnoise(vec2(b * 2.3, e * 39.0)) * 0.4))) * streaks * (1.0 - 0.10 * smoothstep(14.0, 34.0, uzak) * (1.0 - tepeden)));
			}
		}
		if (cisim_say > 0 && firtina > 0.0 && uzak < 120.0) { for (int i = 0; i < min(cisim_say, 8); i++) { if (cisim[i].w > 0.05) { continue; } vec2 r = world_pos.xz - cisim[i].xy, cs = vec2(cos(cisim[i].z), sin(cisim[i].z)), a = vec2(r.x * cs.x - r.y * cs.y, r.x * cs.y + r.y * cs.x) / (cisim_boy[i].xy + 0.10); float mr = (abs(a.x) + a.y * a.y - 1.0) * cisim_boy[i].x + 0.45 * (vnoise(world_pos.xz * 1.7 + t * 0.3) - 0.5); kopuk = max(kopuk, smoothstep(0.95, 0.05, mr) * step(abs(a.y), 1.25) * smoothstep(0.30, 0.62, dn + 0.42 * exp(-max(mr, 0.0) / 0.22)) * 0.85 * firtina); } }
		float tem_f = 0.0;
		if (engel_say > 0 && firtina > 0.0 && uzak < 70.0) {      // fırtınada ayak ve gövde çevresinde çarpan köpük
			for (int i = 0; i < min(engel_say, 24); i++) {
				float r = length(world_pos.xz - engel[i].xy - vec2(0.12, 0.05) * tepe2), R = engel[i].z;
				kopuk = max(kopuk, smoothstep(R + 1.75, R + 0.10, r + (w3.b - 0.5) * 1.4 + 0.5 * (vnoise(world_pos.xz * 1.6 - t * 0.5) - 0.5)) * smoothstep(0.26, 0.52, dn + 0.18 * wave + 0.10 + 0.70 * exp(-max(r - R, 0.0) / 0.14)) * firtina); tem_f = max(tem_f, exp(-max(r - R, 0.0) / 0.55));
			}
		}
		if (orta_dalga > 0.0 && firtina < 1.0) {
			float od_ = orta_dalga * smoothstep(0.12, 0.34, V.y) * (1.0 - yuk) * (1.0 - firtina) * smoothstep(5.0, 14.0, uzak) * (1.0 - y4.a);
			vec2 yo_ = normalize(Vh * 0.55 + vec2(0.423, 0.906) * 0.85); float ns = inversesqrt(0.5 * (A1 * A1 + A2 * A2 + A3 * A3));
			vec2 rk = cevir(q, vec2(0.423, 0.906)); rk += vec2(0.55 * (w1.b - 0.5), 0.9 * (w2.b - 0.5));      // rüzgâra dik uzanan kısa sırtlar
			float si = vnoise(vec2(rk.x / 1.25 - t * 0.55, rk.y / 3.6)) * 0.6 + vnoise(vec2(rk.x / 0.52 - t * 0.8, rk.y / 1.5 + 7.0)) * 0.4;
			float sg = dot(e1 * A1 + e2 * A2 + e3 * A3 * 0.8, yo_) * ns * 0.75 + (si - 0.5) * 3.4;
			float es = smoothstep(0.30, 0.68, vnoise(q / 13.0 + vec2(t * 0.02, 5.0)) * 0.62 + vnoise(q / 5.5 + 11.0) * 0.38);      // esinti öbeği
			govde *= 1.0 + od_ * (0.30 * clamp(sg, -1.4, 1.8) + 0.24 * (es - 0.5)) * (0.55 + 0.75 * es);
			F += od_ * (0.050 * smoothstep(0.35, 2.0, sg) * (0.45 + 0.9 * es) + 0.012 * es);
		}
		kopuk = max(kopuk, akinti);
		F = mix(F, max(F, mix(0.56, 0.05, smoothstep(0.10, 0.42, V.y))), y4.a); F = mix(F, min(F * 1.40 + 0.05, 0.86), smoothstep(0.45, 1.0, duvar));      // durgun suda duvarın yansıması göğünkinden açık seçiktir
		govde *= mix(vec3(1.0), ayna_ekran > 0.0 ? mix(vec3(0.34, 0.27, 0.17), vec3(0.62, 0.74, 0.66), ayn_u) : vec3(0.45), smoothstep(0.30, 1.0, duvar)); govde *= 1.0 - mix(0.80, 0.70, smoothstep(0.15, 0.50, V.y)) * y4.a * (1.0 - 0.80 * yelk); govde += dog(kiyi_yansima.rgb) * 0.16 * yelk * smoothstep(0.10, 0.30, V.y) * govde_isik * 2.0; govde *= (1.0 - 0.55 * golge_t) * (1.0 - 0.74 * golge_u);                                       // tekne ve kazık dibinde temas koyuluğu
		float film = mix(1.0, smoothstep(0.0, mix(0.030, 0.150, dikk * (1.0 - firtina)), dikey), yakin);            // son santimlerde su filmi (yansımasıyla birlikte) kaybolur: kumda düz kesik çizgi olmaz
		tem_f = max(tem_f, golge_t) * firtina; yan *= 1.0 - 0.62 * tem_f; govde *= 1.0 - 0.62 * tem_f; govde += dog(shallow_color.rgb) * vec3(0.40, 1.05, 0.80) * 0.26 * firtina * smoothstep(0.52, 0.98, fs.z) * (1.0 - smoothstep(0.05, 0.40, fs_gl));      // fırtınada ayak ve tekne dibi koyu; ince sırttan yeşil ışık geçer
		govde *= 1.0 + 0.70 * akis_k * min(streaks, 1.0) * (1.0 - smoothstep(0.03, 0.12, ayak)); yan *= (1.0 + 0.55 * clamp(iz_k, 0.0, 1.0) * min(streaks, 1.0)) * (1.0 + 0.55 * akis_k * min(streaks, 1.0) * (1.0 - smoothstep(0.10, 0.45, ayak))); govde *= 1.0 - 0.35 * clamp(iz_k, 0.0, 1.0) * min(streaks, 1.0);      // iz: aydınlık-koyu enine dalgacıklar
		if (dv_ay < 4.0) { float tm_ = mix(0.36, 1.0, smoothstep(0.0, 0.8, dv_ay * (0.75 + 0.5 * vnoise(q * vec2(0.8, 0.8) + t * 0.1)))); yan *= tm_ * mix(vec3(0.86, 1.0, 0.80), vec3(1.0), tm_); govde *= tm_; }      // sur dibinde koyu, yosunlu temas
		vec3 pg = yan * F * (1.0 - kopuk) * film;
		vec3 pb = govde * mix(1.0, mix(0.30, 1.0, smoothstep(0.05, 1.3, od)), yakin * (1.0 - yuk)) * (1.0 - F) * (1.0 - T) * (1.0 - kopuk) * film + dog(foam_color.rgb) * mix(vec3(0.70), mix(vec3(0.44, 0.66, 0.66), vec3(0.88, 0.95, 0.98), smoothstep(0.30, 0.95, kopuk)) * (0.16 + 0.58 * kopuk) * clamp(0.80 - 1.0 * dot(e2 * A2 + e3 * A3 * 0.5, gunes_yon) + 1.15 * (vnoise(q * 1.5 + gunes_yon * 0.32) - vnoise(q * 1.5 - gunes_yon * 0.32)) + 0.60 * (vnoise(q * 4.3 + gunes_yon * 0.30) - vnoise(q * 4.3 - gunes_yon * 0.30)) + 0.05 * tepe2 + kab, 0.20, 1.40), firtina) * kopuk;
		pb += (dog(shallow_color.rgb) * vec3(0.95, 1.20, 1.05) + vec3(0.035, 0.05, 0.048)) * hava_su * 0.30 * (1.0 - F) * (1.0 - kopuk) * film;      // kırılan dalganın altındaki kabarcıklı su: köpük kâğıt gibi kesilmez
		float alfa = max(mix((1.0 - (1.0 - F) * T) * film, 1.0, kopuk), 0.004);
		// gök yansıması ve gök ışığı ışıma olarak (temel geçiş), güneş payı light() içinde
		is_l = (pg + pb * mix(gok_ufuk, gok_ust, 0.6) * gun_isik) / alfa;
		is_a = pb / alfa;
		float hv_ = 0.34 * ayna_ekran * smoothstep(45.0, 190.0, uzak); is_l = mix(is_l, gok_ufuk, hv_); is_a *= 1.0 - hv_;      // uzaktaki su havaya karışır: puslu kıyının önünde tek tonlu lacivert levha duruyordu
		EMISSION = cik(is_l);
		ALBEDO = cik(is_a);
		AO = 1.0 - gun_isik;
		AO_LIGHT_AFFECT = 0.0;
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);     // ortam ışığı düz yüzeyden; dalga rengi yukarıda
		ALPHA = alfa;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;                                                  // motorun kendi yansıması kapalı
		v_bak = V;
		// ışıltının eşiği: yakında bakana dönük eğim, uzakta (dalga pikselden küçülünce) dalga yüksekliği
		float on = dot(e1 * A1 * 0.42 + e2 * A2 * 0.80 + e3 * A3 * 1.45, V.xz / max(length(V.xz), 1e-4)) * -1.0;
		float an = on / sqrt(max(0.5 * (A1 * A1 + A2 * A2 + A3 * A3) - S2 + 0.0009, 0.10 * (A1 * A1 + A2 * A2 + A3 * A3)) + 1e-5) * 0.92 * (1.0 + yol_orta * smoothstep(22.0, 45.0, uzak) * (1.0 - smoothstep(80.0, 140.0, uzak)) * (1.0 - yuk) + 0.60 * yuk * smoothstep(70.0, 135.0, uzak) * (1.0 - smoothstep(230.0, 340.0, uzak))), uz = mix(smoothstep(0.04, 0.40, ayak) * smoothstep(0.0, 0.6, uzak_su), smoothstep(0.14, 0.62, ayak), yuk);
		float bn = tepe1 * 0.50 + tepe2 * 0.85, pul_n = 0.0, yuz_ = 0.0;
		float dn2 = mix(an, bn, uz) / sqrt(uz * uz + (1.0 - uz) * (1.0 - uz));      // iki kaynağın karışımı zayıflamasın: yol ortada kopmaz
		if (yuk > 0.0) { vec2 yz = vec2(dot(q, vec2(-0.906, 0.423)), dot(q, vec2(0.423, 0.906))); yz.y += 1.5 * (w1.b - 0.5) + 0.6 * (w2.b - 0.5) + 1.4 * (vnoise(yz / vec2(9.0, 6.0)) - 0.5); float ks_ = smoothstep(0.050, 0.150, ayak), km_ = smoothstep(0.34, 0.66, vnoise(yz / vec2(8.0, 3.4) + 5.0) * 0.6 + vnoise(yz / vec2(21.0, 9.0)) * 0.4);
			pul_n = mix(max(pul(yz, vec2(0.92, 0.46), t, 0.60), pul(yz + 5.0, vec2(1.45, 0.62), t, 0.34)), max(pul(yz + 3.0, vec2(1.9, 1.0), t, 0.60), pul(yz + 8.0, vec2(3.1, 1.4), t, 0.34)), ks_) * mix(0.74, 1.12, km_); yuz_ = mix(max(pul(yz + 7.0, vec2(2.6, 0.80), t * 0.6, 0.80), pul(yz + 1.3, vec2(1.7, 0.55), t * 0.7, 0.70) * 0.8), max(pul(yz + 11.0, vec2(6.4, 2.0), t * 0.6, 0.80), pul(yz + 4.7, vec2(4.0, 1.3), t * 0.7, 0.70) * 0.8), ks_) * (0.12 + 0.88 * km_); }
		float obek = smoothstep(0.45, 0.90, lk.a * 0.60 + lk.r * 0.25 + (w1.b - 0.5) * 0.9 + 0.08);
		v_su = vec4(0.0, 0.5 + 0.5 * dn2 / sqrt(1.0 + dn2 * dn2), S, glint); v_su.y = mix(v_su.y, pul_n * (0.96 + 0.26 * v_su.y), yuk);
		v_yol = vec3(0.0052 * (1.0 + 1.6 * firtina) * dalgacik * dalgacik + 0.004 * wave_height, obek, smoothstep(12.0, 170.0, uzak));
		v_kopuk = kopuk;
		v_sik = vec3(mix(1.0, mix(0.72, 1.12, vnoise(q * 0.045 + 3.0)), yuk), mix(1.10, 2.7 + 2.2 * yuz_, yuk), yuk);
	}
}

// KARAR 1–2: gölgeli güneş ayrı geçişte ekran eğrisinden SONRA eklenir. ekran(x) = sRGB (son 1, oyun) ya da Filmic (beyaz 1) + sRGB (son 0); ekran_ters = tersi.
// Güneş payı g yerine c verilir: ekran(ortam) + ekran(c) = ekran(ortam + g)
vec3 ekran(vec3 x) { x *= poz; if (son > 0.5) { return cik(x); } vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 ekran_ters(vec3 y) { if (son > 0.5) { return dog(y) / poz; } vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333, a = 0.88 * (f - 1.0), b = 0.6 * f - 0.06, c = 0.06 * f - 0.002; return (-b - sqrt(max(b * b - 4.0 * a * c, vec3(0.0)))) / (2.0 * a) / poz; }

void light() {
	vec3 L = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	vec3 isik = LIGHT_COLOR * ATTENUATION;
	if (v_su.z < 0.0) {
		// alttan: pencereden inen güneş + güneşten açılan silik huzmeler (yalnız yüzeyde; iskelenin gölgesi pencereyi kesmesin)
		isik = LIGHT_COLOR;
		vec3 Vu = -normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), Ls = normalize(vec3(L.x / 1.33, sqrt(max(1.0 - dot(L.xz, L.xz) / 1.77, 0.0)), L.z / 1.33));
		vec3 h1 = normalize(cross(Ls, vec3(0.31, 0.12, 0.94))), h2 = cross(Ls, h1); vec2 hy = normalize(vec2(dot(Vu, h1), dot(Vu, h2)) + 1e-5);
		float hc = max(dot(Vu, Ls), 0.0), hz = vnoise(hy * 11.0 + vec2(TIME * 0.10, 7.0)) * 0.46 + vnoise(hy * 23.0 - TIME * 0.13 + (1.0 - hc) * 1.2) * 0.34 + vnoise(hy * 47.0 + TIME * 0.17 + 3.0) * 0.20;
		float hb = 0.45 + 0.85 * vnoise(vec2(hc * 9.0 + TIME * 0.05, hz * 5.0));      // huzme boyunca parlaklık dalgalanır
		SPECULAR_LIGHT += isik / PI * vec3(0.17, 0.50, 0.52) * pow(smoothstep(0.20, 0.98, hz), 1.5) * hb * exp(-(1.0 - hc) * 5.4) * mix(0.85, 1.0, smoothstep(0.0, 0.085, 1.0 - hc)) * mix(0.03, 1.15, smoothstep(0.02, 0.75, -(h1.y * hy.x + h2.y * hy.y) / max(length(vec2(h1.y, h2.y)), 1e-3))) * smoothstep(-0.03, 0.38 + 0.45 * vnoise(hy * 7.0 + 3.0), Vu.y) * 0.44 * (1.0 - 0.30 * v_su.w) * (1.0 - 0.9 * v_su.x);
		DIFFUSE_LIGHT += isik / PI * (0.04 + 0.10 * max(L.y, 0.0));
		float c = max(dot(-v_bak, L), 0.0);
		SPECULAR_LIGHT += isik / PI * v_su.w * (pow(c, 24.0) * 0.45 + pow(c, 90.0) * 0.9 + pow(c, 900.0) * 2.5 + pow(c, 4000.0) * 4.0);
	} else {
		float y = clamp(L.y, 0.0, 1.0);
		if (LIGHT_IS_DIRECTIONAL) {
			DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.12 + 0.48 * y) * mix(0.14, 1.0, ATTENUATION) * mix(1.0, 1.5, v_kopuk);
		} else {
			DIFFUSE_LIGHT += isik / PI * (0.04 + 0.16 * y) * mix(1.0, 4.0, v_kopuk);      // meşale suyu içinden yeşil yakmaz; kırık yansıması aşağıda
		}
		// güneş / ay / meşale yolu: eğim dağılımından parıltı (Ross–Bruneton)
		vec3 H = normalize(L + v_bak);
		if (H.y > 0.02 && L.y > -0.02) {
			// Zarf (yolun düzgün biçimi, dalgadan bağımsız) + eşik: dalganın bize dönük yüzleri zarfın payı kadar yanar.
			// Böylece yolun ortasında da koyu aralık kalır, kenarı seyrelerek biter, yakında folyo gibi kırışmaz.
			vec2 zh = -H.xz / H.y, vh = normalize(v_bak.xz + vec2(1e-5));
			float zb = dot(zh, vh), zd = zh.x * vh.y - zh.y * vh.x;
			float st = v_yol.x * (LIGHT_IS_DIRECTIONAL ? mix(1.35, 0.95, v_yol.z) * mix(1.0, 2.3, v_sik.z) : 0.24), sb = st * mix(1.0, 4.0, v_yol.z);                       // uzakta boyuna uzar: yol ufka kadar sürer
			float fh = 0.02 + 0.98 * pow(1.0 - clamp(dot(H, v_bak), 0.0, 1.0), 5.0);
			float h4 = H.y * H.y; h4 *= h4;
			float kn = 4.0 * h4 * (max(v_bak.y, 0.16) + 0.45 * v_su.z + 0.02);
			float yk = 1.0 + zd * zd / (st * 2.4);                                    // enine yumuşak kuyruk: kenar düz bir sütun gibi kesilmez
			float yb = 1.0 + zb * zb / (sb * 2.4);                                      // boyuna da: yol birden bitmez, tek tek pırıltıya çözülür
			float pr = fh / (yk * yk * yb * yb * 6.2832 * st) / kn * gunes_yolu;
			float pay = pr / (pr + 0.24), pay0 = pay;
			pay += v_su.w * v_yol.y * mix(0.30, 0.0, v_sik.z) * mix(0.35, 1.35, smoothstep(0.0, 0.35, v_yol.z)) * exp(-0.5 * dot(zh, zh) / (st * mix(8.0, 15.0, v_yol.z))) * (1.0 - pay);      // yolun dışında öbek öbek seyrek ışıltı
			if (LIGHT_IS_DIRECTIONAL) { pay += v_su.w * 0.135 * smoothstep(0.10, 0.80, dot(-vh, normalize(L.xz + vec2(1e-5)))) * mix(0.30, 1.0, v_yol.y) * smoothstep(0.10, 0.45, v_yol.z) * (1.0 - v_sik.z) * (1.0 - pay); }      // yolun uzağında, güneş tarafında tek tük pul
			float gyan = LIGHT_IS_DIRECTIONAL ? v_su.w * smoothstep(0.25, 1.0, dot(-vh, normalize(L.xz + vec2(1e-5)))) * smoothstep(0.15, 0.75, v_yol.z) * (1.0 - v_sik.z) * smoothstep(0.35, 0.75, L.y) : 0.0;
			float t = 1.0 - pay * mix(0.60, mix(0.76, 0.52, smoothstep(0.10, 0.30, v_bak.y)), v_yol.z) * v_sik.x * (1.0 + 0.24 * v_yol.z * (1.0 - v_yol.z) * (LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0)), n = v_su.y;      // öbek öbek sıklaşır, seyrelir
			float b1 = clamp((n - t + 0.05) / (1.0 - t + mix(0.03, 0.10, v_yol.z) + 0.22 * v_sik.z), 0.0, 1.0);                 // pulun kenarı sönük, yalnız ortası parlak: her pırıltı ayrı güçte
			float zem_ = pay0 * mix(1.0, pay0 * 1.5, v_sik.z) * mix(mix(0.060, 0.070, v_yol.z), 0.085, v_sik.z) * v_sik.y * mix(0.75 + 0.5 * v_su.y, 1.0, v_sik.z) * smoothstep(0.0, 0.10, pay) * mix(mix(0.30, 1.0, smoothstep(0.02, 0.50, pay)), 1.0, v_sik.z) * mix(0.90, 1.0, v_yol.z) + gyan * 0.040 * (0.35 + 1.3 * v_su.y) * mix(0.6, 1.2, v_yol.y);      // zemin: pulların altındaki yumuşak parlama
			float par = ( mix(1.0, mix(0.66, 0.42, smoothstep(0.35, 0.95, v_yol.z)) * smoothstep(0.10, 0.55, pay), v_sik.z) * mix(b1 * b1 * (0.34 + 0.85 * b1 * b1), mix(smoothstep(0.0, 0.40, b1) * 0.34 + b1 * b1 * 1.15, b1 * (0.26 + 0.80 * b1 * b1), v_sik.z), v_yol.z)) * smoothstep(0.0, 0.10, pay) * mix(0.30, 1.0, smoothstep(0.02, 0.50, pay)) * mix(0.90, 1.0, v_yol.z) * mix(yol_yakin, 1.0, smoothstep(0.0, 0.10, v_yol.z));
			// iki kademeli yumuşak tavan: çekirdek açık altın, kenar ışığın kendi renginde
			const vec3 tv = vec3(0.86, 0.74, 0.60);
			vec3 px = isik / PI * yol_tavan * (par * mix(vec3(1.0), vec3(1.04, 1.0, 0.88), v_sik.z) + zem_ * mix(vec3(1.0), vec3(0.80, 1.0, 0.96), v_sik.z));
			SPECULAR_LIGHT += tv * (1.0 - exp(-px / tv)) * (1.0 - v_kopuk * 0.8);
		}
	}
	if (gunes_golgeli > 0.5 && LIGHT_IS_DIRECTIONAL) {
		vec3 g = is_a * DIFFUSE_LIGHT + SPECULAR_LIGHT;
		DIFFUSE_LIGHT = vec3(0.0);
		SPECULAR_LIGHT = max(ekran_ters(ekran(is_l + g) - ekran(is_l)), vec3(0.0));
	}
}
