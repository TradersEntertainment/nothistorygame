shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
// IŞIKLI LEVHA: gece ateşinin bütün parçaları tek kodda, tek çizimde (kod/levha.gd). Örnek verisi: COLOR = renk (doğrusal) ve örtme payı;
// CUSTOM = (tür, evre ya da dönme, parlaklık, ortasının yerden yüksekliği; 0: bilinmiyor). Tür 0: hale · 1: meşale alevi · 2: patlama topu (dokudan) · 3: iz (kıvılcım, alevli ok)
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 oz;
varying flat vec4 rk;
varying vec2 pay;
varying flat float oran;

float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
float fbm(vec2 p) { return gur(p) * 0.6 + gur(p * 2.07 + vec2(7.1, 3.3)) * 0.4; }

void vertex() {
	oz = INSTANCE_CUSTOM;
	rk = COLOR;
	pay = VERTEX.xy;
	vec3 o = MODEL_MATRIX[3].xyz, ek = MODEL_MATRIX[1].xyz;
	float en = length(MODEL_MATRIX[0].xyz), boy = length(ek);
	oran = clamp(boy / max(en, 0.001), 0.7, 4.0);
	vec4 g;
	if (oz.x > 2.5) {      // iz: eksen boyunca uzanır, ucu yerinde, kuyruğu arkada
		vec3 e = ek / max(boy, 0.0001), k = INV_VIEW_MATRIX[3].xyz - o;
		vec3 y = cross(e, k);
		y = length(y) > 0.001 ? normalize(y) : INV_VIEW_MATRIX[0].xyz;
		g = VIEW_MATRIX * vec4(o + y * VERTEX.x * en + ek * (VERTEX.y - 0.5), 1.0);
	} else if (oz.x > 0.5 && oz.x < 1.5) {      // alev: dik durur, kendi ekseninde kameraya döner
		pay = vec2(VERTEX.x * 1.35, (VERTEX.y + 0.5) * 1.5);
		vec3 r = vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z);
		g = VIEW_MATRIX * vec4(o + normalize(r + vec3(0.0001, 0.0, 0.0)) * pay.x * en + vec3(0.0, pay.y * boy, 0.0), 1.0);
	} else {
		float c = cos(oz.y), s = sin(oz.y);
		g = VIEW_MATRIX * vec4(o, 1.0) + vec4(mat2(vec2(c, s), vec2(-s, c)) * (VERTEX.xy * vec2(en, boy)), 0.0, 0.0);
		// Öne çekme: bütün köşeler kameraya aynı oranda yaklaşır; ekrandaki yeri ve boyu değişmez, yalnız derinliği. Böylece hale ne duvarda
		// ne yerde düz çizgiyle kesilir (yerden yüksekliği biliniyorsa en alt köşesi toprağın üstünde kalacak kadar çekilir)
		float k = 1.0 - min(boy * 0.22 / max(-g.z, 0.01), 0.5);
		float kh = INV_VIEW_MATRIX[3].y - (o.y - oz.w);
		if (oz.w > 0.001 && kh > 0.05) k = min(k, clamp(0.90 * kh / max(kh + boy * 0.5 - oz.w, 0.01), 0.25, 1.0));
		g.xyz *= k;
	}
	POSITION = PROJECTION_MATRIX * g;
	if (oz.z < 0.004) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
}

void fragment() {
	vec3 col = vec3(0.0);
	float a = 0.0;
	if (oz.x < 0.5) {
		float r = length(pay) * 2.0;
		a = exp(-r * r * 4.2) * (1.0 - smoothstep(0.8, 1.0, r));
		col = rk.rgb * a * oz.z;
		a *= rk.a * min(oz.z, 1.0);
	} else if (oz.x < 1.5) {
		// Meşale alevi (oyundaki alev.gdshader'ın sadesi): gövde yukarı akan gürültüyle salınır, ucu yırtılır, parça kopar, kıvılcım atar
		float t = TIME + oz.y * 17.0, sg = oz.y * 31.0;
		float x = pay.x, y = pay.y, yl = y * oran, yk = clamp(y, 0.0, 1.2);
		float xx = x + (fbm(vec2(sg, yl * 0.8 - t * 1.25)) - 0.5) * 0.6 * yk + (fbm(vec2(x * 2.4 + sg * 1.7, yl * 1.6 - t * 2.0)) - 0.5) * 0.66 * smoothstep(0.05, 0.8, y);
		float yy = y * (1.0 + 1.5 * (fbm(vec2(xx * 3.1 - sg, yl * 0.45 - t * 1.05)) - 0.36));
		float w = 0.43 * pow(max(1.0 - yy, 0.0), 0.62) * (0.72 + 0.28 * smoothstep(0.0, 0.25, y));
		float f = max(1.0 - xx * xx / max(w * w, 0.00002), -1.6);
		float er = fbm(vec2(xx * 3.6 + sg, yl * 1.9 - t * 2.5)) * 0.7 + gur(vec2(xx * 9.0 - sg, yl * 5.0 - t * 4.6)) * 0.3;
		f += (er - 0.5) * (0.55 + 2.9 * yk) - 3.0 * smoothstep(0.72, 1.0, yy);
		a = smoothstep(0.0, 0.75, f) * smoothstep(0.0, 0.2, y - x * x * 0.5);
		float isi = clamp(f * 0.8 - yk * 0.6 + 0.05 + (er - 0.5) * 0.5, 0.0, 1.0);
		float ft = t * 0.62 + sg, u = fract(ft);
		vec2 c = vec2((fract(floor(ft) * 0.618) - 0.5) * 0.34 - (xx - x) * 0.6, 0.7 + 0.62 * u);
		float kp = smoothstep(1.0, 0.25, length((vec2(x, y) - c) * vec2(1.0, 0.62)) / (0.1 * (1.15 - u)) + (er - 0.5) * 1.5) * smoothstep(0.0, 0.2, u) * (1.0 - u);
		isi = mix(isi, 0.22, kp * (1.0 - a));
		a = max(a, kp * 0.9);
		vec3 dis = vec3(1.0, 0.147, 0.0055), ic = vec3(1.0, 0.86, 0.36);
		col = mix(dis * vec3(0.8, 0.3, 0.2), dis, smoothstep(0.0, 0.26, isi));
		col = mix(col, mix(dis, ic, 0.36), smoothstep(0.24, 0.66, isi));
		col = mix(col, ic, smoothstep(0.5, 0.98, isi) * 0.85) * 1.7;
		for (int k = 0; k < 3; k++) {
			float fk = float(k) + sg, kt = t * (0.36 + 0.13 * fract(fk * 1.7)) + fract(fk * 0.61), o = fract(kt), h = fract(sin(floor(kt) * 12.9 + fk * 78.2) * 43758.5);
			vec2 q = vec2((h - 0.5) * (0.3 + 0.75 * o) + 0.07 * sin(t * 4.0 + fk * 5.0) * o, 0.25 + o * (0.85 + 0.35 * h));
			float kb = smoothstep(1.0, 0.35, length((vec2(x, y) - q) * vec2(1.0, oran)) / (0.021 * (1.15 - 0.6 * o))) * smoothstep(1.0, 0.7, o);
			col = mix(col, vec3(2.4, 0.9, 0.2), kb);
			a = max(a, kb);
		}
		col *= a * oz.z * rk.rgb;
		a *= 0.85 * rk.a;
	} else if (oz.x < 2.5) {
		vec4 t = texture(doku, UV);
		float isi = smoothstep(0.30, 0.95, t.r) * smoothstep(0.02, 0.5, t.g);
		col = t.rgb * t.a * mix(0.75, 1.45, isi) * oz.z * rk.rgb;
		a = t.a * rk.a;
	} else {
		float u = pay.y + 0.5, w = 1.0 - abs(pay.x) * 2.0;      // u: 0 kuyruk, 1 uç
		float k = smoothstep(0.0, 1.0, u) * smoothstep(0.0, 0.7, w) * (1.0 - smoothstep(0.94, 1.0, u) * 0.6);
		col = mix(rk.rgb, vec3(dot(rk.rgb, vec3(0.5)) * 1.2), smoothstep(0.82, 1.0, u) * w * 0.55) * k * oz.z;
		a = k * rk.a;
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
	FOG = vec4(0.0);
}
