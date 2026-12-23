shader_type spatial;
// F2: sarayın süs malzemesi (taht, şamdan, masa, halı, sancak, perde). Işık ist3d.gdshader ile aynı: gök/yer payı COLOR.r/g, güneş T/Ti ile doğru toplanır.
// renk: sRGB + A (sus: maden payı · kumaş: 0 delik, 0,5 bez, 1 sırma) · nrk: R,G eğim (+U, +V yukarı), B pürüz · COLOR: r gök, g yer, b kir, a ton · UV2.x sallanma payı
render_mode ambient_light_disabled, diffuse_lambert, specular_schlick_ggx, cull_back;
uniform sampler2D renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 gok_ust = vec3(0.30, 0.42, 0.62); uniform vec3 gok_ufuk = vec3(0.42, 0.45, 0.48); uniform vec3 yer_sekme = vec3(0.30, 0.26, 0.20); uniform vec3 yangin = vec3(0.0);
uniform float islak = 0.0; uniform float poz = 1.0; uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0; uniform float golgeli = 1.0;
uniform float kumas = 0.0;      // 1: iki yüzlü bez, ışık arkadan süzülür
uniform float ruzgar = 1.0; uniform float kabart = 1.0; uniform float kivilcim = 0.35;      // madenin komşu yüzlerden aldığı oynak parıltı
varying vec3 is_l; varying vec3 al_l; varying vec3 f0_l; varying vec3 ny_l; varying float ao_l; varying float mad;
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); vec3 s = 1.055 * pow(e, vec3(0.41666667)); for (int i = 0; i < 3; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878); return s; }
vec3 T(vec3 x) { x = max(x * poz, vec3(0.0)); if (son < 0.5) { x = ((x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333) / 0.578355; } x = clamp(x, vec3(0.0), vec3(1.0)); return mix(1.055 * pow(x, vec3(0.41666667)) - 0.055, x * 12.92, lessThan(x, vec3(0.0031308))); }
vec3 Ti(vec3 y) { y = clamp(y, vec3(0.0), vec3(0.9995)); vec3 f = mix(pow((y + 0.055) / 1.055, vec3(2.4)), y / 12.92, lessThan(y, vec3(0.04045))); if (son < 0.5) { f = f * 0.578355 + 0.0333333; vec3 a = 0.88 * (f - 1.0), b = 0.6 * f - 0.06; f = (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a); } return f / poz; }
void vertex() {
	if (UV2.x > 0.0) { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float ru = 0.55 * sin(w.y * 1.9 + w.z * 1.3 + TIME * 1.3) + 0.30 * sin(w.z * 3.1 - w.y * 2.7 - TIME * 2.1) + 0.12 * sin((w.x + w.y) * 7.0 + TIME * 3.9); VERTEX += NORMAL * ru * UV2.x * ruzgar; }
}
void fragment() {
	vec4 t = texture(renk, UV); vec3 q = texture(nrk, UV).rgb;
	if (kumas > 0.5 && t.a < 0.25) { discard; }
	mad = kumas > 0.5 ? smoothstep(0.55, 0.95, t.a) * 0.75 : t.a;
	vec3 N = normalize(FRONT_FACING ? NORMAL : -NORMAL), p1 = dFdx(VERTEX), p2 = dFdy(VERTEX), n1 = dFdx(NORMAL), n2 = dFdy(NORMAL); vec2 u1 = dFdx(UV), u2 = dFdy(UV);
	vec2 n = (q.rg * 2.0 - 1.0) * vec2(1.0, -1.0) * kabart;                        // +V yukarı eğimi → UV'nin aşağı artan v'si
	vec3 b1 = cross(p2, N), b2 = cross(N, p1), Tu = b1 * u1.x + b2 * u2.x, Bv = b1 * u1.y + b2 * u2.y; float s = inversesqrt(max(max(dot(Tu, Tu), dot(Bv, Bv)), 1e-20)) * (dot(cross(p1, p2), N) < 0.0 ? -1.0 : 1.0);
	NORMAL = normalize(N - (Tu * n.x + Bv * n.y) * s);
	vec3 Np = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), Ng = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz);
	float kr = COLOR.b; vec3 a = t.rgb * (0.80 + 0.40 * COLOR.a); a = mix(a, a * vec3(0.42, 0.36, 0.29) + vec3(0.035, 0.030, 0.024), kr); mad *= 1.0 - 0.65 * kr;
	float g = COLOR.r * clamp((1.15 + Np.y) / (1.15 + Ng.y), 0.4, 1.7), y = COLOR.g * clamp((1.15 - Np.y) / (1.15 - Ng.y), 0.4, 1.7), ka = clamp(1.0 - COLOR.r - COLOR.g, 0.0, 1.0);
	vec3 sk2 = 0.12 * (gok_ufuk * vec3(0.60, 0.55, 0.46) + yer_sekme) * (1.0 - smoothstep(0.0, 0.5, COLOR.r)) * mix(0.5, 1.0, smoothstep(0.0, 0.6, COLOR.r + COLOR.g));
	vec3 isi = mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * Np.y, 0.0, 1.0)) * g + (yer_sekme + yangin) * y + sk2 + yangin * 0.55 * ka;
	isi *= clamp(1.0 + 1.15 * dot(Np - Ng, vec3(0.64, 0.30, 0.64)), 0.45, 1.65);
	vec3 al = dog(a); float pz = clamp(q.b + 0.15 * kr, 0.08, 1.0);
	// maden çevresini yansıtır: üstte gök, altta yer, arada komşu yüzlerin açık-koyu alacası (geniş, yumuşak lekeler)
	vec3 Rw = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float ala = 0.5 + 0.5 * sin(Rw.x * 5.0 + 1.7 * sin(Rw.y * 6.0)) * sin(Rw.z * 6.0 + 1.3 * sin(Rw.x * 4.0)); vec3 F0 = mix(vec3(0.04), al, mad);
	vec3 yan = mix(yer_sekme * (0.25 + 0.75 * COLOR.g), mix(gok_ufuk * 1.1, gok_ust, clamp(Rw.y, 0.0, 1.0)) * (0.30 + 0.70 * COLOR.r), smoothstep(-0.30 - 0.3 * pz, 0.30 + 0.3 * pz, Rw.y)) * mix(1.0, 0.35 + 1.5 * ala, kivilcim * (1.0 - 0.6 * pz));
	yan *= (F0 + (1.0 - F0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0) * (1.0 - pz)) * mix(1.0 - smoothstep(0.25, 0.75, pz), 1.0, mad);
	al_l = al * (1.0 - 0.80 * mad); f0_l = mix(vec3(0.03), al, mad); ao_l = 1.0; is_l = al_l * isi + yan;
	ALBEDO = a; METALLIC = mad; SPECULAR = 0.5; ROUGHNESS = sqrt(clamp(pz * pz + min(2.0 * (dot(n1, n1) + dot(n2, n2)), 0.25), 0.0, 1.0)); EMISSION = cik(is_l); ny_l = N;
}
void light() {
	float nl = dot(NORMAL, LIGHT), ng = dot(ny_l, LIGHT), gm = ATTENUATION * ao_l * smoothstep(0.0, 0.30, ng);
	vec3 lr = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR, g = vec3(0.0);
	if (gm > 0.0005) {
		float nlp = max(nl, 0.0), nv = max(dot(NORMAL, VIEW), 1e-3); vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0), a2 = max(ROUGHNESS * ROUGHNESS, 0.004), dd = nh * nh * (a2 * a2 - 1.0) + 1.0;
		vec3 fr = f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
		g = lr * gm * nlp * (al_l / PI + fr * (a2 * a2 / (PI * dd * dd) * 0.5 / max(mix(2.0 * nlp * nv, nlp + nv, a2), 1e-4) * SPECULAR_AMOUNT));
	}
	if (kumas > 0.5) { g += lr * ATTENUATION * al_l / PI * 0.32 * max(-ng, 0.0) * vec3(1.15, 0.95, 0.85); }
	SPECULAR_LIGHT += (LIGHT_IS_DIRECTIONAL ? golgeli > 0.5 : SPECULAR_AMOUNT < 0.01) ? max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)) : g;
}
