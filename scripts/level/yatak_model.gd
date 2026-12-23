extends RefCounted
## DENEME: Blender'da kodla modellenmiş yatak odası (devir/blender/yatak). Bedroom'un çarpışmaları ve oyun düğümleri aynı
## kalır; ilkel görüntüler gizlenir, pencereden Bölüm 1'in kendi sokağı görünür: Tolga'nın evi tamirhanenin tam karşısında.
const MM := preload("res://scripts/level/mekan_model.gd")
const SM := preload("res://scripts/level/sokak_model.gd")
const ODA_KATMAN := 1 << 18      # odanın pişmiş ışığı: ay lambası yalnız oyuncunun eline vurur
const SOKAK_Y := -4.72           # ikinci kat
const TELEFON_ISIK := Vector3(-0.44, 0.690, -1.41)      # telefon ekranının 18 cm üstü (daha alçakta tahtada ekrandan parlak bir leke bırakıyordu)
const LAMBA := Vector3(-1.10, 1.05, -4.60)      # odaya vuran sokak lambası (isik.py ile aynı)

const CAM := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 damla(vec2 uv, float t, float ol) {          // akan damla + izi (n.xy, m)
	vec2 g = vec2(6.0, 1.2) * ol;
	vec2 q = uv * g;
	float s = floor(q.x);
	q.y += t * (0.10 + 0.25 * h21(vec2(s, 3.0))) + h21(vec2(s, 1.0)) * 7.0;
	vec2 i = vec2(s, floor(q.y));
	vec2 f = vec2(fract(q.x), fract(q.y)) - 0.5;
	float h = h21(i);
	float x = (h - 0.5) * 0.55 + sin(uv.y * 34.0 + h * 9.0) * 0.06;
	float y = (h21(i + 5.0) - 0.5) * 0.5;
	vec2 d = (f - vec2(x, y)) / g * ol * 6.0;
	float m = smoothstep(0.085, 0.045, length(d * vec2(1.0, 0.75))) * step(0.35, h);
	float iz = smoothstep(0.045, 0.0, abs(f.x - x)) * smoothstep(y - 0.02, y + 0.03, f.y) * smoothstep(0.5, y, f.y) * 0.5 * step(0.35, h);
	return vec3(d * m * 9.0, max(m, iz));
}
vec3 nokta(vec2 uv, float ol) {
	vec2 q = uv * ol;
	vec2 i = floor(q);
	vec2 f = fract(q) - 0.5;
	float h = h21(i);
	vec2 d = f - (vec2(h, h21(i + 2.3)) - 0.5) * 0.6;
	float m = smoothstep(0.20 * h + 0.03, 0.0, length(d)) * step(0.45, h21(i + 7.7));
	return vec3(d * m * 5.0, m);
}
void fragment() {
	vec2 uv = UV * vec2(0.36, 0.83) * 3.0;
	uv.y = 2.5 - uv.y;
	// Damla ekranda iki pikselden küçükken tek tek parlak noktaya dönüyordu: uzaklaştıkça söner
	float px = max(length(dFdx(uv)), length(dFdy(uv)));
	vec3 a = (damla(uv, TIME, 1.0) + damla(uv + 3.7, TIME * 1.3, 1.7)) * smoothstep(0.012, 0.005, px) + nokta(uv, 8.0) * 0.8 * smoothstep(0.010, 0.004, px) + nokta(uv + 1.3, 15.0) * 0.6 * smoothstep(0.006, 0.0025, px);
	// Ekran dokusu okunmaz (Compatibility'de ikinci kez tonlanıyor, gök camın arkasında lacivert, açık kanatta siyah kalıyordu): ince saydam cam
	float bugu = smoothstep(0.55, 1.0, UV.y) * 0.5 + 0.12;
	vec2 ke = min(UV, 1.0 - UV) * vec2(0.36, 0.83);
	float m = clamp(a.z, 0.0, 1.0) * smoothstep(0.004, 0.016, min(ke.x, ke.y));      // fitile değen damla siyah benek gibi duruyordu
	vec3 dr = mix(vec3(0.010, 0.014, 0.026), vec3(0.17, 0.14, 0.11), smoothstep(-0.22, 0.32, -a.y));      // damla mercek gibi ters çevirir: üstü karanlık, altı sokak
	vec3 c = mix(vec3(0.034, 0.042, 0.060), dr, m);
	// Açık kanadın camı (yüzü yana bakar) sokağı eğik yansıtır: sabit camdan bir bakışta ayrılsın
	float yan = smoothstep(0.6, 0.9, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).x));
	float ser = smoothstep(0.30, 0.42, fract(UV.x * 0.55 + UV.y * 0.75)) * smoothstep(0.86, 0.70, fract(UV.x * 0.55 + UV.y * 0.75));
	c = mix(c, vec3(0.075, 0.088, 0.120), yan * (1.0 - m));
	ALPHA = mix(0.05 + 0.16 * bugu + yan * (0.12 + 0.20 * ser), 0.62, m);
	ALBEDO = c;
}
"""

## Sokağın arkasındaki gök: kentin altından aydınlattığı yağmur bulutu (altta kirli sıcak, üstte koyu gece mavisi)
const GOK := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float parlak = 1.7;
varying vec3 dy;
void vertex() { dy = VERTEX; }
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float g(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
const vec2 KAY = vec2(2.2, 9.4);      // pencereden görünen parçada bulut açıklığı ve ayın yamacı birlikte dursun
float bul(vec2 p) { return g(p) * 0.50 + g(p * 2.2 + 3.7) * 0.26 + g(p * 4.6 + 9.1) * 0.14 + g(p * 9.7 + 1.3) * 0.07 + g(p * 19.0 + 6.1) * 0.03; }
void fragment() {
	vec3 d = normalize(dy);
	vec2 p = d.xz / (max(d.y, 0.0) + 0.42) * 2.9 + vec2(TIME * 0.006, 0.0) + KAY;
	vec3 m = normalize(vec3(0.42, 1.0, -1.45));
	vec2 pm = m.xz / (m.y + 0.42) * 2.9 + KAY;
	p += 0.35 * vec2(g(p * 1.7 + 5.0), g(p * 1.7 + 11.0));
	float b = bul(p);
	float bulut = smoothstep(0.375, 0.465, b);
	float ay = max(dot(d, m), 0.0);
	vec3 c = mix(vec3(0.400, 0.215, 0.110), vec3(0.082, 0.120, 0.205), smoothstep(-0.02, 0.52, d.y));      // ufukta kentin sodyum parlaması
	// aya bakan yamaç ışır, arkası gölgede kalır: boyanmış, hacimli bulut (yalnız kenarı parlatmak kontur çizgisi gibi duruyordu)
	float yamac = clamp(0.42 + (b - bul(p + normalize(pm - p + 0.001) * 0.16)) * 4.2, 0.0, 1.0);
	vec3 bl = mix(vec3(0.105, 0.135, 0.210), vec3(0.430, 0.495, 0.640), yamac * yamac * (0.55 + 0.45 * ay));
	c = mix(c, bl + vec3(0.200, 0.095, 0.032) * (1.0 - smoothstep(0.0, 0.55, d.y)), bulut * 0.92);
	vec2 q = d.xz / (d.y + 1.2) * 150.0;
	vec2 iq = floor(q);
	float yl = step(0.968, h(iq)) * smoothstep(0.07 + 0.10 * h(iq + 5.3), 0.02, length(fract(q) - 0.5 - (vec2(h(iq + 3.1), h(iq + 7.7)) - 0.5) * 0.5));
	c += vec3(0.55, 0.65, 0.85) * yl * h(iq + 1.9) * (1.0 - bulut) * (1.0 - bulut) * (1.0 - bulut) * smoothstep(0.10, 0.40, d.y);
	c += vec3(0.10, 0.12, 0.17) * pow(ay, 60.0) + vec3(0.9, 0.95, 1.05) * smoothstep(0.99985, 0.99990, ay) * (1.0 - 0.6 * bulut);
	ALBEDO = c * parlak;
}
"""


## Komodindeki su bardağı: kenarında koyulaşan ince cam, içinde su; odanın panoramasını yansıtır, telefon yanınca parlar.
## Ekran dokusu okunmaz (tonlanmış görüntü ikinci kez tonlanıp grileşiyordu): ön çarpımlı saydamlık. UV.x < 0,5 cam, > 0,5 su
const BARDAK := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never;
uniform sampler2D yansi : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float yansi_guc = 1.0;
uniform vec3 telefon = vec3(0.0);
uniform vec3 telefon_yer;
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 pano(vec3 r, float lod) { return textureLod(yansi, vec2(atan(r.x, -r.z) * 0.15915494 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.31830989), lod).rgb * yansi_guc; }
void fragment() {
	float su = step(0.5, UV.x);
	vec3 n0 = FRONT_FACING ? NORMAL : -NORMAL;
	float nv = clamp(dot(n0, VIEW), 0.12, 1.0);      // kenar dokusunda bakış açısı üçgenin dışına taşıyor: ışıltı nokta nokta kırılıyordu
	float f = 0.04 + 0.40 * pow(1.0 - nv, 5.0);      // kenar, aydınlık duvarın önünde koyu kalsın: bardağın biçimi oradan okunur
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n0), 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(n0, 0.0)).xyz);
	vec3 s = min(pano(r, 1.2), vec3(0.9)) * f;
	vec3 l = normalize(telefon_yer - dn);
	s += telefon * (pow(max(dot(n, normalize(l + v)), 0.0), 90.0) * 5.0 + 0.30 * pow(1.0 - nv, 2.6));
	// suyun içinden geçen ışık ters döner: karşı yanın görüntüsü, kenarda koyu halka
	vec3 k = refract(-v, n, 0.75);
	vec3 ic = min(pano(normalize(vec3(-k.x, k.y, -k.z)), 4.0), vec3(0.6)) * 0.045 + telefon * 0.10 * max(dot(-n, l), 0.0);
	float koyu = mix(0.03 + 0.42 * pow(1.0 - nv, 3.0), 0.05 + 0.26 * pow(1.0 - nv, 1.8), su);
	ALBEDO = s + ic * su * (FRONT_FACING ? 1.0 : 0.0);
	ALPHA = FRONT_FACING ? koyu : koyu * 0.45;
}
"""


## Pencereden giren iki ışın (ay ve sokak lambası): havadaki ince toz ışığı görünür kılar. Her cam gözünün ışını dışbükey bir cisimdir; bakış
## ışınının içinde kaldığı uzunluk düzlem kesişimiyle bulunur (örnekleme yok, kum yok). Önündeki eşya derinlik dokusundan keser.
const HUZME := """shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 oda;                    // odanın dünya yeri
uniform vec3 kutu_a;
uniform vec3 kutu_b;
uniform vec3 ay_yon;                 // ışığın gittiği yön
uniform vec3 lamba_yer;              // oda yereli
uniform vec3 ay_renk = vec3(0.50, 0.68, 1.10);
uniform vec3 lamba_renk = vec3(1.0, 0.42, 0.08);
uniform float ay_guc = 0.30;
uniform float lamba_guc = 0.05;
uniform float zw = -1.90;            // cam düzlemi
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float gur(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void kes(float a, float b, inout vec2 t) {      // a + b*t >= 0
	if (abs(b) < 1e-6) { if (a < 0.0) { t.y = t.x - 1.0; } return; }
	float q = -a / b;
	if (b > 0.0) { t.x = max(t.x, q); } else { t.y = min(t.y, q); }
}
// q.xy = p.xy - s*(p.z - zw)
vec2 ay_dilim(vec3 o, vec3 v, float tm, vec4 r) {
	vec2 s = ay_yon.xy / ay_yon.z;
	vec2 a = o.xy - s * (o.z - zw);
	vec2 b = v.xy - s * v.z;
	vec2 t = vec2(0.0, tm);
	kes(a.x - r.x, b.x, t); kes(r.z - a.x, -b.x, t); kes(a.y - r.y, b.y, t); kes(r.w - a.y, -b.y, t); kes(o.z - zw, v.z, t);
	return t;
}
vec2 lamba_dilim(vec3 o, vec3 v, float tm, vec4 r) {
	vec3 p = o - lamba_yer;
	vec4 e = (r - lamba_yer.xyxy) / (zw - lamba_yer.z);
	vec2 t = vec2(0.0, tm);
	kes(p.x - e.x * p.z, v.x - e.x * v.z, t); kes(e.z * p.z - p.x, e.z * v.z - v.x, t);
	kes(p.y - e.y * p.z, v.y - e.y * v.z, t); kes(e.w * p.z - p.y, e.w * v.z - v.y, t); kes(o.z - zw, v.z, t);
	return t;
}
// Işının arkasında dolap varsa sönsün: ince sis koyu ahşabı sütlü cam gibi gösteriyordu; duvarın ve kilimin önünde ışın kalır
float dolap(vec3 o, vec3 v, float tm) {
	vec3 a = o + v * tm;
	return 1.0 - 0.85 * smoothstep(0.80, 1.00, a.x) * (1.0 - smoothstep(-1.10, -0.70, a.z));
}
void fragment() {
	vec3 g = INV_VIEW_MATRIX[3].xyz;
	vec3 v = normalize(dn - g);
	vec4 d = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).x) * 2.0 - 1.0, 1.0);
	float tm = length(d.xyz / d.w);
	vec3 u = max((kutu_a - g) / v, (kutu_b - g) / v);
	tm = min(tm, min(min(u.x, u.y), u.z));
	vec3 o = g - oda;
	float ay = 0.0;
	float lm = 0.0;
	// iki cam gözü (soldaki sabit, sağdaki açık kanadın boşluğu); beş iç içe dikdörtgen kenarı yumuşatır
	for (int i = 0; i < 2; i++) {
		vec4 r = i == 0 ? vec4(-0.135, 1.075, 0.265, 1.925) : vec4(0.335, 1.075, 0.735, 1.925);
		for (int k = 0; k < 5; k++) {
			vec4 q = r + vec4(1.0, 1.0, -1.0, -1.0) * (float(k) * 0.040 - 0.060);
			vec2 t = ay_dilim(o, v, tm, vec4(q.x, max(q.y, 1.19 + float(k) * 0.03), q.zw));      // altını denizlik keser
			float m = 0.5 * (t.x + t.y);
			vec3 p = o + v * m;
			ay += max(t.y - t.x, 0.0) * exp(-0.55 * length(p - vec3(0.3, 1.5, zw))) * smoothstep(0.02, 0.75, p.z - zw) * dolap(o, v, tm) * (0.72 + 0.56 * gur(p * 2.6 + vec3(TIME * 0.05, -TIME * 0.03, TIME * 0.02)));
			t = lamba_dilim(o, v, tm, q);
			m = 0.5 * (t.x + t.y);
			p = o + v * m;
			float u2 = length(p - lamba_yer) / length(vec3(0.3, 1.5, zw) - lamba_yer);
			lm += max(t.y - t.x, 0.0) / (u2 * u2) * (0.72 + 0.56 * gur(p * 2.6 + vec3(-TIME * 0.04, TIME * 0.03, 7.0)));
		}
	}
	// toz ışığı ileri saçar: ışığa doğru bakınca ışın belirginleşir
	float ca = dot(v, -normalize(ay_yon));
	vec3 c = ay_renk * (1.0 - exp(-ay / 5.0 * ay_guc * (0.22 + 1.25 * smoothstep(-0.1, 0.9, ca))));
	c += lamba_renk * (1.0 - exp(-lm / 5.0 * lamba_guc));
	ALBEDO = max(c + (h3(vec3(FRAGCOORD.xy, 1.0)) - 0.5) / 512.0, vec3(0.0));      // koyu geçişte bant kalmasın
}
"""


## Odanın renk tablosu (sRGB, 32³): en koyu uç siyaha ezilmez, ay mavisine yaslanır; parlak ve sıcak yer (sodyum lekesi) somona kaymaz,
## dar turuncuda kalır. Orta tonlar ve soğuk renkler olduğu gibi geçer.
static func _ton() -> ImageTexture3D:
	var n := 32
	var MOR := float(OS.get_environment("YMOR")) if OS.has_environment("YMOR") else 0.45
	var SOGUK := float(OS.get_environment("YSOGUK")) if OS.has_environment("YSOGUK") else 0.16
	var TUR := float(OS.get_environment("YTUR")) if OS.has_environment("YTUR") else 0.07
	var k: Array[Image] = []
	for bi in n:
		var im := Image.create(n, n, false, Image.FORMAT_RGB8)
		for gi in n:
			for ri in n:
				var c := Vector3(ri, gi, bi) / float(n - 1)
				# gece görüşü: gölgede renk söner, lacivert kalır (sodyumun ahşaptan sekmesi karanlığı kahverengiye boyuyordu); ışık alan yer renkli
				var mor := MOR * (1.0 - smoothstep(0.08, 0.40, maxf(c.x, maxf(c.y, c.z)))) * (1.0 - 0.45 * smoothstep(0.02, 0.12, c.x - c.z))
				c = c.lerp(Vector3(0.80, 0.99, 1.42) * c.dot(Vector3(0.2126, 0.7152, 0.0722)), mor)
				# ay ışığı boyayı ve kumaşı tek renge (kraliyet mavisi) boyuyordu: soğuk tonların doygunluğu kısılır
				var ys := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3.ONE * ys + (c - Vector3.ONE * ys) * (1.0 - SOGUK * smoothstep(0.0, 0.16, c.z - c.x))
				var u := maxf(c.x, maxf(c.y, c.z))
				# yalnız turuncu (yeşil/kırmızı oranı yüksek): kilimin kırmızısı ay ışığında gündüz gibi doyuyordu
				var w := smoothstep(0.40, 0.70, u) * smoothstep(0.10, 0.34, c.x - c.z) * smoothstep(-0.02, 0.10, c.x - c.y) * smoothstep(0.38, 0.56, c.y / maxf(c.x, 0.001)) * (1.0 - smoothstep(0.70, 0.80, c.y / maxf(c.x, 0.001)))
				var y := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3.ONE * y + (c - Vector3.ONE * y) * (1.0 + 0.10 * w)
				c.z *= 1.0 - 0.20 * w
				# AgX parlak turuncuyu hardal sarısına çeviriyordu (akşam güneşi gibi okunuyordu): sodyum yanık turuncuda kalır
				c.y *= 1.0 - TUR * w
				# ay ışığında göz kırmızıyı göremez (Purkinje): turuncu olmayan, orta parlaklıktaki kırmızı sönüp morumsu griye kayar
				var kz := smoothstep(0.06, 0.26, c.x - maxf(c.y, c.z)) * (1.0 - w) * (1.0 - smoothstep(0.55, 0.80, u)) * (1.0 - smoothstep(0.42, 0.62, c.y / maxf(c.x, 0.001)))
				c = c.lerp(Vector3(1.12, 0.94, 1.12) * c.dot(Vector3(0.30, 0.60, 0.10)), 0.36 * kz)
				# ayın vurduğu beyaz kâğıt beyazı değil, buz mavisi (AgX parlakta rengi yiyordu)
				# ayın vurduğu parke güneş vurmuş gibi saman sarısına kaçıyordu: açık, solgun sarı soğur
				var ml := smoothstep(0.72, 0.84, c.y / maxf(c.x, 0.001)) * smoothstep(0.0, 0.06, c.x - c.z) * smoothstep(0.18, 0.40, u) * (1.0 - smoothstep(0.60, 0.76, u))      # karşıdaki yanan pencere sıcak kalır
				c = c.lerp(Vector3(0.88, 1.0, 1.18) * c.dot(Vector3(0.2126, 0.7152, 0.0722)), 0.80 * ml)
				var sg := smoothstep(0.24, 0.62, u) * smoothstep(-0.08, 0.03, c.z - c.x) * (1.0 - w)
				c *= Vector3.ONE.lerp(Vector3(0.84, 0.95, 1.05), sg)
				var a := Vector3(0.031, 0.043, 0.068) * (1.0 - smoothstep(0.0, 0.27, u))
				c = c.clamp(Vector3.ZERO, Vector3.ONE)
				c = c * (Vector3.ONE - a) + a
				im.set_pixel(ri, gi, Color(c.x, c.y, c.z))
		k.append(im)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, k)
	return t


## Odanın kendi ton ayarı: oyunun genel renk düzeltmesi gece ışığını siyaha eziyor, çerçeveyi patlatıyordu
static func _ortam(b: Bedroom) -> void:
	var l := b.get_parent().find_children("*", "WorldEnvironment", true, false)
	if l.is_empty():
		return
	var we := l[0] as WorldEnvironment
	var eski := we.environment
	var e := eski.duplicate() as Environment
	e.set_meta("kendi_tonu", true)      # Look dokunmaz
	# AgX doygunluğu yiyor (sodyum somon rengine, gece mavisi griye kayıyordu): odanın kendi ayarı biraz geri verir
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = float(OS.get_environment("YKON")) if OS.has_environment("YKON") else 1.0
	e.adjustment_saturation = float(OS.get_environment("YDOY")) if OS.has_environment("YDOY") else 1.05
	e.adjustment_color_correction = _ton()
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = float(OS.get_environment("YPOZ")) if OS.has_environment("YPOZ") else 1.0
	e.tonemap_white = 8.0
	e.ambient_light_color = Color("3a4a6a")
	e.ambient_light_energy = 0.25
	e.fog_enabled = false
	e.background_mode = Environment.BG_COLOR      # pencerede kentin aydınlattığı bulutlu gece göğü (siyah boşluk değil)
	e.background_color = Color(0.03, 0.045, 0.09)
	e.glow_intensity = 0.35
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.0
	we.environment = e
	b.tree_exiting.connect(func():
		if is_instance_valid(we):
			we.environment = eski
			Look.refresh(we))


static func terlik() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = MM.ag("yatak", "terlik")
	var m := MM.malzeme("yatak", "terlik")
	preload("res://scripts/npc/kisi_isik.gd").uygula(m, 0.9)
	mi.material_override = m
	n.add_child(mi)
	return n


static func giydir(b: Bedroom) -> void:
	for n in b.find_children("*", "", true, false):
		if n is MeshInstance3D or n is Label3D or n is CPUParticles3D:
			(n as Node3D).visible = false
	_ortam(b)
	var isik := float(OS.get_environment("YISIK")) if OS.has_environment("YISIK") else 12.0
	var dolgu := float(OS.get_environment("YDOLGU")) if OS.has_environment("YDOLGU") else 0.55
	var o := b.global_position
	var sec := {"isik_guc": isik, "dolgu": Vector3(0.052, 0.070, 0.122) * dolgu, "yansi": load(MM.KOK + "yatak/yansima.exr") if ResourceLoader.exists(MM.KOK + "yatak/yansima.exr") else null, "yansi_guc": isik,
		"kutu_a": o + Vector3(-Bedroom.W / 2, 0, -Bedroom.D / 2), "kutu_b": o + Vector3(Bedroom.W / 2, Bedroom.H, Bedroom.D / 2), "kutu_o": o + Vector3(0.2, 1.3, 0.1),
		# Odanın tek gölgeli lambası telefon: saat, kitap ve bardak duvara, yatağa gölge düşürür (mekan_model.gd gölgeli lambayı doğru toplasın diye yeri verilir)
		"lamba": o + TELEFON_ISIK}
	for ad: String in ["zemin", "oda", "mob", "ortu", "esya"]:
		var mi := MeshInstance3D.new()
		mi.name = "Y_" + ad
		mi.mesh = MM.ag("yatak", ad)
		# Mat boya ve kumaş panoramayı ancak belli belirsiz taşır: duvarda kaynağı görünmeyen parıltı, ceketin eteğinde beyaz pus kalıyordu
		var sk := sec.duplicate()
		sk["yansi_guc"] = isik * float({"oda": 0.30, "ortu": 0.35, "mob": 0.38, "zemin": 0.03}.get(ad, 0.9))
		# Koyu parke ve ahşap gölgede zifiri kalıyor, açık duvar aynı dolguyla düzleşiyordu: dolgu yüzeye göre
		sk["dolgu"] = (sec.dolgu as Vector3) * float({"oda": 0.8, "zemin": 2.6, "mob": 2.3}.get(ad, 1.25))
		mi.material_override = MM.ic_malzeme("yatak", ad, sk)
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ad == "esya" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	var ism := MM.ag("yatak", "isikli")
	if ism:
		var mi := MeshInstance3D.new()
		mi.name = "Y_isikli"
		mi.mesh = ism
		for i in ism.get_surface_count():      # saat rakamı doygun kırmızı kalsın: AgX parlak kırmızıyı pembeye çeviriyordu
			var km := StandardMaterial3D.new()
			km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			km.albedo_color = Color(0.93, 0.05, 0.03) if ism.surface_get_material(i).resource_name.begins_with("KIRMIZI") else Color(0.55, 0.68, 0.95)
			mi.set_surface_override_material(i, km)
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	for l in b.find_children("*", "OmniLight3D", true, false):
		if l != b.phone_light:
			(l as OmniLight3D).light_cull_mask = 0xFFFFFFFF ^ ODA_KATMAN
	# Telefon ışığı: ekranın soğuk beyazı. Gücü bedroom.gd her karede yazar (0,12 / 0,15 / 0,45); burada rengin çarpanı ve sönümü
	# ayarlanır: çalarken komodinin üstü, arkadaki duvar, saat, bardak, başlık ve yastığın yanı ışır, 1,35 m'de biter.
	b.phone_light.light_color = Color(0.34, 0.54, 0.76)
	b.phone_light.omni_range = 1.45
	b.phone_light.omni_attenuation = 2.1
	b.phone_light.light_specular = 0.22      # tahtadaki parıltı ekrandan parlak görünüyordu
	b.phone_light.position = TELEFON_ISIK
	b.phone_light.shadow_enabled = true
	# Komodinin tablası ve yatak yalnız gölge verir: başlığın çubukları duvarda tel gibi ışık çizgileri bırakıyordu
	for g: Array in [[Vector3(0.44, 0.02, 0.39), Vector3(-0.45, 0.480, -1.50)], [Vector3(1.04, 0.30, 1.98), Vector3(-1.32, 0.30, -0.72)]]:
		var gv := MeshInstance3D.new()
		gv.name = "Y_golge"
		var gb := BoxMesh.new()
		gb.size = g[0]
		gv.mesh = gb
		gv.position = g[1]
		gv.layers = ODA_KATMAN
		gv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		b.add_child(gv)
	b.phone_light.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	b.phone_light.shadow_bias = 0.02
	b.phone_light.shadow_normal_bias = 0.6
	b.phone_light.shadow_blur = 3.0
	b.phone_light.shadow_opacity = 0.62      # ekran küçük bir yüzey: gölgesi yarı saydam, zifiri değil
	# Telefon: gövde model, ekran gelen arama. PHONE komodinin 5 cm üstünde kalıyordu; görüntü tahtaya oturur (sabit ve oyun aynı)
	var t := MeshInstance3D.new()
	t.mesh = MM.ag("yatak", "telefon")
	t.material_override = MM.malzeme("yatak", "telefon")
	# Üst ucu yanındaki kitabın sırtına yaslanır, ekran yastıktaki göze döner (dümdüz yatınca arayanın adı okunmuyordu); telefonun yeri aynı
	var yon := Basis(Vector3.UP, deg_to_rad(-85.5))
	var yat := yon * Basis(Vector3.RIGHT, deg_to_rad(12.4))
	t.transform = Transform3D(yat, Vector3(0, 0.5002 - Bedroom.PHONE.y, 0) + yon * Vector3(0, 0, 0.076) + yat * Vector3(0, 0.0046, -0.076))
	b.phone.add_child(t)
	var ek := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.0690, 0.1440)
	ek.mesh = q
	ek.transform = t.transform * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0052, 0))
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_texture = load(MM.KOK + "yatak/arama.png")
	em.albedo_color = Color(2.05, 2.30, 2.55)
	em.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ek.material_override = em
	b.phone.add_child(ek)
	# Su bardağı
	var bm := MM.ag("yatak", "bardak")
	if bm:
		var mi := MeshInstance3D.new()
		mi.name = "Y_bardak"
		mi.mesh = bm
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = BARDAK
		m.set_shader_parameter("yansi", sec.yansi)
		m.set_shader_parameter("yansi_guc", isik)
		m.set_shader_parameter("telefon", Vector3(0.16, 0.24, 0.30))
		m.set_shader_parameter("telefon_yer", o + b.phone_light.position)
		mi.material_override = m
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	# Belgenin yazısı (çevrilen metin): düz mürekkep; kontursuz, kesiksiz kenar, kâğıdın üstünde
	var y := Props.label(b, b.tr("UI_BED_CERT"), Vector3(Bedroom.W / 2 - 0.0075, 1.555, 0.35), 38, Color(0.015, 0.017, 0.03, 0.88), Vector3(0, -90, 0), 0.36)
	y.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	y.outline_size = 0
	y.visible = false
	# Başlık, ad ve ay ayrı boyda dizilir: tek boy kalın yazı geçici metin gibi duruyordu
	var yt := StandardMaterial3D.new()
	yt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	yt.albedo_color = Color(0.018, 0.021, 0.036)
	var sat := y.text.split("\n")
	for i in sat.size():
		var yr := y.transform * Transform3D(Basis(), Vector3(0, [0.030, -0.012, -0.044][mini(i, 2)], 0))
		if i > 0:      # ince yazı tipinin harf çizgileri kesişiyor, ağa dönüşmüyor (ç, e, m düşüyordu): alt satırlar dokudan
			var yl := y.duplicate() as Label3D
			yl.name = "Y_belge_yazi%d" % i
			yl.text = sat[i].trim_prefix("(").trim_suffix(")")
			yl.font = load("res://assets/fonts/ui_bold.ttf")
			yl.font_size = 96
			yl.pixel_size = 0.00034 if i == 1 else 0.00025
			yl.pixel_size *= minf(1.0, 0.33 / maxf(yl.font.get_string_size(yl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * yl.pixel_size, 0.001))
			yl.modulate = Color(0.10, 0.11, 0.16)
			yl.transform = yr
			yl.layers = ODA_KATMAN
			yl.visible = true
			b.add_child(yl)
			continue
		# Başlık dokudan değil ağdan çizilir: uzaktan ince çizgileri kırılmıyor (kenarı ekran yumuşatması alır)
		var ym := TextMesh.new()
		ym.text = sat[i]
		ym.font = y.font
		ym.font_size = 64
		ym.depth = 0.0
		ym.curve_step = 1.0
		ym.pixel_size = 0.00050
		ym.pixel_size *= minf(1.0, 0.35 / maxf(ym.font.get_string_size(ym.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * ym.pixel_size, 0.001))
		var yz := MeshInstance3D.new()
		yz.name = "Y_belge_yazi"
		yz.mesh = ym
		yz.transform = yr
		yz.material_override = yt
		yz.layers = ODA_KATMAN
		yz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(yz)
	# Işınlar
	var hz := MeshInstance3D.new()
	hz.name = "Y_huzme"
	var hb := BoxMesh.new()
	hb.size = Vector3(Bedroom.W, Bedroom.H, Bedroom.D + 0.2)
	hz.mesh = hb
	hz.position = Vector3(0.0, Bedroom.H / 2.0, -0.1)
	var hm := ShaderMaterial.new()
	hm.shader = Shader.new()
	hm.shader.code = HUZME
	hm.render_priority = 20
	hm.set_shader_parameter("oda", o)
	hm.set_shader_parameter("kutu_a", o + Vector3(-Bedroom.W / 2, 0.0, -Bedroom.D / 2 - 0.2))
	hm.set_shader_parameter("kutu_b", o + Vector3(Bedroom.W / 2, Bedroom.H, Bedroom.D / 2))
	hm.set_shader_parameter("ay_yon", Vector3(-0.42, -1.0, 1.45).normalized())
	hm.set_shader_parameter("lamba_yer", LAMBA)
	if OS.has_environment("YHUZME"):
		var hv := OS.get_environment("YHUZME").split_floats("/")
		hm.set_shader_parameter("ay_guc", hv[0])
		hm.set_shader_parameter("lamba_guc", hv[1])
	hz.material_override = hm
	hz.layers = ODA_KATMAN
	hz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(hz)
	# Cam: yağmur damlaları
	var c := MeshInstance3D.new()
	c.mesh = MM.ag("yatak", "camlar")
	var cm := ShaderMaterial.new()
	cm.shader = Shader.new()
	cm.shader.code = CAM
	c.material_override = cm
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(c)
	# Dışarısı: Hikmet'in sokağı (bizim cephe karşı yakada, z 17,5 → -2,0)
	var dis := Node3D.new()
	dis.position = Vector3(-1.3, SOKAK_Y, -19.5)      # tamirhane pencerenin tam karşısında; bir buçuk metre sola: ışığı yanan pencere odanın içinden görünsün
	b.add_child(dis)
	var s := SM.kur(dis, {"x": 26.0, "z": 16.4, "kepenk": true, "ek_lamba": [LAMBA - dis.position]})
	_gece(s)
	var gk := MeshInstance3D.new()
	gk.name = "Y_gok"
	var gq := SphereMesh.new()      # kubbe: yastıktan pencereye çapraz bakınca düz levhanın dışına düşülüyordu
	gq.radius = 160.0
	gq.height = 320.0
	gq.radial_segments = 48
	gq.rings = 24
	gk.mesh = gq
	var gm := ShaderMaterial.new()
	gm.shader = Shader.new()
	gm.shader.code = GOK
	gk.material_override = gm
	gk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gk.position = Vector3(0, SOKAK_Y, 0)
	b.add_child(gk)
	SM.yagmur(dis, s, Vector3(0, 9.0, 13.0), Vector3(9, 0.8, 4.2), 1100)


## Pencereden görünen sokak saat 03.00'te: gölgelendirici, ağ ve lamba yerleri ortak (sokak_model.gd değişmez); yalnız bu odanın örneğinde
## cephe ve kaldırımın pişmiş ışığı kısılır, sokak lambaları sodyum sarısına döner ve zayıflar.
static func _gece(s: Node3D) -> void:
	var g := float(OS.get_environment("YSOKAK")) if OS.has_environment("YSOKAK") else 0.60
	var bak := {}
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null or bak.has(m):
			continue
		bak[m] = true
		var e = m.get_shader_parameter("isik_guc")
		m.set_shader_parameter("isik_guc", (float(e) if e != null else 2.2) * g)
		m.set_shader_parameter("gok", Color(0.016, 0.022, 0.044))
		m.set_shader_parameter("pus", Color(0.030, 0.034, 0.052))
	# Kaldırımdaki ağacın tacı cephe duvarını geçip odanın içine yaprak sarkıtıyordu: bu örnekte biraz küçülür ve yola doğru çekilir
	for ag: MeshInstance3D in s.find_children("S_agac", "MeshInstance3D", true, false):
		var ab := ag.get_aabb()
		var c := ab.position + ab.size * Vector3(0.5, 0.0, 0.5)
		ag.transform = ag.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.8), c * 0.2 + Vector3(0, 0, -0.6))
	# Odaya vuran lambanın başı pencere hizasında: direği boyuna uzar (ortak model 5,07 m)
	for lb: MeshInstance3D in s.find_children("S_lamba", "MeshInstance3D", true, false):
		if absf(lb.position.x - (LAMBA.x - (s.get_parent() as Node3D).position.x)) < 0.05:
			lb.scale.y = (LAMBA.y - SOKAK_Y) / 5.07
	for l: OmniLight3D in s.find_children("*", "OmniLight3D", true, false):
		l.light_color = Color(1.0, 0.58, 0.20)
		l.light_energy *= 0.50
