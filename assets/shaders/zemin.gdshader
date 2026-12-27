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
uniform float yol_camur = 0.0;       // 1: çiğnenmiş yer çakıl değil çamur (kar yöresi)
uniform float cakil_carpan = 1.0;    // çıplak toprakta çakıl dokusunun payı (kuşatma ovası arnavut kaldırımı gibi okunuyordu)
uniform float ordugah = 0.0;         // 1: haftalardır oturulmuş ordugâh toprağı: ayak/toynak izi, ezik kuru ot, saman, eski ocak yeri; taş tek tük
uniform vec4 c_kaya : source_color = vec4(0.52, 0.49, 0.44, 1.0);    // yamaç kayası
uniform float kuruluk = 0.38;       // 0 sulak çayır … 1 kurak
uniform float cignenme = 0.0;       // genel çiğnenmişlik (ordugâh, kuşatma alanı): çıplak toprak öbekleri artar
uniform float ot_carpan = 1.0;      // otun üst sınırı (sokak: seyrek ot)
uniform float ipucu_guc = 1.0;      // köşe renginin toprak/kum tonunu ne kadar koruduğu (0: yalnız palet)
uniform float su_y = -10000.0;      // su yüzeyi (ağın kendi uzayında y); kıyı bantları
uniform vec2 su_z = vec2(-1000000.0, 1000000.0);   // kıyı bandının dünya z aralığı (sudan uzakta aynı yükseklikten geçen yamaca köpük çizilmesin)
uniform float kar = 0.0;            // Edirne avlusu (Şubat): karla örtü
uniform float olcek = 1.0;          // desen ölçeği (1 = dünya metresi)
uniform vec4 ipucu : source_color = vec4(1.0);   // köşe rengi olmayan ağlar için ipucu (köşe rengiyle çarpılır)
uniform vec2 yama_boyut = vec2(1.0);    // yama türevi: düzlemin boyutu (m)
uniform float yama_kenar = 2.0;          // yama türevi: kenarın gürültüyle eridiği genişlik (m)
// El boyaması dikişsiz doku dizisi (G-model, 0.99.133): katman 0 ot, 1 kuru ot, 2 toprak, 3 çamur, 4 çakıl, 5 kaya, 6 kum.
// Paletin rengi korunur; doku yalnız ayrıntı (renk oranı) ve kabartma (normal) ekler. doku_var 0: eski görünüş.
uniform sampler2DArray d_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray d_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float doku_var = 0.0;
uniform float doku_guc = 0.85;
uniform float doku_kabartma = 0.9;
uniform float yamac = 1.0;          // 1: uzak yamaçta ayrıntı dokusu yandan izdüşer (tepeden izdüşüm göz hizasından yatay çizgi çizgi eziliyordu);
                                    //    yüzey sırt sırt kırılır, çıkma kaya, çalılık ve patika seçilir (tepeler pürüzsüz yeşil kubbeydi). 0: kapalı
uniform float ot_doy = 0.74;        // otun doygunluğu (1: eski, zehir yeşili)
uniform float ciceksiz = 0.0;       // 1: ot katmanında çiçeksiz doku (Mart başı çayırı)

varying vec3 wpos;
varying vec3 wnor;
varying float ly;
varying vec2 lxz;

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
// yandan izdüşmüş ayrıntı: türevler eksen seçilmeden önce alınır (eksen sınırında bulanık dikiş kalmaz); uzakta okunsun diye iri
vec3 dk_yan(int i, vec2 q, vec2 dx, vec2 dy, float karis) {
	float s = 1.0 / (DK_OLCEK[i] * 1.6);
	vec2 q2 = vec2(q.x * 0.9 - q.y * 0.436, q.x * 0.436 + q.y * 0.9);
	vec3 t = textureGrad(d_renk, vec3(q * s, float(i)), dx * s, dy * s).rgb * (1.0 - karis)
		+ textureGrad(d_renk, vec3(q2 * s * 0.61 + 0.29, float(i)), dx * s * 0.61, dy * s * 0.61).rgb * karis;
	return pow(clamp(t / DK_ORT[i], vec3(0.25), vec3(2.2)), vec3(2.2));
}
// yamaç ayrıntısı: üç ölçekli YUMUŞAK gürültü (q: yandan izdüşüm, m). Doku ince taneli olduğundan kaba basamağı okunur
// (tam çözünürlükte kaya ve çalı lekesi kamuflaj gibi karıncalanıyordu); pl: pikselin metre boyunun basamağı (uzakta titreşmesin)
vec2 ydon(vec2 q, float c, float s) { return vec2(q.x * c - q.y * s, q.x * s + q.y * c); }
// kaba basamağı yumuşak okur (B-spline, dört örnek): düz ara değerin kırık eğimi kabartmada kare kare basamak çiziyordu
vec4 gyum(vec2 q, float b, float l) {
	float n = 256.0 / exp2(b);
	vec2 t = q * n - 0.5;
	vec2 i = floor(t);
	vec2 f = t - i;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 g0 = w0 + w1;
	vec2 g1 = 1.0 - g0;
	vec2 h0 = (i - 0.5 + w1 / g0) / n;
	vec2 h1 = (i + 1.5 + w3 / g1) / n;
	vec4 y = (textureLod(gurultu, h0, b) * g0.x + textureLod(gurultu, vec2(h1.x, h0.y), b) * g1.x) * g0.y
		+ (textureLod(gurultu, vec2(h0.x, h1.y), b) * g0.x + textureLod(gurultu, h1, b) * g1.x) * g1.y;
	return l > b ? mix(y, textureLod(gurultu, q, l), min(l - b, 1.0)) : y;
}
float ym(vec2 q, float s, float ofs, float pl) {
	float ls = log2(s);
	return textureLod(gurultu, ydon(q, 0.939, 0.343) / s + ofs, max(4.0, pl - ls)).r * 0.56
		+ textureLod(gurultu, ydon(q, 0.622, -0.783) / (s * 0.43) + ofs * 1.7, max(4.0, pl - ls + 1.22)).g * 0.30
		+ textureLod(gurultu, ydon(q, -0.129, 0.992) / (s * 0.17) + ofs * 2.3, max(3.5, pl - ls + 2.56)).r * 0.14;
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
}

// iki ölçekte, döndürülmüş örnek (yalnız yumuşak kanallar R, G)
vec2 n2(vec2 p, float s1, float s2, float a) {
	vec2 q = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
	return (texture(gurultu, p / s1).rg + texture(gurultu, q / s2 + 0.37).gr) * 0.5;
}

// Yakın yer döküntüsü (2. tur: "ön plan boş, tek dokulu çatlak toprak"): ayak/toynak izi, saman çöpü, iki boy ince taş. Doku okumaz.
float kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 dokuntu(vec3 c, vec2 p, float dist, float ciplak, float kume, float isik, float ordu) {
	float son = 1.0 - smoothstep(8.0, 14.0, dist);
	float px = fwidth(p.x) + fwidth(p.y);
	// (hücre başına tek rastgele sayı: ötekiler ondan türer, açı için sin/cos yerine kaydırılmış yön)
	// iz: 0,42 m'lik hücrede oval çukur; bir yanı gölge, öbür yanı aydınlık dudak
	vec2 g = p / 0.42; float h = kh(floor(g));
	vec2 y = normalize(vec2(kh(floor(p / 3.4) + 5.0), 0.5) - 0.5 + vec2(0.001, 0.22) + vec2(0.0, 0.25 * h));
	vec2 f = fract(g) - 0.5 + (fract(h * vec2(37.0, 91.0)) - 0.5) * 0.35;
	vec2 q = vec2(f.x * y.x - f.y * y.y, f.x * y.y + f.y * y.x) * vec2(2.1, 5.0);
	float r = length(q);
	float iz = step(0.76 - 0.36 * kume - 0.16 * ordu, h) * ciplak * son;
	c *= 1.0 - 0.17 * (1.0 - smoothstep(0.45, 0.80, r)) * iz;
	c *= 1.0 + 0.16 * smoothstep(0.62, 0.85, r) * (1.0 - smoothstep(0.85, 1.12, r)) * smoothstep(-0.1, 0.4, q.y) * iz;
	// ince taş: hücre başına bir, boy ve ton rastgele, alt yanında gölge
	g = p / 0.23; h = kh(floor(g) + 19.0);
	f = fract(g) - 0.5 + (fract(h * vec2(53.0, 119.0)) - 0.5) * 0.5;
	float h2 = fract(h * 17.0);
	f.x *= 0.7 + 0.6 * h2;
	float ry = 0.05 + 0.13 * h2 * h2;
	float var = step(0.80 - 0.25 * kume + 0.16 * ordu, h) * son * (0.35 + 0.65 * ciplak);
	c *= 1.0 - 0.35 * (1.0 - smoothstep(ry, ry + 0.07, length(f - vec2(0.03, 0.045)))) * var;
	c = mix(c, vec3(0.35, 0.32, 0.265) * isik * (0.70 + 0.7 * fract(h * 31.0)), (1.0 - smoothstep(ry - 0.02, ry + px * 2.0, length(f))) * var * 0.9);
	// saman: öbek öbek ince çizgi
	g = p / 0.38; h = kh(floor(g) + 41.0); h2 = fract(h * 29.0);
	y = normalize(vec2(h, h2) - 0.5 + 0.001);
	f = fract(g) - 0.5 + (fract(h * vec2(71.0, 133.0)) - 0.5) * 0.4;
	q = abs(vec2(f.x * y.x - f.y * y.y, f.x * y.y + f.y * y.x));
	float s = (1.0 - smoothstep(0.009, 0.009 + px * 1.6, q.y)) * step(q.x, 0.12 + 0.2 * h2) * step(0.86 - 0.55 * kume - 0.16 * ordu, fract(h * 53.3));
	return mix(c, vec3(0.45, 0.345, 0.16) * isik, s * 0.75 * son);
}

// Eski ocak yeri: 13 m'lik hücrelerin üçte birinde sönmüş, dağılmış kül (x: is, y: kül)
vec2 ocak_izi(vec2 p, vec2 bozuk) {
	vec2 g = p / 13.0;
	float h = kh(floor(g) + 71.0);
	vec2 f = (fract(g) - 0.5) * 13.0 + (fract(h * vec2(41.0, 97.0)) - 0.5) * 8.0;
	float r = length(f + (bozuk - 0.5) * 1.5) / (0.55 + 0.5 * fract(h * 23.0));
	float v = step(0.66, h);
	return vec2((1.0 - smoothstep(0.35, 1.15, r)) * v, (1.0 - smoothstep(0.5, 1.9, r)) * v);
}

void fragment() {
	vec2 p = wpos.xz / olcek;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float mikro = 1.0 - smoothstep(16.0, 55.0, dist);     // mikro ayrıntı yakında
	float orta = 1.0 - smoothstep(320.0, 1100.0, dist);   // orta öbekler çok uzakta yumuşar
	float egim = 1.0 - clamp(wnor.y, 0.0, 1.0);

	// ---- ipucu: köşe rengi (Compatibility'de doğrusal gelir) → yaklaşık sRGB'de sınıfla
	vec3 h = COLOR.rgb * ipucu.rgb;
	vec3 hs = sqrt(max(h, vec3(0.0)));
	float L = lum(h);
	float yesil = clamp((hs.g - max(hs.r, hs.b)) * 12.0, 0.0, 1.0);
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
	// yamaç: eğimli ve gözden uzak yerde ayrıntı yandan izdüşer
	float yam = yamac * smoothstep(0.012, 0.045, egim) * smoothstep(6.0, 18.0, dist);
	vec2 yq = vec2(0.0);
	vec2 yx = vec2(0.0);
	vec2 yy = vec2(0.0);
	if (yamac > 0.5) {
		vec3 wx = dFdx(wpos) / olcek;
		vec3 wy = dFdy(wpos) / olcek;
		bool xe = abs(wnor.x) * (0.75 + 0.5 * O.x) > abs(wnor.z);
		yq = vec2(xe ? p.y : p.x, wpos.y / olcek * 1.3);
		yx = vec2(xe ? wx.z : wx.x, wx.y * 1.3);
		yy = vec2(xe ? wy.z : wy.x, wy.y * 1.3);
	}
	if (yam > 0.004) {
		vec2 g1 = textureGrad(gurultu, yq / 7.3, yx / 7.3, yy / 7.3).rg;
		vec2 g2 = textureGrad(gurultu, yq.yx / 4.1 + 0.37, yx.yx / 4.1, yy.yx / 4.1).gr;
		W = mix(W, (g1 + g2) * 0.5, yam);
		// orta öbekler de: kuru ot ve toprak lekesi yamaç boyu şerit şerit uzuyordu
		vec2 g3 = textureGrad(gurultu, yq / 19.0 + 0.61, yx / 19.0, yy / 19.0).rg;
		vec2 g4 = textureGrad(gurultu, yq.yx / 13.0 + 0.17, yx.yx / 13.0, yy.yx / 13.0).gr;
		vec2 g5 = textureGrad(gurultu, yq / 41.0 + 0.23, yx / 41.0, yy / 41.0).gr;
		Q = mix(Q, (g3 + g4) * 0.5, yam);
		O = mix(O, (g5 + g3.yx) * 0.5, yam);
		T = mix(T, vec2(0.5), 0.8 * yam);
		mikro *= 1.0 - 0.85 * yam;
	}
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
	float kuru_k = smoothstep(0.3, 0.85, kur + (Q.x - 0.5) * 0.8) * (1.0 - 0.5 * uzak);
	kuru_k = mix(kuru_k, 1.0, ordugah * 0.6);      // ezik ot: çiçekli çayır değil
	ot = mix(ot, c_kuru.rgb, kuru_k);
	// el boyaması doku: yakında tam, uzakta yarı (mipmap ortalamaya iner)
	float dk = 1.0 - smoothstep(30.0, 140.0, dist);
	float dg = doku_var * doku_guc * mix(0.45, 1.0, dk);
	float kar_k = smoothstep(0.41, 0.59, W.x * 0.6 + O.y * 0.4);       // iki örnek arasındaki karışım (tekrar kırıcı)
	// (katman dokusu yalnız ağırlığı olan yerde okunur: %0,4'ün altı gözle ayırt edilmez, okuma sayısı yarıya iner)
	int ot_kat = ciceksiz > 0.5 ? 1 : 0;
	vec3 d_ot = mix(kuru_k < 0.996 ? dk_oran(ot_kat, p, kar_k) : vec3(1.0), kuru_k > 0.004 ? dk_oran(1, p, kar_k) : vec3(1.0), kuru_k);
	if (yam > 0.004) d_ot = mix(d_ot, mix(dk_yan(ot_kat, yq, yx, yy, kar_k), dk_yan(1, yq, yx, yy, kar_k), kuru_k), yam);
	d_ot = mix(vec3(lum(d_ot)), d_ot, 0.55);      // dokunun çiğ yeşili ve çiçek benekleri oranda katlanıyordu
	ot *= mix(vec3(1.0), d_ot, dg);
	ot *= clamp(L / max(lum(c_ot.rgb), 0.01), 0.45, 1.04);    // koyu ipucu (gece bölümleri) koyu kalır
	ot *= vec3(1.04, 1.0, 0.88);                               // Nisan sıcaklığı (gök ışığında nane rengine kaçmasın)
	// ipucunun kendi yeşili (tarla parseli, bağ, koru): soldurulmuş hâliyle karışır; uzakta ağırlığı artar (makro renk kalır)
	vec3 ot_ip = mix(h, vec3(L), 0.4 - 0.15 * uzak) * vec3(1.02, 1.0, 0.86);
	ot = mix(ot, ot_ip, 0.25 + 0.55 * uzak);
	ot = mix(vec3(lum(ot)) * vec3(1.05, 1.0, 0.86), ot, ot_doy);

	// ---- toprak katmanı: ipucunun tonu (yol, kum, taş) korunur; yeşil ipucunda palet toprağı
	vec3 topr = c_toprak.rgb * (0.9 + 0.2 * M.y);
	vec3 h_t = mix(h, c_toprak.rgb * clamp(L / max(lum(c_toprak.rgb), 0.01), 0.5, 1.4), yesilimsi);
	topr = mix(topr, h_t * (0.86 + 0.28 * Q.y) * (0.92 + 0.16 * O.x), ipucu_guc * (1.0 - yesil));
	// toprakta orta ölçek nem/kir lekesi (yumuşak, düzensiz): düz tek renk kalmaz
	topr *= 1.0 - 0.14 * smoothstep(0.55, 0.8, W.y * 0.5 + (1.0 - O.y) * 0.5) * (1.0 - acik * 0.4);
	topr = mix(topr, c_cakil.rgb * clamp(L / max(lum(c_cakil.rgb), 0.01), 0.6, 1.3), gri * (1.0 - yesil) * 0.25);
	vec3 d_cakil = dk_oran(4, p, kar_k);
	d_cakil = mix(vec3(lum(d_cakil)), d_cakil, 0.4);      // dokunun mavi taşları oranda katlanıp turkuaza kaçıyordu
	float cak_k = clamp(gri * (1.0 - yesil) * 0.6 + acik * 0.3 + 0.8 * smoothstep(0.42, 0.58, Q.x * 0.6 + W.x * 0.4), 0.0, 1.0);   // çatlak toprak dokusu her yerde değil: sıkışmış ince taşlı yerle bölünür
	cak_k *= cakil_carpan;
	vec3 d_topr = mix(cak_k < 0.996 ? dk_oran(2, p, kar_k) : vec3(1.0), d_cakil, cak_k);
	// ordugâh: öbek öbek ayak/toynak izli sıkışmış toprak ve ezilmiş kuru ot (aynı toprak dokusu yan yana yinelenmesin)
	float ez_iz = ordugah * smoothstep(0.47, 0.60, W.y * 0.55 + Q.y * 0.45);
	float ez_ot = ordugah * 0.75 * smoothstep(0.49, 0.62, W.x * 0.5 + O.y * 0.5) * (1.0 - ez_iz);
	if (ez_iz > 0.004) d_topr = mix(d_topr, vec3(lum(dk_oran(3, p, kar_k))) * vec3(1.03, 1.0, 0.95), ez_iz * 0.62);
	if (ez_ot > 0.004) d_topr = mix(d_topr, dk_oran(1, p, 1.0 - kar_k), ez_ot);
	if (yam > 0.004) d_topr = mix(d_topr, dk_yan(2, yq, yx, yy, kar_k), yam);
	// tozlu, kurumuş sırtlar
	topr = mix(topr, mix(topr * 1.12, c_kum.rgb * clamp(L / max(lum(c_kum.rgb), 0.01), 0.25, 0.75), 0.4), ordugah * 0.75 * smoothstep(0.45, 0.62, O.x * 0.6 + W.x * 0.4));
	topr *= mix(vec3(1.0), d_topr, dg);

	// ---- ot ↔ toprak sınırı: ipucunun yeşilliği + bükme + çiğnenme + öbekler
	float otluk = yesil + bukme;
	otluk -= cignenme * 0.45 * smoothstep(0.4, 0.7, O.x);
	otluk -= cignenme * 0.3 * smoothstep(0.5, 0.72, Q.x + (W.y - 0.5) * 0.3);     // çiğnenmiş yerde küçük çıplak öbekler
	otluk -= smoothstep(0.6, 0.78, Q.x) * 0.5 * (1.0 - yesil * 0.5);           // otun içinde çıplak toprak öbekleri
	otluk += smoothstep(0.62, 0.8, O.y) * 0.45 * (1.0 - acik * 0.55) * (1.0 - cignenme * 0.5);   // toprakta ot öbekleri
	otluk -= smoothstep(0.25, 0.6, egim) * 0.9;                                  // dik yer: toprak/kaya
	// sınır tutam tutam dağılır, kıyıdaki ot kurudur (yere yapıştırılmış keskin kenarlı yeşil yama gibi duruyordu)
	float tutam = texture(gurultu, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 0.8 + 0.37).g - 0.5;
	otluk += tutam * 0.7 * mikro * (1.0 - smoothstep(0.10, 0.42, abs(otluk - 0.5)));
	float ot_m = smoothstep(0.38, 0.64, otluk);
	ot = mix(ot, c_kuru.rgb * clamp(L / max(lum(c_ot.rgb), 0.01), 0.45, 1.0), 0.6 * (1.0 - smoothstep(0.5, 0.95, otluk)));
	ot_m = mix(yesil, ot_m, orta) * ot_carpan;
	vec3 c = mix(topr, ot, ot_m);

	// ---- makro alaca (30–60 m): toprakta yer yer yeşillenen nadas/çayır lekesi, her yerde ton dalgası (uzaktan da düz
	//      renk okunmaz)
	float alaca = smoothstep(0.52, 0.72, M.y * 0.6 + O.y * 0.4);
	c = mix(c, mix(c, ot * 0.96, 0.5), (1.0 - ot_m) * alaca * (1.0 - cignenme * 0.7) * (1.0 - acik * 0.5));
	c *= 0.88 + 0.24 * smoothstep(0.25, 0.75, M.x * 0.6 + O.x * 0.4);

	// ---- çamur öbekleri (nemli dipte, çiğnenmiş yerde)
	float camur_m = smoothstep(0.66, 0.78, nem * 0.6 + (1.0 - Q.y) * 0.45 + cignenme * 0.12 + bukme * 0.25) * (1.0 - ot_m * 0.8);
	vec3 d_camur = camur_m * orta > 0.004 ? dk_oran(3, p, kar_k) : vec3(1.0);
	c = mix(c, mix(c_camur.rgb * mix(vec3(1.0), d_camur, dg), c, 0.25), camur_m * orta);
	// ---- çakıl öbekleri (renk değil, taneleri sıklaşır; burada yalnız hafif gri ton)
	float cakil_m = smoothstep(0.66, 0.78, (1.0 - O.y) * 0.55 + W.y * 0.45 + gri * 0.25) * (1.0 - ot_m) * (1.0 - camur_m) * min(cakil_carpan, 1.0);
	c = mix(c, mix(c, c_cakil.rgb * mix(vec3(1.0), d_cakil, dg), 0.35), cakil_m * 0.5 * orta);
	// ---- dik yamaç kayası
	float kaya_m = smoothstep(0.45, 0.72, egim + (O.x - 0.5) * 0.3);
	c = mix(c, c_kaya.rgb * (0.85 + 0.3 * Q.x) * mix(vec3(1.0), kaya_m > 0.004 ? dk_oran(5, p, kar_k) : vec3(1.0), dg), kaya_m);

	// ---- yamacın yüzü: sırt ve oyuk, çalılık, patika, çıkma kaya (tepeler pürüzsüz yeşil kubbeydi)
	vec3 yam_n = vec3(0.0);
	if (yam > 0.004) {
		vec3 tx = abs(wnor.x) * (0.75 + 0.5 * O.x) > abs(wnor.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		float pl = log2(max(max(length(yx), length(yy)) * 256.0, 0.0001));
		float ince_y = 1.0 - smoothstep(60.0, 180.0, dist);
		vec2 fr = vec2(textureLod(gurultu, yq / 2.3, max(2.0, pl - 1.2)).r, textureLod(gurultu, yq.yx / 3.1 + vec2(0.4, 0.1), max(2.0, pl - 1.63)).g) - 0.5;
		float mk = textureLod(gurultu, ydon(yq, 0.825, 0.565) / 97.0 + vec2(0.2, 0.6), 4.0).r - 0.5;
		float mk2 = textureLod(gurultu, ydon(yq, 0.565, -0.825) / 83.0 + vec2(0.7, 0.1), 4.0).g - 0.5;
		float h0 = ym(yq, 64.0, 0.11, pl);
		vec2 su = ydon(yq, 0.939, 0.343) / 64.0 + 0.11;
		float hh = textureLod(gurultu, su, 4.0).r;
		float hx = textureLod(gurultu, su + vec2(0.939, 0.343) * 0.025, 4.0).r - hh;      // 1,6 m yanda
		float hy = textureLod(gurultu, su + vec2(-0.343, 0.939) * 0.025, 4.0).r - hh;     // 1,6 m yukarıda
		yam_n = -(tx * hx + vec3(0.0, hy, 0.0)) * 3.2 * yam;
		c *= mix(1.0, 0.82 + 0.34 * smoothstep(0.42, 0.58, h0), yam);      // sırt solgun, oyuk koyu
		vec2 qe = yq + fr * 0.8 * ince_y;
		// çalılık: öbek öbek; üstü aydınlık, dibi gölgeli
		float tc = 0.570 + mk2 * 0.45;
		float cl = ym(qe, 30.0, 0.47, pl) + (0.5 - h0) * 0.30;
		float cu = ym(qe + vec2(0.0, 0.8), 30.0, 0.47, pl) + (0.5 - h0) * 0.30;
		float cm = smoothstep(tc, tc + 0.022, cl) * (1.0 - smoothstep(0.40, 0.62, egim)) * (1.0 - smoothstep(0.0, 0.3, kar)) * (1.0 - acik * 0.8);
		float isk = clamp(L / max(lum(c_ot.rgb), 0.01), 0.3, 1.04);
		c *= 1.0 - 0.36 * smoothstep(tc - 0.022, tc + 0.012, cu) * (1.0 - cm) * (1.0 - smoothstep(0.0, 0.3, kar)) * (1.0 - acik * 0.8) * yam;
		vec3 cr = mix(vec3(lum(c_ot2.rgb)), c_ot2.rgb, 0.75) * isk * (0.28 + 0.72 * smoothstep(-0.026, 0.036, cl - cu)) * mix(vec3(1.0), dk_yan(0, yq * 1.7, yx * 1.7, yy * 1.7, kar_k), 0.45);
		c = mix(c, cr, cm * yam * 0.92);
		// patika: yumuşak alanın eş değer çizgisi boyunca dolanan yarım metrelik iz
		vec2 ps = vec2(1.0, 1.9) / 110.0;
		float p0 = textureLod(gurultu, yq * ps + 0.31, 4.6).r;
		vec2 pg = (vec2(textureLod(gurultu, (yq + vec2(1.5, 0.0)) * ps + 0.31, 4.6).r, textureLod(gurultu, (yq + vec2(0.0, 1.5)) * ps + 0.31, 4.6).r) - p0) / 1.5;
		float pm = 1.0 - smoothstep(0.14, 0.46, abs(p0 - 0.5) / max(length(pg), 0.0012) + fr.x * 0.45);
		pm *= smoothstep(-0.03, 0.03, mk - 0.01) * (1.0 - smoothstep(90.0, 240.0, dist)) * (1.0 - cm);
		c = mix(c, topr * vec3(1.10, 1.07, 1.0), pm * yam * 0.62);
		// çıkma kaya: katman katman, üstü aydınlık, dibi gölgeli; dik yerde çoğalır
		float ks = 0.636 - 0.100 * smoothstep(0.05, 0.24, egim) - 0.035 * smoothstep(0.52, 0.62, h0) + mk * 0.40;
		float k0 = ym(qe * vec2(1.0, 1.7), 37.0, 0.83, pl);
		float ku = ym((qe + vec2(0.0, 0.55)) * vec2(1.0, 1.7), 37.0, 0.83, pl);
		float km = smoothstep(ks, ks + 0.016, k0);
		c *= 1.0 - 0.38 * smoothstep(ks - 0.012, ks + 0.015, ku) * (1.0 - km) * yam;
		vec3 kr = c_kaya.rgb * 0.88 * isk * (0.52 + 0.62 * smoothstep(-0.022, 0.03, k0 - ku)) * mix(vec3(1.0), dk_yan(5, yq, yx, yy, kar_k), 0.75);
		c = mix(c, kr, km * yam);
		ot_m *= 1.0 - max(km, max(pm, cm)) * yam;
		kaya_m = max(kaya_m, km * yam);
	}

	// ---- aşınma maskesi
	vec4 a = vec4(0.0);
	if (asinma_acik > 0.5) {
		vec2 uv = (mix(wpos.xz, lxz, asinma_yerel) + (W - 0.5) * 1.6 - asinma_alan.xy) / asinma_alan.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			a = texture(asinma, uv);
		}
		float yol = smoothstep(0.25, 0.6, a.r + bukme * 0.4);
		vec3 sik = mix(c_toprak.rgb * 1.06, c_cakil.rgb, 0.22) * (0.92 + 0.16 * O.y) * mix(vec3(1.0), mix(d_topr, d_cakil, 0.5 * min(cakil_carpan, 1.0)), dg);
		// karlı yöre: karın ezildiği yerde ıslak çamur çıkar (çakıl döşeli yol değil)
		sik = mix(sik, mix(c_toprak.rgb, c_camur.rgb, 0.3 + 0.5 * Q.x) * mix(vec3(1.0), mix(d_topr, d_camur, 0.65), dg), yol_camur);
		c = mix(c, sik, yol);
		ot_m *= 1.0 - yol;
		float cam = smoothstep(0.25, 0.6, a.g + bukme * 0.3);
		c = mix(c, c_camur.rgb * (0.9 + 0.2 * T.y) * mix(vec3(1.0), d_camur, dg), cam * 0.9);
		ot_m *= 1.0 - cam;
		float is_m = smoothstep(0.2, 0.7, a.b + (T.x - 0.5) * 0.3);
		c = mix(c, vec3(0.085, 0.08, 0.075), is_m * 0.85);
		// temas: yapının dibinde toprak eteği + kararma
		c = mix(c, c_toprak.rgb * 0.82, smoothstep(0.3, 0.8, a.a) * 0.55);
		c *= 1.0 - 0.36 * smoothstep(0.45, 1.0, a.a);
	}

	// ---- su kıyısı: köpük çizgisi, ıslak koyu bant, kum/çakıl şeridi
	float dy = ly - su_y;          // ağın kendi uzayında (v2 dönüşümlü bağlansa da)
	if (dy > -0.6 && dy < 3.0 && wpos.z > su_z.x && wpos.z < su_z.y) {
		float serit = 1.0 - smoothstep(0.05, 0.24 + O.x * 0.22 + (W.y - 0.5) * 0.1, dy);
		c = mix(c, mix(c_kum.rgb * mix(vec3(1.0), dk_oran(6, p, kar_k), dg), c_cakil.rgb * mix(vec3(1.0), d_cakil, dg),
			smoothstep(0.55, 0.72, Q.y)), serit * (1.0 - kaya_m * 0.5));
		ot_m *= 1.0 - serit;
		float islak = 1.0 - smoothstep(0.03, 0.18 + W.x * 0.12, dy);
		c *= 1.0 - 0.4 * islak;
		float kopuk = (1.0 - smoothstep(0.0, 0.07, abs(dy - 0.04 - 0.04 * sin(TIME * 0.8 + p.x * 0.3 + W.y * 6.0))))
			* smoothstep(0.4, 0.6, W.x);
		c = mix(c, vec3(0.86, 0.87, 0.84), kopuk * 0.7);
	}

	// ---- mikro (uzakta söner); el boyaması doku varken eski gürültü taneleri hafifler
	mikro *= 1.0 - 0.6 * doku_var * dk;
	// ot: açık uçlar ve koyu aralar; çok yönlü tane (damga yok)
	float ince = texture(gurultu, vec2(p.x * 0.6 - p.y * 0.8, p.x * 0.8 + p.y * 0.6) / 0.41).r - 0.5;
	float ince2 = texture(gurultu, vec2(p.x * 0.8 + p.y * 0.6, -p.x * 0.6 + p.y * 0.8) / 0.17 + 0.61).g - 0.5;
	float tane = (T.x - 0.5) * 0.9;
	c *= 1.0 + mix(tane * 0.3 + ince2 * 0.25, ince * 0.75 + ince2 * 0.6 + tane * 0.3, ot_m) * mikro;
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

	// ---- iki ölçekli çıplak toprak tonu + yakın döküntü
	if (kar < 0.01) {
		float cip = (1.0 - ot_m) * (1.0 - kaya_m);
		c *= mix(1.0, mix(0.80, 1.14, smoothstep(0.34, 0.66, W.y)) * mix(0.86, 1.10, smoothstep(0.36, 0.64, O.x)), cip * orta);
		c *= mix(vec3(1.0), mix(vec3(1.05, 1.0, 0.92), vec3(0.94, 1.0, 1.05), smoothstep(0.38, 0.62, Q.x * 0.6 + W.x * 0.4)), cip);
		c *= mix(1.0, mix(0.80, 1.14, smoothstep(0.32, 0.68, W.x * 0.5 + T.y * 0.5)), ot_m * orta);      // ot öbeği: aynı tutam yinelenmesin
		if (dist < 14.0) {
			c = dokuntu(c, p, dist, cip * (1.0 - camur_m * 0.6), smoothstep(0.46, 0.66, Q.y * 0.55 + W.x * 0.45), clamp(L / 0.16, 0.25, 1.1), ordugah);
		}
		if (ordugah > 0.01 && dist < 90.0) {
			vec2 oc = ocak_izi(p, W) * ordugah * cip * (1.0 - smoothstep(50.0, 90.0, dist));
			c = mix(c, vec3(0.30, 0.285, 0.265) * clamp(L / 0.16, 0.25, 1.1) * (0.8 + 0.4 * T.x), oc.y * 0.5);
			c = mix(c, vec3(0.06, 0.055, 0.05), oc.x * 0.55 * (0.6 + 0.8 * T.y));
		}
	}

	// ---- kar (Edirne, Şubat)
	float kar_h = 0.0;
	if (kar > 0.0) {
		// kenarda kalınlığı olan kar: eşik dar, içeri doğru kabarır; kıyısında erimiş ıslak çamur, kirli ince buz
		float kpl = log2(max(max(length(dFdx(p)), length(dFdy(p))) * 256.0, 0.0001));
		float kf1 = 0.5 * (gyum(ydon(p, 0.939, 0.343) / 11.0 + 0.13, 4.0, kpl - 3.46).r + gyum(ydon(p, 0.622, -0.783) / 4.7 + 0.71, 4.0, kpl - 2.23).g);
		float kf2 = gyum(ydon(p, -0.129, 0.992) / 1.9 + 0.37, 3.0, kpl - 0.93).r;
		float ky = kar + (kf1 - 0.5) * 1.5 + (kf2 - 0.5) * 0.34 - a.r * 0.6 - a.g * 0.8 - egim * 0.6;      // yumuşak: kalınlık bundan
		float kv = ky + (T.x - 0.5) * 0.08 * mikro;
		float k = smoothstep(0.43, 0.43 + 0.025 + 0.05 * smoothstep(20.0, 80.0, dist), kv);
		float kal = smoothstep(0.42, 0.62, ky);
		c *= mix(vec3(1.0), vec3(0.50, 0.50, 0.53), smoothstep(0.22, 0.42, kv) * (1.0 - k));
		vec3 kc = vec3(0.86, 0.88, 0.9) * (0.93 + 0.09 * T.x);
		kc = mix(vec3(0.50, 0.485, 0.47), kc, smoothstep(0.0, 0.45, kal));
		kc *= mix(vec3(1.0), vec3(0.83, 0.89, 0.98), smoothstep(0.47, 0.60, kf1) * 0.6);      // rüzgârın oyduğu mavimsi çukurlar
		c = mix(c, kc, k);
		kar_h = kal * (0.085 + (kf2 - 0.5) * 0.05);
		ot_m *= 1.0 - k;
	}

	if (doku_var > 0.5) {
		vec3 nt = mix(ot_m < 0.996 ? dk_normal(2, p, kar_k) : vec3(0.0, 0.0, 1.0), ot_m > 0.004 ? dk_normal(ot_kat, p, kar_k) : vec3(0.0, 0.0, 1.0), ot_m);
		if (ez_iz > 0.004) nt = mix(nt, dk_normal(3, p, kar_k), ez_iz * 0.7 * (1.0 - ot_m));
		if (ez_ot > 0.004) nt = mix(nt, dk_normal(1, p, 1.0 - kar_k), ez_ot * 0.8 * (1.0 - ot_m));
		if (camur_m * orta > 0.004) nt = mix(nt, dk_normal(3, p, kar_k), camur_m * orta);
		float n4 = max(cakil_m * 0.5 * orta, cak_k * 0.8 * (1.0 - ot_m) * (1.0 - camur_m));
		if (n4 > 0.004) nt = mix(nt, dk_normal(4, p, kar_k), n4);
		if (kaya_m > 0.004) nt = mix(nt, dk_normal(5, p, kar_k), kaya_m);
		float nk = doku_kabartma * dk * (1.0 - kar) * (1.0 - 0.85 * yam);
		vec3 nw = normalize(wnor + vec3(nt.x, 0.0, nt.y) * nk + yam_n);
		if (kar > 0.0) {      // karın kalınlığı ışık alır
			vec3 sx = dFdx(wpos);
			vec3 sy = dFdy(wpos);
			vec3 r1 = cross(sy, wnor);
			vec3 r2 = cross(wnor, sx);
			float dt = dot(sx, r1);
			vec3 kg = sign(dt) * (dFdx(kar_h) * r1 + dFdy(kar_h) * r2) * (1.0 - smoothstep(25.0, 60.0, dist));
			nw = normalize(abs(dt) * nw - kg);
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	}
	//YAMA_KENAR
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
}
