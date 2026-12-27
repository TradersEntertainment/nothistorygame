// İSTANBUL v2 ZEMİNİ (TUR-6): ortak zemin malzemesinin (assets/shaders/zemin.gdshader) v2'ye özel kopyası; yayındaki
// bölümler ortak dosyayı kullanmaya devam eder. Farklar ("yeşil halı" kusuru): mikro ayrıntı daha uzağa kadar ve daha
// güçlü (doku enerjisi yayındaki ölçüye), ot daha seyrek ve solgun (Nisan sonu, kuşatma: tozlu, ezilmiş), toprak/ot/çakıl
// yamaları orta ölçekte belirgin, ot tutamı gölgesi (0,3–0,8 m öbek), ezilmiş toprakta ayak/tekerlek izi çizgileri.
// Köşe renginin alfası (a < 1) = ÇIPLAKLIK ipucu: 0 tam ezilmiş toprak (ordugâh, sur dibi, yol), 1 doğal.
// ZEMİN: oyunun ortak zemin malzemesi (scripts/level/zemin.gd). Tek geçiş, gl_compatibility.
// Köşe rengi yalnız İPUCU: "burada ne var" (yeşil → ot, kahve → toprak, açık bej → kum/yol, gri → taş). Görünen ot rengi
// yöre paletinden gelir (Nisan sonu Trakya'sı: solgun bahar yeşili, sarımsı kuru ot, sıcak toprak, gri-bej çakıl, koyu
// çamur); toprak/kum/yol tonunu ipucu korur. Üç ölçek, hepsi dünya uzayında, iki ayrı ölçekte döndürülmüş örnekle
// (döşeme tekrarı seçilmez):
//   makro (20–60 m): kuruluk ve nem, ton değişimi;
//   orta (1–8 m): ot ↔ kuru ot ↔ çıplak toprak ↔ çamur ↔ çakıl öbekleri; sınırlar gürültüyle bükülmüş (köşe renginin
//                 doğrusal geçişi de bu eşikle düzensiz, yumuşak kenara döner: cetvelle kesilmiş çokgen kalmaz);
//   mikro (< 0,5 m): ot tanesi, çakıl taneleri (hücresel, gölgeli), kuru toprakta çatlak ağı; uzakta söner.
// Eğim (dik yer toprak/kaya), su kıyısı (ıslak koyu bant, kum/çakıl şeridi, köpük çizgisi), aşınma maskesi
// (R yol/çiğnenmiş, G çamur/tekerlek izi, B ocak isi, A yapı dibi temas kararması + toprak eteği).
// Gürültü dokusu (assets/textures/zemin_gurultu.png, 256 px, döşemesiz): R, G yumuşak fbm; B hücresel uzaklık (F1);
// A hücre başına rastgele değer.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D asinma : hint_default_black, filter_linear, repeat_disable;
uniform vec4 asinma_alan = vec4(0.0, 0.0, 1.0, 1.0);    // x0, z0, genişlik, derinlik (dünya m)
uniform float asinma_acik = 0.0;
uniform float asinma_yerel = 0.0;   // 1: maske ağın kendi uzayında (v2: dünya kökü dönüşümlü bağlansa da)

uniform vec4 c_ot : source_color = vec4(0.49, 0.54, 0.35, 1.0);      // solgun bahar yeşili
uniform vec4 c_ot2 : source_color = vec4(0.41, 0.47, 0.29, 1.0);     // gölgeli/yoğun ot
uniform vec4 c_kuru : source_color = vec4(0.65, 0.60, 0.41, 1.0);    // sarımsı kuru ot
uniform vec4 c_toprak : source_color = vec4(0.54, 0.43, 0.31, 1.0);  // sıcak toprak
uniform vec4 c_camur : source_color = vec4(0.31, 0.25, 0.20, 1.0);   // koyu çamur
uniform vec4 c_cakil : source_color = vec4(0.58, 0.55, 0.49, 1.0);   // gri-bej çakıl
uniform vec4 c_kum : source_color = vec4(0.73, 0.66, 0.53, 1.0);     // kıyı kumu
uniform vec4 c_kaya : source_color = vec4(0.52, 0.49, 0.44, 1.0);    // yamaç kayası
uniform float kuruluk = 0.38;       // 0 sulak çayır … 1 kurak
uniform float cignenme = 0.0;       // genel çiğnenmişlik (ordugâh, kuşatma alanı): çıplak toprak öbekleri artar
uniform float ot_carpan = 1.0;      // otun üst sınırı (sokak: seyrek ot)
uniform float ipucu_guc = 1.0;      // köşe renginin toprak/kum tonunu ne kadar koruduğu (0: yalnız palet)
uniform float su_y = -10000.0;      // su yüzeyi (ağın kendi uzayında y); kıyı bantları
uniform float kar = 0.0;            // Edirne avlusu (Şubat): karla örtü
uniform float olcek = 1.0;          // desen ölçeği (1 = dünya metresi)
uniform vec4 ipucu : source_color = vec4(1.0);   // köşe rengi olmayan ağlar için ipucu (köşe rengiyle çarpılır)
uniform float ot_soluk = 0.35;       // v2: otun solgunluğu (0 palet, 1 kuru-zeytin)
uniform float tutam = 1.0;           // v2: ot tutamı / toprak tanesi gölge gücü
uniform vec2 yama_boyut = vec2(1.0);    // yama türevi: düzlemin boyutu (m)
uniform float yama_kenar = 2.0;          // yama türevi: kenarın gürültüyle eridiği genişlik (m)

varying vec3 wpos;
varying vec3 wnor;
varying float ly;
varying vec2 lxz;
varying float uc;                   // sur dibi eteğinin dış ucu (UV2.x: 0 gövde … 1 uç); öbür ağlarda 0
uniform float dik_yan = 0.0;
// Yakında el boyaması toprak/çakıl/kuru ot dokusu ve kabartması (ortak zeminle aynı dizi; v2 yalnız gürültüyle boyanıyordu)
uniform sampler2DArray d_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray d_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float doku_var = 0.0;
uniform float doku_kabartma = 0.9;
uniform float ova_ot = 0.0;       // açık ovada ezilmeden kalmış ot adaları (zemin_isik.gd; sokakta 0)
uniform vec3 gok = vec3(0.0);     // alacakaranlıkta gökten ek pay (byz_city.zemin_gok)

float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// katmanların sRGB ortalaması (dokunun kendi ortalaması; oran 1 civarında kalsın)
const vec3 DK_ORT[7] = vec3[7](vec3(0.349, 0.601, 0.171), vec3(0.643, 0.534, 0.246), vec3(0.532, 0.375, 0.223),
	vec3(0.237, 0.198, 0.166), vec3(0.573, 0.533, 0.479), vec3(0.574, 0.564, 0.534), vec3(0.883, 0.747, 0.458));
const float DK_OLCEK[7] = float[7](3.0, 3.0, 3.5, 3.0, 2.2, 4.5, 3.2);   // bir döşemenin dünya metresi

// doku oranı (doğrusal uzaya: oran^2.2) ve tanjant normali; iki ölçek + dönük ikinci örnek: tekrar okunmasın
vec3 dk_oran(int i, vec2 p, float karis) {
	vec2 u1 = p / DK_OLCEK[i];
	vec2 u2 = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / (DK_OLCEK[i] * 1.37) + 0.29;
	// (iki örnekten yalnız ağırlığı olan okunur)
	vec3 t = (karis < 0.996 ? texture(d_renk, vec3(u1, float(i))).rgb * (1.0 - karis) : vec3(0.0)) + (karis > 0.004 ? texture(d_renk, vec3(u2, float(i))).rgb * karis : vec3(0.0));
	return pow(clamp(t / DK_ORT[i], vec3(0.25), vec3(2.2)), vec3(2.2));
}
vec3 dk_normal(int i, vec2 p, float karis) {
	vec2 u1 = p / DK_OLCEK[i];
	vec2 u2 = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / (DK_OLCEK[i] * 1.37) + 0.29;
	vec3 a = karis < 0.996 ? texture(d_normal, vec3(u1, float(i))).rgb * 2.0 - 1.0 : vec3(0.0, 0.0, 1.0);
	vec3 b = karis > 0.004 ? texture(d_normal, vec3(u2, float(i))).rgb * 2.0 - 1.0 : vec3(0.0, 0.0, 1.0);
	b.xy = vec2(b.x * 0.8 + b.y * 0.6, -b.x * 0.6 + b.y * 0.8);   // dönük örneğin eğimini geri döndür
	return mix(a, b, karis);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ly = VERTEX.y;
	lxz = VERTEX.xz;
	uc = UV2.x;
}

// iki ölçekte, döndürülmüş örnek (yalnız yumuşak kanallar R, G)
vec2 n2(vec2 p, float s1, float s2, float a) {
	vec2 q = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
	return (texture(gurultu, p / s1).rg + texture(gurultu, q / s2 + 0.37).gr) * 0.5;
}

// Taş döşemenin üstüne yayılan sur dibi toprağı (yalnız etek malzemesi verir; dünya x0, z0, x1, z1): düz kesik kenar yerine
// kırıntılı, seyrelen kıyı
uniform vec4 doseme = vec4(0.0);
uniform float doseme_y = 0.0;
float dh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float dn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dh(i), dh(i + vec2(1, 0)), f.x), mix(dh(i + vec2(0, 1)), dh(i + vec2(1, 1)), f.x), f.y); }

// Yakın yer döküntüsü (2. tur: "ön plan boş, tek dokulu çatlak toprak"): ayak/toynak izi, saman çöpü, iki boy ince taş. Doku okumaz.
float kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 dokuntu(vec3 c, vec2 p, float dist, float ciplak, float kume, float isik) {
	float son = 1.0 - smoothstep(8.0, 14.0, dist);
	float px = fwidth(p.x) + fwidth(p.y);
	// (hücre başına tek rastgele sayı: ötekiler ondan türer, açı için sin/cos yerine kaydırılmış yön)
	// iz: 0,42 m'lik hücrede oval çukur; bir yanı gölge, öbür yanı aydınlık dudak
	vec2 g = p / 0.42; float h = kh(floor(g));
	vec2 y = normalize(vec2(kh(floor(p / 3.4) + 5.0), 0.5) - 0.5 + vec2(0.001, 0.22) + vec2(0.0, 0.25 * h));
	vec2 f = fract(g) - 0.5 + (fract(h * vec2(37.0, 91.0)) - 0.5) * 0.35;
	vec2 q = vec2(f.x * y.x - f.y * y.y, f.x * y.y + f.y * y.x) * vec2(2.1, 5.0);
	float r = length(q);
	float iz = step(0.76 - 0.36 * kume, h) * ciplak * son;
	c *= 1.0 - 0.17 * (1.0 - smoothstep(0.45, 0.80, r)) * iz;
	c *= 1.0 + 0.16 * smoothstep(0.62, 0.85, r) * (1.0 - smoothstep(0.85, 1.12, r)) * smoothstep(-0.1, 0.4, q.y) * iz;
	// ince taş: hücre başına bir, boy ve ton rastgele, alt yanında gölge
	g = p / 0.23; h = kh(floor(g) + 19.0);
	f = fract(g) - 0.5 + (fract(h * vec2(53.0, 119.0)) - 0.5) * 0.5;
	float h2 = fract(h * 17.0);
	f.x *= 0.7 + 0.6 * h2;
	float ry = 0.05 + 0.13 * h2 * h2;
	float var = step(0.80 - 0.25 * kume, h) * son * (0.35 + 0.65 * ciplak);
	c *= 1.0 - 0.35 * (1.0 - smoothstep(ry, ry + 0.07, length(f - vec2(0.03, 0.045)))) * var;
	c = mix(c, vec3(0.35, 0.32, 0.265) * isik * (0.70 + 0.7 * fract(h * 31.0)), (1.0 - smoothstep(ry - 0.02, ry + px * 2.0, length(f))) * var * 0.9);
	// saman: öbek öbek ince çizgi
	g = p / 0.38; h = kh(floor(g) + 41.0); h2 = fract(h * 29.0);
	y = normalize(vec2(h, h2) - 0.5 + 0.001);
	f = fract(g) - 0.5 + (fract(h * vec2(71.0, 133.0)) - 0.5) * 0.4;
	q = abs(vec2(f.x * y.x - f.y * y.y, f.x * y.y + f.y * y.x));
	float s = (1.0 - smoothstep(0.009, 0.009 + px * 1.6, q.y)) * step(q.x, 0.12 + 0.2 * h2) * step(0.86 - 0.55 * kume, fract(h * 53.3));
	return mix(c, vec3(0.45, 0.345, 0.16) * isik, s * 0.75 * son);
}

void fragment() {
	if (doseme.z > doseme.x && wpos.x > doseme.x && wpos.x < doseme.z && wpos.z > doseme.y && wpos.z < doseme.w) {
		float tn = 1.0 - smoothstep(0.004, 0.014, fwidth(wpos.x) + fwidth(wpos.z));      // ince kırıntı yalnız yakında (uzakta titremesin)
		float kir = dn(wpos.xz * 1.3) * 0.40 + dn(wpos.xz * 4.5 + 7.0) * 0.16 + dn(wpos.xz * 17.0) * 0.18 + mix(0.13, dn(wpos.xz * 58.0) * 0.26, tn);
		if (wpos.y - doseme_y < 0.012 + 0.34 * smoothstep(0.30, 0.78, kir)) { discard; }
	}
	if (uc > 0.02) {      // eteğin ucu üçgen üçgen (testere dişi) bitiyordu: kırıntılanıp seyrelir
		float ku = dn(wpos.xz * 1.1 + 3.0) * 0.42 + dn(wpos.xz * 3.7 + 11.0) * 0.26 + dn(wpos.xz * 14.0) * 0.20 + dn(wpos.xz * 47.0) * 0.12;
		if (ku < mix(-0.15, 0.98, uc)) { discard; }
	}
	// ASCI 44: döküm yığınlarının dik yanında doku aşağı doğru sakız gibi uzuyordu: dik yüzde yükseklik de örneğe girer
	vec2 p = (wpos.xz + wnor.xz * wpos.y * dik_yan * smoothstep(0.12, 0.42, 1.0 - wnor.y)) / olcek;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float mikro = 1.0 - smoothstep(28.0, 95.0, dist);     // mikro ayrıntı yakında (v2: daha uzağa kadar)
	float tutam_m = 1.0 - smoothstep(60.0, 220.0, dist);  // v2: orta-mikro (tutam/öbek) ayrıntısı
	float orta = 1.0 - smoothstep(320.0, 1100.0, dist);   // orta öbekler çok uzakta yumuşar
	float egim = 1.0 - clamp(wnor.y, 0.0, 1.0);

	// ---- ipucu: köşe rengi (Compatibility'de doğrusal gelir) → yaklaşık sRGB'de sınıfla
	vec3 h = COLOR.rgb * ipucu.rgb;
	vec3 hs = sqrt(max(h, vec3(0.0)));
	float L = lum(h);
	float ciplak = 1.0 - clamp(COLOR.a, 0.0, 1.0);                       // v2: köşe alfası çıplaklık ipucu
	float yesil = clamp((hs.g - max(hs.r, hs.b)) * 12.0, 0.0, 1.0) * (1.0 - ciplak);
	float yesilimsi = clamp((hs.g - max(hs.r, hs.b)) * 25.0 + 0.2, 0.0, 1.0);   // toprağa yeşil ton taşınmasın
	float acik = smoothstep(0.42, 0.62, lum(hs));                       // açık bej: kum/yol/döşeme
	float doy = max(hs.r, max(hs.g, hs.b)) - min(hs.r, min(hs.g, hs.b));
	float gri = 1.0 - clamp(doy * 7.0, 0.0, 1.0);

	// ---- gürültüler (yumuşak; her biri ayrı ölçek ve açı)
	vec2 M = n2(p, 230.0, 141.0, 0.6);     // makro: x kuruluk, y nem
	vec2 O = n2(p, 37.0, 23.0, 1.1);       // orta öbek 1
	vec2 Q = n2(p, 17.0, 11.0, 2.3);       // orta öbek 2
	vec2 W = n2(p, 6.1, 3.7, 0.9);         // kenar bükme
	vec2 T = n2(p, 1.9, 1.15, 1.7);        // mikro tane
	float bukme = (W.x - 0.5) * 0.6 + (Q.y - 0.5) * 0.35 + (T.x - 0.5) * 0.15 * mikro;

	// ---- makro: kuruluk ve nem
	float kur = clamp(kuruluk + (M.x - 0.5) * 1.0, 0.0, 1.0);
	float nem = clamp((M.y - 0.5) * 1.6 + 0.4 - kuruluk * 0.45, 0.0, 1.0);
	// dipte nem: suya yakın alçak yerde (su_y tanımlıysa) toprak koyulaşır, ot gürleşir, çamur artar
	float dip = 1.0 - smoothstep(0.3, 4.0, ly - su_y);
	nem = clamp(nem + dip * 0.35, 0.0, 1.0);
	kur = clamp(kur - dip * 0.3, 0.0, 1.0);

	// ---- ot katmanı (paletten; ipucunun parlaklığına hafif uyar)
	vec3 ot = mix(c_ot2.rgb, c_ot.rgb, smoothstep(0.35, 0.65, O.y + (T.y - 0.5) * 0.3 * mikro));
	float uzak = smoothstep(60.0, 350.0, dist);
	ot = mix(ot, c_kuru.rgb, smoothstep(0.3, 0.85, kur + (Q.x - 0.5) * 0.8) * (1.0 - 0.5 * uzak));
	ot *= clamp(L / max(lum(c_ot.rgb), 0.01), 0.45, 1.04);    // koyu ipucu (gece bölümleri) koyu kalır
	ot *= vec3(1.04, 1.0, 0.88);                               // Nisan sıcaklığı (gök ışığında nane rengine kaçmasın)
	ot = mix(ot, mix(c_kuru.rgb, c_toprak.rgb, 0.35) * (0.9 + 0.2 * O.x), ot_soluk * (0.5 + 0.5 * smoothstep(0.3, 0.7, Q.y)));
	// ipucunun kendi yeşili (tarla parseli, bağ, koru): soldurulmuş hâliyle karışır; uzakta ağırlığı artar (makro renk kalır)
	vec3 ot_ip = mix(h, vec3(L), 0.4 - 0.15 * uzak) * vec3(1.02, 1.0, 0.86);
	ot = mix(ot, ot_ip, 0.25 + 0.55 * uzak);

	// ---- toprak katmanı: ipucunun tonu (yol, kum, taş) korunur; yeşil ipucunda palet toprağı
	vec3 topr = c_toprak.rgb * (0.9 + 0.2 * M.y);
	vec3 h_t = mix(h, c_toprak.rgb * clamp(L / max(lum(c_toprak.rgb), 0.01), 0.5, 1.4), yesilimsi);
	topr = mix(topr, h_t * (0.86 + 0.28 * Q.y) * (0.92 + 0.16 * O.x), ipucu_guc * (1.0 - yesil));
	// toprakta orta ölçek nem/kir lekesi (yumuşak, düzensiz): düz tek renk kalmaz
	topr *= 1.0 - 0.14 * smoothstep(0.55, 0.8, W.y * 0.5 + (1.0 - O.y) * 0.5) * (1.0 - acik * 0.4);
	topr = mix(topr, c_cakil.rgb * clamp(L / max(lum(c_cakil.rgb), 0.01), 0.6, 1.3), gri * (1.0 - yesil) * 0.25);
	// v2: çıplak yerde ipucunun zeytin tonu sıcak toprağa çekilir (ezilmiş, tozlu toprak; açık-koyu kesek lekeleri)
	vec3 ezik = mix(c_toprak.rgb * vec3(1.1, 1.03, 0.98), c_cakil.rgb * 0.92, 0.3) * (0.84 + 0.32 * Q.y) * (0.9 + 0.22 * O.x);
	ezik = mix(ezik, c_kuru.rgb * 0.95, smoothstep(0.55, 0.8, W.x) * 0.3);
	ezik = mix(ezik, c_camur.rgb * 1.3, smoothstep(0.62, 0.82, 1.0 - W.x) * 0.35);
	// (ordugâhın önü tek ton koyu kahveydi) tozlu açık sırtlar ile nemli koyu çanaklar öbek öbek ayrılır
	float toz = smoothstep(0.43, 0.60, O.x * 0.5 + Q.y * 0.3 + W.x * 0.2);
	ezik = mix(ezik * vec3(0.80, 0.78, 0.77), mix(ezik * 1.30, c_kum.rgb * 0.88, 0.34), toz);
	topr = mix(topr, ezik, ciplak * 0.8);

	// ---- ot ↔ toprak sınırı: ipucunun yeşilliği + bükme + çiğnenme + öbekler
	float otluk = yesil + bukme;
	otluk -= cignenme * 0.45 * smoothstep(0.4, 0.7, O.x);
	otluk -= cignenme * 0.3 * smoothstep(0.5, 0.72, Q.x + (W.y - 0.5) * 0.3);     // çiğnenmiş yerde küçük çıplak öbekler
	otluk -= smoothstep(0.6, 0.78, Q.x) * 0.5 * (1.0 - yesil * 0.5);           // otun içinde çıplak toprak öbekleri
	otluk += smoothstep(0.62, 0.8, O.y) * 0.45 * (1.0 - acik * 0.55) * (1.0 - cignenme * 0.5);   // toprakta ot öbekleri
	otluk -= smoothstep(0.25, 0.6, egim) * 0.9;                                  // dik yer: toprak/kaya
	otluk -= ciplak * (0.85 - 0.35 * smoothstep(0.62, 0.85, O.y + (W.x - 0.5) * 0.4));       // v2: çıplak yerde ot yalnız kenar öbeklerinde
	otluk += ciplak * 0.60 * smoothstep(0.55, 0.70, O.y * 0.55 + Q.y * 0.3 + W.x * 0.15);       // v2: ezilmemiş ot adaları
	otluk += ciplak * ova_ot * smoothstep(0.54, 0.66, O.y * 0.55 + Q.y * 0.3 + W.x * 0.15);
	// sınır tutam tutam dağılır, kıyıdaki ot kurudur (yere yapıştırılmış keskin kenarlı yeşil yama gibi duruyordu)
	float tutam_k = texture(gurultu, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 0.8 + 0.37).g - 0.5;
	otluk += tutam_k * 0.7 * mikro * (1.0 - smoothstep(0.10, 0.42, abs(otluk - 0.5)));
	float ot_m = smoothstep(0.38, 0.64, otluk);
	ot = mix(ot, c_kuru.rgb * clamp(L / max(lum(c_ot.rgb), 0.01), 0.45, 1.0), 0.6 * (1.0 - smoothstep(0.5, 0.95, otluk)));
	ot_m = mix(yesil, ot_m, orta) * ot_carpan;
	vec3 c = mix(topr, ot, ot_m);

	// ---- makro alaca (30–60 m): toprakta yer yer yeşillenen nadas/çayır lekesi, her yerde ton dalgası (uzaktan da düz
	//      renk okunmaz)
	float alaca = smoothstep(0.52, 0.72, M.y * 0.6 + O.y * 0.4);
	c = mix(c, mix(c, ot * 0.96, 0.5), (1.0 - ot_m) * alaca * (1.0 - cignenme * 0.7) * (1.0 - acik * 0.5) * (1.0 - ciplak));
	c *= 0.88 + 0.24 * smoothstep(0.25, 0.75, M.x * 0.6 + O.x * 0.4);

	// ---- çamur öbekleri (nemli dipte, çiğnenmiş yerde)
	float camur_m = smoothstep(0.66, 0.78, nem * 0.6 + (1.0 - Q.y) * 0.45 + cignenme * 0.12 + bukme * 0.25) * (1.0 - ot_m * 0.8);
	c = mix(c, mix(c_camur.rgb, c, 0.25), camur_m * orta);
	// ---- çakıl öbekleri (renk değil, taneleri sıklaşır; burada yalnız hafif gri ton)
	float cakil_m = smoothstep(0.66, 0.78, (1.0 - O.y) * 0.55 + W.y * 0.45 + gri * 0.25) * (1.0 - ot_m) * (1.0 - camur_m);
	c = mix(c, mix(c, c_cakil.rgb, 0.35), cakil_m * 0.5 * orta);
	// ---- dik yamaç kayası
	float kaya_m = smoothstep(0.45, 0.72, egim + (O.x - 0.5) * 0.3);
	c = mix(c, c_kaya.rgb * (0.85 + 0.3 * Q.x), kaya_m);

	// ---- aşınma maskesi
	vec4 a = vec4(0.0);
	if (asinma_acik > 0.5) {
		vec2 uv = (mix(wpos.xz, lxz, asinma_yerel) + (W - 0.5) * 1.6 - asinma_alan.xy) / asinma_alan.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			a = texture(asinma, uv);
		}
		float yol = smoothstep(0.25, 0.6, a.r + bukme * 0.4);
		vec3 sik = mix(c_toprak.rgb * 1.06, c_cakil.rgb, 0.22) * (0.92 + 0.16 * O.y);
		c = mix(c, sik, yol);
		ot_m *= 1.0 - yol;
		float cam = smoothstep(0.25, 0.6, a.g + bukme * 0.3);
		c = mix(c, c_camur.rgb * (0.9 + 0.2 * T.y), cam * 0.9);
		ot_m *= 1.0 - cam;
		float is_m = smoothstep(0.2, 0.7, a.b + (T.x - 0.5) * 0.3);
		c = mix(c, vec3(0.085, 0.08, 0.075), is_m * 0.85);
		// temas: yapının dibinde toprak eteği + kararma
		c = mix(c, c_toprak.rgb * 0.82, smoothstep(0.3, 0.8, a.a) * 0.55);
		c *= 1.0 - 0.36 * smoothstep(0.45, 1.0, a.a);
	}

	// ---- su kıyısı: köpük çizgisi, ıslak koyu bant, kum/çakıl şeridi
	float dy = ly - su_y;          // ağın kendi uzayında (v2 dönüşümlü bağlansa da)
	if (dy > -0.6 && dy < 3.0) {
		float serit = 1.0 - smoothstep(0.05, 0.24 + O.x * 0.22 + (W.y - 0.5) * 0.1, dy);
		c = mix(c, mix(c_kum.rgb, c_cakil.rgb, smoothstep(0.55, 0.72, Q.y)), serit * (1.0 - kaya_m * 0.5));
		ot_m *= 1.0 - serit;
		float islak = 1.0 - smoothstep(0.03, 0.18 + W.x * 0.12, dy);
		c *= 1.0 - 0.4 * islak;
		float kopuk = (1.0 - smoothstep(0.0, 0.07, abs(dy - 0.04 - 0.04 * sin(TIME * 0.8 + p.x * 0.3 + W.y * 6.0))))
			* smoothstep(0.4, 0.6, W.x);
		c = mix(c, vec3(0.86, 0.87, 0.84), kopuk * 0.7);
	}

	// ---- mikro (uzakta söner)
	// ot: açık uçlar ve koyu aralar; çok yönlü tane (damga yok)
	// küçük karolar (0,17–0,73 m) çimende balık pulu gibi sıra sıra okunuyordu: örnek yeri orta gürültüyle bükülür, iki açı
	// karışır, karo ekranda birkaç on piksele inince söner (yerini büyük ölçekler alır)
	vec2 pk = p + (W - 0.5) * 1.7 + (T - 0.5) * 0.45;
	float px = length(fwidth(p));
	float kucuk = 1.0 - smoothstep(0.012, 0.05, px);
	float ince = (texture(gurultu, vec2(pk.x * 0.6 - pk.y * 0.8, pk.x * 0.8 + pk.y * 0.6) / 0.41).r
		+ texture(gurultu, vec2(pk.x * 0.94 + pk.y * 0.34, -pk.x * 0.34 + pk.y * 0.94) / 0.67 + 0.19).g - 1.0) * 0.72 * mix(0.3, 1.0, kucuk);
	float ince2 = (texture(gurultu, vec2(pk.x * 0.8 + pk.y * 0.6, -pk.x * 0.6 + pk.y * 0.8) / 0.17 + 0.61).g - 0.5) * kucuk;
	float tane = (T.x - 0.5) * 0.9;
	c *= 1.0 + mix(tane * 0.55 + ince2 * 0.45 + ince * 0.25, ince * 1.1 + ince2 * 0.85 + tane * 0.4, ot_m) * mikro;
	// v2: ot tutamı ve toprak kesekleri (0,3–0,8 m öbek): tepesi açık, arası koyu — orta uzaklıkta da doku okunur
	vec2 tq = mix(vec2(0.5) + (T.yx - 0.5) * 0.8, n2(pk, 0.73, 0.47, 2.9), mix(0.35, 1.0, 1.0 - smoothstep(0.03, 0.1, px)));
	float tk = (tq.x - 0.5) * 1.6 + (tq.y - 0.5) * 0.8;
	c *= 1.0 + tk * mix(0.16 - 0.07 * doku_var * (1.0 - smoothstep(24.0, 60.0, dist)), 0.30, ot_m) * tutam * tutam_m;
	// v2: çıplak toprakta orta ölçek (2–6 m) nem/toz alacası: koyu nemli lekeler, açık tozlu sırtlar
	float alac2 = smoothstep(0.3, 0.75, W.y * 0.7 + T.y * 0.3);
	c *= mix(1.0, 0.8 + 0.34 * alac2, ciplak * (1.0 - ot_m) * tutam_m);
	// otta açık sap uçları ve koyu dip boşlukları (çok yönlü; damga yok)
	c = mix(c, c * vec3(1.12, 1.12, 0.92), smoothstep(0.12, 0.25, ince2) * ot_m * 0.5 * mikro);
	c *= 1.0 - smoothstep(0.1, 0.22, -ince) * ot_m * 0.22 * mikro;
	// toprak: çakıl taneleri (hücre başına rastgele boy ve ton: halka/yineleme yok), zemine yakın tonda, hafif gölgeli
	vec4 ct = texture(gurultu, p / 2.3 + 0.21);
	float tas_var = (1.0 - ot_m) * clamp(0.05 + cakil_m * 0.5 + kaya_m * 0.3 + gri * 0.1 - camur_m * 0.05, 0.0, 0.7);
	float secili = step(1.0 - tas_var, ct.a);
	float r0 = 0.1 + 0.13 * fract(ct.a * 7.31);
	float tas = (1.0 - smoothstep(r0 - 0.05, r0, ct.b)) * secili;
	float ton = fract(ct.a * 13.7);
	vec3 tas_c = mix(c, c_cakil.rgb * (L > 0.02 ? 1.0 : 0.5), 0.25 + 0.2 * ton) * (1.0 + 0.1 * ton) * (0.97 + 0.4 * clamp(r0 - ct.b, 0.0, 0.2));
	c = mix(c, tas_c, tas * mikro * 0.85);
	// taşın dibinde hafif gölge (halka değil: yalnız bir yanda)
	vec4 ct2 = texture(gurultu, p / 2.3 + 0.21 + vec2(0.0035, 0.0035));
	c *= 1.0 - (1.0 - smoothstep(r0 - 0.05, r0, ct2.b)) * secili * (1.0 - tas) * 0.18 * mikro;
	// kuru toprakta çatlak ağı (hücre sınırı; ~0,7 m'lik çokgenler)
	float cb = texture(gurultu, p / 16.0 + 0.53).b;
	float catlak = smoothstep(0.47, 0.53, cb) * (1.0 - ot_m) * (1.0 - camur_m) * smoothstep(0.45, 0.75, kur)
		* (1.0 - a.r) * (1.0 - cakil_m) * smoothstep(0.5, 0.65, Q.y);
	c *= 1.0 - catlak * 0.22 * mikro;

	// ---- yakın yer: boyalı doku, kabartma, iki ölçekli ton ve döküntü (iz, ince taş, saman)
	if (kar < 0.01 && dist < 60.0) {
		float cip = (1.0 - ot_m) * (1.0 - kaya_m);
		float yd = 1.0 - smoothstep(24.0, 60.0, dist);
		if (doku_var > 0.5) {
			float kar_k = smoothstep(0.41, 0.59, W.x * 0.6 + O.y * 0.4);
			// ezilmiş yer (ordugâh, sur dibi, toprak yol) dere yatağı gibi çakıl değil: taş tek tük, yer yer ayak/toynak izi, ezik kuru ot
			float ck = smoothstep(0.42, 0.58, Q.x * 0.6 + W.x * 0.4) * (1.0 - 0.9 * smoothstep(0.25, 0.7, ciplak));
			float ez = smoothstep(0.25, 0.7, ciplak) * cip;
			float w3 = ez * 0.62 * smoothstep(0.47, 0.60, W.y * 0.55 + Q.y * 0.45);
			float w1e = ez * 0.55 * smoothstep(0.49, 0.62, W.x * 0.5 + O.y * 0.5) * (1.0 - w3);
			vec3 o = vec3(0.0);
			vec3 nt = vec3(0.0);
			float w2 = (1.0 - ot_m) * (1.0 - ck), w4 = (1.0 - ot_m) * ck, w1 = ot_m;
			if (w2 > 0.004) { o += dk_oran(2, p, kar_k) * w2; nt += dk_normal(2, p, kar_k) * w2; } else { o += vec3(w2); }
			if (w4 > 0.004) { vec3 dc = dk_oran(4, p, kar_k); o += mix(vec3(lum(dc)), dc, 0.4) * w4; nt += dk_normal(4, p, kar_k) * w4; } else { o += vec3(w4); }
			if (w1 > 0.004) { o += dk_oran(1, p, kar_k) * w1; nt += dk_normal(1, p, kar_k) * w1; } else { o += vec3(w1); }
			if (w3 > 0.004) { o = mix(o, vec3(lum(dk_oran(3, p, kar_k))) * vec3(1.03, 1.0, 0.95), w3); nt = mix(nt, dk_normal(3, p, kar_k), w3); }
			if (w1e > 0.004) { o = mix(o, dk_oran(1, p, 1.0 - kar_k), w1e); nt = mix(nt, dk_normal(1, p, 1.0 - kar_k), w1e); }
			c *= mix(vec3(1.0), o, 0.62 * yd * (1.0 - kaya_m));
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnor + vec3(nt.x, 0.0, nt.y) * doku_kabartma * 0.85 * yd), 0.0)).xyz);
		}
		c *= mix(1.0, mix(0.86, 1.10, smoothstep(0.34, 0.66, W.y)), cip * yd);
		if (dist < 14.0) {
			c = dokuntu(c, p, dist, cip * (1.0 - camur_m * 0.6), smoothstep(0.46, 0.66, Q.y * 0.55 + W.x * 0.45), clamp(L / 0.16, 0.25, 1.1));
		}
	}

	// ---- kar (Edirne, Şubat)
	if (kar > 0.0) {
		float k = smoothstep(0.35, 0.55, kar + (O.x - 0.5) * 0.5 - a.r * 0.6 - a.g * 0.8 - egim * 0.6);
		c = mix(c, vec3(0.86, 0.88, 0.9) * (0.94 + 0.08 * T.x), k);
	}

	//YAMA_KENAR
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
	EMISSION = ALBEDO * gok;
	ROUGHNESS = 1.0;
}
