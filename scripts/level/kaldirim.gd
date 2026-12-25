extends RefCounted
## Taş kaldırım (Props "cobble"): bütün oyunun sokakları aynı 2,5 m'lik deseni aynı parlaklıkta yineliyordu. Işık kitaplığı
## (isik.gd kod()) bu parçayı desenin gölgelendiricisine ekler; malzeme StandardMaterial3D kalır (ıslaklık kodu onu değiştirir).
## Yalnız üst yüzde: dönük ikinci desen bölge bölge (dikiş toprakla kapanır), iki ölçekli ton, derzde toprak ve ot, toprağa gömülen
## çökük taşlar, nemli yama, ince taş ve yakında saman. Ek yük: üç doku okuması, yakında bir de kabartı için. KALDIRIM0=1: eski görünüş.

static var acik := not OS.has_environment("KALDIRIM0")
const GURULTU := "res://assets/textures/zemin_gurultu.png"

const ISLEV := """
uniform sampler2D is_gur : filter_linear_mipmap, repeat_enable;
float is_kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 is_kaldirim(vec3 at, vec3 renk, sampler2D desen, vec2 uv, float olc, float ust, float uzak, inout float puruz) {
	vec2 p = uv / olc;
	vec4 b = texture(is_gur, p / 13.0);
	vec4 k = texture(is_gur, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 2.6 + 0.31);
	float sec = b.r + (k.r - 0.5) * 0.22;
	vec3 t2 = texture(desen, vec2(-uv.y, uv.x) * 1.38 + vec2(0.37, 0.61)).rgb;      // ikinci bölge daha ufak taşlı (her yer aynı boydaydı)
	float mip = log2(max(length(dFdx(uv)), length(dFdy(uv))) * float(textureSize(desen, 0).x) + 0.0001);
	vec3 t = mix(at, t2, smoothstep(0.485, 0.515, sec));
	float dikis = 1.0 - smoothstep(0.0, 0.05, abs(sec - 0.5));
	float l = dot(t, vec3(0.2126, 0.7152, 0.0722));
	float derz = 1.0 - smoothstep(0.28, 0.42, l);      // değerler sRGB (isik.gd ALBEDO'yu sonda doğrusala çevirir): derz ~0,24, taş ~0,55
	float yakin = 1.0 - smoothstep(9.0, 26.0, uzak);
	// kabartı: taşın bir kenarı ışık, öbür kenarı gölge alır (döşeme yere serilmiş resim gibi düzdü)
	float kab = 0.0;
	if (uzak < 18.0) {
		vec2 u2 = uv + vec2(0.0085, 0.006);
		vec3 y2 = sec < 0.5 ? textureLod(desen, u2, max(mip, 0.0)).rgb : textureLod(desen, vec2(-u2.y, u2.x) * 1.38 + vec2(0.37, 0.61), max(mip + 0.46, 0.0)).rgb;
		kab = clamp(l - dot(y2, vec3(0.2126, 0.7152, 0.0722)), -0.28, 0.20) * (1.0 - smoothstep(5.0, 18.0, uzak));
	}
	// taşın tonu: 4-6 m'lik geniş dalga, taş boyunda leke; bir bölüm sıcak, bir bölüm soğuk
	t *= (0.70 + 0.60 * b.g) * (0.86 + 0.30 * k.g);
	t *= mix(vec3(1.06, 1.0, 0.90), vec3(0.93, 1.0, 1.07), smoothstep(0.35, 0.65, k.r * 0.5 + b.r * 0.5));
	// toprak önce derze, sonra taşın üstüne yayılır: yer yer gömülmüş, çökmüş taş
	vec3 toprak = vec3(0.500, 0.432, 0.340) * (0.80 + 0.40 * k.g);
	float ort = smoothstep(0.46, 0.84, (1.0 - b.g) * 0.78 + (k.r - 0.5) * 0.28 + derz * 0.16 + dikis * 0.10 + 0.08);
	t = mix(t, toprak * mix(1.0, 0.86, derz), max(ort * 0.78, derz * 0.88));      // derz kuru toprak dolu (siyah çizgi çatlak çamur gibi okunuyordu)
	// derzde ot ve yosun, kümeler hâlinde
	float ot = derz * smoothstep(0.55, 0.68, b.r * 0.55 + k.g * 0.45) * (1.0 - ort * 0.5);
	t = mix(t, vec3(0.290, 0.330, 0.170) * (0.8 + 0.5 * k.b), ot * 0.75);
	t *= 1.0 + kab * 1.0 * (1.0 - 0.55 * ort);
	// nemli, koyu yama
	float nem = smoothstep(0.58, 0.76, b.g * 0.75 + (1.0 - k.r) * 0.25);
	t *= 1.0 - 0.15 * nem;
	puruz = mix(puruz, min(puruz, 0.55), nem * (1.0 - ort) * ust);
	// ince taş: hücre başına rastgele boy ve ton, toprakta sık
	float r0 = 0.07 + 0.11 * fract(k.a * 7.31);
	float cak = (1.0 - smoothstep(r0 - 0.04, r0, k.b)) * step(0.90 - 0.22 * ort, k.a) * yakin;
	t = mix(t, vec3(0.52, 0.475, 0.405) * (0.72 + 0.5 * fract(k.a * 13.7)), cak * 0.8);
	// saman çöpü: 0,45 m'lik hücrede en çok bir ince çizgi, öbek öbek
	if (uzak < 13.0) {
		vec2 g = p / 0.45, i = floor(g), f = fract(g) - 0.5;
		float h = is_kh(i), a = h * 37.7;
		f += (vec2(is_kh(i + 7.3), is_kh(i + 3.1)) - 0.5) * 0.4;
		vec2 d = abs(vec2(f.x * cos(a) - f.y * sin(a), f.x * sin(a) + f.y * cos(a)));
		float px = fwidth(g.x) + fwidth(g.y);
		float s = (1.0 - smoothstep(0.008, 0.008 + px * 0.7, d.y)) * step(d.x, 0.10 + 0.16 * fract(h * 9.7)) * step(0.70 - 0.5 * smoothstep(0.45, 0.7, 1.0 - b.r), fract(h * 53.3));
		t = mix(t, vec3(0.66, 0.55, 0.33), s * 0.75 * (1.0 - smoothstep(8.0, 13.0, uzak)));
	}
	// uzakta taş ve toprak lekesi birbirine karışır: tepeden (dron, sur üstü) yol alacalı kamuflaj kumaşı gibi okunuyordu
	t = mix(t, vec3(0.545, 0.490, 0.410) * (0.86 + 0.28 * b.g), 0.7 * smoothstep(22.0, 75.0, uzak));
	return renk * mix(at, t, ust);
}
"""

const CAGRI := """	ALBEDO = is_kaldirim(at.rgb, ALBEDO / max(at.rgb, vec3(0.001)), texture_albedo, is_p.xz, uv1_scale.x, smoothstep(0.75, 0.92, is_w.y), length(VERTEX), is_kpur);
"""


## Dış sıva (yalnız isteyen ev: sivali()): geniş, bulanık tek boya yerine ton dalgası, yağmur izi, kılcal çatlak ve altından tuğla
## örgüsü görünen dökülme. Ek yük: iki doku okuması.
const SIVA := """
uniform sampler2D is_gur : filter_linear_mipmap, repeat_enable;
float is_kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 is_siva(vec3 c, vec3 yer, vec3 w, float uzak) {
	vec2 p = vec2(w.x > w.z ? yer.z : yer.x, yer.y);
	float yan = 1.0 - smoothstep(0.35, 0.6, w.y);
	float yakin = 1.0 - smoothstep(16.0, 45.0, uzak);
	vec4 b = texture(is_gur, p / 8.3 + 0.17 * (w.x > w.z ? 1.0 : 0.0));
	vec4 k = texture(is_gur, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 2.1 + 0.43);
	vec3 t = c * (0.74 + 0.52 * b.g) * (0.90 + 0.20 * k.g);
	t *= mix(vec3(1.05, 1.0, 0.92), vec3(0.95, 1.0, 1.03), smoothstep(0.35, 0.65, k.r * 0.4 + b.g * 0.6));
	// yağmur ve is izi: dikeyde uzayan leke
	vec4 izk = texture(is_gur, vec2((p.x + (k.b - 0.5) * 0.10) / 2.6, p.y / 11.0) + 0.71, 3.0);      // +3 düzey: ince tane çatlağı kıvırcık kıl gibi kırıyordu
	float iz = izk.r;
	t *= 1.0 - 0.17 * smoothstep(0.56, 0.80, iz) * (0.6 + 0.4 * b.r);
	// kılcal çatlak: dikeyde uzayan dokunun orta çizgisi (yukarıdan aşağı kıvrılarak iner; ilk hâli harita eğrisi gibi halkaydı)
	float cat = (1.0 - smoothstep(0.003, 0.010 + fwidth(izk.g) * 1.1, abs(izk.g - 0.5))) * smoothstep(0.54, 0.64, b.b * 0.7 + k.r * 0.3) * yakin;
	t *= 1.0 - 0.34 * cat;
	// dökülme: tuğla sıraları ve harç; kenarında kalın sıvanın açık kesiti, üstünde gölge
	// (yüzeyin ~%3'ü: iri, az sayıda parça; ilk ayarda duvarın dörtte biri pas lekesi gibi dökülmüştü)
	float ds = b.r * 0.84 + k.g * 0.16 - 0.142;
	float dok = smoothstep(0.628, 0.640, ds);
	vec2 g = vec2(p.x / 0.27, p.y / 0.078);
	float sr = floor(g.y);
	g.x += 0.5 * mod(sr, 2.0);
	vec2 f = abs(fract(g) - 0.5);
	float px = fwidth(g.y);
	float harc = max(smoothstep(0.36 - px, 0.40 + px, f.y), smoothstep(0.455 - px * 0.3, 0.475 + px * 0.3, f.x));
	float h = is_kh(vec2(floor(g.x), sr));
	vec3 tug = mix(vec3(0.595, 0.375, 0.285) * (0.84 + 0.32 * h), vec3(0.655, 0.600, 0.515), harc) * (0.85 + 0.3 * k.b);
	t = mix(t, tug, dok);
	t *= 1.0 + 0.22 * smoothstep(0.606, 0.622, ds) * (1.0 - smoothstep(0.622, 0.632, ds)) * yakin;
	t *= 1.0 - 0.40 * smoothstep(0.626, 0.634, ds) * (1.0 - smoothstep(0.640, 0.668, ds));
	return mix(c, t, yan);
}
"""

const SIVA_CAGRI := "	ALBEDO = is_siva(ALBEDO, is_p / uv1_scale * vec3(1.0, -1.0, 1.0), is_w, length(VERTEX));\n"


static func var_mi(m: BaseMaterial3D) -> bool:
	return acik and m.has_meta("kaldirim") and m.albedo_texture != null and m.uv1_triplanar and m.uv1_world_triplanar


## Düz yüzde (kaldırımın üstü, evin duvarı) üç eksenin ikisinin ağırlığı sıfır: yalnız ağır basan eksen okunur. Görüntü aynı; kaldırımın
## taş ve kir dokusunda altı okuma ikiye iner, eklenen üç okumanın bedelini öder.
const TRI := """vec4 is_tri(sampler2D d, vec3 w, vec3 p) {
	if (w.y > 0.999) return texture(d, p.xz);
	if (w.z > 0.999) return texture(d, p.xy);
	if (w.x > 0.999) return texture(d, p.zy * vec2(-1.0, 1.0));
	return texture(d, p.xy) * w.z + texture(d, p.xz) * w.y + texture(d, p.zy * vec2(-1.0, 1.0)) * w.x;
}
"""


static func siva_mi(m: BaseMaterial3D) -> bool:
	return acik and m.has_meta("siva") and m.albedo_texture != null and m.uv1_triplanar and m.uv1_world_triplanar


static var _sivali := {}

## Ev dışının sıva malzemesi: paylaşılan desen malzemesinin işaretli kopyası (aynı malzeme → aynı kopya)
static func sivali(m: Material) -> Material:
	if not m is StandardMaterial3D:
		return m
	var id := m.get_instance_id()
	if not _sivali.has(id):
		var y := m.duplicate() as StandardMaterial3D
		y.set_meta("siva", 1)
		_sivali[id] = y
	return _sivali[id]
