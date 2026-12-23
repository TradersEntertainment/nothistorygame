// ZEMİN 3B (P10): oyunun bütün açık hava zemini. zemin.gdshader'ın YERİNE geçer: uniform adları, köşe rengi ipucu, aşınma maskesi
// (R yol, G çamur, B is, A temas), yöre paletleri, su_y kıyısı, kar ve `yama` türevi (YAMA_KENAR satırı) aynen çalışır.
// Köşe rengi yalnız İPUCU: yeşil → ot, sarımsı zeytin → kuru ot, kahve → toprak, açık bej → kum/yol, gri → taş.
//
// UZAKLIK KATLARI                                                         doku okuması
//   0–62 m    2 katman (en ağır iki; yükseklikle taneli geçiş), baskını iki dönük örnekle; O, Q, W, aşınma, makro_b   ≤ 14
//   62 m +    katman okunmaz (katman ortalaması); O 2, Q 1, makro 2, aşınma 1                                        ≤ 6
// Renk uzayı (sınandı, deneme/sina_renk.gd): Compatibility'de uniform, doku ve köşe rengi HAM sRGB gelir, ALBEDO/EMISSION sRGB beklenir.
//   Burada bütün hesap doğrusal: girişte dog(), çıkışta cik().
// IŞIK (KARAR 2): isik_var = 1 iken duvarlarla (dis_isik) aynı: üç renkli ortam + sRGB'de doğru güneş toplamı. isik_var = 0 (kimse
//   bağlamadıysa) motorun kendi ortam ışığı kullanılır: gece/gündüz yine doğru kalır.
shader_type spatial;
// Kaynak: mstrbought wip/ist3d-p10 + tools/ist3d/ortak_al.py (elle değiştirilmez)
render_mode cull_back;

uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asinma : hint_default_black, filter_linear, repeat_disable;
uniform vec4 asinma_alan = vec4(0.0, 0.0, 1.0, 1.0);    // x0, z0, genişlik, derinlik (dünya m)
uniform float asinma_acik = 0.0;
uniform float asinma_yerel = 0.0;   // 1: maske ağın kendi uzayında

uniform vec4 c_ot : source_color = vec4(0.49, 0.54, 0.35, 1.0);
uniform vec4 c_ot2 : source_color = vec4(0.41, 0.47, 0.29, 1.0);
uniform vec4 c_kuru : source_color = vec4(0.65, 0.60, 0.41, 1.0);
uniform vec4 c_toprak : source_color = vec4(0.54, 0.43, 0.31, 1.0);
uniform vec4 c_camur : source_color = vec4(0.31, 0.25, 0.20, 1.0);
uniform vec4 c_cakil : source_color = vec4(0.58, 0.55, 0.49, 1.0);
uniform vec4 c_kum : source_color = vec4(0.73, 0.66, 0.53, 1.0);
uniform vec4 c_kaya : source_color = vec4(0.52, 0.49, 0.44, 1.0);
uniform float kuruluk = 0.38;       // 0 sulak çayır … 1 kurak
uniform float cignenme = 0.0;       // genel çiğnenmişlik (ordugâh, kuşatma alanı)
uniform float ot_carpan = 1.0;      // otun üst sınırı (sokak: seyrek ot)
uniform float ipucu_guc = 1.0;      // köşe renginin toprak/kum tonunu ne kadar koruduğu (0: yalnız palet)
uniform float su_y = -10000.0;      // su yüzeyi (ağın kendi uzayında y); kıyı bantları
uniform float kar = 0.0;            // karla örtü
uniform float olcek = 1.0;          // desen ölçeği (1 = dünya metresi)
uniform vec4 ipucu : source_color = vec4(1.0);   // köşe rengi olmayan ağlar için ipucu (köşe rengiyle çarpılır)
uniform vec2 yama_boyut = vec2(1.0);
uniform float yama_kenar = 2.0;
uniform sampler2DArray d_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray d_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float doku_var = 0.0;
uniform float doku_guc = 0.85;
uniform float doku_kabartma = 0.9;

// ---- yeni (varsayılanları güvenli: bağlanmamış oyun da doğru çizer)
uniform float doku_yeni = 0.0;      // 1: d_renk = zemin3d_renk (9 katman, A yükseklik), d_normal = zemin3d_normal (R,G); örtme yükseklikten, pürüz katmandan
uniform sampler2D makro_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // A,G normal, R oyuk, B örtme
uniform sampler2D makro_b : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;   // R kuruluk, G patika, B çalı, A toprak
uniform float makro_var = 0.0;
uniform float makro_m = 640.0;      // makro haritanın dünya boyu
uniform float makro_kivrim = 0.95;  // yamaç kıvrımının gücü
uniform float cali = 1.0;           // uzak çalı/koru öbekleri (0: yok)
uniform float patika = 1.0;         // uzak yamaçta patika izleri
uniform float islak = 0.0;          // yağmur (GUN tablosu: firtina 0,8)
uniform float alfa_ciplak = 0.0;    // 1: köşe alfası çıplaklık ipucu (v2 dünyası)
uniform float ot_soluk = 0.0;
uniform float bitki_var = 0.0;      // 1: yakına gerçek 3B ot serpilmiş (P9); otu o taşır, zemin otun altında topraklı kalır. 0: otu zemin çizer (eski sahneler)
uniform vec4 duvar = vec4(0.0);     // birikintide yansıyacak duvar: xy dünya xz'de dışa bakan birim normal, z düzlemin uzaklığı, w tepe yüksekliği (dünya y); w = 0 yok
uniform vec4 duvar_renk : source_color = vec4(0.66, 0.58, 0.44, 1.0);
uniform vec2 duvar_uc = vec2(-1e6, 1e6);      // duvarın iki ucu: dot(xz, vec2(-duvar.y, duvar.x)) aralığı; varsayılan sonsuz duvar
uniform vec2 duvar_serit = vec2(0.0);      // tuğla kuşağı: x ortası (dünya y), y yarım kalınlığı; 0 yok
uniform vec3 gok = vec3(0.30, 0.40, 0.58);      // doğrusal ışınım (dis_isik ile aynı adlar)
uniform vec3 ufuk = vec3(0.44, 0.46, 0.48);
uniform vec3 zemin = vec3(0.30, 0.26, 0.20);
uniform vec3 gunes = vec3(0.0);     // güneşe doğru birim yön (dünya); 0: uzak çalı gölgesi çizilmez
uniform float poz = 1.0;
uniform vec3 gunes_carpan = vec3(1.0);
uniform float cakil_pay = 0.75;      // serpme çakıl öbeğinin üst sınırı (şehirde kısık)
uniform float son = 1.0;
uniform float golgeli = 1.0;
uniform float isik_var = 0.0;       // 1: ortam ışığı yukarıdaki üç renkten; 0: motorun ortam ışığı
uniform int ayikla = 0;             // 1 katman no, 2 ağırlık, 3 normal, 4 örtme, 5 ıslaklık, 6 ufuk ve çalı

varying vec3 wpos;
varying vec3 wnor;
varying float ly;
varying vec2 lxz;
varying vec3 ger;        // arazi3d ağında gerçek eğim (dy/dx, dy/dz), z = 1; başka ağda 0
varying vec3 is_l;       // ortam (doğrusal)
varying vec3 al_l;       // yansıtma (doğrusal)
varying vec3 dg_l;       // x: güneş kapanması (uzak çalı gölgesi × örtme), y: ot payı (ışık geçirme), z: parlama payı

//KATMAN_SABIT> arac/paketle.py yazar
const vec3 KT_ORT[9] = vec3[9](vec3(0.3727, 0.3530, 0.2155), vec3(0.4870, 0.4094, 0.2788), vec3(0.4762, 0.3717, 0.2564), vec3(0.2765, 0.2234, 0.1682), vec3(0.5673, 0.5242, 0.4551), vec3(0.5483, 0.5126, 0.4412), vec3(0.6843, 0.6102, 0.4815), vec3(0.5415, 0.4439, 0.3081), vec3(0.4844, 0.3906, 0.2788));
const float KT_M[9] = float[9](2.00, 2.00, 2.50, 3.00, 2.00, 4.00, 3.00, 2.50, 2.50);
const float KT_H[9] = float[9](0.464, 0.469, 0.437, 0.302, 0.411, 0.603, 0.509, 0.448, 0.433);
const vec2 KT_AO[9] = vec2[9](vec2(0.669, 0.028), vec2(0.696, 0.081), vec2(0.595, 0.472), vec2(0.937, 0.015), vec2(0.418, 0.743), vec2(0.265, 0.850), vec2(0.946, 0.022), vec2(0.682, 0.359), vec2(0.531, 0.568));
const float KT_PZ[9] = float[9](0.86, 0.90, 0.95, 0.72, 0.78, 0.88, 0.92, 0.92, 0.95);
//<KATMAN_SABIT
// eski doku dizisi (7 katman) bağlıysa
const vec3 DK_ORT[7] = vec3[7](vec3(0.349, 0.601, 0.171), vec3(0.643, 0.534, 0.246), vec3(0.532, 0.375, 0.223),
	vec3(0.237, 0.198, 0.166), vec3(0.573, 0.533, 0.479), vec3(0.574, 0.564, 0.534), vec3(0.883, 0.747, 0.458));
const int DK_NO[9] = int[9](0, 1, 2, 3, 4, 5, 6, 4, 2);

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
float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// tek ölçekli ve iki ölçekli gürültü (CPU'daki Zemin._n2 ile aynı alan: yer örtüsü otu otlu yere denk gelir)
vec2 dondur(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
vec4 g1(vec2 p, vec2 dx, vec2 dy, float s) { return textureGrad(gurultu, p / s, dx / s, dy / s); }
vec2 g2(vec2 p, vec2 dx, vec2 dy, float s, float a) { return textureGrad(gurultu, dondur(p, a) / s + 0.37, dondur(dx, a) / s, dondur(dy, a) / s).gr; }

float hash1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
vec3 hash3(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
float vgur(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

// TOPRAK TANESİ: her hücrede kendi boyu, tonu ve eğimi olan köşeli bir kırıntı; iki tane arası dar, koyu çukur. Kıyısı keskindir: değer gürültüsü
// yakında bulanık benek oluyordu. pay: kırıntı oranı (kalanı düz ince toprak). Doku okumaz. Döner: xy eğim, z ton (−1…1), w çukur (0–1)
vec4 taneler(vec2 p, float h, float px, float pay) {
	vec2 q = p / h;
	q += (vec2(vgur(q * 0.37 + 5.0), vgur(q * 0.37 + 45.0)) - 0.5) * 1.5;      // hücre sırası bükülür: örgü gibi dizilmez
	vec2 k = floor(q - 0.5);
	float e1 = 9.0;
	float e2 = 9.0;
	vec3 kim = vec3(0.5);
	vec2 dd = vec2(0.0);
	for (int j = 0; j < 4; j++) {
		vec2 g = k + vec2(float(j & 1), float(j >> 1));
		vec3 r = hash3(g + h * 977.0);
		vec2 d = q - (g + 0.5 + (r.xy - 0.5) * 0.78);
		float a = r.z * 6.2832;
		vec2 b = vec2(d.x * cos(a) + d.y * sin(a), (d.y * cos(a) - d.x * sin(a)) * 1.25);      // dönük, hafif uzun
		float m = (mix(length(b), max(abs(b.x), abs(b.y)) * 1.12, 0.55)) * (0.80 + 0.55 * fract(r.z * 7.3));      // köşeli ve boy boy
		if (m < e1) { e2 = e1; e1 = m; kim = r; dd = d; } else if (m < e2) { e2 = m; }
	}
	float ay = px / h;
	float var_ = step(fract(kim.x * 5.7 + kim.y * 3.3), pay);
	float cu = (1.0 - smoothstep(0.05, 0.13 + ay * 0.7, e2 - e1)) * mix(0.06, 1.0, var_);
	vec2 eg = dd * (1.2 + 1.1 * e1) * mix(0.10, 1.0, var_) + (kim.xy - 0.5) * mix(0.16, 0.95, var_);
	return vec4(eg, (fract(kim.z * 13.1) * 2.0 - 1.0) * mix(0.30, 1.0, var_), cu);
}

// TEPEDEN BAKIŞ ÖBEĞİ: yukarıdan görülen ot öbeği, çalı dibi, taş. Kenarı kırık disk; güneşe bakan yanı açık, öbür yanında kısa gölge. Doku okumaz.
// Döner: x kaplama, y ışık (0–1), z kimlik, w gölge
// KURUYAN ÇAMUR LEVHASI: x kenara uzaklık (hücre boyu), yzw levhanın kimliği; kn komşu levhaya bakan yön. Doku okumaz.
vec4 levha(vec2 q, out vec2 kn) {
	vec2 qi = floor(q);
	float e1 = 9.0;
	float e2 = 9.0;
	vec3 kim = vec3(0.5);
	vec2 y1 = vec2(0.0);
	vec2 y2 = vec2(1.0, 0.0);
	for (int j = 0; j < 9; j++) {
		vec2 g = qi + vec2(float(j % 3) - 1.0, float(j / 3) - 1.0);
		vec3 r = hash3(g + 907.0);
		vec2 d = g + 0.05 + r.xy * 0.90 - q;
		float m = dot(d, d);
		if (m < e1) { e2 = e1; y2 = y1; e1 = m; y1 = d; kim = r; } else if (m < e2) { e2 = m; y2 = d; }
	}
	kn = normalize(y2 - y1 + 1e-4);
	return vec4(sqrt(e2) - sqrt(e1), kim);
}

// ÇATLAK: çizgi değil, derinliği olan yarık. ed levhanın kıyısına uzaklık (m), en yarım en (m), kn komşu levhaya yön, v bakışın yerdeki yönü (kameradan öteye),
// eg bakışın eğimi (düşey / yatay), gs güneşe yön, pt pikselin çatlağa dik izi. Döner: x kaplama, y görülen duvarın ışığı (0–1). Doku okumaz.
vec2 yarik(float ed, float en, vec2 kn, vec2 v, float eg, vec3 gs, float pt) {
	float ort = (1.0 - smoothstep(en, en + 0.0015 + pt, ed)) * clamp(en * 2.0 / (pt + 0.0015), 0.0, 1.0);
	float c = dot(v, kn);
	float der = min(max(c > 0.0 ? ed + en : en - ed, 0.0) / max(abs(c), 0.08) * eg, 0.07);      // bakış karşı duvara bu derinlikte değer
	float gd = dot(c > 0.0 ? -kn : kn, gs.xz);      // > 0: görülen duvar güneşe dönük
	float isk = gd > 0.02 ? 1.0 - smoothstep(0.5, 1.3, der * gd / max(2.0 * en * gs.y, 1e-4)) : 0.0;      // güneş duvarın bu derinliğine iner mi
	return vec2(ort, exp(-der / 0.024) * mix(0.50, 1.0, isk));
}

// DURGUN SU: yansıyan gök (keskin kenarlı bulut) ve ufukta duran ot silüeti. yon: yansıyan ışın, sil 1 = çevrede ot var. Doku okumaz.
vec3 yansi_gok(vec3 yon, vec2 p, vec3 otr, float sil) {
	float yt = max(length(yon.xz), 1e-3);
	vec2 d = yon.xz / yt;
	float el = yon.y / yt + ((vgur(p * 2.7 + 401.0) - 0.5) * 0.016 + (vgur(p * 9.0 + 431.0) - 0.5) * 0.007) * clamp(yon.y / yt * 9.0, 0.25, 2.0);
	vec3 g = mix(mix(ufuk, gok, 0.42) * vec3(0.96, 1.06, 1.05), gok * vec3(0.95, 1.03, 1.03), clamp(el * 1.1, 0.0, 0.9));
	vec2 q = yon.xz / (max(yon.y, 0.0) + 0.12) * 1.35 + (vec2(vgur(p * 2.3 + 401.0), vgur(p * 2.3 + 431.0)) - 0.5) * 0.10;
	float b = vgur(q + 11.0) * 0.56 + vgur(q * 2.7 + 31.0) * 0.28 + vgur(q * 6.1 + 51.0) * 0.16;
	g = mix(g, (ufuk * 0.8 + gok * 0.2) * mix(1.25, 1.95, smoothstep(0.52, 0.72, b)), smoothstep(mix(0.40, 0.57, sil), mix(0.74, 0.65, sil), b) * mix(0.55, 0.80, sil));
	if (sil > 0.0) {      // karşı kıyının otu: alçak, kırık saçak; suyun çoğu göğü gösterir
		float hz = 0.004 + 0.020 * vgur(d * 6.0 + 7.0) + 0.018 * vgur(d * 19.0 + 17.0) + 0.045 * vgur(d * 60.0 + 27.0) * vgur(d * 23.0 + 37.0);      // ufuktaki alçak saçak; kıyıdaki ot birikintide kıyıya uzaklıkla ayrıca çizilir
		vec3 o = otr * (ortam(0.4) + ufuk * 0.9) * (0.40 + 0.75 * vgur(vec2(dot(d, vec2(37.0, 53.0)), el * 40.0)) + 0.60 * vgur(vec2(dot(d, vec2(97.0, -71.0)), el * 25.0))) * mix(vec3(1.0), vec3(1.45, 1.22, 0.80), smoothstep(0.5, 0.7, vgur(d * 9.0 + 71.0)));
		g = mix(o, g, mix(1.0, smoothstep(hz - 0.012 - 0.12 * hz, hz + 0.012 + 0.12 * hz, el), sil));
	}
	return g;
}
vec4 tepe_obek(vec2 p, float h, float yog, vec2 gy, float px, float ot, vec3 bk) {      // ot: 1 yaprak yaprak ışınsal tutam, 0 taş; bk: xy bakışın yerdeki yönü, z eğiklik. Dik duran tutam eğik bakışta da yuvarlak görünür, yassı disk gibi sürülmez
	px *= 0.40;      // en büyük izdüşüm değil, ortalamaya yakın: kenar gereğinden yumuşak olmasın
	vec2 k = floor(p / h - 0.5);
	vec4 o = vec4(0.0);
	for (int j = 0; j < 4; j++) {
		vec2 c = k + vec2(float(j & 1), float(j >> 1));
		vec3 r = hash3(c + h * 13.0);
		if (r.x > yog) { continue; }
		float R = h * (0.11 + 0.38 * r.z * r.z + 0.08 * smoothstep(0.0, 0.25, yog - r.x));
		vec2 d = p - (c + 0.5 + (vec2(r.y, fract(r.z * 7.7)) - 0.5) * 0.62) * h;
		float ek_ = sqrt(clamp(bk.z, 0.35, 1.0));
		float yn_ = dot(d, bk.xy);
		d = (d - bk.xy * yn_) / ek_ + bk.xy * yn_ * ek_;
		vec2 pk_ = c * h + d;
		float kr = (vgur(pk_ * 1.7 / h + r.x * 53.0) - 0.5) * 1.15 + (vgur(pk_ * 4.9 / h + r.y * 53.0) - 0.5) * 0.85;
		float uz = length(d) / R;
		vec2 dn = d / max(length(d), 1e-4);
		float yp = (vgur(dn * 2.9 + r.xy * 53.0) - 0.5) * 0.9 + (vgur(dn * 6.7 + r.yz * 91.0) - 0.5) * 0.9;      // merkezden çevreye uzanan yaprak demetleri
		kr = mix(kr, kr * 0.35 + yp * smoothstep(0.15, 0.80, uz) * (1.0 - smoothstep(0.25, 0.70, px / R)), ot);
		float e = uz + kr;
		float w = min(px / R + 0.05, 0.9);
		o.w = max(o.w, smoothstep(1.18, 0.75, length(d + gy * R * 0.55) / R + kr));
		float ka = smoothstep(1.0 + w, 1.0 - w, e);
		if (ka > o.x) { o.x = ka; o.y = clamp(0.5 + 0.5 * dot(d, gy) / R + mix(kr * 0.45, yp * 0.85, ot) - 0.22 * (1.0 - bk.z) * dot(d, bk.xy) / R, 0.0, 1.0); o.z = fract(r.x * 5.3 + r.y * 3.1); }
	}
	return o;
}
// UZAK ÖBEK: hücre başına bir yarım küre (çalı, ot öbeği). Bakış ışını küreyle gerçekten kesiştirilir; düz lekeden farkı, eğik bakışta da
// ayakta durması ve güneşi tepesinden almasıdır. Doku okumaz. Döner: xyz normal, w kaplama (0–1). boy: x yarıçap, y yükseklik (m)
vec4 obekler(vec3 P, vec3 V, vec2 egm, vec3 tepe, float hucre, vec2 boy, float yog, float pik, int ns, out vec2 dip) {
	// arama: ışının zemindeki izi üstünde kalan HER hücre sırayla gezilir (atlanan hücre çalıdan köşeli parça koparıyordu);
	// her öbek kendi hücresine sığar, bu yüzden komşu hücreye bakmak gerekmez
	vec4 o = vec4(0.0, 1.0, 0.0, 0.0);
	dip = vec2(0.0);
	float en_t = 0.0;
	float vy = max(V.y - dot(egm, V.xz), 0.04);                         // yüzeye göre yükselme
	float vh = max(length(V.xz), 1e-3);
	vec2 yv = V.xz / vh;
	bool ufak = hucre < 0.8;
	float mes = boy.y * (hucre > 6.0 ? 2.7 : 1.9) * vh / vy / hucre;      // ışının en yüksek öbeği aştığı yer (hücre)
	vec2 g0 = P.xz / hucre;
	vec2 c = floor(g0);
	vec2 yon = vec2(yv.x < 0.0 ? -1.0 : 1.0, yv.y < 0.0 ? -1.0 : 1.0);
	vec2 ters = 1.0 / max(abs(yv), vec2(1e-4));
	vec2 sinir = (yon * (c + 0.5 - g0) + 0.5) * ters;      // sonraki hücre sınırına uzaklık
	vec3 Xs = vec3(0.0);
	vec3 Rs = vec3(1.0);
	float sd = 0.0;
	float pm = sqrt(pik / (hucre > 4.0 ? 0.3 : 0.6)) * 0.62;      // pikselin zemindeki boyu (m)
	float inc = 1.0;
	int na = ns + ns / 2;
	for (int j = 0; j < na; j++) {
		if (j > 0) {
			if (min(sinir.x, sinir.y) > mes) { break; }
			if (sinir.x < sinir.y) { c.x += yon.x; sinir.x += ters.x; } else { c.y += yon.y; sinir.y += ters.y; }
		}
		vec3 r = hash3(c);
		float ko = hucre > 4.0 ? smoothstep(0.40, 0.62, vgur(c * 0.25 + 3.7) * 0.62 + vgur(c * 0.075 + 21.0) * 0.38) : smoothstep(0.34, 0.66, vgur(c * 0.11 + 3.7));      // öbeklenme: hücrenin kendi yerinde (zemin noktasında değil)
		float b = smoothstep(r.x, r.x + 0.3, yog * (hucre > 4.0 ? 0.36 + 0.98 * ko : 0.60 + 0.70 * ko));
		if (b <= 0.02) { continue; }
		b *= hucre < 0.2 ? 0.44 + 0.58 * r.z * r.z + 0.10 * r.y : hucre > 6.0 ? 0.20 + 1.55 * r.z * r.z * r.z * r.z + 0.16 * r.y : 0.34 + 0.86 * r.z * r.z + 0.12 * r.y;
		vec3 R = vec3(boy.x * b, boy.y * b * (0.8 + 0.4 * r.y), boy.x * b);
		if (hucre > 4.0) { R *= mix(1.0, 0.62, smoothstep(0.30, 0.50, vy)); }
		if (ufak) { R.xz *= min(1.0, 0.28 * hucre / R.x) * vec2(0.80 + 0.4 * r.z, 1.12 - 0.4 * r.y); }
		if (hucre < 0.2) { R = vec3(boy.x * b, boy.y * b * (0.72 + 0.5 * r.y), boy.x * b); R *= min(1.0, 0.40 * hucre / R.x); R.z *= 0.60 + 0.40 * fract(r.z * 9.7); }
		if (!ufak) { R *= min(1.0, 0.46 * hucre / R.x); }
		float pay_ = 0.5 - max(R.x, R.z) / hucre;      // öbeğin hücre içinde oynayabileceği yer
		vec2 kay_ = (vec2(r.y, fract(r.z * 7.7)) - 0.5) * 2.0 * min(pay_, hucre < 0.2 ? 0.42 : ufak ? 0.21 : 0.36);
		vec2 m = (c + 0.5 + kay_) * hucre;
		vec2 d2 = m - P.xz;
		if (tepe.y > 1e-5) {      // tepe: (ufk, eğrilik). Öbeğin dibinden tepe çizgisine kalan zemin; sığmıyorsa çizilmez, yoksa üstü düz kesilirdi
			float ub = max(tepe.x + tepe.y * dot(d2, yv), 0.0);
			float sg = smoothstep(0.9, 1.5, ub * ub / (2.0 * tepe.y) / (R.y * 1.18)) * smoothstep(0.045, 0.075, ub);
			if (sg <= 0.02) { continue; }
			R *= sg;
		}
		float boyu_ = dot(d2, yv);      // zeminin bakış yönündeki eğriliği: sırta yaklaşan yamaçta öbek havaya kalkıp sütuna uzuyordu
		vec3 M = vec3(m.x, P.y + dot(egm, d2) + tepe.z * boyu_ * boyu_ + R.y * (hucre < 0.2 ? -0.08 - 0.34 * fract(r.z * 23.0) : 0.18), m.y);
		vec3 q = P - M;
		vec3 d = V;
		vec2 dn_ = vec2(1.0, 0.0);
		if (hucre < 0.2) { dn_ = vec2(cos(r.y * 41.0), sin(r.y * 41.0)); q.xz = vec2(dn_.x * q.x - dn_.y * q.z, dn_.y * q.x + dn_.x * q.z); d.xz = vec2(dn_.x * d.x - dn_.y * d.z, dn_.y * d.x + dn_.x * d.z); }
		q /= R;
		d /= R;
		float e = length(d2) / min(R.x * (ufak ? 1.45 : 1.7), (0.5 - max(abs(kay_.x), abs(kay_.y))) * hucre);      // dip gölgesi de hücrede kalır
		dip.x = max(dip.x, (1.0 - smoothstep(0.35, 1.0, e)) * smoothstep(0.1, 0.4, b));
		float a = dot(d, d);
		float k = dot(q, d);
		float dis = k * k - a * (dot(q, q) - 1.0);
		if (dis <= 0.0) { continue; }
		float t = (-k + sqrt(dis)) / a;
		if (t <= en_t) { continue; }
		vec3 X = q + d * t;
		float pr = vgur(X.xz * (hucre < 0.8 ? 4.6 : 3.1) + c * 5.0 + X.y * 2.3);              // yaprak öbeği: kenar ve yüz pürüzü
		float pr_ = pm / R.x;      // piksel / öbek yarıçapı
		float ic_ = 1.0 - smoothstep(0.05, 0.24, pr_);
		pr = mix(0.62, pr, hucre < 0.8 ? 1.0 : ic_);
		float kp = smoothstep(0.0, max((hucre > 4.0 ? 0.05 : hucre < 0.16 ? 0.07 : 0.16) + pik, hucre < 0.8 ? 0.0 : min(2.2 * pr_, 0.75)), dis / a * (1.0 + (pr - 0.5) * 0.8) - (1.0 - pr) * (hucre > 4.0 ? 0.34 * ic_ + 0.06 : hucre < 0.16 ? 0.10 : hucre < 0.8 ? 0.30 : 0.16));      // taşta küçük: büyükken güneş alan arka kenarı kırpıp koyu kırıntı bırakıyordu
		if (kp <= 0.0) { continue; }
		en_t = t;
		dip.y = fract(r.x * 5.3 + r.y * 3.1);
		if (hucre < 0.2 && fract(r.z * 31.0) < 0.42) { X = mix(X, normalize(floor(X * 1.45 + r) + 0.5 - r * 0.4), 0.26); }      // kırık taş: yüzü düz kesikli
		vec3 n = normalize(X / R + (vec3(pr, vgur(X.zy * 3.7 + 9.0), vgur(X.xy * 3.3 + 4.0)) - 0.5) * (hucre > 4.0 ? 2.4 : hucre < 0.8 ? 0.34 : 1.1) / R.x);
		if (hucre < 0.2) { n.xz = vec2(dn_.x * n.x + dn_.y * n.z, -dn_.y * n.x + dn_.x * n.z); }
		o = vec4(n, max(o.w, kp));
		Xs = X; Rs = R; sd = r.x * 37.0 + r.y * 91.0; inc = ic_;
	}
	if (hucre > 4.0 && o.w > 0.0) {      // iri çalı tek yumru değil: 6–10 yaprak topu. Her topun güneşe bakan yüzü ayrı ışır, topların arası karanlıktır (normalin boyu kısalır)
		vec3 g = Xs * vec3(2.7, 2.3, 2.7) + sd;
		vec3 gi = floor(g - 0.5);
		float e1 = 9.0;
		float e2 = 9.0;
		vec3 nn = vec3(0.0, 1.0, 0.0);
		for (int i = 0; i < 8; i++) {
			vec3 h_ = gi + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
			vec3 d = g - h_ - 0.5 - (hash3(h_.xz + h_.y * vec2(17.3, 31.7)) - 0.5) * 0.75;
			float k = dot(d, d);
			if (k < e1) { e2 = e1; e1 = k; nn = d; } else if (k < e2) { e2 = k; }
		}
		vec3 nt = normalize(nn / max(sqrt(e1), 0.05) * 1.15 + normalize(Xs / Rs) * 0.75 + vec3(0.0, 0.15, 0.0) + (vec3(vgur(Xs.xz * 9.0 + sd), vgur(Xs.zy * 9.0 + sd), vgur(Xs.yx * 9.0 + sd)) - 0.5) * 1.5);
		nt = normalize(mix(normalize(Xs / Rs), nt, inc));
		o.xyz = nt * mix(1.0, mix(mix(0.44, 0.78, smoothstep(0.16, 0.36, vy)), 1.0, smoothstep(0.02, 0.22, sqrt(e2) - sqrt(e1)) * smoothstep(-0.75, 0.10, Xs.y)), inc);
	}
	return o;
}
float obek_golge(vec3 P, vec3 L, vec2 egm, float hucre, vec2 boy, float yog) { vec2 d; vec4 o = obekler(P, L, egm, vec3(1.0, 0.0, 0.0), hucre, boy, yog, 0.0, 4, d); return o.w; }

// YATIK ÇAYIR: ayakta duran ot sıraları. Yüzeye çok yatık bakışta (göz hizası, 25 m ve ötesi) zemin deseni yatay sürmeye ezilir; burada ışın,
// bakışa dik sıraları teker teker geçer ve ot boyunun altında kaldığı ilk sırayı görür. Doku okumaz. Döner: x ton, y otun neresi (0 dip … 1 uç), z gürlük, w kaplama
vec4 siralar(vec3 P, vec3 V, vec2 b, float vyz, float px, float hm) {
	vec4 o = vec4(0.0);
	float s0 = dot(P.xz, b);
	float u0 = -P.x * b.y + P.z * b.x;
	float db = dot(V.xz, b);
	float sg = db > 0.0 ? 1.0 : -1.0;
	float R = 0.9 * exp2(clamp(ceil(log2(hm / max(vyz, 0.012) / 8.0 / 0.9)), -1.0, 3.0));      // sıra aralığı ikişer katlanır; seyrek dizinin sıraları sık dizininkilerle aynı yerdedir
	float k0 = sg > 0.0 ? ceil(s0 / R) : floor(s0 / R);
	float uv_ = -V.x * b.y + V.z * b.x;
	float sb = 1.0 - smoothstep(0.02, 0.055, px);
	for (int i = 0; i < 9; i++) {
		float s = (k0 + sg * float(i)) * R;
		float t = (s - s0) / db;
		float y = vyz * t;
		if (y > hm) { break; }
		float u = u0 + uv_ * t;
		float gu = smoothstep(0.34, 0.62, vgur(vec2(u, s) / 6.0 + 7.0) * 0.6 + vgur(vec2(u, s) / 1.9 + 37.0) * 0.4);
		float H = hm * (0.10 + 0.90 * gu) * (0.30 + 0.70 * vgur(vec2(u / 0.42, s * 3.1)));
		H *= 1.0 - 0.45 * sb * vgur(vec2(u / 0.050, s * 7.3));
		float kp = smoothstep(-px * 0.8, px * 0.8, H - y) * smoothstep(0.03, 0.07, H);
		if (kp > 0.0) { o = mix(o, vec4(vgur(vec2(u / 0.9 + 80.0, s * 1.7)), clamp(y / max(H, 0.02), 0.0, 1.0), gu, 1.0), kp); }
	}
	return o;
}

// YANDAN İZDÜŞÜM: yatık bakışta xz gürültüsü yatay çizgiye ezilir; uzak yamaçta desen yamaca yandan yansıtılır (doku okumaz)
float yangur(vec4 P, vec2 ag_, float s) { return ag_.y * vgur(P.xz / s) + ag_.x * vgur(vec2(P.y + 41.0, P.w) / s); }

// OYMA: yamaçtan aşağı akan oluk ve sırtlar (hücre başına, eğime dik yönde bir dalga; komşular yumuşak karışır). Doku okumaz.
// yon: eşyükselti boyunca birim yön. Döner: x yükseklik (−1 oluk … 1 sırt), yz eğimi (p biriminde)
vec3 oyma(vec2 p, vec2 yon) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec3 t = vec3(0.0);
	float w = 0.0;
	for (int a = -1; a <= 1; a++) {
		for (int b = -1; b <= 1; b++) {
			vec2 o = vec2(float(a), float(b));
			vec2 d = f - o - 0.5 - (hash3(i + o + 5.0).xy - 0.5) * 0.9;
			float k = exp(-dot(d, d) * 2.4);
			float m = dot(d, yon) * 6.2832;
			t += vec3(cos(m), -sin(m) * 6.2832 * yon) * k;
			w += k;
		}
	}
	return t / w;
}
// YAMAÇ OLUĞU: aynı dalga, bu kez (eş yükselti boyu × yükseklik) düzleminde. Oluklar tepeden dibe iner; yatık bakışta yatay çizgiye ezilmez.
// u: eş yükselti boyu (m), y: yükseklik (m), gl: yamacın eğimi. Döner: x değer, y dDeğer·genlik/du, z …/dy
vec3 oluk_yuz(float u, float y, float gl, float in3) {
	u += (vgur(vec2(u * 0.022 + 9.0, y * 0.050)) - 0.5) * 26.0 + (vgur(vec2(u * 0.07, y * 0.14 + 31.0)) - 0.5) * 7.0;
	vec3 e1 = oyma(vec2(u, y * 0.80) / 40.0, vec2(1.0, 0.0));
	return vec3(e1.x * 0.80, vec2(e1.y, 0.0) * (6.2 / 40.0));
}
// yol ve birikinti kesiti (m): çökük yatak, iki iz, kabarık kıyı
float yol_kesit(vec4 a, float gn) {      // gn: 1 geniş yol (iki iz maskenin içinden çıkar), 0 dar iz (maskenin kendisi izdir)
	float k = (a.r - 0.17) / 0.10;
	return -mix(0.115, 0.032, gn) * smoothstep(mix(0.40, 0.24, gn), mix(0.70, 0.85, gn), a.r) + 0.016 * exp(-k * k) - gn * 0.05 * smoothstep(0.46, 0.60, a.r) * (1.0 - smoothstep(0.70, 0.86, a.r)) - 0.14 * smoothstep(0.05, 0.75, a.g);
}

// KIRINTI: hücre başına en çok bir küçük taş/kesek; yalnız ilk birkaç metrede. Döner: xy eğim, z kaplama, w ton; dip: çevresindeki gölge
vec4 kirinti(vec2 p, float s, float yog, float pik, inout float dip) {
	vec2 q = p / s;
	vec2 i = floor(q);
	vec3 r = hash3(i + 11.0);
	if (r.x > yog) { return vec4(0.0); }
	vec3 r2 = hash3(i + 71.0);
	float R = 0.13 + 0.25 * r.y * r.y;
	vec2 d = q - i - 0.5 - (r2.xy - 0.5) * (1.0 - 2.6 * R);
	float ac = r2.z * 6.28;
	d = dondur(d, ac);
	d.y *= 1.0 + 0.8 * r.z;
	d += (vec2(vgur(q * 7.0), vgur(q * 7.0 + 33.0)) - 0.5) * R * 0.55;
	float e = length(d) / R;
	float yu = max(pik / (s * R), 0.10);
	dip = max(dip, (1.0 - smoothstep(0.9, 1.7, e)));
	float k = 1.0 - smoothstep(1.0 - yu, 1.0 + yu, e);
	vec2 eg = dondur(d / R, -ac) * 0.9 / sqrt(max(1.15 - e * e, 0.12));
	return vec4(eg, k, r.z);
}

// SAP: hücre başına bir yatık ot sapı ya da saman (gerçek boyda: 6–17 cm, 5–8 mm). 3 m'den bakınca doku sapları eriyip lekeye döner; bunlar okunur kalır.
// yog azalınca saplar tek tek seyrelir: yol kıyısı kesilmiş gibi durmaz. o: x kaplama, y rastgele, z sap boyunca; nr: enine eğim; gl_: gölge
void saplar(vec2 p, float s, float yb, float en, float yog, float pik, float th, vec2 gy, inout vec4 o, inout vec2 nr, inout float gl_) {
	vec2 q = p / s;
	vec2 ic = floor(q);
	float e0 = max(en, pik * 0.45);
	float kis = min(1.0, en / e0 * 1.15);
	for (int a = -1; a <= 1; a++) { for (int b = -1; b <= 1; b++) {
		vec2 c = ic + vec2(float(a), float(b));
		vec3 r = hash3(c + th);
		if (r.x > yog) { continue; }
		vec3 r2 = hash3(c + th + 91.0);
		float an = r2.z * 6.2832;
		vec2 u = vec2(cos(an), sin(an));
		vec2 v = vec2(-u.y, u.x);
		vec2 d = (q - c - 0.5 - (r2.xy - 0.5) * 0.9) * s;
		float yl = yb * (0.28 + 0.72 * r.y * r.y);
		float t = dot(d, u) / yl;
		float n = dot(d, v) - (r.z - 0.5) * 0.42 * yl * (1.0 - t * t);
		float e = e0 * (1.0 - 0.70 * smoothstep(-0.3, 1.0, t));
		float uc = 1.0 - smoothstep(0.92, 1.0 + pik / yl, abs(t));
		float k = (1.0 - smoothstep(e - pik * 0.35, e + pik * 0.65, abs(n))) * uc * kis;
		float ng = n + dot(gy, v) * en * 2.6;
		gl_ = max(gl_, (1.0 - smoothstep(e, e * 2.6 + pik, abs(ng))) * uc * kis);
		o = mix(o, vec4(1.0, fract(r.x * 37.0 + r2.x), t * 0.5 + 0.5, 0.0), k);
		nr = mix(nr, v * clamp(n / e, -1.0, 1.0), k);
	} }
}

// DERE YATAĞI (uzak yamaç): (eş yükselti boyu × yükseklik) düzleminde V kesitli ana yarık ve ona kılçık gibi inen yan yarıklar.
// Dibi çizgi gibi keskindir: bir yüzü güneş alır, öbürü gölgede kalır. Döner: x çıplak toprak, y dh/du, z dh/dy, w dip koyuluğu
vec4 yarik(float u, float y, float px) {
	vec4 o = vec4(0.0);
	float um = u + (vgur(vec2(y * 0.15 + 3.0, u * 0.012)) - 0.5) * 10.0 + (vgur(vec2(y * 0.50 + 40.0, u * 0.03)) - 0.5) * 3.0;
	float kr_ = (vgur(vec2(u / 1.1, y / 0.55)) - 0.5) * 0.75 + (vgur(vec2(u / 0.42 + 9.0, y / 0.24)) - 0.5) * 0.45;      // kıyı ufalanmış
	const float A = 26.0;
	float c = floor(um / A);
	vec3 r = hash3(vec2(c, 17.0));
	float var_ = step(r.y, 0.62);
	float d = um - (c + 0.30 + 0.40 * r.x) * A;
	float yt = 6.5 + 13.0 * r.z;      // yarığın başladığı yükseklik
	float in_ = 1.0 - smoothstep(yt - 3.0, yt, y + kr_);
	float asagi = clamp(1.0 - y / yt, 0.0, 1.0);
	float ge = (0.30 + 2.3 * asagi) * (0.6 + 0.6 * r.x) * (0.45 + 1.15 * vgur(vec2(y / 1.7 + 60.0, c * 5.0)));      // yarı en (m)
	float ad = abs(d);
	float sg = clamp(d / max(px * 0.8, 0.05), -1.0, 1.0);
	float ks = px / ge + 0.10;
	float ic = (1.0 - smoothstep(1.0 - ks, 1.0 + ks, ad / ge + kr_ * 0.95)) * in_ * var_;
	o.x = ic * (1.0 - 0.75 * smoothstep(0.62, 0.95, asagi));
	o.y = (sg * 0.85 + kr_ * 0.9) * ic;
	o.w = ic * (1.0 - smoothstep(0.0, 0.42 + px / ge, ad / ge));
	float uz = (3.5 + 6.5 * r.z) * (0.55 + 0.45 * asagi);      // yan yarıkların boyu
	if (ad < uz && var_ > 0.5) {
		float yo = d > 0.0 ? 1.0 : -1.0;
		const float B = 2.1;
		float q = (y - 0.42 * ad) / B + r.x * 9.0 + (vgur(vec2(u * 0.35, y * 0.5 + 70.0)) - 0.5) * 0.9;
		float j = floor(q);
		vec3 r2 = hash3(vec2(j + 31.0, c * 3.0 + yo));
		if (r2.z < 0.72) {
			float ds = (q - j - 0.32 - 0.36 * r2.x) * B;
			float gs = (0.20 + 0.34 * r2.y) * (1.0 - ad / (uz * (0.6 + 0.4 * r2.x)));
			if (gs > 0.02) {
				float kt = px * 1.1 / gs + 0.15;
				float is_ = (1.0 - smoothstep(1.0 - min(kt, 0.8), 1.0 + kt, abs(ds) / gs + kr_ * 0.6)) * in_ * min(1.0, gs / (px * 0.7));
				float s2 = clamp(ds / max(px * 0.8, 0.05), -1.0, 1.0);
				o.x = max(o.x, is_ * 0.9);
				o.yz = mix(o.yz, vec2(-0.42 * yo, 1.0) * s2 * 0.95, is_ * (1.0 - ic));
				o.w = max(o.w, is_ * 0.45);
			}
		}
	}
	return o;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ly = VERTEX.y;
	lxz = VERTEX.xz;
	ger = vec3(CUSTOM0.xy, CUSTOM0.z > 1.5 ? 2.0 : step(0.5, CUSTOM0.z));      // 2: iz3d şeridi (kesit gerçek ağdan)
}

void fragment() {
	vec2 p = wpos.xz / olcek;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec3 V = CAMERA_POSITION_WORLD - wpos;
	float dist = length(V);
	V /= dist;
	vec3 N0 = normalize(wnor);
	float egim = 1.0 - clamp(N0.y, 0.0, 1.0);
	float yakin = 1.0 - smoothstep(42.0, 62.0, dist);         // katman dokuları
	float uzak = smoothstep(60.0, 350.0, dist);
	bool y_dal = dist < 62.0;

	// ---- ipucu: köşe rengi (sRGB) → tür
	vec3 h = COLOR.rgb * ipucu.rgb;
	vec3 hs = sqrt(max(h, vec3(0.0)));
	float L = lum(h);
	float enb = max(hs.r, max(hs.g, hs.b));
	float enk = min(hs.r, min(hs.g, hs.b));
	float yesil = 0.0;
	vec2 ge_ = ger.z > 0.99 ? ger.xy : -N0.xz / max(N0.y, 0.2);      // gerçek eğim (dy/dx, dy/dz); normal kabartmalı olduğu için yön ondan alınmaz
	if (ger.z > 0.99 && dist > 150.0) {      // uzakta neredeyse yandan görülen yamaçta vadi normali yatay koyu sürtmeye ezilir: gerçek eğime döner
		N0 = normalize(mix(normalize(vec3(-ge_.x, 1.0, -ge_.y)), N0, mix(1.0, smoothstep(0.08, 0.28, V.y - dot(ge_, V.xz)), smoothstep(150.0, 260.0, dist))));
	}
	float sl_ = length(ge_);
	float dz_ = mix(0.30, 1.0, smoothstep(0.05, 0.17, sl_)) * mix(1.0, 0.12, smoothstep(0.05, 0.17, V.y));      // düze yakın yerde vadi ışığı bulut gölgesi gibi sahipsiz koyu leke bırakıyordu
	if (ger.z > 0.99 && dist > 60.0) { N0 = normalize(mix(normalize(vec3(-ge_.x, 1.0, -ge_.y)), N0, mix(1.0, dz_, smoothstep(60.0, 90.0, dist)))); }
	float yatay_ = (1.0 - smoothstep(0.35, 0.60, V.y)) * smoothstep(0.22, 0.48, sl_ / (sl_ + max(V.y, 0.0) + 0.01));      // 1: desen yandan (yükseklik düzleminde) daha az ezilir, 0: üstten
	vec2 yag = ge_ * ge_ + 1e-5;
	yag /= yag.x + yag.y;
	vec2 yam_ = yag;      // yalnız eğimin yönü (dere yatağı bunu kullanır)
	yag = (yag + 0.05) * (V.xz * V.xz * V.xz * V.xz + 0.002);      // desen bakışa dönük düzleme yansır; bakışa koşut düzlemde sürme gibi uzardı
	yag /= yag.x + yag.y;
	// uzak desenin düzlemi: bakışa dik dört yönden (45° arayla) en yakın ikisi. Yalnız x ve z yüzü kullanılınca çapraz bakılan yamaçta desen sürme gibi uzuyordu
	float by_ = atan(V.z, V.x) * 1.2732395 + 8.0;
	vec2 bk_ = mod(floor(by_) + vec2(0.0, 1.0), 4.0) * 0.7853982;
	vec2 bi_ = cos(bk_), bj_ = sin(bk_);
	vec2 bo_ = wpos.x * bi_ + wpos.z * bj_;      // derinlik
	vec2 yd_ = vec2(0.0, smoothstep(0.30, 0.70, fract(by_)));
	yd_.x = yd_.y; yd_.y = 1.0 - yd_.x;
	vec2 bh_ = -wpos.x * bj_ + wpos.z * bi_ + bk_ * 53.0;      // ekran boyunca
	// derinlik katsayısı bakışa göre üç basamak (0,07 · 3^n): desen ekranda ne yatay ezilir ne derinliğe uzar. Basamak sınırı 3 m'lik gürültüyle kırık
	float vk_ = max(V.y - dot(ge_, V.xz), 0.0);
	float kb0_ = max(V.y, 0.07);
	float kn_ = clamp(floor(log(kb0_ / 0.07) * 0.9102392 + 0.5 + (vgur(wpos.xz / 3.0 + 17.0) - 0.5) * 0.7), 0.0, 2.0);
	float kd_ = 0.07 * pow(3.0, kn_);
	vec2 bv_ = wpos.y * 1.15 + kd_ * -sign(V.x * bi_ + V.z * bj_) * bo_ + kn_ * 37.0;
	vec4 wd = vec4(bh_.x, bh_.y - 41.0, bv_.x, bv_.y);      // −41: yangur ikinci düzlemi 41 kaydırır; dikiş olmasın
	vec2 tir_ = vec2(0.0);
	if (dist > 70.0) {
		tir_ = ((vec2(yangur(wd + 1301.0, yd_, 1.9), yangur(wd + 1331.0, yd_, 1.9)) - 0.5) * 4.4 + (vec2(yangur(wd + 1361.0, yd_, 0.62), yangur(wd + 1391.0, yd_, 0.62)) - 0.5) * 2.0 * (1.0 - smoothstep(220.0, 420.0, dist))) * smoothstep(70.0, 130.0, dist) * (1.0 - smoothstep(0.08, 0.17, V.y));
		wd += vec4(tir_.x, tir_.x, tir_.y * 0.7, tir_.y * 0.7);
	}
	vec4 wq = vec4(wpos.x, wpos.z, wpos.y * 1.15 + 0.07 * sign(ge_.y) * wpos.z, wpos.y * 1.15 + 0.07 * sign(ge_.x) * wpos.x);
	float yanli = smoothstep(60.0, 140.0, dist) * smoothstep(0.02, 0.07, length(ge_)) * yatay_
		* (1.0 - smoothstep(2.0, 3.2, vk_ / max((kn_ > 0.5 ? -dot(ge_, V.xz) : abs(dot(ge_, V.xz))) / max(length(V.xz), 1e-3) * 1.15 + kd_, 0.03)));      // uzak yamaç: desen yandan
	yanli *= 1.0 - smoothstep(0.08, 0.17, V.y);      // tepeden bakışta desen yandan değil üstten okunur (yandan izdüşüm fırça izi bırakıyordu)
	float yesilimsi = clamp((hs.g - max(hs.r, hs.b)) * 25.0 + 0.2, 0.0, 1.0);
	float acik = smoothstep(0.42, 0.62, lum(hs));
	float gri = 1.0 - clamp((enb - enk) * 7.0, 0.0, 1.0);
	float kip = smoothstep(0.72, 0.82, (hs.g - hs.b) / max(hs.r - hs.b, 0.02)) * smoothstep(0.02, 0.07, enb - enk) * step(hs.b, hs.r);   // sarımsı zeytin: kuru çayır
	float ciplak = alfa_ciplak * (1.0 - clamp(COLOR.a, 0.0, 1.0));

	// ---- gürültü
	vec4 o1 = g1(p, dx, dy, 37.0);
	vec4 q1 = g1(p, dx, dy, 17.0);
	vec2 O = vec2(0.5) + (o1.rg - 0.5) * 0.72;
	vec2 Q = q1.rg;
	vec2 W = vec2(0.5) + (q1.gr - 0.5) * 0.6;
	if (y_dal) {
		O = mix(O, (o1.rg + g2(p, dx, dy, 23.0, 1.1)) * 0.5, yakin);
		Q = mix(Q, (q1.rg + g2(p, dx, dy, 11.0, 2.3)) * 0.5, yakin);
		W = mix(W, vec2(0.5) + (vec2(vgur(p * 0.9 + 3.0) + vgur(p * 2.3 + 17.0), vgur(p * 1.05 + 47.0) + vgur(p * 2.6 + 61.0)) * 0.5 - 0.5) * 1.15, yakin);
	}
	// çayırın büyük alanları: x yeşil/kuru, y toprak açıklığı, z hafif çukur-tümsek ışığı. CPU'da aynı işlev vardır (serpinti3d.gd alanlar): ot da buna uyar
	vec3 aln = vec3(0.5, 0.0, 0.5);
	if (dist > 14.0) {
		aln.x = smoothstep(0.38, 0.62, vgur(wpos.xz / 27.0 + 201.0) * 0.6 + vgur(wpos.xz / 9.0 + 231.0) * 0.4);
		aln.y = smoothstep(0.56, 0.66, vgur(wpos.xz / 19.0 + 261.0) * 0.55 + vgur(wpos.xz / 5.5 + 291.0) * 0.45);
		aln.z = vgur(wpos.xz / 15.0 + 321.0) * 0.65 + vgur(wpos.xz / 5.0 + 351.0) * 0.35;
		float ks_ = smoothstep(0.14, 0.30, V.y) * smoothstep(40.0, 65.0, dist);      // tepeden bakışta alanların kenarı belirgin ve dişli: bulut gibi yumuşak geçiş kalmasın
		if (ks_ > 0.0) {
			float kn_ = (vgur(wpos.xz / 2.3 + 371.0) - 0.5) * 0.30 + (vgur(wpos.xz / 0.9 + 391.0) - 0.5) * 0.16;
			aln = mix(aln, smoothstep(vec3(0.40, 0.36, 0.30), vec3(0.60, 0.64, 0.70), aln + kn_), ks_);
		}
	}
	float yg = 0.0;
	if (yanli > 0.0) {
		vec2 b1 = vec2(yangur(wd, yd_, 21.0), yangur(wd + 60.0, yd_, 8.0));
		vec2 b2 = vec2(yangur(wd + 130.0, yd_, 4.3), yangur(wd + 210.0, yd_, 1.7));
		yg = b2.x * 0.55 + b2.y * 0.45 - 0.5;
		O = mix(O, vec2(0.5) + (vec2(b1.x, b1.y) - 0.5) * 0.8, yanli * 0.98);
		Q = mix(Q, vec2(0.5) + (vec2(b1.y * 0.5 + b2.x * 0.5, b1.x * 0.4 + b2.x * 0.6) - 0.5) * 0.8, yanli * 0.98);
		W = mix(W, vec2(0.5) + (b2 - 0.5) * 0.7, yanli * 0.98);
	}
	float yatik = smoothstep(0.13, 0.045, dot(V, normalize(vec3(-ge_.x, 1.0, -ge_.y)))) * smoothstep(16.0, 40.0, dist);
	if (yatik > 0.0) {
		vec2 ta = wpos.xz + (vec2(vgur(wpos.xz * 0.06), vgur(wpos.xz * 0.06 + 33.0)) - 0.5) * 16.0;
		O = mix(O, vec2(0.5) + (vec2(vgur(ta / 44.0 + 7.0), vgur(ta / 31.0 + 71.0)) - 0.5) * 0.85, yatik * 0.9);
		Q = mix(Q, vec2(0.5) + (vec2(vgur(ta / 26.0 + 19.0), vgur(ta / 36.0 + 43.0)) - 0.5) * 0.80, yatik * 0.9);
		W = mix(W, vec2(0.5), yatik * 0.85);
	}
	yg *= 1.0 - yatik * 0.6;
	// ---- makro (dünya uzayı)
	vec4 mb = vec4(0.5, 0.0, 0.0, 0.0);
	vec4 ma = vec4(0.5, 0.5, 1.0, 0.5);
	vec2 mu = (wpos.xz + tir_) / makro_m;
	if (makro_var > 0.5) {
		mb = textureGrad(makro_b, mu, dx * olcek * 0.6 / makro_m, dy * olcek * 0.6 / makro_m);
		if (!y_dal) { ma = mix(ma, textureGrad(makro_a, mu, dx * olcek * 0.5 / makro_m, dy * olcek * 0.5 / makro_m), smoothstep(62.0, 130.0, dist)); }
	} else {
		mb.r = 0.5 + (O.y - 0.5) * 0.7;
	}
	mb.r = mix(mb.r, 0.5 + (yangur(wd + 700.0, yd_, 34.0) - 0.5) * 0.9, yanli * 0.7);
	mb.ra = mix(mb.ra, vec2(0.5, 0.0), yatik * 0.8);
	float oyuk = clamp((ma.r - 0.5) * 2.0 + UV2.x, -1.0, 1.0) * mix(1.0, dz_, smoothstep(40.0, 90.0, dist));     // UV2.x: arazi3d'nin dere yatağı (yoksa 0)
	if (dist > 150.0) { oyuk *= mix(1.0, smoothstep(0.08, 0.28, V.y - dot(ge_, V.xz)), smoothstep(150.0, 260.0, dist)); }      // yatık görünen uzak yamaçta oluk koyuluğu yatay sürtme olur
	vec2 oy_e = vec2(0.0);
	float oy_g = 0.0;
	if (dist > 45.0 && makro_kivrim > 0.0) {
		vec2 g0_ = ge_;
		float gl = length(g0_);
		oy_g = smoothstep(0.045, 0.20, gl) * smoothstep(45.0, 110.0, dist) * (1.0 - smoothstep(0.9, 1.4, gl));
		oy_g *= mix(1.0, smoothstep(0.17, 0.34, V.y - dot(g0_, V.xz)), smoothstep(150.0, 260.0, dist));      // yatık görünen uzak yamaçta oluk yatay sürtmeye ezilir
		oy_g *= 1.0 - 0.97 * smoothstep(0.14, 0.36, V.y);      // tepeden bakışta 30 m'lik oluk yuvarlak koyu leke gibi durur
		if (oy_g > 0.0) {
			float in3 = 1.0 - smoothstep(220.0, 480.0, dist);
			float iz_ = smoothstep(0.30, 0.70, yag.y);      // yamacın baktığı yön: z'ye bakan yüzde boy x'tir
			vec3 e = vec3(0.0);
			vec2 gr_ = vec2(0.0);
			if (yatay_ < 0.99) {      // yukarıdan: aynı dalga yatay düzlemde (yükseklik düzleminde çizgi çizgi uzardı)
				vec2 pw = wpos.xz + (vec2(vgur(wpos.xz * 0.031), vgur(wpos.xz * 0.031 + 40.0)) - 0.5) * 22.0;
				vec2 yo_ = vec2(-g0_.y, g0_.x) / max(gl, 1e-3);
				vec3 k1 = oyma(pw / 34.0, yo_);
				vec3 k2 = oyma(pw / 13.0, yo_);
				float ty = 1.0 - yatay_;
				e.x += (k1.x * 0.58 + k2.x * 0.38) * ty;
				gr_ += (k1.yz * (3.0 / 34.0) + k2.yz * (1.0 / 13.0)) * ty;
			}
			iz_ = mix(-1.0, iz_, step(0.01, yatay_));
			if (iz_ > 0.01) { vec3 k = oluk_yuz(wpos.x + tir_.x, wpos.y + tir_.y * 0.25, gl, in3); e += k * iz_ * yatay_; gr_ += (vec2(k.y, 0.0) + k.z * g0_) * iz_ * yatay_; }
			if (iz_ > -0.5 && iz_ < 0.99) { vec3 k = oluk_yuz(wpos.z + 510.0 + tir_.x, wpos.y + tir_.y * 0.25, gl, in3); e += k * (1.0 - iz_) * yatay_; gr_ += (vec2(0.0, k.y) + k.z * g0_) * (1.0 - iz_) * yatay_; }
			float h_ = e.x;
			oy_e = gr_ * oy_g * makro_kivrim;
			oyuk = clamp(oyuk * (1.0 - 0.6 * oy_g) - h_ * 1.15 * oy_g, -1.0, 1.0);
		}
	}
	float uk_ = smoothstep(50.0, 140.0, dist);
	float bukme = (W.x - 0.5) * 0.6 + (Q.y - 0.5) * 0.35;
	// ince tane (hesapla; doku okumaz): sınırlar tutam tutam, taş taş dağılır, erimiş leke gibi durmaz
	vec2 tn = vec2(0.0);
	float px0 = max(length(dx), length(dy));
	if (dist < 40.0) {
		vec2 sn = 1.0 - smoothstep(vec2(0.30), vec2(0.85), px0 * vec2(6.5, 18.0));      // pikselden ince tane kare kare kırpışmasın
		tn = (vec2(vgur(p * 7.0), vgur(p * 5.3 + 57.0)) - 0.5) * 0.5 * sn.x + (vec2(vgur(p * 19.0 + 31.0), vgur(p * 15.0 + 83.0)) - 0.5) * 0.5 * sn.y;
		tn *= 1.0 - smoothstep(18.0, 40.0, dist);
	}
	if (dist > 18.0 && dist < 420.0) {
		vec2 sn = 1.0 - smoothstep(vec2(0.35), vec2(1.1), px0 * vec2(1.6, 0.55));
		vec2 tu = (vec2(vgur(p * 1.7 + 13.0), vgur(p * 1.3 + 91.0)) - 0.5) * 0.5 * sn.x + (vec2(vgur(p * 0.62 + 71.0), vgur(p * 0.47 + 29.0)) - 0.5) * 0.5 * sn.y;
		tn += tu * smoothstep(18.0, 40.0, dist) * (1.0 - smoothstep(180.0, 420.0, dist)) * 1.25 * (1.0 - yanli) * (1.0 - yatik * 0.8);
	}
	if (yanli > 0.0) {
		tn += (vec2(yg, W.y - 0.5) * 1.1 + (vec2(yangur(wd + 905.0, yd_, 0.9), yangur(wd + 955.0, yd_, 0.8)) - 0.5) * 1.5 * (1.0 - smoothstep(200.0, 420.0, dist))) * yanli;
	}

	// yeşil ipucu: renk iki köşe arasında çizgi gibi değişse de ot sınırı tutam tutam kırılır
	float yd = hs.g - max(hs.r, hs.b);
	float yd_m = max(abs(dFdx(yd)) / max(length(dx), 1e-4), abs(dFdy(yd)) / max(length(dy), 1e-4));      // ipucunun metre başına değişimi: sınır üçgen üçgen kırılmasın diye o kadar kaydırılır
	if (dist > 40.0) { yd += ((vgur(p * 0.55 + 301.0) - 0.5) * 3.2 + (vgur(p * 1.4 + 331.0) - 0.5) * 2.2) * min(yd_m, 0.06) * smoothstep(40.0, 70.0, dist); }
	yesil = clamp((yd + (bukme * 0.10 + tn.x * 0.07) * (1.0 - smoothstep(0.05, 0.12, abs(yd - 0.03)))) * 12.0, 0.0, 1.0);
	yesil = max(yesil, uzak * 0.8 * smoothstep(-0.004, 0.004, yd));      // arayanın hava perspektifi için griye çektiği uzak yamaç
	yesil *= 1.0 - ciplak;
	kip *= (1.0 - yesil) * (1.0 - ciplak);

	float kur = clamp(kuruluk + (mb.r - 0.5) * 1.1 - oyuk * (0.25 + 0.45 * oy_g), 0.0, 1.0);
	float nem = clamp((O.x - 0.5) * 0.9 + 0.4 - (mb.r - 0.5) * 0.9 + max(oyuk, 0.0) * 0.4 - kuruluk * 0.45, 0.0, 1.0);
	float dy_su = ly - su_y;
	float dip = 1.0 - smoothstep(0.3, 4.0, dy_su);
	nem = clamp(nem + dip * 0.12, 0.0, 1.0);
	kur = clamp(kur - dip * 0.3, 0.0, 1.0);

	float egik = smoothstep(14.0, 50.0, dist) * (1.0 - smoothstep(0.12, 0.45, dot(V, N0)));      // yatık bakışta ot sapları aradaki toprağı örter
	float alt_ = bitki_var * (1.0 - smoothstep(12.0, 38.0, dist));                                               // gerçek otun altı: koyu, topraklı
	// ---- ağırlıklar (üst üste örtme): 0 ot 1 kuru 2 toprak 3 çamur 4 çakıl 5 kaya 6 kum 7 yol 8 çiğnenmiş
	float w[9];
	for (int i = 0; i < 9; i++) { w[i] = 0.0; }
	float zc = clamp(cignenme * 1.5, 0.0, 1.0) * smoothstep(0.35, 0.6, O.x + (W.y - 0.5) * 0.4);
	zc = max(zc, ciplak * 0.8);
	float zt = clamp(gri * (1.0 - yesil) * 0.7, 0.0, 1.0);
	float zy = acik * 0.55 * (1.0 - gri) * (1.0 - yesilimsi) * (1.0 - kip) * smoothstep(0.35, 0.65, Q.x);
	w[2] = (1.0 - zc) * (1.0 - zt);                             // açık bej ipucu (zy) deseni değil yalnız rengi açar
	w[8] = zc * (1.0 - zt);
	w[4] = zt;
	// çakıl ve çamur öbeği
	float cak = smoothstep(0.60, 0.74, (1.0 - O.y) * 0.55 + W.y * 0.45 + gri * 0.25) * cakil_pay;
	float cam = smoothstep(0.62, 0.90, nem * 0.6 + (1.0 - Q.y) * 0.45 + cignenme * 0.12 + bukme * 0.25 + tn.y * 0.22) * 0.85;
	for (int i = 0; i < 9; i++) { w[i] *= (1.0 - cak) * (1.0 - cam); }
	w[4] += cak * (1.0 - cam);
	w[3] += cam;
	// ot
	float oy = max(yesil, kip * 0.92);
	float otluk = oy + bukme;
	float kaya_m0 = smoothstep(0.30, 0.55, egim);
	otluk -= cignenme * 0.45 * smoothstep(0.4, 0.7, O.x);
	otluk -= cignenme * 0.3 * smoothstep(0.5, 0.72, Q.x + (W.y - 0.5) * 0.3);
	otluk -= smoothstep(0.6, 0.78, Q.x) * 0.5 * (1.0 - oy * 0.5);
	otluk += smoothstep(0.62, 0.8, O.y) * 0.45 * (1.0 - acik * 0.55) * (1.0 - cignenme * 0.5);
	otluk -= smoothstep(0.25, 0.6, egim) * 0.9;
	otluk -= mb.a * mix(0.22, 0.5, uzak);
	otluk += clamp(oyuk, -0.7, 1.0) * (0.22 + 0.42 * oy_g);
	otluk += (1.0 - cignenme) * (1.0 - acik * 0.5) * uzak * 0.30;
	otluk -= ciplak * 0.5;
	otluk += yanli * 0.22 * (1.0 - kaya_m0);
	otluk += egik * (1.0 - cignenme) * (1.0 - acik * 0.5) * 0.42 * oy;
	otluk -= alt_ * 0.80 * (1.0 - yesil) * (1.0 - 0.5 * smoothstep(0.55, 0.75, W.x));
	otluk -= alt_ * 0.42 * smoothstep(0.50, 0.68, W.y * 0.6 + Q.x * 0.4);
	float ot_m = smoothstep(mix(-0.10, 0.10, yanli), mix(0.66, 0.42, yanli), otluk + tn.x * mix(0.34, 0.42, yanli)) * ot_carpan;
	ot_m *= mix(1.0, smoothstep(0.35, 0.80, ot_m), zt);
	float kuru_k = smoothstep(0.22, 0.95, kur + (Q.x - 0.5) * 0.8 + kip * 0.30 - 0.15 * uzak - 0.30 * egik * oy + tn.y * 0.35);
	for (int i = 0; i < 9; i++) { w[i] *= 1.0 - ot_m; }
	w[0] += ot_m * (1.0 - kuru_k);
	w[1] += ot_m * kuru_k;
	// dik yamaç kayası
	float kaya_m = smoothstep(0.30, 0.55, egim + (O.x - 0.5) * 0.3 + (W.x - 0.5) * 0.15);
	for (int i = 0; i < 9; i++) { w[i] *= 1.0 - kaya_m; }
	w[5] += kaya_m;

	{
		float al_ = alt_ * mix(0.78, 0.60, yesil);      // yakında ot katmanı toprağa bırakılır: otu üç boyutlu öbekler taşır, altı halı gibi durmaz
		w[2] += (w[0] + w[1]) * al_;
		w[0] *= 1.0 - al_;
		w[1] *= 1.0 - al_;
	}
	// ---- aşınma maskesi
	vec4 a = vec4(0.0);
	float is_m = 0.0;
	float cm_ = 0.0;
	float yol_m = 0.0;
	float iz = 0.0;
	vec2 yol_e = vec2(0.0);
	vec2 muv_ = vec2(0.0);      // maske konumu: birikinti karşı kıyıyı buradan bulur
	float gn_ = 1.0;
	if (asinma_acik > 0.5) {
		vec2 kay = (W - 0.5) * mix(0.42, 1.15, smoothstep(25.0, 60.0, dist));      // yakında az: 90 cm'lik teker izi dağılmasın
		if (dist < 40.0) {      // yolun kıyısı iri loblarla değil, el ayası kadar girinti çıkıntıyla bozulur
			vec2 sk_ = (1.0 - smoothstep(vec2(0.30), vec2(0.85), px0 * vec2(2.1, 6.3))) * (1.0 - smoothstep(25.0, 40.0, dist));
			kay += (vec2(vgur(p * 2.1 + 7.0), vgur(p * 2.1 + 67.0)) - 0.5) * 0.24 * sk_.x + (vec2(vgur(p * 6.3 + 17.0), vgur(p * 6.3 + 87.0)) - 0.5) * 0.15 * sk_.y;
		}
		if (dist > 40.0) { kay += ((vec2(vgur(p * 0.43 + 3.0), vgur(p * 0.43 + 53.0)) - 0.5) * 1.1 + (vec2(vgur(p * 1.3 + 13.0), vgur(p * 1.3 + 73.0)) - 0.5) * 0.30) * smoothstep(40.0, 75.0, dist); kay *= mix(1.0, 0.30, smoothstep(0.20, 0.36, V.y)); }
		vec2 uv = (mix(wpos.xz, lxz, asinma_yerel) + kay - asinma_alan.xy) / asinma_alan.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) { a = textureLod(asinma, uv, 0.0); }
		muv_ = uv;
		if (dist < 40.0 && a.r + a.g > 0.004) {
			vec2 ds_ = 0.30 / asinma_alan.zw;
			vec4 ax_ = textureLod(asinma, uv + vec2(ds_.x, 0.0), 0.0);
			vec4 ay_ = textureLod(asinma, uv + vec2(0.0, ds_.y), 0.0);
			gn_ = 1.0 - smoothstep(0.55, 1.05, length(vec2(ax_.r, ay_.r) - a.r) / 0.30);
			vec2 eg_ = vec2(yol_kesit(ax_, gn_), yol_kesit(ay_, gn_)) - yol_kesit(a, gn_);
			yol_e = eg_ / 0.30 * 1.0 * (1.0 - smoothstep(24.0, 40.0, dist));
			yol_e *= min(1.0, mix(0.66, 0.26, gn_) / max(length(yol_e), 1e-3)) * (ger.z > 1.5 ? 0.0 : 1.0);
		}
		float tp_ = smoothstep(0.14, 0.36, V.y) * smoothstep(35.0, 60.0, dist);      // tepeden, uzaktan
		float yo_u = smoothstep(9.0, 28.0, dist);      // uzaklaşan yol şerit gibi durmasın: eni ve kıyısı otla bozulur
		float ry = a.r + (bukme * 0.18 + tn.y * 0.22 + (vgur(p * 1.5 + 77.0) - 0.5) * 0.16 * (1.0 - yatik) + yo_u * (1.0 - 0.82 * tp_ * smoothstep(0.45, 0.80, a.r)) * ((vgur(p * 0.42 + 5.0) - 0.5) * 0.75 + (vgur(p * 0.13 + 25.0) - 0.5) * 0.55 + tp_ * (1.0 - 0.80 * smoothstep(0.66, 0.90, a.r)) * ((vgur(p * 0.075 + 45.0) - 0.5) * 0.75 + (vgur(p * 0.9 + 65.0) - 0.5) * 0.45))) * smoothstep(0.0, 0.10, a.r);
		float kenar = smoothstep(0.02, 0.42, ry);              // yolun kıyısı: çiğnenmiş toprak + ezik ot
		yol_m = smoothstep(0.16, 0.80, ry);
		for (int i = 0; i < 9; i++) { w[i] *= 1.0 - kenar * 0.85; }
		w[8] += kenar * 0.85 * 0.7;
		w[1] += kenar * 0.85 * 0.3;
		for (int i = 0; i < 9; i++) { w[i] *= 1.0 - yol_m; }
		float ybas = smoothstep(0.40, 0.62, O.y * 0.5 + Q.x * 0.5);
		// tekerlek izi: maskenin iki yanındaki eş düzey çizgisi (yolun ortasına koşut iki iz)
		iz = smoothstep(0.46, 0.62, a.r + (W.x - 0.5) * 0.10) * (1.0 - smoothstep(0.70, 0.86, a.r + (W.y - 0.5) * 0.10)) * smoothstep(0.24, 0.46, O.x * 0.6 + W.x * 0.4) * gn_;
		float ycak = smoothstep(0.42, 0.72, W.y * 0.5 + (1.0 - O.y) * 0.5 + tn.x * 0.30) * 0.40 * (1.0 - iz * 0.75);      // yolda çakıllı yerler
		float izt_ = smoothstep(0.55, 0.88, a.r);
		ycak *= 1.0 - 0.45 * izt_;      // iz tabanında ince toprak, çakıl sırtta ve kıyıda
		w[4] += yol_m * ycak;
		w[7] += yol_m * (1.0 - ybas * 0.55) * (1.0 - ycak);
		w[8] += yol_m * ybas * 0.55 * (1.0 - ycak);
		float sirt = smoothstep(0.86, 0.93, a.r) * smoothstep(0.52, 0.80, W.x * 0.55 + Q.y * 0.45 + tn.x * 0.55) * 0.28;
		sirt = max(sirt, tp_ * smoothstep(0.80, 0.94, a.r) * smoothstep(0.42, 0.58, vgur(p * 0.55 + 85.0) * 0.35 + vgur(p * 1.7 + 95.0) * 0.25 + 0.22) * 0.80 * gn_);      // izlerin arasında ezik ot
		for (int i = 0; i < 9; i++) { w[i] *= 1.0 - sirt; }
		w[1] += sirt * 0.6;
		w[0] += sirt * 0.4;
		iz *= 1.0 + 0.8 * tp_;
		ot_m *= 1.0 - yol_m * 0.9;
		float cm = smoothstep(0.20, 0.65, a.g + (bukme * 0.3 + tn.x * 0.4 + ((vgur(p * 0.33 + 23.0) - 0.5) * 1.0 + (vgur(p * 0.9 + 83.0) - 0.5) * 0.5) * smoothstep(30.0, 60.0, dist)) * smoothstep(0.0, 0.10, a.g));
		for (int i = 0; i < 9; i++) { w[i] *= 1.0 - cm; }
		w[3] += cm;
		cm_ = cm;
		is_m = smoothstep(0.2, 0.7, a.b + (W.x - 0.5) * 0.3 * step(0.02, a.b));
		float te = smoothstep(0.3, 0.8, a.a) * 0.6;
		for (int i = 0; i < 9; i++) { w[i] *= 1.0 - te; }
		w[2] += te;
	}

	// ---- su kıyısı: ıslak koyu bant, açık çakıl/kum şeridi (uzakta bant incelip kaybolmasın diye eşik uzaklıkla açılır)
	float sulu = 0.0;
	float kopuk = 0.0;
	float kesik = 0.0;
	float yosun = 0.0;
	float serit_ = 0.0;
	float kuru_kum = 0.0;
	float ust_ = 1.0;      // kumsalın üst sınırına göre yükseklik (m)
	float isb_ = 0.0;      // ıslak kum bandı (uzak)
	float cob_ = 0.0;      // ıslak bandın üstündeki çakıl sırtı
	float cila_ = 0.0;
	float kur2_ = 1.0;      // ıslak kumun yukarı doğru kuruması
	float ip_ = 0.0;
	float film_ = 0.0;     // kumun üstüne yayılıp geri çekilen ince su (uzak)
	if (dy_su > -3.0 && dy_su < 6.5) {
		float gn = 1.0 + smoothstep(40.0, 200.0, dist) * 1.2;
		float serit = 1.0 - smoothstep(0.30 * gn, (0.62 + O.x * 0.40 + (W.y - 0.5) * 0.3) * gn, dy_su + tn.x * 0.25 + (Q.x - 0.5) * 1.1 * uzak + ((vgur(p * 0.55 + 621.0) - 0.5) * 0.42 + (vgur(p * 1.9 + 641.0) - 0.5) * 0.34 + (vgur(p * 6.5 + 651.0) - 0.5) * 0.16) * (1.0 - uzak));
		float ku_ = smoothstep(0.34, 0.66, O.x * 0.55 + mb.r * 0.45);                      // kıyı boyunca 0 … 3 kat
		float kz = smoothstep(60.0, 140.0, dist);
		float koy = vgur(vec2(wpos.x + wpos.z * 0.7, 3.0) / 34.0) * 0.6 + vgur(vec2(wpos.x + wpos.z * 0.7, 90.0) / 11.0) * 0.4;      // kıyı boyunca kumsalın yüksekliği (m): dar kesik … geniş kumsal
		float gen = mix(1.7, 4.0, smoothstep(0.30, 0.70, koy));
		float kb = dy_su + yg * 0.8 + (yangur(wd + 333.0, yd_, 5.0) - 0.5) * 2.2 + (yangur(wd + 353.0, yd_, 1.3) - 0.5) * 0.6 + (yangur(wd + 373.0, yd_, 0.45) - 0.5) * 0.5;
		ust_ = kb - gen;
		serit = mix(serit, 1.0 - smoothstep(-0.30, 0.22, kb - gen + (yangur(wd + 393.0, yd_, 2.6) - 0.5) * 1.3), kz);
		kesik = kz * smoothstep(-0.12, 0.04, kb - gen) * (1.0 - smoothstep(0.30, 0.62, kb - gen)) * smoothstep(0.50, 0.40, koy) * smoothstep(0.42, 0.56, yangur(wd + 777.0, yd_, 21.0));      // toprak kesiği: dar kumsalın üstünde, yer yer
		serit *= 1.0 - kaya_m * 0.5;
		serit_ = serit;
		for (int i = 0; i < 9; i++) { w[i] *= 1.0 - serit; }
		float sy2 = dy_su + (O.x - 0.5) * 0.34 + (W.y - 0.5) * 0.12;
		float bnt = max(smoothstep(0.17, 0.03, abs(sy2 - 0.06)), smoothstep(0.20, 0.04, abs(sy2 - 0.52)));      // dalganın bıraktığı iki çakıl kuşağı: su çizgisinde ve kumsalın üstünde
		float ck = mix(smoothstep(0.36, 0.78, Q.y * 0.55 + (W.x - 0.5) * 0.40 + 0.34 * bnt + 0.08 + tn.x * 0.30 + ((vgur(p * 4.6 + 61.0) - 0.5) * 0.46 + (vgur(p * 1.5 + 81.0) - 0.5) * 0.30) * (1.0 - smoothstep(30.0, 60.0, dist))), smoothstep(0.50, 0.62, yangur(wd + 55.0, yd_, 7.0) * 0.6 + yangur(wd + 155.0, yd_, 1.6) * 0.4), kz);
		w[4] += serit * ck;
		w[6] += serit * (1.0 - ck);
		ot_m *= 1.0 - serit;
		float lob_ = vgur(vec2(wpos.x + wpos.z * 0.7, 512.0) / 3.4) * 0.65 + vgur(vec2(wpos.x + wpos.z * 0.7, 540.0) / 1.1) * 0.35;      // son dalganın kumda bıraktığı yay yay sınır
		float is_u = (0.19 + 0.26 * lob_) * gn + (0.02 + 0.26 * O.y) * (gn - 1.0);
		sulu = 1.0 - smoothstep(is_u * 0.80, is_u, dy_su + tn.x * 0.015);
		kur2_ = mix(mix(1.0, 0.50, smoothstep(0.22, 0.95, dy_su / is_u + (vgur(p * 1.3 + 1111.0) - 0.5) * 0.35)), 1.0, kz);
		cila_ = (1.0 - kz) * serit * smoothstep(-0.035, 0.004, dy_su) * (1.0 - smoothstep(is_u * 0.62, is_u * 1.02, dy_su + (vgur(p * vec2(1.7, 1.7) + 681.0) - 0.5) * 0.06));      // sırılsıklam alt yarı göğü yansıtır
		ip_ = (1.0 - kz) * smoothstep(0.030, 0.004, abs(dy_su - is_u - 0.022 - tn.y * 0.05)) * smoothstep(0.40, 0.56, vgur(p * 2.6 + 601.0) * 0.6 + vgur(p * 7.0 + 631.0) * 0.4) * smoothstep(0.38, 0.62, vgur(dondur(p, 0.5) * vec2(19.0, 47.0)) * 0.55 + vgur(p * 33.0) * 0.45);      // yosun ve çöp ipi
		float bn = (dy_su + yg * 0.35 * uzak) / (0.10 + 0.0011 * dist);      // uzak kıyı: su çizgisi, köpük, ıslak kum (bir pikselden ince olmasın)
		float ky = wpos.x + wpos.z * 0.7;
		float fu_ = 0.12 + mix(1.20, 0.40, uzak) * smoothstep(0.22, 0.78, vgur(vec2(ky, 200.0 + TIME * 0.35) / 15.0) * 0.62 + vgur(vec2(ky, 260.0) / 3.3) * 0.38);      // dalganın kumda tırmandığı yer (m)
		float si = fu_ + 0.60 + 0.45 * uzak + 1.30 * smoothstep(0.2, 0.8, vgur(vec2(ky, 12.0) / 14.0) * 0.7 + vgur(vec2(ky, 52.0) / 4.0) * 0.3) + (yangur(wd + 480.0, yd_, 2.2) - 0.5) * 0.35;      // ıslak kumun üst sınırı (m)
		sulu = mix(sulu, 1.0 - smoothstep(si * 0.72, si, dy_su), kz);
		isb_ = sulu * kz;
		cob_ = kz * smoothstep(0.55, 0.0, abs(dy_su - si - 0.22));
		yosun = kz * smoothstep(0.16, 0.05, abs(dy_su - si * 0.95 - 0.10 * (yangur(wd + 44.0, yd_, 3.0) - 0.5))) * smoothstep(0.40, 0.55, yangur(wd + 640.0, yd_, 1.3));      // dalganın bıraktığı yosun/çöp hattı
		kuru_kum = kz * serit * (1.0 - sulu) * (1.0 - ck * 0.75);
		{
			float kf_ = dy_su - 0.045 - 0.022 * sin(TIME * 0.8 + p.x * 0.3 + W.y * 6.0) + (vgur(p * 1.1 + 801.0) - 0.5) * 0.040 + (vgur(p * 4.3 + 811.0) - 0.5) * 0.014;
			float kd_ = vgur(p * 5.5 + 821.0) * 0.46 + vgur(p * 13.0 + 831.0) * 0.32 + vgur(p * 31.0 + 841.0) * 0.22;
			float kg_ = max(0.002, fwidth(kf_));
			float on_ = smoothstep(-0.013 - kg_, -0.005, kf_ + (kd_ - 0.5) * 0.012) * (1.0 - smoothstep(0.0, 0.002 + kg_, kf_)) * smoothstep(0.30, 0.46, vgur(p * 0.8 + 851.0) * 0.6 + kd_ * 0.4);
			float dn_ = smoothstep(0.0, 0.05, abs(kd_ - 0.5) * -1.0 + mix(0.012, 0.075, smoothstep(-0.075, -0.005, kf_))) * step(kf_, 0.0) * smoothstep(-0.095, -0.060, kf_);
			kopuk = max(on_ * 0.95, dn_ * 0.75) * (1.0 - smoothstep(30.0, 90.0, dist));
		}
		float kp_ = vgur(vec2(ky, TIME * 0.4) / 9.0) * 0.6 + vgur(vec2(ky, 40.0) / 2.3) * 0.4;      // kıyı boyunca köpüğün eni: 0 … 0,45 m, kıyısı kırık
		float kpy = smoothstep(0.36, 0.70, vgur(vec2(ky, 200.0) / 9.0) * 0.62 + vgur(vec2(ky, 260.0) / 2.1) * 0.38);
		float fd_ = dy_su + (yangur(wd + 911.0, yd_, 0.9) - 0.5) * 0.26;
		film_ = kz * smoothstep(-0.40, -0.10, dy_su) * (1.0 - smoothstep(fu_ - 0.06, fu_ + 0.04, fd_));
		float kal_ = (0.05 + 0.05 * uzak + mix(0.42, 0.30, uzak) * kpy * (0.25 + kp_)) * mix(1.0, mix(0.10, 1.35, smoothstep(0.34, 0.72, vgur(vec2(ky, 420.0) / 21.0) * 0.65 + vgur(vec2(ky, 450.0) / 7.0) * 0.35)), kz);      // köpük kalınlığı: 5 cm … 45 cm
		kopuk = max(kopuk, kz * smoothstep(fu_ - kal_ - 0.10, fu_ - kal_ * 0.5, fd_) * (1.0 - smoothstep(fu_ - 0.02, fu_ + 0.08, fd_)) * smoothstep(mix(0.30, 0.42, uzak), mix(0.52, 0.56, uzak), vgur(vec2(ky, 310.0) / 6.0) * 0.45 + vgur(vec2(ky, 330.0) / 1.7) * 0.30 + yangur(wd + 963.0, yd_, 0.45) * 0.25) * mix(mix(0.30, 0.55, uzak), 0.80, kpy));      // su filminin ucunda; yer yer hiç yok
		kopuk = max(kopuk, film_ * smoothstep(0.60, 0.74, yangur(wd + 921.0, yd_, 1.3) * 0.6 + yangur(wd + 951.0, yd_, 0.5) * 0.4) * 0.30 * (1.0 - 0.85 * uzak));      // geri çekilen suda köpük artığı
		{      // su çizgisinde çakıl kuma gömülür: suyun altında koyu benek yaması kalmasın
			float cg_ = w[4] * serit * (1.0 - uzak) * smoothstep(0.34, 0.12, dy_su + (vgur(p * 1.3 + 661.0) - 0.5) * 0.22) * 0.92;
			w[4] -= cg_;
			w[6] += cg_;
		}
		w[4] *= 1.0 - 0.3 * uzak;
	}

	// ---- katman renkleri (palet; doğrusal)
	vec3 k_ot = dog(c_ot.rgb);
	vec3 k_ku = dog(c_kuru.rgb);
	vec3 k_to = dog(c_toprak.rgb);
	vec3 k_ca = dog(c_cakil.rgb);
	vec3 hl = dog(h);
	float isi = pow(clamp(L / max(lum(c_ot.rgb), 0.01), 0.45, 1.04), 2.2);      // koyu ipucu (gece bölümleri) koyu kalır
	vec3 kr[9];
	kr[0] = mix(dog(c_ot2.rgb), k_ot, smoothstep(0.35, 0.65, O.y + (W.y - 0.5) * 0.3)) * isi;
	kr[0] = mix(kr[0], mix(hl, vec3(lum(hl)), 0.35), (0.18 + 0.22 * uzak) * yesil);
	kr[0] = mix(kr[0], k_ku * isi, 0.10 + ot_soluk * 0.5) * vec3(1.10, 0.90, 1.00);
	kr[0] = mix(kr[0], vec3(lum(kr[0])) * vec3(1.06, 1.0, 0.66), 0.20) * 0.78;
	kr[1] = mix(mix(k_ku, vec3(lum(k_ku)) * vec3(1.12, 1.0, 0.72), 0.25) * isi * 0.72, kr[0], 0.42 * (1.0 - kuruluk));
	vec3 h_t = mix(hl, k_to * clamp(lum(hl) / max(lum(k_to), 0.005), 0.3, 1.6), max(yesilimsi, kip));
	kr[2] = mix(k_to, mix(h_t, k_to * lum(h_t) / max(lum(k_to), 0.01), gri * 0.70), ipucu_guc * (1.0 - oy) * 0.8) * (0.90 + 0.22 * O.x);      // gri ipucu taşı söyler: aradaki toprak toprak renginde kalır
	kr[2] = mix(kr[2], vec3(lum(kr[2])) * vec3(1.05, 1.0, 0.84), 0.38);
	float by_y = (1.0 - bitki_var) * (1.0 - smoothstep(30.0, 75.0, dist));      // gerçek ot yokken yakın çayır uzaktaki öbeklerin sıcak tonuna yaklaşır
	kr[0] *= mix(vec3(1.0), vec3(1.26, 1.17, 0.86), by_y);
	kr[1] *= mix(1.0, 1.14, by_y);
	kr[0] = mix(kr[0], mix(kr[0], kr[2] * 0.88, 0.66) * 0.82, alt_);
	kr[1] = mix(kr[1], mix(kr[1], kr[2] * 0.88, 0.50) * 0.84, alt_);
	kr[0] = mix(kr[0], kr[0] * vec3(0.88, 1.03, 0.62), egik);
	kr[1] = mix(kr[1], kr[1] * vec3(0.92, 1.0, 0.72), egik);
	{      // yolda ve kıyısında ot dibi yosun gibi yeşil halı olmaz: tozlu, sararmış, basılmış
		float bs = smoothstep(0.04, 0.30, a.r) * 0.88;
		kr[0] = mix(kr[0], mix(kr[2], kr[1], 0.35) * 0.86, bs);
		kr[1] = mix(kr[1], mix(kr[2], kr[1], 0.45) * 0.94, bs);
	}
	kr[3] = dog(c_camur.rgb);
	kr[4] = mix(k_ca, h_t, ipucu_guc * (1.0 - oy) * 0.3);
	kr[4] = mix(kr[4], kr[2] * 1.12, 0.72 * yol_m) * mix(1.0, 0.86, yol_m);      // yoldaki çakıl tozlu
	kr[5] = dog(c_kaya.rgb);
	kr[6] = dog(c_kum.rgb) * vec3(0.74, 0.73, 0.76);
	kr[7] = mix(kr[2] * 1.14, k_ca, 0.08) * vec3(1.07, 1.0, 0.86) * (0.92 + 0.16 * O.y);
	kr[8] = kr[2] * vec3(1.03, 1.0, 0.92) * 0.98;

	// ---- aileler: ot (yeşil + kuru) ve toprak (toprak, yol, çiğnenmiş) kendi içinde yalnız renkle karışır, desen en ağır üyeden gelir;
	//      böylece üç katmanın çekiştiği yerde sınır lekesi oluşmaz. Sonra en ağır iki aile (üçüncünün payı düşülür: sıra değişirken sıçrama yok)
	float fw[6];
	int fi[6];
	vec3 fk[6];
	fw[0] = w[0] + w[1];
	fi[0] = w[1] > w[0] ? 1 : 0;
	fk[0] = (kr[0] * w[0] + kr[1] * w[1]) / max(fw[0], 1e-4);
	fw[1] = w[2] + w[7] + w[8];
	float zr = dist < 25.0 ? (hash1(floor(p * 60.0) + 0.5) - 0.5) * 0.30 : 0.0;      // desen değişimi çizgi olmasın: tane tane
	float t2w = w[2] + zr * fw[1];
	float t8w = w[8] - zr * fw[1] * 0.6;
	fi[1] = w[7] > max(t2w, t8w) ? 7 : (t8w > t2w ? 8 : 2);
	fk[1] = mix((kr[2] * w[2] + kr[7] * w[7] + kr[8] * w[8]) / max(fw[1], 1e-4), kr[7], zy * 0.6);
	for (int i = 3; i < 7; i++) { fw[i - 1] = w[i]; fi[i - 1] = i; fk[i - 1] = kr[i]; }
	if (fw[5] > 0.01) {      // kum ile toprak: sınırda renkleri birbirine yaklaşır, harita kıyısı gibi keskin leke kalmaz
		float kp_ = fw[5] / (fw[5] + fw[1] + 1e-4);
		vec3 kk_ = fk[5];
		fk[5] = mix(fk[5], fk[1], (1.0 - smoothstep(0.35, 1.0, kp_)) * 0.45);
		fk[1] = mix(fk[1], kk_, smoothstep(0.0, 0.55, kp_) * 0.62);
	}
	int f1 = 1;
	int f2 = 1;
	float w1 = -1.0;
	float w2 = -1.0;
	float w3 = 0.0;
	vec3 c_uz = vec3(0.0);
	float tw = 0.0;
	for (int i = 0; i < 6; i++) {
		c_uz += fk[i] * fw[i];
		tw += fw[i];
		if (i == 3 && y_dal) { continue; }      // çakıl yarışa girmez: aşağıda kendi yüksekliğiyle zeminin içinden çıkar
		if (fw[i] > w1) { w3 = w2; w2 = w1; f2 = f1; w1 = fw[i]; f1 = i; }
		else if (fw[i] > w2) { w3 = w2; w2 = fw[i]; f2 = i; }
		else if (fw[i] > w3) { w3 = fw[i]; }
	}
	c_uz /= max(tw, 0.001);
	float ckl = y_dal ? fw[3] / max(tw, 0.001) : 0.0;      // çakılın payı
	int i1 = fi[f1];
	int i2 = fi[f2];
	w3 = max(w3, 0.0);
	w1 = max(w1 - w3, 0.001);
	w2 = max(w2 - w3, 0.0);
	float a2 = w2 / (w1 + w2);                                    // 0 … 0,5
	// ikinci aile yoksa boş kalan okuma ailenin ikinci üyesine gider (toprak → çiğnenmiş → yol desenleri de tane tane geçer)
	bool ayni = false;
	if (a2 < 0.05 && f1 < 2) {
		int j2 = f1 == 0 ? 1 - i1 : (i1 == 7 ? (w[8] > w[2] ? 8 : 2) : i1 == 8 ? (w[7] > w[2] ? 7 : 2) : (w[7] > w[8] ? 7 : 8));
		float pay2 = w[j2] / max(w[i1] + w[j2], 1e-4);
		if (pay2 > 0.02) {
			ayni = true;
			i2 = j2;
			f2 = f1;
			a2 = pay2 * (1.0 - a2 / 0.05);
		}
	}

	vec3 c = c_uz;
	float puruz = mix(0.95, 0.6, w[3]);
	float ortme = mix(1.0, ma.b, 0.8);
	vec3 td = vec3(0.0);                                          // dünya uzayında eğim eki
	float boy_ = 0.5;
	float ot_ic = ot_m;

	if (y_dal && doku_var > 0.5) {
		// izdüşüm: dik yüzde (hendek kenarı, set) yandan
		vec2 s = p;
		vec2 sx = dx;
		vec2 sy = dy;
		vec3 ex = vec3(1.0, 0.0, 0.0);
		vec3 ey = vec3(0.0, 0.0, 1.0);
		if (abs(N0.y) < 0.55) {
			vec3 q = wpos / olcek;
			vec3 q_x = dFdx(wpos) / olcek;
			vec3 q_y = dFdy(wpos) / olcek;
			if (abs(N0.x) > abs(N0.z)) { s = q.zy; sx = q_x.zy; sy = q_y.zy; ex = vec3(0.0, 0.0, 1.0); }
			else { s = q.xy; sx = q_x.xy; sy = q_y.xy; }
			ey = vec3(0.0, 1.0, 0.0);
		}
		float kes_ = mix(0.60, 1.0, smoothstep(6.0, 18.0, dist));      // eğik bakışta süzgeç fazla yumuşatıyor: ilk metrelerde yarım kademe keskin
		sx *= kes_;
		sy *= kes_;
		bool yn = doku_yeni > 0.5;
		int n1 = yn ? i1 : DK_NO[i1];
		int n2_ = yn ? i2 : DK_NO[i2];
		float m1 = KT_M[i1];
		float m2 = KT_M[i2];
		vec4 r1 = textureGrad(d_renk, vec3(s / m1, float(n1)), sx / m1, sy / m1);
		vec4 t1 = textureGrad(d_normal, vec3(s / m1, float(n1)), sx / m1, sy / m1);
		vec4 r2 = r1;
		vec4 t2 = t1;
		vec3 ort1 = yn ? KT_ORT[i1] : DK_ORT[n1];
		vec3 ort2 = yn ? KT_ORT[i2] : DK_ORT[n2_];
		if (!yn) { r1.a = lum(r1.rgb / ort1) * 0.5; }
		// tekrar kırıcı: baskın katmanın dönük ve kaymış ikinci örneği; geçiş yükseklikle taneli
		float ckg = smoothstep(0.02, 0.06, ckl);      // çakıl girerken alttaki zeminin ikinci okumaları söner: okuma sayısı artmaz, sınırda sıçrama olmaz
		float k2 = smoothstep(0.02, 0.30, 0.5 - a2) * (1.0 - smoothstep(32.0, 42.0, dist)) * (1.0 - ckg);
		if (k2 > 0.001) {
			float ac = 2.31;
			float mk_ = m1 * 1.13;
			vec2 u = dondur(s, ac) / mk_ + vec2(0.37, 0.61);
			vec2 ux = dondur(sx, ac) / mk_;
			vec2 uy = dondur(sy, ac) / mk_;
			vec4 rb = textureGrad(d_renk, vec3(u, float(n1)), ux, uy);
			vec4 tb = textureGrad(d_normal, vec3(u, float(n1)), ux, uy);
			if (!yn) { rb.a = lum(rb.rgb / ort1) * 0.5; }
			tb.rg = dondur(tb.rg - 0.5, -ac) + 0.5;
			float km = (W.x - 0.5) * 2.2 + (Q.y - 0.5) * 1.6;
			bool keskin = f1 == 0;                                           // tek tek seçilen taş ve yaprak üst üste binmesin
			km = keskin ? smoothstep(-0.10, 0.10, km + (rb.a - r1.a) * 3.6 - (1.0 - k2) * 4.0) : smoothstep(-0.38, 0.38, km + (rb.a - r1.a) * 0.9) * k2;
			r1 = mix(r1, rb, km);
			t1 = mix(t1, tb, km);
		}
		float gec = 0.0;
		float tem = 1.0;
		bool otlu = false;
		if (a2 > 0.004) {
			r2 = vec4(ort2, KT_H[i2]);
			t2 = vec4(0.5, 0.5, 1.0, 1.0);
			if (ckg < 1.0) {
				r2 = mix(textureGrad(d_renk, vec3(s / m2, float(n2_)), sx / m2, sy / m2), r2, ckg);
				t2 = mix(textureGrad(d_normal, vec3(s / m2, float(n2_)), sx / m2, sy / m2), t2, ckg);
			}
			if (!yn) { r2.a = lum(r2.rgb / ort2) * 0.5; }
			float ha = r1.a - KT_H[i1];
			float hb = r2.a - KT_H[i2];
			otlu = (f1 == 0 || f2 == 0) && !ayni;
			float ys = otlu ? 0.62 : 0.42;          // ot yaprak yaprak, toprak yumuşak geçer
			vec2 sz_ = 1.0 - smoothstep(vec2(0.30), vec2(0.85), px0 * vec2(17.0, 46.0));      // 2–6 cm'lik kırıntı: sınır dudak gibi sürmez, ufalanır
			float tz_ = (vgur(p * 17.0 + 5.0) - 0.5) * sz_.x + (vgur(p * 46.0 + 55.0) - 0.5) * 0.9 * sz_.y;
			gec = smoothstep(-ys, ys, (hb - ha) * (otlu ? 1.7 : 1.2) + tz_ * (i1 > i2 ? -1.0 : 1.0) * (otlu ? 2.1 : 0.9) * smoothstep(0.02, 0.16, a2) + (a2 * 2.0 - 1.0) * (1.0 + ys));
		}
		// ot dibindeki toprağın gölgesi: a2'ye değil kesintisiz ot oranına bağlı (ikinci aile değişirken açık çeper kalmasın)
		float otp = fw[0] / max(tw, 0.001);
		tem = 1.0 - 0.16 * smoothstep(0.02, 0.80, otp) * (ayni ? (f1 == 0 ? 0.0 : 1.0) : f1 == 0 ? gec : f2 == 0 ? 1.0 - gec : 1.0);
		vec3 o_1 = max(r1.rgb / ort1, vec3(0.1));                     // doku / ortalama: rengi palet verir
		vec3 o_2 = max(r2.rgb / ort2, vec3(0.1));
		float ezk = smoothstep(0.27, 0.09, dot(V, normalize(vec3(-ge_.x, 1.0, -ge_.y)))) * smoothstep(1.8, 4.0, dist);      // diz hizası: yassı desen ezilir, yerini kabarık taş alır
		o_1 = mix(o_1, vec3(1.0), ezk * (f1 == 1 ? 0.80 : 0.32));
		o_2 = mix(o_2, vec3(1.0), ezk * (f2 == 1 ? 0.80 : 0.32));
		o_1 = mix(o_1, vec3(1.0), yatik * 0.65);
		o_2 = mix(o_2, vec3(1.0), yatik * 0.65);
		o_1 = pow(o_1 - max(o_1 - 1.18, vec3(0.0)) * 0.6, vec3(2.2));
		o_2 = pow(o_2 - max(o_2 - 1.18, vec3(0.0)) * 0.6, vec3(2.2));
		float dg = clamp(doku_guc * 1.18, 0.0, 1.0);
		o_1 = mix(vec3(lum(o_1)), o_1, 0.6) * (f1 == 1 ? pow(max(lum(o_1), 0.05), 0.35) : 1.0);      // toprakta tane karşıtlığı
		o_2 = mix(vec3(lum(o_2)), o_2, 0.6) * (f2 == 1 ? pow(max(lum(o_2), 0.05), 0.35) : 1.0);
		{ float alt_ = 0.66 * (1.0 - smoothstep(0.45, 0.85, otp)) * (1.0 - smoothstep(0.5, 0.9, ckl));      // seyrek otta dokunun kara aralığı toprağa biber gibi serpilmesin
			if (f1 == 0) { o_1 = max(o_1, vec3(alt_)); }
			if (f2 == 0) { o_2 = max(o_2, vec3(alt_)); } }
		{ float ys_ = 1.0 - smoothstep(6.0, 11.0, dist);      // dokudaki açık taşlar yakında yassı leke gibi durur: taşı aşağıdaki kabarık taş verir
			if (f1 == 1) { o_1 = mix(o_1, mix(vec3(1.0), clamp(o_1, vec3(0.50), vec3(1.10)), mix(0.12, 0.26, smoothstep(2.5, 6.0, dist))), ys_); }
			if (f2 == 1) { o_2 = mix(o_2, mix(vec3(1.0), clamp(o_2, vec3(0.50), vec3(1.10)), 0.26), ys_); } }
		{ float yb_ = 0.72 * (1.0 - smoothstep(2.2, 5.0, dist));      // doku pikselden iri kalınca bulanık leke olur: yakında payını taneye bırakır
			if (i1 >= 7) { o_1 = mix(o_1, vec3(1.0), yb_); }
			if (i2 >= 7) { o_2 = mix(o_2, vec3(1.0), yb_); } }
		if (f1 == 1) { o_1 = max(o_1, vec3(0.62)); }      // toprağın çatlağı yakında siyah kıl gibi durmasın
		if (f2 == 1) { o_2 = max(o_2, vec3(0.62)); }
		{ float yt_ = max(0.70 * smoothstep(3.0, 8.0, dist), 0.72 * smoothstep(0.42, 0.14, dot(V, normalize(vec3(-ge_.x, 1.0, -ge_.y)))));      // uzaktan taneler birleşip koyu bulut olmasın
			if (f1 == 1) { o_1 = mix(o_1, max(o_1, vec3(0.80)), yt_); }
			if (f2 == 1) { o_2 = mix(o_2, max(o_2, vec3(0.80)), yt_); } }
		if (otlu) {      // sınırdaki ot tozlu ve seyrek: toprağa doğru kahverengileşir, toprak da ota doğru koyulaşır
			vec3 toz = kr[2] * vec3(0.76, 0.74, 0.58);
			fk[0] = mix(fk[0], toz, smoothstep(0.06, 0.50, 1.0 - otp) * 0.97);
		}
		vec3 cn = mix(fk[f1] * mix(vec3(1.0), o_1, dg), fk[f2] * mix(vec3(1.0), o_2, dg), gec);
		vec4 tt = mix(t1, t2, gec);
		// ---- çakıl: zeminin içinden kendi kubbesiyle çıkar. Dolgu yüksekliği payla iner; önce irilerin tepesi, sonra ufaklar görünür. Bulanık karışım yok
		float tas_ = 0.0;
		float tas_h = 0.0;
		if (ckl > 0.06) {
			float ac_ = 2.31;
			float mi_ = KT_M[4];
			float mf_ = KT_M[4] * 0.41;
			vec2 u4 = dondur(s, ac_) / mf_ + vec2(0.37, 0.61);
			vec4 rf = textureGrad(d_renk, vec3(u4, yn ? 4.0 : float(DK_NO[4])), dondur(sx, ac_) / mf_, dondur(sy, ac_) / mf_);
			vec4 tf = textureGrad(d_normal, vec3(u4, yn ? 4.0 : float(DK_NO[4])), dondur(sx, ac_) / mf_, dondur(sy, ac_) / mf_);
			vec4 ri = textureGrad(d_renk, vec3(s / mi_, yn ? 4.0 : float(DK_NO[4])), sx / mi_, sy / mi_);
			vec4 ti4 = textureGrad(d_normal, vec3(s / mi_, yn ? 4.0 : float(DK_NO[4])), sx / mi_, sy / mi_);
			vec3 ort4 = yn ? KT_ORT[4] : DK_ORT[DK_NO[4]];
			if (!yn) { rf.a = lum(rf.rgb / ort4) * 0.4; ri.a = lum(ri.rgb / ort4) * 0.4; }
			tf.rg = dondur(tf.rg - 0.5, -ac_) + 0.5;
			float oy_ = (vgur(p * 0.85 + 501.0) * 0.40 + vgur(p * 2.6 + 531.0) * 0.26 + vgur(p * 8.9 + 561.0) * 0.34 - 0.5) * 2.0;
			float pay4 = ckl + oy_ * 1.9 * ckl * (1.0 - ckl) + oy_ * 0.10;
			float dol = max(mix(1.02, -0.12, smoothstep(0.16, 0.60, pay4)), 1.05 - (ckl - 0.06) * 11.0) + 0.20 * (f1 == 0 ? 1.0 - gec : f2 == 0 ? gec : 0.0);
			dol += 0.62 * smoothstep(0.54, 0.66, vgur(p * 0.80 + 581.0) * 0.50 + vgur(p * 2.7 + 591.0) * 0.32 + vgur(p * 9.0 + 601.0) * 0.18) * smoothstep(0.35, 0.80, ckl);
			dol += 0.62 * (1.0 - smoothstep(0.38, 0.60, vgur(p * 0.23 + 821.0) * 0.62 + vgur(p * 0.71 + 831.0) * 0.38)) * (1.0 - smoothstep(0.50, 0.80, ckl)) * (1.0 - smoothstep(25.0, 45.0, dist));      // basılmış çıplak toprak ↔ çakıllı yer
			dol += 0.60 * (1.0 - smoothstep(0.34, 0.60, ckl)) * (1.0 - smoothstep(5.0, 9.0, dist));
			dol += 1.30 * (1.0 - smoothstep(5.5, 9.5, dist)) * (1.0 - smoothstep(0.58, 0.80, ckl + oy_ * 0.22));
			float alc_ = (1.0 - smoothstep(0.75, 1.30, CAMERA_POSITION_WORLD.y - wpos.y)) * (1.0 - smoothstep(6.0, 14.0, dist));      // diz hizasında dokudaki iri taş yassı görünür: iriyi ağ taşır
			float dol_i = dol + 1.3 * (1.0 - smoothstep(5.0, 8.5, dist)) + 0.34 + alc_ * 0.8 - 0.26 * smoothstep(0.45, 0.70, vgur(p * 0.62 + 211.0) * 0.55 + vgur(p * 1.9 + 241.0) * 0.45);
			float pt_ = mix(sqrt(length(dx) * length(dy)), max(length(dx), length(dy)), 0.35);
			float gf_ = 0.012 + 0.42 * smoothstep(0.004, 0.030, pt_);
			float gi_ = 0.012 + 0.42 * smoothstep(0.010, 0.075, pt_);
			float vf4 = smoothstep(dol - gf_, dol + gf_, rf.a);
			float vi4 = smoothstep(dol_i - gi_, dol_i + gi_, ri.a);
			float hlk = max(smoothstep(dol - gf_ - 0.10, dol, rf.a) * (1.0 - vf4) * (1.0 - smoothstep(0.004, 0.016, pt_)), smoothstep(dol_i - gi_ - 0.14, dol_i, ri.a) * (1.0 - smoothstep(0.010, 0.040, pt_))) * (1.0 - vi4);      // taşın toprağa girdiği yerde ince gölge
			vec3 q_f = max(rf.rgb / ort4, vec3(0.1));
			vec3 q_i = max(ri.rgb / ort4, vec3(0.1));
			vec3 q4 = mix(mix(q_f, vec3(1.0), ezk * 0.32), q_i, vi4);
			q4 = mix(q4, vec3(1.0), yatik * 0.65);
			q4 = pow(q4 - max(q4 - 1.06, vec3(0.0)) * 0.78, vec3(2.2));      // tek tük ak çakıl patlamasın
			q4 = mix(vec3(lum(q4)), q4, 0.7);
			tas_ = max(vf4, vi4);
			tas_h = mix(rf.a, ri.a, vi4);
			cn *= 1.0 - 0.28 * hlk;
			cn = mix(cn, mix(fk[3] * vec3(1.03, 1.0, 0.95), vec3(lum(fk[3])) * vec3(1.02, 0.95, 0.84), 0.85 * (1.0 - smoothstep(5.5, 9.0, dist))) * mix(vec3(1.0), q4, dg) * (0.80 + 0.32 * smoothstep(dol, dol + 0.30, rf.a + vi4)), tas_);
			tt.rg = mix(tt.rg, mix(tf.rg, ti4.rg, vi4), tas_);
		}
		vec2 ao1 = KT_AO[i1];
		vec2 ao2 = KT_AO[i2];
		float ezt_ = smoothstep(0.42, 0.14, dot(V, normalize(vec3(-ge_.x, 1.0, -ge_.y))));      // eğik bakışta toprağın çatlağı ve gölgesi siyah şeride uzar
		if (f1 == 1) { ao1 = mix(ao1, vec2(1.0, 0.0), max(ezt_ * 0.92, 0.35)); tt.rg = mix(tt.rg, vec2(0.5), ezt_ * 0.55 * (1.0 - gec) * (1.0 - tas_)); }
		if (f2 == 1) { ao2 = mix(ao2, vec2(1.0, 0.0), max(ezt_ * 0.92, 0.35)); tt.rg = mix(tt.rg, vec2(0.5), ezt_ * 0.55 * gec * (1.0 - tas_)); }
		cn *= tem;
		{ float tn_ = (1.0 - smoothstep(1.6, 5.0, dist)) * (1.0 - tas_ * 0.6);
			float pt3 = sqrt(length(dx) * length(dy));
			float ta_ = 1.0 - smoothstep(0.25, 0.8, pt3 * 150.0);      // 3–7 mm'lik ayrı taneler: açık kum tanesi, koyu kırıntı, aralarında çukur
			tn_ *= smoothstep(0.25, 0.70, otp);      // çıplak toprağın tanesini aşağıda taneler() verir
			ta_ *= smoothstep(0.25, 0.70, otp);
			cn *= 1.0 + (1.0 - tas_) * ta_ * (0.22 * smoothstep(0.70, 0.78, vgur(p * 188.0 + 31.0)) - 0.22 * smoothstep(0.68, 0.78, vgur(p * 171.0 + 77.0)) + (vgur(p * 46.0 + 57.0) - 0.5) * 0.10 + (vgur(p * 260.0 + 87.0) - 0.5) * 0.36);
			if (tn_ > 0.01) { cn *= 1.0 + ((vgur(p * 172.0) - 0.5) * 0.18 + (vgur(p * 419.0) - 0.5) * 0.30 * (1.0 - smoothstep(1.2, 2.6, dist))) * tn_; } }
		boy_ = mix(mix(r1.a, r2.a, gec), 0.35 + 0.55 * tas_h, tas_);
		c = mix(c_uz, cn, yakin);
		puruz = mix(puruz, mix(mix(KT_PZ[i1], KT_PZ[i2], gec), KT_PZ[4], tas_), yakin);
		ortme *= mix(1.0, clamp(mix(mix(ao1.x + ao1.y * r1.a, ao2.x + ao2.y * r2.a, gec), 0.62 + 0.55 * tas_h, tas_) * 1.08, 0.25, 1.0), yakin);
		vec2 eg = (tt.rg * 2.0 - 1.0);
		float tk1_ = mix(mix(0.22, 0.55, smoothstep(2.0, 4.5, dist)), 2.6, smoothstep(5.0, 10.0, dist));
		eg /= sqrt(max(1.0 - dot(eg, eg), 0.1));
		eg *= doku_kabartma * mix(mix(f1 == 1 ? tk1_ : 1.1, f2 == 1 ? tk1_ : 1.1, gec), mix(2.1, 1.4, smoothstep(0.65, 0.30, ckl)), tas_) * mix(0.35, 1.0, 1.0 - smoothstep(12.0, 50.0, dist)) * yakin * (1.0 - yatik * 0.8);
		td -= (ex * -eg.x + ey * -eg.y);
		ot_ic = mix(ot_m, mix(f1 == 0 ? 1.0 : 0.0, f2 == 0 ? 1.0 : 0.0, gec) * (1.0 - tas_), yakin);
	}

	// ---- ilk 7 m: ince tane, kesek ve ufak taş (hesapla); doku yaklaşınca yumuşamasın
	float yk = 1.0 - smoothstep(4.5, 8.5, dist);
	if (yk > 0.0) {
		float kb_ = ger.z > 1.5 ? smoothstep(0.012, 0.040, UV2.y) : smoothstep(0.02, 0.14, a.r) * (1.0 - smoothstep(0.40, 0.75, a.r));      // yolun kıyısı: ufalanmış toprak ve taş
		float cp = yk * (1.0 - ot_ic * 0.85 * (1.0 - kb_)) * (1.0 - kaya_m);
		float px = max(length(dx), length(dy));
		float pg_ = mix(sqrt(length(dx) * length(dy)), px, 0.35);      // eğik bakışta ince tane erken sönmesin
		float f1_ = 1.0 - smoothstep(0.3, 0.9, pg_ * 95.0);
		float f2_ = 1.0 - smoothstep(0.3, 0.9, pg_ * 260.0);
		vec2 e_ = vec2(0.0035, 0.0);
		float g0 = vgur(p * 95.0) * f1_ + vgur(p * 260.0) * 0.5 * f2_;
		float gx = vgur((p + e_.xy) * 95.0) * f1_ + vgur((p + e_.xy) * 260.0) * 0.5 * f2_;
		float gz = vgur((p + e_.yx) * 95.0) * f1_ + vgur((p + e_.yx) * 260.0) * 0.5 * f2_;
		float ciplak_ = 1.0 - smoothstep(0.2, 0.6, max(ot_ic, kb_ * 0.55));
		td -= vec3(gx - g0, 0.0, gz - g0) * 1.15 * cp * (1.0 - 0.45 * ciplak_);
		c *= mix(1.0, 1.0 + (g0 - 0.5 * f1_ - 0.25 * f2_) * mix(0.25, 0.56, 1.0 - ciplak_), cp * (1.0 - 0.25 * ciplak_));      // tane sönerken ortalama 1 kalır: zemin kararmaz
		if (cp > 0.02) {      // üç boy tane: 3 cm kesek, 1,2 cm kırıntı, 5 mm kum; her biri piksel altına inince söner
			float gv_ = smoothstep(0.36, 0.62, vgur(p * 1.1 + 641.0) * 0.55 + vgur(p * 3.7 + 651.0) * 0.45);      // gevşek kesekli yer ↔ basılmış düz yer
			float ku_ = mix(1.0, 0.45, clamp(serit_, 0.0, 1.0)) * (1.0 - 0.45 * smoothstep(0.15, 0.50, a.g)) * (1.0 - 0.6 * smoothstep(0.35, 0.8, ckl));
			vec2 eg_ = vec2(0.0);
			float ton_ = 0.0;
			float cuk_ = 0.0;
			for (int t_ = 0; t_ < 3; t_++) {
				float h_ = t_ == 0 ? 0.031 : t_ == 1 ? 0.0125 : 0.0056;
				float gr_ = (1.0 - smoothstep(0.28, 0.80, pg_ / h_)) * (t_ == 0 ? mix(0.25, 1.0, gv_) * mix(1.0, 0.45, clamp(serit_, 0.0, 1.0)) : 1.0);
				if (gr_ < 0.02) { continue; }
				vec4 tn4 = taneler(dondur(p, 0.4 + float(t_) * 1.1) + float(t_) * 5.3, h_, pg_, t_ == 0 ? 0.08 + 0.42 * gv_ : t_ == 1 ? 0.25 + 0.45 * gv_ : 0.75);
				eg_ += dondur(tn4.xy, -0.4 - float(t_) * 1.1) * gr_ * (t_ == 0 ? 0.34 : t_ == 1 ? 0.46 : 0.62);
				ton_ += tn4.z * gr_ * (t_ == 0 ? 0.12 : t_ == 1 ? 0.18 : 0.23);
				cuk_ = max(cuk_, tn4.w * gr_ * (t_ == 0 ? 0.28 : t_ == 1 ? 0.23 : 0.20) * mix(0.25, 1.0, smoothstep(0.40, 0.62, vgur(p * 1.7 + 681.0) * 0.6 + vgur(p * 6.1 + 691.0) * 0.4)));
			}
			float gc_ = cp * ku_ * (1.0 - smoothstep(0.35, 0.8, ot_ic));
			c *= 1.0 + gc_ * (ton_ - cuk_ + 0.07);
			td += vec3(eg_.x, 0.0, eg_.y) * gc_;
		}
		float dk = 0.0;
		float yo_ = (0.34 + 0.40 * smoothstep(0.35, 0.65, W.y) + 0.30 * kb_) * (1.0 - smoothstep(0.10, 0.40, ckl)) * (1.0 - 0.8 * smoothstep(0.02, 0.16, a.g));      // çakılın üstüne ikinci çakıl binmesin
		float s1_ = 1.0 - smoothstep(0.10, 0.24, px / 0.085);
		float s0_ = 1.0 - smoothstep(0.10, 0.24, px / 0.031);
		float dk0 = 0.0;
		vec4 k1_ = kirinti(p, 0.085, yo_ * 0.10 * s1_ * smoothstep(0.75, 1.30, CAMERA_POSITION_WORLD.y - wpos.y), px, dk);
		vec4 k0_ = kirinti(p + 7.3, 0.031, yo_ * s0_, px, dk0);
		k1_.z *= s1_;
		k0_.z *= s0_;
		dk = max(dk * s1_, dk0 * s0_);
		if (k1_.z < 0.5) { k1_ = mix(k0_, k1_, k1_.z); }
		float kk = k1_.z * cp;
		c *= 1.0 - 0.45 * dk * cp * (1.0 - k1_.z);
		c = mix(c, mix(kr[2], kr[4], 0.35 + 0.5 * k1_.w) * (0.62 + 0.62 * k1_.w), kk);
		td = mix(td, vec3(k1_.x, 0.0, k1_.y), kk * 0.9);
	}
	// ---- 2,5–28 m çıplak toprak: 9 cm topak, 24 cm kesek, 60 cm kabartı; yakındaki tane söndükçe bunlar devralır, zemin pürüzsüzleşmez
	if (dist > 2.0 && dist < 44.0 && kar < 0.9) {
		float cp2 = smoothstep(2.0, 5.0, dist) * (1.0 - smoothstep(26.0, 44.0, dist)) * (1.0 - smoothstep(0.3, 0.8, ot_ic)) * (1.0 - kaya_m) * (1.0 - 0.75 * clamp(serit_, 0.0, 1.0)) * (1.0 - 0.30 * smoothstep(0.35, 0.8, ckl));
		if (cp2 > 0.02) {
			float cz2 = 1.0 + 0.9 * smoothstep(0.04, 0.25, ckl);      // çakıl aralarındaki kum: tane tane ayrı tonda
			float pg2 = mix(sqrt(length(dx) * length(dy)), max(length(dx), length(dy)), 0.18);
			float pn2 = mix(sqrt(length(dx) * length(dy)), max(length(dx), length(dy)), 0.50);      // eğim erken söner: alçak güneşte satır satır parlamasın
			float gv2 = smoothstep(0.34, 0.64, vgur(p * 0.55 + 661.0) * 0.6 + vgur(p * 1.9 + 671.0) * 0.4);
			vec2 eg2 = vec2(0.0);
			float to2 = 0.0;
			float cu2 = 0.0;
			for (int t_ = 0; t_ < 3; t_++) {
				float h_ = t_ == 0 ? 0.090 : t_ == 1 ? 0.24 : 0.60;
				float gr_ = (1.0 - smoothstep(0.30, 0.90, pg2 / h_)) * mix(0.35, 1.0, gv2) * (t_ == 2 ? 0.7 : 1.0);
				if (gr_ < 0.02) { continue; }
				vec4 tn4 = taneler(dondur(p, 0.9 + float(t_) * 0.8) + float(t_) * 9.1, h_, pg2, 0.10 + 0.40 * gv2);
				eg2 += dondur(tn4.xy, -0.9 - float(t_) * 0.8) * gr_ * (1.0 - smoothstep(0.35, 1.0, pn2 / h_)) * (t_ == 0 ? 0.58 : t_ == 1 ? 0.48 : 0.28);
				to2 += tn4.z * gr_ * (t_ == 0 ? 0.14 : 0.13);
				cu2 = max(cu2, tn4.w * gr_ * (1.0 - smoothstep(0.10, 0.42, pn2 / h_)) * (1.0 - 0.8 * smoothstep(0.02, 0.16, a.g)) * (t_ == 0 ? 0.40 : t_ == 1 ? 0.32 : 0.14));
			}
			c *= (1.0 + cp2 * (to2 * cz2 - cu2 * mix(1.0, 1.35, cz2 - 1.0) + 0.05)) * mix(1.0, mix(1.07, 0.90, gv2), cp2 * smoothstep(0.05, 0.22, V.y));      // yatık bakışta alan tonu yatay şeride ezilmesin
			td += vec3(eg2.x, 0.0, eg2.y) * cp2;
		}
	}
	// ---- ilk 13 m: ot dibi. Koyu toprak üstünde tek tek sap, saman, kuru yaprak; ot azaldıkça seyrelir
	float otg = clamp((w[0] + w[1]) / max(tw, 0.001), 0.0, 1.0);
	float sy_ = 1.0 - smoothstep(9.0, 13.0, dist);
	if (sy_ > 0.0 && otg > 0.02 && kaya_m < 0.9) {
		float px = max(length(dx), length(dy));
		float pm = sqrt(length(dx) * length(dy));
		float ob = vgur(p * 2.7 + 5.0) * 0.55 + vgur(p * 7.5 + 55.0) * 0.45;      // öbeklenme
		float yo = clamp(otg * 1.15 + (ob - 0.5) * 1.1 * (1.0 - 0.4 * otg), 0.0, 1.0) * smoothstep(0.02, 0.20, otg);
		vec2 gy = dot(gunes, gunes) > 0.5 ? gunes.xz / max(gunes.y, 0.35) : vec2(0.5, 0.4);
		vec4 o = vec4(0.0);
		vec2 nr = vec2(0.0);
		float gl_ = 0.0;
		float sk = 1.0 - smoothstep(0.006, 0.013, pm);
		if (sk > 0.0) { saplar(p, 0.050, 0.046, 0.0015, yo * 0.62 * sk, pm, 3.0, gy, o, nr, gl_); saplar(dondur(p, 0.7), 0.061, 0.058, 0.0018, yo * 0.55 * sk, pm, 47.0, dondur(gy, 0.7), o, nr, gl_); }
		saplar(dondur(p, 2.1), 0.098, 0.092, 0.0022, yo * 0.42, pm, 83.0, dondur(gy, 2.1), o, nr, gl_);
		c *= 1.0 - sy_ * (0.20 * smoothstep(0.1, 0.8, otg) + 0.26 * gl_ * (1.0 - o.x));
		float kur_ = clamp(kuru_k * 0.9 + 0.22, 0.0, 0.92);
		vec3 sr = o.y < kur_ ? mix(k_ku * isi * 0.98, vec3(lum(k_ku)) * vec3(1.18, 1.0, 0.66), 0.35) * (0.70 + 0.55 * fract(o.y * 9.0)) : k_ot * isi * vec3(1.02, 0.94, 0.74) * (0.58 + 0.56 * fract(o.y * 7.0));
		sr = o.y > 0.94 ? kr[2] * 0.55 : sr;
		sr *= 0.72 + 0.40 * o.z;
		c = mix(c, sr, o.x * sy_ * 0.78);
		td = mix(td, vec3(nr.x, 0.0, nr.y) * 0.55, o.x * sy_ * 0.8);
		ot_ic = mix(ot_ic, 1.0, o.x * sy_);
	}
	if (dist < 9.0 && otg < 0.30 && kaya_m < 0.5 && kar < 0.9 && serit_ < 0.5) {      // çıplak toprakta tek tük saman çöpü: ölçeği okutur
		float pm = sqrt(length(dx) * length(dy));
		vec4 o = vec4(0.0);
		vec2 nr = vec2(0.0);
		float gl_ = 0.0;
		float yo = smoothstep(0.46, 0.70, vgur(p * 0.9 + 1201.0) * 0.6 + vgur(p * 3.1 + 1211.0) * 0.4) * (1.0 - smoothstep(6.0, 9.0, dist)) * (1.0 - smoothstep(0.10, 0.40, ckl)) * (1.0 - smoothstep(0.25, 0.60, a.g));
		vec2 gy = dot(gunes, gunes) > 0.5 ? gunes.xz / max(gunes.y, 0.35) : vec2(0.5, 0.4);
		if (yo > 0.02) {
			saplar(dondur(p, 1.3), 0.085, 0.075, 0.0016, yo * 0.34, pm, 137.0, dondur(gy, 1.3), o, nr, gl_);
			c *= 1.0 - 0.30 * gl_ * (1.0 - o.x);
			c = mix(c, vec3(lum(kr[1])) * vec3(1.40, 1.22, 0.84) * (0.62 + 0.70 * o.y), o.x * 0.85);
		}
	}
	if (dist > 3.0 && dist < 36.0 && ckl < 0.5 && kaya_m < 0.5 && kar < 0.9) {
		float pm = sqrt(length(dx) * length(dy));
		float kv = smoothstep(3.0, 6.0, dist) * (1.0 - smoothstep(24.0, 36.0, dist)) * (1.0 - 0.45 * serit_) * (1.0 - cm_) * (1.0 - 0.85 * smoothstep(0.02, 0.16, a.g));
		float lk = smoothstep(0.52, 0.72, vgur(p * 0.55 + 15.0) * 0.6 + vgur(p * 1.6 + 45.0) * 0.4 + tn.x * 0.20);      // 1–2 m'lik açık toprak
		c = mix(c, kr[2] * (0.86 + 0.30 * boy_), lk * kv * 0.62 * otg);
		float dk_ = 0.0;
		float s3 = 1.0 - smoothstep(0.10, 0.26, pm / 0.27);
		float ko = smoothstep(0.50, 0.74, vgur(p * 0.8 + 25.0) * 0.55 + vgur(p * 2.6 + 65.0) * 0.45);      // öbek öbek, aralar boş
		vec4 k3 = kirinti(p + 3.7, 0.27, (0.02 + 0.62 * ko) * (0.35 + 0.65 * (1.0 - otg * (1.0 - lk))) * s3, pm, dk_);
		float s4 = 1.0 - smoothstep(0.10, 0.26, pm / 0.13);
		if (s4 > 0.0 && k3.z < 0.5) { float dk4 = 0.0; vec4 k4 = kirinti(p + 9.1, 0.13, (0.05 + 0.60 * ko) * (0.35 + 0.65 * (1.0 - otg * (1.0 - lk))) * s4, pm, dk4); k4.z *= s4; if (k4.z > k3.z) { k3 = k4; } dk_ = max(dk_, dk4 * s4); }
		c *= 1.0 + kv * (1.0 - ot_ic) * ((vgur(p * 4.3 + 35.0) - 0.5) * 0.34 + (vgur(p * 11.0 + 75.0) - 0.5) * 0.30 * s4);
		c *= 1.0 - 0.45 * dk_ * kv * s3 * (1.0 - k3.z);
		c = mix(c, mix(kr[5], kr[2], 0.35) * (0.60 + 0.50 * k3.w), k3.z * kv * s3);
		td = mix(td, vec3(k3.x, 0.0, k3.y) * 0.8, k3.z * kv * s3 * 0.9);
		ot_ic *= 1.0 - k3.z * kv * s3;
	}
	{ float tpu_ = smoothstep(0.14, 0.36, V.y) * smoothstep(35.0, 60.0, dist); c *= mix(1.0 - 0.07 * iz * gn_, 1.0 + 0.16 * iz, tpu_); }
	if (ger.z > 1.5) {      // gerçek kesit: taban basılmış ve ince, dudak kuru, ufalanmış, açık
		float dk_ = smoothstep(0.018, 0.050, UV2.y + tn.x * 0.020) * (1.0 - cm_);
		c *= mix(vec3(0.90, 0.88, 0.85), vec3(1.10, 1.08, 1.03), dk_);
		c *= 1.0 - 0.26 * (1.0 - smoothstep(0.0, 0.012, abs(UV2.y - 0.010) + tn.y * 0.006)) * (1.0 - cm_);      // duvar dibinde toplanan ince gölge ve nem
	}
	{      // iz tabanı: katmanın iri koyu benekleri yatışır, sürekli bir şerit okunur
		float it_ = smoothstep(0.55, 0.88, a.r) * (1.0 - cm_);
		c = mix(c, kr[8] * 1.20, it_ * 0.22);
		c *= mix(vec3(1.0), vec3(1.16, 1.15, 1.13), it_ * (1.0 - gn_) * (1.0 - smoothstep(24.0, 40.0, dist)));      // basılmış taban: açık, tozlu
	}
	{      // izin duvarı (koyu, ince) ve dışındaki kabarık dudak (açık, ufalanmış)
		float yz_ = (ger.z > 1.5 ? 0.0 : 1.0) * (1.0 - gn_) * (1.0 - smoothstep(22.0, 38.0, dist)) * (1.0 - cm_);
		float kr2 = a.r + (vgur(p * 5.0 + 9.0) - 0.5) * 0.16;
		yz_ *= smoothstep(0.10, 0.30, length(yol_e));      // yatık, sığlaşmış izde koyu bant yok
		c *= 1.0 - 0.24 * yz_ * smoothstep(0.38, 0.48, kr2) * (1.0 - smoothstep(0.54, 0.68, kr2));
		c *= 1.0 + 0.20 * yz_ * smoothstep(0.12, 0.24, kr2) * (1.0 - smoothstep(0.32, 0.40, kr2));
	}
	if (dot(gunes, gunes) > 0.5) { c *= 1.0 - clamp(dot(yol_e, gunes.xz) * 2.0, -0.30, 0.32) * (1.0 - smoothstep(24.0, 40.0, dist)); }
	c *= mix(vec3(1.0), vec3(1.26, 1.22, 1.13), (1.0 - ot_ic) * (1.0 - smoothstep(60.0, 110.0, dist)) * (1.0 - serit_) * (1.0 - cm_));      // kuru toprak güneşte surun taşı kadar aydınlık
	c *= mix(vec3(1.0), vec3(0.90, 0.87, 0.83), smoothstep(0.60, 0.92, a.r) * 0.6 * gn_ * (1.0 - smoothstep(20.0, 45.0, dist)));      // basılmış iz: biraz koyu, sıkı
	c = mix(c, vec3(lum(c)) * vec3(1.18, 1.0, 0.72) * 0.94, yol_m * smoothstep(14.0, 40.0, dist) * 0.45);      // uzaklaşan yol kızıl leke gibi durmasın
	if (dist > 4.0 && dist < 130.0) {
		float ks = smoothstep(4.0, 11.0, dist) * (1.0 - smoothstep(75.0, 130.0, dist)) * (1.0 - ot_ic * mix(0.35, 0.80, yesil)) * (1.0 - serit_) * (1.0 - cm_) * (1.0 - 0.85 * yol_m);
		float l1 = vgur(p * 0.36 + 21.0) * 0.5 + vgur(p * 0.93 + 61.0) * 0.3 + (tn.x + tn.y) * 0.45 + 0.10;
		ks *= mix(mix(0.55, 0.48, 1.0 - ot_ic), 1.0, smoothstep(30.0, 60.0, dist));
		float l2 = vgur(p * 0.21 + 121.0) * 0.55 + vgur(p * 1.35 + 161.0) * 0.45;
		c *= mix(vec3(1.0), mix(vec3(0.70, 0.67, 0.61), vec3(1.26, 1.24, 1.17), smoothstep(0.30, 0.70, l1 * 0.62 + vgur(p * 0.13 + 191.0) * 0.38)) * mix(vec3(1.05, 0.98, 0.90), vec3(0.98, 1.0, 1.05), smoothstep(0.35, 0.65, l2)), ks);
	}
	td -= vec3(yol_e.x, 0.0, yol_e.y);
	// 42 m'den uzak: baskın katmanın 4 kat büyütülmüş tek okuması. Yakındaki desen solarken zemin düz boya kalmasın
	if (dist > 42.0 && dist < 520.0 && yanli < 0.98 && doku_var > 0.5 && doku_yeni > 0.5) {
		int iu = ckl > 0.5 ? 4 : i1;
		float mu_ = KT_M[iu] * 4.3;
		vec4 ru = textureGrad(d_renk, vec3(dondur(p, 0.74) / mu_, float(iu)), dondur(dx, 0.74) / mu_, dondur(dy, 0.74) / mu_);
		float ku = clamp(lum(ru.rgb) / lum(KT_ORT[iu]), 0.35, 1.7);
		c *= mix(1.0, ku * ku, (1.0 - yakin) * (1.0 - smoothstep(300.0, 520.0, dist)) * 0.85 * (1.0 - 0.80 * smoothstep(0.22, 0.42, V.y) * ot_ic) * (1.0 - yanli) * (1.0 - yatik * 0.85));
		boy_ = mix(ru.a, boy_, yakin);
	}
	if (dist > 40.0 && dist < 420.0) {      // katman okunmayan uzaklıkta ince tane: tepeden bakınca zemin bulanık boya kalmasın
		vec3 sn = 1.0 - smoothstep(vec3(0.32), vec3(0.95), px0 * mix(1.0, 0.60, smoothstep(0.25, 0.45, V.y)) * vec3(1.15, 2.7, 5.9));
		float gt = (vgur(p * 1.15 + 401.0) - 0.5) * 0.34 * sn.x + (vgur(p * 2.7 + 431.0) - 0.5) * 0.40 * sn.y + (vgur(p * 5.9 + 461.0) - 0.5) * 0.42 * sn.z;
		c *= 1.0 + gt * mix(0.62, 1.05, smoothstep(0.25, 0.45, V.y) * (1.0 - 0.5 * ot_ic)) * smoothstep(40.0, 66.0, dist) * (1.0 - yanli) * (1.0 - yatik) * (1.0 - cm_);
	}
	float tpk_ = smoothstep(0.16, 0.34, V.y - dot(ge_, V.xz)) * smoothstep(38.0, 58.0, dist) * (1.0 - smoothstep(190.0, 330.0, dist)) * (1.0 - yol_m) * (1.0 - cm_) * (1.0 - serit_);
	if (dist > 24.0) {      // kuru sarı, taze yeşil ve çıplak alanlar: benek halısı yerine okunur büyük parçalar
		float bg_ = smoothstep(24.0, 44.0, dist) * (1.0 - yol_m) * (1.0 - serit_);
		c *= mix(vec3(1.0), mix(mix(vec3(1.22, 1.08, 0.78), vec3(1.10, 1.04, 0.82), uzak), vec3(0.80, 0.86, 0.70), yanli > 0.0 ? mix(aln.x, smoothstep(0.30, 0.70, aln.x * 0.62 + yangur(wd + 1231.0, yd_, 1.15) * 0.42 + yangur(wd + 1261.0, yd_, 0.45) * 0.24 - 0.14), yanli * uzak) : aln.x), bg_ * ot_ic * 0.90 * (1.0 - 0.60 * tpk_));
		c = mix(c, kr[2] * vec3(1.02, 0.98, 0.86) * (0.80 + 0.40 * O.x), aln.y * bg_ * mix(0.75, 0.42, uzak) * (1.0 - kaya_m) * (1.0 - 0.9 * tpk_));
		c *= mix(1.0, 0.78 + 0.42 * smoothstep(0.25, 0.75, aln.z), bg_ * (1.0 - uzak));
	}
	c = mix(c, vec3(lum(c)) * vec3(1.09, 1.0, 0.76), 0.62 * smoothstep(0.22, 0.50, V.y) * uk_ * ot_ic);      // tepeden bakınca kuru ot altın sarısı değil saman
	vec3 bkg_ = vec3(normalize(V.xz + 1e-6), V.y);
	if (tpk_ > 0.01 && kar < 0.9) {      // 60 m yukarıdan: 0,5–3 m'lik ot öbeği, saman, taş; ışığı ve gölgesiyle
		vec2 gy = dot(gunes, gunes) > 0.5 ? normalize(gunes.xz + 1e-4) : vec2(0.7, 0.7);
		float km1 = smoothstep(0.34, 0.62, vgur(p / 12.0 + 711.0) * 0.6 + vgur(p / 4.2 + 731.0) * 0.4);
		float ott = clamp(ot_ic * 1.1, 0.0, 1.0);
		// ot adaları: 2–8 m'lik gür öbek, kenarı dişli; güneşe bakan kıyısı açık, öbür yanına gölgesi düşer; arada kısa ot ve toprak açıklığı
		vec2 pg3_ = p + gy * 0.80;
		float ad0_ = vgur(p / 6.1 + 811.0) * 0.46 + vgur(p / 2.3 + 821.0) * 0.32 + vgur(p / 0.80 + 831.0) * 0.22;
		float ad1_ = vgur(pg3_ / 6.1 + 811.0) * 0.46 + vgur(pg3_ / 2.3 + 821.0) * 0.32 + vgur(pg3_ / 0.80 + 831.0) * 0.22;
		float ada_ = smoothstep(0.490, 0.525, ad0_);
		float adg_ = smoothstep(0.490, 0.540, ad1_) * (1.0 - ada_);
		float adi_ = ada_ * (1.0 - smoothstep(0.470, 0.540, ad1_));
		float acl_ = 1.0 - smoothstep(0.375, 0.395, ad0_ + (vgur(p * 2.3 + 861.0) - 0.5) * 0.10);
		float adw_ = tpk_ * ott;
		c = mix(c, kr[2] * vec3(1.02, 1.0, 0.94) * (0.80 + 0.45 * vgur(p * 1.3 + 851.0)), acl_ * adw_ * 0.62);
		vec4 t1_ = tepe_obek(p, 2.6, (0.05 + 0.34 * km1) * mix(0.25, 1.5, ada_), gy, px0, 1.0, bkg_);
		vec4 t2_ = tepe_obek(p + 31.0, 1.05, mix(0.12, 0.14 + 0.38 * km1, ott), gy, px0, ott, bkg_);
		vec3 k_a = mix(kr[1] * vec3(1.08, 1.04, 0.92), kr[0] * vec3(1.05, 1.02, 0.74), smoothstep(0.30, 0.70, t2_.z * 0.45 + aln.x * 0.55));
		vec3 k_b = mix(kr[0] * vec3(0.86, 0.90, 0.62), kr[1] * vec3(1.15, 1.06, 0.78), step(0.72, t1_.z));
		k_b = mix(k_b, kr[0] * vec3(0.50, 0.58, 0.40) * (0.70 + 0.60 * vgur(p * 4.1 + 791.0)), step(fract(t1_.z * 5.9), 0.46));      // tek tek koyu çalı: yukarıdan bakışa ölçek verir
		vec3 k_t = mix(kr[2] * 1.05, kr[4], 0.55) * (0.85 + 0.5 * t2_.z);
		{ vec2 bn_ = 1.0 - smoothstep(vec2(0.25), vec2(0.75), px0 * vec2(2.9, 6.1) * 0.55);
			c *= 1.0 + tpk_ * ((vgur(p * 2.9 + 751.0) - 0.5) * 0.62 * bn_.x + (vgur(p * 6.1 + 771.0) - 0.5) * 0.62 * bn_.y); }
		c *= 1.0 - tpk_ * 0.86 * max(t2_.w * (1.0 - t2_.x) * 0.85, t1_.w * (1.0 - t1_.x));
		c = mix(c, mix(k_t, k_a, step(fract(t2_.z * 9.1), mix(0.45, 1.0, ott))) * mix(0.42, 1.36, t2_.y), t2_.x * tpk_ * mix(0.78, 0.90, ott));
		c = mix(c, k_b * mix(0.36, 1.32, t1_.y), t1_.x * tpk_ * ott * 0.92);
		float t3k = tpk_ * (1.0 - smoothstep(105.0, 185.0, dist));
		if (t3k > 0.02) {      // en ince boy: 25 cm'lik tutam ve taş
			for (int t_ = 0; t_ < 2; t_++) {      // iki kat tutam yeri örter: renk alanı sulu boya gibi akmaz, tutam tutam değişir
				vec4 t3_ = tepe_obek(p * (t_ == 0 ? 1.0 : 1.13) + (t_ == 0 ? 67.0 : 167.0), t_ == 0 ? 0.46 : 0.70, mix(0.46, mix(mix(0.62, 0.95, ada_), 0.40, acl_), ott), gy, px0, 1.0, bkg_);
				float ye_ = smoothstep(0.30, 0.70, aln.x);
				float bit_ = step(fract(t3_.z * 3.7 + 0.13), mix(0.70, 1.0, ott));      // seyrek yerde de tutam tutamdır: ot rengi toprakla karışıp boyaya dönmez
				ye_ *= mix(0.30, 1.0, ott);
				vec3 k_y = t3_.z < 0.07 ? kr[2] * vec3(1.10, 1.02, 0.86) : fract(t3_.z * 7.3) < ye_ ? kr[0] * vec3(0.98, 1.04, 0.70) : kr[1] * vec3(1.07, 1.03, 0.93);
				c *= 1.0 - t3k * mix(0.30, 0.42, ott) * t3_.w * (1.0 - t3_.x);
				c = mix(c, mix(k_t, k_y * (0.72 + 0.56 * fract(t3_.z * 13.7)), bit_) * mix(0.50, 1.30, t3_.y), t3_.x * t3k * mix(0.74, 0.86, ott));
			}
		}
		vec3 adr_ = mix(vec3(1.00, 0.97, 0.88), vec3(0.72, 0.84, 0.66), smoothstep(0.42, 0.58, aln.x * 0.5 + vgur(p / 9.0 + 841.0) * 0.5));      // her ada kendi renginde: saman ya da yeşil
		c *= mix(vec3(1.0), mix(vec3(1.13, 1.08, 0.96), adr_ * 0.92, ada_), adw_ * (1.0 - acl_));
		c *= (1.0 + 0.34 * adi_ * adw_) * (1.0 - 0.50 * adg_ * adw_);
	}
	{      // yukarıdan yolun kabartısı: taban basık, güneşe bakan kıyısı açık, öbür kıyısı gölgeli. Maskenin ekran türevinden: doku okuması eklemez
		float yk_ = smoothstep(0.14, 0.36, V.y) * smoothstep(38.0, 58.0, dist) * (1.0 - smoothstep(170.0, 280.0, dist)) * (1.0 - kar);
		float mr_ = a.r - 0.8 * a.g;
		vec2 md_ = vec2(dFdx(mr_), dFdy(mr_));
		if (yk_ > 0.01) {
			float dt_ = dx.x * dy.y - dx.y * dy.x;
			vec2 gm_ = abs(dt_) > 1e-9 ? vec2(md_.x * dy.y - md_.y * dx.y, md_.y * dx.x - md_.x * dy.x) / dt_ : vec2(0.0);
			vec2 gy3 = dot(gunes, gunes) > 0.5 ? normalize(gunes.xz + 1e-4) : vec2(0.7, 0.7);
			float kb_ = clamp(dot(gm_, gy3) * 0.85, -1.0, 1.0);      // maske güneşe doğru artıyorsa yüzey güneşe doğru iner: ışığı alır; karşı duvar gölgede
			c *= 1.0 + yk_ * (kb_ > 0.0 ? 0.24 * kb_ : 0.46 * kb_) * (0.6 + 0.8 * vgur(p * 0.9 + 1231.0));
		}
	}
	{      // yukarıdan yol: basılmış açık toprak, eşelenmiş koyu yer, ezilmiş ot kalıntısı, tek tük taş
		float ym_ = yol_m * smoothstep(0.14, 0.36, V.y) * smoothstep(38.0, 58.0, dist) * (1.0 - smoothstep(190.0, 330.0, dist)) * (1.0 - cm_) * (1.0 - kar);
		if (ym_ > 0.02) {
			vec4 dl_ = vec4(vgur(p / 7.0 + 511.0), vgur(p / 2.3 + 521.0), vgur(p / 0.85 + 531.0), vgur(p / 0.36 + 541.0));
			float bs_ = smoothstep(0.55, 0.92, a.r);
			float yt2 = smoothstep(0.38, 0.62, dl_.x * 0.38 + dl_.y * 0.32 + dl_.z * 0.20 + dl_.w * 0.10);
			c *= mix(vec3(1.0), mix(vec3(0.76, 0.71, 0.64), vec3(1.18, 1.15, 1.08), yt2) * mix(0.80, 1.20, bs_), ym_);
			vec2 gy2 = dot(gunes, gunes) > 0.5 ? normalize(gunes.xz + 1e-4) : vec2(0.7, 0.7);
			vec4 ko_ = tepe_obek(p + 211.0, 0.62, (1.0 - bs_) * mix(0.10, 0.62, smoothstep(0.42, 0.66, dl_.y * 0.6 + dl_.x * 0.4)) + 0.03, gy2, px0, 1.0, bkg_);
			c *= 1.0 - 0.34 * ym_ * ko_.w * (1.0 - ko_.x);
			c = mix(c, mix(kr[0] * vec3(0.92, 0.94, 0.66), kr[1] * vec3(1.12, 1.03, 0.78), step(0.45, ko_.z)) * mix(0.55, 1.25, ko_.y), ko_.x * ym_ * 0.80);
			vec4 ts_ = tepe_obek(p + 307.0, 0.80, 0.10, gy2, px0, 0.0, bkg_);
			c *= 1.0 - 0.30 * ym_ * ts_.w * (1.0 - ts_.x);
			c = mix(c, mix(kr[4], kr[2], 0.4) * mix(0.70, 1.45, ts_.y), ts_.x * ym_ * 0.8);
		}
	}
	{ vec3 or_ = mix(kr[0], kr[2], 0.40) * 0.74;      // tepeden: açık-koyu aralığı
		float tk_ = smoothstep(0.16, 0.34, V.y) * smoothstep(45.0, 80.0, dist) * (1.0 - 0.6 * yol_m);
		c = max(mix(c, or_ + (c - or_) * 1.30, tk_), c * 0.35); }
	ortme *= 1.0 - 0.38 * oy_g * smoothstep(0.10, 0.90, oyuk);
	float yam = mix(0.30, 1.0, smoothstep(0.02, 0.16, length(N0.xz) / max(N0.y, 0.1)));      // düz ovada oluk olmaz
	// ---- orta ve uzak ölçek: ton dalgası, oyuk koyuluğu, patika
	float ds = smoothstep(6.0, 40.0, dist);
	float ince = 0.0;
	float kume_ = 1.0;
	if (dist > 70.0) {      // 30–80 m'lik çıplak ot açıklıkları, aralarında sık çalılık
		vec2 kp = yanli > 0.5 ? (yd_.y > 0.5 ? vec2(wd.x, wpos.y * 4.0) : vec2(wd.y + 41.0, wpos.y * 4.0)) : wpos.xz;
		kume_ = mix(1.0, smoothstep(0.34, 0.60, vgur(kp / 44.0 + 11.0) * 0.58 + vgur(kp / 15.0 + 31.0) * 0.42), smoothstep(70.0, 130.0, dist));
	}
	kume_ = clamp(kume_ + 0.85 * smoothstep(0.10, 0.60, oyuk) * smoothstep(70.0, 130.0, dist), 0.0, 1.0);      // çukur nemli: çalı oraya toplanır, koyuluğun sebebi görünür
	{      // çıplak toprak: kuru açık sırt, nemli koyu çukur (3–10 m); ışığı da ona göre döner
		float ct_ = (1.0 - ot_ic) * (1.0 - kaya_m) * (1.0 - serit_) * (1.0 - cm_) * (1.0 - 0.6 * smoothstep(0.3, 0.7, ckl)) * (1.0 - smoothstep(45.0, 80.0, dist)) * smoothstep(1.0, 3.0, dist);
		if (ct_ > 0.02) {
			vec2 bz = vec2(vgur(p * 0.17 + 941.0), vgur(p * 0.52 + 951.0));
			c *= mix(vec3(1.0), mix(vec3(0.76, 0.73, 0.68), vec3(1.10, 1.07, 1.01), smoothstep(0.37, 0.57, bz.x * 0.42 + bz.y * 0.28 + vgur(p * 2.1 + 961.0) * 0.17 + vgur(p * 7.3 + 971.0) * 0.13)), ct_ * 0.85);
			td -= vec3(vgur(p * 0.52 + 951.0 + vec2(0.16, 0.0)) - bz.y, 0.0, vgur(p * 0.52 + 951.0 + vec2(0.0, 0.16)) - bz.y) * 1.1 * ct_;
		}
	}
	c *= 0.86 + 0.28 * smoothstep(0.25, 0.75, O.x * 0.5 + mb.r * 0.5);
	if (yanli > 0.0) {
		ince = (yangur(wd + 510.0, yd_, 0.95) - 0.5) * (1.0 - smoothstep(190.0, 420.0, dist)) + (yangur(wd + 610.0, yd_, 0.42) - 0.5) * 0.8 * (1.0 - smoothstep(150.0, 300.0, dist));
		c *= 1.0 + yanli * (yg * 0.45 + ince * mix(1.45, 0.70 + 0.25 * (1.0 - kume_), ot_ic));
	}
	float hc = 1.0 - smoothstep(0.08, 0.42, q1.b);                 // 0,8 m'lik hücre: ot öbeği tepesi
	c *= mix(1.0, 0.84 + 0.30 * hc * (0.6 + 0.8 * q1.a), ot_ic * ds * (1.0 - smoothstep(120.0, 420.0, dist)) * 0.8 * (1.0 - yatik));
	float uk = smoothstep(50.0, 140.0, dist);
	c *= mix(1.0, 0.86, uk * smoothstep(0.0, 0.7, ot_ic));
	c *= mix(vec3(1.0), mix(vec3(0.80, 0.81, 0.62), vec3(0.78, 0.75, 0.55), ot_ic), uk);
	c *= mix(vec3(1.0), vec3(1.13, 1.0, 0.80), uk * ot_ic * 0.7);
	c *= mix(vec3(1.0), mix(vec3(1.30, 1.18, 0.88), vec3(0.86, 0.92, 0.84), kume_), uk * ot_ic * (0.45 + 0.55 * yatik));
	c = mix(c, c * mix(vec3(0.84, 0.92, 0.72), vec3(0.70, 0.80, 0.56), yam * yam), (1.0 - 0.75 * smoothstep(0.10, 0.30, V.y)) * smoothstep(0.05, 0.50, oyuk + (yg * 0.55 + ince * 0.5) * yanli) * uk * mix(0.50 + 0.40 * yatay_, 0.12, yanli));
	c = mix(c, c * vec3(1.46, 1.28, 0.98), mix(clamp(-oyuk * 1.4, 0.0, 1.0), smoothstep(0.42, 0.52, -oyuk * 0.55 + yg * 1.1 + ince * 1.4), yanli) * uk * mix(0.8, 0.16, yanli) * yam);      // çıplak sırtın kıyısı ot ve taşla kırık
	c = mix(c, c * vec3(1.16, 1.12, 1.06), yol_m * uk * 0.8);
	c = mix(c, kr[6] * vec3(0.90, 0.83, 0.71) * (0.80 + 0.36 * smoothstep(0.28, 0.72, yangur(wd + 1101.0, yd_, 3.6) * 0.6 + yangur(wd + 1131.0, yd_, 1.1) * 0.4)) * (0.98 + 0.40 * (vgur(vec2(wpos.x + wpos.z * 0.7, dy_su * 5.0) / 6.0) - 0.5) + 0.22 * smoothstep(0.8, 1.8, dy_su)) * (1.0 + (yangur(wd + 1151.0, yd_, 0.40) - 0.5) * 0.50 * (1.0 - smoothstep(180.0, 320.0, dist))), kuru_kum * 0.85);
	{      // kumsalın üst kıyısı: seyrek kuru ot ve toprak kuma parça parça iner
		float gc_ = exp(-pow((ust_ + 0.35) / 0.85, 2.0)) * smoothstep(60.0, 140.0, dist) * smoothstep(0.44, 0.60, yangur(wd + 431.0, yd_, 3.1) * 0.55 + yangur(wd + 451.0, yd_, 0.9) * 0.45);
		c = mix(c, mix(kr[1] * vec3(1.05, 1.0, 0.80), kr[2], 0.35), gc_ * 0.75 * (1.0 - smoothstep(5.0, 6.4, dy_su)));
	}
	c = mix(c, mix(kr[3], kr[2], 0.45) * (0.70 + 0.9 * ince), kesik * 0.92);
	c *= 1.0 - 0.55 * yosun;
	c *= 1.0 - 0.07 * uk * smoothstep(0.04, 0.22, a.r) * (1.0 - smoothstep(0.30, 0.55, a.r));
	float pt = smoothstep(0.10 + 0.55 * O.x, 0.62 + 0.45 * O.x, mb.g + (Q.x - 0.5) * 0.35) * smoothstep(0.22, 0.40, Q.y * 0.5 + O.y * 0.5) * patika * smoothstep(70.0, 150.0, dist) * (1.0 - kaya_m) * smoothstep(4.0, 6.0, dy_su) * (1.0 - clamp(cignenme * 2.0, 0.0, 1.0) * 0.4);
	c = mix(c, mix(k_to, k_ca, 0.45) * (0.62 + 0.55 * Q.x), pt * smoothstep(-0.20, 0.16, yg + (O.y - 0.5) * 0.9) * 0.56);

	vec4 yr = vec4(0.0);
	if (yanli > 0.0 && dist < 520.0 && dy_su > 0.5) {
		bool zb = yam_.y > 0.5;
		yr = yarik(zb ? wpos.x : wpos.z + 510.0, dy_su, dist * 0.0007);
		yr *= yanli * smoothstep(0.55, 0.85, abs(zb ? V.z : V.x) / max(length(V.xz), 1e-3)) * smoothstep(0.05, 0.22, abs(yam_.y - 0.5))      // yandan görülen yüzde yatak çizgi çizgi sıkışırdı
			 * (1.0 - smoothstep(360.0, 520.0, dist)) * smoothstep(0.08, 0.14, length(ge_)) * (1.0 - serit_);
		float kes = smoothstep(0.34, 0.54, yangur(wq + 222.0, yam_, 9.0) * 0.6 + yangur(wq + 262.0, yam_, 2.1) * 0.4 + (yr.w - 0.5) * 0.10);
		yr.x *= mix(0.10, 1.0, kes) * smoothstep(0.10, 0.45, yr.x + (yangur(wq + 282.0, yam_, 1.1) - 0.5) * 0.7);
		yr.yz *= mix(0.12, 0.30, kes);
		c = mix(c, mix(kr[2], kr[6], 0.20) * vec3(1.02, 0.94, 0.80) * (0.80 + 1.3 * ince + 0.35 * yg), clamp(yr.x, 0.0, 1.0) * 0.45);
		c *= 1.0 - 0.14 * yr.w;
		ot_ic *= 1.0 - 0.8 * yr.x;
	}
	// ---- normal
	vec2 mn = yam * (ma.ag * 2.0 - 1.0) * makro_kivrim * makro_var * (1.0 + 1.3 * smoothstep(110.0, 260.0, dist)) * (1.0 - 0.75 * oy_g) * (1.0 - 0.72 * smoothstep(0.12, 0.32, V.y));      // tepeden bakışta sahipsiz koyu leke
	mn *= mix(1.0, smoothstep(0.03, 0.20, V.y - dot(ge_, V.xz)), smoothstep(80.0, 160.0, dist));
	mn *= min(1.0, (0.04 + 2.6 * length(N0.xz) / max(N0.y, 0.2)) / max(length(mn), 1e-3));      // hafif ovada yüz güneşten tümüyle dönmesin (mor leke)
	vec2 km = mn - oy_e;
	km *= min(1.0, mix(0.04 + 0.45 * length(ge_), 8.0, yatay_) / max(length(km), 1e-3));      // yukarıdan bakışta kabartma, yerin kendi eğimini aşmasın (ovada kara leke yapıyordu)
	km -= yam_.y > 0.5 ? vec2(yr.y, yr.z * ge_.y) : vec2(yr.z * ge_.x, yr.y);
	vec3 nw = normalize(N0 / max(N0.y, 0.2) + td + vec3(km.x, 0.0, km.y) * (1.0 - kesik) + vec3(N0.x, 0.0, N0.z) * kesik * 5.0);      // kesik dik durur

	vec3 Ng = normalize(cross(dFdy(wpos), dFdx(wpos)));                    // gerçek yüz: ışın kesişimi abartılı makro normalden değil bundan
	Ng *= Ng.y < 0.0 ? -1.0 : 1.0;
	vec2 egm = ger.z > 0.99 ? ger.xy : -Ng.xz / max(Ng.y, 0.2);
	float ufk = ger.z > 0.99 ? V.y - dot(egm, V.xz) : V.y + dot(N0.xz, V.xz) / max(N0.y, 0.2);      // 0: tepe çizgisi
	// tepe çizgisine kalan zemin yüksekliği (m) = ufk² / (2·eğrilik); obekler() bunu öbeğin dibinde hesaplar
	float ddy = dFdy(dist);
	float egr_ = abs(ddy) > 1e-4 ? -dFdy(ufk) / ddy : 0.0;
	float egr = max(egr_, 0.0022);
	// ---- uzak öbekler (çalı, koru; 60 m'den yakında otun koyu öbeğine yatar)
	float gk = 1.0;
	float kume = kume_;
	float tasli = 0.0;
	float cw = 0.0;
	if (cali > 0.0 && dist > 45.0 && kar < 0.9) {
		float kalk = max(smoothstep(95.0, 150.0, dist), 0.62 * smoothstep(0.30, 0.42, V.y) * smoothstep(50.0, 62.0, dist));      // yukarıdan bakışta ön plana ölçek veren tek tek çalı
		float bos = (1.0 - smoothstep(0.38, 0.55, 1.0 - Ng.y)) * (1.0 - clamp(a.r * 2.5 + a.b + a.a + a.g, 0.0, 1.0)) * (1.0 - clamp(cignenme * 1.6, 0.0, 0.85));
		float yer = bos * smoothstep(1.9, 3.6, dy_su) * (0.35 + 0.65 * smoothstep(-0.03, 0.02, yd));
		float tas = bos * (1.0 - smoothstep(0.9, 1.7, dy_su)) * smoothstep(0.75, 1.05, dy_su);        // kıyı taşı
		float vyz = V.y - dot(egm, V.xz);
		float yog = clamp((mb.b * 0.30 + 0.58) * (0.46 + 0.76 * kume) * (1.0 + 0.7 * max(oyuk, 0.0)) * yer * smoothstep(-0.02, 0.01, ufk), 0.0, 1.0);      // yumuşak normal tepe çizgisine yaklaşınca küçülür: tepede çalının üstü kesilmesin
		yog *= smoothstep(0.012, 0.030, vyz);      // asıl eleme obekler() içinde, öbeğin dibindeki eğime göre: piksel piksel sönen öbek yatay çizgi bırakıyordu
		yog = max(yog, tas * 0.55 * smoothstep(0.02, 0.05, vyz)) * cali * kalk * (1.0 - smoothstep(700.0, 1300.0, dist));
		float pik = dist * 0.0014;
		vec2 d1;
		tasli = step(0.01, tas);
		vec2 boy = mix(vec2(1.95, 1.75), vec2(1.15, 0.70), tasli);
		float hc_ = tas >= 0.01 ? 5.4 : 6.6;
		vec4 o = obekler(wpos, V, egm, vec3(ufk, egr, clamp(-egr_ * 0.5, -0.030, 0.012)), hc_, boy, yog, pik * pik * 0.3, 11, d1);
		cw = o.w;
		c *= 1.0 - d1.x * mix(0.26, 0.55, tasli) * (1.0 - cw);
		if (dot(gunes, gunes) > 0.5 && cw < 0.98 && yog > 0.02) { gk = 1.0 - 0.85 * smoothstep(0.55, 1.1, ufk * ufk / (2.0 * egr) / boy.y) * obek_golge(wpos, normalize(vec3(gunes.x, max(gunes.y, 0.12), gunes.z)), egm, hc_, boy, yog) * (1.0 - cw); }
		vec3 cr = mix(dog(c_ot2.rgb), k_ot, 0.25 + 0.5 * O.x) * vec3(0.40, 0.385, 0.225) * (0.80 + 0.45 * O.y) * isi * mix(1.0, 0.70, smoothstep(165.0, 360.0, dist));
		cr *= mix(vec3(0.76, 0.80, 0.80), vec3(1.45, 1.32, 1.02), d1.y * d1.y) * mix(0.58, 1.18, smoothstep(-0.1, 0.8, o.y));      // çalı tek tek ayrı tonda, tepesi ışıklı
		if (dot(gunes, gunes) > 0.5) { cr *= mix(mix(mix(vec3(0.50, 0.56, 0.60), vec3(0.95, 1.0, 1.02), smoothstep(200.0, 380.0, dist)), vec3(0.98, 1.02, 0.94), smoothstep(0.16, 0.34, V.y)), vec3(1.72, 1.55, 1.10), smoothstep(-0.05, 0.72, dot(o.xyz, gunes))); }
		cr = mix(cr, (kr[0] * vec3(0.62, 0.74, 0.50) * mix(0.62, 1.10, smoothstep(-0.10, 0.75, dot(o.xyz, dot(gunes, gunes) > 0.5 ? gunes : vec3(0.0, 1.0, 0.0)))) * (0.85 + 0.35 * d1.y)), smoothstep(0.16, 0.30, V.y) * 0.85);
		cr = mix(cr, kr[5] * 0.75, step(0.01, tas));
		c = mix(c, cr, cw);
		nw = normalize(mix(nw, o.xyz, cw * 0.9));
		ortme *= mix(1.0, 0.45 + 0.55 * clamp(o.y * 0.7 + 0.4, 0.0, 1.0), cw);
	}
	// ---- 3–20 m açık toprak ve yol: 3–6 cm'lik kabarık çakıl ve kesek, öbek öbek
	float tas_k = 0.0;      // hesapla çizilen küçük taşın kapladığı pay
	if (dist > 3.0 && dist < 20.0 && yesil * ot_ic < 0.75 && kaya_m < 0.5 && kar < 0.9) {
		float vyz = V.y - dot(egm, V.xz);
		float ko = smoothstep(0.40, 0.72, vgur(p * 0.9 + 125.0) * 0.5 + vgur(p * 3.1 + 165.0) * 0.5);
		float yo = smoothstep(3.0, 5.0, dist) * (1.0 - smoothstep(13.0, 20.0, dist)) * (1.0 - smoothstep(0.25, 0.75, yesil * ot_ic)) * smoothstep(0.030, 0.060, vyz) * (1.0 - serit_) * (1.0 - smoothstep(0.45, 0.70, a.g)) * mix(1.0, 0.45, smoothstep(0.02, 0.16, a.g));
		vec2 d6_;
		float pk = dist * 0.0009;
		vec4 o = obekler(wpos, V, egm, vec3(1.0, 0.0, 0.0), 0.165, vec2(0.050, 0.032), yo * (0.40 + 0.70 * ko), pk * pk * 0.6, 8, d6_);
		vec3 kt = d6_.y < 0.34 ? kr[2] * vec3(1.10, 1.04, 0.92) : d6_.y < 0.80 ? mix(kr[4] * 1.12, kr[2], 0.25) : kr[2] * 0.82;
		c *= 1.0 - d6_.x * 0.24 * (1.0 - o.w);
		c = mix(c, kt * (0.78 + 0.62 * fract(d6_.y * 7.0)) * mix(0.60, 1.20, clamp(o.y * 0.95 + 0.05, 0.0, 1.0)) * (0.80 + 0.40 * vgur(p * 47.0 + d6_.y * 31.0)), o.w * 0.94);
		nw = normalize(mix(nw, o.xyz, o.w * 0.86));      // gölgesiz disk değil, yüzleri okunan taş
		tas_k = o.w;
	}
	// ---- 0,4–10 m açık toprak ve çakıl: kırıntı, çakıl, taş; üç boy, her biri ışınla kesişen gerçek tümsek (doku okumaz).
	// Yassı doku eğik bakışta sürme gibi uzuyor, geçişte eriyordu: burada taş ya bütündür ya yoktur; toprağa doğru azalır, ufalır, gömülür
	if (dist < 11.0 && yesil * ot_ic < 0.75 && kaya_m < 0.5 && kar < 0.9) {
		float ak_ = (1.0 - smoothstep(0.25, 0.75, yesil * ot_ic)) * mix(1.0 - serit_, 1.0, smoothstep(0.10, 0.35, ckl)) * (1.0 - smoothstep(0.45, 0.70, a.g)) * mix(1.0, 0.42, smoothstep(0.03, 0.18, a.g)) * smoothstep(0.03, 0.08, V.y - dot(egm, V.xz));
		if (ak_ > 0.02) {
			float oy2_ = (vgur(p * 0.85 + 501.0) * 0.40 + vgur(p * 2.6 + 531.0) * 0.26 + vgur(p * 8.9 + 561.0) * 0.34 - 0.5) * 2.0;
			float cy_ = smoothstep(0.05, 0.72, ckl + oy2_ * 1.5 * ckl * (1.0 - ckl) + oy2_ * 0.08) * smoothstep(0.02, 0.08, ckl);      // çakıl payı
			cy_ *= 1.0 - 0.80 * smoothstep(0.55, 0.67, vgur(p * 0.80 + 581.0) * 0.50 + vgur(p * 2.7 + 591.0) * 0.32 + vgur(p * 9.0 + 601.0) * 0.18);      // aralarında kum ve toprak cebi
			float kd2_ = smoothstep(0.36, 0.64, vgur(p * 1.3 + 605.0) * 0.55 + vgur(p * 4.1 + 615.0) * 0.45);
			float bl_ = mix(0.22, 1.30, smoothstep(0.38, 0.60, vgur(p * 0.23 + 821.0) * 0.62 + vgur(p * 0.71 + 831.0) * 0.38));      // taşlı ve sıkışmış çıplak yerler ayrışır
			float yk_ = 1.0 - smoothstep(6.0, 9.5, dist);
			float yt_ = smoothstep(0.58, 0.80, ckl + oy2_ * 0.22);      // sık yatak: halıyı doku verir, buradaki taşlar arasından tümsek yükselir
			c *= mix(1.0, 0.66, cy_ * ak_ * yk_ * (1.0 - yt_));      // taş aralarının gölgesi
			float pw_ = dist * 0.0009;
			for (int t_ = -1; t_ < 4; t_++) {      // −1: 1 cm'lik kırıntı, yalnız ayağın dibinde; 3: sık yatakta ikinci çakıl katı
				float gor = t_ < 0 ? 1.0 - smoothstep(1.7, 3.4, dist) : t_ == 0 ? 1.0 - smoothstep(5.0, 9.0, dist) : t_ == 1 ? 1.0 - smoothstep(7.0, 11.0, dist) : 1.0 - smoothstep(7.5, 11.0, dist);
				if (t_ == 3) { gor = yt_ * (1.0 - smoothstep(5.5, 8.5, dist)); }
				if (gor < 0.02) { continue; }
				float hu = t_ < 0 ? 0.0185 : t_ == 0 ? 0.038 : t_ == 1 ? 0.080 : t_ == 3 ? 0.098 : 0.160;
				float cep_ = t_ == 0 || t_ == 1 ? smoothstep(0.02, 0.10, ckl) * smoothstep(2.0, 4.0, dist) * (t_ == 0 ? 0.62 : 0.40) : 0.0;      // çakıl aralarındaki cep pürüzsüz gri kalmaz: kum rengi kırıntı
				vec2 bo = t_ < 0 ? vec2(0.0082, 0.0058) : t_ == 0 ? vec2(0.0185, 0.0125) : t_ == 1 ? vec2(0.0385, 0.0250) : t_ == 3 ? vec2(0.0480, 0.0290) : vec2(0.0680, 0.0420);
				float az_ = (t_ < 0 ? 0.10 + 0.62 * kd2_ * kd2_ : t_ == 0 ? 0.12 + 0.56 * kd2_ * kd2_ : t_ == 1 ? 0.09 + 0.34 * kd2_ : 0.04 + 0.10 * kd2_) * (t_ < 0 ? mix(1.0, bl_, 0.4) : bl_);      // toprakta
				float co_ = t_ < 0 ? 1.0 : t_ == 0 ? 1.25 : t_ == 1 ? 1.12 : t_ == 3 ? 1.25 : 0.05 + 0.22 * kd2_;      // çakılda
				co_ *= mix(1.0, t_ < 0 ? 0.0 : t_ == 0 ? 0.90 : t_ == 2 ? 1.7 : 1.15, yt_) * (0.70 + 0.45 * vgur(p * 3.3 + float(t_) * 71.0));
				vec2 d7_;
				float ay_ = 0.55 + float(t_) * 1.17;      // her katın ızgarası ayrı döner: diziliş seçilmez
				vec2 pd_ = dondur(p, ay_) + float(t_) * 3.7;
				pd_ += (vec2(vgur(pd_ / hu * 0.21 + 3.0), vgur(pd_ / hu * 0.21 + 43.0)) - 0.5) * hu * 1.5;      // ızgara bükülür: sıra sıra dizilmez
				vec2 vd_ = dondur(V.xz, ay_);
				vec4 o = obekler(vec3(pd_.x, wpos.y, pd_.y), vec3(vd_.x, V.y, vd_.y), dondur(egm, ay_), vec3(1.0, 0.0, 0.0), hu, bo, ak_ * gor * max(mix(az_, co_, cy_), cep_), clamp(pw_ / bo.x, 0.0, 0.5), 6, d7_);
				if (o.w > 0.01 && t_ < 1) {      // kırık yüz: dereden gelen çakıl yuvarlak, topraktaki kırıntı ve moloz köşelidir
					float ks_ = step(fract(d7_.y * 31.0), mix(0.86, 0.0, smoothstep(0.0, 0.35, cy_)));
					vec3 kf_ = floor(o.xyz * 1.9 + vec3(fract(d7_.y * 17.0), fract(d7_.y * 23.0), fract(d7_.y * 29.0))) + 0.5;
					kf_ = (kf_ - vec3(fract(d7_.y * 17.0), fract(d7_.y * 23.0), fract(d7_.y * 29.0))) / 1.9;
					o.xyz = normalize(mix(o.xyz, kf_, 0.80 * ks_));
				}
				o.xz = dondur(o.xz, -ay_);
				float s7 = fract(d7_.y * 13.0);
				float tasmi = step(d7_.y, mix(t_ < 0 ? 0.12 : 0.30, 0.97, max(cy_, t_ == 2 ? 0.5 : 0.0)));
				vec3 tr = mix(vec3(lum(fk[3])) * vec3(1.15, 1.02, 0.80), kr[2], 0.30);
				tr *= s7 < 0.17 ? vec3(0.62, 0.60, 0.58) : s7 < 0.30 ? vec3(1.22, 1.02, 0.80) : mix(vec3(1.15, 1.14, 1.12), vec3(2.20, 2.12, 1.96), (s7 - 0.30) / 0.70);
				vec3 kt = mix(kr[2] * vec3(1.04, 1.0, 0.92) * (0.72 + 0.62 * s7), tr, tasmi);
				vec2 yz = o.xz * (t_ == 2 ? 4.2 : 2.6) + d7_.y * 47.0;      // taşın kendi yüzü: leke ve pürüz taşla birlikte durur
				kt *= 0.52 + 0.36 * vgur(yz) + 0.34 * vgur(yz * 3.7 + 9.0) + 0.26 * vgur(yz * 9.0 + 19.0);
				kt *= 1.0 - 0.30 * step(0.80, fract(s7 * 11.0)) * smoothstep(0.30, 0.12, abs(fract(dot(yz, vec2(0.8, 0.5)) * 0.9) - 0.5));      // kiminde damar
				kt = mix(kt, kr[2] * 0.46, smoothstep(0.50, 0.08, o.y) * 0.80);      // dibine toprak sıvanmış
				float uf_ = smoothstep(0.08, 0.40, pw_ / bo.x);      // birkaç piksele inen taş kara noktaya dönmesin
				c *= 1.0 - d7_.x * mix(0.52, 0.80, max(cy_, tasmi * 0.8)) * (1.0 - o.w) * (1.0 - 0.5 * uf_);
				c = mix(c, kt * mix(mix(mix(0.66, 0.44, tasmi), 0.80, uf_), 1.12, clamp(o.y * 0.95 + 0.06, 0.0, 1.0)), o.w);
				nw = normalize(mix(nw, o.xyz, o.w * 0.92));
				ortme = mix(ortme, 0.55 + 0.45 * clamp(o.y * 1.1, 0.0, 1.0), o.w * 0.8);
				puruz = mix(puruz, 0.80, o.w);
				tas_k = max(tas_k * (1.0 - o.w), o.w);
			}
		}
	}
	// ---- 7–60 m açık toprak: kabarık kesek ve taş (yatık bakışta yassı desen kaybolur, bunun yanı görünür)
	if (dist > 7.0 && dist < 60.0 && yesil * ot_ic < 0.75 && kaya_m < 0.5 && kar < 0.9) {
		float vyz = V.y - dot(egm, V.xz);
		float ko = smoothstep(0.42, 0.70, vgur(p * 0.55 + 25.0) * 0.55 + vgur(p * 1.7 + 65.0) * 0.45);
		float yo = smoothstep(7.0, 12.0, dist) * (1.0 - smoothstep(42.0, 60.0, dist)) * (1.0 - smoothstep(0.25, 0.75, yesil * ot_ic)) * smoothstep(0.026, 0.055, vyz) * (1.0 - smoothstep(0.35, 0.6, vyz)) * (1.0 - serit_) * (1.0 - smoothstep(0.45, 0.70, a.g)) * (1.0 - 0.45 * yol_m) * mix(1.0, 0.12, smoothstep(0.02, 0.16, a.g));
		vec2 d5_;
		float pk = dist * 0.0009;
		vec4 o = obekler(wpos, V, egm, vec3(1.0, 0.0, 0.0), 0.40, vec2(0.115, 0.070), yo * (0.36 + 0.74 * ko), pk * pk * 0.6, 10, d5_);
		vec3 kt = d5_.y < 0.50 ? kr[2] * vec3(1.05, 1.0, 0.94) : d5_.y < 0.86 ? mix(kr[4], kr[2], 0.35) : mix(kr[1], k_ku * isi, 0.5);
		c *= 1.0 - d5_.x * 0.34 * (1.0 - o.w);
		c = mix(c, kt * (0.80 + 0.58 * fract(d5_.y * 7.0)) * mix(0.60, 1.12, clamp(o.y * 0.95 + 0.05, 0.0, 1.0)) * (0.80 + 0.40 * vgur(p * 21.0 + d5_.y * 31.0)), o.w * 0.94);
		nw = normalize(mix(nw, o.xyz, o.w * 0.80));
		tas_k = max(tas_k, o.w);
	}
	c = mix(c, vec3(lum(c)) * vec3(1.06, 1.0, 0.74), 0.34 * ot_ic * smoothstep(30.0, 90.0, dist) * yatik);      // uzayan çayır boyanmış sarı şerit gibi parlamasın
	// ---- orta uzaklık: ot tutamları (gerçek otun bittiği yerden uzağa); aynı küre kesişimi, küçük hücre
	if (cali > 0.0 && dist > 16.0 && dist < 290.0 && ot_ic > 0.05 && kar < 0.9) {
		float vyz = V.y - dot(egm, V.xz);
		float yo = smoothstep(16.0, 34.0, dist) * (1.0 - smoothstep(92.0, 138.0, dist)) * ot_ic * smoothstep(0.02, 0.05, vyz) * (1.0 - smoothstep(0.30, 0.65, vyz) * mix(0.85, 0.25, smoothstep(44.0, 62.0, dist))) * clamp(0.74 + (Q.x - 0.5) * 1.2, 0.0, 1.0) * (1.0 - cw);
		float sk5 = smoothstep(0.36, 0.60, vgur(p / 26.0 + 11.0) * 0.72 + vgur(p / 8.0 + 41.0) * 0.28);      // gür çayır / seyrek kuru düzlük
		float sk6 = smoothstep(0.34, 0.60, vgur(p / 6.5 + 71.0) * 0.6 + vgur(p / 2.7 + 91.0) * 0.4);      // 3–8 m'lik öbeklenme: tutamlar eşit aralıkla serpilmesin
		yo *= mix(0.62, 1.20, sk5) * mix(0.16, 1.25, sk6);
		c *= mix(vec3(1.0), mix(vec3(1.18, 1.07, 0.86), vec3(0.78, 0.86, 0.76), sk5), smoothstep(22.0, 55.0, dist) * (1.0 - smoothstep(110.0, 170.0, dist)) * ot_ic);
		float act_ = (1.0 - sk6) * smoothstep(0.52, 0.66, vgur(p / 11.0 + 141.0) * 0.6 + vgur(p / 3.4 + 171.0) * 0.4) * (1.0 - 0.6 * sk5) * smoothstep(20.0, 40.0, dist) * (1.0 - smoothstep(120.0, 170.0, dist)) * (1.0 - tpk_);      // otun arasında toprak açıklığı
		c = mix(c, kr[2] * (0.86 + 0.5 * (vgur(p * 1.9 + 11.0) - 0.5)), act_ * 0.72);
		yo *= 1.0 - 0.7 * act_;
		vec2 d2_;
		float pk = dist * 0.0014;
		vec4 o = obekler(wpos, V, egm, vec3(1.0, 0.0, 0.0), 0.80, vec2(0.34, 0.34), yo, pk * pk * 0.6, 7, d2_);
		vec3 kt = d2_.y < mix(0.62, 0.20, sk5) ? mix(c, kr[1] * vec3(1.25, 1.12, 0.78), 0.70) : d2_.y < 0.80 ? c * vec3(1.02, 1.04, 0.92) : c * vec3(0.72, 0.78, 0.66);
		c *= 1.0 - d2_.x * mix(0.30, 0.46, smoothstep(80.0, 150.0, dist)) * (1.0 - o.w);
		c = mix(c, kt * mix(mix(0.60, 0.44, smoothstep(80.0, 150.0, dist)), mix(1.20, 1.12, smoothstep(80.0, 150.0, dist)), clamp(o.y * 0.8 + 0.1 + (O.y - 0.5) * 0.5, 0.0, 1.0)), o.w);
		nw = normalize(mix(nw, o.xyz, o.w * 0.40));
		ortme *= mix(1.0, 0.75 + 0.25 * clamp(o.y, 0.0, 1.0), o.w);
	}

	if (cali > 0.0 && dist > 18.0 && dist < 260.0 && ot_ic > 0.10 && kar < 0.9) {
		float vyz = V.y - dot(egm, V.xz);
		float ys_ = smoothstep(18.0, 28.0, dist) * (1.0 - smoothstep(150.0, 215.0, dist)) * (1.0 - smoothstep(0.26, 0.42, vyz)) * step(0.004, vyz) * smoothstep(0.10, 0.45, ot_ic) * (1.0 - cw);
		if (ys_ > 0.01) {
			bool ik_ = yd_.y > 0.5 + (vgur(p * 1.7 + 3.0) - 0.5) * 0.6;      // iki yön arasında kırık sınır (tane tane geçiş uzakta nokta raster oluyordu)
			vec4 o = siralar(wpos, V, ik_ ? vec2(bi_.x, bj_.x) : vec2(bi_.y, bj_.y), vyz, dist * 0.0008, 0.36);
			ys_ *= 1.0 - 0.88 * aln.y * smoothstep(0.30, 0.55, vgur(p * 1.3 + 17.0) * 0.6 + vgur(p * 3.7 + 27.0) * 0.4);
			vec3 kt = mix(kr[1] * vec3(1.34, 1.18, 0.78), kr[0] * vec3(1.20, 1.10, 0.76), smoothstep(0.34, 0.62, o.x * 0.30 + o.z * 0.20 + aln.x * 0.50));
			kt *= (0.74 + 0.50 * smoothstep(0.25, 0.75, aln.z)) * mix(0.42, 1.22, smoothstep(0.0, 0.85, o.y)) * (0.80 + 0.40 * fract(o.x * 7.0));
			c = mix(c, kt, o.w * ys_ * 0.95);
			nw = normalize(mix(nw, normalize(vec3(V.x * 0.5, 1.0, V.z * 0.5)), o.w * ys_ * 0.6));
			ortme *= mix(1.0, 0.70 + 0.30 * o.y, o.w * ys_);
		}
	}
	float ob3 = 0.0;
	// ---- uzak yamaç: 1–2 m'lik ot ve çalı öbeği; surun keskinliği yanında yamaç bulanık kalmasın
	if (cali > 0.0 && dist > 85.0 && dist < 1100.0 && kar < 0.9) {
		float vyz = V.y - dot(egm, V.xz);
		float yo = smoothstep(85.0, 140.0, dist) * (1.0 - smoothstep(800.0, 1100.0, dist)) * (0.80 + 0.20 * ot_ic) * smoothstep(0.012, 0.030, vyz) * (1.0 - smoothstep(0.35, 0.70, vyz) * 0.35) * smoothstep(0.9, 1.3, dy_su) * (1.0 - serit_ * (1.0 - 0.80 * smoothstep(-3.2, -0.2, ust_ + 2.4 * (yangur(wd + 1161.0, yd_, 6.0) - 0.5)))) * (1.0 - clamp(yol_m * 1.5 + pt, 0.0, 1.0)) * (1.0 - cw);
		vec2 d3_;
		bool iri = dist + (vgur(vec2(wpos.x + wpos.z, wpos.y * 3.0) / 9.0) - 0.5) * 90.0 > 310.0;      // iki öbek boyu arasındaki sınır düz çizgi ya da çıplak kuşak olmasın
		float pk = dist * 0.0014;
		vec4 o = obekler(wpos, V, egm, vec3(ufk, egr, clamp(-egr_ * 0.5, -0.030, 0.012)), iri ? 3.9 : 1.6, iri ? vec2(1.30, 1.45) : vec2(0.68, 0.66), clamp(yo * (iri ? 0.58 : 1.0) * mix(0.40, 0.86, smoothstep(0.15, 0.85, kume)) * (iri ? 0.35 + 0.95 * smoothstep(0.36, 0.60, vgur(wpos.xz / 46.0 + 81.0) * 0.6 + vgur(wpos.xz / 15.0 + 95.0) * 0.4) : 1.0) * (0.78 + 0.75 * oyuk + 0.35 * yatik) * (1.0 - yr.x), 0.0, iri ? 0.85 : 0.56), pk * pk * 0.6, 8, d3_);
		vec3 kt = d3_.y < mix(0.66, 0.30, kume) ? mix(c, kr[1] * vec3(1.10, 1.0, 0.68), 0.45) * 0.92 : d3_.y < 0.64 ? mix(c, k_ot * isi * vec3(0.80, 0.80, 0.50), 0.60) * 0.82 : k_ot * isi * vec3(0.46, 0.48, 0.30) * mix(mix(1.0, 0.74, smoothstep(165.0, 230.0, dist)), 1.0, smoothstep(320.0, 520.0, dist));      // saman, ot, koyu çalı dibi
		c *= 1.0 - d3_.x * 0.30 * (1.0 - o.w);
		c = mix(c, kt * mix(mix(0.54, 0.80, smoothstep(180.0, 380.0, dist)), 1.08, clamp(o.y * 0.8 + 0.1, 0.0, 1.0)), o.w * 0.92);
		ob3 = o.w;
		nw = normalize(mix(nw, o.xyz, o.w * 0.55));
	}

	if (cali > 0.0 && dist > 95.0 && dist < 420.0 && ot_ic > 0.05 && kar < 0.9) {      // ufak, koyu, keskin benek: tek tek çalı ve ot kökü; iri öbeklerin arası boş ve yumuşak kalmasın
		float vyz = V.y - dot(egm, V.xz);
		float yo = smoothstep(95.0, 140.0, dist) * (1.0 - smoothstep(300.0, 420.0, dist)) * smoothstep(0.012, 0.030, vyz) * (1.0 - smoothstep(0.35, 0.60, vyz)) * smoothstep(1.0, 1.6, dy_su) * (1.0 - 0.9 * serit_) * (1.0 - clamp(yol_m * 1.5 + pt, 0.0, 1.0)) * (1.0 - cw) * (1.0 - 0.7 * ob3) * smoothstep(0.05, 0.35, ot_ic);
		float kb_ = smoothstep(0.40, 0.62, vgur(wpos.xz / 21.0 + 401.0) * 0.55 + vgur(wpos.xz / 7.0 + 421.0) * 0.45);
		vec2 d8_;
		float pk = dist * 0.0012;
		vec4 o = obekler(wpos, V, egm, vec3(ufk, egr, clamp(-egr_ * 0.5, -0.030, 0.012)), 1.02, vec2(0.40, 0.36), yo * mix(0.16, 0.66, kb_), pk * pk * 0.6, 7, d8_);
		vec3 kt = d8_.y < 0.70 ? k_ot * isi * vec3(0.30, 0.33, 0.20) : mix(c, kr[1], 0.5) * 0.70;
		c *= 1.0 - d8_.x * 0.26 * (1.0 - o.w);
		c = mix(c, kt * mix(0.62, 1.15, clamp(o.y * 0.8 + 0.1, 0.0, 1.0)), o.w * 0.95);
		ob3 = max(ob3, o.w);
	}

	// ---- uzak kumsal: küme küme çakıl, taş ve sürüklenmiş çalı çırpı
	if (serit_ > 0.05 && dist > 60.0 && dist < 700.0 && kar < 0.9) {
		float vyz = V.y - dot(egm, V.xz);
		vec2 d4_;
		float km_ = smoothstep(0.50, 0.68, vgur(vec2(wpos.x + wpos.z * 0.7, dy_su * 6.0) / 7.0 + 90.0) * 0.6 + vgur(vec2(wpos.x + wpos.z * 0.7, dy_su * 9.0) / 2.6) * 0.4);
		float yo = smoothstep(60.0, 90.0, dist) * (1.0 - smoothstep(450.0, 700.0, dist)) * smoothstep(0.004, 0.02, vyz) * smoothstep(0.75, 1.15, dy_su) * serit_ * (0.20 + 0.72 * km_ + 0.22 * cob_ * km_) * (1.0 - 0.86 * isb_);
		float pk = dist * 0.0012;
		vec4 o = obekler(wpos, V, egm, vec3(1.0, 0.0, 0.0), 1.45, vec2(0.60, 0.50), yo, pk * pk * 0.6, 11, d4_);
		vec3 kt = d4_.y < 0.60 ? kr[5] * vec3(0.92, 0.84, 0.70) : d4_.y < 0.90 ? kr[5] * vec3(0.66, 0.60, 0.50) : kr[3] * 0.75;
		c *= 1.0 - d4_.x * 0.22 * (1.0 - o.w);
		c = mix(c, kt * mix(0.55, 1.10, clamp(o.y * 0.8 + 0.1, 0.0, 1.0)) * (1.0 - 0.35 * sulu), o.w * 0.9);
		nw = normalize(mix(nw, o.xyz, o.w * 0.6));
	}
	c *= mix(vec3(1.0), mix(vec3(0.36, 0.34, 0.34), vec3(0.62, 0.58, 0.55), smoothstep(0.10, 0.75, dy_su + (vgur(vec2(wpos.x + wpos.z * 0.7, 820.0) / 5.0) - 0.5) * 0.5)), isb_ * smoothstep(-0.2, 0.05, dy_su));      // suyun dibinde en koyu
	if (serit_ > 0.05 && dist > 60.0 && kar < 0.9) {      // son dalganın bıraktığı yosun ve çerçöp çizgisi: ıslak kum ile kuru kumun arasında kırık, koyu hat
		float sx_ = wpos.x + wpos.z * 0.7;
		float cz_ = 0.86 + (vgur(vec2(sx_, 830.0) / 9.0) - 0.5) * 0.42 + (vgur(vec2(sx_, 840.0) / 2.3) - 0.5) * 0.14;
		float ch_ = (1.0 - smoothstep(0.03, 0.12, abs(dy_su - cz_) - 0.02)) * smoothstep(0.40, 0.60, vgur(vec2(sx_, dy_su * 9.0) / 1.7 + 850.0) * 0.6 + vgur(vec2(sx_, 860.0) / 6.0) * 0.4);
		c = mix(c, vec3(0.055, 0.042, 0.024), ch_ * serit_ * 0.80 * (1.0 - smoothstep(350.0, 600.0, dist)));
	}      // ıslak kum pusun ardından da koyu kalsın

	float tep_ = 1.0 - 0.80 * smoothstep(0.045, 0.13, V.y);      // tepeden bakışta üç yamaç ışığı üst üste binip sahipsiz koyu leke bırakmasın
	if (dot(gunes, gunes) > 0.5) { c *= mix(vec3(1.0), mix(vec3(0.70, 0.74, 0.67), vec3(1.50, 1.30, 0.95), smoothstep(0.26, 0.72, dot(nw, gunes) + (yg * 0.22 + ince * 0.22) * yanli)), uk * tep_ * (0.35 + 0.65 * yatay_) * (1.0 - 0.6 * cw) * (1.0 - 0.6 * ob3)); }
	if (dot(gunes, gunes) > 0.5 && uk > 0.0) {      // sırtların büyük biçimi: güneşe dönük yüz açık ve ılık, ters yüz serin ve koyu (surdaki ışıkla aynı yön)
		float bf_ = dot(normalize(vec3(-ge_.x * 1.7, 1.0, -ge_.y * 1.7)), gunes) - gunes.y;
		c *= mix(vec3(1.0), bf_ > 0.0 ? mix(vec3(1.0), vec3(1.34, 1.22, 0.98), smoothstep(0.0, 0.28, bf_)) : mix(vec3(1.0), vec3(0.76, 0.80, 0.74), smoothstep(0.0, -0.30, bf_)), uk * tep_);
		float vf_ = (dot(N0, gunes) - dot(normalize(vec3(-ge_.x, 1.0, -ge_.y)), gunes)) * (ger.z > 0.99 ? 1.0 : 0.0) + (yg + ince) * 0.05 * yanli;      // arazi3d'nin vadi yüzleri
		vf_ *= mix(0.45, 1.0, dz_);
		c *= mix(vec3(1.0), vf_ > 0.0 ? mix(vec3(1.0), vec3(1.26, 1.16, 0.98), smoothstep(0.01, 0.16, vf_)) : mix(vec3(1.0), vec3(0.88, 0.91, 0.85), smoothstep(-0.01, -0.20, vf_)), uk * tep_ * (1.0 - 0.7 * max(cw, ob3)) * (1.0 - serit_));
	}
	// ---- is, temas, ıslaklık, köpük, kar
	c = mix(c, vec3(0.0075, 0.0070, 0.0065) * (0.6 + 0.8 * boy_), is_m * 0.9);
	c *= 1.0 - 0.40 * smoothstep(0.10, 0.75, a.a + (vgur(p * 0.37 + 981.0) - 0.5) * 0.55 * step(0.02, a.a) + tn.x * 0.25 + (vgur(p * 0.9 + 961.0) - 0.5) * 0.35) - 0.20 * smoothstep(0.72, 1.0, a.a + tn.y * 0.12);
	float sev = smoothstep(0.62, 0.95, w[3]) * (1.0 - smoothstep(0.55, 0.7, kur)) - 0.52 + (W.x - 0.5) * 0.5 - (boy_ - 0.3) * mix(0.34, 0.08, smoothstep(2.0, 6.0, dist)) + ((vgur(p * 3.1 + 711.0) - 0.5) * 0.12 + (vgur(p * 8.3 + 731.0) - 0.5) * 0.04) * (1.0 - smoothstep(20.0, 45.0, dist));      // su yüzeyi − zemin
	sev -= 0.55 * smoothstep(0.02, 0.10, a.g) * (1.0 - smoothstep(0.50, 0.80, a.g + (W.y - 0.5) * 0.25 + tn.x * 0.20));
	float su_a = max(mix(0.09, 0.30, smoothstep(0.22, 0.40, V.y)), fwidth(sev) * 1.6);
	float su_b = smoothstep(-su_a * 0.5, su_a * 0.5, sev - 0.02);
	float hal = max(max(smoothstep(-0.75, -0.02, sev + tn.x * 0.25) * 0.70, smoothstep(-0.20, 0.0, sev + tn.x * 0.15)), smoothstep(0.12, 0.80, a.g + tn.x * 0.35 + (W.y - 0.5) * 0.3)) * smoothstep(0.02, 0.25, w[3]);      // çevresinde ıslak, koyu halka
	float isl = max(max(sulu * kur2_, max(su_b, hal)), islak * (1.0 - 0.5 * smoothstep(0.4, 0.9, boy_)));
	{      // birikintinin çevresi: suyun emildiği geniş, kenarı parçalı nemli toprak
		float nm_ = smoothstep(0.02, 0.24, a.g + (W.y - 0.5) * 0.14 + tn.x * 0.10) * (1.0 - hal) * (1.0 - smoothstep(0.3, 0.8, sulu));
		c *= mix(vec3(1.0), mix(vec3(0.66, 0.62, 0.57), vec3(0.84), tas_k), nm_ * (1.0 - uk * 0.92));
		puruz = mix(puruz, 0.62, nm_ * 0.6);
	}
	float gol = max(islak * smoothstep(0.30, 0.10, boy_) * (1.0 - ot_ic) * smoothstep(0.03, 0.0, egim), su_b);        // çukurda biriken su
	c *= mix(1.0, mix(mix(0.42, 0.48, uk), 0.70, tas_k * (1.0 - uk)), isl * (1.0 - gol * 0.3));
	float cmr = isl * (1.0 - sulu) * smoothstep(0.10, 0.45, w[3]);      // ıslak çamur: yumuşak, dolgun; kabartması göğü ayna gibi yansıtmaz
	puruz = mix(puruz, mix(mix(0.34, 0.66, uk), 0.58, cmr), isl * 0.9);
	c *= mix(vec3(1.0), vec3(0.90, 0.83, 0.71), sulu * (1.0 - uk));      // ıslak kum kuru kumun koyusudur, kızıl toprak değil
	c *= mix(1.0, 0.74 + 0.30 * vgur(vec2(dy_su * 60.0, (wpos.x + wpos.z * 0.7) * 0.8) + vgur(p * 2.3) * 1.6) + 0.26 * vgur(p * 31.0 + 1041.0), max(cila_, sulu * (1.0 - uk)) * (1.0 - su_b));      // çekilen suyun bıraktığı yay yay kum
	c *= mix(1.0, 0.66, cila_ * smoothstep(0.20, 0.02, dy_su));
	puruz = mix(puruz, 0.13, cila_ * (1.0 - 0.6 * smoothstep(0.45, 0.75, boy_)));
	nw = normalize(mix(nw, N0, cila_ * 0.45 * (1.0 - smoothstep(0.2, 0.5, ckl))));
	{      // suyun altında ve dalganın yaladığı yerde çakıl suyla örtülür: koyu benek gürültüsü kalmasın
		float als_ = clamp(serit_ * 1.2, 0.0, 1.0) * smoothstep(0.10, -0.06, dy_su) * (1.0 - smoothstep(60.0, 90.0, dist));
		c = mix(c, kr[6] * vec3(0.40, 0.37, 0.32) * (0.90 + 0.35 * (boy_ - 0.5)), als_ * 0.84);
		nw = normalize(mix(nw, N0, als_ * 0.90));
		ortme = mix(ortme, 1.0, als_ * 0.8);
	}
	c = mix(c, vec3(0.040, 0.034, 0.018) * (0.7 + 0.8 * O.x), ip_ * 0.34);
	nw = normalize(mix(nw, N0, cmr * 0.55));
	ortme = mix(ortme, 1.0, cmr * 0.35);
	c = mix(c, vec3(0.082, 0.057, 0.035) * (0.62 + 0.75 * boy_), cmr * 0.88 * (1.0 - 0.85 * tas_k));      // ılık koyu kahve (mor-siyah yanık halkası değil)
	c *= mix(1.0, mix(mix(1.50, 0.60, smoothstep(-0.42, -0.03, sev)), 0.92, smoothstep(0.22, 0.40, V.y)), cmr * (1.0 - su_b) * (1.0 - uk));      // tepeden bakışta halka çizgiye inerdi
	float nmk_ = 0.0;
	float hkg_ = 0.0;
	if (a.g > 0.02) {
		nmk_ = smoothstep(0.02, 0.24, a.g) * (1.0 - su_b);
		float hk2 = (0.46 * smoothstep(0.08, 0.32, a.g + (vgur(p * 1.9 + 1011.0) - 0.5) * 0.16 + (vgur(p * 6.0 + 1021.0) - 0.5) * 0.06) + 0.54 * smoothstep(0.24, 0.50, a.g + (vgur(p * 3.3 + 1011.0) - 0.5) * 0.18 + (vgur(p * 11.0 + 1021.0) - 0.5) * 0.09)) * (1.0 - su_b) * (1.0 - uk * (1.0 - smoothstep(0.24, 0.40, V.y))) * (1.0 - kar) * (1.0 - 0.8 * tas_k);      // iki kademe: serin nemli kuşak, suyun dibinde koyu çamur
		c = mix(c, vec3(0.060, 0.043, 0.027) * (0.70 + 0.60 * vgur(p * 23.0 + 1031.0)), hk2 * 0.88);
		hkg_ = hk2 * smoothstep(-0.40, -0.05, sev + (vgur(p * 7.0 + 1081.0) - 0.5) * 0.30) * smoothstep(0.40, 0.62, vgur(p * 4.3 + 1091.0) * 0.6 + vgur(p * 13.0 + 1101.0) * 0.4);
		puruz = mix(puruz, 0.42, hk2 * 0.7);
	}
	{      // kuruyan çamur kabuğu: 20–45 cm'lik levhalar, her birinin tonu ve eğimi ayrı, arası çatlak
		float kb2_ = smoothstep(0.05, 0.22, a.g + (vgur(p * 0.7 + 931.0) - 0.5) * 0.10 + (vgur(p * 3.3 + 941.0) - 0.5) * 0.06) * (1.0 - smoothstep(-0.60, -0.26, sev)) * (1.0 - smoothstep(10.0, 18.0, dist)) * (1.0 - ot_ic) * (1.0 - smoothstep(0.25, 0.55, ckl)) * (1.0 - smoothstep(0.3, 0.9, islak)) * (1.0 - kar);
		if (kb2_ > 0.02) {
			vec2 q = (p + (vec2(vgur(p * 2.3 + 841.0), vgur(p * 2.3 + 861.0)) - 0.5) * 0.15 + (vec2(vgur(p * 11.0 + 871.0), vgur(p * 11.0 + 891.0)) - 0.5) * 0.05) / 0.21;
			vec2 kn_;
			vec2 kn3_;
			vec4 l1_ = levha(q * 0.56, kn_);      // iri levha, 25–50 cm
			vec4 l2_ = levha(q * 1.55 + 17.0, kn3_);      // kiminin içi 8–18 cm'lik ufak levhalara bölünür
			vec3 hk_ = l1_.yzw;
			float ed = l1_.x * 0.375;      // çatlağa uzaklık (m, yaklaşık)
			float ed3 = l2_.x * 0.135;
			float bol_ = step(hk_.y, 0.52) * smoothstep(0.012, 0.040, ed);
			hk_.z = mix(hk_.z, l2_.w, 0.45 * bol_);
			float pt2 = length(vec2(dot(kn_, dx), dot(kn_, dy)));      // pikselin çatlağa dik izi: eğik bakışta çizgi noktalara bölünmez
			float ka_ = ((vgur(p * 34.0 + 1161.0) - 0.5) * 0.013 + (vgur(p * 97.0 + 1171.0) - 0.5) * 0.007) * (1.0 - smoothstep(0.006, 0.020, pt2));      // ufalanan kıyı: cetvelle çizilmiş gibi durmaz
			float en1_ = 0.0100 * mix(0.22, 1.0, smoothstep(0.25, 0.80, vgur(p * 1.3 + 911.0) * 0.70 + vgur(p * 4.1 + 915.0) * 0.30)) * smoothstep(0.04, 0.70, kb2_);      // eni yol boyunca açılır, daralır, yer yer kumla kapanır
			float en3_ = bol_ * 0.0062 * smoothstep(0.42, 0.70, vgur(p * 2.9 + 925.0)) * smoothstep(0.30, 0.90, kb2_);
			vec2 bv_ = -normalize(V.xz + 1e-6);
			float be_ = V.y / max(length(V.xz), 0.05);
			vec2 y1_ = yarik(ed + ka_, en1_, kn_, bv_, be_, gunes, pt2);
			vec2 y3_ = yarik(ed3 + ka_ * 0.6, en3_, kn3_, bv_, be_, gunes, length(vec2(dot(kn3_, dx), dot(kn3_, dy))));
			c *= mix(1.0, 0.74 + 0.50 * hk_.z, kb2_ * 0.9);
			{ vec2 fp_ = 1.0 - smoothstep(vec2(0.25), vec2(0.80), px0 * vec2(29.0, 83.0) * 0.45); c *= 1.0 + kb2_ * ((vgur(p * 6.3 + 1111.0) - 0.5) * 0.30 + (vgur(p * 29.0 + 1121.0) - 0.5) * 0.36 * fp_.x + (vgur(p * 83.0 + 1131.0) - 0.5) * 0.32 * fp_.y - 0.20 * smoothstep(0.66, 0.74, vgur(p * 41.0 + 1141.0)) * fp_.x); }      // levhanın içi: kum tanesi, ince delik, kuruma lekesi
			float ke_ = ed + ka_ - en1_;      // levhanın kıyısından içeri (m)
			float yk4_ = kb2_ * smoothstep(0.0015, 0.006, en1_) * (1.0 - y1_.x) * (1.0 - smoothstep(0.006, 0.022, pt2));
			nw = normalize(nw + vec3(hk_.x - 0.5, 0.0, hk_.y - 0.5) * 0.24 * kb2_ + vec3(kn_.x, 0.0, kn_.y) * (1.10 * smoothstep(0.010, 0.001, ke_) - 0.42 * smoothstep(0.046, 0.016, ke_) * smoothstep(0.006, 0.016, ke_)) * yk4_);      // kıyı ufalanıp yuvarlanır, gerisi kuruyup yukarı kıvrılır
			c *= 1.0 + 0.16 * yk4_ * smoothstep(0.046, 0.012, ke_);
			c *= mix(1.0, mix(0.20, 0.96, y3_.y), y3_.x * kb2_ * 0.80);
			c = mix(c, c * mix(vec3(0.34, 0.29, 0.24), vec3(0.96, 0.93, 0.88), y1_.y), y1_.x * smoothstep(0.02, 0.25, kb2_));
			ortme *= mix(1.0, 0.55 + 0.45 * y1_.y, y1_.x * kb2_);
		}
	}
	puruz = mix(puruz, 0.07, smoothstep(0.55, 1.0, gol) * 0.95);      // kıyıda yarı pürüzlü, yarı düz yüz güneşi tel gibi parlatıyordu
	c = mix(c, mix(c * 1.05 + vec3(0.010, 0.007, 0.004), mix(vec3(0.050, 0.041, 0.027), vec3(0.082, 0.069, 0.043), smoothstep(0.20, 0.50, V.y)) * (0.80 + 0.40 * vgur(p * 1.3 + 1051.0)), smoothstep(0.02, 0.46, sev + (O.y - 0.5) * 0.20)), su_b);      // kıyıda dibi görünür, ortada koyulaşır
	nw = normalize(mix(nw, N0, smoothstep(0.0, 0.5, gol) * 0.97));
	c = mix(c, mix(vec3(0.026, 0.056, 0.074), mix(vec3(0.052, 0.112, 0.116), vec3(0.150, 0.180, 0.145), smoothstep(0.30, 0.85, dy_su)), smoothstep(-0.05, 0.62, dy_su + (yangur(wd + 971.0, yd_, 2.4) - 0.5) * 0.5)), film_ * mix(0.30, 0.74, smoothstep(0.35, 0.65, vgur(vec2(wpos.x + wpos.z * 0.7, 700.0) / 11.0) * 0.7 + vgur(vec2(wpos.x + wpos.z * 0.7, 720.0) / 2.6) * 0.3)));      // sığ su: kum dibi görünür, açık yeşil mavi
	puruz = mix(puruz, 0.30, film_ * 0.7);
	c = mix(c, vec3(0.70, 0.72, 0.70), kopuk * mix(0.80, 0.60, uk));
	if (kar > 0.0) {
		float k = smoothstep(0.30, 0.50, kar + (O.x - 0.5) * 0.5 - a.r * 0.6 - a.g * 0.8 - egim * 0.6 - (boy_ - 0.55) * 0.55 * yakin - (aln.y * 0.35 + (tn.x + tn.y) * 0.35) * smoothstep(20.0, 60.0, dist));
		k *= 1.0 - 0.85 * max(cw, ob3 * 0.7);      // çalı ve iri ot karın üstünde kalır
		// rüzgârın yığdığı kar: üç ölçekli dalga; ışık yüzden, serinlik çukurdan gelir
		vec3 sn = 1.0 - smoothstep(vec3(0.30), vec3(0.90), px0 * vec3(0.8, 3.1, 9.7));
		vec2 q = vec2(p.x * 0.86 + p.y * 0.51, (-p.x * 0.51 + p.y * 0.86) * 0.45);
		const vec2 e = vec2(0.05, 0.0);
		vec3 a0 = vec3(vgur(q * 0.8 + 5.0), vgur(q * 3.1 + 15.0), vgur(q * 9.7 + 25.0));
		vec3 ax = vec3(vgur((q + e.xy) * 0.8 + 5.0), vgur((q + e.xy) * 3.1 + 15.0), vgur((q + e.xy) * 9.7 + 25.0)) - a0;
		vec3 ay = vec3(vgur((q + e.yx) * 0.8 + 5.0), vgur((q + e.yx) * 3.1 + 15.0), vgur((q + e.yx) * 9.7 + 25.0)) - a0;
		vec3 gn = vec3(0.24, 0.085, 0.022) * sn / e.x;
		vec2 eq = vec2(dot(ax, gn), dot(ay, gn));
		vec2 ek = vec2(eq.x * 0.86 - eq.y * 0.51, eq.x * 0.51 + eq.y * 0.86);
		float yk_ = mix(0.5, dot(a0, vec3(0.45, 0.35, 0.20)), sn.x);
		c = mix(c, mix(vec3(0.330, 0.390, 0.490), vec3(0.500, 0.515, 0.535), smoothstep(0.30, 0.66, yk_)) * (0.94 + 0.12 * O.x), k);
		nw = normalize(mix(nw, normalize(N0 + td * 0.12 - vec3(ek.x, 0.0, ek.y) + vec3(mn.x, 0.0, mn.y) * 0.9), k));
		puruz = mix(puruz, 0.75, k);
		ortme = mix(ortme, 1.0, k * 0.7);
		ot_ic *= 1.0 - k;
	}
	{
		vec2 T = vec2(boy_, q1.g);       // yama türevi (zemin.gd yama_malzeme) W ve T'yi kullanır
		//YAMA_KENAR
	}

	// ---- ışık
	c = clamp(c, vec3(0.0), vec3(0.9));
	if (dist > 110.0) { nw = normalize(mix(nw, normalize(vec3(nw.x * 0.25, 1.0, nw.z * 0.25)), smoothstep(110.0, 190.0, dist) * smoothstep(0.045, 0.12, V.y) * 0.75 * (1.0 - max(cw, ob3)))); }      // tepeden bakışta güneşe ters küçük yamaç sahipsiz koyu leke gibi durmasın
	vec3 nx = dFdx(nw);
	vec3 ny = dFdy(nw);
	puruz = clamp(puruz, 0.05, 1.0);
	puruz = sqrt(sqrt(puruz * puruz * puruz * puruz + min(0.18, 0.5 * (dot(nx, nx) + dot(ny, ny)))));
	float nv = clamp(dot(nw, V), 0.0, 1.0);
	float F = 0.04 + (max(1.0 - puruz, 0.04) - 0.04) * pow(1.0 - nv, 5.0);
	vec3 r = reflect(-V, nw);
	vec3 yan = mix(ortam(clamp(r.y * 2.2, -1.0, 1.0)), ortam(r.y), puruz);
	vec2 ds_ = vec2(dFdx(sev), dFdy(sev));
	vec2 gs_ = vec2(ds_.x * dy.y - ds_.y * dx.y, ds_.y * dx.x - ds_.x * dy.x) * sign(dx.x * dy.y - dx.y * dy.x);      // suyun derinleştiği yön
	if (gol > 0.01) {      // birikinti: gök, bulut ve kıyıdaki otun ters görüntüsü
		r = normalize(mix(r, reflect(-V, vec3(0.0, 1.0, 0.0)), gol));      // su yüzeyi tam yatay: altındaki çakılın kabartısı aynayı bozmasın
		yan = mix(yan, yansi_gok(r, p, mix(k_ot, kr[1], 0.35) * 0.62, 1.0) * vec3(0.52, 0.61, 0.66) * mix(1.0, 1.10, smoothstep(0.25, 0.55, V.y)), gol);
		vec2 az_ = normalize(V.xz + 1e-6);
		float tf_ = smoothstep(0.36, 0.74, vgur(az_ * 21.0 + 57.0)) * (0.35 + 0.65 * vgur(az_ * 90.0 + 67.0)) + 0.22 * vgur(az_ * 240.0 + 77.0);      // karşı kıyıdaki ot: tutam tutam, ucu suya doğru sivrilir
		float ky2_ = 0.0;
		if (dist < 30.0 && ckl < 0.06 && asinma_acik > 0.5) {      // çakıl okunmayan yerde tek ek okuma: ışın yönünde kıyı ne kadar yakın (toplam 14'ü aşmaz)
			float uz2_ = clamp(0.11 * length(V.xz) / max(V.y, 0.02), 0.35, 1.5);      // 11 cm'lik otun sudaki boyu (m)
			float ag2_ = textureLod(asinma, muv_ - az_ * uz2_ / asinma_alan.zw, 0.0).g;
			float yk3_ = 1.0 - smoothstep(0.10, 0.62, ag2_);      // 1: karşı kıyının dibinde
			ky2_ = su_b * smoothstep(-0.05, 0.05, yk3_ - mix(0.86, 0.22, tf_)) * (1.0 - smoothstep(0.30, 0.50, V.y));
		}
		yan = mix(yan, mix(vec3(0.085, 0.066, 0.044), mix(k_ot, kr[1], 0.35) * vec3(0.50, 0.56, 0.42), smoothstep(0.08, 0.30, tf_)) * (ortam(0.3) + ufuk * 0.6), ky2_ * 0.88);      // karşı kıyının ıslak toprağı ve otu suda koyu görünür
		F = mix(F, clamp(0.03 + 0.97 * pow(1.0 - nv, 4.4) + 0.05 * smoothstep(25.0, 60.0, dist), 0.0, 0.92) * mix(1.0, 0.12 * smoothstep(0.0, 0.10, sev) + 0.88 * smoothstep(0.02, 0.40, sev + (vgur(p * 2.1 + 1061.0) - 0.5) * 0.26 + (vgur(p * 6.3 + 1071.0) - 0.5) * 0.10), su_b), gol);
		F = mix(F, mix(0.03, 0.17, smoothstep(0.05, 0.50, sev + (vgur(p * 0.9 + 1151.0) - 0.5) * 0.70)), gol * smoothstep(0.24, 0.40, V.y) * smoothstep(30.0, 55.0, dist));      // yukarıdan bakışta kıyı koyu ve çamurlu, orta yer yer göğü gösterir
      // kıyıda sığ: çamurlu dip görünür, ortada ayna
	}
	F *= 1.0 - 0.62 * nmk_ * (1.0 - gol);
	if (isb_ > 0.01) {      // uzak ıslak kum: çok yatık bakışta ince su göğü gösterir; kıyı boyunca parça parça
		float py_ = smoothstep(0.42, 0.62, vgur(vec2((wpos.x + wpos.z * 0.7) / 13.0, dy_su * 2.6 + 20.0)) * 0.55 + vgur(vec2((wpos.x + wpos.z * 0.7) / 3.7, dy_su * 6.0 + 60.0)) * 0.45);
		F = mix(F, 0.52, isb_ * py_ * (1.0 - cw) * (1.0 - ob3) * smoothstep(-0.05, 0.10, dy_su));
		yan = mix(yan, mix(ufuk, gok, 0.35) * vec3(0.90, 0.92, 0.90), isb_ * py_);
	}
	F *= 1.0 - 0.75 * cmr * (1.0 - gol);      // pürüzlü çamur göğü mor bir perde gibi yansıtmasın
	if (hkg_ > 0.01) {      // suyun dibindeki çamurda ince su filmi: parça parça göğü gösterir
		F = mix(F, clamp(0.05 + 0.75 * pow(1.0 - nv, 3.0), 0.0, 0.40), hkg_ * (1.0 - gol));
		yan = mix(yan, mix(ufuk, gok, 0.65) * vec3(0.80, 0.92, 0.98), hkg_ * (1.0 - gol) * 0.9);
	}
	if (cila_ > 0.01) {      // suyun yeni çekildiği kum: ince su filmi göğü gösterir
		float ky_ = wpos.x + wpos.z * 0.7;
		float fs_ = 0.055 + 0.120 * vgur(vec2(ky_, 612.0) / 2.6) + 0.050 * vgur(vec2(ky_, 640.0) / 0.8);      // son dalganın çekildiği yay (m, sudan yükseklik)
		float fl_ = smoothstep(fs_ + 0.012, fs_ - 0.030, dy_su + (vgur(p * 6.0 + 761.0) - 0.5) * 0.018);
		float st_ = smoothstep(0.36, 0.62, vgur(vec2(ky_ / 2.3, dy_su * 46.0 + 10.0)) * 0.50 + vgur(vec2(ky_ / 0.8, dy_su * 95.0 + 30.0)) * 0.30 + vgur(p * 5.0 + 781.0) * 0.20);      // su filmi yer yer kopar: parıltı kıyı boyunca uzayan parçalar
		F = mix(F, clamp(0.05 + 0.80 * pow(1.0 - nv, 2.8), 0.0, 0.46) * mix(0.08, mix(0.30, 1.0, st_), fl_), cila_);
		yan = mix(yan, mix(ufuk, gok, 0.80) * vec3(0.70, 0.92, 0.90), cila_ * 0.95);      // soluk ufuk değil, tepedeki mavi: soluk yansıma kumu kuru gösteriyordu
	}
	if (duvar.w > 0.0 && isl > 0.02) {      // sur dibinde ıslak yer duvarı gösterir: taş örgüsü, tuğla kuşağı, hafif titreme
		float yk_ = -dot(r.xz, duvar.xy);
		float uz_ = (dot(wpos.xz, duvar.xy) - duvar.z) / max(yk_, 1e-3);
		vec2 ti_ = (vec2(vgur(p * vec2(4.0, 2.0) + 17.0), vgur(p * vec2(11.0, 6.0) + 27.0)) - 0.5) * vec2(0.16, 0.09);
		float yy_ = wpos.y + r.y * uz_ + ti_.x + ti_.y;
		float al_y = dot(wpos.xz + r.xz * uz_, vec2(-duvar.y, duvar.x)) + ti_.y * 1.5;
		float tg_ = step(0.001, duvar_serit.y) * smoothstep(duvar_serit.y + 0.02, duvar_serit.y - 0.02, abs(yy_ - duvar_serit.x));
		vec2 bo_ = mix(vec2(0.82, 0.40), vec2(0.34, 0.085), step(0.5, tg_));
		float sr_ = floor(yy_ / bo_.y);
		float xq_ = al_y / bo_.x + hash3(vec2(sr_, 7.0)).x;
		vec3 hb_ = hash3(vec2(floor(xq_), sr_));
		vec2 kn2 = abs(vec2(fract(xq_), fract(yy_ / bo_.y)) - 0.5);
		float dz2 = max(smoothstep(0.470, 0.496, kn2.x), smoothstep(0.415, 0.49, kn2.y));      // derz
		vec3 tn2 = mix(dog(duvar_renk.rgb) * mix(vec3(0.62, 0.62, 0.66), vec3(1.32, 1.24, 1.06), hb_.x) * (hb_.y < 0.18 ? vec3(0.62, 0.70, 0.84) : vec3(1.0)), vec3(0.300, 0.105, 0.060) * (0.6 + 0.7 * hb_.x), tg_);
		float lk2 = vgur(vec2(al_y * 5.0, yy_ * 7.0)) * 0.6 + vgur(vec2(al_y * 13.0, yy_ * 17.0)) * 0.4;      // taşın yüzü: leke ve pürüz
		float ks2 = vgur(vec2(al_y * 0.9 + 5.0, yy_ * 0.35)) * 0.55 + vgur(vec2(al_y * 2.6, yy_ * 0.5)) * 0.45;      // yukarıdan inen akıntı izi
		vec3 dc = mix(dog(duvar_renk.rgb), tn2, 0.55) * (ortam(0.0) + ufuk * 1.1) * (1.0 - 0.20 * dz2) * (0.66 + 0.62 * lk2) * mix(0.62, 1.10, smoothstep(0.30, 0.60, ks2));
		float ort2_ = step(1e-3, yk_) * step(duvar_uc.x, al_y) * step(al_y, duvar_uc.y) * (1.0 - smoothstep(duvar.w - 0.1, duvar.w + 0.1, yy_));
		yan = mix(yan, dc * vec3(0.88, 0.84, 0.76), ort2_ * gol);
		F = mix(F, F * 0.72, ort2_ * gol);      // duvar gökten koyudur: suyun kendi rengi de görünür
	}
	float pay = (1.0 - 0.45 * puruz) * mix((1.0 - ot_ic * 0.8) * (1.0 - uk * 0.8), 1.0, gol);
	al_l = c;
	is_l = (c * ortam(nw.y) * ortme + yan * F * ortme * pay) * isik_var;
	float kyp_ = max(smoothstep(0.0, 0.15, gol) * (1.0 - smoothstep(0.92, 1.0, gol)), 0.75 * nmk_ * (1.0 - gol));      // su kıyısı ve nemli çamur: yarı pürüzlü piksel güneşi tel tel parlatıyordu
	dg_l = vec3(gk * mix(1.0, ortme, 0.45), ot_ic * (1.0 - cw) + 1.5 * cw * (1.0 - tasli), pay * (1.0 - kyp_));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = cik(c);
	ROUGHNESS = puruz;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	AO = mix(ortme, 0.0, isik_var);          // bağlıyken motorun ortam ışığı kapanır (iki kez girmesin)
	EMISSION = cik(is_l);
	if (ayikla > 0) {
		al_l = vec3(0.0);
		is_l = vec3(0.0);
		dg_l = vec3(0.0);
		ALBEDO = vec3(0.0);
		EMISSION = ayikla == 13 ? cik(c) : ayikla == 14 ? vec3(puruz, gk, isl) : ayikla == 1 ? vec3(float(i1) / 8.0, float(i2) / 8.0, a2) : ayikla == 2 ? vec3(w[0] + w[1], w[2] + w[8], w[3] + w[4]) : ayikla == 3 ? nw * 0.5 + 0.5 : ayikla == 12 ? vec3(ot_ic, clamp((V.y - dot(egm, V.xz)) * 5.0, 0.0, 1.0), yatik) : ayikla == 7 ? vec3(oyuk * 0.5 + 0.5, O.x, Q.x) : ayikla == 8 ? vec3(yanli, yg + 0.5, yatik) : ayikla == 9 ? vec3(kuru_k, ot_m, mb.r) : ayikla == 10 ? vec3(yr.x, length(ge_) * 3.0, yanli) : ayikla == 11 ? vec3(yag.y, oyuk * 0.5 + 0.5, kume) : ayikla == 6 ? vec3(ger.z * 0.5, clamp(ufk * 4.0, 0.0, 1.0), cw) : ayikla == 5 ? vec3(sulu, isl, dy_su) : vec3(ortme);
	}
}

void light() {
	float hm = dot(NORMAL, LIGHT);
	float nl = max(hm, 0.0);
	float gc = dg_l.y * 0.22;                                       // ot: yumuşak dönüş (yapraktan geçen ışık)
	float nd = max((hm + gc) / (1.0 + gc), 0.0);
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	vec3 h = normalize(VIEW + LIGHT);
	float nh = max(dot(NORMAL, h), 0.0);
	float al = max(ROUGHNESS * ROUGHNESS, 0.004);
	float d = nh * nh * (al * al - 1.0) + 1.0;
	float dv = al * al / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, al), 1e-4);
	float fr = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	// akşam güneşi çok kızıl: toprağın kendi kızılıyla çarpılınca kiremit rengi oluyordu; ton surun taşına yaklaşır, parlaklık değişmez
	vec3 al_a = mix(al_l, vec3(dot(al_l, vec3(0.2126, 0.7152, 0.0722))) * vec3(0.85, 1.08, 0.74), 0.92 * smoothstep(0.35, 0.80, 1.0 - LIGHT_COLOR.b / max(LIGHT_COLOR.r, 1e-3)));
	vec3 g = LIGHT_COLOR * gunes_carpan * (ATTENUATION * dg_l.x) * (al_a * nd / PI + vec3(min(fr * dv, 8.0) * nl * SPECULAR_AMOUNT * dg_l.z));
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5 && isik_var > 0.5) {
		g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0));
	}
	SPECULAR_LIGHT += g;
}
