// =============================================================================
// ZAMAN BÜROSU - Nihat'ın odasındaki pencere (time_window.gdshader'ın net kenarlı sürümü; parametreler aynı)
// Üç kademe: yakında pirinç çarklar, ortada çağların yüzen adaları (docs/_ajan/blender/buro/manzara.py: kendi üç boyutlu
// modellerimiz, gün batımı ışığıyla pişmiş; pencere_cag.jpg renk, pencere_cag_m.png örtü + yanan pencere), uzakta gök, bulut ve
// saat yüzü. Derinlik katman aralarındaki sisten gelir.
// QuadMesh: mesh.size = quad_size ile AYNI olmalı. Ön yüz +Z odanın içine baksın.
// =============================================================================
shader_type spatial;
render_mode unshaded, fog_disabled;

// ---------- Palet ----------
group_uniforms Palette;
uniform vec4 sky_top : source_color = vec4(0.05, 0.04, 0.17, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.28, 0.12, 0.38, 1.0);
uniform vec4 sky_horizon : source_color = vec4(1.0, 0.42, 0.24, 1.0);
uniform vec4 void_deep : source_color = vec4(0.02, 0.015, 0.07, 1.0);
uniform vec4 silhouette_color : source_color = vec4(0.05, 0.035, 0.11, 1.0);
uniform vec4 brass_color : source_color = vec4(0.85, 0.58, 0.22, 1.0);
uniform vec4 river_color : source_color = vec4(0.30, 0.85, 1.0, 1.0);
uniform vec4 window_light : source_color = vec4(1.0, 0.76, 0.38, 1.0);
uniform vec4 glass_tint : source_color = vec4(0.55, 0.64, 0.78, 1.0);
group_uniforms;

// ---------- Çağ adaları: 3 x 3 göz (0-7 çağlar, 8 Zaman Bürosu) ----------
uniform sampler2D cag : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cag_m : filter_linear_mipmap, repeat_disable;

// ---------- Hareket / derinlik ----------
group_uniforms Motion;
uniform float flow_speed : hint_range(0.0, 4.0) = 1.0;      // genel akış hızı (0 = donmuş)
uniform float parallax_depth : hint_range(0.0, 3.0) = 1.0;  // 0 = düz poster, 1 = normal, 2+ = abartılı
uniform float view_ref = 1.4;                                // izleyicinin tipik uzaklığı (pencere yüksekliği birimiyle)
uniform float horizon_lower : hint_range(-0.3, 0.4) = 0.10;  // ufku aşağı indirir (daha çok gökyüzü)
uniform float river_depth = 2.2;                             // nehrin gözün ne kadar altında aktığı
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

float sd_circle(vec2 p, float r) {
	return length(p) - r;
}

// Tabanı y=0'da, yarı genişliği w, yüksekliği h olan ikizkenar üçgen
float sd_tri(vec2 p, float w, float h) {
	return max(-p.y, (abs(p.x) * h + p.y * w - w * h) / length(vec2(h, w)));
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

// Pencere ızgarası: küçük ve çok; bir kısmı yanar, perdelisi sönük. px: hücre başına piksel genişliği
float win_grid(vec2 p, vec2 freq, float seed, float t, float px) {
	vec2 g = p * freq;
	vec2 id = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	float inside = ic(f.x - 0.24, px * freq.x) * ic(f.y - 0.29, px * freq.y);
	float h = hash21(id + seed);
	float on = step(h, 0.50) * (0.35 + 0.65 * hash21(id * 1.7 + seed));
	return inside * on * (0.92 + 0.08 * sin(t * 0.7 + h * 60.0));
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
// Katman: gökyüzü (+ saat yüzü, aurora, yıldızlar)
// =============================================================================
vec3 sky_layer(vec2 Ls, float t, vec3 sky_h) {
	float h = Ls.y;
	vec3 c = mix(sky_h, sky_mid.rgb, smoothstep(0.0, 0.32, h));
	c = mix(c, sky_top.rgb, smoothstep(0.2, 0.95, h));
	// ufkun altı: boşluğa doğru kararır
	c = mix(c, mix(sky_h, void_deep.rgb, 0.65), 1.0 - smoothstep(-0.45, 0.0, h));
	c += sky_h * exp(-abs(h) * 7.0) * 0.24;      // ufuk yanar ama adaların siluetini yutmaz

	// aurora şeridi
	float ab = 0.42 + 0.08 * sin(Ls.x * 2.3 + t * 0.05) + 0.03 * sin(Ls.x * 6.0 - t * 0.1);
	float ad = (h - ab) * 9.0;
	float aur = exp(-ad * ad);
	vec3 ac = mix(river_color.rgb, sky_h, 0.5 + 0.5 * sin(Ls.x * 1.7 + t * 0.04));
	c += ac * aur * 0.22 * (0.6 + 0.4 * sin(Ls.x * 13.0 + t * 0.3));

	// alçak bulut şeritleri: altları ufuktan yanar
	float bs = 0.0;
	float bk = 0.5;
	vec2 bp = vec2(Ls.x * 3.2 + t * 0.010, h * 13.0);
	for (int i = 0; i < 4; i++) {
		bs += bk * vnoise(bp);
		bp = bp * 2.03 + vec2(3.7, 1.9);
		bk *= 0.5;
	}
	float bb = smoothstep(0.02, 0.10, h) * (1.0 - smoothstep(0.30, 0.52, h));
	float bul = smoothstep(0.46, 0.66, bs) * bb;
	float alt = smoothstep(0.46, 0.60, bs) - smoothstep(0.58, 0.78, bs);
	c = mix(c, mix(sky_mid.rgb * 0.85, sky_h * 1.05, 0.30 + 0.55 * alt), bul * 0.72);

	// yıldızlar
	float sm = smoothstep(0.02, 0.35, h);
	vec2 g = Ls * 74.0;
	vec2 sid = floor(g);
	vec2 sf = fract(g) - 0.5;
	float sh = hash21(sid);
	vec2 so = (vec2(hash21(sid + 7.7), hash21(sid + 3.3)) - 0.5) * 0.6;
	float sdist = length(sf - so);
	float star = step(0.965, sh) * (1.0 - smoothstep(0.0, 0.14, sdist)) * (0.55 + 0.45 * sin(t * (1.0 + sh * 3.0) + sh * 80.0));
	c += vec3(0.9, 0.92, 1.0) * star * sm;

	// devasa saat yüzü (zamanın ay'ı)
	vec2 ck = Ls - vec2(0.30, 0.36);
	float r = length(ck);
	float R = 0.135;
	float pk = max(fwidth(Ls.x) + fwidth(Ls.y), 0.0001) * 0.7;
	float disc = ic(r - R, pk);
	float ring = max(ic(abs(r - R) - 0.0030, pk), 0.6 * ic(abs(r - R * 0.80) - 0.0014, pk));
	float a = atan(ck.y, ck.x);
	float ta = abs(fract(a * 12.0 / TAU) - 0.5) * (TAU / 12.0) * r;
	float tick = ic(ta - 0.0030, pk) * step(R * 0.84, r) * step(r, R * 0.96);
	float am = -t * 0.010;
	float ah = -t * 0.0008;
	float hand_m = ic(-0.0022 + sd_seg(ck, vec2(0.0), vec2(sin(am), cos(am)) * R * 0.82), pk);
	float hand_h = ic(-0.0034 + sd_seg(ck, vec2(0.0), vec2(sin(ah), cos(ah)) * R * 0.55), pk);
	vec3 clk = mix(sky_h, vec3(1.0, 0.85, 0.6), 0.5);
	c = mix(c, clk * 0.95, disc * 0.62);
	c = mix(c, sky_mid.rgb * 0.9, max(max(ring, tick), max(hand_m, hand_h)) * 0.62);
	c += clk * exp(-max(r - R, 0.0) * 16.0) * (1.0 - disc) * 0.16;      // ay halesi
	return c;
}

// =============================================================================
// Katman: Zaman nehri (gerçek perspektifli zemin düzlemi, ışıklı şerit + minik tarihler)
// =============================================================================
vec3 river_layer(vec3 col, vec2 qs, vec3 ro, float t) {
	vec3 dir = vec3(qs - ro.xy, -ro.z);
	if (dir.y > -0.01) {
		return col;
	}
	float tt = (-river_depth - ro.y) / dir.y;
	vec3 g = ro + dir * tt;
	float gz = -g.z;
	float gx = g.x;
	float zf = gz + t * 0.45;                       // nehir bize doğru akar
	float xc = 1.1 * sin(zf * 0.22 + 1.3) + 0.5 * sin(zf * 0.53);
	float dist = abs(gx - xc);
	float w = 0.55;
	float body = 1.0 - smoothstep(w * 0.25, w, dist);
	float glow = exp(-dist * 1.2);
	float flow = 0.5 + 0.5 * sin(zf * 2.6 + dist * 3.0);
	float fog = exp(-gz * 0.09);
	vec3 rc = river_color.rgb;
	vec3 rv = rc * (0.25 + 0.75 * flow) * body * 0.55 + rc * glow * 0.16;

	// tarih işaretleri + etiketler
	float zk = zf * 0.8;
	float k = floor(zk);
	float tz = fract(zk);
	float tick = (1.0 - smoothstep(0.0, 0.05, abs(tz - 0.5))) * step(dist, w * 1.25);
	rv += vec3(1.0) * tick * 0.45;
	float side = mod(k, 2.0) * 2.0 - 1.0;
	float u = (gx - xc - side * w * 1.7) / 0.5 + 0.5;
	float v = (tz - 0.5) / 0.32 + 0.5;
	if (u > 0.0 && u < 1.0 && v > 0.0 && v < 1.0) {
		float ci = floor(u * 4.0);
		float cu = fract(u * 4.0);
		float row = floor(v * 5.0);
		float rv_ = fract(v * 5.0);
		float on = step(0.45, hash21(vec2(k * 3.0 + ci, row)));
		on *= step(0.15, cu) * step(cu, 0.85) * step(0.15, rv_) * step(rv_, 0.85);
		rv += mix(rc, vec3(1.0), 0.6) * on * 0.7;
	}
	float edge_fade = smoothstep(0.01, 0.12, -dir.y);
	return col + rv * fog * edge_fade;
}

// =============================================================================
// Katman: uzak, özdeş Zaman Bürosu binaları (yüzen, pencereleri yanan)
// =============================================================================
vec3 bureau_layer(vec3 col, vec2 L, vec3 haze_col, float t) {
	float W = 0.62;
	vec2 pp = vec2(L.x / W + t * 0.004, (L.y - 0.10) / W);
	vec2 gx = dFdx(L) / W;
	vec2 gy = dFdy(L) / W;
	float cid = floor(pp.x + 0.5);
	float h = hash11(cid * 5.7 + 1.3);
	if (h < 0.62) {
		return col;
	}
	float k = 0.62;      // hücre içinde küçük durur
	vec2 p = vec2(pp.x - cid, pp.y);
	p.x -= (hash11(cid * 2.3 + 9.0) - 0.5) * 0.3;
	p.y -= 0.10 + 0.16 + 0.22 * hash11(cid * 2.9 + 7.0) + 0.02 * sin(t * 0.3 + cid * 2.0);
	p /= k;
	if (abs(p.x) > 0.5 || p.y > 0.8 || p.y < -0.3) {
		return col;
	}
	float yan;
	vec4 a = ada(8, p, gx / k, gy / k, yan);
	vec3 s = mix(a.rgb, haze_col, 0.88) + window_light.rgb * yan * 0.28;
	return mix(col, s, a.a);
}

// =============================================================================
// Katman: çağ şeridi (tarih nehri; hücre başına bir çağ, sırayla, soldan sağa tekrar)
// =============================================================================
// seyrek: ada başına kaç hücre boyu (1 = bitişik; aralıkta gök görünür, tek siluet okunur)
vec3 era_strip(vec3 col, vec2 L, float W, float seyrek, float base, float scroll, float id_off, float haze_amt, vec3 haze_col, float t, bool allow_focus) {
	vec2 pp = vec2(L.x / (W * seyrek) + scroll, (L.y - base) / W);
	vec2 gx = dFdx(L) / W;
	vec2 gy = dFdy(L) / W;
	float cid = floor(pp.x + 0.5);
	vec2 p = vec2((pp.x - cid) * seyrek, pp.y);
	float hh = hash11(cid + id_off * 3.1);
	if (abs(p.x) > 0.5) {
		return col;
	}
	p.y -= 0.05 * sin(t * 0.35 + cid * 1.9 + hh * 6.0);   // yüzen adalar hafifçe süzülür
	int id = int(mod(cid + id_off, 8.0));
	vec3 ec = era_color(id);
	float foc = 0.0;
	if (allow_focus && id == focus_era) {
		foc = era_focus;
	}
	if (foc > 0.001) {      // seçili çağın arkasında ışık
		col += ec * exp(-length((p - vec2(0.0, 0.16)) * vec2(1.0, 1.15)) * 3.2) * (1.0 - smoothstep(0.34, 0.5, abs(p.x))) * foc * 0.55;
	}
	if (p.y < -0.30 || p.y > 0.80) {
		return col;
	}
	float yan;
	vec4 a = ada(id, p, gx, gy, yan);
	// ön kademe: gölgeli yüzü mora döner, güneş gören yüzü kendi rengini korur ama gökten koyudur; üst kenarında ince güneş (gökle aynı turuncu piramit eriyordu)
	float on = 1.0 - smoothstep(0.05, 0.35, haze_amt);
	vec3 s = a.rgb;
	if (on > 0.0) {
		float isik = dot(s, vec3(0.2126, 0.7152, 0.0722));
		s = mix(vec3(isik), s, 1.18);
		s = mix(s, vec3(0.62, 0.42, 0.88) * isik * 1.2, 0.62 * (1.0 - smoothstep(0.10, 0.42, isik))) * mix(0.55, 0.84, smoothstep(-0.05, 0.45, p.y));
		float ust;
		float kenar = clamp(a.a - ada(id, p + vec2(0.0035, 0.0060), gx, gy, ust).a, 0.0, 1.0);
		s += vec3(1.0, 0.62, 0.28) * kenar * 0.36;
	}
	s = mix(s, haze_col, haze_amt * (1.0 + 0.35 * smoothstep(0.02, -0.28, p.y)));       // kaya aşağı doğru sise karışır
	s = mix(s, s * 0.6 + ec * 0.55, foc * 0.45);
	vec3 wc = window_light.rgb;
	if (id == 3) {
		wc = vec3(1.0, 0.45, 0.12) * (0.85 + 0.15 * sin(t * 9.0 + p.x * 90.0) * sin(t * 5.3));
	} else if (id == 6) {
		wc = vec3(1.0, 0.86, 0.62);
	}
	s += wc * yan * (1.0 - haze_amt * 0.80);
	return mix(col, s, a.a);
}

// =============================================================================
// Katman: dev dişliler
// =============================================================================
float gear_sdf(vec2 p, float R, float n, float rot) {
	float r = length(p);
	float a = atan(p.y, p.x) + rot;
	float tooth = clamp(sin(a * n) * 4.0, -1.0, 1.0);
	float outer = r - R * (0.95 + 0.055 * tooth);
	float ring = max(outer, -(r - 0.78 * R));
	float sp = r * abs(fract(a * 3.0 / PI + 0.5) - 0.5) * (PI / 3.0) - 0.045 * R;
	float spokes = max(sp, r - 0.80 * R);
	float hub = r - 0.16 * R;
	float d = min(ring, min(spokes, hub));
	return max(d, -(r - 0.06 * R));
}

// Pirinç: kenarda yuvarlak pah, yüzde torna izi, sağdan alçak güneş, soldan gökyüzü moru, arkada kalınlık yüzü
vec3 shade_gear(vec3 col, vec2 p, float R, float n, float rot, float aa, vec3 sis, float uzak) {
	if (length(p) > R * 1.08) {
		return col;
	}
	float e = 0.004;
	float d = gear_sdf(p, R, n, rot);
	float dk = gear_sdf(p + vec2(0.022, 0.012), R, n, rot);      // arkaya giden kalınlık (sola, aşağı)
	float mk = ic(dk, aa);
	vec3 kal = mix(brass_color.rgb * 0.16 + sky_mid.rgb * 0.10, sis, uzak);
	col = mix(col, kal, mk);
	float mask = ic(d, aa);
	if (mask < 0.003) {
		return col;
	}
	vec2 g = vec2(gear_sdf(p + vec2(e, 0.0), R, n, rot) - d, gear_sdf(p + vec2(0.0, e), R, n, rot) - d) / e;
	float r = length(p);
	float a = atan(p.y, p.x) + rot;
	float egim = smoothstep(-0.026, -0.002, d);
	float yiv = ic(abs(r - 0.865 * R) - 0.006, aa) - ic(abs(r - 0.865 * R) - 0.002, aa);
	vec3 N = normalize(vec3(g * egim * 1.35 + p / max(r, 0.001) * yiv * 0.6, 1.0));
	N.xy += 0.10 * vec2(cos(a - rot), sin(a - rot)) * sin(r / R * 190.0) * (1.0 - egim);
	N = normalize(N);
	float leke = 0.82 + 0.30 * vnoise(vec2(a * 9.0, r * 40.0)) - 0.12 * vnoise(p * 30.0);
	vec3 Lg = normalize(vec3(0.78, 0.30, 0.42));
	float gun = max(dot(N, Lg), 0.0);
	float par = pow(max(dot(N, normalize(Lg + vec3(0.0, 0.0, 1.0))), 0.0), 26.0);
	float mor = max(dot(N, normalize(vec3(-0.70, 0.55, 0.30))), 0.0);
	vec3 pr = brass_color.rgb;
	vec3 c = pr * leke * (0.05 + 0.62 * gun * vec3(1.0, 0.72, 0.52)) + pr * mor * sky_mid.rgb * 1.1;
	c *= 0.62;
	c += vec3(1.0, 0.60, 0.38) * par * 0.34 + sky_horizon.rgb * 0.10 * max(-N.y, 0.0);
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.035, abs(d + 0.030)));      // pahın dibinde kir
	// arkadan vuran gün: güneşe bakan kenar turuncu yanar; uzak çark havayla açılır
	float kn = smoothstep(-0.014, -0.001, d) * smoothstep(-0.1, 0.8, dot(normalize(g + vec2(0.0001)), normalize(vec2(0.55, -0.83))));
	c += vec3(1.0, 0.50, 0.22) * kn * 0.42;
	c = mix(c, sis, uzak);
	return mix(col, c, mask);
}

vec3 gear_layer(vec3 col, vec2 L, float t, vec3 sis) {
	float aa = max((fwidth(L.x) + fwidth(L.y)) * 0.9, 0.0001);
	// G1 + G2: birbirine geçmiş (karşıt yönde döner)
	vec2 c1 = vec2(-0.80, -0.42) + 0.015 * vec2(sin(t * 0.07), cos(t * 0.05));
	float R1 = 0.55;
	float n1 = 20.0;
	float r1 = t * 0.045;
	col = shade_gear(col, L - c1, R1, n1, r1, aa, sis, 0.08);
	float th = 1.2;
	float R2 = 0.30;
	float n2 = 11.0;
	vec2 c2 = c1 + (R1 + R2) * 0.96 * vec2(cos(th), sin(th));
	float r2 = -n1 * (th + r1) / n2 - th - PI;
	col = shade_gear(col, L - c2, R2, n2, r2, aa, sis, 0.30);
	// G3: sağ üstte bağımsız dev dişli
	vec2 c3 = vec2(0.85, 0.55) + 0.015 * vec2(cos(t * 0.06), sin(t * 0.08));
	float R3 = 0.42;
	col = shade_gear(col, L - c3, R3, 16.0, -t * 0.04, aa, sis, 0.16);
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
	if (h < 0.55) {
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
	vec3 paper = vec3(0.95, 0.88, 0.72) * lightness + sky_horizon.rgb * 0.05;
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

	vec3 foc_col = era_color(focus_era);
	vec3 sky_h = mix(sky_horizon.rgb, foc_col * 1.1, era_focus * 0.30);
	vec3 haze = mix(sky_mid.rgb, sky_h, 0.55);

	// 1-2) gökyüzü + nehir
	vec3 col = sky_layer(layer_uv(qs, ro, 150.0 * pd), t, sky_h);
	col = river_layer(col, qs, ro, t);
	// 3) uzak Büro binaları
	col = bureau_layer(col, layer_uv(qs, ro, 45.0 * pd), haze, t);
	// 4) uzak çağ şeridi, önünde sis bandı (bulanıklık değil, renk)
	vec2 L4 = layer_uv(qs, ro, 18.0 * pd);
	col = era_strip(col, L4, 0.36, 1.55, 0.07, t * 0.009, 3.0, 0.86, haze, t, false);
	col = mix(col, haze, 0.42 * exp(-pow((L4.y + 0.02) * 5.0, 2.0)));
	// 5) ana çağ şeridi
	col = era_strip(col, layer_uv(qs, ro, 6.0 * pd), 0.70, 1.30, -0.16, t * 0.017, 0.0, 0.07, haze, t, true);
	// 6) dişliler, 7) takvim yaprakları, 8) meteorlar
	col = gear_layer(col, layer_uv(qs, ro, 2.2 * pd), t, haze);
	col = page_layer(col, layer_uv(qs, ro, 1.0 * pd), t);
	col += streak_layer(layer_uv(qs, ro, 0.35 * pd), t);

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
	col += vec3(1.0, 0.74, 0.42) * (canak * 0.30 + ampul * 0.6 + hale * 0.085) * yg + glass_tint.rgb * band * 0.05 * yg;

	col *= 1.0 - vig * vignette_strength;
	ALBEDO = max(col, vec3(0.0));
}
