// =============================================================================
// ZAMAN BÜROSU - Nihat'ın odasındaki pencere (time_window.gdshader'ın net kenarlı sürümü; parametreler aynı)
// Kademeler, önden arkaya: yakın bulut denizi, tek kahraman ada, orta bulut denizi, uzak küçük adalar, bulutlardan çıkan pirinç
// çark, uzak bulut denizi, gök (güneş, kümülüsler, saat yüzü). Kaynaklar kendi üç boyutlu modellerimiz, Blender'da pişmiş:
// manzara.py (adalar), bulut.py + gok.py (gök ve bulut denizi), cark_doku.py (çark). Hepsi docs/_ajan/blender/buro altında.
// Sis rengi göğün o yöndeki kendi renginden alınır; uzaklık böylece havadan okunur.
// QuadMesh: mesh.size = quad_size ile AYNI olmalı. Ön yüz +Z odanın içine baksın.
// =============================================================================
shader_type spatial;
render_mode unshaded, fog_disabled;

// ---------- Palet ----------
group_uniforms Palette;
uniform vec4 sky_top : source_color = vec4(0.05, 0.04, 0.17, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.28, 0.12, 0.38, 1.0);
uniform vec4 sky_horizon : source_color = vec4(1.0, 0.42, 0.24, 1.0);
uniform vec4 brass_color : source_color = vec4(0.85, 0.58, 0.22, 1.0);
uniform vec4 river_color : source_color = vec4(0.30, 0.85, 1.0, 1.0);
uniform vec4 window_light : source_color = vec4(1.0, 0.76, 0.38, 1.0);
uniform vec4 glass_tint : source_color = vec4(0.55, 0.64, 0.78, 1.0);
group_uniforms;

// ---------- Çağ adaları: 3 x 3 göz (0-7 çağlar, 8 Zaman Bürosu) ----------
uniform sampler2D cag : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cag_m : filter_linear_mipmap, repeat_disable;
uniform sampler2D gok : source_color, filter_linear_mipmap, repeat_enable;      // x -2..2, y -0,35..0,75; güneş (0,60; 0,034)
uniform sampler2D deniz : source_color, filter_linear_mipmap, repeat_enable;    // bulut denizi şeridi, örtüsü alfada
uniform sampler2D cark : filter_linear_mipmap, repeat_disable;                  // R,G normal, B oyuk, A örtü

// ---------- Hareket / derinlik ----------
group_uniforms Motion;
uniform float flow_speed : hint_range(0.0, 4.0) = 1.0;      // genel akış hızı (0 = donmuş)
uniform float parallax_depth : hint_range(0.0, 3.0) = 1.0;  // 0 = düz poster, 1 = normal, 2+ = abartılı
uniform float view_ref = 1.4;                                // izleyicinin tipik uzaklığı (pencere yüksekliği birimiyle)
uniform float horizon_lower : hint_range(-0.3, 0.4) = 0.10;  // ufku aşağı indirir (daha çok gökyüzü)
group_uniforms;

// ---------- Oyun kontrolü ----------
group_uniforms Game;
uniform float era_focus : hint_range(0.0, 1.0) = 0.0;       // 0..1, tween et: seçili çağ parlar
uniform int focus_era : hint_range(-1, 7) = 2;               // 0 Mısır 1 Roma 2 Konstantiniyye 3 1453 4 kalyon 5 1970s 6 modern 7 roket
group_uniforms;

// ---------- Cam ----------
group_uniforms Glass;
uniform vec2 quad_size = vec2(1.6, 1.2);                     // QuadMesh.size ile aynı!
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.10;
uniform float reflection_strength : hint_range(0.0, 2.0) = 0.6;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.38;
uniform vec3 sarkit = vec3(0.0, 0.4875, 2.11);               // odadaki sarkıtın yeri (quad yerel uzayı, yükseklik birimi)
group_uniforms;

varying vec2 v_q;    // pencere koordinatı: y yüksekliği 1 birim, merkez (0,0)
varying vec3 v_cam;  // kamera, quad yerel uzayında, aynı birimde

void vertex() {
	v_q = VERTEX.xy / quad_size.y;
	vec3 cam_local = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_cam = cam_local / quad_size.y;
}

// =============================================================================
// Yardımcılar
// =============================================================================
float hash11(float n) {
	return fract(sin(n * 127.1 + 11.7) * 43758.5453);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

mat2 rot2(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Cam arkasındaki sanal düzlem (derinlik D, pencere-yüksekliği biriminde).
// Nötr bakışta (göz ekseni üzerinde, view_ref uzaklığında) sonuç = q olur;
// göz kayınca yakın katmanlar çok, uzaklar az kayar.
vec2 layer_uv(vec2 q, vec3 ro, float depth) {
	float s = 1.0 + depth / ro.z;
	vec2 hit = ro.xy + (q - ro.xy) * s;
	return hit / (1.0 + depth / view_ref);
}

// Çağ renkleri
vec3 era_color(int id) {
	if (id == 0) {
		return vec3(1.0, 0.78, 0.35);   // Mısır: kum altını
	}
	if (id == 1) {
		return vec3(0.95, 0.50, 0.32);  // Roma: terrakota
	}
	if (id == 2) {
		return vec3(1.0, 0.55, 0.62);   // Konstantiniyye: gül-altın
	}
	if (id == 3) {
		return vec3(1.0, 0.42, 0.10);   // 1453: ateş turuncusu
	}
	if (id == 4) {
		return vec3(0.30, 0.85, 0.80);  // kalyon: deniz yeşili
	}
	if (id == 5) {
		return vec3(1.0, 0.72, 0.30);   // 1970'ler: kehribar
	}
	if (id == 6) {
		return vec3(0.35, 0.85, 1.0);   // modern: camgöbeği
	}
	return vec3(0.80, 0.88, 1.0);       // roket: beyaz-mavi
}

// Piksel genişliğinde yumuşak basamak: d < 0 içerisi
float ic(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

// Bir ada gözü. p: hücre yerel uzayı (x -0,5..0,5; y=0 ada yüzü; -0,30..0,80), gx/gy: p'nin ekran türevi. Dönen: renk + örtü, yan: yanan pencere
vec4 ada(int goz, vec2 p, vec2 gx, vec2 gy, out float yan) {
	vec2 olc = vec2(1.0, -1.0 / 1.1) / 3.0;
	vec2 uv = (vec2(float(goz % 3), float(goz / 3)) + vec2(clamp(p.x + 0.5, 0.004, 0.996), clamp((0.80 - p.y) / 1.1, 0.004, 0.996))) / 3.0;
	vec4 m = textureGrad(cag_m, uv, gx * olc, gy * olc);
	yan = m.g;
	return vec4(textureGrad(cag, uv, gx * olc, gy * olc).rgb, smoothstep(0.25, 0.75, m.r));
}

// =============================================================================
// Katman: gök. L = sonsuzdaki yön (layer_uv, derinlik çok büyük); lod > 0: o yöndeki havanın rengi (sis)
// =============================================================================
const vec2 GUNES = vec2(0.60, 0.034);

vec3 gok_oku(vec2 L, float lod) {
	return textureLod(gok, vec2((L.x + 2.0) / 4.0, clamp((0.75 - L.y) / 1.1, 0.002, 0.998)), lod).rgb;
}

vec3 sky_layer(vec2 L) {
	return texture(gok, vec2((L.x + 2.0) / 4.0, clamp((0.75 - L.y) / 1.1, 0.002, 0.998))).rgb;
}

// =============================================================================
// Katman: bulut denizi. en: şeridin bir turunun genişliği, ust: bulut çizgisinin yüksekliği, sis: havaya karışma payı
// =============================================================================
vec3 deniz_layer(vec3 col, vec2 L, float en, float ust, float kay, float sis, vec3 hava, vec3 boya) {
	vec2 uv = vec2(L.x / en + kay, 0.5156 - (L.y - ust) / (en * 0.3125));
	vec4 a = texture(deniz, vec2(uv.x, clamp(uv.y, 0.004, 0.996)));
	a.a *= smoothstep(0.0, 0.06, uv.y);
	a.rgb = mix(a.rgb, vec3(0.105, 0.045, 0.125), smoothstep(0.80, 0.98, uv.y));      // şeridin altı: dipteki gölge
	return mix(col, mix(a.rgb * boya, hava, sis), a.a);
}

// Pencerenin dibinden aşağı bakınca: bulut denizi çizgide bitip düz karanlığa düşüyordu (sahibi, 26 Aralık). Aynı şerit sıra sıra
// aşağı ve öne dizilir; her piksel iki sıra okur (arkadaki örtük gövde, öndekinin tepesi), koyu uca (uv.y > 0,80) hiç inilmez.
vec3 deniz_dip(vec3 col, vec2 L, float en, float ust, float kay, vec3 boya) {
	float y = ust - L.y;
	float h = en * 0.085;
	float kust = floor((y + en * 0.099) / h);
	if (kust < 0.0) {
		return col;
	}
	vec2 gx = dFdx(L) / vec2(en, -en * 0.3125);
	vec2 gy = dFdy(L) / vec2(en, -en * 0.3125);
	for (int i = 1; i >= 0; i--) {
		float k = kust - float(i);
		if (k < 0.0) {
			continue;
		}
		float r = hash11(k * 3.1 + 5.0);
		vec2 uv = vec2(L.x / en + kay * (1.0 + 0.10 * k) + r, 0.5156 + (y - k * h) / (en * 0.3125));
		vec4 a = textureGrad(deniz, uv, gx, gy);
		float dip = 1.0 - exp(-max(y, 0.0) * 1.15);
		vec3 c = a.rgb * boya * mix(1.0, 0.80, smoothstep(0.50, 0.74, uv.y)) * (0.94 + 0.12 * r);
		c = mix(c, vec3(0.27, 0.145, 0.27), 0.72 * dip);      // derinde mor sis; siyah değil
		col = mix(col, c, a.a);
	}
	return col;
}

// =============================================================================
// Katman: bulutlardan çıkan dev pirinç çark (kadranı saat; döner). Normal dokudan, ışık sağda alçak güneşten
// =============================================================================
vec3 cark_layer(vec3 col, vec2 p, float R, float rot, float uzak, vec3 hava) {
	if (dot(p, p) > R * R * 1.05) {
		return col;
	}
	vec2 q = rot2(-rot) * p / R;
	vec2 gx = dFdx(q) * 0.485;
	vec2 gy = dFdy(q) * 0.485;
	vec2 kal = rot2(-rot) * vec2(0.030, 0.016);      // arkaya giden kalınlık: sola ve aşağı
	float ka = textureGrad(cark, vec2(0.5) + (q + kal) * vec2(0.485, -0.485), gx, gy).a;
	col = mix(col, mix(brass_color.rgb * 0.12 + sky_mid.rgb * 0.16, hava, uzak), ka);
	vec4 d = textureGrad(cark, vec2(0.5) + q * vec2(0.485, -0.485), gx, gy);
	vec2 n2 = rot2(rot) * (d.rg * 2.0 - 1.0);
	vec3 N = normalize(vec3(n2 * 1.25, sqrt(max(1.0 - dot(n2, n2), 0.05))));
	vec3 Lg = normalize(vec3(0.80, 0.34, 0.46));
	float gun = max(dot(N, Lg), 0.0);
	float par = pow(max(dot(N, normalize(Lg + vec3(0.0, 0.0, 1.0))), 0.0), 22.0);
	float mor = max(dot(N, normalize(vec3(-0.70, 0.45, 0.40))), 0.0);
	vec3 pr = brass_color.rgb;
	vec3 c = pr * (0.07 + 0.72 * gun * vec3(1.0, 0.80, 0.60)) + pr * mor * sky_mid.rgb * 1.3 + vec3(1.0, 0.72, 0.42) * par * 0.80;
	c *= mix(0.22, 1.0, d.b);
	c += vec3(1.0, 0.50, 0.26) * 0.30 * smoothstep(0.35, 0.9, dot(n2, vec2(0.83, 0.55)));      // güneşe bakan pah yanar
	return mix(col, mix(c, hava, uzak), d.a);
}

// =============================================================================
// Katman: çağ adaları. W: hücre boyu, ara: iki ada arası, x0: 0. adanın yeri, base: ada yüzünün yüksekliği.
// Kahraman sırası (uzak = false) çağ çağ ilerler: ada uzun süre yerinde süzülür, sonra zaman bir çağ kayar.
// =============================================================================
const int UZAK_ADA[6] = int[6](7, 8, 4, 6, 5, 0);

vec3 era_strip(vec3 col, vec2 L, float W, float ara, float x0, float base, float scroll, float sis, vec3 hava, float t, bool uzak) {
	float u = (L.x - x0) / ara + scroll;
	float cid = floor(u + 0.5);
	vec2 p = vec2((u - cid) * ara, L.y - base) / W;
	vec2 gx = dFdx(L) / W;
	vec2 gy = dFdy(L) / W;
	if (abs(p.x) > 0.5) {
		return col;
	}
	p.y -= 0.018 * sin(t * 0.35 + cid * 1.9);      // yüzen adalar hafifçe süzülür
	if (uzak) {
		p.y -= 0.55 * (hash11(cid * 3.7 + 2.0) - 0.5);
	}
	int id = uzak ? UZAK_ADA[int(mod(cid, 6.0))] : int(mod(cid + 2.0, 8.0));
	float foc = !uzak && id == focus_era ? era_focus : 0.0;
	vec3 ec = era_color(id);
	if (foc > 0.001) {      // seçili çağın arkasında ışık
		col += ec * exp(-length((p - vec2(0.0, 0.16)) * vec2(1.0, 1.15)) * 3.2) * (1.0 - smoothstep(0.34, 0.5, abs(p.x))) * foc * 0.55;
	}
	if (p.y < -0.30 || p.y > 0.80) {
		return col;
	}
	float yan;
	vec4 a = ada(id, p, gx, gy, yan);
	vec3 s = a.rgb;
	float ust;
	float kenar = clamp(a.a - ada(id, p + vec2(0.0050, 0.0050), gx, gy, ust).a, 0.0, 1.0);      // sağdan ve arkadan ince güneş
	if (!uzak) {      // ön kademe: gölgeli yüz mora döner, güneş gören yüz kendi rengini korur; dipte gölge toplanır
		float isik = dot(s, vec3(0.2126, 0.7152, 0.0722));
		s = mix(vec3(isik), s, 1.22);
		s = mix(s, vec3(0.50, 0.36, 0.80) * isik * 1.2, 0.60 * (1.0 - smoothstep(0.06, 0.34, isik)));
		s *= mix(0.62, 1.02, smoothstep(-0.10, 0.40, p.y));
		s = mix(s, s * s * (3.0 - 2.0 * s), 0.35);
	}
	s += vec3(1.0, 0.66, 0.34) * kenar * (uzak ? 0.20 : 0.55);
	s = mix(s, hava, clamp(sis * (1.0 + 0.9 * smoothstep(0.02, -0.28, p.y)), 0.0, 1.0));      // kaya aşağı doğru sise karışır
	s = mix(s, s * 0.6 + ec * 0.55, foc * 0.45);
	vec3 wc = window_light.rgb;
	if (id == 3) {
		wc = vec3(1.0, 0.45, 0.12) * (0.85 + 0.15 * sin(t * 9.0 + p.x * 90.0) * sin(t * 5.3));
	} else if (id == 6) {
		wc = vec3(1.0, 0.86, 0.62);
	}
	s += wc * yan * (1.0 - sis * 0.75);
	return mix(col, s, a.a);
}

// Kahraman adanın çevresinde dönen küçük kuş sürüsü
vec3 kus_layer(vec3 col, vec2 L, float t, vec3 hava) {
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		vec2 m = vec2(fract(t * 0.006 + 0.13 * fi + 0.30 * hash11(fi)) * 1.6 - 0.25, 0.145 + 0.050 * hash11(fi + 4.0) + 0.012 * sin(t * 0.4 + fi));
		vec2 p = (L - m) / 0.0125;
		if (dot(p, p) > 1.6) {
			continue;
		}
		float k = 0.20 + 0.34 * sin(t * (5.0 + hash11(fi + 9.0) * 2.0) + fi * 2.0);
		p.x = abs(p.x);
		float d = min(sd_seg(p, vec2(0.0), vec2(0.45, k)), sd_seg(p, vec2(0.45, k), vec2(1.0, k * 0.35)));
		col = mix(col, mix(vec3(0.16, 0.08, 0.20), hava, 0.25), ic(d - 0.09, max(fwidth(p.x), 0.02) * 0.8) * 0.9);
	}
	return col;
}

// =============================================================================
// Katman: süzülen takvim yaprakları
// =============================================================================
vec3 page_layer(vec3 col, vec2 L, float t) {
	float cs = 1.35;
	float aa = max((fwidth(L.x) + fwidth(L.y)) / cs, 0.0001);
	vec2 u = L / cs + vec2(t * 0.012, t * 0.025);
	vec2 id = floor(u);
	vec2 f = fract(u) - 0.5;
	float h = hash21(id + 4.2);
	if (h < 0.74) {
		return col;
	}
	vec2 off = (vec2(hash21(id + 1.7), hash21(id + 5.3)) - 0.5) * 0.4;
	f -= off;
	f = rot2(h * 12.0 + t * 0.25 * (h - 0.8) * 4.0) * f;
	float flip = cos(t * 0.5 + h * 40.0);
	f.x /= max(abs(flip), 0.25);
	float d = sd_box(f, vec2(0.085, 0.11));
	float mask = 1.0 - smoothstep(-aa, aa, d);
	if (mask < 0.003) {
		return col;
	}
	float lightness = 0.22 + 0.25 * (0.5 + 0.5 * flip);
	vec3 paper = vec3(0.95, 0.88, 0.72) * lightness + vec3(0.05, 0.02, 0.012);
	vec3 red = vec3(0.70, 0.12, 0.10) * lightness;
	vec3 pc = mix(paper, red, step(0.05, f.y));
	float lines = step(0.55, fract(f.y * 70.0)) * step(f.y, 0.0) * step(abs(f.x), 0.06) * step(-0.09, f.y);
	pc *= 1.0 - lines * 0.45;
	float digit = 1.0 - smoothstep(0.0, 0.006, abs(length(f - vec2(0.0, 0.02)) - 0.022) - 0.003);
	pc *= 1.0 - digit * 0.6 * step(f.y, 0.05);
	return mix(col, pc, mask * 0.96);
}

// =============================================================================
// Katman: kayan "tarih" meteorları (toplanan, additive)
// =============================================================================
vec3 streak_layer(vec2 L, float t) {
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float T = 5.5 + fi * 2.3;
		float ts = t / T + fi * 0.41;
		float k = floor(ts);
		float ph = fract(ts);
		float h = hash11(k * 1.7 + fi * 19.0);
		if (h > 0.4) {
			vec2 s0 = vec2(mix(-0.2, 1.0, hash11(k * 3.3 + fi)), 0.62);
			vec2 dv = normalize(vec2(-0.75 - 0.3 * h, -0.55));
			float len = 0.45;
			vec2 head = s0 + dv * ph * 1.9;
			vec2 pa = L - head;
			float along = clamp(dot(pa, -dv), 0.0, len);
			float dd = length(pa + dv * along);
			float tail = 1.0 - along / len;
			float fade = smoothstep(0.0, 0.1, ph) * (1.0 - smoothstep(0.8, 1.0, ph));
			float core = exp(-dd * dd * 26000.0) * 0.45;
			float glow = exp(-dd * dd * 900.0) * 0.10;
			acc += (core + glow) * tail * tail * fade * mix(vec3(1.0, 0.9, 0.7), river_color.rgb, 0.4);
		}
	}
	return acc;
}

// =============================================================================
void fragment() {
	vec2 q = v_q;
	vec3 ro = v_cam;
	ro.z = max(ro.z, 0.25);               // kamera camın arkasına geçmesin
	float pd = parallax_depth;
	float t = TIME * flow_speed;
	vec2 qs = q + vec2(0.0, horizon_lower);

	// 1) gök; sis rengi aynı yönün bulanık göğü
	vec2 Lg = layer_uv(qs, ro, 4000.0);
	vec3 col = sky_layer(Lg);
	vec3 hava = mix(gok_oku(vec2(Lg.x, clamp(Lg.y, 0.0, 0.16)), 6.0), gok_oku(vec2(Lg.x, 0.03), 7.0), 0.5);
	vec3 hava_alt = gok_oku(vec2(Lg.x, 0.02), 7.0);
	// 2) uzak bulut denizi, 3) bulutlardan çıkan çarklar, 4) uzak küçük adalar
	col = deniz_layer(col, layer_uv(qs, ro, 60.0 * pd), 0.62, -0.030, t * 0.0006, 0.62, hava_alt, vec3(1.0));
	vec2 Lc = layer_uv(qs, ro, 30.0 * pd);
	col = cark_layer(col, Lc - vec2(0.66, 0.010), 0.155, t * 0.030, 0.24, hava);
	col = cark_layer(col, Lc - vec2(-1.00, 0.000), 0.135, -t * 0.034, 0.30, hava);
	col = cark_layer(col, Lc - vec2(1.62, 0.020), 0.165, -t * 0.028, 0.28, hava);
	col = era_strip(col, layer_uv(qs, ro, 18.0 * pd), 0.170, 0.785, 0.02, 0.105, 0.0, 0.56, hava, t, true);
	col = deniz_layer(col, layer_uv(qs, ro, 22.0 * pd), 0.95, -0.075, 0.37 + t * 0.0012, 0.36, hava_alt, vec3(1.0, 0.94, 0.96));
	// 5) kahraman ada (72 saniyede bir çağ), kuşlar, 6) önünden geçen yakın bulutlar
	float adim = t / 72.0;
	adim = floor(adim) + smoothstep(0.88, 1.0, fract(adim));
	vec2 La = layer_uv(qs, ro, 6.0 * pd);
	col = era_strip(col, La, 0.54, 0.80, 0.224, -0.080, adim, 0.05, hava, t, false);
	col = kus_layer(col, La, t, hava);
	vec2 Ly = layer_uv(qs, ro, 4.0 * pd);
	col = deniz_layer(col, Ly, 1.45, -0.190, 0.12 + t * 0.0030, 0.06, hava_alt, vec3(0.86, 0.74, 0.86));
	col = deniz_dip(col, Ly, 1.60, -0.330, 0.31 + t * 0.0034, vec3(0.80, 0.68, 0.82));
	// 7) takvim yaprakları, 8) meteorlar, güneşin camdaki parlaması
	col = page_layer(col, layer_uv(qs, ro, 1.0 * pd), t);
	col += streak_layer(layer_uv(qs, ro, 0.35 * pd), t);
	float gd = length((Lg - GUNES) * vec2(0.8, 1.0));
	col += vec3(1.0, 0.66, 0.36) * (exp(-gd * 10.0) * 0.16 + exp(-gd * 1.9) * 0.060);
	// oyunun verdiği çağ rengi ufku boyar
	vec3 boya = mix(sky_horizon.rgb / vec3(1.0, 0.42, 0.24), era_color(focus_era) / vec3(0.85, 0.62, 0.55), era_focus * 0.45);
	float ay = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = max(mix(vec3(ay), col, 1.10), vec3(0.0)) * mix(0.70, 0.94, smoothstep(0.05, 0.70, ay));      // camın ardı odadan taşmasın: gölge derin, güneş yerinde
	col *= mix(vec3(1.0), clamp(boya, vec3(0.35), vec3(1.7)), 0.45);

	// 9) cam
	float aspect = quad_size.x / quad_size.y;
	vec2 e = vec2(abs(q.x) / (0.5 * aspect), abs(q.y) / 0.5);
	float edge = max(e.x, e.y);
	float vig = smoothstep(0.6, 1.02, edge);

	float n1 = vnoise(q * vec2(5.0, 7.0) + 3.1);
	float n2 = vnoise(q * 21.0 + 11.7);
	float streaks = smoothstep(0.55, 0.95, vnoise(vec2(q.x * 38.0, q.y * 1.6 + 2.0)));
	float dirt = n1 * 0.6 + n2 * 0.4;
	dirt = (dirt * dirt * dirt_amount) + streaks * 0.5 * dirt_amount * (0.3 + vig);
	float cond = vig * (0.4 + 0.6 * n1);
	col = mix(col, glass_tint.rgb * 0.5 + col * 0.3, clamp(dirt * 0.3 + cond * 0.22, 0.0, 0.6));

	float cosv = ro.z / length(ro);
	float fres = 0.04 + 0.75 * pow(1.0 - cosv, 3.0);
	// camda sarkıtın hafif yansıması: ayna görüntüsünün camdaki izi (abajur çanağı + ampul), kamerayla kayar
	float ok = ro.z / (ro.z + sarkit.z);
	vec2 rc = (q - (ro.xy + (sarkit.xy - ro.xy) * ok)) / ok;
	float canak = (1.0 - smoothstep(0.92, 1.0, length(rc / vec2(0.118, 0.034)))) * 0.55;
	float kubbe = (1.0 - smoothstep(0.97, 1.0, length(rc / vec2(0.122, 0.078)))) * step(0.0, rc.y);
	float ampul = exp(-dot(rc, rc) * 5200.0);
	float hale = exp(-dot(rc * vec2(1.0, 1.4), rc * vec2(1.0, 1.4)) * 26.0);
	float band = 1.0 - smoothstep(0.0, 0.10, abs(q.x * 0.8 + q.y + 0.1 - ro.x * 0.4));
	float yg = reflection_strength * (0.5 + fres * 2.0);
	col = mix(col, col * 0.86, kubbe * min(yg, 1.0));
	col += vec3(1.0, 0.74, 0.42) * (canak * 0.30 + ampul * 0.5 + hale * 0.030) * yg + glass_tint.rgb * band * 0.05 * yg;

	col *= 1.0 - vig * vignette_strength;
	ALBEDO = max(col, vec3(0.0));
}
