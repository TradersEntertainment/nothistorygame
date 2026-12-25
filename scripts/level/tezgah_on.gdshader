shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Hırdavatçı tezgâhının önü: cilalı ceviz kaplama; aynanın ve pervazın kenarında aşınma, dipte ayakkabı darbesi ve paspas izi, üstte el cilası.
// COLOR.r parça: 0,2 dikme (damar dikey), 0,4 yatay kayıt, 0,6 ayna, 0,8 süpürgelik. to_kok: tezgâhın dibinin ortası; yüz −x'e bakar.
uniform vec3 to_kok = vec3(0.0);
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 to_w;
varying vec3 to_n;
void vertex() { to_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - to_kok; to_n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float to_h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float to_t(vec2 p) { return texture(doku, p).g - 0.816; }
void fragment() {
	float par = COLOR.r;
	vec3 a = abs(to_n);
	float en = a.x > 0.6 ? to_w.z : (a.z > 0.6 ? to_w.x : to_w.z);
	vec2 p = vec2(en, a.y > 0.6 ? to_w.x : to_w.y);
	bool yatay = par > 0.3 && par < 0.5;
	vec2 g = yatay ? p.yx : p;                      // g.y damar boyunca
	float ayna = floor((to_w.z + 1.54) / 0.44);
	float kay = (par > 0.5 && par < 0.7) ? to_h(vec2(ayna, 4.0)) * 5.0 : (yatay ? floor(p.y * 2.0) * 1.7 : floor((to_w.z + 1.76) / 0.44) * 0.83);
	vec2 q = g + vec2(kay, kay * 0.6);
	float dal = to_t(vec2(q.x * 0.9, q.y * 0.35)) * 0.10;
	float n1 = to_t(vec2((q.x + dal) * 2.6, q.y * 0.16));
	float n2 = to_t(vec2((q.x + dal) * 11.0, q.y * 0.45));
	float n3 = to_t(vec2((q.x + dal * 0.6) * 37.0, q.y * 0.9));
	vec3 r = mix(vec3(0.085, 0.036, 0.016), vec3(0.330, 0.165, 0.074), clamp(0.46 + n1 * 3.0 + n2 * 1.6, 0.0, 1.0));
	r *= 1.0 - 0.55 * smoothstep(0.035, 0.085, n3);      // gözenek
	r *= mix(0.86, 1.12, to_h(vec2(ayna + par * 10.0, 9.0)));
	if (par > 0.7) { r = vec3(0.028, 0.022, 0.019) * (1.0 + n2 * 2.0); }
	float pur = 0.36 + n2 * 0.4;
	if (a.x > 0.5 && to_w.x < -0.44) {
		float pz = mod(to_w.z + 1.76, 0.44) - 0.22;
		float kn = abs(abs(pz) - 0.0425);
		float ky = min(abs(to_w.y - 0.842), abs(to_w.y - 0.200));
		float icte = step(0.200, to_w.y) * step(to_w.y, 0.842);
		float kenar = min(icte > 0.5 ? kn : 1.0, abs(pz) > 0.0425 ? ky : 1.0);
		float az = to_t(p * 1.9) + to_t(p * 7.0) * 0.6;
		float alt = smoothstep(0.55, 0.10, to_w.y);
		float bel = exp(-pow((to_w.y - 0.86) * 9.0, 2.0));
		// kenarda cila gitmiş, açık ağaç
		float as = smoothstep(0.012, 0.0, kenar - az * 0.045 - 0.006 * (alt + bel)) * smoothstep(-0.05, 0.10, az + 0.10 * alt + 0.06 * bel);
		as = max(as, smoothstep(0.13, 0.20, az + 0.09 * alt) * 0.8);
		vec3 ham = vec3(0.420, 0.270, 0.145) * (1.0 + n2 * 2.0 + n3);
		r = mix(r, ham, clamp(as, 0.0, 1.0) * 0.80);
		pur = mix(pur, 0.86, as);
		// ayakkabı: kara lastik çizgileri, ezik
		for (int k = 0; k < 3; k++) {
			vec2 hc = vec2(0.105, 0.075) * (1.0 + 0.35 * float(k));
			vec2 u = p / hc + float(k) * 7.7;
			vec2 c = floor(u);
			float h1 = to_h(c + 2.0);
			float olas = smoothstep(0.42, 0.10, (c.y + 0.5 - float(k) * 7.7) * hc.y);
			if (h1 < olas * 0.62) {
				vec2 d = (u - c - 0.5) * hc;
				float ac = (to_h(c + 31.0) - 0.5) * 1.5;
				d = vec2(cos(ac) * d.x - sin(ac) * d.y, sin(ac) * d.x + cos(ac) * d.y);
				d.y += d.x * d.x * 4.0 * (to_h(c + 50.0) - 0.5);
				float cz = (1.0 - smoothstep(0.0012, 0.0036, abs(d.y + az * 0.01))) * (1.0 - smoothstep(0.018, 0.040, abs(d.x)));
				if (to_h(c + 70.0) > 0.30) { r = mix(r, vec3(0.012), cz * 0.72); pur = mix(pur, 0.7, cz); }
				else { r = mix(r, ham * 0.9, cz * 0.85); pur = mix(pur, 0.9, cz); }
				float ez = length((u - c - vec2(0.3, 0.6)) * hc) / (0.004 + 0.007 * to_h(c + 90.0));
				r *= 1.0 - 0.5 * (1.0 - smoothstep(0.6, 1.1, ez));
			}
		}
		// paspas suyu: dipte kararmış, kabarmış şerit
		float su = smoothstep(0.17 + az * 0.35, 0.05, to_w.y);
		r = mix(r, r * vec3(0.42, 0.40, 0.40) + vec3(0.012, 0.011, 0.010), su * 0.75);
		pur = mix(pur, 0.8, su);
		// belde, elde parlamış yağlı yer
		r *= 1.0 - 0.22 * bel;
		pur = mix(pur, 0.24, bel * (1.0 - as) * 0.7);
	}
	ALBEDO = clamp(r, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(pur, 0.15, 1.0);
	SPECULAR = 0.45;
}
