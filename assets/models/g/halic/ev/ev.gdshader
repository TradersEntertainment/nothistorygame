shader_type spatial;
// P4 evlerinin uzak kademeleri (k1, k2). Köşe verisi kitin sözleşmesi: CUSTOM0.x = katman 5 bit · palet 7 · nem 6 · gevşeklik 6; COLOR = gök payı, yer payı, kir, ton; UV2 = uzak sayfa.
// Işık öbür Haliç parçalarıyla aynı (is_l, T, Ti, poz, son). INSTANCE_CUSTOM: x ton, yzw sıva boyası (0: boyasız).
render_mode ambient_light_disabled, cull_back;
uniform float gunes_kat = 1.0;
uniform sampler2DArray katman_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray katman_nrk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D uzak_renk : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D uzak_nrk : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D palet : filter_nearest, repeat_disable;
uniform vec3 gok_ust = vec3(0.37, 0.49, 0.71);
uniform vec3 gok_ufuk = vec3(0.54, 0.56, 0.59);
uniform vec3 yer_sekme = vec3(0.37, 0.32, 0.25);
uniform float poz = 0.92;
uniform float son = 1.0;
uniform float golgeli = 1.0;
uniform float alb = 0.56;
varying vec3 is_l;
varying vec3 al_l;
varying flat float kat;
varying flat vec3 boya;
varying float nem;
varying vec4 oz;
varying vec3 ny;
varying vec3 dp;
varying vec3 lp;                  // evin kendi ekseni: x cephe boyu, z derinlik (m)
varying vec3 ly;
vec3 dog(vec3 c) { c = max(c, vec3(0.0)); return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); return mix(12.92 * e, 1.055 * pow(e, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), e)); }
vec3 T(vec3 x) { x *= poz; if (son > 0.5) { return cik(x); } vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) {
	if (son > 0.5) { return dog(y) / poz; }
	vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333;
	vec3 a = 0.88 * (f - 1.0);
	vec3 b = 0.6 * f - 0.06;
	return (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a) / poz;
}
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float gr(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	int k0 = int(CUSTOM0.x + 0.5);
	kat = float(k0 & 31);
	boya = texelFetch(palet, ivec2((k0 >> 5) & 127, 0), 0).rgb;
	nem = float((k0 >> 12) & 63) / 63.0;
	oz = INSTANCE_CUSTOM;
	float sac_ = oz.x >= 2.0 ? 5.35 : 2.75, eg_ = floor(fract(mod(oz.x, 2.0) * 5.17) * 3.0);      // damın eğimi evden eve: basık, olduğu gibi, dik (halic3d.gd _dam_y ile aynı)
	if (VERTEX.y > sac_) { VERTEX.y = sac_ + (VERTEX.y - sac_) * (eg_ < 0.5 ? 0.72 : (eg_ < 1.5 ? 1.0 : 1.34)); }
	lp = VERTEX;
	ly = NORMAL;
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ny = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	bool uz = kat > 30.5;
	vec2 uv = uz ? UV2 : UV;
	vec2 u1 = dFdx(uv), u2 = dFdy(uv);
	vec3 a = uz ? textureGrad(uzak_renk, uv, u1, u2).rgb : textureGrad(katman_renk, vec3(uv, kat), u1, u2).rgb;
	vec4 q = uz ? textureGrad(uzak_nrk, uv, u1, u2) : textureGrad(katman_nrk, vec3(uv, kat), u1, u2);
	float ikk = step(1.5, oz.x), ox = oz.x - 2.0 * ikk;      // iki katlı evin rastgele sayısına 2 eklenir (halic3d.gd)
	a *= boya * (0.80 + 0.40 * COLOR.a) * (0.90 + 0.20 * ox);
	// sıva boyası: yalnız açık, az doygun yüz (kiremit, tuğla, ahşap değil)
	float en = max(a.r, max(a.g, a.b)), az = min(a.r, min(a.g, a.b));
	float siva = smoothstep(0.42, 0.60, en) * (1.0 - smoothstep(0.26, 0.42, (en - az) / max(en, 1e-3))) * step(0.1, oz.y) * (1.0 - smoothstep(0.55, 0.8, ny.y));
	float bad = step(0.62, fract(ox * 29.3 + 0.17));      // her üç evden biri yeni badanalı: kireç beyazı
	a = mix(a, mix(a * oz.yzw * 1.12, vec3(0.93, 0.90, 0.83), 0.75 * bad), siva);
	// sıranın ucundaki yan duvar: yarım metrelik moloz taşı ve onun üstünde cetvelle başlayan düz üçgen maket gibi okunuyordu. Taş küçülür, üstünde evden eve
	// değişen, yer yer dökülmüş sıva; ahşap çerçeveli küçük pencereler, tavan arası deliği.
	bool duv = uz ? (uv.x < 0.376 && uv.y > 0.25 && uv.y < 0.752) || (uv.x > 0.374 && uv.x < 0.751 && uv.y < 0.5) : kat < 0.5 || (kat > 2.5 && kat < 4.5) || (kat > 5.5 && kat < 6.5) || (kat > 7.5 && kat < 9.5);
	bool yz = abs(ly.x) > 0.93;      // ön ve arka yüzde yalnız moloz taşı değişir: kapısı, penceresi modelde
	if (duv && (yz ? abs(lp.x) > 1.85 : uz && uv.x < 0.376 && uv.y > 0.5 && abs(ly.z) > 0.93)) {
		vec2 r = vec2(yz ? lp.z * sign(lp.x) : lp.x + 20.0, lp.y), c = r / vec2(9.0, 1.5) * 0.5 + ox * 7.0, bo = vec2(0.366, 0.236);
		vec2 tu = vec2(0.0045, 0.507) + abs(fract(c) * 2.0 - 1.0) * bo, t1 = dFdx(r) / vec2(9.0, 1.5) * bo * 0.6, t2 = dFdy(r) / vec2(9.0, 1.5) * bo * 0.6;
		vec3 tas = textureGrad(uzak_renk, tu, t1, t2).rgb * (0.94 + 0.16 * gr(r * 0.7 + 3.0));
		float hv = fract(ox * 13.7 + 0.31 * step(0.0, yz ? lp.x : 1.0)), n1 = gr(r * 0.75 + hv * 40.0) * 0.62 + gr(r * 2.6 + hv * 17.0) * 0.38;
		float ort = bad > 0.5 ? 0.95 : hv < 0.40 ? 0.86 : (hv < 0.78 ? 0.56 : 0.26);      // sıvanın kapladığı pay
		float p = smoothstep(-0.035, 0.035, n1 + (ort - 0.5) * 0.75 - 0.5 + 0.10 * smoothstep(0.9, 0.0, r.y) * -1.0);
		vec3 sv = vec3(0.70, 0.655, 0.575) * mix(vec3(1.0), oz.yzw, step(0.1, oz.y)) * (0.90 + 0.20 * gr(r * vec2(1.3, 0.6) + 9.0));
		sv = mix(sv, vec3(0.95, 0.92, 0.85) * (0.92 + 0.12 * gr(r * vec2(1.3, 0.6) + 9.0)), 0.85 * bad);
		sv *= mix(vec3(1.0), vec3(0.74, 0.70, 0.62), smoothstep(0.75, 0.05, r.y + 0.35 * (n1 - 0.5)));      // yerden sıçrayan çamur
		a = mix(tas, sv, p) * (1.0 - 0.22 * 4.0 * p * (1.0 - p));
		q = mix(vec4(0.5, 0.5, q.b, 0.92), textureGrad(uzak_nrk, tu, t1, t2), 0.55 * (1.0 - p));
		vec2 e = fwidth(r) * 0.6 + 0.004;
		for (int i = 0; i < (yz ? 5 : 0); i++) {
			bool cat = i == 4; if (!cat && i > 1 && ikk < 0.5) { continue; }
			float hp = fract(sin(ox * 91.7 + float(i) * 12.9898 + 5.0 * step(0.0, lp.x)) * 437.585); if (!cat && hp < 0.22) { continue; }
			vec2 m = cat ? vec2(0.12 * (hp - 0.5), mix(3.42, 6.02, ikk)) : vec2((i % 2 == 0 ? -1.55 : 1.55) + 0.5 * (hp - 0.6), i > 1 ? 4.20 : 1.62), y = cat ? vec2(0.13, 0.20) : vec2(0.30, 0.42), k = abs(r - m);
			vec2 ic = smoothstep(y + e, y - e, k), dc = smoothstep(y + 0.075 + e, y + 0.075 - e, k);
			vec3 ah = vec3(0.40, 0.31, 0.23) * (0.8 + 0.4 * hp);
			a = mix(a, ah, dc.x * dc.y); q.a = mix(q.a, 1.0, dc.x * dc.y);
			a = mix(a, vec3(0.105, 0.085, 0.068) * (1.0 + 0.9 * smoothstep(0.2, -0.4, r.y - m.y)), ic.x * ic.y);
			if (!cat && hp > 0.45) {      // açık kepenkler
				vec2 kk = vec2(abs(k.x - y.x - 0.075 - 0.15), k.y), kp = smoothstep(vec2(0.145, y.y + 0.02) + e, vec2(0.145, y.y + 0.02) - e, kk);
				a = mix(a, mix(vec3(0.44, 0.35, 0.25), vec3(0.33, 0.37, 0.30), step(0.72, hp)) * (0.86 + 0.28 * step(0.5, fract(r.x / 0.10))), kp.x * kp.y);
			}
			if (!cat) { a *= 1.0 - 0.30 * smoothstep(y.x + 0.12, y.x, k.x) * smoothstep(0.16, 0.0, m.y - y.y - 0.075 - r.y) * step(r.y, m.y - y.y - 0.075); }      // denizliğin altındaki is ve su izi
		}
	}
	float mk = gr(dp.xz * 0.9 + dp.y * 0.7) * 0.6 + gr(vec2(dp.x + dp.z, dp.y) * 2.3) * 0.4;
	float kr = clamp(COLOR.b * (1.05 + 0.9 * (1.0 - q.a)) + 0.10 * (mk - 0.5), 0.0, 1.0);
	a = mix(a, a * vec3(0.42, 0.36, 0.30), kr);
	a = mix(a, a * vec3(0.62, 0.66, 0.52), nem);
	a *= 0.93 + 0.14 * mk;
	// çatı: sıra sıra ton (uzakta kiremit alanı düz levha okunmasın)
	float cati = smoothstep(0.30, 0.55, ny.y) * smoothstep(0.05, 0.14, a.r - a.b);
	a *= mix(vec3(1.0), vec3(0.98, 0.90, 0.84) * (0.80 + 0.40 * gr(dp.xz * 1.7)), cati);
	// evden eve üç dam: yeni pişmiş kiremit, güneşte solmuş toprak rengi, yaşlı ve yosunlu koyu kahve; her damda yer yer öbür tondan yama ve yosun
	float dt = fract(ox * 7.13 + 0.21), pa = dot(a, vec3(0.36, 0.50, 0.14));
	vec3 solmus = pa * vec3(2.15, 1.66, 1.18), yasli = pa * vec3(1.56, 1.30, 1.02), taze = pa * vec3(2.05, 1.12, 0.74);
	float ym = smoothstep(0.52, 0.70, gr(dp.xz * 0.55 + ox * 40.0) * 0.6 + gr(dp.xz * 1.9 + 7.0) * 0.4);
	vec3 dam = dt < 0.38 ? mix(taze, solmus, 0.45 * ym) : (dt < 0.72 ? mix(solmus, taze, 0.30 * ym) : mix(yasli, taze, 0.22 * ym));
	dam = mix(dam, pa * vec3(0.92, 1.04, 0.62), (dt > 0.72 ? 0.55 : 0.25) * smoothstep(0.50, 0.72, gr(dp.xz * 0.8 + 19.0) * 0.55 + gr(dp.xz * 2.7 + ox * 9.0) * 0.45));
	// kiremit sıraları: oluklar damın eğiminden aşağı, her sıra bir alttakine gölge düşürür; uzaklaştıkça söner
	vec2 kt = vec2(lp.x / 0.27, abs(lp.z) / 0.46), kw = fwidth(vec2(lp.x / 0.27, lp.z / 0.46)), ks = 1.0 - smoothstep(vec2(0.30), vec2(0.80), kw);
	dam *= mix(1.0, 0.80 + 0.36 * (0.5 + 0.5 * cos(6.2832 * kt.x)), ks.x) * mix(1.0, 1.10 - 0.34 * smoothstep(0.55, 1.0, fract(kt.y)), ks.y);
	dam *= mix(1.0, 0.84 + 0.32 * h2(floor(kt) + 3.0 + floor(ox * 50.0)), min(ks.x, ks.y) * 0.9);
	a = mix(a, dam, cati);
	vec3 N = normalize(NORMAL);
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX);
	vec3 b1 = cross(p2, N), b2 = cross(N, p1), Tu = b1 * u1.x + b2 * u2.x, Bv = b1 * u1.y + b2 * u2.y;
	float s = inversesqrt(max(max(dot(Tu, Tu), dot(Bv, Bv)), 1e-20)) * (dot(cross(p1, p2), N) < 0.0 ? -1.0 : 1.0);
	vec2 n = (q.rg * 2.0 - 1.0) * 1.1;
	NORMAL = normalize(N - (Tu * n.x + Bv * n.y) * s);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 al = dog(a) * alb;
	vec3 isi = mix(gok_ufuk, gok_ust, clamp(0.25 + 0.55 * nw.y, 0.0, 1.0)) * COLOR.r * clamp(0.62 + 0.38 * nw.y, 0.2, 1.0) + yer_sekme * COLOR.g * clamp(0.55 - 0.55 * nw.y, 0.05, 1.0);
	is_l = al * isi * mix(1.0, q.a, 0.8) * 1.25;
	al_l = al * mix(1.0, q.a, 0.4);
	ALBEDO = a;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	EMISSION = cik(is_l);
}
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 g = LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0) * (ATTENUATION * nl) * al_l / PI;
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) {
		g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0));
	}
	SPECULAR_LIGHT += g;
}
