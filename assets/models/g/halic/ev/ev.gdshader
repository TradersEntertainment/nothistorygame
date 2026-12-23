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
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ny = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	bool uz = kat > 30.5;
	vec2 uv = uz ? UV2 : UV;
	vec2 u1 = dFdx(uv), u2 = dFdy(uv);
	vec3 a = uz ? textureGrad(uzak_renk, uv, u1, u2).rgb : textureGrad(katman_renk, vec3(uv, kat), u1, u2).rgb;
	vec4 q = uz ? textureGrad(uzak_nrk, uv, u1, u2) : textureGrad(katman_nrk, vec3(uv, kat), u1, u2);
	a *= boya * (0.80 + 0.40 * COLOR.a) * (0.90 + 0.20 * oz.x);
	// sıva boyası: yalnız açık, az doygun yüz (kiremit, tuğla, ahşap değil)
	float en = max(a.r, max(a.g, a.b)), az = min(a.r, min(a.g, a.b));
	float siva = smoothstep(0.42, 0.60, en) * (1.0 - smoothstep(0.26, 0.42, (en - az) / max(en, 1e-3))) * step(0.1, oz.y) * (1.0 - smoothstep(0.55, 0.8, ny.y));
	a = mix(a, a * oz.yzw * 1.12, siva);
	float mk = gr(dp.xz * 0.9 + dp.y * 0.7) * 0.6 + gr(vec2(dp.x + dp.z, dp.y) * 2.3) * 0.4;
	float kr = clamp(COLOR.b * (1.05 + 0.9 * (1.0 - q.a)) + 0.10 * (mk - 0.5), 0.0, 1.0);
	a = mix(a, a * vec3(0.42, 0.36, 0.30), kr);
	a = mix(a, a * vec3(0.62, 0.66, 0.52), nem);
	a *= 0.93 + 0.14 * mk;
	// çatı: sıra sıra ton (uzakta kiremit alanı düz levha okunmasın)
	float cati = smoothstep(0.30, 0.55, ny.y) * smoothstep(0.05, 0.14, a.r - a.b);
	a *= mix(vec3(1.0), vec3(0.98, 0.90, 0.84) * (0.80 + 0.40 * gr(dp.xz * 1.7)), cati);
	// evden eve üç dam: yeni pişmiş kiremit, güneşte solmuş toprak rengi, yaşlı ve yosunlu koyu kahve; her damda yer yer öbür tondan yama ve yosun
	float dt = fract(oz.x * 7.13 + 0.21), pa = dot(a, vec3(0.36, 0.50, 0.14));
	vec3 solmus = pa * vec3(2.15, 1.66, 1.18), yasli = pa * vec3(1.18, 1.08, 0.92), taze = pa * vec3(2.05, 1.12, 0.74);
	float ym = smoothstep(0.52, 0.70, gr(dp.xz * 0.55 + oz.x * 40.0) * 0.6 + gr(dp.xz * 1.9 + 7.0) * 0.4);
	vec3 dam = dt < 0.38 ? mix(taze, solmus, 0.45 * ym) : (dt < 0.72 ? mix(solmus, taze, 0.30 * ym) : mix(yasli, taze, 0.22 * ym));
	dam = mix(dam, pa * vec3(0.92, 1.04, 0.62), (dt > 0.72 ? 0.55 : 0.25) * smoothstep(0.50, 0.72, gr(dp.xz * 0.8 + 19.0) * 0.55 + gr(dp.xz * 2.7 + oz.x * 9.0) * 0.45));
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
