shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// 1977 apartman penceresi: ışıklıysa içeride lamba, duvar ve iki yana toplanmış tül perde; karanlıksa koyu cam ve soluk tül.
// COLOR.r ışık, COLOR.g tohum, COLOR.b tür (1: kapı, buzlu cam)
// Her pencerenin içi ayrı (oda): 0 iki yana bağlı perde, 1 kapalı tül, 2 tek yanda perde ve sarkıt, 3 tülün ardında insan,
// 4 yarıya inik stor, 5 perdesiz boş oda. (Hepsi aynıydı: iki perdenin arası vazo gölgesi gibi duruyordu.)
varying flat vec3 v_c;
void vertex() { v_c = COLOR.rgb; }
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 u = UV;
	float t = v_c.g * 37.0;
	float isik = v_c.r;
	// perde: iki yandan toplanır, dalgalı alt ucu
	float ac = mix(0.16, 0.42, h(t + 1.0));
	float yan = min(u.x, 1.0 - u.x);
	float kenar = ac + 0.05 * sin(u.y * 5.0 + t) - 0.10 * smoothstep(0.35, 0.75, u.y) + 0.12 * smoothstep(0.75, 1.0, u.y);
	float oda = floor(h(t + 20.0) * 6.0);
	if (v_c.b > 0.5) { oda = oda < 2.0 ? 0.0 : (oda < 4.0 ? 1.0 : 3.0); }
	float taraf = step(0.5, h(t + 21.0));
	float us = mix(u.x, 1.0 - u.x, taraf);
	if (oda == 0.0) {          // düz inen, belden bağlı kanatlar; sağ sol aynı değil
		float bag = 0.60 + 0.12 * h(t + 22.0);
		float gn = mix(0.20, 0.34, h(t + 23.0 + step(0.5, u.x)));
		kenar = gn * (1.0 - 0.16 * exp(-pow((u.y - bag) * 9.0, 2.0))) + 0.012 * sin(u.y * 17.0 + t);
	} else if (oda == 1.0 || oda == 3.0) {
		kenar = 0.7;
	} else if (oda == 2.0) {
		yan = us;
		kenar = mix(0.26, 0.46, h(t + 1.0)) + 0.015 * sin(u.y * 9.0 + t);
	} else {
		kenar = -0.2;
	}
	float perde = 1.0 - smoothstep(kenar - 0.02, kenar + 0.02, yan);
	float stor = oda == 4.0 ? 1.0 - smoothstep(-0.004, 0.004, u.y - mix(0.34, 0.62, h(t + 24.0))) : 0.0;
	float tul = 0.55 + 0.45 * step(h(t + 2.0), 0.5);
	float sik = clamp(1.0 - fwidth(u.x) * 26.0, 0.0, 1.0);      // uzakta pile titremesin
	float pile = 0.82 + 0.18 * sik * sin(u.x * 52.0 + sin(u.y * 6.0 + t) * 1.6);
	// korniş altı fırfır
	float firfir = (1.0 - smoothstep(0.10, 0.125, u.y - 0.012 * sin(u.x * 46.0))) * (oda < 1.5 ? 1.0 : 0.0);
	// iç: ılık duvar, tavan lambası ışığı, alt karanlık eşya
	vec2 lam = vec2(mix(0.3, 0.7, h(t + 3.0)), 0.16);
	float par = exp(-8.0 * dot((u - lam) * vec2(1.0, 0.8), (u - lam) * vec2(1.0, 0.8)));
	vec3 duv = mix(vec3(0.92, 0.58, 0.26), vec3(0.86, 0.68, 0.38), h(t + 4.0));
	vec3 ic = duv * (0.42 + 0.85 * par);
	// eşya: dolap, koltuk sırtı ya da masa; yeri ve boyu pencereden pencereye değişir
	float ex = mix(0.12, 0.62, h(t + 25.0));
	float en = mix(0.18, 0.40, h(t + 26.0));
	float ey = h(t + 5.0) < 0.4 ? mix(0.30, 0.44, h(t + 27.0)) : mix(0.68, 0.86, h(t + 27.0));
	float esya = step(ex, u.x) * step(u.x, ex + en) * smoothstep(ey - 0.006, ey + 0.006, u.y);
	esya *= oda == 5.0 ? step(0.5, h(t + 28.0)) : 1.0;
	esya = max(esya, smoothstep(0.915, 0.925, u.y));
	ic = mix(ic, duv * 0.24, esya * 0.8);
	// duvarda çerçeve ya da saat (kimi odada)
	vec2 cm = vec2(fract(ex + en + 0.22) * 0.7 + 0.15, mix(0.34, 0.46, h(t + 6.0)));
	vec2 cv = abs(u - cm) - vec2(mix(0.05, 0.10, h(t + 29.0)), mix(0.05, 0.085, h(t + 30.0)));
	float cer = h(t + 31.0) < 0.3 ? step(length((u - cm) * vec2(1.0, 1.1)), 0.055) : step(max(cv.x, cv.y), 0.0);
	ic = mix(ic, duv * 0.3, cer * step(0.35, h(t + 32.0)) * (1.0 - esya));
	// sarkıt: kordon ve şapkalı lamba
	float sark = oda == 2.0 || oda == 5.0 || (oda == 4.0 && h(t + 33.0) < 0.5) ? 1.0 : 0.0;
	vec2 lm = u - vec2(mix(0.40, 0.66, h(t + 3.0)), oda == 4.0 ? 0.70 : 0.27);
	float sap = step(abs(lm.x), 0.035 + max(0.0, lm.y + 0.035) * 1.35) * step(abs(lm.y), 0.035);
	ic = mix(ic, duv * 0.22, sark * step(abs(lm.x), 0.004) * step(lm.y, -0.03));
	ic = mix(ic, mix(vec3(0.80, 0.34, 0.14), vec3(0.42, 0.62, 0.40), step(0.5, h(t + 34.0))) * 1.1, sark * sap);
	ic += vec3(1.0, 0.78, 0.42) * sark * 0.9 * exp(-dot((lm - vec2(0.0, 0.045)) * vec2(1.0, 1.3), (lm - vec2(0.0, 0.045)) * vec2(1.0, 1.3)) * 260.0);
	vec3 kum = mix(vec3(0.96, 0.86, 0.66), vec3(0.93, 0.74, 0.52), h(t + 7.0));
	float ort = oda == 1.0 ? 0.80 : (oda == 3.0 ? 0.88 : 0.93);
	vec3 acik = mix(ic, kum * pile * (0.55 + 0.5 * par), max(perde * ort, firfir));
	acik = mix(acik, kum * (0.62 + 0.30 * par) * (0.97 + 0.03 * sin(u.y * 210.0) * clamp(1.0 - fwidth(u.y) * 60.0, 0.0, 1.0)), stor);
	if (oda == 3.0) {          // tülün ardında duran, yavaşça salınan biri
		vec2 k = u - vec2(mix(0.34, 0.66, h(t + 35.0)) + 0.012 * sin(TIME * 0.7 + t), 0.40 + 0.05 * h(t + 36.0));
		float bas = length(k * vec2(1.0, 0.86)) - 0.068;
		float govde = max(abs(k.x) - 0.15 * smoothstep(0.075, 0.19, k.y) - 0.012 * step(0.05, k.y), 0.06 - k.y);
		float kisi = 1.0 - smoothstep(-0.012, 0.022, min(bas, govde));
		acik *= 1.0 - 0.62 * kisi;
	}
	// karanlık oda: tül avlunun ılık ışığını alır, ortası koyu; camda karşı cephe ve ampul dizisi yansır
	vec3 kar = mix(vec3(0.030, 0.030, 0.036) * (1.3 - 0.6 * u.y), vec3(0.34, 0.29, 0.23) * pile, max(max(perde, 0.25 * step(0.5, h(t + 9.0))) * tul, firfir) * 0.85);
	vec3 yan_isik = vec3(0.0);
	for (int k = 0; k < 6; k++) {
		float q = float(k);
		vec2 m = vec2(fract(h(t + 11.0) + q * 0.19), 0.24 + 0.10 * cos((q / 5.0 - 0.5) * 2.6) + 0.05 * h(t + 12.0));
		vec2 dd = (u - m) * vec2(1.0, 1.25);
		yan_isik += vec3(1.0, 0.66, 0.32) * exp(-dot(dd, dd) * 2600.0) * 0.85;
	}
	vec2 kc = abs(fract(vec2(u.x * 2.0 + h(t + 13.0), u.y * 1.7)) - 0.5);
	yan_isik += vec3(0.30, 0.17, 0.07) * step(max(kc.x * 1.4, kc.y), 0.20) * 0.30 * step(0.4, h(t + 14.0 + floor(u.x * 2.0 + h(t + 13.0))));
	if (v_c.b > 0.5) {
		float buz = 0.95;
		acik = mix(acik, duv * (0.55 + 0.5 * par), 0.45) * buz;
	}
	// karanlık camın arkası: perdesiyle ya da storuyla ayrılan oda, kapı aralığından gelen sönük ışık, pervazda saksı ve kavanoz; camda
	// göğün ve karşı damın yansıması (hepsi düz lacivert levhaydı)
	float per2 = oda == 4.0 ? stor : max(perde * tul, firfir);
	vec3 per_k = mix(vec3(0.42, 0.34, 0.25), mix(vec3(0.40, 0.22, 0.16), vec3(0.26, 0.32, 0.24), step(0.5, h(t + 50.0))), step(0.62, h(t + 51.0)));
	// kimi karanlık pencerede perde çekili, kiminde yarıya kadar örtülü
	float cek = h(t + 58.0);
	float ort_x = cek < 0.34 ? 1.0 : (cek < 0.60 ? smoothstep(0.02, -0.02, (h(t + 59.0) < 0.5 ? u.x : 1.0 - u.x) - mix(0.42, 0.66, h(t + 60.0)) - 0.02 * sin(u.y * 5.0 + t)) : 0.0);
	float per3 = max(clamp(per2, 0.0, 1.0) * 0.85, ort_x * 0.94);
	kar = mix(kar, per_k * pile * mix(0.85, 0.55, u.y), per3);
	float kp = h(t + 52.0) < 0.45 ? 1.0 : 0.0;
	float kpx = mix(0.30, 0.70, h(t + 53.0));
	float aral = kp * (1.0 - smoothstep(0.045, 0.060, abs(u.x - kpx))) * smoothstep(0.22, 0.24, u.y) * (1.0 - per2) * (1.0 - ort_x);
	yan_isik += vec3(0.42, 0.23, 0.09) * aral * 0.55 + vec3(0.20, 0.10, 0.04) * kp * exp(-abs(u.x - kpx) * 7.0) * (1.0 - max(per2 * 0.6, ort_x * 0.8)) * 0.45;
	float dam = 0.42 + 0.16 * (step(0.5, fract(u.x * 1.3 + h(t + 54.0))) - 0.5) + 0.05 * step(0.86, fract(u.x * 3.1 + h(t + 55.0)));
	vec3 gokk = mix(vec3(0.060, 0.050, 0.085), vec3(0.150, 0.085, 0.070), smoothstep(0.0, dam, u.y));
	float fre = 0.55 * smoothstep(0.02, -0.02, u.y - dam) * (1.0 - per2 * 0.55);
	yan_isik += gokk * fre;
	yan_isik += kar * vec3(1.0, 0.80, 0.55) * per3 * 0.62;      // perde avlunun ampullerinden ışık alır
	float sx = mix(0.20, 0.78, h(t + 56.0));
	vec2 sk = u - vec2(sx, 0.985);
	float sak = step(abs(sk.x), 0.060 - sk.y * -0.10) * step(-0.085, sk.y);
	float yap = step(length((u - vec2(sx, 0.845)) * vec2(1.0, 1.15)) + 0.022 * sin(atan(u.y - 0.845, u.x - sx) * 7.0 + t), 0.088);
	float ot = step(0.45, h(t + 57.0)) * (v_c.b > 0.5 ? 0.0 : 1.0);
	kar = mix(kar, vec3(0.050, 0.085, 0.035), yap * ot);
	kar = mix(kar, vec3(0.22, 0.105, 0.060), sak * ot);
	yan_isik *= 1.0 - 0.8 * max(yap, sak) * ot;
	ALBEDO = mix(kar, acik * 0.35, isik);
	EMISSION = acik * isik * 1.35 + yan_isik * (1.0 - isik);
	ROUGHNESS = 0.14;
	if (isik > 0.25 && isik < 0.7) {      // gündüz: içerisi karanlık, tül aydınlık, camda göğün yansıması
		vec3 g = mix(vec3(0.045, 0.05, 0.06), vec3(0.74, 0.71, 0.64) * pile, max(perde * tul, firfir) * 0.9);
		vec3 yans = mix(vec3(0.20, 0.23, 0.26), vec3(0.55, 0.63, 0.70), smoothstep(0.9, 0.1, u.y + 0.25 * h(t + 8.0) - 0.12 * u.x));
		ALBEDO = mix(g, yans, 0.30) * (v_c.b > 0.5 ? 0.8 : 1.0);
		EMISSION = vec3(0.0);
		ROUGHNESS = 0.1;
	}
	SPECULAR = 0.55;
}
