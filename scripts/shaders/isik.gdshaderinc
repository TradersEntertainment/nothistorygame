// G36 ORTAK IŞIK: Compatibility çizicisinde ışığı DOĞRUSAL toplayan ortak işlevler (is_l / T / Ti adları bütün ekiplerde aynı).
// Kök: gölge düşüren ışık ayrı geçişte, ekran eğrisinden (ton + sRGB) SONRA eklenir → ekranda T(ortam) + T(güneş); doğrusu
// T(ortam + güneş). light() ek geçişte ekrana T(ortam + güneş) − T(ortam) çıkacak değeri yazar.
// GEÇİŞ AYRIMI (ölçüldü, docs/_kanit_isik36/olc_gecis.gd): fragment() RADIANCE'a küçük pozitif bir değer yazar; motor onu
// yalnız TABAN geçişinde SPECULAR_LIGHT'a koyar. light() içinde SPECULAR_LIGHT.x > 0 → taban (gölgesiz ışıklar, doğrusal
// toplanır, düzeltme YOK); 0 → ek geçiş (gölgeli ışık, düzeltme VAR).
// Küresel değerleri scripts/level/isik.gd tek yerden yazar (Environment ve güneş değişince).
#define IS_PI 3.14159265

global uniform vec4 is_t0;    // ton eğrisi F(x) = ((x(ax+b)+c) / (x(dx+e)+f) − c/f)·k ; a b c, w: poz
global uniform vec4 is_t1;    // d e f, w: k
global uniform vec4 is_ust;   // gök yarım küresinin ışığı (doğrusal); w: güneş çarpanı
global uniform vec4 is_alt;   // yerin sektirdiği ışık (doğrusal); w: gök yansımasının gücü
global uniform vec4 is_sis;   // sis rengi (doğrusal); w: yoğunluk

vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }    // motorun sRGB → doğrusalı (birebir)

vec3 T(vec3 x) {
	x *= is_t0.w;
	vec3 f = ((x * (x * is_t0.x + is_t0.y) + is_t0.z) / (x * (x * is_t1.x + is_t1.y) + is_t1.z) - is_t0.z / is_t1.z) * is_t1.w;
	return max(1.055 * pow(max(f, vec3(0.0)), vec3(0.41666667)) - 0.055, vec3(0.0));
}

vec3 Ti(vec3 y) {
	vec3 f = pow((clamp(y, vec3(0.0), vec3(0.998)) + 0.055) / 1.055, vec3(2.4)) / is_t1.w + is_t0.z / is_t1.z;
	vec3 a = is_t0.x - f * is_t1.x, b = is_t0.y - f * is_t1.y, c = is_t0.z - f * is_t1.z;
	return max((sqrt(max(b * b - 4.0 * a * c, vec3(0.0))) - b) / (2.0 * a), vec3(0.0)) / is_t0.w;
}

// Ek geçişte yazılacak ışık: l tabanın doğrusal rengi (ortam + ışıma), g bu ışığın doğrusal katkısı, sis payı s
vec3 is_ekle(vec3 l, vec3 g, float s) {
	vec3 t = l * (1.0 - s) + is_sis.rgb * s;
	return Ti(min(T(t + g * (1.0 - s)), vec3(1.0)) - T(t)) / max(1.0 - s, 0.02);
}

// Yarım küre ortam: üstten gök/tavan, alttan yerin sektirdiği renk (ny: normalin dünya y'si)
vec3 is_ortam(float ny) { return mix(is_alt.rgb, is_ust.rgb, 0.5 + 0.5 * ny); }

// Gök yansıması (metal, ıslak yüzey): iki renk ve ufukta pürüzle genişleyen geçiş
vec3 is_yansi(float ry, float puruz) {
	float w = 0.08 + 0.9 * puruz;
	return mix(is_alt.rgb, is_ust.rgb * 1.25, smoothstep(-w, w, ry)) * is_alt.w;
}

float is_sispay(float uz) { return 1.0 - exp(-uz * is_sis.w); }

// Parıltı (GGX, motorunkiyle aynı biçim); döndürdüğü 1/π dahil değil: LIGHT_COLOR / π ile çarpılır
float is_ggx(vec3 n, vec3 v, vec3 l, float r) {
	vec3 h = normalize(v + l);
	float a = max(r * r, 0.02), nl = max(dot(n, l), 0.0), nv = max(dot(n, v), 1e-3), nh = clamp(dot(n, h), 0.0, 1.0);
	float k = a / (1.0 - nh * nh + nh * nh * a * a);
	return k * k * 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-3) * nl;
}
