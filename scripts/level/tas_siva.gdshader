shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Moloz taş duvar (sıra sıra, her taşı ayrı boy ve tonda, derzi içeride) ve istenirse üstünde yer yer dökülmüş sıva.
// kule_m.z > 0: yuvarlak kule (x, z merkez; z yarıçap), taş sırası çevreyi dolanır.
uniform vec3 renk : source_color = vec3(0.78, 0.72, 0.62);
uniform vec3 siva_renk : source_color = vec3(0.86, 0.78, 0.66);
uniform float siva_var = 0.0;
uniform float dokuk = 0.0;
uniform float siva_esik = 0.41;      // sıvanın döküldüğü eşik (büyüdükçe daha az taş görünür)
uniform vec3 kule_m = vec3(0.0);
uniform float ts_tohum = 0.0;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 ts_wp;
varying vec3 ts_wn;
void vertex() { ts_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; ts_wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }

float ts_h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ts_n(vec2 p) { return texture(doku, p).g - 0.68; }

// x: taş yüksekliği (0 derz, 1 yüz), y: taşın sayısı, z: ikinci sayı
vec3 ts_orgu(vec2 p) {
	p += vec2(ts_n(p * 0.83), ts_n(p * 0.79 + 0.4)) * 0.10;
	p.y += 0.022 * sin(p.x * 1.1 + 2.0 * ts_tohum);
	const float SB = 0.205;
	float r = floor(p.y / SB);
	float fy = (p.y / SB - r) * SB;
	float en = mix(0.23, 0.47, ts_h(vec2(r, 3.0 + ts_tohum)));
	float x = p.x / en + ts_h(vec2(r, 7.0)) * 9.0;
	float c = floor(x);
	float j0 = (ts_h(vec2(c, r)) - 0.5) * 0.62;
	float j1 = (ts_h(vec2(c + 1.0, r)) - 0.5) * 0.62;
	if (x < c + j0) { c -= 1.0; } else if (x > c + 1.0 + j1) { c += 1.0; }
	float a = c + (ts_h(vec2(c, r)) - 0.5) * 0.62;
	float b = c + 1.0 + (ts_h(vec2(c + 1.0, r)) - 0.5) * 0.62;
	vec2 d = vec2(min(x - a, b - x) * en, min(fy, SB - fy));
	vec2 q = max(vec2(0.045) - d, vec2(0.0));
	float m = 0.045 - length(q);
	return vec3(smoothstep(0.005, 0.026, m), ts_h(vec2(c + 0.5, r * 1.7)), ts_h(vec2(r + 4.0, c * 1.3)));
}

// sıvanın kalktığı yer: 1 sıva, 0 çıplak taş
float ts_siva(vec2 p) {
	float n = ts_n(p * 0.16 + ts_tohum * 0.37) * 1.5 + ts_n(p * 0.71 + 0.2) * 0.36 + ts_n(p * 2.9) * 0.09;
	n += 0.10 * smoothstep(2.2, 0.0, p.y) + dokuk;
	return 1.0 - smoothstep(siva_esik, siva_esik + 0.012, n);
}

float ts_yuk(vec2 p) {
	vec3 o = ts_orgu(p);
	float y = o.x * (0.75 + 0.35 * o.z) + ts_n(p * 2.3) * 0.7;
	if (siva_var > 0.5) { y = mix(y, 1.9 + ts_n(p * 1.3) * 0.6, ts_siva(p)); }
	return y;
}

void fragment() {
	vec3 n = normalize(ts_wn);
	vec3 a = abs(n);
	vec3 tx;
	vec3 ty = vec3(0.0, 1.0, 0.0);
	vec2 p;
	if (a.y > 0.6) { tx = vec3(1.0, 0.0, 0.0); ty = vec3(0.0, 0.0, 1.0); p = ts_wp.xz; }
	else {
		tx = normalize(cross(vec3(0.0, 1.0, 0.0), n));
		p = vec2(dot(ts_wp, tx), ts_wp.y);
		if (kule_m.z > 0.0) { p.x = atan(ts_wp.x - kule_m.x, ts_wp.z - kule_m.y) * kule_m.z; }
	}
	float ayak = length(fwidth(ts_wp));
	float yakin = clamp(1.25 - ayak * 16.0, 0.0, 1.0);      // uzakta derz titremesin
	vec3 o = ts_orgu(p);
	float sv = siva_var > 0.5 ? ts_siva(p) : 0.0;
	// taş: gri, boz, pembemsi; her taş ayrı ton
	vec3 t = renk * mix(0.72, 1.16, o.y) * mix(vec3(0.93, 0.98, 1.05), vec3(1.10, 0.97, 0.82), o.z);
	t *= 1.0 + ts_n(p * 2.3) * 0.75 + ts_n(p * 6.1 + 0.3) * 0.35;
	vec3 derz = renk * vec3(0.80, 0.77, 0.72) * (1.0 + ts_n(p * 5.0) * 0.5);
	vec3 r = mix(derz, t, mix(0.82, o.x, yakin));
	// iskele delikleri
	if (siva_var < 0.5 && a.y < 0.6) {
		vec2 g = vec2(p.x / 2.15 + 0.5 * mod(floor(p.y / 1.53), 2.0), p.y / 1.53);
		vec2 gd = abs(fract(g) - 0.5) * vec2(2.15, 1.53);
		float del = (1.0 - smoothstep(0.055, 0.070, max(gd.x, gd.y))) * step(1.6, p.y) * step(0.25, ts_h(floor(g)));
		r *= 1.0 - 0.82 * del;
	}
	if (siva_var > 0.5) {
		vec3 s = siva_renk * (1.0 + ts_n(p * 0.045 + ts_tohum) * 0.9 + ts_n(p * 0.9) * 0.22 + ts_n(p * 5.0) * 0.16);
		// yama: sonradan çekilmiş, tonu tutmayan parça
		float ym = smoothstep(0.075, 0.095, ts_n(p * 0.11 + 0.61 + ts_tohum));
		s = mix(s, s * vec3(1.06, 1.05, 1.03), ym);
		// kılcal çatlak
		float ct = abs(ts_n(p * 0.27 + 0.15) - 0.01);
		s *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.0045, ct)) * smoothstep(0.0, 0.05, ts_n(p * 0.09 + 0.8)) * yakin;
		r = mix(mix(r, s, 0.30) * 0.94, s, sv);      // dökük yer keskin kara leke değil: üstünde ince sıva kalıntısı
	}
	if (a.y < 0.6) {
		// ince yağmur izi (altı kısa, seyrek), dipte çamur sıçraması ve yosun
		float iz = max(0.0, ts_n(vec2(p.x * 0.62 + ts_n(p * 0.2) * 0.10, p.y * 0.055)) - 0.02);
		r *= 1.0 - clamp(iz * 2.4, 0.0, 0.26) * smoothstep(-0.05, 0.08, ts_n(p * vec2(0.07, 0.05) + 0.37));
		float dip = smoothstep(1.35 + ts_n(p * 0.31) * 4.0, 0.0, p.y);
		r = mix(r, r * vec3(0.66, 0.62, 0.52), dip * 0.75);
		float yos = smoothstep(0.02, 0.12, ts_n(p * 0.52 + 0.7)) * smoothstep(2.6, 0.0, p.y);
		r = mix(r, r * vec3(0.62, 0.74, 0.44), yos * 0.55);
	}
	// kabartı
	float e = max(0.007, ayak * 0.7);
	float h0 = ts_yuk(p);
	float hx = ts_yuk(p + vec2(e, 0.0)) - h0;
	float hy = ts_yuk(p + vec2(0.0, e)) - h0;
	vec3 bn = normalize(n - (tx * hx + ty * hy) * (0.0115 / e) * yakin);
	NORMAL = normalize((VIEW_MATRIX * vec4(bn, 0.0)).xyz);
	ALBEDO = clamp(r, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
}
