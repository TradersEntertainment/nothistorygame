shader_type spatial;
// IST3D ateşi: duman, kıvılcım ve alev TEK çizim (çoklu ağ). Dumanın görünüşü P5'in puf5, alevinki alev5 gölgelendiricisi; hareket P6'nın: eski
// CPUParticles3D ile aynı yasa (yer = p0 + v·s + g·s²/2, boy ve renk yaşam eğrisinden), köşe gölgelendiricisinde TIME'dan. İşlemcide iş yok.
// Örnek verisi (ist3d_ates.gd yazar):
//   duman, kıvılcım: dönüşüm kolonları = v (m/s) · g (m/s²) · (en az boy, en çok boy, saçılma tanjantı), başlangıç = doğum yeri
//                    COLOR = tür (0 duman, 1 kıvılcım) · ömür (s) · evre 0…1 · puf_a payı      CUSTOM = eğri satırı · numara · yangin_alt · doğum yarıçapı (m)
//   hale:            dönüşüm = çap; COLOR.r = 3: alevin çevresindeki ışıma, gücü ates_guc ile
//   alev:            dönüşüm = levhanın kendisi     COLOR.r = 2, COLOR.g = 1: meşale (gündüz sönük)     CUSTOM = kare evresi · ayna
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D puf_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D puf_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D alev : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D egri : filter_linear, repeat_disable;              // 64 × 4: satır başına yaşam eğrisi. duman: boy · koyuluk · yangın payı · örtme; kıvılcım: renk + örtme
uniform vec4 ayar[4];                // satır başına: hızın oynaması · en çok açı (rad) · en çok dönme (rad/s) · –
uniform float en_boy = 0.5;          // alev levhasının eni / boyu
uniform float dip = 0.1;             // alev levhasının yere gömülü payı
uniform vec3 isik = vec3(1.18, 1.0, 0.8);
uniform vec3 golge = vec3(0.21, 0.19, 0.17);
uniform float alev_kat = 2.3;
uniform float ates_guc = 0.1;        // ateşin kendi dumanını alttan aydınlatması (GUN satırının ateş ışığından)
uniform float ort = 1.0;              // dumanın örtme çarpanı (gece daha saydam)
uniform vec3 gunes_yon = vec3(0.0, 1.0, 0.0);      // güneşe doğru (dünya); ayda da bu
uniform sampler2D derinlik : hint_depth_texture, repeat_disable, filter_nearest;
varying flat float tur;
varying flat vec2 sec;      // x: 0 puf_a, 1 puf_b · y: yangin_alt; alevde kare evresi · ayna
varying flat vec4 omur;     // yaşam eğrisinin o anki değeri
varying float asagi;
varying vec2 ek;            // pufun ekrandaki yeri, −0,5…0,5
varying flat vec3 gy;       // güneş yönü, bakış uzayında
varying flat vec2 yk;       // x: pufun ateşten yüksekliği (m) · y: pufun boyu (m)
vec4 zar(vec2 k) { vec4 p = fract(k.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099)); p += dot(p, p.wzxy + 33.33); return fract((p.xxyz + p.yzzw) * p.zywx); }
void vertex() {
	tur = COLOR.r;
	if (tur > 2.5) {                                                                // hale: kameraya dönük, 25 cm öne
		vec3 p = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; ek = VERTEX.xy;
		VERTEX = ates_guc < 0.3 ? p : p + vec3(ek * length(MODEL_MATRIX[0].xyz), 0.0) - normalize(p) * 0.25;
	} else if (tur > 1.5) {                                                         // alev: Y ekseninde kameraya döner
		sec = INSTANCE_CUSTOM.xy;
		vec3 d = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz; d.y = 0.0; d = normalize(d);
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), d));
		vec3 p = MODEL_MATRIX[3].xyz + x * VERTEX.x * en_boy * length(MODEL_MATRIX[0].xyz) + vec3(0.0, (VERTEX.y + 0.5 - dip) * length(MODEL_MATRIX[1].xyz), 0.0);
		if (COLOR.g > 0.5 && ates_guc < 0.3) p = MODEL_MATRIX[3].xyz;                    // meşale yalnız akşam ve gece yanar
		VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	} else {
		float h = TIME / COLOR.g + COLOR.b, t = fract(h), s = t * COLOR.g; vec2 k = vec2(floor(h), INSTANCE_CUSTOM.y * 7.0 + INSTANCE_CUSTOM.x * 311.0);      // her doğuşta yeni zar: sütun tekrar etmez
		vec4 z1 = zar(k), z2 = zar(k + 57.3), z3 = zar(k + 113.7), a = ayar[int(INSTANCE_CUSTOM.x + 0.5)];
		vec3 v = MODEL_MATRIX[0].xyz, r3 = z1.xyz * 2.0 - 1.0; v = (v + r3 * length(v) * MODEL_MATRIX[2].z) * (1.0 + a.x * (z1.w * 2.0 - 1.0));
		vec3 p = MODEL_MATRIX[3].xyz + normalize(z2.xyz * 2.0 - 1.0 + 0.001) * z2.w * INSTANCE_CUSTOM.w + v * s + 0.5 * MODEL_MATRIX[1].xyz * s * s;
		omur = textureLod(egri, vec2((t * 63.0 + 0.5) / 64.0, (INSTANCE_CUSTOM.x + 0.5) / 4.0), 0.0);
		float su = 1.0 - step(0.5, abs(INSTANCE_CUSTOM.x - 1.0)), gec = mix(1.0, 0.12 + 0.88 * smoothstep(0.10, 0.55, ates_guc), su);      // gündüz yanık evin sütunu kendi ateşinden kızıllanmaz: pencereden bordo levha gibi görünüyordu (ara 12a)
		sec = vec2(step(COLOR.a, z3.x), INSTANCE_CUSTOM.z * gec); omur.b *= gec;
		float b = mix(MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, z3.y) * (tur > 0.5 ? 1.0 : omur.r), ac = a.y * (z3.z * 2.0 - 1.0) + a.z * (z3.w * 2.0 - 1.0) * s, c = cos(ac), n = sin(ac);
		ek = vec2(c * VERTEX.x + n * VERTEX.y, c * VERTEX.y - n * VERTEX.x);
		asagi = 0.5 - ek.y;
		gy = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
		yk = vec2(max(p.y - MODEL_MATRIX[3].y, 0.0), b);
		VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(ek * b, 0.0);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
	MODELVIEW_MATRIX = mat4(1.0);
}
vec4 kare(vec2 uv, float k) {
	k = mod(k, 8.0);
	vec2 h = vec2(mod(k, 4.0), floor(k / 4.0));
	uv.y = mix(0.36, 1.0, uv.y);                                                    // dokunun üst üçte biri hep saç gibi kurdele: levha yalnız dolgun gövdeyi gösterir
	vec2 q = (h + clamp(uv, vec2(0.01, 0.005), vec2(0.99, 0.995))) / vec2(4.0, 2.0);
	vec4 t = textureLod(alev, q, 0.0);
	t.a *= smoothstep(0.10, 0.46, textureLod(alev, q, 4.0).a);                      // 16 piksellik ortalama: gövdeden kopan iplik gibi kıvrımlar söner, dolgun dil kalır
	return t;
}
void fragment() {
	if (tur > 2.5) {
		float r = clamp(1.0 - length(ek) * 2.0, 0.0, 1.0);
		ALBEDO = vec3(1.0, 0.50, 0.16) * (0.9 + 0.1 * sin(TIME * 9.0 + VERTEX.z * 3.0));
		ALPHA = r * r * (0.10 + 0.34 * r) * ates_guc;
	} else if (tur > 1.5) {                                                         // 4 × 2 kare, 12 kare/s, iki komşu kare karışır
		float k = TIME * 12.0 + sec.x;
		vec2 u = UV; u.x = sec.y > 0.5 ? u.x : 1.0 - u.x;
		vec4 a = kare(u, floor(k)), b = kare(u, floor(k) + 1.0);
		float f = fract(k), al = mix(a.a, b.a, f);
		vec3 r = mix(a.rgb * a.a, b.rgb * b.a, f) / max(al, 0.004);
		ALBEDO = r * alev_kat * mix(1.15, 0.72, UV.y) * mix(vec3(1.05, 0.66, 0.42), vec3(1.0), smoothstep(0.05, 0.62, UV.y));      // dipte çok levha üst üste: beyaza patlamasın; uç turuncuya döner
		ALPHA = al * smoothstep(0.0, 0.34, UV.y);                                   // kesilen üst kenar görünmez, dil sivrilerek söner
	} else if (tur > 0.5) {                                                         // kıvılcım: yuvarlak, sönen nokta
		float r = length(ek) / 0.48;
		ALBEDO = omur.rgb;
		ALPHA = omur.a * (r < 0.35 ? mix(1.0, 0.85, r / 0.35) : 0.85 * clamp((1.0 - r) / 0.65, 0.0, 1.0));
	} else {
		vec4 t = sec.x < 0.5 ? texture(puf_a, UV) : texture(puf_b, UV);
		float ya = sec.x < 0.5 ? textureLod(puf_a, UV, 5.0).a : textureLod(puf_b, UV, 5.0).a;      // 32 piksellik ortalama: kıyı tüylenir, iç doku kalır
		float alt = mix(1.0, smoothstep(0.45, 0.95, asagi), sec.y);                 // alev rengi yalnız pufun ekrandaki alt yarısında
		float ti = mix(sec.x < 0.5 ? textureLod(puf_a, UV, 4.0).r : textureLod(puf_b, UV, 4.0).r, t.r, 0.24);      // iç karşıtlık kısılır: karnabahar gibi okunuyordu
		float yz = 0.5 + dot(vec3(ek * 1.5, 0.5), gy);                              // güneşe bakan yan aydınlık, öbür yan gölge
		vec3 r = mix(golge, isik, clamp((ti - 0.28) / 0.60 * mix(0.55, 1.35, clamp(yz, 0.0, 1.0)), 0.0, 1.0)) * max(omur.g, 0.21 * (1.0 - ates_guc)) * 2.2 + omur.b * vec3(1.6, 0.52, 0.12) * alev_kat * 0.35 * alt * (sec.y > 0.5 ? 1.0 : 0.30 + 0.90 * ates_guc);
		r += sec.y * (0.16 + 0.84 * ates_guc) * exp(-yk.x / 1.3) * vec3(1.15, 0.50, 0.17) * (0.25 + 0.75 * smoothstep(0.2, 0.9, asagi)) * t.r;
		r += ates_guc * 0.32 * exp(-yk.x / 5.5) * vec3(0.95, 0.46, 0.20) * smoothstep(0.30, 0.95, asagi) * smoothstep(0.25, 0.80, ti);      // gece: sütunun karnı 5–6 m'ye dek ateşten ışık alır (ara 12: "gökte hacimsiz kara leke")
		// yüze değen puf kesilmez, söner: opak derinlikle arasındaki aralık pufun boyuna göre
		vec4 o = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(derinlik, SCREEN_UV).r * 2.0 - 1.0, 1.0);
		float ara = VERTEX.z - o.z / o.w;
		ALBEDO = r;
		float ka = mix(t.a, sec.x < 0.5 ? textureLod(puf_a, UV, 3.5).a : textureLod(puf_b, UV, 3.5).a, 0.6);      // kıyı topak topak kesiliyordu: 11 piksellik ortalamayla erir
		ALPHA = ka * smoothstep(0.10, 0.86, ya) * omur.a * ort * smoothstep(0.0, clamp(yk.y * 0.45, 0.08, 1.5), ara) * smoothstep(0.5, 2.0, length(VERTEX));      // yüze yapışmasın
	}
}
