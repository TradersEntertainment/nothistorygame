// =============================================================================
// ZAMAN BÜROSU - Nihat'ın odasındaki pencere (time_window.gdshader'ın net kenarlı sürümü; parametreler aynı)
// Üç kademe: yakında pirinç çarklar, ortada çağların şehri (küçük ve çok pencere, taş sırası, kemer, kaburga), uzakta gök ve
// saat yüzü. Kenarlar her katmanda piksel genişliğinde yumuşar; bulanıklık yalnız katman aralarındaki sisten gelir.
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
uniform vec2 reflect_pos = vec2(0.22, 0.30);                 // odadaki lambanın cam üzerindeki yansıma noktası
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

// =============================================================================
// Çağ yapıları. p: hücre yerel uzayı, x in [-0.5, 0.5], y=0 taban. px: bu uzayda bir pikselin genişliği.
// d: işaretli mesafe, lit: yanan pencere/ateş, ton: yüzün aydınlığı (0.5 orta; sağdan alacakaranlık vurur), ciz: ince koyu çizgi
// =============================================================================
void era_shape(int id, vec2 p, float t, float px, out float d, out float lit, out float ton, out float ciz) {
	d = 1.0;
	lit = 0.0;
	ton = 0.45;
	ciz = 0.0;
	if (id == 0) {
		// Mısır: üç piramit (sağ yüzü aydınlık, taş sıralı) + dikilitaşlar
		float a = sd_tri(p - vec2(-0.20, 0.0), 0.20, 0.21);
		float b = sd_tri(p - vec2(0.15, 0.0), 0.28, 0.31);
		float c = sd_tri(p - vec2(0.41, 0.0), 0.07, 0.075);
		d = min(min(a, b), c);
		float ox = a < b ? -0.20 : 0.15;
		if (c < min(a, b)) {
			ox = 0.41;
		}
		ton = mix(0.25, 0.95, ic(ox + 0.012 - p.x + 0.10 * p.y, px));
		ciz = 0.35 * ic(abs(fract(p.y * 46.0) - 0.5) / 46.0 - 0.0016, px);
		float ob = min(sd_box(p - vec2(-0.45, 0.10), vec2(0.010, 0.10)), sd_tri(p - vec2(-0.45, 0.20), 0.010, 0.024));
		ob = min(ob, sd_box(p - vec2(-0.39, 0.07), vec2(0.008, 0.07)));
		if (ob < d) {
			ton = mix(0.3, 0.8, step(0.0, p.x + (p.x < -0.42 ? 0.45 : 0.39)));
			ciz = 0.0;
		}
		d = min(d, ob);
	} else if (id == 1) {
		// Roma: iki katlı su kemeri + sütunlu tapınak
		float c = clamp(floor(p.x / 0.15 + 0.5), -3.0, 3.0);
		vec2 pr = vec2(p.x - c * 0.15, p.y);
		float wall = sd_box(p - vec2(0.0, 0.115), vec2(0.485, 0.115));
		float op = min(sd_box(pr - vec2(0.0, 0.05), vec2(0.052, 0.05)), sd_circle(pr - vec2(0.0, 0.10), 0.052));
		float c2 = floor(p.x / 0.075 + 0.5);
		vec2 p2 = vec2(p.x - c2 * 0.075, p.y - 0.165);
		float op2 = min(sd_box(p2 - vec2(0.0, 0.017), vec2(0.024, 0.017)), sd_circle(p2 - vec2(0.0, 0.034), 0.024));
		float cor = min(sd_box(p - vec2(0.0, 0.160), vec2(0.495, 0.0045)), sd_box(p - vec2(0.0, 0.234), vec2(0.495, 0.0055)));
		d = min(max(max(wall, -op), -op2), cor);
		ton = 0.40 + 0.35 * ic(cor, px) + 0.25 * step(0.0, pr.x) * ic(op - 0.010, px);
		ciz = 0.30 * ic(abs(fract(p.y * 40.0) - 0.5) / 40.0 - 0.0014, px);
		vec2 q = p - vec2(0.02, 0.24);
		float col_ = max(abs(fract((q.x + 0.15) / 0.05) - 0.5) * 0.05 - 0.0095, sd_box(q - vec2(0.0, 0.052), vec2(0.15, 0.040)));
		float tap = min(sd_box(q - vec2(0.0, 0.006), vec2(0.172, 0.006)), min(col_, sd_box(q - vec2(0.0, 0.098), vec2(0.165, 0.008))));
		float aln = sd_tri(q - vec2(0.0, 0.106), 0.172, 0.052);
		tap = min(tap, aln);
		float cella = sd_box(q - vec2(0.0, 0.052), vec2(0.130, 0.042));
		if (min(tap, cella) < d) {
			ton = tap < 0.0 ? 0.72 : 0.12;
			ciz = 0.6 * ic(abs(aln + 0.010) - 0.0014, px);
		}
		lit = 0.7 * ic(sd_box(q - vec2(0.0, 0.036), vec2(0.010, 0.026)), px) * step(0.0, tap);
		d = min(d, min(tap, cella));
	} else if (id == 2) {
		// Konstantiniyye: kaburgalı ana kubbe, kasnak pencereleri, yarım kubbeler, payandalar, dört minare
		float ax = abs(p.x);
		vec2 dc = p - vec2(0.0, 0.225);
		float body = sd_box(p - vec2(0.0, 0.085), vec2(0.30, 0.085));
		float pay = min(sd_box(vec2(ax - 0.205, p.y - 0.11), vec2(0.022, 0.11)), sd_box(vec2(ax - 0.305, p.y - 0.075), vec2(0.020, 0.075)));
		float dome = max(length(dc * vec2(1.0, 1.10)) - 0.165, -dc.y);
		float kas = sd_box(p - vec2(0.0, 0.205), vec2(0.172, 0.022));
		float semi = max(length(vec2(ax - 0.235, (p.y - 0.165) * 1.1)) - 0.085, -(p.y - 0.165));
		float govde = min(min(body, pay), min(min(dome, kas), semi));
		float mx = ax - (ax > 0.40 ? 0.455 : 0.350);
		float mh = ax > 0.40 ? 0.0 : 0.05;
		float mina = sd_box(vec2(mx, p.y - 0.23 - mh * 0.5), vec2(0.0100, 0.23 + mh * 0.5));
		mina = min(mina, sd_box(vec2(mx, p.y - 0.31 - mh), vec2(0.0175, 0.0060)));
		mina = min(mina, sd_box(vec2(mx, p.y - 0.40 - mh), vec2(0.0155, 0.0050)));
		mina = min(mina, sd_tri(vec2(mx, p.y - 0.46 - mh), 0.0135, 0.070));
		float alem = min(sd_box(p - vec2(0.0, 0.392), vec2(0.0022, 0.020)), sd_circle(p - vec2(0.0, 0.418), 0.0060));
		d = min(min(govde, mina), alem);
		// kubbede yuvarlaklık ve kaburga
		float kn = clamp(dc.x / 0.165, -1.0, 1.0);
		ton = 0.42 + 0.10 * step(0.0, p.x);
		if (dome < px) {
			ton = 0.42 + 0.42 * kn;
			ciz = 0.45 * ic(abs(fract(asin(kn) * 3.8 + 0.5) - 0.5) * 0.045 - 0.0012, px);
		} else if (semi < px) {
			ton = 0.42 + 0.35 * clamp((ax - 0.235) / 0.085 * sign(p.x), -1.0, 1.0);
		} else if (pay < px) {
			ton = 0.62;
		}
		if (mina < min(govde, 0.002)) {
			ton = 0.40 + 0.45 * step(0.0, mx * sign(p.x));
			ciz = 0.0;
		}
		vec2 kw = vec2(abs(fract(p.x / 0.024) - 0.5) * 0.024 - 0.0052, abs(p.y - 0.205) - 0.0125);
		lit = ic(max(max(kw.x, kw.y), abs(p.x) - 0.160), px) * 0.9;
		vec2 gw = vec2((fract(p.x / 0.040) - 0.5) * 0.040, p.y);
		float g1 = min(sd_box(gw - vec2(0.0, 0.118), vec2(0.0075, 0.012)), sd_circle(gw - vec2(0.0, 0.130), 0.0075));
		float g2 = min(sd_box(gw - vec2(0.0, 0.058), vec2(0.0090, 0.015)), sd_circle(gw - vec2(0.0, 0.073), 0.0090));
		lit = max(lit, ic(min(g1, g2), px) * step(body, -0.006) * step(0.0, pay) * (0.35 + 0.65 * step(0.4, hash11(floor(p.x / 0.040) + 3.0))));
	} else if (id == 3) {
		// 1453: iki kademe sur, tuğla kuşaklı kuleler, mazgal, bayrak, gedikte yangın
		float ax = abs(p.x);
		float wall = sd_box(p - vec2(0.0, 0.10), vec2(0.49, 0.10));
		float mer = sd_box(vec2((fract(p.x * 20.0) - 0.5) / 20.0, p.y - 0.2085), vec2(0.0145, 0.0125));
		mer = max(mer, ax - 0.488);
		float on_ = min(sd_box(p - vec2(0.0, 0.040), vec2(0.495, 0.040)), max(sd_box(vec2((fract(p.x * 26.0) - 0.5) / 26.0, p.y - 0.086), vec2(0.0110, 0.0080)), ax - 0.49));
		float tx = p.x - clamp(floor(p.x / 0.30 + 0.5), -1.0, 1.0) * 0.30;
		float th = ax < 0.15 ? 0.150 : 0.178;
		float tower = sd_box(vec2(tx, p.y - th), vec2(0.056, th));
		float tcap = sd_box(vec2(tx, p.y - 2.0 * th - 0.004), vec2(0.064, 0.009));
		float tmer = max(sd_box(vec2((fract(tx * 40.0) - 0.5) / 40.0, p.y - 2.0 * th - 0.021), vec2(0.0078, 0.0095)), abs(tx) - 0.063);
		float pole = sd_box(p - vec2(0.30, 0.46), vec2(0.0022, 0.075));
		vec2 fp = p - vec2(0.341, 0.508);
		fp.y += 0.008 * sin(fp.x * 70.0 - t * 4.0) * smoothstep(-0.04, 0.04, fp.x);
		float flag = sd_box(fp, vec2(0.040, 0.021));
		float kule = min(min(tower, tcap), tmer);
		d = min(min(min(wall, mer), on_), min(kule, min(pole, flag)));
		ton = 0.36;
		ciz = 0.25 * ic(abs(fract(p.y * 42.0) - 0.5) / 42.0 - 0.0013, px);
		if (kule < px) {
			ton = 0.42 + 0.50 * smoothstep(-0.05, 0.05, tx);
			ciz = 0.55 * ic(abs(fract(p.y * 13.0) - 0.5) / 13.0 - 0.0060, px);
		}
		if (on_ < px) {
			ton = 0.60;
		}
		if (min(pole, flag) < min(kule, 0.0)) {
			ton = 0.95;
			ciz = 0.0;
		}
		float slit = sd_box(vec2(tx, fract(p.y * 9.0) / 9.0 - 0.055), vec2(0.0050, 0.0140));
		lit = 0.85 * ic(slit, px) * step(tower, -0.004) * step(0.12, p.y) * step(0.45, hash21(vec2(floor(p.y * 9.0), floor(p.x / 0.30 + 0.5))));
		float br = p.y - 0.085 + 0.035 * vnoise(vec2(p.x * 60.0, 2.0)) + 3.0 * abs(p.x - 0.155);
		float fl = 0.75 + 0.25 * sin(t * 9.0 + p.x * 90.0) * sin(t * 5.3);
		lit = max(lit, ic(br * 0.4, px) * step(0.0, p.y) * fl);
	} else if (id == 4) {
		// Osmanlı kalyonu: gövde, lombar sırası, kıç aynası, üç direk, serenli yelkenler, çarmık halatları
		vec2 pg = rot2(0.03 * sin(t * 0.6)) * (p - vec2(0.0, 0.15)) + vec2(0.0, 0.15);
		float hull = max(length(vec2(pg.x * 0.82, pg.y - 0.40)) - 0.37, pg.y - 0.155 - 0.32 * pg.x * pg.x);
		float castle = sd_box(pg - vec2(0.275, 0.205), vec2(0.070, 0.045));
		float bow = sd_seg(pg, vec2(-0.34, 0.185), vec2(-0.47, 0.265)) - 0.0040;
		float tek = min(min(hull, castle), bow);
		float dir = 1.0;
		float yel = 1.0;
		float yt = 0.5;
		float hal = 1.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float mx = -0.19 + fi * 0.19;
			float top = 0.62 + 0.07 * sin(fi * 1.6);
			dir = min(dir, sd_box(pg - vec2(mx, 0.15 + 0.5 * (top - 0.15)), vec2(0.0042, 0.5 * (top - 0.15))));
			for (int j = 0; j < 3; j++) {
				float fj = float(j);
				float yy = top - 0.045 - fj * 0.125;
				float w = 0.040 + fj * 0.016;
				vec2 s = pg - vec2(mx, yy - 0.048);
				float kar = 0.016 * (1.0 - pow(s.y / 0.05, 2.0));
				float sw = w * (1.0 - 0.18 * (s.y / 0.05));
				float sd = sd_box(vec2(s.x + kar, s.y), vec2(sw, 0.046));
				if (sd < yel) {
					yel = sd;
					yt = 0.55 + 0.40 * (s.x + kar) / sw;
				}
				dir = min(dir, sd_box(pg - vec2(mx, yy), vec2(w + 0.012, 0.0030)));
			}
			hal = min(hal, min(sd_seg(pg, vec2(mx, top), vec2(mx - 0.085, 0.17)), sd_seg(pg, vec2(mx, top), vec2(mx + 0.085, 0.17))) - 0.0011);
		}
		float flag = sd_box(pg - vec2(0.225, 0.705 + 0.006 * sin(pg.x * 80.0 - t * 5.0)), vec2(0.030, 0.012));
		d = min(min(tek, dir), min(min(yel, hal), flag));
		ton = 0.35;
		if (yel < min(tek, px)) {
			ton = 0.55 + 0.45 * yt;
			ciz = 0.0;
		} else if (tek < px) {
			ton = 0.42 + 0.25 * step(0.0, pg.x - 0.2);
			ciz = 0.45 * ic(abs(fract((pg.y - 0.3 * pg.x * pg.x) * 34.0) - 0.5) / 34.0 - 0.0014, px);
		}
		vec2 lo = vec2((fract(pg.x * 15.0) - 0.5) / 15.0, pg.y - 0.105 - 0.3 * pg.x * pg.x);
		lit = 0.7 * ic(sd_box(lo, vec2(0.0085, 0.0075)), px) * step(hull, -0.012);
		vec2 kw = vec2((fract(pg.x * 34.0) - 0.5) / 34.0, pg.y - 0.212);
		lit = max(lit, ic(sd_box(kw, vec2(0.0070, 0.0120)), px) * step(castle, -0.012));
	} else if (id == 5) {
		// 1970'ler İstanbul: üç apartman, balkon sıraları, çamaşır, su deposu, TRT anteni
		float b1 = sd_box(p - vec2(-0.20, 0.205), vec2(0.115, 0.205));
		float b2 = sd_box(p - vec2(0.055, 0.150), vec2(0.125, 0.150));
		float b3 = sd_box(p - vec2(0.315, 0.180), vec2(0.120, 0.180));
		float body = min(b1, min(b2, b3));
		float tank = min(sd_box(p - vec2(-0.255, 0.432), vec2(0.030, 0.018)), sd_box(p - vec2(-0.255, 0.412), vec2(0.022, 0.006)));
		tank = min(tank, sd_box(p - vec2(0.36, 0.375), vec2(0.024, 0.016)));
		float ant = sd_box(p - vec2(-0.155, 0.505), vec2(0.0026, 0.098));
		for (int i = 0; i < 5; i++) {
			ant = min(ant, sd_box(p - vec2(-0.155, 0.520 + float(i) * 0.018), vec2(0.040 - float(i) * 0.005, 0.0018)));
		}
		float led = sd_circle(p - vec2(-0.155, 0.608), 0.0062);
		float ky = (fract(p.y * 18.0) - 0.5) / 18.0;
		float bal = max(sd_box(vec2(p.x + 0.20, ky + 0.012), vec2(0.126, 0.0042)), abs(p.y - 0.205) - 0.190);
		bal = min(bal, max(sd_box(vec2(p.x - 0.315, ky + 0.012), vec2(0.130, 0.0042)), abs(p.y - 0.180) - 0.165));
		d = min(min(body, tank), min(min(ant, led), bal));
		ton = b1 < px ? 0.52 : (b3 < px ? 0.68 : 0.34);
		ton += 0.22 * ic(bal, px);
		ciz = 0.35 * ic(abs(ky + 0.006) - 0.0012, px) * step(bal * -1.0, 0.0);
		lit = win_grid(p + vec2(0.004, -0.012), vec2(30.0, 18.0), 1.0, t, px) * step(body, -0.010) * step(0.0, bal);
		lit = max(lit, step(0.0, sin(t * 3.0)) * ic(led, px));
	} else if (id == 6) {
		// Modern siluet: önde ve arkada iki sıra kule, cam cephe çizgileri, gözlem kulesi, vinç
		float ci = clamp(floor((p.x + 0.5) * 8.0), 0.0, 7.0);
		float cx = (ci + 0.5) / 8.0 - 0.5;
		float hh = 0.10 + 0.19 * hash11(ci * 7.31 + 3.0);
		float tw = sd_box(vec2(p.x - cx, p.y - hh), vec2(0.052, hh));
		float ck = clamp(floor((p.x + 0.44) * 7.0), 0.0, 6.0);
		float kx = (ck + 0.5) / 7.0 - 0.44;
		float kh = 0.17 + 0.15 * hash11(ck * 3.7 + 11.0);
		float ark = sd_box(vec2(p.x - kx, p.y - kh), vec2(0.038, kh));
		float igne = min(sd_box(p - vec2(-0.083, 0.40), vec2(0.0055, 0.24)), sd_box(p - vec2(-0.083, 0.505), vec2(0.026, 0.0085)));
		igne = min(igne, sd_tri(p - vec2(-0.083, 0.64), 0.0040, 0.075));
		float vin = min(sd_box(p - vec2(0.30, 0.45), vec2(0.0028, 0.11)), sd_box(p - vec2(0.33, 0.545), vec2(0.095, 0.0028)));
		vin = min(vin, sd_seg(p, vec2(0.30, 0.572), vec2(0.42, 0.546)) - 0.0010);
		d = min(min(tw, ark), min(igne, vin));
		if (tw < px) {
			ton = 0.35 + 0.45 * smoothstep(0.018, 0.022, p.x - cx);
			ciz = 0.30 * ic(abs(fract(p.y * 60.0) - 0.5) / 60.0 - 0.0010, px);
			lit = win_grid(vec2(p.x - cx, p.y), vec2(62.0, 60.0), 2.0 + ci, t, px) * step(tw, -0.006);
		} else {
			ton = 0.75;
			lit = 0.6 * win_grid(vec2(p.x - kx, p.y), vec2(66.0, 52.0), 12.0 + ck, t, px) * step(ark, -0.006);
			lit = max(lit, ic(sd_box(p - vec2(-0.083, 0.505), vec2(0.022, 0.0022)), px));
		}
	} else {
		// Roket: üç kademeli gövde, bantlar, kanatçıklar, kafes kule, dumanlı alev
		float body = sd_box(p - vec2(0.0, 0.245), vec2(0.036, 0.145));
		float ust_ = sd_box(p - vec2(0.0, 0.425), vec2(0.024, 0.040));
		float gec = sd_tri(p - vec2(0.0, 0.390), 0.036, 0.055);
		float nose = sd_tri(p - vec2(0.0, 0.465), 0.024, 0.075);
		float yan = min(sd_box(vec2(abs(p.x) - 0.052, p.y - 0.185), vec2(0.014, 0.085)), sd_tri(vec2(abs(p.x) - 0.052, p.y - 0.270), 0.014, 0.034));
		float finr = max(sd_tri(vec2(p.x, p.y - 0.085), 0.105, 0.105), -(p.y - 0.085));
		float govde = min(min(body, ust_), min(min(gec, nose), min(yan, finr)));
		vec2 g = p - vec2(-0.165, 0.27);
		float kaf = max(abs(abs(g.x) - 0.024) - 0.0028, abs(g.y) - 0.27);
		vec2 gg = vec2(g.x, (fract(g.y * 18.0) - 0.5) / 18.0);
		kaf = min(kaf, max(min(sd_seg(gg, vec2(-0.024, -0.027), vec2(0.024, 0.027)) - 0.0014, abs(gg.y) - 0.0014), max(abs(g.x) - 0.024, abs(g.y) - 0.27)));
		kaf = min(kaf, min(sd_box(p - vec2(-0.085, 0.36), vec2(0.056, 0.0035)), sd_box(p - vec2(-0.085, 0.22), vec2(0.050, 0.0035))));
		float flame = sd_tri(vec2(p.x, -(p.y - 0.085)), 0.030 + 0.004 * sin(t * 30.0), 0.085 + 0.02 * sin(t * 23.0));
		d = min(min(govde, kaf), flame);
		ton = govde < px ? 0.62 + 0.38 * clamp(p.x / 0.036, -1.0, 1.0) : 0.55;
		ciz = 0.8 * step(govde, px) * max(ic(abs(p.y - 0.30) - 0.006, px), ic(abs(p.y - 0.185) - 0.003, px));
		lit = max(ic(flame, px), ic(sd_circle(p - vec2(0.0, 0.425), 0.0085), px));
	}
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
	c += sky_h * exp(-abs(h) * 7.0) * 0.45;

	// aurora şeridi
	float ab = 0.42 + 0.08 * sin(Ls.x * 2.3 + t * 0.05) + 0.03 * sin(Ls.x * 6.0 - t * 0.1);
	float ad = (h - ab) * 9.0;
	float aur = exp(-ad * ad);
	vec3 ac = mix(river_color.rgb, sky_h, 0.5 + 0.5 * sin(Ls.x * 1.7 + t * 0.04));
	c += ac * aur * 0.22 * (0.6 + 0.4 * sin(Ls.x * 13.0 + t * 0.3));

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
	vec2 ck = Ls - vec2(0.55, 0.38);
	float r = length(ck);
	float R = 0.26;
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
	c += clk * (disc * 0.10 + ring * 0.42 + tick * 0.45 + (hand_m + hand_h) * 0.45);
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
	float W = 0.9;
	float aa = max((fwidth(L.x) + fwidth(L.y)) / W, 0.0001);
	vec2 pp = vec2(L.x / W + t * 0.004, (L.y - 0.10) / W);
	float cid = floor(pp.x + 0.5);
	float h = hash11(cid * 5.7 + 1.3);
	if (h < 0.5) {
		return col;
	}
	vec2 p = vec2(pp.x - cid, pp.y);
	p.x -= (hash11(cid * 2.3 + 9.0) - 0.5) * 0.3;
	p.y -= 0.12 + 0.35 * hash11(cid * 2.9 + 7.0) + 0.02 * sin(t * 0.3 + cid * 2.0);
	float main_b = sd_box(p, vec2(0.15, 0.10));
	float tier = sd_box(p - vec2(0.0, 0.15), vec2(0.09, 0.05));
	float roof = sd_tri(p - vec2(0.0, 0.20), 0.10, 0.07);
	float rock = sd_tri(vec2(p.x, -p.y - 0.10), 0.14, 0.14);
	float d = min(min(main_b, tier), min(roof, rock));
	float mask = 1.0 - smoothstep(-aa, aa, d);
	if (mask < 0.003) {
		return col;
	}
	float lit = win_grid(p, vec2(46.0, 40.0), cid, t, aa) * step(main_b, -0.008);
	lit = max(lit, ic(abs(length(p - vec2(0.0, 0.15)) - 0.024) - 0.004, aa));
	vec3 s = silhouette_color.rgb * 1.2 + river_color.rgb * 0.12;
	s = mix(s, window_light.rgb * 1.4, clamp(lit, 0.0, 1.0));
	s = mix(s, haze_col, 0.42);
	return mix(col, s, mask);
}

// =============================================================================
// Katman: çağ şeridi (tarih nehri; hücre başına bir çağ, sırayla, soldan sağa tekrar)
// =============================================================================
vec3 era_strip(vec3 col, vec2 L, float W, float base, float scroll, float id_off, float haze_amt, vec3 haze_col, float t, bool allow_focus) {
	float aa = max((fwidth(L.x) + fwidth(L.y)) / W * 0.75, 0.0001);
	vec2 pp = vec2(L.x / W + scroll, (L.y - base) / W);
	float cid = floor(pp.x + 0.5);
	vec2 p = vec2(pp.x - cid, pp.y);
	float hh = hash11(cid + id_off * 3.1);
	p.y -= 0.05 * sin(t * 0.35 + cid * 1.9 + hh * 6.0);   // yüzen adalar hafifçe süzülür
	int id = int(mod(cid + id_off, 8.0));
	float d;
	float lit;
	float ton;
	float ciz;
	era_shape(id, p, t, aa, d, lit, ton, ciz);
	// yüzen ada: katmanlı kaya, sağ yüzü aydınlık
	float rock = sd_tri(vec2(p.x, -p.y), 0.47, 0.27) + 0.014 * (vnoise(vec2(p.x * 26.0 + cid * 7.0, p.y * 14.0)) - 0.5) + 0.010 * sin(p.x * 17.0 - cid);
	bool kaya = rock < d;
	if (kaya) {
		// düşey çatlaklı kaya: köşeli düzlemler, sağa bakanı aydınlık
		float kr = vnoise(vec2(p.x * 9.0 + cid * 5.0, p.y * 6.0));
		float dz = p.x * 13.0 + 1.6 * kr + p.y * 5.0;
		ton = 0.16 + 0.24 * fract(dz) + 0.10 * hash11(floor(dz) + cid) + 0.22 * smoothstep(-0.1, 0.35, p.x);
		ciz = 0.35 * ic(abs(fract(p.y * 21.0 + 0.6 * kr) - 0.5) / 21.0 - 0.0016, aa);
		ton += 0.5 * ic(-p.y - 0.012, aa);
		lit = 0.0;
	}
	float dm = min(d, rock);
	float mask = ic(dm, aa);

	vec3 ec = era_color(id);
	float foc = 0.0;
	if (allow_focus && id == focus_era) {
		foc = era_focus;
	}
	if (foc > 0.001) {
		float halo = exp(-max(dm, 0.0) * 6.0) * foc;
		float aura = exp(-length(p - vec2(0.0, 0.2)) * 2.5) * (1.0 - smoothstep(0.3, 0.5, abs(p.x))) * foc;
		col += ec * (halo * 0.5 * (1.0 - mask) + aura * 0.22);
	}
	if (mask > 0.002) {
		vec3 golge = mix(silhouette_color.rgb * 1.5, sky_mid.rgb * 0.62, 0.45);
		vec3 sil = mix(golge, mix(sky_horizon.rgb, ec, 0.45) * 0.62, clamp(ton, 0.0, 1.0) * 0.85);
		sil *= 1.0 - ciz * 0.55;
		sil += river_color.rgb * 0.10 * (1.0 - smoothstep(-0.30, 0.0, p.y));
		float rim = 1.0 - smoothstep(0.002, 0.007, -dm);
		sil += sky_horizon.rgb * rim * 0.22;
		sil = mix(sil, ec * 1.1, foc * 0.55 * (0.5 + 0.5 * rim));
		vec3 wc = window_light.rgb;
		if (id == 3) {
			wc = vec3(1.0, 0.45, 0.12);
		} else if (id >= 6) {
			wc = river_color.rgb * 1.2 + vec3(0.2);
		}
		sil = mix(sil, wc * 1.6, clamp(lit, 0.0, 1.0));
		sil = mix(sil, haze_col, haze_amt);
		col = mix(col, sil, mask);
	}
	return col;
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

vec3 shade_gear(vec3 col, float d, vec2 p, float R, float aa) {
	float mask = ic(d, aa);
	if (mask < 0.003) {
		return col;
	}
	float r = length(p);
	vec2 n = p / max(r, 0.0001);
	float isk = dot(n, vec2(0.62, 0.78));
	float pah = ic(-d - 0.011, aa);                       // kenarda ince parlak pah
	float ic_ = ic(-d - 0.015, aa) - pah;                 // pahın hemen içinde koyu yiv
	float tur = 0.5 + 0.5 * sin(r / R * 150.0);
	vec3 pr = brass_color.rgb;
	vec3 g = pr * (0.20 + 0.10 * isk + 0.035 * tur);
	g += pr * ic(abs(r - 0.865 * R) - 0.0035, aa) * 0.16;
	g = mix(g, pr * (0.38 + 0.62 * max(isk, 0.0)) + sky_horizon.rgb * 0.18 * max(-n.y, 0.0), pah);
	g *= 1.0 - 0.45 * ic_;
	return mix(col, g, mask);
}

vec3 gear_layer(vec3 col, vec2 L, float t) {
	float aa = max((fwidth(L.x) + fwidth(L.y)) * 0.9, 0.0001);
	// G1 + G2: birbirine geçmiş (karşıt yönde döner)
	vec2 c1 = vec2(-0.80, -0.42) + 0.015 * vec2(sin(t * 0.07), cos(t * 0.05));
	float R1 = 0.55;
	float n1 = 20.0;
	float r1 = t * 0.045;
	col = shade_gear(col, gear_sdf(L - c1, R1, n1, r1), L - c1, R1, aa);
	float th = 1.2;
	float R2 = 0.30;
	float n2 = 11.0;
	vec2 c2 = c1 + (R1 + R2) * 0.96 * vec2(cos(th), sin(th));
	float r2 = -n1 * (th + r1) / n2 - th - PI;
	col = shade_gear(col, gear_sdf(L - c2, R2, n2, r2), L - c2, R2, aa);
	// G3: sağ üstte bağımsız dev dişli
	vec2 c3 = vec2(0.85, 0.55) + 0.015 * vec2(cos(t * 0.06), sin(t * 0.08));
	float R3 = 0.42;
	col = shade_gear(col, gear_sdf(L - c3, R3, 16.0, -t * 0.04), L - c3, R3, aa);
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
			float core = exp(-dd * dd * 9000.0);
			float glow = exp(-dd * dd * 350.0) * 0.25;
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
	col = era_strip(col, L4, 0.34, 0.06, t * 0.014, 3.0, 0.52, haze, t, false);
	col = mix(col, haze, 0.42 * exp(-pow((L4.y + 0.02) * 5.0, 2.0)));
	// 5) ana çağ şeridi
	col = era_strip(col, layer_uv(qs, ro, 6.0 * pd), 0.62, -0.13, t * 0.022, 0.0, 0.07, haze, t, true);
	// 6) dişliler, 7) takvim yaprakları, 8) meteorlar
	col = gear_layer(col, layer_uv(qs, ro, 2.2 * pd), t);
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
	vec2 rc = q - (reflect_pos - ro.xy * 0.7);
	vec2 rce = rc * vec2(1.3, 2.2);
	float lamp = exp(-dot(rce, rce) * 18.0);
	float band = 1.0 - smoothstep(0.0, 0.10, abs(q.x * 0.8 + q.y + 0.1 - ro.x * 0.4));
	col += glass_tint.rgb * (lamp * 0.38 + band * 0.07) * reflection_strength * (0.5 + fres * 2.0);

	col *= 1.0 - vig * vignette_strength;
	ALBEDO = max(col, vec3(0.0));
}
